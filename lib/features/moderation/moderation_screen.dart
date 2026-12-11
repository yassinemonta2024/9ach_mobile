import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:nineach/core/navigation/app_navigation.dart';
import 'package:nineach/core/theme/app_theme.dart';
import 'package:nineach/core/utils/formatters.dart';
import 'package:nineach/data/auth.dart';
import 'package:nineach/data/moderation.dart';
import 'package:nineach/data/profile.dart' show currentFirebaseUserOrNull;
import 'package:nineach/data/tunisian_institutions.dart' show foldAccents;
import 'package:nineach/features/listings/listing_detail_screen.dart';
import 'package:nineach/features/auth/login_screen.dart';
import 'package:nineach/features/moderation/moderation_categories_screen.dart';
import 'package:nineach/features/profile/edit_profile_screen.dart';
import 'package:nineach/features/profile/profile_screen.dart';
import 'package:nineach/models/models.dart';
import 'package:nineach/shared/widgets/action_feedback.dart';
import 'package:nineach/shared/widgets/avatar.dart';
import 'package:nineach/state/app_controller.dart';

/// The administrator space (moderators only): dashboard, reports, every
/// listing and every account, with the actions of the specification —
/// handle reports, remove listings, suspend or reactivate accounts.
class ModerationScreen extends StatelessWidget {
  const ModerationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    if (!app.accessLoaded) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (!app.access.isModerator) return const _AccessDenied();
    return const AdminShell();
  }
}

class _AccessDenied extends StatelessWidget {
  const _AccessDenied();

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(),
    body: const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Text(
          'Cet espace est réservé aux administrateurs.',
          textAlign: TextAlign.center,
        ),
      ),
    ),
  );
}

// ------------------------------------------------------------------ Helpers

/// Lower case, without accents: "Élodie" and "elodie" match.
String foldForSearch(String text) => foldAccents(text.toLowerCase().trim());

/// Runs a moderation action and shows the outcome in a snackbar.
Future<bool> _run(
  BuildContext context,
  Future<void> Function() action,
  String success,
) async {
  try {
    await action();
    if (!context.mounted) return true;
    showActionFeedback(
      context,
      message: success,
      tone: ActionFeedbackTone.success,
    );
    return true;
  } on AuthException catch (error) {
    if (context.mounted) {
      showActionFeedback(
        context,
        message: error.message,
        tone: ActionFeedbackTone.error,
      );
    }
  } catch (_) {
    if (context.mounted) {
      showActionFeedback(
        context,
        message: 'Action refusée. Vérifie ta connexion et réessaie.',
        tone: ActionFeedbackTone.error,
      );
    }
  }
  return false;
}

/// "Are you sure?" for destructive actions.
Future<bool> _confirm(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (dialog) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialog, false),
          child: const Text('Annuler'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
          onPressed: () => Navigator.pop(dialog, true),
          child: Text(action),
        ),
      ],
    ),
  );
  return ok ?? false;
}

UserProfile _profileOf(AppController app, AdminUser user) {
  final base = UserProfile(
    id: user.id,
    name: user.displayName,
    initials: initialsFor(user.displayName),
    school: user.school,
    field: user.field,
    location: '',
  );
  return app.enrichSeller(base);
}

String _statusLabel(ListingStatus status) => switch (status) {
  ListingStatus.active => 'En ligne',
  ListingStatus.reserved => 'Réservée',
  ListingStatus.sold => 'Vendue',
  ListingStatus.draft => 'Brouillon',
};

class _Badge extends StatelessWidget {
  const _Badge(this.label, {required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .12),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      label,
      style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w800),
    ),
  );
}

// ------------------------------------------------------------- Admin space

/// The whole app for an administrator: its own bottom bar (no buying or
/// selling), replacing the member navigation.
class AdminShell extends StatelessWidget {
  const AdminShell({super.key});

  @override
  Widget build(BuildContext context) => const _AdminSpace();
}

