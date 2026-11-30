import 'package:flutter/material.dart';

import 'package:nineach/shared/widgets/form_page.dart';

class EditProfileScreen extends StatelessWidget {
  const EditProfileScreen({super.key});
  @override
  Widget build(BuildContext context) => const FormPage(
    title: 'Modifier mon profil',
    fields: [
      'Nom',
      'Établissement',
      'Filière',
      'Téléphone',
      'Localisation',
      'Mot de passe',
    ],
  );
}
