import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import 'package:nineach/core/theme/app_theme.dart';
import 'package:nineach/data/auth.dart';
import 'package:nineach/data/cloudinary_listing_photo_uploader.dart';
import 'package:nineach/data/tunisian_institutions.dart';
import 'package:nineach/features/auth/university_picker_screen.dart';
import 'package:nineach/features/settings/change_password_screen.dart';
import 'package:nineach/models/models.dart';
import 'package:nineach/shared/widgets/action_feedback.dart';

/// Edit my name, bio, institution, field, study level and location
/// (Chapitre 3: Form + validator, Chapitre 5: FutureBuilder with a future
/// created in initState).
class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({
    super.key,
    this.loadProfile,
    this.saveProfile,
    this.uploadPhoto,
  });

  /// Replaced in tests; the app uses [fetchMyProfile] / [updateMyProfile].
  final Future<Map<String, dynamic>> Function()? loadProfile;
  final Future<void> Function(PublicProfileInput profile)? saveProfile;

  /// Replaced in tests; the app uploads to Cloudinary.
  final Future<String> Function(ListingPhotoUpload photo)? uploadPhoto;

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _bio = TextEditingController();
  final _field = TextEditingController();
  final _location = TextEditingController();
  final _phone = TextEditingController();
  String _school = '';
  String _studyLevel = '';
  String _photoUrl = '';
  bool _uploadingPhoto = false;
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
    _bio.dispose();
    _field.dispose();
    _location.dispose();
    _phone.dispose();
    super.dispose();
  }

  /// Camera or gallery, then upload right away so saving stays instant.
  Future<void> _changePhoto() async {
    final source = await showModalBottomSheet<ImageSource?>(
      context: context,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Prendre une photo'),
              onTap: () => Navigator.pop(sheet, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choisir dans la galerie'),
              onTap: () => Navigator.pop(sheet, ImageSource.gallery),
            ),
            if (_photoUrl.isNotEmpty)
              ListTile(
                leading: const Icon(
                  Icons.delete_outline_rounded,
                  color: AppColors.danger,
                ),
                title: const Text('Retirer la photo'),
                onTap: () {
                  setState(() => _photoUrl = '');
                  Navigator.pop(sheet);
                },
              ),
          ],
        ),
      ),
    );
    if (source == null || !mounted) return;
    final XFile? file;
    try {
      file = await ImagePicker().pickImage(
        source: source,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 85,
        preferredCameraDevice: CameraDevice.front,
      );
    } on PlatformException {
      if (!mounted) return;
      showActionFeedback(
        context,
        message: 'Accès à la caméra ou aux photos refusé.',
        tone: ActionFeedbackTone.error,
      );
      return;
    }
    if (file == null || !mounted) return;
    setState(() => _uploadingPhoto = true);
    try {
      final upload = ListingPhotoUpload(
        bytes: await file.readAsBytes(),
        filename: file.name,
      );
      final url =
          await (widget.uploadPhoto ?? CloudinaryListingPhotoUploader().upload)(
            upload,
          );
      if (mounted) setState(() => _photoUrl = url);
    } on ListingPhotoUploadException catch (error) {
      if (!mounted) return;
      showActionFeedback(
        context,
        message: error.message,
        tone: ActionFeedbackTone.error,
      );
    } finally {
      if (mounted) setState(() => _uploadingPhoto = false);
    }
  }

  /// Fills the fields with the current profile.
  Future<void> _load() async {
    final data = await (widget.loadProfile ?? fetchMyProfile)();
    String text(String key) => (data[key] as String? ?? '').trim();
    _name.text = text('displayName');
    _bio.text = text('bio');
    _field.text = text('field');
    _location.text = text('location');
    _school = text('school');
    _phone.text = text('phone');
    _photoUrl = text('photoUrl');
    final level = text('studyLevel');
    _studyLevel = studyLevels.contains(level) ? level : '';
  }

  Future<String?> _chooseInstitution() => Navigator.push<String>(
    context,
    MaterialPageRoute(
      builder: (_) =>
          UniversityPickerScreen(selected: _school, allowCustom: true),
    ),
  );

  Future<void> _save() async {
    if (!_form.currentState!.validate() || _saving || _uploadingPhoto) return;
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    try {
      await (widget.saveProfile ?? updateMyProfile)(
        PublicProfileInput(
          displayName: _name.text,
          school: _school,
          field: _field.text,
          location: _location.text,
          studyLevel: _studyLevel,
          bio: _bio.text,
          photoUrl: _photoUrl,
          phone: _phone.text,
        ),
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
    backgroundColor: AppColors.canvas,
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
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              _PhotoHeader(
                photoUrl: _photoUrl,
                name: _name.text,
                uploading: _uploadingPhoto,
                onTap: _uploadingPhoto ? null : _changePhoto,
              ),
              const SizedBox(height: 12),
              _Section(
                title: 'Identité',
                children: [
                  TextFormField(
                    controller: _name,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Nom complet',
                      prefixIcon: Icon(Icons.person_outline_rounded),
                    ),
                    validator: _required(80),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _bio,
                    maxLength: profileBioMaxLength,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Présentation (facultatif)',
                      hintText: 'Ex. Étudiante en L2, je vends mes livres.',
                      prefixIcon: Icon(Icons.notes_rounded),
                      helperText: 'Visible sur ton profil public.',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _Section(
                title: 'Études',
                children: [
                  _InstitutionField(
                    initialValue: _school,
                    onPick: _chooseInstitution,
                    onChanged: (value) => _school = value,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _field,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Filière',
                      hintText: 'Informatique, Droit, Médecine…',
                      prefixIcon: Icon(Icons.menu_book_outlined),
                    ),
                    validator: _required(120),
                  ),
                  const SizedBox(height: 16),
                  _StudyLevelPicker(
                    value: _studyLevel,
                    onChanged: (level) => setState(() => _studyLevel = level),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _Section(
                title: 'Contact et localisation',
                children: [
                  TextFormField(
                    controller: _phone,
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.next,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9+ ]')),
                      LengthLimitingTextInputFormatter(17),
                    ],
                    decoration: const InputDecoration(
                      labelText: 'Téléphone (facultatif)',
                      hintText: '22 123 456',
                      prefixIcon: Icon(Icons.phone_outlined),
                      helperText: 'Visible par les acheteurs sur ton profil.',
                    ),
                    validator: (value) {
                      final text = value?.trim() ?? '';
                      if (text.isEmpty) return null;
                      return normalizeTunisianPhone(text) == null
                          ? '8 chiffres tunisiens, ex. 22 123 456.'
                          : null;
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _location,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Ville ou quartier',
                      hintText: 'Ex. Ariana, La Marsa',
                      prefixIcon: Icon(Icons.place_outlined),
                      helperText: 'Lieu général, jamais ton adresse exacte.',
                    ),
                    validator: _required(120),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _Section(
                title: 'Sécurité',
                children: [
                  Material(
                    color: Colors.transparent,
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.lock_reset_rounded),
                      title: const Text('Changer le mot de passe'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const ChangePasswordScreen(),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    ),
    bottomNavigationBar: SafeArea(
      minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: FilledButton(
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
        onPressed: _saving ? null : _save,
        child: Text(_saving ? 'Enregistrement…' : 'Enregistrer'),
      ),
    ),
  );
}

/// Round profile photo (or initials) with a camera badge.
class _PhotoHeader extends StatelessWidget {
  const _PhotoHeader({
    required this.photoUrl,
    required this.name,
    required this.uploading,
    required this.onTap,
  });

  final String photoUrl;
  final String name;
  final bool uploading;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final initials = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part[0].toUpperCase())
        .join();
    Widget fallback() => Center(
      child: Text(
        initials.isEmpty ? '?' : initials,
        style: const TextStyle(
          fontSize: 32,
          fontWeight: FontWeight.w800,
          color: AppColors.accentDark,
        ),
      ),
    );
    return Center(
      child: Semantics(
        button: true,
        label: photoUrl.isEmpty
            ? 'Ajouter une photo de profil'
            : 'Changer la photo de profil',
        excludeSemantics: true,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Column(
            children: [
              Stack(
                children: [
                  Container(
                    width: 104,
                    height: 104,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.accentSoft,
                      border: Border.all(color: AppColors.line, width: 2),
                    ),
                    child: uploading
                        ? const Center(child: CircularProgressIndicator())
                        : photoUrl.isEmpty
                        ? fallback()
                        : Image.network(
                            photoUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => fallback(),
                          ),
                  ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: AppColors.accent,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.surface, width: 2),
                      ),
                      child: const Icon(
                        Icons.photo_camera_rounded,
                        size: 18,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                uploading
                    ? 'Envoi de la photo…'
                    : photoUrl.isEmpty
                    ? 'Ajouter une photo'
                    : 'Changer la photo',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.accentDark,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// White rounded card with a small heading, grouping related fields.
class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: AppColors.line),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
        ),
        const SizedBox(height: 12),
        ...children,
      ],
    ),
  );
}

/// Tappable field that opens the institution list (required).
class _InstitutionField extends FormField<String> {
  _InstitutionField({
    required String initialValue,
    required Future<String?> Function() onPick,
    required ValueChanged<String> onChanged,
  }) : super(
         initialValue: initialValue,
         validator: (value) {
           final text = value?.trim() ?? '';
           if (text.isEmpty) return 'Choisis ton établissement.';
           if (text.length > 120) return '120 caractères maximum.';
           return null;
         },
         builder: (state) {
           final value = state.value ?? '';
           final known = institutionNamed(value);
           final details = known == null
               ? (value.isEmpty ? '' : 'Saisi à la main')
               : [
                   if (known.shortName.isNotEmpty) known.shortName,
                   known.city,
                   known.sector == InstitutionSector.private
                       ? 'Privé'
                       : 'Public',
                 ].join(' · ');
           return Semantics(
             button: true,
             label: 'Établissement',
             child: InkWell(
               borderRadius: BorderRadius.circular(14),
               onTap: () async {
                 final picked = await onPick();
                 if (picked == null) return;
                 state.didChange(picked);
                 onChanged(picked);
               },
               child: InputDecorator(
                 isEmpty: value.isEmpty,
                 decoration: InputDecoration(
                   labelText: 'Établissement',
                   prefixIcon: const Icon(Icons.apartment_rounded),
                   suffixIcon: const Icon(Icons.chevron_right_rounded),
                   errorText: state.errorText,
                   helperText: details.isEmpty ? null : details,
                 ),
                 child: Text(
                   value.isEmpty ? '' : value,
                   maxLines: 2,
                   overflow: TextOverflow.ellipsis,
                 ),
               ),
             ),
           );
         },
       );
}

/// Optional study level as chips; tapping the selected one clears it.
class _StudyLevelPicker extends StatelessWidget {
  const _StudyLevelPicker({required this.value, required this.onChanged});
  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text(
        'Niveau d’études (facultatif)',
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: AppColors.body,
        ),
      ),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final level in studyLevels)
            ChoiceChip(
              label: Text(level),
              selected: level == value,
              showCheckmark: false,
              selectedColor: AppColors.accentSoft,
              labelStyle: TextStyle(
                fontWeight: level == value ? FontWeight.w700 : FontWeight.w500,
                color: level == value ? AppColors.accentDark : AppColors.body,
              ),
              side: BorderSide(
                color: level == value ? AppColors.accent : AppColors.line,
              ),
              onSelected: (_) => onChanged(level == value ? '' : level),
            ),
        ],
      ),
    ],
  );
}