class _AdminSpace extends StatefulWidget {
  const _AdminSpace();

  @override
  State<_AdminSpace> createState() => _AdminSpaceState();
}

class _AdminSpaceState extends State<_AdminSpace> {
  // Created once, not at every rebuild (Chapitre 5 §7.5).
  final _reports = watchAllReports();
  final _users = watchAllUsers();
  final _listings = watchAllListingsForModeration();
  int _tab = 0;

  static const _titles = [
    'Tableau de bord',
    'Signalements',
    'Annonces',
    'Utilisateurs',
    'Mon compte',
  ];

  void _open(int tab) => setState(() => _tab = tab);

  @override
  Widget build(BuildContext context) => StreamBuilder<List<ModerationReport>>(
    stream: _reports,
    builder: (context, reports) => StreamBuilder<List<AdminUser>>(
      stream: _users,
      builder: (context, users) => StreamBuilder<List<Listing>>(
        stream: _listings,
        builder: (context, listings) {
          final data = _AdminData(
            reports: reports.data,
            users: users.data,
            listings: listings.data,
            error: reports.hasError || users.hasError || listings.hasError,
          );
          final open = data.openReports.length;
          return Scaffold(
            backgroundColor: AppColors.canvas,
            appBar: AppBar(
              automaticallyImplyLeading: false,
              title: Row(
                children: [
                  const Icon(
                    Icons.admin_panel_settings_rounded,
                    color: AppColors.accent,
                  ),
                  const SizedBox(width: 8),
                  Text(_titles[_tab]),
                ],
              ),
              actions: [
                IconButton(
                  tooltip: 'Gérer les catégories',
                  onPressed: () =>
                      go(context, const ModerationCategoriesScreen()),
                  icon: const Icon(Icons.category_outlined),
                ),
              ],
            ),
            body: IndexedStack(
              index: _tab,
              children: [
                _DashboardTab(data: data, onOpenTab: _open),
                _ReportsTab(data: data),
                _ListingsTab(data: data),
                _UsersTab(data: data),
                const _AdminAccountTab(),
              ],
            ),
            bottomNavigationBar: NavigationBar(
              selectedIndex: _tab,
              onDestinationSelected: _open,
              labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
              destinations: [
                const NavigationDestination(
                  icon: Icon(Icons.space_dashboard_outlined),
                  selectedIcon: Icon(Icons.space_dashboard_rounded),
                  label: 'Tableau',
                ),
                NavigationDestination(
                  icon: Badge(
                    isLabelVisible: open > 0,
                    label: Text('$open'),
                    child: const Icon(Icons.flag_outlined),
                  ),
                  selectedIcon: Badge(
                    isLabelVisible: open > 0,
                    label: Text('$open'),
                    child: const Icon(Icons.flag_rounded),
                  ),
                  label: 'Signalements',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.storefront_outlined),
                  selectedIcon: Icon(Icons.storefront_rounded),
                  label: 'Annonces',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.group_outlined),
                  selectedIcon: Icon(Icons.group_rounded),
                  label: 'Utilisateurs',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.person_outline_rounded),
                  selectedIcon: Icon(Icons.person_rounded),
                  label: 'Compte',
                ),
              ],
            ),
          );
        },
      ),
    ),
  );
}

/// The administrator's own account: identity, categories, logout.
class _AdminAccountTab extends StatelessWidget {
  const _AdminAccountTab();

