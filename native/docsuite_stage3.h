#ifndef DOCSUITE_STAGE3_H
#define DOCSUITE_STAGE3_H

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
  int32_t page_count;
  int32_t format_code;  // 1=PDF, 2=DOCX, 3=XLSX, 4=PPTX, 5=EPUB, 6=TXT/MD/RTF
  int32_t status;       // 0=OK, <0=ERROR
} DocSuiteDocumentInfo;

typedef struct {
  uint8_t sha256[32];
  int32_t status;  // 0=OK, -1=INVALID_RANGE
} DocSuiteDigestResult;

typedef struct {
  uint8_t signature[512];
  int32_t signature_length;
  int32_t algorithm_code;  // 1=RSA4096_SHA256, 2=ECDSA_P384_SHA256
  int32_t status;          // 0=OK, <0=ERROR
} DocSuiteSignatureResult;

// ---------------------------------------------------------------------------
// Module 3: PDFium Tile Renderer (256x256px Zero-Copy Arena) & mmap Office
// ---------------------------------------------------------------------------
DOCSUITE_EXPORT void* docsuite_pdf_open(const char* file_path);
DOCSUITE_EXPORT void docsuite_pdf_close(void* doc_handle);
DOCSUITE_EXPORT int32_t docsuite_pdf_page_count(void* doc_handle);

// Renders a 256x256px RGBA tile at (page_index, tile_x, tile_y, scale) into
// pre-allocated zero-copy dst_rgba arena. Returns 0 on success, -2 if cancelled.
DOCSUITE_EXPORT int32_t docsuite_pdf_render_tile_rgba(
    void* doc_handle,
    int32_t page_index,
    int32_t tile_x,
    int32_t tile_y,
    int32_t tile_size,
    float scale,
    uint8_t* dst_rgba,
    void* cancel_token);

// Memory-mapped (mmap) zero-copy file reader for Office/EPUB/Text streaming
DOCSUITE_EXPORT void* docsuite_mmap_open(const char* file_path, size_t* out_size);
DOCSUITE_EXPORT void docsuite_mmap_close(void* mapped_ptr, size_t size);

// Extracts plain UTF-8 text from OOXML / EPUB XML buffer using pugixml
// (writes up to dst_capacity - 1 bytes, null-terminated, returns byte length).
DOCSUITE_EXPORT int32_t docsuite_office_extract_xml_text(
    const char* xml_data,
    size_t xml_length,
    char* dst_utf8,
    int32_t dst_capacity);

// ---------------------------------------------------------------------------
// Module 6: MbedTLS / RFC 6234 PDF /ByteRange SHA-256 & PKCS#12 Signing
// ---------------------------------------------------------------------------
DOCSUITE_EXPORT DocSuiteDigestResult docsuite_sha256_byterange(
    const uint8_t* pdf_bytes,
    size_t pdf_length,
    size_t offset1,
    size_t length1,
    size_t offset2,
    size_t length2);

DOCSUITE_EXPORT DocSuiteSignatureResult docsuite_sign_pkcs12_digest(
    const uint8_t sha256_digest[32],
    const uint8_t* key_der,
    size_t key_der_length,
    int32_t algorithm_code);

#ifdef __cplusplus
}
#endif

#endif  // DOCSUITE_STAGE3_H
