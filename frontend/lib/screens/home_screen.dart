import 'package:flutter/material.dart';

import '../services/api_client.dart';
import 'text_entry_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.api});

  final MediLensApi api;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('MediLens')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              Icon(Icons.medication_liquid_outlined, size: 64, color: theme.colorScheme.primary),
              const SizedBox(height: 16),
              Text('Understand your prescription', textAlign: TextAlign.center, style: theme.textTheme.headlineSmall),
              const SizedBox(height: 8),
              Text(
                'See what each medicine is, how you were told to take it, and what to watch out for, '
                'from official drug information.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
              const Spacer(),
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context)
                    .push(MaterialPageRoute(builder: (_) => TextEntryScreen(api: api))),
                icon: const Icon(Icons.keyboard_outlined),
                label: const Text('Type or paste text'),
              ),
              const SizedBox(height: 16),
              Text(
                'Not medical advice. Ask your doctor or pharmacist before starting, stopping or changing a medicine.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
