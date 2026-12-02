import 'package:flutter/material.dart';

import '../models/analysis.dart';
import '../widgets/medicine_card.dart';

class ResultsScreen extends StatelessWidget {
  const ResultsScreen({super.key, required this.analysis});

  final Analysis analysis;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text('${analysis.medicines.length} medicine${analysis.medicines.length == 1 ? '' : 's'}')),
      body: analysis.medicines.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'No medicines were found. Medicine lines usually start with Tab, Cap or Syp. '
                  'Check the text and try again.',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: analysis.medicines.length + 1,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, i) {
                if (i == analysis.medicines.length) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(analysis.disclaimer,
                        style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                  );
                }
                return MedicineCardView(card: analysis.medicines[i]);
              },
            ),
    );
  }
}
