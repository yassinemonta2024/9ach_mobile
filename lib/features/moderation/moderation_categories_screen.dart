import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'package:nineach/core/auth/account_access.dart';
import 'package:nineach/core/auth/auth_repository.dart';
import 'package:nineach/core/firebase/firebase_services.dart';
import 'package:nineach/data/marketplace_category_repository.dart';
import 'package:nineach/shared/widgets/action_feedback.dart';

class ModerationCategoriesScreen extends StatefulWidget {
  const ModerationCategoriesScreen({super.key});

  @override
  State<ModerationCategoriesScreen> createState() =>
      _ModerationCategoriesScreenState();
}

class _ModerationCategoriesScreenState
    extends State<ModerationCategoriesScreen> {
  final _repository = MarketplaceCategoryRepository();
  late final _categories = _repository.watchCategories();

  Future<void> _editCategory([MarketplaceCategory? category]) async {
    final controller = TextEditingController(text: category?.name ?? '');
    try {
      final name = await showDialog<String>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(category == null ? 'Nouvelle catégorie' : 'Renommer'),
          content: TextField(
            controller: controller,
            autofocus: true,
            maxLength: 50,
            decoration: const InputDecoration(labelText: 'Nom'),
            onSubmitted: (value) => Navigator.pop(dialogContext, value),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, controller.text),
              child: const Text('Enregistrer'),
            ),
          ],
        ),
      );
      if (name == null || !mounted) return;
      if (category == null) {
        await _repository.createCategory(name);
      } else {
        await _repository.renameCategory(
          currentName: category.name,
          newName: name,
        );
      }
      if (!mounted) return;
      showActionFeedback(
        context,
        message: category == null ? 'Catégorie ajoutée.' : 'Catégorie renommée. Les annonces existantes conservent leur catégorie.',
        tone: ActionFeedbackTone.success,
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
        message: 'Impossible d’enregistrer la catégorie. Vérifie tes droits et réessaie.',
        tone: ActionFeedbackTone.error,
      );
    } finally {
      controller.dispose();
    }
  }

  Future<void> _setActive(MarketplaceCategory category, bool active) async {
    try {
      await _repository.setCategoryActive(name: category.name, active: active);
      if (!mounted) return;
      showActionFeedback(
        context,
        message: active ? 'Catégorie réactivée.' : 'Catégorie archivée.',
        tone: ActionFeedbackTone.success,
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
        message: 'Impossible de modifier la catégorie. Vérifie tes droits et réessaie.',
        tone: ActionFeedbackTone.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return const _CategoriesAccessDenied();
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: nineachFirestore.collection('users').doc(user.uid).snapshots(),
      builder: (context, accessSnapshot) {
        if (accessSnapshot.hasError) {
          return const Scaffold(
            body: Center(
              child: Text('Impossible de vérifier les droits de modération.'),
            ),
          );
        }
        if (!accessSnapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (!AccountAccess.fromFirestore(accessSnapshot.data?.data())
            .isModerator) {
          return const _CategoriesAccessDenied();
        }
        return _buildManager(context);
      },
    );
  }

  Widget _buildManager(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Gestion des catégories')),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: _editCategory,
      icon: const Icon(Icons.add_rounded),
      label: const Text('Ajouter'),
    ),
    body: StreamBuilder<List<MarketplaceCategory>>(
      stream: _categories,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(
            child: Text('Impossible de charger les catégories. Réessaie.'),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final categories = snapshot.data!;
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
          itemCount: categories.length,
          separatorBuilder: (_, _) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final category = categories[index];
            return Card(
              child: ListTile(
                title: Text(category.name),
                subtitle: Text(
                  category.isActive ? 'Active' : 'Archivée',
                  style: TextStyle(
                    color: category.isActive
                        ? Theme.of(context).colorScheme.primary
                        : Theme.of(context).colorScheme.error,
                  ),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Renommer',
                      onPressed: () => _editCategory(category),
                      icon: const Icon(Icons.edit_outlined),
                    ),
                    IconButton(
                      tooltip: category.isActive ? 'Archiver' : 'Réactiver',
                      onPressed: () => _setActive(category, !category.isActive),
                      icon: Icon(
                        category.isActive
                            ? Icons.archive_outlined
                            : Icons.unarchive_outlined,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    ),
  );
}

class _CategoriesAccessDenied extends StatelessWidget {
  const _CategoriesAccessDenied();

  @override
  Widget build(BuildContext context) => const Scaffold(
    body: Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Text(
          'Cette page est réservée aux modérateurs.',
          textAlign: TextAlign.center,
        ),
      ),
    ),
  );
}