  @override
  Widget build(BuildContext context) {
    final app = context.read<AppController>();
    final user = currentFirebaseUserOrNull();
    final name = user?.displayName?.trim().isNotEmpty == true
        ? user!.displayName!
        : 'Administrateur';
    final profile = app.enrichSeller(
      UserProfile(
        id: user?.uid ?? '',
        name: name,
        initials: initialsFor(name),
        school: '',
        field: '',
        location: '',
      ),
    );
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _Panel(
          title: 'Compte administrateur',
          child: Row(
            children: [
              Avatar(user: profile, size: 56),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (user?.email != null)
                      Text(
                        user!.email!,
                        style: const TextStyle(color: AppColors.muted),
                      ),
                    const SizedBox(height: 6),
                    const _Badge('Administrateur', color: AppColors.accentDark),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.category_outlined),
                title: const Text('Gérer les catégories'),
                subtitle: const Text('Ajouter, renommer ou masquer'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => go(context, const ModerationCategoriesScreen()),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.person_outline_rounded),
                title: const Text('Modifier mon profil'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => go(context, const EditProfileScreen()),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(
                  Icons.logout_rounded,
                  color: AppColors.danger,
                ),
                title: const Text(
                  'Se déconnecter',
                  style: TextStyle(color: AppColors.danger),
                ),
                onTap: () async {
                  app.stopFirestoreStreams();
                  await signOut();
                  if (!context.mounted) return;
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(builder: (_) => const LoginScreen()),
                    (_) => false,
                  );
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Un compte administrateur ne publie pas d’annonces et n’achète '
          'pas : il modère la plateforme.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.muted, fontSize: 12),
        ),
      ],
    );
  }
}

/// What the three streams gave so far (null = still loading).
class _AdminData {
  const _AdminData({
    required this.reports,
    required this.users,
    required this.listings,
    required this.error,
  });

  final List<ModerationReport>? reports;
  final List<AdminUser>? users;
  final List<Listing>? listings;
  final bool error;

  List<ModerationReport> get openReports =>
      (reports ?? const []).where((r) => r.isOpen).toList();

  int listingsOf(String userId) =>
      (listings ?? const []).where((l) => l.seller.id == userId).length;

  int reportsAgainst(String userId) =>
      (reports ?? const []).where((r) => r.targetOwnerId == userId).length;
}

Widget _loadingOrError(_AdminData data) => Center(
  child: data.error
      ? const Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Impossible de charger les données d’administration.\n'
            'Les règles Firestore autorisent-elles la lecture aux '
            'administrateurs ?',
            textAlign: TextAlign.center,
          ),
        )
      : const CircularProgressIndicator(),
);

// ---------------------------------------------------------------- Dashboard

class _DashboardTab extends StatelessWidget {
  const _DashboardTab({required this.data, required this.onOpenTab});
  final _AdminData data;
  final ValueChanged<int> onOpenTab;

