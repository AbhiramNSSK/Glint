#ifndef DOCSUITE_STAGE4_H
#define DOCSUITE_STAGE4_H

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
  float x0;
  float y0;
  float x1;
  float y1;
} DocSuiteRectF;

typedef struct {
  int32_t excised_glyph_ops;
  int32_t output_length;
  int32_t status;  // 0=OK, <0=ERROR
} DocSuiteRedactionResult;

typedef struct {
  int32_t original_streams;
  int32_t unique_streams;
  int32_t duplicate_streams_removed;
  size_t bytes_saved;
} DocSuiteDedupReport;

// ---------------------------------------------------------------------------
// Module 4: True Content-Stream Redaction, Metadata Scrubbing & AES-256
// ---------------------------------------------------------------------------
DOCSUITE_EXPORT DocSuiteRedactionResult docsuite_redact_content_stream(
    const char* src_stream,
    size_t src_length,
    DocSuiteRectF redact_box,
    char* dst_stream,
    int32_t dst_capacity);

DOCSUITE_EXPORT int32_t docsuite_scrub_pdf_metadata(
    const char* src_pdf,
    size_t src_length,
    char* dst_pdf,
    int32_t dst_capacity);

DOCSUITE_EXPORT int32_t docsuite_aes256_cbc_encrypt(
    const uint8_t key32[32],
    const uint8_t iv16[16],
    const uint8_t* plaintext,
    size_t plaintext_length,
    uint8_t* ciphertext,
    size_t ciphertext_capacity);

DOCSUITE_EXPORT int32_t docsuite_aes256_cbc_decrypt(
    const uint8_t key32[32],
    const uint8_t iv16[16],
    const uint8_t* ciphertext,
    size_t ciphertext_length,
    uint8_t* plaintext,
    size_t plaintext_capacity);

// ---------------------------------------------------------------------------
// Module 7: Smart PDF Compression — Downsampling & XObject/Font Deduplication
// ---------------------------------------------------------------------------
DOCSUITE_EXPORT int32_t docsuite_downsample_rgba(
    const uint8_t* src_rgba,
    int32_t src_w,
    int32_t src_h,
    int32_t scale_divisor,
    uint8_t* dst_rgba);

DOCSUITE_EXPORT DocSuiteDedupReport docsuite_dedup_stream_hashes(
    const uint64_t* stream_hashes,
    const uint32_t* stream_sizes,
    int32_t count);

#ifdef __cplusplus
}
#endif

#endif  // DOCSUITE_STAGE4_H
