import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/analysis.dart';

/// Everything MediLens knows about one medicine on the prescription.
///
/// Order matters: the "don't stop suddenly" warning and anything the user must
/// double-check come before the explanation.
class MedicineCardView extends StatelessWidget {
  const MedicineCardView({super.key, required this.card});

  final MedicineCard card;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final info = card.info;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(card.writtenName, style: theme.textTheme.titleLarge),
            Text(
              card.recognised ? card.genericName ?? '' : 'Not recognised',
              style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
            if (info?.stopGradually != null) ...[
              const SizedBox(height: 12),
              StopGraduallyBanner(labelText: info!.stopGradually!),
            ],
            for (final note in card.needsReview) ...[
              const SizedBox(height: 8),
              _ReviewNote(text: note),
            ],
            const SizedBox(height: 16),
            _Section(
              title: 'How you were told to take it',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(card.directions.summary, style: theme.textTheme.bodyLarge),
                  const SizedBox(height: 4),
                  Text('Written as: ${card.line}',
                      style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                ],
              ),
            ),
            if (info?.summary != null) _Section(title: 'What it is', child: Text(info!.summary!)),
            if (info?.usedFor != null) _Section(title: 'Approved for', child: Text(info!.usedFor!)),
            if (info != null && (info.boxedWarning != null || info.keyWarnings.isNotEmpty))
              _Warnings(boxed: info.boxedWarning, warnings: info.keyWarnings),
            if (info != null && info.sources.isNotEmpty) _Sources(sources: info.sources),
          ],
        ),
      ),
    );
  }
}

class StopGraduallyBanner extends StatelessWidget {
  const StopGraduallyBanner({super.key, required this.labelText});

  final String labelText;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: scheme.errorContainer, borderRadius: BorderRadius.circular(12)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.warning_amber_rounded, color: scheme.onErrorContainer),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("Don't stop this medicine suddenly",
                    style: TextStyle(fontWeight: FontWeight.bold, color: scheme.onErrorContainer)),
                const SizedBox(height: 4),
                Text('Talk to your doctor before stopping or lowering the dose. The official label says:',
                    style: TextStyle(color: scheme.onErrorContainer)),
                const SizedBox(height: 4),
                Text('“$labelText”', style: TextStyle(fontStyle: FontStyle.italic, color: scheme.onErrorContainer)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ReviewNote extends StatelessWidget {
  const _ReviewNote({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(color: const Color(0xFFFFF4D6), borderRadius: BorderRadius.circular(8)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.help_outline, size: 18, color: Color(0xFF8A5A00)),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: const TextStyle(color: Color(0xFF5C3D00)))),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.primary)),
          const SizedBox(height: 4),
          child,
        ],
      ),
    );
  }
}

class _Warnings extends StatelessWidget {
  const _Warnings({required this.boxed, required this.warnings});

  final String? boxed;
  final List<String> warnings;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: EdgeInsets.zero,
        childrenPadding: const EdgeInsets.only(bottom: 8),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        title: Text('Warnings from the label (${warnings.length + (boxed == null ? 0 : 1)})'),
        children: [
          if (boxed != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text('Boxed warning: $boxed', style: const TextStyle(fontWeight: FontWeight.w600)),
            ),
          for (final w in warnings) Padding(padding: const EdgeInsets.only(bottom: 6), child: Text('• $w')),
        ],
      ),
    );
  }
}

class _Sources extends StatelessWidget {
  const _Sources({required this.sources});

  final List<Source> sources;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      children: [
        for (final s in sources)
          ActionChip(
            avatar: const Icon(Icons.open_in_new, size: 16),
            label: Text(s.name),
            onPressed: () => launchUrl(Uri.parse(s.url), mode: LaunchMode.externalApplication),
          ),
      ],
    );
  }
}
