import 'package:flutter/material.dart';

import '../services/api_client.dart';
import 'results_screen.dart';

const examplePrescription = '''Dr. Ayesha Khan, City Clinic
Rx
1. Tab Lexapro 10mg 1+0+0 x 1 month
2. Cap Risek 20mg OD AC x 2/52
3. Syp Calpol 5 ml TDS SOS''';

/// Shows prescription text for the user to check or correct before analysis.
/// Used both for typed text and for text read from a photo.
class TextEntryScreen extends StatefulWidget {
  const TextEntryScreen({super.key, required this.api, this.initialText = '', this.fromPhoto = false});

  final MediLensApi api;
  final String initialText;
  final bool fromPhoto;

  @override
  State<TextEntryScreen> createState() => _TextEntryScreenState();
}

class _TextEntryScreenState extends State<TextEntryScreen> {
  late final TextEditingController _text = TextEditingController(text: widget.initialText);
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _analyze() async {
    final text = _text.text.trim();
    if (text.isEmpty) {
      setState(() => _error = 'Type or paste the prescription first.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final analysis = await widget.api.analyze(text);
      if (!mounted) return;
      await Navigator.of(context).push(MaterialPageRoute(builder: (_) => ResultsScreen(analysis: analysis)));
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(widget.fromPhoto ? 'Check the text' : 'Enter prescription')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.fromPhoto
                    ? 'This is what was read from the photo. Correct anything that looks wrong, '
                        'especially medicine names, before continuing.'
                    : 'Type or paste the prescription, one medicine per line.',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 12),
              Expanded(
                child: TextField(
                  key: const Key('prescription-text'),
                  controller: _text,
                  maxLines: null,
                  expands: true,
                  textAlignVertical: TextAlignVertical.top,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    hintText: 'Tab Lexapro 10mg 1+0+0 x 1 month',
                  ),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
              ],
              const SizedBox(height: 12),
              if (!widget.fromPhoto)
                TextButton(
                  onPressed: _loading ? null : () => setState(() => _text.text = examplePrescription),
                  child: const Text('Try an example'),
                ),
              FilledButton.icon(
                onPressed: _loading ? null : _analyze,
                icon: _loading
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.medication_outlined),
                label: Text(_loading ? 'Reading your medicines…' : 'Explain my medicines'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
