import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import 'package:nineach/core/auth/auth_repository.dart';
import 'package:nineach/core/firebase/firebase_services.dart';

class MarketplaceCategory {
  const MarketplaceCategory({required this.name, required this.isActive});

  final String name;
  final bool isActive;
}

class MarketplaceCategoryRepository {
  MarketplaceCategoryRepository({this.auth, this.firestore});

  static const defaultCategoryNames = [
    'Livres',
    'Tech',
    'Mode',
    'Logement',
    'Fournitures',
    'Mobilité',
    'Sport & loisirs',
    'Jeux & consoles',
    'Beauté & soins',
    'Maison & cuisine',
    'Autres',
  ];

  final FirebaseAuth? auth;
  final FirebaseFirestore? firestore;

  FirebaseFirestore get _db => firestore ?? nineachFirestore;

  Stream<List<MarketplaceCategory>> watchCategories() {
    if (firestore == null && Firebase.apps.isEmpty) {
      return Stream.value(_defaultCategories());
    }
    return _db.collection('categories').snapshots().map((snapshot) {
      final categories = <String, MarketplaceCategory>{};
      for (final document in snapshot.docs) {
        final data = document.data();
        final name = data['name'];
        final status = data['status'];
        if (name is! String ||
            name != document.id ||
            status != 'active' && status != 'archived') {
          continue;
        }
        categories[name] = MarketplaceCategory(
          name: name,
          isActive: status == 'active',
        );
      }

      for (final name in defaultCategoryNames) {
        categories.putIfAbsent(
          name,
          () => MarketplaceCategory(name: name, isActive: true),
        );
      }
      final result = categories.values.toList()
        ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      return result;
    });
  }

  Stream<List<MarketplaceCategory>> watchActiveCategories() =>
      watchCategories().map(
        (categories) =>
            categories.where((category) => category.isActive).toList(),
      );

  Future<bool> isActiveCategory(String name) async {
    if (firestore == null && Firebase.apps.isEmpty) {
      return defaultCategoryNames.contains(name);
    }
    final document = await _db.collection('categories').doc(name).get();
    if (!document.exists) return defaultCategoryNames.contains(name);
    return document.data()?['status'] == 'active';
  }

  Future<void> createCategory(String name) async {
    final user = _requireUser();
    final normalizedName = _validateName(name);
    if (defaultCategoryNames.contains(normalizedName)) {
      throw const AuthException('Cette catégorie existe déjà.');
    }
    final reference = _db.collection('categories').doc(normalizedName);
    await _db.runTransaction((transaction) async {
      if ((await transaction.get(reference)).exists) {
        throw const AuthException('Cette catégorie existe déjà.');
      }
      transaction.set(reference, {
        'name': normalizedName,
        'status': 'active',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'createdBy': user.uid,
        'updatedBy': user.uid,
      });
    });
  }

  Future<void> renameCategory({
    required String currentName,
    required String newName,
  }) async {
    final user = _requireUser();
    final oldName = _validateName(currentName);
    final normalizedName = _validateName(newName);
    if (oldName == normalizedName) return;
    if (defaultCategoryNames.contains(normalizedName)) {
      throw const AuthException('Cette catégorie existe déjà.');
    }

    final oldReference = _db.collection('categories').doc(oldName);
    final newReference = _db.collection('categories').doc(normalizedName);
    await _db.runTransaction((transaction) async {
      final oldCategory = await transaction.get(oldReference);
      if ((await transaction.get(newReference)).exists) {
        throw const AuthException('Cette catégorie existe déjà.');
      }

      final now = FieldValue.serverTimestamp();
      if (oldCategory.exists) {
        transaction.update(oldReference, {
          'status': 'archived',
          'updatedAt': now,
          'updatedBy': user.uid,
        });
      } else {
        transaction.set(oldReference, {
          'name': oldName,
          'status': 'archived',
          'createdAt': now,
          'updatedAt': now,
          'createdBy': user.uid,
          'updatedBy': user.uid,
        });
      }
      transaction.set(newReference, {
        'name': normalizedName,
        'status': 'active',
        'createdAt': now,
        'updatedAt': now,
        'createdBy': user.uid,
        'updatedBy': user.uid,
      });
    });
  }

  Future<void> setCategoryActive({
    required String name,
    required bool active,
  }) async {
    final user = _requireUser();
    final normalizedName = _validateName(name);
    final reference = _db.collection('categories').doc(normalizedName);
    await _db.runTransaction((transaction) async {
      final category = await transaction.get(reference);
      if (!category.exists && !defaultCategoryNames.contains(normalizedName)) {
        throw const AuthException('Cette catégorie n’existe plus.');
      }
      if (category.exists) {
        transaction.update(reference, {
          'status': active ? 'active' : 'archived',
          'updatedAt': FieldValue.serverTimestamp(),
          'updatedBy': user.uid,
        });
      } else {
        transaction.set(reference, {
          'name': normalizedName,
          'status': active ? 'active' : 'archived',
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
          'createdBy': user.uid,
          'updatedBy': user.uid,
        });
      }
    });
  }

  User _requireUser() {
    final user = (auth ?? FirebaseAuth.instance).currentUser;
    if (user == null) {
      throw const AuthException('Connecte-toi pour gérer les catégories.');
    }
    return user;
  }

  static String _validateName(String value) {
    final name = value.trim();
    if (name.isEmpty ||
        name.length > 50 ||
        name.contains('/') ||
        RegExp(r'[\x00-\x1F]').hasMatch(name)) {
      throw const AuthException(
        'Le nom doit contenir entre 1 et 50 caractères sans barre oblique.',
      );
    }
    return name;
  }

  static List<MarketplaceCategory> _defaultCategories() => [
    for (final name in defaultCategoryNames)
      MarketplaceCategory(name: name, isActive: true),
  ];
}
