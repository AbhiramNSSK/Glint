#include "docsuite_stage4.h"

#include <algorithm>
#include <cstdio>
#include <cstring>
#include <sstream>
#include <string>
#include <unordered_set>
#include <vector>

#if defined(DOCSUITE_HAS_MBEDTLS)
#include <mbedtls/aes.h>
#endif

namespace {

#if !defined(DOCSUITE_HAS_MBEDTLS)
static const uint8_t kSbox[256] = {
    0x63,0x7c,0x77,0x7b,0xf2,0x6b,0x6f,0xc5,0x30,0x01,0x67,0x2b,0xfe,0xd7,0xab,0x76,
    0xca,0x82,0xc9,0x7d,0xfa,0x59,0x47,0xf0,0xad,0xd4,0xa2,0xaf,0x9c,0xa4,0x72,0xc0,
    0xb7,0xfd,0x93,0x26,0x36,0x3f,0xf7,0xcc,0x34,0xa5,0xe5,0xf1,0x71,0xd8,0x31,0x15,
    0x04,0xc7,0x23,0xc3,0x18,0x96,0x05,0x9a,0x07,0x12,0x80,0xe2,0xeb,0x27,0xb2,0x75,
    0x09,0x83,0x2c,0x1a,0x1b,0x6e,0x5a,0xa0,0x52,0x3b,0xd6,0xb3,0x29,0xe3,0x2f,0x84,
    0x53,0xd1,0x00,0xed,0x20,0xfc,0xb1,0x5b,0x6a,0xcb,0xbe,0x39,0x4a,0x4c,0x58,0xcf,
    0xd0,0xef,0xaa,0xfb,0x43,0x4d,0x33,0x85,0x45,0xf9,0x02,0x7f,0x50,0x3c,0x9f,0xa8,
    0x51,0xa3,0x40,0x8f,0x92,0x9d,0x38,0xf5,0xbc,0xb6,0xda,0x21,0x10,0xff,0xf3,0xd2,
    0xcd,0x0c,0x13,0xec,0x5f,0x97,0x44,0x17,0xc4,0xa7,0x7e,0x3d,0x64,0x5d,0x19,0x73,
    0x60,0x81,0x4f,0xdc,0x22,0x2a,0x90,0x88,0x46,0xee,0xb8,0x14,0xde,0x5e,0x0b,0xdb,
    0xe0,0x32,0x3a,0x0a,0x49,0x06,0x24,0x5c,0xc2,0xd3,0xac,0x62,0x91,0x95,0xe4,0x79,
    0xe7,0xc8,0x37,0x6d,0x8d,0xd5,0x4e,0xa9,0x6c,0x56,0xf4,0xea,0x65,0x7a,0xae,0x08,
    0xba,0x78,0x25,0x2e,0x1c,0xa6,0xb4,0xc6,0xe8,0xdd,0x74,0x1f,0x4b,0xbd,0x8b,0x8a,
    0x70,0x3e,0xb5,0x66,0x48,0x03,0xf6,0x0e,0x61,0x35,0x57,0xb9,0x86,0xc1,0x1d,0x9e,
    0xe1,0xf8,0x98,0x11,0x69,0xd9,0x8e,0x94,0x9b,0x1e,0x87,0xe9,0xce,0x55,0x28,0xdf,
    0x8c,0xa1,0x89,0x0d,0xbf,0xe6,0x42,0x68,0x41,0x99,0x2d,0x0f,0xb0,0x54,0xbb,0x16
};

static const uint8_t kInvSbox[256] = {
    0x52,0x09,0x6a,0xd5,0x30,0x36,0xa5,0x38,0xbf,0x40,0xa3,0x9e,0x81,0xf3,0xd7,0xfb,
    0x7c,0xe3,0x39,0x82,0x9b,0x2f,0xff,0x87,0x34,0x8e,0x43,0x44,0xc4,0xde,0xe9,0xcb,
    0x54,0x7b,0x94,0x32,0xa6,0xc2,0x23,0x3d,0xee,0x4c,0x95,0x0b,0x42,0xfa,0xc3,0x4e,
    0x08,0x2e,0xa1,0x66,0x28,0xd9,0x24,0xb2,0x76,0x5b,0xa2,0x49,0x6d,0x8b,0xd1,0x25,
    0x72,0xf8,0xf6,0x64,0x86,0x68,0x98,0x16,0xd4,0xa4,0x5c,0xcc,0x5d,0x65,0xb6,0x92,
    0x6c,0x70,0x48,0x50,0xfd,0xed,0xb9,0xda,0x5e,0x15,0x46,0x57,0xa7,0x8d,0x9d,0x84,
    0x90,0xd8,0xab,0x00,0x8c,0xbc,0xd3,0x0a,0xf7,0xe4,0x58,0x05,0xb8,0xb3,0x45,0x06,
    0xd0,0x2c,0x1e,0x8f,0xca,0x3f,0x0f,0x02,0xc1,0xaf,0xbd,0x03,0x01,0x13,0x8a,0x6b,
    0x3a,0x91,0x11,0x41,0x4f,0x67,0xdc,0xea,0x97,0xf2,0xcf,0xce,0xf0,0xb4,0xe6,0x73,
    0x96,0xac,0x74,0x22,0xe7,0xad,0x35,0x85,0xe2,0xf9,0x37,0xe8,0x1c,0x75,0xdf,0x6e,
    0x47,0xf1,0x1a,0x71,0x1d,0x29,0xc5,0x89,0x6f,0xb7,0x62,0x0e,0xaa,0x18,0xbe,0x1b,
    0xfc,0x56,0x3e,0x4b,0xc6,0xd2,0x79,0x20,0x9a,0xdb,0xc0,0xfe,0x78,0xcd,0x5a,0xf4,
    0x1f,0xdd,0xa8,0x33,0x88,0x07,0xc7,0x31,0xb1,0x12,0x10,0x59,0x27,0x80,0xec,0x5f,
    0x60,0x51,0x7f,0xa9,0x19,0xb5,0x4a,0x0d,0x2d,0xe5,0x7a,0x9f,0x93,0xc9,0x9c,0xef,
    0xa0,0xe0,0x3b,0x4d,0xae,0x2a,0xf5,0xb0,0xc8,0xeb,0xbb,0x3c,0x83,0x53,0x99,0x61,
    0x17,0x2b,0x04,0x7e,0xba,0x77,0xd6,0x26,0xe1,0x69,0x14,0x63,0x55,0x21,0x0c,0x7d
};

inline uint8_t xtime(uint8_t x) {
  return static_cast<uint8_t>((x << 1) ^ (((x >> 7) & 1) * 0x1b));
}

inline uint8_t gf_mul(uint8_t a, uint8_t b) {
  uint8_t res = 0;
  for (int i = 0; i < 8; ++i) {
    if (b & 1) res ^= a;
    a = xtime(a);
    b >>= 1;
  }
  return res;
}

void aes256_key_expansion(const uint8_t key[32], uint8_t rk[240]) {
  static const uint8_t rcon[8] = {0x00, 0x01, 0x02, 0x04, 0x08, 0x10, 0x20, 0x40};
  std::memcpy(rk, key, 32);
  int i = 8;
  uint8_t tmp[4];
  while (i < 60) {
    std::memcpy(tmp, rk + (i - 1) * 4, 4);
    if (i % 8 == 0) {
      uint8_t t = tmp[0];
      tmp[0] = kSbox[tmp[1]] ^ rcon[i / 8];
      tmp[1] = kSbox[tmp[2]];
      tmp[2] = kSbox[tmp[3]];
      tmp[3] = kSbox[t];
    } else if (i % 8 == 4) {
      for (int j = 0; j < 4; ++j) tmp[j] = kSbox[tmp[j]];
    }
    for (int j = 0; j < 4; ++j) {
      rk[i * 4 + j] = rk[(i - 8) * 4 + j] ^ tmp[j];
    }
    ++i;
  }
}

void add_round_key(uint8_t s[16], const uint8_t* rk) {
  for (int i = 0; i < 16; ++i) s[i] ^= rk[i];
}

void aes256_encrypt_block(const uint8_t in[16], uint8_t out[16], const uint8_t rk[240]) {
  uint8_t s[16];
  std::memcpy(s, in, 16);
  add_round_key(s, rk);
  for (int round = 1; round <= 14; ++round) {
    for (int i = 0; i < 16; ++i) s[i] = kSbox[s[i]];
    uint8_t t = s[1]; s[1] = s[5]; s[5] = s[9]; s[9] = s[13]; s[13] = t;
    std::swap(s[2], s[10]); std::swap(s[6], s[14]);
    t = s[15]; s[15] = s[11]; s[11] = s[7]; s[7] = s[3]; s[3] = t;
    if (round < 14) {
      for (int c = 0; c < 4; ++c) {
        int idx = c * 4;
        uint8_t a0 = s[idx], a1 = s[idx + 1], a2 = s[idx + 2], a3 = s[idx + 3];
        s[idx]     = gf_mul(a0, 2) ^ gf_mul(a1, 3) ^ a2 ^ a3;
        s[idx + 1] = a0 ^ gf_mul(a1, 2) ^ gf_mul(a2, 3) ^ a3;
        s[idx + 2] = a0 ^ a1 ^ gf_mul(a2, 2) ^ gf_mul(a3, 3);
        s[idx + 3] = gf_mul(a0, 3) ^ a1 ^ a2 ^ gf_mul(a3, 2);
      }
    }
    add_round_key(s, rk + round * 16);
  }
  std::memcpy(out, s, 16);
}

void aes256_decrypt_block(const uint8_t in[16], uint8_t out[16], const uint8_t rk[240]) {
  uint8_t s[16];
  std::memcpy(s, in, 16);
  add_round_key(s, rk + 14 * 16);
  for (int round = 13; round >= 0; --round) {
    uint8_t t = s[13]; s[13] = s[9]; s[9] = s[5]; s[5] = s[1]; s[1] = t;
    std::swap(s[2], s[10]); std::swap(s[6], s[14]);
    t = s[3]; s[3] = s[7]; s[7] = s[11]; s[11] = s[15]; s[15] = t;
    for (int i = 0; i < 16; ++i) s[i] = kInvSbox[s[i]];
    add_round_key(s, rk + round * 16);
    if (round > 0) {
      for (int c = 0; c < 4; ++c) {
        int idx = c * 4;
        uint8_t a0 = s[idx], a1 = s[idx + 1], a2 = s[idx + 2], a3 = s[idx + 3];
        s[idx]     = gf_mul(a0, 14) ^ gf_mul(a1, 11) ^ gf_mul(a2, 13) ^ gf_mul(a3, 9);
        s[idx + 1] = gf_mul(a0, 9) ^ gf_mul(a1, 14) ^ gf_mul(a2, 11) ^ gf_mul(a3, 13);
        s[idx + 2] = gf_mul(a0, 13) ^ gf_mul(a1, 9) ^ gf_mul(a2, 14) ^ gf_mul(a3, 11);
        s[idx + 3] = gf_mul(a0, 11) ^ gf_mul(a1, 13) ^ gf_mul(a2, 9) ^ gf_mul(a3, 14);
      }
    }
  }
  std::memcpy(out, s, 16);
}
#endif

}  // namespace

