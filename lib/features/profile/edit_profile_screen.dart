import 'package:flutter/material.dart';

import 'package:nineach/data/auth.dart';
import 'package:nineach/features/auth/university_picker_screen.dart';
import 'package:nineach/shared/widgets/action_feedback.dart';

/// Edit my name, school, field and location (Chapitre 3: Form + validator,
/// Chapitre 5: FutureBuilder with a future created in initState).
class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _school = TextEditingController();
  final _field = TextEditingController();
  final _location = TextEditingController();
  late Future<void> _loading;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _loading = _load();
  }

  @override
  void dispose() {
    _name.dispose();
    _school.dispose();
    _field.dispose();
    _location.dispose();
    super.dispose();
  }

  /// Fills the fields with the current profile.
  Future<void> _load() async {
    final data = await fetchMyProfile();
    _name.text = data['displayName'] as String? ?? '';
    _school.text = data['school'] as String? ?? '';
    _field.text = data['field'] as String? ?? '';
    _location.text = data['location'] as String? ?? '';
  }

  Future<void> _chooseUniversity() async {
    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const UniversityPickerScreen()),
    );
    if (result != null) setState(() => _school.text = result);
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate() || _saving) return;
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    try {
      await updateMyProfile(
        displayName: _name.text,
        school: _school.text,
        field: _field.text,
        location: _location.text,
      );
      if (!mounted) return;
      showActionFeedback(
        context,
        message: 'Profil mis à jour.',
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
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// Required, and not longer than the limit set in firestore.rules.
  static FormFieldValidator<String> _required(int maxLength) => (value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Ce champ est obligatoire.';
    if (text.length > maxLength) return '$maxLength caractères maximum.';
    return null;
  };

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Modifier mon profil')),
    body: FutureBuilder<void>(
      future: _loading,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Impossible de charger ton profil.'),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: () => setState(() => _loading = _load()),
                  child: const Text('Réessayer'),
                ),
              ],
            ),
          );
        }
        return Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              TextFormField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Nom complet',
                  prefixIcon: Icon(Icons.person_outline_rounded),
                ),
                validator: _required(80),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _school,
                decoration: InputDecoration(
                  labelText: 'Établissement',
                  prefixIcon: const Icon(Icons.apartment_rounded),
                  suffixIcon: IconButton(
                    tooltip: 'Choisir dans la liste',
                    icon: const Icon(Icons.list_alt_rounded),
                    onPressed: _chooseUniversity,
                  ),
                ),
                validator: _required(120),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _field,
                decoration: const InputDecoration(
                  labelText: 'Filière',
                  prefixIcon: Icon(Icons.menu_book_outlined),
                ),
                validator: _required(120),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _location,
                decoration: const InputDecoration(
                  labelText: 'Localisation (campus, ville)',
                  prefixIcon: Icon(Icons.place_outlined),
                ),
                validator: _required(120),
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _saving ? null : _save,
                child: Text(_saving ? 'Enregistrement…' : 'Enregistrer'),
              ),
            ],
          ),
        );
      },
    ),
  );
}