  @override
  Widget build(BuildContext context) {
    final reports = data.reports;
    final users = data.users;
    final listings = data.listings;
    if (reports == null || users == null || listings == null) {
      return _loadingOrError(data);
    }
    final weekAgo = DateTime.now().subtract(const Duration(days: 7));
    final closedThisWeek = reports
        .where((r) => !r.isOpen && (r.reviewedAt?.isAfter(weekAgo) ?? false))
        .length;
    final suspended = users.where((u) => u.isSuspended).length;
    final online = listings
        .where((l) => l.status == ListingStatus.active)
        .length;
    final sold = listings.where((l) => l.status == ListingStatus.sold).length;
    final newUsers = users
        .where((u) => u.createdAt?.isAfter(weekAgo) ?? false)
        .length;

    // Most frequent report reasons.
    final reasons = <String, int>{};
    for (final report in reports) {
      reasons[report.reason] = (reasons[report.reason] ?? 0) + 1;
    }
    final topReasons = reasons.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    // Listings per category.
    final categories = <String, int>{};
    for (final listing in listings) {
      categories[listing.category] = (categories[listing.category] ?? 0) + 1;
    }
    final topCategories = categories.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.55,
          children: [
            _StatTile(
              icon: Icons.flag_outlined,
              value: '${data.openReports.length}',
              label: 'Signalements ouverts',
              color: data.openReports.isEmpty
                  ? AppColors.greenDark
                  : AppColors.danger,
              onTap: () => onOpenTab(1),
            ),
            _StatTile(
              icon: Icons.task_alt_rounded,
              value: '$closedThisWeek',
              label: 'Traités en 7 jours',
              color: AppColors.greenDark,
              onTap: () => onOpenTab(1),
            ),
            _StatTile(
              icon: Icons.storefront_outlined,
              value: '$online',
              label: 'Annonces en ligne',
              color: AppColors.accentDark,
              onTap: () => onOpenTab(2),
            ),
            _StatTile(
              icon: Icons.sell_outlined,
              value: '$sold',
              label: 'Annonces vendues',
              color: AppColors.accentDark,
              onTap: () => onOpenTab(2),
            ),
            _StatTile(
              icon: Icons.group_outlined,
              value: '${users.length}',
              label: newUsers == 0
                  ? 'Utilisateurs'
                  : 'Utilisateurs (+$newUsers cette semaine)',
              color: AppColors.accentDark,
              onTap: () => onOpenTab(3),
            ),
            _StatTile(
              icon: Icons.block_rounded,
              value: '$suspended',
              label: 'Comptes suspendus',
              color: suspended == 0 ? AppColors.muted : AppColors.danger,
              onTap: () => onOpenTab(3),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _Panel(
          title: 'Motifs de signalement',
          child: topReasons.isEmpty
              ? const Text('Aucun signalement pour le moment.')
              : Column(
                  children: [
                    for (final entry in topReasons.take(5))
                      _BarRow(
                        label: entry.key,
                        value: entry.value,
                        max: topReasons.first.value,
                        color: AppColors.danger,
                      ),
                  ],
                ),
        ),
        const SizedBox(height: 12),
        _Panel(
          title: 'Annonces par catégorie',
          child: topCategories.isEmpty
              ? const Text('Aucune annonce.')
              : Column(
                  children: [
                    for (final entry in topCategories.take(6))
                      _BarRow(
                        label: entry.key,
                        value: entry.value,
                        max: topCategories.first.value,
                        color: AppColors.accent,
                      ),
                  ],
                ),
        ),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            leading: const Icon(Icons.category_outlined),
            title: const Text('Gérer les catégories'),
            subtitle: const Text('Ajouter, renommer ou masquer'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => go(context, const ModerationCategoriesScreen()),
          ),
        ),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String value;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.surface,
    borderRadius: BorderRadius.circular(16),
    child: InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.line),
        ),
        child: Semantics(
          label: '$label : $value',
          excludeSemantics: true,
          button: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(icon, color: color, size: 22),
              Text(
                value,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
              Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, color: AppColors.muted),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _Panel extends StatelessWidget {
  const _Panel({required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.line),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
        ),
        const SizedBox(height: 12),
        child,
      ],
    ),
  );
}

class _BarRow extends StatelessWidget {
  const _BarRow({
    required this.label,
    required this.value,
    required this.max,
    required this.color,
  });

  final String label;
  final int value;
  final int max;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Semantics(
      label: '$label : $value',
      excludeSemantics: true,
      child: Row(
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13),
            ),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: max == 0 ? 0 : value / max,
                minHeight: 8,
                color: color,
                backgroundColor: color.withValues(alpha: .12),
              ),
            ),
          ),
          SizedBox(
            width: 36,
            child: Text(
              '$value',
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    ),
  );
}

// ------------------------------------------------------------------ Reports

class _ReportsTab extends StatefulWidget {
  const _ReportsTab({required this.data});
  final _AdminData data;

  @override
  State<_ReportsTab> createState() => _ReportsTabState();
}

class _ReportsTabState extends State<_ReportsTab> {
  bool _history = false;

