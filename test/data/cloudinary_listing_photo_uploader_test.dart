import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nineach/data/cloudinary_listing_photo_uploader.dart';

final _jpeg = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 0, 0x10]);
final _png = Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A]);
final _webp = Uint8List.fromList('RIFF\x00\x00\x00\x00WEBPVP8 '.codeUnits);
final _heic = Uint8List.fromList('\x00\x00\x00\x18ftypheic\x00\x00\x00\x00'
    .codeUnits);

void main() {
  test('rejects listing images larger than ten megabytes', () {
    final photo = ListingPhotoUpload(
      bytes: Uint8List(maxListingPhotoBytes + 1)..setAll(0, _jpeg),
      filename: 'bureau.jpg',
    );
    expect(photo.validationError, 'La photo ne doit pas dépasser 10 Mo.');
  });

  test('recognises the format from the bytes, not the name', () {
    expect(detectListingPhotoFormat(_jpeg), ListingPhotoFormat.jpg);
    expect(detectListingPhotoFormat(_png), ListingPhotoFormat.png);
    expect(detectListingPhotoFormat(_webp), ListingPhotoFormat.webp);
    expect(detectListingPhotoFormat(_heic), ListingPhotoFormat.heic);
    expect(
      detectListingPhotoFormat(Uint8List.fromList('%PDF-1.7'.codeUnits)),
      isNull,
    );
  });

  test('an Android name without extension is accepted and fixed', () {
    final photo = ListingPhotoUpload(
      bytes: _jpeg,
      filename: 'scaled_1000034567',
    );
    expect(photo.validationError, isNull);
    expect(photo.uploadFilename, 'scaled_1000034567.jpg');
    // A wrong extension is replaced by the real format.
    expect(
      ListingPhotoUpload(bytes: _png, filename: 'IMG_1.jpg').uploadFilename,
      'IMG_1.png',
    );
  });

  test('a file that is not an image is refused before any upload', () {
    final photo = ListingPhotoUpload(
      bytes: Uint8List.fromList('%PDF-1.7'.codeUnits),
      filename: 'cours.jpg',
    );
    expect(photo.validationError, 'Choisis une image JPG, PNG, WebP ou HEIC.');
  });

  test(
    'returns the HTTPS URL supplied by Cloudinary after an upload',
    () async {
      final client = MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.host, 'api.cloudinary.com');
        expect(request.url.path, '/v1_1/mvck517c/image/upload');
        expect(request.headers['content-type'], startsWith('multipart/'));
        return http.Response(
          '{"secure_url":"https://res.cloudinary.com/mvck517c/image/upload/v1/nineach/listings/bureau.jpg"}',
          200,
        );
      });
      final uploader = CloudinaryListingPhotoUploader(client: client);

      final url = await uploader.upload(
        ListingPhotoUpload(bytes: _jpeg, filename: 'scaled_1000034567'),
      );

      expect(
        url,
        'https://res.cloudinary.com/mvck517c/image/upload/v1/nineach/listings/bureau.jpg',
      );
    },
  );

  test('a HEIC photo is delivered as JPEG', () async {
    final client = MockClient(
      (_) async => http.Response(
        '{"secure_url":"https://res.cloudinary.com/mvck517c/image/upload/v1/abc.heic"}',
        200,
      ),
    );
    final url = await CloudinaryListingPhotoUploader(
      client: client,
    ).upload(ListingPhotoUpload(bytes: _heic, filename: 'IMG_0042.HEIC'));
    expect(url, 'https://res.cloudinary.com/mvck517c/image/upload/v1/abc.jpg');
  });

  test('a Cloudinary refusal becomes a French message', () async {
    final client = MockClient(
      (_) async => http.Response(
        '{"error":{"message":"Upload preset not found"}}',
        400,
      ),
    );
    expect(
      () => CloudinaryListingPhotoUploader(
        client: client,
      ).upload(ListingPhotoUpload(bytes: _jpeg, filename: 'a.jpg')),
      throwsA(
        isA<ListingPhotoUploadException>().having(
          (e) => e.message,
          'message',
          contains('Cloudinary a refusé'),
        ),
      ),
    );
  });

  test('a stalled connection times out instead of spinning forever', () async {
    final client = MockClient((_) => Completer<http.Response>().future);
    expect(
      () => CloudinaryListingPhotoUploader(
        client: client,
        timeout: const Duration(milliseconds: 50),
      ).upload(ListingPhotoUpload(bytes: _jpeg, filename: 'a.jpg')),
      throwsA(
        isA<ListingPhotoUploadException>().having(
          (e) => e.message,
          'message',
          contains('trop de temps'),
        ),
      ),
    );
  });

  test('does not accept a non-HTTPS URL from Cloudinary', () async {
    final client = MockClient(
      (_) async =>
          http.Response('{"secure_url":"http://example.test/image.jpg"}', 200),
    );
    final uploader = CloudinaryListingPhotoUploader(client: client);

    expect(
      () => uploader.upload(
        ListingPhotoUpload(bytes: _jpeg, filename: 'bureau.jpg'),
      ),
      throwsA(isA<ListingPhotoUploadException>()),
    );
  });
}
