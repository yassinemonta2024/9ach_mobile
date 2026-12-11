import 'package:flutter/material.dart';

import 'package:nineach/core/theme/app_theme.dart';
import 'package:nineach/data/tunisian_institutions.dart';
import 'package:nineach/models/models.dart';

/// Searchable list of Tunisian institutions; sends the chosen exact name back
/// to the previous screen.
///
/// - Chapitre 5 §5: FutureBuilder with loading / error / empty / data.
/// - Chapitre 5 §7: « Réessayer » button that restarts the loading.
/// - Chapitre 4 §3.3: Navigator.pop(context, name) returns the choice.
///
/// Returns '' for "Tous les établissements" when [allowAll] is set, and the
/// typed text when [allowCustom] is set and the student enters their own.
class UniversityPickerScreen extends StatefulWidget {
  const UniversityPickerScreen({
    super.key,
    this.loadUniversities,
    this.selected = '',
    this.allowAll = false,
    this.allowCustom = false,
    this.title = 'Choisir mon établissement',
  });

  /// Replaced in tests; the app uses the curated [loadTunisianInstitutions].
  final Future<List<University>> Function()? loadUniversities;

  /// Exact name of the current choice, marked with a check.
  final String selected;
  final bool allowAll;
  final bool allowCustom;
  final String title;

  @override
  State<UniversityPickerScreen> createState() => _UniversityPickerScreenState();
}

class _UniversityPickerScreenState extends State<UniversityPickerScreen> {
  late Future<List<University>> universitiesFuture;
  final _search = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    // Created once here, so the list is not reloaded on every rebuild.
    universitiesFuture = _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<List<University>> _load() =>
      (widget.loadUniversities ?? loadTunisianInstitutions)();

  void reloadUniversities() {
    setState(() {
      universitiesFuture = _load();
    });
  }

  Future<void> _enterCustom() async {
    final value = await showDialog<String>(
      context: context,
      builder: (_) => _CustomInstitutionDialog(
        initialText: institutionNamed(widget.selected) == null
            ? widget.selected
            : '',
      ),
    );
    final name = value?.trim() ?? '';
    if (!mounted || name.isEmpty) return;
    Navigator.pop(context, name);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: FutureBuilder<List<University>>(
        future: universitiesFuture,
        builder: (context, snapshot) {
          // 1. Loading
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          // 2. Error
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.wifi_off_rounded, size: 40),
                    const SizedBox(height: 12),
                    const Text(
                      'Impossible de charger la liste des établissements.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: reloadUniversities,
                      child: const Text('Réessayer'),
                    ),
                  ],
                ),
              ),
            );
          }

          // 3. Data (possibly empty after the search)
          final all = snapshot.data ?? const <University>[];
          final rows = _rows(all);
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: TextField(
                  controller: _search,
                  onChanged: (value) => setState(() => _query = value),
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: 'Rechercher (nom, sigle, ville)',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _query.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Effacer',
                            icon: const Icon(Icons.close_rounded),
                            onPressed: () => setState(() {
                              _search.clear();
                              _query = '';
                            }),
                          ),
                  ),
                ),
              ),
              Expanded(
                child: rows.isEmpty
                    ? _EmptySearch(
                        onCustom: widget.allowCustom ? _enterCustom : null,
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.only(bottom: 24),
                        itemCount: rows.length,
                        itemBuilder: (context, index) => rows[index],
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  /// Flat list of rows for ListView.builder: optional "all", section headers,
  /// institutions, optional manual entry.
  List<Widget> _rows(List<University> all) {
    final matches = all.where((u) => institutionMatches(u, _query)).toList();
    final public = matches
        .where((u) => u.sector == InstitutionSector.public)
        .toList();
    final private = matches
        .where((u) => u.sector == InstitutionSector.private)
        .toList();
    final searching = _query.trim().isNotEmpty;
    final custom =
        widget.selected.isNotEmpty &&
        !all.any((u) => u.name == widget.selected);

    return [
      if (widget.allowAll && !searching)
        _ChoiceTile(
          leading: const Icon(Icons.public_rounded, color: AppColors.accent),
          title: 'Tous les établissements',
          subtitle: 'Voir toutes les annonces',
          selected: widget.selected.isEmpty,
          onTap: () => Navigator.pop(context, ''),
        ),
      if (custom && !searching)
        _ChoiceTile(
          leading: const Icon(Icons.edit_note_rounded, color: AppColors.accent),
          title: widget.selected,
          subtitle: 'Saisi à la main',
          selected: true,
          onTap: () => Navigator.pop(context, widget.selected),
        ),
      if (public.isNotEmpty) _SectionHeader('Public', public.length),
      for (final u in public) _institutionTile(u),
      if (private.isNotEmpty) _SectionHeader('Privé', private.length),
      for (final u in private) _institutionTile(u),
      if (widget.allowCustom && matches.isNotEmpty)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: OutlinedButton.icon(
            onPressed: _enterCustom,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Mon établissement n’est pas dans la liste'),
          ),
        ),
    ];
  }

  Widget _institutionTile(University university) => _ChoiceTile(
    leading: _InstitutionBadge(university),
    title: university.name,
    subtitle: [
      if (university.shortName.isNotEmpty) university.shortName,
      if (university.city.isNotEmpty) university.city,
    ].join(' · '),
    selected: university.name == widget.selected,
    onTap: () => Navigator.pop(context, university.name),
  );
}

