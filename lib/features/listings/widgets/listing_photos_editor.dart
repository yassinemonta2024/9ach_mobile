import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'package:nineach/core/theme/app_theme.dart';
import 'package:nineach/data/cloudinary_listing_photo_uploader.dart';
import 'package:nineach/models/models.dart';
import 'package:nineach/shared/widgets/action_feedback.dart';

/// One photo of a listing being edited: already online ([url], an HTTPS or
/// asset path) or just picked on the phone ([bytes], uploaded on save).
class EditablePhoto {
  const EditablePhoto.remote(String this.url) : bytes = null, name = '';
  const EditablePhoto.local({required Uint8List this.bytes, required this.name})
    : url = null;

  final String? url;
  final Uint8List? bytes;
  final String name;

  bool get isLocal => bytes != null;
}

/// Uploads the photos picked on the phone and returns every URL in order
/// (cover first). [onProgress] receives "2/3" style progress.
Future<List<String>> uploadListingPhotos(
  List<EditablePhoto> photos,
  CloudinaryListingPhotoUploader uploader, {
  void Function(int done, int total)? onProgress,
}) async {
  final total = photos.where((p) => p.isLocal).length;
  var done = 0;
  final urls = <String>[];
  for (final photo in photos) {
    if (!photo.isLocal) {
      urls.add(photo.url!);
      continue;
    }
    onProgress?.call(done, total);
    urls.add(
      await uploader.upload(
        ListingPhotoUpload(bytes: photo.bytes!, filename: photo.name),
      ),
    );
    done++;
  }
  onProgress?.call(done, total);
  return urls;
}

/// Horizontal strip of up to 5 photos with camera / gallery import.
class ListingPhotosEditor extends StatelessWidget {
  const ListingPhotosEditor({
    super.key,
    required this.photos,
    required this.onChanged,
    required this.picker,
    this.demoImages = const [],
    this.enabled = true,
  });

  final List<EditablePhoto> photos;
  final ValueChanged<List<EditablePhoto>> onChanged;
  final ImagePicker picker;

  /// Bundled images offered when the student has no photo at hand.
  final List<String> demoImages;
  final bool enabled;

  int get _free => Listing.maxListingPhotos - photos.length;

  /// Checks a picked file and adds it; returns an error message or null.
  static Future<String?> readPicked(
    XFile file,
    List<EditablePhoto> into,
  ) async {
    final bytes = await file.readAsBytes();
    final error = ListingPhotoUpload(
      bytes: bytes,
      filename: file.name,
    ).validationError;
    if (error != null) return error;
    into.add(EditablePhoto.local(bytes: bytes, name: file.name));
    return null;
  }

  Future<void> _pick(BuildContext context, ImageSource source) async {
    final next = [...photos];
    String? error;
    try {
      if (source == ImageSource.camera) {
        final shot = await picker.pickImage(
          source: ImageSource.camera,
          maxWidth: 1600,
          maxHeight: 1600,
          imageQuality: 85,
        );
        if (shot != null) error = await readPicked(shot, next);
      } else {
        final files = await picker.pickMultiImage(
          maxWidth: 1600,
          maxHeight: 1600,
          imageQuality: 85,
          limit: _free > 1 ? _free : null,
        );
        for (final file in files.take(_free)) {
          error = await readPicked(file, next) ?? error;
        }
        if (files.length > _free) {
          error = 'Seules les $_free premières photos ont été ajoutées.';
        }
      }
    } on Object catch (e) {
      debugPrint('Listing photos: picking failed: $e');
      error = source == ImageSource.camera
          ? 'Appareil photo indisponible. Choisis une photo dans la galerie.'
          : 'Impossible de lire cette photo. Réessaie avec une autre image.';
    }
    if (next.length != photos.length) onChanged(next);
    if (error != null && context.mounted) {
      showActionFeedback(
        context,
        message: error,
        tone: ActionFeedbackTone.error,
      );
    }
  }

