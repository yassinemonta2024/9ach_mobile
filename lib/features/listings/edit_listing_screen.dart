import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'package:nineach/data/auth.dart';
import 'package:nineach/core/utils/formatters.dart';
import 'package:nineach/core/utils/validators.dart';
import 'package:nineach/data/categories.dart';
import 'package:nineach/data/cloudinary_listing_photo_uploader.dart';
import 'package:nineach/data/listings.dart';
import 'package:nineach/features/listings/widgets/listing_photos_editor.dart';
import 'package:nineach/models/models.dart';
import 'package:nineach/shared/widgets/action_feedback.dart';

class EditListingScreen extends StatefulWidget {
  const EditListingScreen({super.key, required this.listing});

  final Listing listing;

  @override
  State<EditListingScreen> createState() => _EditListingScreenState();
}

class _EditListingScreenState extends State<EditListingScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _activeCategories = watchActiveCategories();
  late final TextEditingController _title = TextEditingController(
    text: widget.listing.title,
  );
  late final TextEditingController _description = TextEditingController(
    text: widget.listing.description,
  );
  late final TextEditingController _price = TextEditingController(
    text: widget.listing.price.toStringAsFixed(0),
  );
  late final TextEditingController _location = TextEditingController(
    text: widget.listing.location,
  );
  late String _category = widget.listing.category;
  late ListingCondition _condition = widget.listing.condition;
  late List<EditablePhoto> _photos = [
    for (final url in widget.listing.images) EditablePhoto.remote(url),
  ];
  final _picker = ImagePicker();
  final _uploader = CloudinaryListingPhotoUploader();
  bool _saving = false;

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _price.dispose();
    _location.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_saving) return;
    if (_photos.isEmpty) {
      showActionFeedback(
        context,
        message: 'Garde au moins une photo.',
        tone: ActionFeedbackTone.error,
      );
      return;
    }
    setState(() => _saving = true);
    try {
      if (_category != widget.listing.category &&
          !await isActiveCategory(_category)) {
        throw const AuthException(
          'Choisis une catégorie active pour cette annonce.',
        );
      }
      final urls = await uploadListingPhotos(_photos, _uploader);
      await updateListing(
        listingId: widget.listing.id,
        title: _title.text,
        description: _description.text,
        priceTnd: parsePrice(_price.text)!,
        currentPriceTnd: widget.listing.price,
        location: _location.text,
        category: _category,
        condition: _condition,
        imageUrls: urls,
      );
      if (!mounted) return;
      // Chapitre 4 §3.3: go back and send a value to the previous screen,
      // which shows the confirmation (see MyListingsScreen).
      Navigator.pop(context, true);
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
        message: 'Impossible de vérifier la catégorie ou modifier l’annonce.',
        tone: ActionFeedbackTone.error,
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Modifier l’annonce')),
    body: Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text('Photos', style: TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          ListingPhotosEditor(
            photos: _photos,
            picker: _picker,
            enabled: !_saving,
            onChanged: (photos) => setState(() => _photos = photos),
          ),
          const SizedBox(height: 18),
          TextFormField(
            controller: _title,
            validator: validateTitle,
            maxLength: 120,
            decoration: const InputDecoration(labelText: 'Titre'),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _description,
            validator: validateRequiredDescription,
            minLines: 4,
            maxLines: 7,
            maxLength: 1000,
            decoration: const InputDecoration(labelText: 'Description'),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _price,
            validator: validatePrice,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Prix',
              suffixText: 'TND',
              helperText:
                  'Baisser le prix prévient les étudiants qui ont mis '
                  'l’annonce en favori.',
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _location,
            maxLength: 120,
            textCapitalization: TextCapitalization.words,
            validator: (value) => (value ?? '').trim().isEmpty
                ? 'Indique où remettre l’article.'
                : null,
            decoration: const InputDecoration(
              labelText: 'Localisation',
              hintText: 'Ex. El Manar, INSAT, La Marsa',
              prefixIcon: Icon(Icons.location_on_outlined),
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'Catégorie',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          StreamBuilder<List<MarketplaceCategory>>(
            stream: _activeCategories,
            builder: (context, snapshot) {
              final categories =
                  snapshot.data?.map((category) => category.name).toList() ??
                  [...defaultCategoryNames];
              if (!categories.contains(widget.listing.category)) {
                categories.insert(0, widget.listing.category);
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (snapshot.hasError)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 8),
                      child: Text(
                        'Catégories hors ligne : les valeurs par défaut sont affichées.',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  Wrap(
                    spacing: 8,
                    children: categories
                        .map(
                          (category) => ChoiceChip(
                            label: Text(category),
                            selected: _category == category,
                            onSelected: (_) =>
                                setState(() => _category = category),
                          ),
                        )
                        .toList(),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 18),
          const Text('État', style: TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: ListingCondition.values
                .map(
                  (condition) => ChoiceChip(
                    label: Text(conditionLabel(condition)),
                    selected: _condition == condition,
                    onSelected: (_) => setState(() => _condition = condition),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 30),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: Text(_saving ? 'Enregistrement…' : 'ENREGISTRER'),
          ),
        ],
      ),
    ),
  );
}
