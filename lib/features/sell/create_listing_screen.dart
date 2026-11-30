import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:nineach/core/theme/app_theme.dart';
import 'package:nineach/core/utils/formatters.dart';
import 'package:nineach/data/mock_marketplace_repository.dart';
import 'package:nineach/models/marketplace_models.dart';
import 'package:nineach/state/app_controller.dart';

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

  final title = TextEditingController();
  final description = TextEditingController();
  final amount = TextEditingController();
  String category = 'Fournitures';
  ListingCondition condition = ListingCondition.good;
  String image = images.first;
  bool negotiable = true;

  @override
  void dispose() {
    title.dispose();
    description.dispose();
    amount.dispose();
    super.dispose();
  }

  bool get canPublish =>
      title.text.trim().isNotEmpty &&
      (double.tryParse(amount.text.replaceAll(',', '.')) ?? 0) > 0;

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
                height: 96,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: images.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (_, index) => InkWell(
                    onTap: () {
                      setState(() => image = images[index]);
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

  void publish() {
    if (!canPublish) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ajoute au moins un titre et un prix.')),
      );
      return;
    }
    context.read<AppController>().publishListing(
      title: title.text.trim(),
      price: double.parse(amount.text.replaceAll(',', '.')),
      category: category,
      condition: condition,
      description: description.text.trim().isEmpty
          ? 'Annonce ajoutee depuis 9ach!'
          : description.text.trim(),
      image: image,
    );
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Ton annonce est maintenant en ligne.')),
    );
    setState(() {
      title.clear();
      description.clear();
      amount.clear();
      category = 'Fournitures';
      condition = ListingCondition.good;
      image = images.first;
      negotiable = true;
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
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
                      Image.asset(image, fit: BoxFit.cover),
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
                TextField(
                  controller: title,
                  onChanged: (_) => setState(() {}),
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
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: MockMarketplaceRepository.categories
                      .map(
                        (value) => ChoiceChip(
                          label: Text(value),
                          selected: category == value,
                          onSelected: (_) => setState(() => category = value),
                          selectedColor: AppColors.accent,
                          labelStyle: TextStyle(
                            color: category == value
                                ? Colors.white
                                : AppColors.ink,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      )
                      .toList(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          _ComposerPanel(
            title: 'PRIX ET ETAT',
            child: Column(
              children: [
                TextField(
                  controller: amount,
                  onChanged: (_) => setState(() {}),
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
                          onSelected: (_) => setState(() => condition = value),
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
                TextField(
                  controller: description,
                  onChanged: (_) => setState(() {}),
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
          FilledButton.icon(
            onPressed: canPublish ? publish : null,
            icon: const Icon(Icons.publish_rounded),
            label: const Text('PUBLIER MON ANNONCE'),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.green,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(58),
              disabledBackgroundColor: AppColors.muted.withValues(alpha: .16),
              disabledForegroundColor: AppColors.muted,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Tu pourras modifier ou retirer ton annonce depuis ton profil.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.muted, fontSize: 12),
          ),
        ],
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
