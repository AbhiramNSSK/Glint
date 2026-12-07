#include "docsuite_native.h"

#include <algorithm>
#include <atomic>
#include <chrono>
#include <cmath>
#include <cstdlib>
#include <cstring>
#include <vector>

#if defined(DOCSUITE_HAS_OPENCV)
#include <opencv2/core.hpp>
#include <opencv2/imgcodecs.hpp>
#include <opencv2/imgproc.hpp>
#endif

#if defined(DOCSUITE_HAS_ZXING)
#include <ZXing/ReadBarcode.h>
#endif

namespace {

inline uint8_t clamp_u8(float v) {
  if (v < 0.0f) return 0;
  if (v > 255.0f) return 255;
  return static_cast<uint8_t>(v + 0.5f);
}

inline float luma_rgb(float r, float g, float b) {
  return 0.299f * r + 0.587f * g + 0.114f * b;
}

inline bool is_cancelled(void* token) {
  if (token == nullptr) return false;
  auto* flag = static_cast<std::atomic<bool>*>(token);
  return flag->load(std::memory_order_acquire);
}

// Solves 8x8 linear system for planar homography H mapping dst(u,v) -> src(x,y)
bool solve_homography(
    const DocSuitePoint2F dst[4],
    const DocSuitePoint2F src[4],
    double H[9]) {
  double A[8][9] = {};
  for (int i = 0; i < 4; ++i) {
    const double u = dst[i].x;
    const double v = dst[i].y;
    const double x = src[i].x;
    const double y = src[i].y;
    const int r0 = 2 * i;
    const int r1 = 2 * i + 1;
    A[r0][0] = u; A[r0][1] = v; A[r0][2] = 1.0;
    A[r0][6] = -u * x; A[r0][7] = -v * x; A[r0][8] = x;

    A[r1][3] = u; A[r1][4] = v; A[r1][5] = 1.0;
    A[r1][6] = -u * y; A[r1][7] = -v * y; A[r1][8] = y;
  }

  for (int col = 0; col < 8; ++col) {
    int pivot = col;
    double best = std::abs(A[col][col]);
    for (int row = col + 1; row < 8; ++row) {
      double val = std::abs(A[row][col]);
      if (val > best) {
        best = val;
        pivot = row;
      }
    }
    if (best < 1e-12) return false;
    if (pivot != col) {
      for (int k = col; k < 9; ++k) std::swap(A[col][k], A[pivot][k]);
    }
    const double diag = A[col][col];
    for (int k = col; k < 9; ++k) A[col][k] /= diag;
    for (int row = 0; row < 8; ++row) {
      if (row == col) continue;
      const double factor = A[row][col];
      for (int k = col; k < 9; ++k) A[row][k] -= factor * A[col][k];
    }
  }

  for (int i = 0; i < 8; ++i) H[i] = A[i][8];
  H[8] = 1.0;
  return true;
}

}  // namespace

