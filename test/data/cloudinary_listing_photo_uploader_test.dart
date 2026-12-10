import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nineach/data/cloudinary_listing_photo_uploader.dart';

void main() {
  test('rejects listing images larger than five megabytes', () {
    final photo = ListingPhotoUpload(
      bytes: Uint8List(maxListingPhotoBytes + 1),
      filename: 'bureau.jpg',
    );

    expect(photo.validationError, 'La photo ne doit pas dépasser 5 Mo.');
  });

  test(
    'returns the HTTPS URL supplied by Cloudinary after an upload',
    () async {
      final client = MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.host, 'api.cloudinary.com');
        expect(request.url.path, '/v1_1/mvck517c/image/upload');
        return http.Response(
          '{"secure_url":"https://res.cloudinary.com/mvck517c/image/upload/v1/nineach/listings/bureau.jpg"}',
          200,
        );
      });
      final uploader = CloudinaryListingPhotoUploader(client: client);

      final url = await uploader.upload(
        ListingPhotoUpload(
          bytes: Uint8List.fromList([0xFF, 0xD8, 0xFF]),
          filename: 'bureau.jpg',
        ),
      );

      expect(
        url,
        'https://res.cloudinary.com/mvck517c/image/upload/v1/nineach/listings/bureau.jpg',
      );
    },
  );

  test('does not accept a non-HTTPS URL from Cloudinary', () async {
    final client = MockClient(
      (_) async =>
          http.Response('{"secure_url":"http://example.test/image.jpg"}', 200),
    );
    final uploader = CloudinaryListingPhotoUploader(client: client);

    expect(
      () => uploader.upload(
        ListingPhotoUpload(
          bytes: Uint8List.fromList([0xFF, 0xD8, 0xFF]),
          filename: 'bureau.jpg',
        ),
      ),
      throwsA(isA<ListingPhotoUploadException>()),
    );
  });
}