  @override
  Widget build(BuildContext context) {
    final all = widget.data.reports;
    if (all == null) return _loadingOrError(widget.data);
    final shown = all.where((r) => r.isOpen != _history).toList();
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SegmentedButton<bool>(
          segments: [
            ButtonSegment(
              value: false,
              label: Text('Ouverts (${widget.data.openReports.length})'),
              icon: const Icon(Icons.flag_outlined),
            ),
            const ButtonSegment(
              value: true,
              label: Text('Historique'),
              icon: Icon(Icons.history_rounded),
            ),
          ],
          selected: {_history},
          onSelectionChanged: (value) => setState(() => _history = value.first),
        ),
        const SizedBox(height: 16),
        if (shown.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 48),
            child: Column(
              children: [
                Icon(
                  _history ? Icons.history_rounded : Icons.verified_outlined,
                  size: 48,
                  color: AppColors.muted,
                ),
                const SizedBox(height: 12),
                Text(
                  _history
                      ? 'Aucun signalement traité pour le moment.'
                      : 'Aucun signalement ouvert. Tout est en ordre.',
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        for (final report in shown) ...[
          _ReportCard(report: report, data: widget.data),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}

class _ReportCard extends StatelessWidget {
  const _ReportCard({required this.report, required this.data});

  final ModerationReport report;
  final _AdminData data;

  Listing? _listing() {
    if (report.targetType != 'listing') return null;
    for (final listing in data.listings ?? const <Listing>[]) {
      if (listing.id == report.targetId) return listing;
    }
    return null;
  }

  AdminUser? _owner() {
    for (final user in data.users ?? const <AdminUser>[]) {
      if (user.id == report.targetOwnerId) return user;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final app = context.read<AppController>();
    final listing = _listing();
    final owner = _owner();
    final statusColor = switch (report.status) {
      'resolved' => AppColors.greenDark,
      'dismissed' => AppColors.muted,
      _ => AppColors.danger,
    };
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  report.targetType == 'listing'
                      ? Icons.sell_outlined
                      : Icons.person_outline_rounded,
                  size: 18,
                  color: AppColors.muted,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    report.targetLabel,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                _Badge(report.statusLabel, color: statusColor),
              ],
            ),
            const SizedBox(height: 8),
            Text('Motif : ${report.reason}'),
            if (report.details.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                '« ${report.details} »',
                style: const TextStyle(fontStyle: FontStyle.italic),
              ),
            ],
            const SizedBox(height: 6),
            Text(
              'Signalé par ${report.reporterName} · '
              '${shortDate(report.createdAt)} à ${timeLabel(report.createdAt)}',
              style: const TextStyle(fontSize: 12, color: AppColors.muted),
            ),
            if (owner != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'Propriétaire : ${owner.displayName}'
                  '${owner.isSuspended ? ' (suspendu)' : ''} · '
                  '${data.reportsAgainst(owner.id)} signalement(s) au total',
                  style: const TextStyle(fontSize: 12, color: AppColors.muted),
                ),
              ),
            if (!report.isOpen && report.resolution.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                'Décision : ${report.resolution}',
                style: const TextStyle(fontSize: 12),
              ),
            ],
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                if (listing != null)
                  TextButton.icon(
                    onPressed: () =>
                        go(context, ListingDetailScreen(item: listing)),
                    icon: const Icon(Icons.visibility_outlined, size: 18),
                    label: const Text('Voir l’annonce'),
                  ),
                if (owner != null)
                  TextButton.icon(
                    onPressed: () =>
                        go(context, ProfilePage(user: _profileOf(app, owner))),
                    icon: const Icon(Icons.person_search_outlined, size: 18),
                    label: const Text('Voir le profil'),
                  ),
              ],
            ),
            if (report.isOpen) ...[
              const Divider(height: 20),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (report.targetType == 'listing')
                    FilledButton.tonalIcon(
                      onPressed: () async {
                        if (!await _confirm(
                          context,
                          title: 'Retirer l’annonce ?',
                          message:
                              '« ${report.targetLabel} » sera supprimée '
                              'définitivement et le signalement sera résolu.',
                          action: 'Retirer',
                        )) {
                          return;
                        }
                        if (!context.mounted) return;
                        await _run(
                          context,
                          () => removeListing(
                            listingId: report.targetId,
                            reportId: report.id,
                          ),
                          'Annonce retirée.',
                        );
                      },
                      icon: const Icon(Icons.delete_outline_rounded),
                      label: const Text('Retirer l’annonce'),
                    ),
                  if (owner == null || !owner.isSuspended)
                    OutlinedButton.icon(
                      onPressed: report.targetOwnerId == app.currentUserId
                          ? null
                          : () async {
                              if (!await _confirm(
                                context,
                                title: 'Suspendre le compte ?',
                                message:
                                    'Le membre ne pourra plus utiliser 9ach '
                                    'jusqu’à sa réactivation.',
                                action: 'Suspendre',
                              )) {
                                return;
                              }
                              if (!context.mounted) return;
                              await _run(
                                context,
                                () => changeAccountStatus(
                                  userId: report.targetOwnerId,
                                  suspended: true,
                                ),
                                'Compte suspendu.',
                              );
                            },
                      icon: const Icon(Icons.block_rounded),
                      label: const Text('Suspendre'),
                    ),
                  TextButton(
                    onPressed: () => _run(
                      context,
                      () => resolveReport(
                        reportId: report.id,
                        dismissed: false,
                        resolution: 'Traité par l’administration.',
                      ),
                      'Signalement résolu.',
                    ),
                    child: const Text('Résoudre'),
                  ),
                  TextButton(
                    onPressed: () => _run(
                      context,
                      () => resolveReport(
                        reportId: report.id,
                        dismissed: true,
                        resolution: 'Signalement non fondé.',
                      ),
                      'Signalement classé.',
                    ),
                    child: const Text('Classer sans suite'),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ----------------------------------------------------------------- Listings

class _ListingsTab extends StatefulWidget {
  const _ListingsTab({required this.data});
  final _AdminData data;

  @override
  State<_ListingsTab> createState() => _ListingsTabState();
}

class _ListingsTabState extends State<_ListingsTab> {
  String _query = '';
  ListingStatus? _status;

  @override
  Widget build(BuildContext context) {
    final all = widget.data.listings;
    if (all == null) return _loadingOrError(widget.data);
    final words = foldForSearch(_query)
        .split(' ')
        .where((w) => w.isNotEmpty)
        .toList();
    final reported = {
      for (final r in widget.data.openReports)
        if (r.targetType == 'listing') r.targetId,
    };
    final shown = all.where((listing) {
      if (_status != null && listing.status != _status) return false;
      final text = foldForSearch(
        '${listing.title} ${listing.seller.name} ${listing.category}',
      );
      return words.every(text.contains);
    }).toList();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: TextField(
            decoration: const InputDecoration(
              hintText: 'Titre, vendeur ou catégorie',
              prefixIcon: Icon(Icons.search_rounded),
            ),
            onChanged: (value) => setState(() => _query = value),
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              for (final status in <ListingStatus?>[
                null,
                ...ListingStatus.values,
              ])
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(
                      status == null
                          ? 'Toutes (${all.length})'
                          : '${_statusLabel(status)} '
                                '(${all.where((l) => l.status == status).length})',
                    ),
                    selected: _status == status,
                    onSelected: (_) => setState(() => _status = status),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: shown.isEmpty
              ? const Center(child: Text('Aucune annonce trouvée.'))
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  itemCount: shown.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) => _AdminListingTile(
                    listing: shown[index],
                    reported: reported.contains(shown[index].id),
                  ),
                ),
        ),
      ],
    );
  }
}

