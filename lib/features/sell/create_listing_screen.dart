import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import 'package:nineach/core/theme/app_theme.dart';
import 'package:nineach/core/utils/formatters.dart';
import 'package:nineach/core/utils/validators.dart';
import 'package:nineach/data/auth.dart';
import 'package:nineach/data/categories.dart';
import 'package:nineach/data/cloudinary_listing_photo_uploader.dart';
import 'package:nineach/data/listings.dart';
import 'package:nineach/models/models.dart';
import 'package:nineach/state/app_controller.dart';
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
  late final _activeCategories = watchActiveCategories();
  final title = TextEditingController();
  final description = TextEditingController();
  final amount = TextEditingController();
  String category = 'Fournitures';
  ListingCondition condition = ListingCondition.good;
  String image = images.first;
  Uint8List? _selectedPhotoBytes;
  String? _selectedPhotoName;
  bool negotiable = true;
  bool _publishing = false;

  @override
  void dispose() {
    title.dispose();
    description.dispose();
    amount.dispose();
    super.dispose();
  }

  Widget _categoryPicker() => StreamBuilder<List<MarketplaceCategory>>(
    stream: _activeCategories,
    builder: (context, snapshot) {
      final categories =
          snapshot.data ??
          defaultCategoryNames
              .map((name) => MarketplaceCategory(name: name, isActive: true))
              .toList();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (snapshot.hasError)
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

  Widget _publishButton() => StreamBuilder<List<MarketplaceCategory>>(
    stream: _activeCategories,
    builder: (context, snapshot) {
      final categories =
          snapshot.data?.map((value) => value.name).toList() ??
          defaultCategoryNames;
      return FilledButton.icon(
        onPressed: !_publishing && categories.contains(category)
            ? publish
            : null,
        icon: const Icon(Icons.publish_rounded),
        label: const Text('PUBLIER MON ANNONCE'),
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.green,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(58),
          disabledBackgroundColor: AppColors.muted.withValues(alpha: .16),
          disabledForegroundColor: AppColors.muted,
        ),
      );
    },
  );

  void chooseImage() {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'CHOISIR UNE PHOTO',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 6),
              const Text('Choisis une image pour ton annonce.'),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton.tonalIcon(
                  onPressed: () => _pickPhoto(sheetContext),
                  icon: const Icon(Icons.upload_file_outlined),
                  label: const Text('Importer depuis l’appareil'),
                ),
              ),
              if (_selectedPhotoName != null) ...[
                const SizedBox(height: 10),
                Text(
                  'Photo sélectionnée : $_selectedPhotoName',
                  style: const TextStyle(color: AppColors.muted, fontSize: 12),
                ),
              ],
              const SizedBox(height: 18),
              const Text(
                'OU CHOISIR UNE IMAGE DE DÉMONSTRATION',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 96,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: images.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (_, index) => InkWell(
                    onTap: () {
                      setState(() {
                        image = images[index];
                        _selectedPhotoBytes = null;
                        _selectedPhotoName = null;
                      });
                      Navigator.pop(sheetContext);
                    },
                    borderRadius: BorderRadius.circular(16),
                    child: Ink(
                      width: 96,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: image == images[index]
                              ? AppColors.accent
                              : Colors.transparent,
                          width: 3,
                        ),
                        image: DecorationImage(
                          image: AssetImage(images[index]),
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickPhoto(BuildContext sheetContext) async {
    try {
      final pickedPhoto = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 85,
      );
      if (pickedPhoto == null) return;

      final bytes = await pickedPhoto.readAsBytes();
      final photo = ListingPhotoUpload(
        bytes: bytes,
        filename: pickedPhoto.name,
      );
      final validationError = photo.validationError;
      if (!mounted) return;
      if (validationError != null) {
        showActionFeedback(
          context,
          message: validationError,
          tone: ActionFeedbackTone.error,
        );
        return;
      }

      setState(() {
        _selectedPhotoBytes = bytes;
        _selectedPhotoName = pickedPhoto.name;
      });
      if (sheetContext.mounted) Navigator.pop(sheetContext);
    } on Object {
      if (!mounted) return;
      showActionFeedback(
        context,
        message:
            'Impossible de lire cette photo. Réessaie avec une autre image.',
        tone: ActionFeedbackTone.error,
      );
    }
  }

  Future<void> publish() async {
    // Runs every validator; each invalid field shows its own message.
    if (!_formKey.currentState!.validate()) return;
    if (_publishing) return;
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
      var imageUrl = image;
      if (_selectedPhotoBytes != null) {
        imageUrl = await _photoUploader.upload(
          ListingPhotoUpload(
            bytes: _selectedPhotoBytes!,
            filename: _selectedPhotoName ?? 'annonce.jpg',
          ),
        );
      }
      await createListing(
        title: title.text,
        priceTnd: parsePrice(amount.text)!,
        category: category,
        condition: condition,
        description: description.text.trim().isEmpty
            ? 'Annonce ajoutée depuis 9ach!'
            : description.text,
        imageUrl: imageUrl,
      );
      if (!mounted) return;
      await context.read<AppController>().loadFirestoreCatalog();
      if (!mounted) return;
      showActionFeedback(
        context,
        message: 'Ton annonce est maintenant en ligne.',
        tone: ActionFeedbackTone.success,
      );
      setState(() {
        title.clear();
        description.clear();
        amount.clear();
        category = 'Fournitures';
        condition = ListingCondition.good;
        image = images.first;
        _selectedPhotoBytes = null;
        _selectedPhotoName = null;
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
    } on FirebaseException {
      if (!mounted) return;
      showActionFeedback(
        context,
        message: 'Impossible de vérifier la catégorie ou publier l’annonce.',
        tone: ActionFeedbackTone.error,
      );
    } on Object {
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
              subtitle: 'Une belle photo aide ton annonce a se vendre.',
              child: InkWell(
                onTap: chooseImage,
                borderRadius: BorderRadius.circular(22),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(22),
                  child: SizedBox(
                    height: 174,
                    width: double.infinity,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        _selectedPhotoBytes == null
                            ? Image.asset(image, fit: BoxFit.cover)
                            : Image.memory(
                                _selectedPhotoBytes!,
                                fit: BoxFit.cover,
                              ),
                        Align(
                          alignment: Alignment.bottomRight,
                          child: Container(
                            margin: const EdgeInsets.all(12),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 13,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.add_a_photo_outlined, size: 18),
                                SizedBox(width: 7),
                                Text(
                                  'Modifier',
                                  style: TextStyle(fontWeight: FontWeight.w900),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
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
                      'Categorie',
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
              title: 'PRIX ET ETAT',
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
                      'Etat de l’article',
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
                        'Prix negociable',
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
                      hintText: 'Decris l’etat, les details inclus et ce que l’acheteur doit savoir.',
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
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.field,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.location_on_outlined, color: AppColors.accentDark),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Retrait a El Manar',
                          style: TextStyle(fontWeight: FontWeight.w900),
                        ),
                        SizedBox(height: 3),
                        Text(
                          'Choisis un lieu public du campus pour echanger en securite.',
                        ),
                      ],
                    ),
                  ),
                ],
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