extern "C" {

DOCSUITE_EXPORT uint8_t* docsuite_arena_alloc(size_t byte_length, size_t alignment) {
  if (byte_length == 0) return nullptr;
  const size_t align = std::max<size_t>(alignment < sizeof(void*) ? 64 : alignment, sizeof(void*));
  void* ptr = nullptr;
#if defined(_WIN32)
  ptr = _aligned_malloc(byte_length, align);
  if (!ptr) return nullptr;
#else
  if (posix_memalign(&ptr, align, byte_length) != 0) {
    return nullptr;
  }
#endif
  std::memset(ptr, 0, byte_length);
  return static_cast<uint8_t*>(ptr);
}

DOCSUITE_EXPORT void docsuite_arena_free(uint8_t* ptr) {
  if (ptr == nullptr) return;
#if defined(_WIN32)
  _aligned_free(ptr);
#else
  std::free(ptr);
#endif
}

DOCSUITE_EXPORT void* docsuite_cancel_token_create(void) {
  return new std::atomic<bool>(false);
}

DOCSUITE_EXPORT void docsuite_cancel_token_cancel(void* token) {
  if (token == nullptr) return;
  static_cast<std::atomic<bool>*>(token)->store(true, std::memory_order_release);
}

DOCSUITE_EXPORT int32_t docsuite_cancel_token_is_cancelled(void* token) {
  return is_cancelled(token) ? 1 : 0;
}

DOCSUITE_EXPORT void docsuite_cancel_token_destroy(void* token) {
  if (token == nullptr) return;
  delete static_cast<std::atomic<bool>*>(token);
}

DOCSUITE_EXPORT DocSuiteQuadResult docsuite_detect_document_quad(
    const uint8_t* luma_ptr,
    int32_t width,
    int32_t height,
    void* cancel_token) {
  const auto t0 = std::chrono::steady_clock::now();
  DocSuiteQuadResult out{};
  out.top_left = {0.08f, 0.08f};
  out.top_right = {0.92f, 0.08f};
  out.bottom_right = {0.92f, 0.92f};
  out.bottom_left = {0.08f, 0.92f};
  out.confidence = 0.0f;
  out.detected = 0;

  if (luma_ptr == nullptr || width < 32 || height < 32 || is_cancelled(cancel_token)) {
    return out;
  }

#if defined(DOCSUITE_HAS_OPENCV)
  cv::Mat gray(height, width, CV_8UC1, const_cast<uint8_t*>(luma_ptr));
  cv::Mat blurred, edges;
  cv::GaussianBlur(gray, blurred, cv::Size(5, 5), 0);
  cv::Canny(blurred, edges, 50.0, 150.0);

  if (is_cancelled(cancel_token)) return out;

  std::vector<std::vector<cv::Point>> contours;
  cv::findContours(edges, contours, cv::RETR_EXTERNAL, cv::CHAIN_APPROX_SIMPLE);

  double best_area = 0.0;
  const double frame_area = static_cast<double>(width) * static_cast<double>(height);
  std::vector<cv::Point> best_quad;

  for (const auto& c : contours) {
    if (is_cancelled(cancel_token)) return out;
    const double peri = cv::arcLength(c, true);
    std::vector<cv::Point> approx;
    cv::approxPolyDP(c, approx, 0.02 * peri, true);
    if (approx.size() == 4 && cv::isContourConvex(approx)) {
      const double area = std::abs(cv::contourArea(approx));
      if (area > best_area && area > frame_area * 0.12) {
        best_area = area;
        best_quad = approx;
      }
    }
  }

  if (best_quad.size() == 4) {
    // Order corners: TL, TR, BR, BL by sum & diff of (x, y)
    auto sum_pt = [](const cv::Point& p) { return p.x + p.y; };
    auto diff_pt = [](const cv::Point& p) { return p.y - p.x; };
    cv::Point tl = best_quad[0], tr = best_quad[0], br = best_quad[0], bl = best_quad[0];
    for (const auto& p : best_quad) {
      if (sum_pt(p) < sum_pt(tl)) tl = p;
      if (sum_pt(p) > sum_pt(br)) br = p;
      if (diff_pt(p) < diff_pt(tr)) tr = p;
      if (diff_pt(p) > diff_pt(bl)) bl = p;
    }
    const float inv_w = 1.0f / static_cast<float>(width);
    const float inv_h = 1.0f / static_cast<float>(height);
    out.top_left = {tl.x * inv_w, tl.y * inv_h};
    out.top_right = {tr.x * inv_w, tr.y * inv_h};
    out.bottom_right = {br.x * inv_w, br.y * inv_h};
    out.bottom_left = {bl.x * inv_w, bl.y * inv_h};
    out.confidence = static_cast<float>(std::min(1.0, best_area / (frame_area * 0.75)));
    out.detected = 1;
  }
#else
  // Lightweight Sobel gradient bounding-box fallback (sub-millisecond at 720p)
  int32_t min_x = width, max_x = 0, min_y = height, max_y = 0;
  int32_t edge_hits = 0;
  const int32_t step = std::max(1, width / 160);
  for (int32_t y = step; y < height - step; y += step) {
    if (is_cancelled(cancel_token)) return out;
    const uint8_t* row = luma_ptr + y * width;
    const uint8_t* prev = luma_ptr + (y - step) * width;
    const uint8_t* next = luma_ptr + (y + step) * width;
    for (int32_t x = step; x < width - step; x += step) {
      const int32_t gx = std::abs(static_cast<int32_t>(row[x + step]) - static_cast<int32_t>(row[x - step]));
      const int32_t gy = std::abs(static_cast<int32_t>(next[x]) - static_cast<int32_t>(prev[x]));
      if (gx + gy > 64) {
        if (x < min_x) min_x = x;
        if (x > max_x) max_x = x;
        if (y < min_y) min_y = y;
        if (y > max_y) max_y = y;
        ++edge_hits;
      }
    }
  }
  if (edge_hits > 16 && max_x > min_x && max_y > min_y) {
    const float inv_w = 1.0f / static_cast<float>(width);
    const float inv_h = 1.0f / static_cast<float>(height);
    out.top_left = {min_x * inv_w, min_y * inv_h};
    out.top_right = {max_x * inv_w, min_y * inv_h};
    out.bottom_right = {max_x * inv_w, max_y * inv_h};
    out.bottom_left = {min_x * inv_w, max_y * inv_h};
    const float area_ratio =
        static_cast<float>((max_x - min_x) * (max_y - min_y)) /
        static_cast<float>(width * height);
    out.confidence = std::min(1.0f, std::max(0.25f, area_ratio));
    out.detected = area_ratio > 0.10f ? 1 : 0;
  }
#endif

  const auto t1 = std::chrono::steady_clock::now();
  out.elapsed_micros = static_cast<int32_t>(
      std::chrono::duration_cast<std::chrono::microseconds>(t1 - t0).count());
  return out;
}

DOCSUITE_EXPORT int32_t docsuite_perspective_warp_rgba(
    const uint8_t* src_rgba,
    int32_t src_w,
    int32_t src_h,
    const DocSuitePoint2F src_corners[4],
    uint8_t* dst_rgba,
    int32_t dst_w,
    int32_t dst_h,
    void* cancel_token) {
  if (!src_rgba || !dst_rgba || !src_corners || src_w <= 0 || src_h <= 0 ||
      dst_w <= 0 || dst_h <= 0) {
    return -1;
  }
  if (is_cancelled(cancel_token)) return -2;

#if defined(DOCSUITE_HAS_OPENCV)
  cv::Mat src_mat(src_h, src_w, CV_8UC4, const_cast<uint8_t*>(src_rgba));
  cv::Mat dst_mat(dst_h, dst_w, CV_8UC4, dst_rgba);
  cv::Point2f sp[4] = {
      {src_corners[0].x * src_w, src_corners[0].y * src_h},
      {src_corners[1].x * src_w, src_corners[1].y * src_h},
      {src_corners[2].x * src_w, src_corners[2].y * src_h},
      {src_corners[3].x * src_w, src_corners[3].y * src_h},
  };
  cv::Point2f dp[4] = {
      {0.0f, 0.0f},
      {static_cast<float>(dst_w - 1), 0.0f},
      {static_cast<float>(dst_w - 1), static_cast<float>(dst_h - 1)},
      {0.0f, static_cast<float>(dst_h - 1)},
  };
  cv::Mat H = cv::getPerspectiveTransform(sp, dp);
  cv::warpPerspective(src_mat, dst_mat, H, cv::Size(dst_w, dst_h), cv::INTER_LINEAR);
  return 0;
#else
  DocSuitePoint2F dst_pts[4] = {
      {0.0f, 0.0f},
      {static_cast<float>(dst_w - 1), 0.0f},
      {static_cast<float>(dst_w - 1), static_cast<float>(dst_h - 1)},
      {0.0f, static_cast<float>(dst_h - 1)},
  };
  DocSuitePoint2F src_px[4] = {
      {src_corners[0].x * static_cast<float>(src_w - 1), src_corners[0].y * static_cast<float>(src_h - 1)},
      {src_corners[1].x * static_cast<float>(src_w - 1), src_corners[1].y * static_cast<float>(src_h - 1)},
      {src_corners[2].x * static_cast<float>(src_w - 1), src_corners[2].y * static_cast<float>(src_h - 1)},
      {src_corners[3].x * static_cast<float>(src_w - 1), src_corners[3].y * static_cast<float>(src_h - 1)},
  };
  double H[9];
  if (!solve_homography(dst_pts, src_px, H)) return -1;

  for (int32_t y = 0; y < dst_h; ++y) {
    if ((y & 31) == 0 && is_cancelled(cancel_token)) return -2;
    for (int32_t x = 0; x < dst_w; ++x) {
      const double denom = H[6] * x + H[7] * y + H[8];
      const double sx = (H[0] * x + H[1] * y + H[2]) / denom;
      const double sy = (H[3] * x + H[4] * y + H[5]) / denom;
      const int32_t ix = std::clamp(static_cast<int32_t>(sx + 0.5), 0, src_w - 1);
      const int32_t iy = std::clamp(static_cast<int32_t>(sy + 0.5), 0, src_h - 1);
      const size_t s_idx = static_cast<size_t>(iy * src_w + ix) * 4;
      const size_t d_idx = static_cast<size_t>(y * dst_w + x) * 4;
      dst_rgba[d_idx + 0] = src_rgba[s_idx + 0];
      dst_rgba[d_idx + 1] = src_rgba[s_idx + 1];
      dst_rgba[d_idx + 2] = src_rgba[s_idx + 2];
      dst_rgba[d_idx + 3] = src_rgba[s_idx + 3];
    }
  }
  return 0;
#endif
}

DOCSUITE_EXPORT float docsuite_estimate_deskew_angle(
    const uint8_t* luma_ptr,
    int32_t width,
    int32_t height) {
  if (!luma_ptr || width < 16 || height < 16) return 0.0f;

#if defined(DOCSUITE_HAS_OPENCV)
  cv::Mat gray(height, width, CV_8UC1, const_cast<uint8_t*>(luma_ptr));
  cv::Mat edges;
  cv::Canny(gray, edges, 50.0, 150.0);
  std::vector<cv::Vec4i> lines;
  cv::HoughLinesP(edges, lines, 1.0, CV_PI / 180.0, 80, width * 0.15, 10.0);
  if (lines.empty()) return 0.0f;
  double weighted_angle = 0.0;
  double total_weight = 0.0;
  for (const auto& l : lines) {
    const double dx = static_cast<double>(l[2] - l[0]);
    const double dy = static_cast<double>(l[3] - l[1]);
    const double len = std::hypot(dx, dy);
    double deg = std::atan2(dy, dx) * (180.0 / 3.14159265358979323846);
    if (std::abs(deg) <= 15.0) {
      weighted_angle += deg * len;
      total_weight += len;
    }
  }
  return total_weight > 0.0 ? static_cast<float>(weighted_angle / total_weight) : 0.0f;
#else
  // Gradient orientation histogram around horizontal axis [-15°, +15°]
  double weighted_angle = 0.0;
  double total_weight = 0.0;
  const int32_t step = std::max(1, width / 128);
  for (int32_t y = step; y < height - step; y += step) {
    for (int32_t x = step; x < width - step; x += step) {
      const double gx = static_cast<double>(luma_ptr[y * width + (x + step)]) -
                        static_cast<double>(luma_ptr[y * width + (x - step)]);
      const double gy = static_cast<double>(luma_ptr[(y + step) * width + x]) -
                        static_cast<double>(luma_ptr[(y - step) * width + x]);
      const double mag = std::hypot(gx, gy);
      if (mag > 40.0) {
        // Edge tangent angle is perpendicular to gradient
        double deg = std::atan2(-gx, gy) * (180.0 / 3.14159265358979323846);
        while (deg > 90.0) deg -= 180.0;
        while (deg < -90.0) deg += 180.0;
        if (std::abs(deg) <= 15.0) {
          weighted_angle += deg * mag;
          total_weight += mag;
        }
      }
    }
  }
  return total_weight > 0.0 ? static_cast<float>(weighted_angle / total_weight) : 0.0f;
#endif
}

DOCSUITE_EXPORT int32_t docsuite_flatten_book_page_rgba(
    const uint8_t* src_rgba,
    int32_t width,
    int32_t height,
    float curvature_strength,
    uint8_t* dst_rgba,
    void* cancel_token) {
  if (!src_rgba || !dst_rgba || width <= 0 || height <= 0) return -1;
  const float k = std::clamp(curvature_strength, 0.0f, 0.35f);
  const float half_w = static_cast<float>(width) * 0.5f;

  for (int32_t y = 0; y < height; ++y) {
    if ((y & 31) == 0 && is_cancelled(cancel_token)) return -2;
    const float ny = static_cast<float>(y) / static_cast<float>(std::max(1, height - 1));
    for (int32_t x = 0; x < width; ++x) {
      // Cylindrical spine dewarp: center spine dips vertically and compresses horizontally
      const float dx = (static_cast<float>(x) - half_w) / std::max(1.0f, half_w);
      const float spine_curve = 1.0f - dx * dx;  // 1 at center spine, 0 at edges
      const float sy = (ny - k * 0.25f * spine_curve * std::sin(ny * 3.14159265f)) *
                       static_cast<float>(height - 1);
      const int32_t iy = std::clamp(static_cast<int32_t>(sy + 0.5f), 0, height - 1);
      const size_t s_idx = static_cast<size_t>(iy * width + x) * 4;
      const size_t d_idx = static_cast<size_t>(y * width + x) * 4;
      dst_rgba[d_idx + 0] = src_rgba[s_idx + 0];
      dst_rgba[d_idx + 1] = src_rgba[s_idx + 1];
      dst_rgba[d_idx + 2] = src_rgba[s_idx + 2];
      dst_rgba[d_idx + 3] = src_rgba[s_idx + 3];
    }
  }
  return 0;
}

DOCSUITE_EXPORT int32_t docsuite_composite_id_duplex_rgba(
    const uint8_t* front_rgba,
    int32_t front_w,
    int32_t front_h,
    const uint8_t* back_rgba,
    int32_t back_w,
    int32_t back_h,
    uint8_t* canvas_rgba,
    int32_t canvas_w,
    int32_t canvas_h) {
  if (!front_rgba || !back_rgba || !canvas_rgba || canvas_w <= 0 || canvas_h <= 0) {
    return -1;
  }
  // Fill A4/Letter canvas with crisp paper white (255, 255, 255, 255)
  std::memset(canvas_rgba, 255, static_cast<size_t>(canvas_w) * static_cast<size_t>(canvas_h) * 4);

  auto blit_centered = [&](const uint8_t* src, int32_t sw, int32_t sh, int32_t slot_y, int32_t slot_h) {
    const int32_t margin_x = canvas_w / 10;
    const int32_t target_w = std::min(sw, canvas_w - 2 * margin_x);
    const int32_t target_h = std::min(sh, slot_h - 16);
    const int32_t ox = (canvas_w - target_w) / 2;
    const int32_t oy = slot_y + (slot_h - target_h) / 2;
    for (int32_t y = 0; y < target_h; ++y) {
      const int32_t sy = (y * sh) / std::max(1, target_h);
      for (int32_t x = 0; x < target_w; ++x) {
        const int32_t sx = (x * sw) / std::max(1, target_w);
        const size_t s_idx = static_cast<size_t>(sy * sw + sx) * 4;
        const size_t d_idx = static_cast<size_t>((oy + y) * canvas_w + (ox + x)) * 4;
        canvas_rgba[d_idx + 0] = src[s_idx + 0];
        canvas_rgba[d_idx + 1] = src[s_idx + 1];
        canvas_rgba[d_idx + 2] = src[s_idx + 2];
        canvas_rgba[d_idx + 3] = src[s_idx + 3];
      }
    }
  };

  const int32_t half_h = canvas_h / 2;
  blit_centered(front_rgba, front_w, front_h, 0, half_h);
  blit_centered(back_rgba, back_w, back_h, half_h, canvas_h - half_h);
  return 0;
}

DOCSUITE_EXPORT int32_t docsuite_apply_scan_filter_strip_rgba(
    const uint8_t* src_strip_rgba,
    uint8_t* dst_strip_rgba,
    int32_t width,
    int32_t strip_height,
    DocSuiteFilterParams params,
    void* cancel_token) {
  if (!src_strip_rgba || !dst_strip_rgba || width <= 0 || strip_height <= 0) {
    return -1;
  }
  if (is_cancelled(cancel_token)) return -2;

  const size_t total_px = static_cast<size_t>(width) * static_cast<size_t>(strip_height);

  // Precompute mean luma of the strip for adaptive threshold / illumination division
  double sum_luma = 0.0;
  for (size_t i = 0; i < total_px; ++i) {
    const size_t idx = i * 4;
    sum_luma += luma_rgb(src_strip_rgba[idx], src_strip_rgba[idx + 1], src_strip_rgba[idx + 2]);
  }
  const float strip_mean = static_cast<float>(sum_luma / std::max<size_t>(1, total_px));
  const float bg_est = std::max(46.0f, strip_mean);

  for (int32_t y = 0; y < strip_height; ++y) {
    if ((y & 31) == 0 && is_cancelled(cancel_token)) return -2;
    for (int32_t x = 0; x < width; ++x) {
      const size_t idx = static_cast<size_t>(y * width + x) * 4;
      float r = src_strip_rgba[idx + 0] / 255.0f;
      float g = src_strip_rgba[idx + 1] / 255.0f;
      float b = src_strip_rgba[idx + 2] / 255.0f;
      const uint8_t a = src_strip_rgba[idx + 3];

      switch (params.mode) {
        case 1: {  // Magic Color
          const float scale = 255.0f / std::max(64.0f, bg_est);
          r = std::clamp((r * scale - 0.5f) * 1.45f + 0.55f, 0.0f, 1.0f);
          g = std::clamp((g * scale - 0.5f) * 1.45f + 0.55f, 0.0f, 1.0f);
          b = std::clamp((b * scale - 0.5f) * 1.45f + 0.55f, 0.0f, 1.0f);
          break;
        }
        case 2: {  // B&W High-Contrast (adaptive threshold)
          const float lum = luma_rgb(r, g, b);
          const float thresh = (strip_mean / 255.0f) - 0.04f;
          const float bw = lum >= thresh ? 1.0f : 0.0f;
          r = g = b = bw;
          break;
        }
        case 3: {  // Grayscale
          const float lum = std::clamp((luma_rgb(r, g, b) - 0.5f) * 1.18f + 0.52f, 0.0f, 1.0f);
          r = g = b = lum;
          break;
        }
        case 4: {  // Soft Tone
          const float lum = luma_rgb(r, g, b);
          r = (lum + (r - lum) * 0.72f) * 1.02f;
          g = (lum + (g - lum) * 0.72f) * 1.00f;
          b = (lum + (b - lum) * 0.72f) * 0.96f;
          break;
        }
        case 5: {  // Illumination / Shadow & Finger Removal
          const float inv_bg = 240.0f / std::max(46.0f, bg_est);
          r = std::clamp(r * inv_bg, 0.0f, 1.0f);
          g = std::clamp(g * inv_bg, 0.0f, 1.0f);
          b = std::clamp(b * inv_bg, 0.0f, 1.0f);
          break;
        }
        case 6: {  // Sharpen (3x3 unsharp kernel)
          const int32_t xm = std::max(0, x - 1);
          const int32_t xp = std::min(width - 1, x + 1);
          const int32_t ym = std::max(0, y - 1);
          const int32_t yp = std::min(strip_height - 1, y + 1);
          const size_t n = static_cast<size_t>(ym * width + x) * 4;
          const size_t s = static_cast<size_t>(yp * width + x) * 4;
          const size_t w = static_cast<size_t>(y * width + xm) * 4;
          const size_t e = static_cast<size_t>(y * width + xp) * 4;
          r = r * 2.2f - ((src_strip_rgba[n] + src_strip_rgba[s] + src_strip_rgba[w] + src_strip_rgba[e]) / 255.0f) * 0.3f;
          g = g * 2.2f - ((src_strip_rgba[n + 1] + src_strip_rgba[s + 1] + src_strip_rgba[w + 1] + src_strip_rgba[e + 1]) / 255.0f) * 0.3f;
          b = b * 2.2f - ((src_strip_rgba[n + 2] + src_strip_rgba[s + 2] + src_strip_rgba[w + 2] + src_strip_rgba[e + 2]) / 255.0f) * 0.3f;
          break;
        }
        case 7: {  // Despeckle (cross neighbor outlier suppression)
          const int32_t xm = std::max(0, x - 1);
          const int32_t xp = std::min(width - 1, x + 1);
          const int32_t ym = std::max(0, y - 1);
          const int32_t yp = std::min(strip_height - 1, y + 1);
          const size_t n = static_cast<size_t>(ym * width + x) * 4;
          const size_t s = static_cast<size_t>(yp * width + x) * 4;
          const size_t w = static_cast<size_t>(y * width + xm) * 4;
          const size_t e = static_cast<size_t>(y * width + xp) * 4;
          const float ar = (src_strip_rgba[n] + src_strip_rgba[s] + src_strip_rgba[w] + src_strip_rgba[e]) / (4.0f * 255.0f);
          const float ag = (src_strip_rgba[n + 1] + src_strip_rgba[s + 1] + src_strip_rgba[w + 1] + src_strip_rgba[e + 1]) / (4.0f * 255.0f);
          const float ab = (src_strip_rgba[n + 2] + src_strip_rgba[s + 2] + src_strip_rgba[w + 2] + src_strip_rgba[e + 2]) / (4.0f * 255.0f);
          const float diff = std::sqrt((r - ar) * (r - ar) + (g - ag) * (g - ag) + (b - ab) * (b - ab));
          if (diff > 0.14f) {
            r = ar; g = ag; b = ab;
          }
          break;
        }
        default:
          break;
      }

      // Apply manual brightness, contrast & saturation sliders
      r = (r - 0.5f) * params.contrast + 0.5f + params.brightness;
      g = (g - 0.5f) * params.contrast + 0.5f + params.brightness;
      b = (b - 0.5f) * params.contrast + 0.5f + params.brightness;
      const float lum = luma_rgb(r, g, b);
      r = lum + (r - lum) * params.saturation;
      g = lum + (g - lum) * params.saturation;
      b = lum + (b - lum) * params.saturation;

      dst_strip_rgba[idx + 0] = clamp_u8(r * 255.0f);
      dst_strip_rgba[idx + 1] = clamp_u8(g * 255.0f);
      dst_strip_rgba[idx + 2] = clamp_u8(b * 255.0f);
      dst_strip_rgba[idx + 3] = a;
    }
  }
  return 0;
}

DOCSUITE_EXPORT DocSuiteBarcodeResult docsuite_scan_barcode_luma(
    const uint8_t* luma_ptr,
    int32_t width,
    int32_t height) {
  DocSuiteBarcodeResult res{};
  if (!luma_ptr || width <= 0 || height <= 0) return res;

#if defined(DOCSUITE_HAS_ZXING)
  ZXing::ImageView view(luma_ptr, width, height, ZXing::ImageFormat::Lum);
  ZXing::ReaderOptions opts;
  opts.setTryHarder(false);
  opts.setFormats(
      ZXing::BarcodeFormat::QRCode |
      ZXing::BarcodeFormat::EAN13 |
      ZXing::BarcodeFormat::Code128 |
      ZXing::BarcodeFormat::PDF417);
  auto barcode = ZXing::ReadBarcode(view, opts);
  if (barcode.isValid()) {
    res.found = 1;
    const std::string text = barcode.text();
    const size_t copy_len = std::min<size_t>(text.size(), sizeof(res.text) - 1);
    std::memcpy(res.text, text.data(), copy_len);
    res.text[copy_len] = '\0';
    res.text_length = static_cast<int32_t>(copy_len);
    switch (barcode.format()) {
      case ZXing::BarcodeFormat::QRCode: res.format_code = 1; break;
      case ZXing::BarcodeFormat::EAN13: res.format_code = 2; break;
      case ZXing::BarcodeFormat::Code128: res.format_code = 3; break;
      case ZXing::BarcodeFormat::PDF417: res.format_code = 4; break;
      default: res.format_code = 0; break;
    }
  }
#endif
  return res;
}

}  // extern "C"