class _AdminListingTile extends StatelessWidget {
  const _AdminListingTile({required this.listing, required this.reported});
  final Listing listing;
  final bool reported;

  @override
  Widget build(BuildContext context) {
    final image = listing.image;
    final remote = Uri.tryParse(image)?.hasScheme == true;
    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        contentPadding: const EdgeInsets.fromLTRB(12, 6, 4, 6),
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: SizedBox.square(
            dimension: 52,
            child: ColoredBox(
              color: AppColors.tileFor(listing.id),
              child: image.isEmpty
                  ? const Icon(Icons.image_outlined)
                  : remote
                  ? Image.network(
                      image,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) =>
                          const Icon(Icons.broken_image_outlined),
                    )
                  : Image.asset(image, fit: BoxFit.cover),
            ),
          ),
        ),
        title: Text(
          listing.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${price(listing.price)} · ${listing.seller.name}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 6,
              children: [
                _Badge(
                  _statusLabel(listing.status),
                  color: listing.status == ListingStatus.active
                      ? AppColors.greenDark
                      : AppColors.muted,
                ),
                if (reported) const _Badge('Signalée', color: AppColors.danger),
              ],
            ),
          ],
        ),
        onTap: () => go(context, ListingDetailScreen(item: listing)),
        trailing: IconButton(
          tooltip: 'Retirer l’annonce',
          icon: const Icon(
            Icons.delete_outline_rounded,
            color: AppColors.danger,
          ),
          onPressed: () async {
            if (!await _confirm(
              context,
              title: 'Retirer l’annonce ?',
              message:
                  '« ${listing.title} » de ${listing.seller.name} sera '
                  'supprimée définitivement. Les signalements ouverts à son '
                  'sujet seront résolus.',
              action: 'Retirer',
            )) {
              return;
            }
            if (!context.mounted) return;
            await _run(
              context,
              () => removeListingAsModerator(listing.id),
              'Annonce retirée.',
            );
          },
        ),
      ),
    );
  }
}

