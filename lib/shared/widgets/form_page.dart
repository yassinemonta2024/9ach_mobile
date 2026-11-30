import 'package:flutter/material.dart';

class FormPage extends StatelessWidget {
  const FormPage({super.key, required this.title, required this.fields});
  final String title;
  final List<String> fields;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(),
    body: ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.headlineMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 20),
        ...fields.map(
          (x) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: TextField(
              obscureText: x == 'Mot de passe',
              decoration: InputDecoration(labelText: x),
            ),
          ),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Enregistrer'),
        ),
      ],
    ),
  );
}

class InfoPage extends StatelessWidget {
  const InfoPage({
    super.key,
    required this.title,
    required this.body,
    this.image,
    this.actions = const [],
  });
  final String title, body;
  final String? image;
  final List<Widget> actions;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: ListView(
      padding: const EdgeInsets.all(24),
      children: [
        if (image != null)
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Image.asset(image!, height: 280, fit: BoxFit.cover),
          ),
        if (image != null) const SizedBox(height: 20),
        Text(body, style: const TextStyle(fontSize: 17, height: 1.5)),
        const SizedBox(height: 20),
        Wrap(spacing: 8, runSpacing: 8, children: actions),
      ],
    ),
  );
}