extern "C" {

DOCSUITE_EXPORT DocSuiteRedactionResult docsuite_redact_content_stream(
    const char* src_stream,
    size_t src_length,
    DocSuiteRectF redact_box,
    char* dst_stream,
    int32_t dst_capacity) {
  DocSuiteRedactionResult res{0, 0, -1};
  if (!src_stream || !dst_stream || dst_capacity <= 1) return res;

  const std::string input(src_stream, src_length);
  std::istringstream iss(input);
  std::ostringstream oss;
  std::string line;
  float cur_x = 0.0f;
  float cur_y = 0.0f;

  while (std::getline(iss, line)) {
    float a, b, c, d, tx, ty;
    if (std::sscanf(line.c_str(), "%f %f %f %f %f %f Tm", &a, &b, &c, &d, &tx, &ty) == 6) {
      cur_x = tx;
      cur_y = ty;
      oss << line << "\n";
      continue;
    }
    if (std::sscanf(line.c_str(), "%f %f Td", &tx, &ty) == 2) {
      cur_x += tx;
      cur_y += ty;
      oss << line << "\n";
      continue;
    }

    const bool is_text_op = (line.find("Tj") != std::string::npos) ||
                            (line.find("TJ") != std::string::npos);
    const bool inside_box = (cur_x >= redact_box.x0 && cur_x <= redact_box.x1 &&
                             cur_y >= redact_box.y0 && cur_y <= redact_box.y1);
    if (is_text_op && inside_box) {
      res.excised_glyph_ops++;
      continue;
    }
    oss << line << "\n";
  }

  char rect_cmd[160];
  std::snprintf(rect_cmd, sizeof(rect_cmd),
                "q 0 0 0 rg %.2f %.2f %.2f %.2f re f Q\n",
                redact_box.x0, redact_box.y0,
                redact_box.x1 - redact_box.x0,
                redact_box.y1 - redact_box.y0);
  oss << rect_cmd;

  const std::string out = oss.str();
  const int32_t copy_len = static_cast<int32_t>(
      std::min<size_t>(out.size(), static_cast<size_t>(dst_capacity - 1)));
  std::memcpy(dst_stream, out.data(), static_cast<size_t>(copy_len));
  dst_stream[copy_len] = '\0';
  res.output_length = copy_len;
  res.status = 0;
  return res;
}

DOCSUITE_EXPORT int32_t docsuite_scrub_pdf_metadata(
    const char* src_pdf,
    size_t src_length,
    char* dst_pdf,
    int32_t dst_capacity) {
  if (!src_pdf || !dst_pdf || dst_capacity <= 1) return -1;
  std::string out(src_pdf, src_length);

  const size_t xmp_start = out.find("<x:xmpmeta");
  if (xmp_start != std::string::npos) {
    const size_t xmp_end = out.find("</x:xmpmeta>", xmp_start);
    if (xmp_end != std::string::npos) {
      out.erase(xmp_start, (xmp_end + 12) - xmp_start);
    }
  }

  static const char* kKeys[] = {
      "/Author", "/Creator", "/Producer", "/Keywords",
      "/Subject", "/Title", "/CreationDate", "/ModDate"
  };
  for (const char* key : kKeys) {
    size_t pos = 0;
    while ((pos = out.find(key, pos)) != std::string::npos) {
      size_t end = out.find(')', pos);
      if (end != std::string::npos && end - pos < 256) {
        out.erase(pos, (end + 1) - pos);
      } else {
        pos += std::strlen(key);
      }
    }
  }

  const int32_t copy_len = static_cast<int32_t>(
      std::min<size_t>(out.size(), static_cast<size_t>(dst_capacity - 1)));
  std::memcpy(dst_pdf, out.data(), static_cast<size_t>(copy_len));
  dst_pdf[copy_len] = '\0';
  return copy_len;
}

DOCSUITE_EXPORT int32_t docsuite_aes256_cbc_encrypt(
    const uint8_t key32[32],
    const uint8_t iv16[16],
    const uint8_t* plaintext,
    size_t plaintext_length,
    uint8_t* ciphertext,
    size_t ciphertext_capacity) {
  if (!key32 || !iv16 || !plaintext || !ciphertext) return -1;
  const size_t pad_val = 16 - (plaintext_length % 16);
  const size_t padded_len = plaintext_length + pad_val;
  if (padded_len > ciphertext_capacity) return -2;

  std::vector<uint8_t> buf(padded_len, static_cast<uint8_t>(pad_val));
  if (plaintext_length > 0) {
    std::memcpy(buf.data(), plaintext, plaintext_length);
  }

  uint8_t iv_copy[16];
  std::memcpy(iv_copy, iv16, 16);

#if defined(DOCSUITE_HAS_MBEDTLS)
  mbedtls_aes_context ctx;
  mbedtls_aes_init(&ctx);
  mbedtls_aes_setkey_enc(&ctx, key32, 256);
  mbedtls_aes_crypt_cbc(&ctx, MBEDTLS_AES_ENCRYPT, padded_len, iv_copy,
                        buf.data(), ciphertext);
  mbedtls_aes_free(&ctx);
#else
  uint8_t rk[240];
  aes256_key_expansion(key32, rk);
  for (size_t off = 0; off < padded_len; off += 16) {
    uint8_t block[16];
    for (int i = 0; i < 16; ++i) block[i] = buf[off + i] ^ iv_copy[i];
    aes256_encrypt_block(block, ciphertext + off, rk);
    std::memcpy(iv_copy, ciphertext + off, 16);
  }
#endif
  return static_cast<int32_t>(padded_len);
}

DOCSUITE_EXPORT int32_t docsuite_aes256_cbc_decrypt(
    const uint8_t key32[32],
    const uint8_t iv16[16],
    const uint8_t* ciphertext,
    size_t ciphertext_length,
    uint8_t* plaintext,
    size_t plaintext_capacity) {
  if (!key32 || !iv16 || !ciphertext || !plaintext ||
      ciphertext_length == 0 || (ciphertext_length % 16) != 0 ||
      ciphertext_length > plaintext_capacity) {
    return -1;
  }

  uint8_t iv_copy[16];
  std::memcpy(iv_copy, iv16, 16);

#if defined(DOCSUITE_HAS_MBEDTLS)
  mbedtls_aes_context ctx;
  mbedtls_aes_init(&ctx);
  mbedtls_aes_setkey_dec(&ctx, key32, 256);
  mbedtls_aes_crypt_cbc(&ctx, MBEDTLS_AES_DECRYPT, ciphertext_length, iv_copy,
                        ciphertext, plaintext);
  mbedtls_aes_free(&ctx);
#else
  uint8_t rk[240];
  aes256_key_expansion(key32, rk);
  for (size_t off = 0; off < ciphertext_length; off += 16) {
    uint8_t dec[16];
    aes256_decrypt_block(ciphertext + off, dec, rk);
    for (int i = 0; i < 16; ++i) plaintext[off + i] = dec[i] ^ iv_copy[i];
    std::memcpy(iv_copy, ciphertext + off, 16);
  }
#endif

  const uint8_t pad = plaintext[ciphertext_length - 1];
  if (pad == 0 || pad > 16 || pad > ciphertext_length) return -2;
  return static_cast<int32_t>(ciphertext_length - pad);
}

DOCSUITE_EXPORT int32_t docsuite_downsample_rgba(
    const uint8_t* src_rgba,
    int32_t src_w,
    int32_t src_h,
    int32_t scale_divisor,
    uint8_t* dst_rgba) {
  if (!src_rgba || !dst_rgba || src_w <= 0 || src_h <= 0 || scale_divisor < 1) {
    return -1;
  }
  const int32_t dst_w = std::max(1, src_w / scale_divisor);
  const int32_t dst_h = std::max(1, src_h / scale_divisor);
  for (int32_t y = 0; y < dst_h; ++y) {
    for (int32_t x = 0; x < dst_w; ++x) {
      uint32_t r = 0, g = 0, b = 0, a = 0, cnt = 0;
      for (int32_t dy = 0; dy < scale_divisor; ++dy) {
        const int32_t sy = std::min(src_h - 1, y * scale_divisor + dy);
        for (int32_t dx = 0; dx < scale_divisor; ++dx) {
          const int32_t sx = std::min(src_w - 1, x * scale_divisor + dx);
          const size_t s_idx = static_cast<size_t>(sy * src_w + sx) * 4;
          r += src_rgba[s_idx + 0];
          g += src_rgba[s_idx + 1];
          b += src_rgba[s_idx + 2];
          a += src_rgba[s_idx + 3];
          ++cnt;
        }
      }
      const size_t d_idx = static_cast<size_t>(y * dst_w + x) * 4;
      dst_rgba[d_idx + 0] = static_cast<uint8_t>(r / cnt);
      dst_rgba[d_idx + 1] = static_cast<uint8_t>(g / cnt);
      dst_rgba[d_idx + 2] = static_cast<uint8_t>(b / cnt);
      dst_rgba[d_idx + 3] = static_cast<uint8_t>(a / cnt);
    }
  }
  return dst_w * dst_h * 4;
}

DOCSUITE_EXPORT DocSuiteDedupReport docsuite_dedup_stream_hashes(
    const uint64_t* stream_hashes,
    const uint32_t* stream_sizes,
    int32_t count) {
  DocSuiteDedupReport report{count, 0, 0, 0};
  if (!stream_hashes || !stream_sizes || count <= 0) return report;
  std::unordered_set<uint64_t> seen;
  for (int32_t i = 0; i < count; ++i) {
    if (seen.insert(stream_hashes[i]).second) {
      report.unique_streams++;
    } else {
      report.duplicate_streams_removed++;
      report.bytes_saved += stream_sizes[i];
    }
  }
  return report;
}

}  // extern "C"