// -------------------------------------------------------------------- Users

enum _UserFilter { all, active, suspended, moderators }

class _UsersTab extends StatefulWidget {
  const _UsersTab({required this.data});
  final _AdminData data;

  @override
  State<_UsersTab> createState() => _UsersTabState();
}

class _UsersTabState extends State<_UsersTab> {
  String _query = '';
  _UserFilter _filter = _UserFilter.all;

  @override
  Widget build(BuildContext context) {
    final all = widget.data.users;
    if (all == null) return _loadingOrError(widget.data);
    final words = foldForSearch(_query)
        .split(' ')
        .where((w) => w.isNotEmpty)
        .toList();
    bool matches(_UserFilter filter, AdminUser user) => switch (filter) {
      _UserFilter.all => true,
      _UserFilter.active => !user.isSuspended,
      _UserFilter.suspended => user.isSuspended,
      _UserFilter.moderators => user.isModerator,
    };
    final shown = all.where((user) {
      if (!matches(_filter, user)) return false;
      final text = foldForSearch(
        '${user.displayName} ${user.school} ${user.field}',
      );
      return words.every(text.contains);
    }).toList();
    String label(_UserFilter f) {
      final n = all.where((u) => matches(f, u)).length;
      return switch (f) {
        _UserFilter.all => 'Tous ($n)',
        _UserFilter.active => 'Actifs ($n)',
        _UserFilter.suspended => 'Suspendus ($n)',
        _UserFilter.moderators => 'Administrateurs ($n)',
      };
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: TextField(
            decoration: const InputDecoration(
              hintText: 'Nom, établissement ou filière',
              prefixIcon: Icon(Icons.search_rounded),
            ),
            onChanged: (value) => setState(() => _query = value),
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              for (final f in _UserFilter.values)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(label(f)),
                    selected: _filter == f,
                    onSelected: (_) => setState(() => _filter = f),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: shown.isEmpty
              ? const Center(child: Text('Aucun compte trouvé.'))
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  itemCount: shown.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) =>
                      _UserTile(user: shown[index], data: widget.data),
                ),
        ),
      ],
    );
  }
}

