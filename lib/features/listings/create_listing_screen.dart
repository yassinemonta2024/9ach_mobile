import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'package:nineach/core/theme/app_theme.dart';
import 'package:nineach/core/utils/formatters.dart';
import 'package:nineach/core/utils/validators.dart';
import 'package:nineach/data/auth.dart';
import 'package:nineach/data/categories.dart';
import 'package:nineach/data/cloudinary_listing_photo_uploader.dart';
import 'package:nineach/data/listings.dart';
import 'package:nineach/features/listings/widgets/listing_photos_editor.dart';
import 'package:nineach/models/models.dart';
import 'package:nineach/shared/widgets/action_feedback.dart';

class CreateListingScreen extends StatefulWidget {
  const CreateListingScreen({super.key});

  @override
  State<CreateListingScreen> createState() => _CreateListingScreenState();
}

class _CreateListingScreenState extends State<CreateListingScreen> {
  static const images = [
    'assets/images/algorithmics_notes.png',
    'assets/images/calculator_notebook.png',
    'assets/images/laptop_bundle.png',
    'assets/images/desk_lamp.png',
  ];

  // Chapitre 3 §3.4: the key gives access to the Form to call validate().
  final _formKey = GlobalKey<FormState>();
  final _imagePicker = ImagePicker();
  final _photoUploader = CloudinaryListingPhotoUploader();
  // One subscription for the whole screen: the category chips and the
  // publish button both read it, and the lazy ListView rebuilds them.
  StreamSubscription<List<MarketplaceCategory>>? _categoriesSubscription;
  List<MarketplaceCategory>? _categories;
  bool _categoriesOffline = false;
  final title = TextEditingController();
  final description = TextEditingController();
  final amount = TextEditingController();
  final _location = TextEditingController();
  String category = 'Fournitures';
  ListingCondition condition = ListingCondition.good;
  List<EditablePhoto> _photos = [];
  bool negotiable = true;
  bool _publishing = false;

  /// "Envoi des photos 1/3…" while uploading, null otherwise.
  String? _uploadProgress;

  @override
  void initState() {
    super.initState();
    _categoriesSubscription = watchActiveCategories().listen(
      (value) => setState(() {
        _categories = value;
        _categoriesOffline = false;
      }),
      onError: (_) => setState(() => _categoriesOffline = true),
    );
    _recoverLostPhoto();
    _prefillLocation();
  }

  /// The meeting place starts as the seller's profile location.
  Future<void> _prefillLocation() async {
    try {
      final profile = await fetchMyProfile();
      final place = (profile['location'] as String? ?? '').trim();
      if (mounted && _location.text.isEmpty) _location.text = place;
    } on Object {
      // Not signed in (tests) or offline: the seller types it.
    }
  }

