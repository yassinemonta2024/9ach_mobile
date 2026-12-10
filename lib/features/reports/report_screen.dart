import 'package:flutter/material.dart';

import 'package:nineach/data/auth.dart';
import 'package:nineach/core/utils/validators.dart';
import 'package:nineach/models/models.dart';
import 'package:nineach/data/reports.dart';
import 'package:nineach/shared/widgets/action_feedback.dart';

class ReportTarget {
  const ReportTarget({
    required this.type,
    required this.id,
    required this.ownerId,
    required this.label,
  });

  final ReportTargetType type;
  final String id;
  final String ownerId;
  final String label;
}

class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key, this.target});

  final ReportTarget? target;

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  static const _reasons = [
    'Contenu inapproprié',
    'Prix trompeur',
    'Arnaque présumée',
    'Article interdit',
    'Autre',
  ];
  final _formKey = GlobalKey<FormState>();
  final _details = TextEditingController();
  String? _reason;
  bool _sending = false;

  @override
  void dispose() {
    _details.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final target = widget.target;
    if (target == null || _reason == null || _sending) return;
    if (!_formKey.currentState!.validate()) return;
    setState(() => _sending = true);
    try {
      await submitReport(
        input: ReportInput(
          targetType: target.type,
          targetId: target.id,
          targetOwnerId: target.ownerId,
          reason: _reason!,
          details: _details.text,
        ),
        targetLabel: target.label,
      );
      if (!mounted) return;
      Navigator.pop(context);
      showActionFeedback(
        context,
        message:
            'Signalement envoyé. Merci de nous aider à protéger la communauté.',
        tone: ActionFeedbackTone.success,
      );
    } on AuthException catch (error) {
      if (!mounted) return;
      showActionFeedback(
        context,
        message: error.message,
        tone: ActionFeedbackTone.error,
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final target = widget.target;
    if (target == null) {
      return const Scaffold(
        body: Center(child: Text('Le contenu à signaler est indisponible.')),
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Signaler')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(target.label, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            const Text(
              'Choisis le motif le plus précis. Le vendeur ne voit pas ton identité.',
            ),
            const SizedBox(height: 20),
            RadioGroup<String>(
              groupValue: _reason,
              onChanged: (value) => setState(() => _reason = value),
              child: Column(
                children: _reasons
                    .map(
                      (reason) => RadioListTile<String>(
                        contentPadding: EdgeInsets.zero,
                        value: reason,
                        title: Text(reason),
                      ),
                    )
                    .toList(),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _details,
              validator: validateReportDetails,
              maxLength: 500,
              minLines: 3,
              maxLines: 5,
              decoration: const InputDecoration(
                labelText: 'Détails facultatifs',
                hintText: 'Explique ce qui nécessite une vérification.',
              ),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _reason == null || _sending ? null : _submit,
              child: Text(_sending ? 'Envoi…' : 'ENVOYER LE SIGNALEMENT'),
            ),
          ],
        ),
      ),
    );
  }
}
