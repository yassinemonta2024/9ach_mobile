import 'package:flutter/material.dart';

import 'package:nineach/shared/widgets/form_page.dart';

class ReportScreen extends StatelessWidget {
  const ReportScreen({super.key});
  @override
  Widget build(BuildContext context) => const InfoPage(
    title: 'Signaler une annonce',
    body: 'Choisis un motif : contenu inapproprié, prix trompeur ou arnaque présumée.',
  );
}
