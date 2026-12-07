import 'dart:typed_data';

import '../../annotations/domain/annotation_models.dart';

/// Supported PDF interactive form field types (AcroForms + static/dynamic XFA).
enum PdfFormFieldType {
  text,
  checkbox,
  radio,
  dropdown,
  signature,
  xfaDynamic,
}

class PdfFormField {
  const PdfFormField({
    required this.name,
    required this.type,
    required this.pageIndex,
    this.value = '',
    this.checked = false,
    this.options = const <String>[],
    this.requiredField = false,
    this.readOnly = false,
  });

  final String name;
  final PdfFormFieldType type;
  final int pageIndex;
  final String value;
  final bool checked;
  final List<String> options;
  final bool requiredField;
  final bool readOnly;

  PdfFormField copyWith({String? value, bool? checked}) {
    return PdfFormField(
      name: name,
      type: type,
      pageIndex: pageIndex,
      value: value ?? this.value,
      checked: checked ?? this.checked,
      options: options,
      requiredField: requiredField,
      readOnly: readOnly,
    );
  }
}

/// Wet-ink electronic signature capture source.
enum SignatureCaptureSource {
  drawnWetInk,
  typedCalligraphy,
  cameraScanned,
}

class ElectronicSignature {
  const ElectronicSignature({
    required this.id,
    required this.source,
    required this.signerName,
    this.strokes = const <List<InkPoint>>[],
    this.typedText,
    this.scannedRgba,
    required this.createdAt,
  });

  final String id;
  final SignatureCaptureSource source;
  final String signerName;
  final List<List<InkPoint>> strokes;
  final String? typedText;
  final Uint8List? scannedRgba;
  final DateTime createdAt;
}

/// Cryptographic digital signature algorithms backed by compiled MbedTLS.
enum SigningAlgorithm {
  rsa4096Sha256(1, 'RSA-4096 / SHA-256'),
  ecdsaP384Sha256(2, 'ECDSA P-384 / SHA-256');

  const SigningAlgorithm(this.nativeCode, this.label);
  final int nativeCode;
  final String label;
}

class Pkcs12CertificateInfo {
  const Pkcs12CertificateInfo({
    required this.subjectCommonName,
    required this.issuerCommonName,
    required this.serialHex,
    required this.fingerprintSha256,
    required this.validFrom,
    required this.validTo,
    required this.algorithm,
  });

  final String subjectCommonName;
  final String issuerCommonName;
  final String serialHex;
  final String fingerprintSha256;
  final DateTime validFrom;
  final DateTime validTo;
  final SigningAlgorithm algorithm;

  bool isValidAt(DateTime instant) =>
      !instant.isBefore(validFrom) && !instant.isAfter(validTo);
}

/// PDF `/ByteRange [offset1 length1 offset2 length2]` excluding `/Contents <...>`.
class PdfByteRange {
  const PdfByteRange({
    required this.offset1,
    required this.length1,
    required this.offset2,
    required this.length2,
  });

  final int offset1;
  final int length1;
  final int offset2;
  final int length2;

  String toPdfArray() => '[$offset1 $length1 $offset2 $length2]';
}

/// RFC 3161 Time-Stamp Protocol (TSP) token metadata bound to the document digest.
class Rfc3161TimestampToken {
  const Rfc3161TimestampToken({
    required this.tsaUrl,
    required this.nonceHex,
    required this.digestSha256Hex,
    required this.requestDerBytes,
    required this.timestampUtc,
  });

  final String tsaUrl;
  final String nonceHex;
  final String digestSha256Hex;
  final Uint8List requestDerBytes;
  final DateTime timestampUtc;
}

class CryptographicSignatureResult {
  const CryptographicSignatureResult({
    required this.byteRange,
    required this.sha256Hex,
    required this.cmsSignatureBytes,
    required this.certificate,
    this.timestampToken,
    required this.signedAtUtc,
  });

  final PdfByteRange byteRange;
  final String sha256Hex;
  final Uint8List cmsSignatureBytes;
  final Pkcs12CertificateInfo certificate;
  final Rfc3161TimestampToken? timestampToken;
  final DateTime signedAtUtc;
}
