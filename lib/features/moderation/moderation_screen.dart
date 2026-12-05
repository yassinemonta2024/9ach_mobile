import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'package:nineach/core/auth/account_access.dart';
import 'package:nineach/core/auth/auth_repository.dart';
import 'package:nineach/core/firebase/firebase_services.dart';
import 'package:nineach/core/navigation/app_navigation.dart';
import 'package:nineach/data/moderation_repository.dart';
import 'package:nineach/features/moderation/moderation_categories_screen.dart';
import 'package:nineach/shared/widgets/action_feedback.dart';

class ModerationScreen extends StatelessWidget {
  const ModerationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return const _AccessDenied();
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: nineachFirestore.collection('users').doc(user.uid).snapshots(),
      builder: (context, accessSnapshot) {
        final access = AccountAccess.fromFirestore(accessSnapshot.data?.data());
        if (!access.isModerator) return const _AccessDenied();
        return _ModerationReports();
      },
    );
  }
}

class _AccessDenied extends StatelessWidget {
  const _AccessDenied();

  @override
  Widget build(BuildContext context) => const Scaffold(
    body: Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Text(
          'Cet espace est réservé aux modérateurs.',
          textAlign: TextAlign.center,
        ),
      ),
    ),
  );
}

class _ModerationReports extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Modération'),
      actions: [
        IconButton(
          tooltip: 'Gérer les catégories',
          onPressed: () => go(context, const ModerationCategoriesScreen()),
          icon: const Icon(Icons.category_outlined),
        ),
      ],
    ),
    body: StreamBuilder<List<ModerationReport>>(
      stream: ModerationRepository().watchOpenReports(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(
            child: Text('Impossible de charger les signalements.'),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final reports = snapshot.data!;
        if (reports.isEmpty) {
          return const Center(child: Text('Aucun signalement ouvert.'));
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: reports.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (_, index) => _ReportCard(report: reports[index]),
        );
      },
    ),
  );
}

class _ReportCard extends StatelessWidget {
  const _ReportCard({required this.report});

  final ModerationReport report;

  Future<void> _run(
    BuildContext context,
    Future<void> Function(ModerationRepository repository) action,
    String message,
  ) async {
    try {
      await action(ModerationRepository());
      if (!context.mounted) return;
      showActionFeedback(
        context,
        message: message,
        tone: ActionFeedbackTone.success,
      );
    } on AuthException catch (error) {
      if (!context.mounted) return;
      showActionFeedback(
        context,
        message: error.message,
        tone: ActionFeedbackTone.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            report.targetLabel,
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text('Motif : ${report.reason}'),
          if (report.details.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(report.details),
          ],
          const SizedBox(height: 6),
          Text(
            'Signalé par ${report.reporterName}',
            style: const TextStyle(fontSize: 12),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (report.targetType == 'listing')
                FilledButton.tonal(
                  onPressed: () => _run(
                    context,
                    (repository) => repository.removeListing(
                      listingId: report.targetId,
                      reportId: report.id,
                    ),
                    'Annonce retirée.',
                  ),
                  child: const Text('Retirer l’annonce'),
                ),
              OutlinedButton(
                onPressed: () => _run(
                  context,
                  (repository) => repository.changeAccountStatus(
                    userId: report.targetOwnerId,
                    suspended: true,
                  ),
                  'Compte suspendu dans 9ach.',
                ),
                child: const Text('Suspendre le compte'),
              ),
              TextButton(
                onPressed: () => _run(
                  context,
                  (repository) => repository.resolveReport(
                    reportId: report.id,
                    dismissed: false,
                  ),
                  'Signalement résolu.',
                ),
                child: const Text('Résoudre'),
              ),
              TextButton(
                onPressed: () => _run(
                  context,
                  (repository) => repository.resolveReport(
                    reportId: report.id,
                    dismissed: true,
                  ),
                  'Signalement classé.',
                ),
                child: const Text('Classer'),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