  void _openAddSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        void choose(ImageSource source) {
          Navigator.pop(sheetContext);
          _pick(context, source);
        }

        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Ajouter des photos ($_free restante${_free > 1 ? 's' : ''})',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 14),
                FilledButton.tonalIcon(
                  onPressed: () => choose(ImageSource.camera),
                  icon: const Icon(Icons.photo_camera_outlined),
                  label: const Text('Prendre une photo'),
                ),
                const SizedBox(height: 10),
                FilledButton.tonalIcon(
                  onPressed: () => choose(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_outlined),
                  label: const Text('Choisir dans la galerie'),
                ),
                if (demoImages.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  const Text(
                    'OU UNE IMAGE DE DÉMONSTRATION',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 76,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: demoImages.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 10),
                      itemBuilder: (_, index) => InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () {
                          Navigator.pop(sheetContext);
                          onChanged([
                            ...photos,
                            EditablePhoto.remote(demoImages[index]),
                          ]);
                        },
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.asset(
                            demoImages[index],
                            width: 76,
                            height: 76,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SizedBox(
        height: 112,
        child: ListView(
          scrollDirection: Axis.horizontal,
          children: [
            for (var i = 0; i < photos.length; i++) ...[
              _PhotoTile(
                photo: photos[i],
                cover: i == 0,
                onRemove: enabled
                    ? () => onChanged([...photos]..removeAt(i))
                    : null,
                onMakeCover: enabled && i > 0
                    ? () => onChanged([
                        photos[i],
                        ...photos.where((p) => p != photos[i]),
                      ])
                    : null,
              ),
              const SizedBox(width: 10),
            ],
            if (_free > 0)
              _AddTile(
                empty: photos.isEmpty,
                onTap: enabled ? () => _openAddSheet(context) : null,
              ),
          ],
        ),
      ),
      const SizedBox(height: 8),
      Text(
        photos.isEmpty
            ? 'Ajoute jusqu’à ${Listing.maxListingPhotos} photos.'
            : '${photos.length}/${Listing.maxListingPhotos} photos · touche une '
                  'photo pour en faire la couverture.',
        style: const TextStyle(color: AppColors.muted, fontSize: 12),
      ),
    ],
  );
}

class _PhotoTile extends StatelessWidget {
  const _PhotoTile({
    required this.photo,
    required this.cover,
    this.onRemove,
    this.onMakeCover,
  });

  final EditablePhoto photo;
  final bool cover;
  final VoidCallback? onRemove;
  final VoidCallback? onMakeCover;

  @override
  Widget build(BuildContext context) {
    final url = photo.url ?? '';
    final Widget image = photo.isLocal
        ? Image.memory(photo.bytes!, fit: BoxFit.cover)
        : Uri.tryParse(url)?.hasScheme == true
        ? Image.network(
            url,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) =>
                const Icon(Icons.broken_image_outlined, color: AppColors.muted),
          )
        : Image.asset(url, fit: BoxFit.cover);
    return Semantics(
      image: true,
      label: cover ? 'Photo de couverture' : 'Photo de l’annonce',
      child: SizedBox(
        width: 112,
        height: 112,
        child: Stack(
          fit: StackFit.expand,
          children: [
            GestureDetector(
              onTap: onMakeCover,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: ColoredBox(color: AppColors.field, child: image),
              ),
            ),
            if (cover)
              Positioned(
                left: 6,
                bottom: 6,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.accent,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'Couverture',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            if (onRemove != null)
              Positioned(
                right: 2,
                top: 2,
                child: IconButton(
                  tooltip: 'Retirer la photo',
                  visualDensity: VisualDensity.compact,
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.black54,
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.close_rounded, size: 16),
                  onPressed: onRemove,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _AddTile extends StatelessWidget {
  const _AddTile({required this.empty, this.onTap});
  final bool empty;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Ajouter des photos',
    excludeSemantics: true,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Ink(
        width: empty ? 180 : 112,
        height: 112,
        decoration: BoxDecoration(
          color: AppColors.accentSoft,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.accent, width: 1.4),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.add_a_photo_outlined, color: AppColors.accentDark),
            const SizedBox(height: 6),
            Text(
              empty ? 'Ajouter des photos' : 'Ajouter',
              style: const TextStyle(
                color: AppColors.accentDark,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
