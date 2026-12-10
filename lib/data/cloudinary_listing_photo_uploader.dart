import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

const maxListingPhotoBytes = 5 * 1024 * 1024;

class ListingPhotoUpload {
  const ListingPhotoUpload({required this.bytes, required this.filename});

  final Uint8List bytes;
  final String filename;

  String? get validationError {
    if (bytes.isEmpty) return 'La photo sélectionnée est vide.';
    if (bytes.lengthInBytes > maxListingPhotoBytes) {
      return 'La photo ne doit pas dépasser 5 Mo.';
    }
    final extension = filename.split('.').last.toLowerCase();
    if (!const {'jpg', 'jpeg', 'png', 'webp'}.contains(extension)) {
      return 'Choisis une image JPG, PNG ou WebP.';
    }
    return null;
  }
}

class ListingPhotoUploadException implements Exception {
  const ListingPhotoUploadException(this.message);

  final String message;
}

/// Uploads listing images with Cloudinary's public unsigned-upload preset.
///
/// The cloud name and preset name identify an upload configuration; neither is
/// a secret. The Cloudinary API secret must never be included in this app.
class CloudinaryListingPhotoUploader {
  CloudinaryListingPhotoUploader({http.Client? client})
    : _client = client ?? http.Client();

  static const _cloudName = 'mvck517c';
  static const _uploadPreset = 'nineach_listing_images_v1';

  final http.Client _client;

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
              filename: photo.filename,
            ),
          );

    try {
      final response = await _client.send(request);
      final responseBody = await response.stream.bytesToString();
      final secureUrl = _secureUrlFrom(responseBody);
      if (response.statusCode < 200 ||
          response.statusCode >= 300 ||
          secureUrl == null) {
        throw const ListingPhotoUploadException(
          'Impossible d’envoyer la photo. Réessaie dans un instant.',
        );
      }
      return secureUrl;
    } on ListingPhotoUploadException {
      rethrow;
    } on Object {
      throw const ListingPhotoUploadException(
        'Impossible d’envoyer la photo. Vérifie ta connexion et réessaie.',
      );
    }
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
}
