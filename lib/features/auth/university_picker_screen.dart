import 'package:flutter/material.dart';

import 'package:nineach/data/university_api.dart';
import 'package:nineach/models/models.dart';

/// Shows the universities loaded from the REST API and sends the chosen name
/// back to the previous screen.
///
/// - Chapitre 5 §5: FutureBuilder with loading / error / empty / data.
/// - Chapitre 5 §7: « Réessayer » button that restarts the request.
/// - Chapitre 4 §3.3: Navigator.pop(context, name) returns the choice.
class UniversityPickerScreen extends StatefulWidget {
  const UniversityPickerScreen({super.key, this.loadUniversities});

  /// Replaced in tests; the app uses [fetchUniversities].
  final Future<List<University>> Function()? loadUniversities;

  @override
  State<UniversityPickerScreen> createState() => _UniversityPickerScreenState();
}

class _UniversityPickerScreenState extends State<UniversityPickerScreen> {
  late Future<List<University>> universitiesFuture;

  @override
  void initState() {
    super.initState();
    // Created once here, so the API is not called again on every rebuild.
    universitiesFuture = _load();
  }

  Future<List<University>> _load() =>
      (widget.loadUniversities ?? fetchUniversities)();

  void reloadUniversities() {
    setState(() {
      universitiesFuture = _load();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Choisir mon université')),
      body: FutureBuilder<List<University>>(
        future: universitiesFuture,
        builder: (context, snapshot) {
          // 1. Loading
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          // 2. Error (no Internet, server down…)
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
                      'Impossible de charger la liste des universités.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Tu peux aussi écrire ton établissement à la main.',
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

          // 3. Empty
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('Aucune université trouvée'));
          }

          // 4. Data
          final universities = snapshot.data!;
          return ListView.builder(
            itemCount: universities.length,
            itemBuilder: (context, index) {
              final university = universities[index];
              return ListTile(
                leading: CircleAvatar(child: Text(university.name[0])),
                title: Text(university.name),
                subtitle: Text(university.website),
                onTap: () {
                  Navigator.pop(context, university.name);
                },
              );
            },
          );
        },
      ),
    );
  }
}