/// Text entry for an institution missing from the list. Owns its controller
/// so it is disposed only after the closing animation.
class _CustomInstitutionDialog extends StatefulWidget {
  const _CustomInstitutionDialog({required this.initialText});
  final String initialText;

  @override
  State<_CustomInstitutionDialog> createState() =>
      _CustomInstitutionDialogState();
}

class _CustomInstitutionDialogState extends State<_CustomInstitutionDialog> {
  late final _controller = TextEditingController(text: widget.initialText);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Mon établissement'),
    content: TextField(
      controller: _controller,
      autofocus: true,
      maxLength: 120,
      textCapitalization: TextCapitalization.sentences,
      decoration: const InputDecoration(
        hintText: 'Nom complet de l’établissement',
      ),
      onSubmitted: (text) => Navigator.pop(context, text),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Annuler'),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context, _controller.text),
        child: const Text('Valider'),
      ),
    ],
  );
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.label, this.count);
  final String label;
  final int count;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 6),
      child: Text(
        '${label.toUpperCase()} · $count',
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.8,
          color: AppColors.muted,
        ),
      ),
    ),
  );
}

class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile({
    required this.leading,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final Widget leading;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    leading: leading,
    title: Text(
      title,
      style: TextStyle(
        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
      ),
    ),
    subtitle: subtitle.isEmpty ? null : Text(subtitle),
    selected: selected,
    selectedColor: AppColors.accentDark,
    selectedTileColor: AppColors.accentSoft,
    trailing: selected
        ? const Icon(Icons.check_circle_rounded, color: AppColors.accent)
        : null,
    onTap: onTap,
  );
}

/// Round badge with the acronym (or the first letter), tinted by sector.
class _InstitutionBadge extends StatelessWidget {
  const _InstitutionBadge(this.university);
  final University university;

  @override
  Widget build(BuildContext context) {
    final private = university.sector == InstitutionSector.private;
    final text = university.shortName.isNotEmpty
        ? university.shortName
        : (university.name.isEmpty ? '?' : university.name[0]);
    return ExcludeSemantics(
      child: Container(
        width: 44,
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: private ? AppColors.amberSoft : AppColors.accentSoft,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: FittedBox(
            child: Text(
              text,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: private ? const Color(0xFF8A5A00) : AppColors.accentDark,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptySearch extends StatelessWidget {
  const _EmptySearch({this.onCustom});
  final VoidCallback? onCustom;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.search_off_rounded,
            size: 40,
            color: AppColors.muted,
          ),
          const SizedBox(height: 12),
          const Text('Aucun établissement trouvé', textAlign: TextAlign.center),
          if (onCustom != null) ...[
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: onCustom,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Saisir mon établissement'),
            ),
          ],
        ],
      ),
    ),
  );
}
