#ifndef DOCSUITE_NATIVE_H
#define DOCSUITE_NATIVE_H

#include <stddef.h>
#include <stdint.h>

#if defined(_WIN32)
#define DOCSUITE_EXPORT __declspec(dllexport)
#else
#define DOCSUITE_EXPORT __attribute__((visibility("default"))) __attribute__((used))
#endif

#ifdef __cplusplus
extern "C" {
#endif

typedef struct {
  float x;
  float y;
} DocSuitePoint2F;

typedef struct {
  DocSuitePoint2F top_left;
  DocSuitePoint2F top_right;
  DocSuitePoint2F bottom_right;
  DocSuitePoint2F bottom_left;
  float confidence;
  int32_t elapsed_micros;
  int32_t detected;
} DocSuiteQuadResult;

typedef struct {
  int32_t mode;          // 0..7 matching shaders/scan_filter.frag uMode
  float brightness;      // -0.5 .. +0.5
  float contrast;        //  0.5 ..  2.0
  float saturation;      //  0.0 ..  2.0
} DocSuiteFilterParams;

typedef struct {
  int32_t found;
  int32_t format_code;   // 1=QR, 2=EAN13, 3=CODE128, 4=PDF417, 0=UNKNOWN
  int32_t text_length;
  char text[1024];
} DocSuiteBarcodeResult;

// ---------------------------------------------------------------------------
// Zero-copy aligned native heap arena (posix_memalign, 64-byte cache aligned)
// ---------------------------------------------------------------------------
DOCSUITE_EXPORT uint8_t* docsuite_arena_alloc(size_t byte_length, size_t alignment);
DOCSUITE_EXPORT void docsuite_arena_free(uint8_t* ptr);

// ---------------------------------------------------------------------------
// Lock-free cooperative cancellation token (std::atomic<bool>)
// ---------------------------------------------------------------------------
DOCSUITE_EXPORT void* docsuite_cancel_token_create(void);
DOCSUITE_EXPORT void docsuite_cancel_token_cancel(void* token);
DOCSUITE_EXPORT int32_t docsuite_cancel_token_is_cancelled(void* token);
DOCSUITE_EXPORT void docsuite_cancel_token_destroy(void* token);

// ---------------------------------------------------------------------------
// Module 1: Smart Scanner, Homography Warp, Deskew, Book Flatten, ID Duplex
// ---------------------------------------------------------------------------

// Live 720p edge detection (<4ms target) on Y-plane (luma) buffer.
DOCSUITE_EXPORT DocSuiteQuadResult docsuite_detect_document_quad(
    const uint8_t* luma_ptr,
    int32_t width,
    int32_t height,
    void* cancel_token);

// Perspective homography warp from arbitrary 4-corner quad into dst_rgba.
// Returns 0 on success, -1 on error, -2 if cooperatively cancelled.
DOCSUITE_EXPORT int32_t docsuite_perspective_warp_rgba(
    const uint8_t* src_rgba,
    int32_t src_w,
    int32_t src_h,
    const DocSuitePoint2F src_corners[4],
    uint8_t* dst_rgba,
    int32_t dst_w,
    int32_t dst_h,
    void* cancel_token);

// Estimates document skew angle in degrees (Hough-line / gradient projection).
DOCSUITE_EXPORT float docsuite_estimate_deskew_angle(
    const uint8_t* luma_ptr,
    int32_t width,
    int32_t height);

// Curved book-page spine flattening along cylindrical dewarp curve.
DOCSUITE_EXPORT int32_t docsuite_flatten_book_page_rgba(
    const uint8_t* src_rgba,
    int32_t width,
    int32_t height,
    float curvature_strength,
    uint8_t* dst_rgba,
    void* cancel_token);

// Composites front & back ID card / passport images onto a 1:1 duplex canvas.
DOCSUITE_EXPORT int32_t docsuite_composite_id_duplex_rgba(
    const uint8_t* front_rgba,
    int32_t front_w,
    int32_t front_h,
    const uint8_t* back_rgba,
    int32_t back_w,
    int32_t back_h,
    uint8_t* canvas_rgba,
    int32_t canvas_w,
    int32_t canvas_h);

// ---------------------------------------------------------------------------
// Module 2: Chunked High-MP Strip Scan Filter Processor
// ---------------------------------------------------------------------------
// Processes a horizontal strip [strip_y, strip_y + strip_h) in-place or
// src -> dst so two uncompressed 12MP-50MP bitmaps never coexist in RAM.
DOCSUITE_EXPORT int32_t docsuite_apply_scan_filter_strip_rgba(
    const uint8_t* src_strip_rgba,
    uint8_t* dst_strip_rgba,
    int32_t width,
    int32_t strip_height,
    DocSuiteFilterParams params,
    void* cancel_token);

// ---------------------------------------------------------------------------
// ZXing-cpp QR / Barcode Scanner (URL, Wi-Fi, UPI, ISBN)
// ---------------------------------------------------------------------------
DOCSUITE_EXPORT DocSuiteBarcodeResult docsuite_scan_barcode_luma(
    const uint8_t* luma_ptr,
    int32_t width,
    int32_t height);

#ifdef __cplusplus
}
#endif

#endif  // DOCSUITE_NATIVE_H