  /// Android may close the app while the gallery is open (low memory); the
  /// chosen photo is then delivered on the next start instead of to
  /// pickImage. Without this, the choice is silently lost.
  Future<void> _recoverLostPhoto() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      final lost = await _imagePicker.retrieveLostData();
      final files = lost.files ?? [?lost.file];
      if (lost.isEmpty || files.isEmpty) return;
      final next = [..._photos];
      for (final file in files.take(Listing.maxListingPhotos - next.length)) {
        await ListingPhotosEditor.readPicked(file, next);
      }
      if (mounted) setState(() => _photos = next);
    } on Object catch (error) {
      debugPrint('Listing photo: lost data not recovered: $error');
    }
  }

  @override
  void dispose() {
    _categoriesSubscription?.cancel();
    title.dispose();
    description.dispose();
    amount.dispose();
    _location.dispose();
    super.dispose();
  }

  Widget _categoryPicker() => Builder(
    builder: (context) {
      final categories =
          _categories ??
          defaultCategoryNames
              .map((name) => MarketplaceCategory(name: name, isActive: true))
              .toList();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_categoriesOffline)
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text(
                'Catégories hors ligne : les catégories par défaut sont affichées.',
                style: TextStyle(color: AppColors.muted, fontSize: 12),
              ),
            ),
          if (categories.isEmpty)
            const Text('Aucune catégorie active pour le moment.')
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: categories
                  .map(
                    (value) => ChoiceChip(
                      label: Text(value.name),
                      selected: category == value.name,
                      onSelected: (_) => setState(() => category = value.name),
                      selectedColor: AppColors.accent,
                      labelStyle: TextStyle(
                        color: category == value.name
                            ? Colors.white
                            : AppColors.ink,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  )
                  .toList(),
            ),
        ],
      );
    },
  );

  Widget _publishButton() => Builder(
    builder: (context) {
      final categories =
          _categories?.map((value) => value.name).toList() ??
          defaultCategoryNames;
      final ready = !_publishing && categories.contains(category);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FilledButton.icon(
            onPressed: ready ? publish : null,
            icon: _publishing
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.publish_rounded),
            label: Text(
              _uploadProgress ??
                  (_publishing ? 'PUBLICATION…' : 'PUBLIER MON ANNONCE'),
            ),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.green,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(58),
              disabledBackgroundColor: AppColors.muted.withValues(alpha: .16),
              disabledForegroundColor: AppColors.muted,
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: ready ? () => publish(asDraft: true) : null,
            icon: const Icon(Icons.edit_note_rounded),
            label: const Text('ENREGISTRER EN BROUILLON'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(50),
            ),
          ),
        ],
      );
    },
  );

  /// Shows the listing as buyers will see it, before publishing.
  Future<void> _showPreview() async {
    final priceValue = parsePrice(amount.text);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheet) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: .85,
        maxChildSize: .95,
        builder: (context, scroll) => ListView(
          controller: scroll,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          children: [
            const Text(
              'APERÇU',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: AspectRatio(
                aspectRatio: 4 / 3,
                child: ColoredBox(
                  color: AppColors.field,
                  child: _photos.isEmpty
                      ? const Center(child: Text('Aucune photo pour le moment'))
                      : PageView(
                          children: [
                            for (final photo in _photos)
                              photo.bytes != null
                                  ? Image.memory(
                                      photo.bytes!,
                                      fit: BoxFit.cover,
                                    )
                                  : photo.url!.startsWith('http')
                                  ? Image.network(photo.url!, fit: BoxFit.cover)
                                  : Image.asset(photo.url!, fit: BoxFit.cover),
                          ],
                        ),
                ),
              ),
            ),
            if (_photos.length > 1)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  '${_photos.length} photos · glisse pour les voir',
                  style: const TextStyle(color: AppColors.muted, fontSize: 12),
                ),
              ),
            const SizedBox(height: 14),
            Text(
              priceValue == null ? 'Prix à définir' : price(priceValue),
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 4),
            Text(
              title.text.trim().isEmpty ? 'Titre de l’annonce' : title.text,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                Chip(label: Text(category)),
                Chip(label: Text(conditionLabel(condition))),
                if (_location.text.trim().isNotEmpty)
                  Chip(
                    avatar: const Icon(Icons.location_on_outlined, size: 16),
                    label: Text(_location.text.trim()),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              description.text.trim().isEmpty
                  ? 'Pas encore de description.'
                  : description.text.trim(),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () => Navigator.pop(sheet),
              child: const Text('Continuer la modification'),
            ),
          ],
        ),
      ),
    );
  }

  /// Publishes the listing, or saves it in « Mes annonces › Brouillons » when
  /// [asDraft] is true.
  Future<void> publish({bool asDraft = false}) async {
    // Runs every validator; each invalid field shows its own message.
    if (!_formKey.currentState!.validate()) return;
    if (_publishing) return;
    if (_photos.isEmpty) {
      showActionFeedback(
        context,
        message: 'Ajoute au moins une photo de ton article.',
        tone: ActionFeedbackTone.error,
      );
      return;
    }
    setState(() => _publishing = true);
    try {
      if (FirebaseAuth.instance.currentUser == null) {
        throw const AuthException('Connecte-toi pour publier une annonce.');
      }
      if (!await isActiveCategory(category)) {
        throw const AuthException(
          'Choisis une catégorie active pour cette annonce.',
        );
      }
      final List<String> imageUrls;
      try {
        imageUrls = await uploadListingPhotos(
          _photos,
          _photoUploader,
          onProgress: (done, total) {
            if (!mounted || total == 0) return;
            setState(
              () => _uploadProgress = total == 1
                  ? 'ENVOI DE LA PHOTO…'
                  : 'ENVOI DES PHOTOS ${done + 1 > total ? total : done + 1}/$total…',
            );
          },
        );
      } finally {
        if (mounted) setState(() => _uploadProgress = null);
      }
      await createListing(
        title: title.text,
        priceTnd: parsePrice(amount.text)!,
        category: category,
        condition: condition,
        description: description.text.trim().isEmpty
            ? 'Annonce ajoutée depuis 9ach!'
            : description.text,
        imageUrls: imageUrls,
        location: _location.text,
        asDraft: asDraft,
      );
      if (!mounted) return;
      // No reload needed: the feed listens to Firestore and updates itself.
      showActionFeedback(
        context,
        message: asDraft
            ? 'Brouillon enregistré dans « Mes annonces ».'
            : 'Ton annonce est maintenant en ligne.',
        tone: ActionFeedbackTone.success,
      );
      setState(() {
        title.clear();
        description.clear();
        amount.clear();
        category = 'Fournitures';
        _prefillLocation();
        condition = ListingCondition.good;
        _photos = [];
        negotiable = true;
      });
    } on ListingPhotoUploadException catch (error) {
      if (!mounted) return;
      showActionFeedback(
        context,
        message: error.message,
        tone: ActionFeedbackTone.error,
      );
    } on AuthException catch (error) {
      if (!mounted) return;
      showActionFeedback(
        context,
        message: error.message,
        tone: ActionFeedbackTone.error,
      );
    } on FirebaseException catch (error) {
      debugPrint('Publish listing: Firestore ${error.code}: ${error.message}');
      if (!mounted) return;
      showActionFeedback(
        context,
        message: error.code == 'permission-denied'
            ? 'Publication refusée par le serveur (règles Firestore).'
            : 'Impossible de vérifier la catégorie ou publier l’annonce.',
        tone: ActionFeedbackTone.error,
      );
    } on Object catch (error) {
      debugPrint('Publish listing failed: $error');
      if (!mounted) return;
      showActionFeedback(
        context,
        message: 'Impossible de publier l’annonce. Réessaie dans un instant.',
        tone: ActionFeedbackTone.error,
      );
    } finally {
      if (mounted) setState(() => _publishing = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 118),
          children: [
            Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'NOUVELLE ANNONCE',
                        style: TextStyle(
                          fontSize: 25,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -.8,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Mets ton article en ligne en quelques minutes.',
                        style: TextStyle(color: AppColors.muted),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.field,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.edit_note_rounded, size: 18),
                      SizedBox(width: 5),
                      Text(
                        'Brouillon',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            _ComposerPanel(
              title: 'PHOTOS',
              subtitle: 'Jusqu’à 5 photos. La première sert de couverture.',
              child: ListingPhotosEditor(
                photos: _photos,
                picker: _imagePicker,
                demoImages: images,
                enabled: !_publishing,
                onChanged: (photos) => setState(() => _photos = photos),
              ),
            ),
            const SizedBox(height: 18),
            _ComposerPanel(
              title: 'LES ESSENTIELS',
              child: Column(
                children: [
                  TextFormField(
                    controller: title,
                    onChanged: (_) => setState(() {}),
                    validator: validateTitle,
                    maxLength: 70,
                    decoration: const InputDecoration(
                      hintText: 'Ex. Calculatrice Casio scientifique',
                      labelText: 'Titre de l’annonce',
                      counterText: '',
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Text(
                      '${title.text.length}/70',
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Catégorie',
                      style: TextStyle(fontWeight: FontWeight.w900),
                    ),
                  ),
                  const SizedBox(height: 10),
                  _categoryPicker(),
                ],
              ),
            ),
            const SizedBox(height: 18),
            _ComposerPanel(
              title: 'PRIX ET ÉTAT',
              child: Column(
                children: [
                  TextFormField(
                    controller: amount,
                    validator: validatePrice,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Prix',
                      hintText: '0',
                      suffixText: 'TND',
                      prefixIcon: Icon(Icons.payments_outlined),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'État de l’article',
                      style: TextStyle(fontWeight: FontWeight.w900),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: ListingCondition.values
                        .map(
                          (value) => ChoiceChip(
                            label: Text(conditionLabel(value)),
                            selected: condition == value,
                            onSelected: (_) =>
                                setState(() => condition = value),
                            selectedColor: AppColors.accent,
                            labelStyle: TextStyle(
                              color: condition == value
                                  ? Colors.white
                                  : AppColors.ink,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 12),
                  Material(
                    color: Colors.transparent,
                    child: SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Prix négociable',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                      subtitle: const Text(
                        'Les acheteurs peuvent faire une offre.',
                      ),
                      value: negotiable,
                      activeTrackColor: AppColors.accent,
                      onChanged: (value) => setState(() => negotiable = value),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            _ComposerPanel(
              title: 'DESCRIPTION',
              child: Column(
                children: [
                  TextFormField(
                    controller: description,
                    onChanged: (_) => setState(() {}),
                    validator: validateOptionalDescription,
                    maxLines: 5,
                    maxLength: 500,
                    decoration: const InputDecoration(
                      hintText: 'Décris l’état, les détails inclus et ce que l’acheteur doit savoir.',
                      alignLabelWithHint: true,
                      counterText: '',
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Text(
                      '${description.text.length}/500',
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            _ComposerPanel(
              title: 'LOCALISATION',
              subtitle: 'Lieu de remise : choisis un endroit public du campus.',
              child: TextFormField(
                controller: _location,
                maxLength: 120,
                textCapitalization: TextCapitalization.words,
                validator: (value) => (value ?? '').trim().isEmpty
                    ? 'Indique où remettre l’article.'
                    : null,
                decoration: const InputDecoration(
                  labelText: 'Ville, quartier ou campus',
                  hintText: 'Ex. El Manar, INSAT, La Marsa',
                  prefixIcon: Icon(Icons.location_on_outlined),
                  counterText: '',
                ),
              ),
            ),
            const SizedBox(height: 18),
            OutlinedButton.icon(
              onPressed: _publishing ? null : _showPreview,
              icon: const Icon(Icons.visibility_outlined),
              label: const Text('APERÇU AVANT PUBLICATION'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
            ),
            const SizedBox(height: 22),
            _publishButton(),
            const SizedBox(height: 10),
            const Text(
              'Tu pourras modifier ou retirer ton annonce depuis ton profil.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.muted, fontSize: 12),
            ),
          ],
        ),
      ),
    ),
  );
}

class _ComposerPanel extends StatelessWidget {
  const _ComposerPanel({
    required this.title,
    this.subtitle,
    required this.child,
  });

  final String title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(24),
      boxShadow: [
        BoxShadow(
          color: AppColors.accent.withValues(alpha: .08),
          blurRadius: 18,
          offset: const Offset(0, 8),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 4),
          Text(
            subtitle!,
            style: const TextStyle(color: AppColors.muted, fontSize: 13),
          ),
        ],
        const SizedBox(height: 14),
        child,
      ],
    ),
  );
}
