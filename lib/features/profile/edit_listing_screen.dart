import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'package:nineach/core/auth/auth_repository.dart';
import 'package:nineach/core/utils/formatters.dart';
import 'package:nineach/data/marketplace_category_repository.dart';
import 'package:nineach/data/marketplace_write_repository.dart';
import 'package:nineach/models/marketplace_models.dart';
import 'package:nineach/shared/widgets/action_feedback.dart';

class EditListingScreen extends StatefulWidget {
  const EditListingScreen({super.key, required this.listing});

  final Listing listing;

  @override
  State<EditListingScreen> createState() => _EditListingScreenState();
}

class _EditListingScreenState extends State<EditListingScreen> {
  final _categoryRepository = MarketplaceCategoryRepository();
  late final _activeCategories = _categoryRepository.watchActiveCategories();
  late final TextEditingController _title = TextEditingController(
    text: widget.listing.title,
  );
  late final TextEditingController _description = TextEditingController(
    text: widget.listing.description,
  );
  late final TextEditingController _price = TextEditingController(
    text: widget.listing.price.toStringAsFixed(0),
  );
  late String _category = widget.listing.category;
  late ListingCondition _condition = widget.listing.condition;
  bool _saving = false;

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _price.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      if (_category != widget.listing.category &&
          !await _categoryRepository.isActiveCategory(_category)) {
        throw const AuthException(
          'Choisis une catégorie active pour cette annonce.',
        );
      }
      await MarketplaceWriteRepository().updateListing(
        listingId: widget.listing.id,
        title: _title.text,
        description: _description.text,
        priceTnd: double.tryParse(_price.text.replaceAll(',', '.')) ?? 0,
        category: _category,
        condition: _condition,
        imageUrl: widget.listing.image,
      );
      if (!mounted) return;
      showActionFeedback(
        context,
        message: 'Annonce mise à jour.',
        tone: ActionFeedbackTone.success,
      );
      Navigator.pop(context);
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
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        TextField(
          controller: _title,
          maxLength: 120,
          decoration: const InputDecoration(labelText: 'Titre'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _description,
          minLines: 4,
          maxLines: 7,
          maxLength: 1000,
          decoration: const InputDecoration(labelText: 'Description'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _price,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: 'Prix',
            suffixText: 'TND',
          ),
        ),
        const SizedBox(height: 18),
        const Text('Catégorie', style: TextStyle(fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        StreamBuilder<List<MarketplaceCategory>>(
          stream: _activeCategories,
          builder: (context, snapshot) {
            final categories =
                snapshot.data?.map((category) => category.name).toList() ??
                [...MarketplaceCategoryRepository.defaultCategoryNames];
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
  );
}
