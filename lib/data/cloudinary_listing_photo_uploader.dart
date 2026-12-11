import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Cloudinary's own limit for an image on the free plan.
const maxListingPhotoBytes = 10 * 1024 * 1024;

/// Image formats accepted for a listing photo.
enum ListingPhotoFormat { jpg, png, webp, heic }

/// Recognises the image from its first bytes ("magic number"), never from
/// the file name: on Android the gallery often returns names without an
/// extension (e.g. `scaled_1000034567`), and many phones save HEIC photos.
ListingPhotoFormat? detectListingPhotoFormat(Uint8List bytes) {
  bool at(int offset, List<int> signature) {
    if (bytes.length < offset + signature.length) return false;
    for (var i = 0; i < signature.length; i++) {
      if (bytes[offset + i] != signature[i]) return false;
    }
    return true;
  }

  if (at(0, const [0xFF, 0xD8, 0xFF])) return ListingPhotoFormat.jpg;
  if (at(0, const [0x89, 0x50, 0x4E, 0x47])) return ListingPhotoFormat.png;
  // "RIFF" .... "WEBP"
  if (at(0, const [0x52, 0x49, 0x46, 0x46]) &&
      at(8, const [0x57, 0x45, 0x42, 0x50])) {
    return ListingPhotoFormat.webp;
  }
  // ISO-BMFF "ftyp" box with an HEIF brand (heic, heix, mif1, msf1…).
  if (at(4, const [0x66, 0x74, 0x79, 0x70]) && bytes.length >= 12) {
    final brand = String.fromCharCodes(bytes.sublist(8, 12));
    if (const {
      'heic',
      'heix',
      'hevc',
      'hevx',
      'mif1',
      'msf1',
      'heif',
    }.contains(brand)) {
      return ListingPhotoFormat.heic;
    }
  }
  return null;
}

class ListingPhotoUpload {
  const ListingPhotoUpload({required this.bytes, required this.filename});

  final Uint8List bytes;
  final String filename;

  ListingPhotoFormat? get format => detectListingPhotoFormat(bytes);

  String? get validationError {
    if (bytes.isEmpty) return 'La photo sélectionnée est vide.';
    if (bytes.lengthInBytes > maxListingPhotoBytes) {
      return 'La photo ne doit pas dépasser 10 Mo.';
    }
    if (format == null) return 'Choisis une image JPG, PNG, WebP ou HEIC.';
    return null;
  }

  /// The file name sent to Cloudinary, with the extension of the real format.
  String get uploadFilename {
    final name = filename.split(RegExp(r'[/\\]')).last;
    final dot = name.lastIndexOf('.');
    final base = (dot > 0 ? name.substring(0, dot) : name).trim();
    return '${base.isEmpty ? 'annonce' : base}.${format?.name ?? 'jpg'}';
  }
}

class ListingPhotoUploadException implements Exception {
  const ListingPhotoUploadException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Uploads listing images with Cloudinary's public unsigned-upload preset.
///
/// The cloud name and preset name identify an upload configuration; neither is
/// a secret. The Cloudinary API secret must never be included in this app.
class CloudinaryListingPhotoUploader {
  CloudinaryListingPhotoUploader({
    http.Client? client,
    this.timeout = const Duration(seconds: 45),
  }) : _client = client ?? http.Client();

  static const _cloudName = 'mvck517c';
  static const _uploadPreset = 'nineach_listing_images_v1';

  final http.Client _client;
  final Duration timeout;

  Future<String> upload(ListingPhotoUpload photo) async {
    final validationError = photo.validationError;
    if (validationError != null) {
      throw ListingPhotoUploadException(validationError);
    }

    final request =
        http.MultipartRequest(
            'POST',
            Uri.https('api.cloudinary.com', '/v1_1/$_cloudName/image/upload'),
          )
          ..fields['upload_preset'] = _uploadPreset
          ..files.add(
            http.MultipartFile.fromBytes(
              'file',
              photo.bytes,
              filename: photo.uploadFilename,
            ),
          );

    final http.StreamedResponse response;
    final String responseBody;
    try {
      response = await _client.send(request).timeout(timeout);
      responseBody = await response.stream.bytesToString().timeout(timeout);
    } on TimeoutException {
      throw const ListingPhotoUploadException(
        'L’envoi de la photo prend trop de temps. Vérifie ta connexion et '
        'réessaie.',
      );
    } on Object catch (error) {
      debugPrint('Cloudinary upload: network error: $error');
      throw const ListingPhotoUploadException(
        'Impossible d’envoyer la photo. Vérifie ta connexion et réessaie.',
      );
    }

    final secureUrl = _secureUrlFrom(responseBody);
    if (response.statusCode < 200 ||
        response.statusCode >= 300 ||
        secureUrl == null) {
      // Cloudinary explains the refusal in {"error":{"message":…}}.
      debugPrint(
        'Cloudinary upload refused (${response.statusCode}): '
        '${_errorMessageFrom(responseBody) ?? responseBody}',
      );
      throw const ListingPhotoUploadException(
        'Cloudinary a refusé la photo. Réessaie avec une autre image.',
      );
    }
    // HEIC is not displayed by every Android version: ask Cloudinary to
    // deliver the stored photo as JPEG instead.
    return photo.format == ListingPhotoFormat.heic
        ? _asJpeg(secureUrl)
        : secureUrl;
  }

  String? _secureUrlFrom(String responseBody) {
    try {
      final payload = jsonDecode(responseBody);
      final url = payload is Map<String, dynamic>
          ? payload['secure_url']
          : null;
      final uri = url is String ? Uri.tryParse(url) : null;
      if (uri == null || !uri.isScheme('https') || uri.host.isEmpty) {
        return null;
      }
      return uri.toString();
    } on FormatException {
      return null;
    }
  }

  String? _errorMessageFrom(String responseBody) {
    try {
      final payload = jsonDecode(responseBody);
      final error = payload is Map<String, dynamic> ? payload['error'] : null;
      final message = error is Map<String, dynamic> ? error['message'] : null;
      return message is String ? message : null;
    } on FormatException {
      return null;
    }
  }

  static String _asJpeg(String url) {
    final dot = url.lastIndexOf('.');
    final slash = url.lastIndexOf('/');
    return dot > slash ? '${url.substring(0, dot)}.jpg' : '$url.jpg';
  }
}