class _UserTile extends StatelessWidget {
  const _UserTile({required this.user, required this.data});
  final AdminUser user;
  final _AdminData data;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final profile = _profileOf(app, user);
    final listings = data.listingsOf(user.id);
    final reports = data.reportsAgainst(user.id);
    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        contentPadding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
        leading: Avatar(user: profile, size: 46),
        title: Row(
          children: [
            Flexible(
              child: Text(
                user.displayName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            if (user.isModerator) ...[
              const SizedBox(width: 6),
              const _Badge('Administrateur', color: AppColors.accentDark),
            ],
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (user.school.isNotEmpty)
              Text(user.school, maxLines: 1, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 4),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                _Badge(
                  user.isSuspended ? 'Suspendu' : 'Actif',
                  color: user.isSuspended
                      ? AppColors.danger
                      : AppColors.greenDark,
                ),
                _Badge('$listings annonce(s)', color: AppColors.muted),
                if (reports > 0)
                  _Badge('$reports signalement(s)', color: AppColors.danger),
              ],
            ),
          ],
        ),
        trailing: const Icon(Icons.more_vert_rounded),
        onTap: () => _openActions(context, app, profile, listings),
      ),
    );
  }

  Future<void> _openActions(
    BuildContext context,
    AppController app,
    UserProfile profile,
    int listings,
  ) async {
    final me = user.id == app.currentUserId;
    final canSuspend = !me && !user.isModerator;
    final choice = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Avatar(user: profile, size: 40),
              title: Text(
                user.displayName,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              subtitle: Text(
                [
                  if (user.field.isNotEmpty) user.field,
                  if (user.createdAt != null)
                    'inscrit le ${fullDate(user.createdAt!)}',
                ].join(' · '),
              ),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.person_search_outlined),
              title: const Text('Voir le profil public'),
              onTap: () => Navigator.pop(sheet, 'profile'),
            ),
            if (canSuspend)
              ListTile(
                leading: Icon(
                  user.isSuspended
                      ? Icons.lock_open_rounded
                      : Icons.block_rounded,
                  color: user.isSuspended
                      ? AppColors.greenDark
                      : AppColors.danger,
                ),
                title: Text(
                  user.isSuspended
                      ? 'Réactiver le compte'
                      : 'Suspendre le compte',
                ),
                onTap: () => Navigator.pop(sheet, 'status'),
              ),
            if (!me && listings > 0)
              ListTile(
                leading: const Icon(
                  Icons.delete_sweep_outlined,
                  color: AppColors.danger,
                ),
                title: Text('Retirer ses $listings annonce(s)'),
                onTap: () => Navigator.pop(sheet, 'listings'),
              ),
            if (!canSuspend)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: Text(
                  me
                      ? 'Tu ne peux pas suspendre ton propre compte.'
                      : 'Un administrateur ne peut pas être suspendu depuis '
                            'l’application.',
                  style: const TextStyle(color: AppColors.muted, fontSize: 12),
                ),
              ),
          ],
        ),
      ),
    );
    if (choice == null || !context.mounted) return;
    switch (choice) {
      case 'profile':
        go(context, ProfilePage(user: profile));
      case 'status':
        final suspend = !user.isSuspended;
        if (suspend &&
            !await _confirm(
              context,
              title: 'Suspendre ${user.displayName} ?',
              message:
                  'Le membre ne pourra plus publier, écrire ni consulter '
                  'les annonces jusqu’à sa réactivation.',
              action: 'Suspendre',
            )) {
          return;
        }
        if (!context.mounted) return;
        await _run(
          context,
          () => changeAccountStatus(userId: user.id, suspended: suspend),
          suspend ? 'Compte suspendu.' : 'Compte réactivé.',
        );
      case 'listings':
        if (!await _confirm(
          context,
          title: 'Retirer toutes ses annonces ?',
          message:
              'Les $listings annonce(s) de ${user.displayName} seront '
              'supprimées définitivement.',
          action: 'Tout retirer',
        )) {
          return;
        }
        if (!context.mounted) return;
        await _run(
          context,
          () => removeAllListingsOf(user.id),
          'Annonces retirées.',
        );
    }
  }
}
