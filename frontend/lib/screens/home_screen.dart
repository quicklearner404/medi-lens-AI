import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../services/api_client.dart';
import '../services/text_reader.dart';
import 'text_entry_screen.dart';

/// Picks a photo and returns its path, or null if the user cancelled.
typedef PhotoPicker = Future<String?> Function(ImageSource source);

Future<String?> _pickWithImagePicker(ImageSource source) async =>
    (await ImagePicker().pickImage(source: source, maxWidth: 2400))?.path;

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.api, this.textReader, this.pickPhoto = _pickWithImagePicker});

  final MediLensApi api;

  /// Null on the web, where on-device text recognition isn't available.
  final TextReader? textReader;
  final PhotoPicker pickPhoto;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _reading = false;

  Future<void> _scan(ImageSource source) async {
    final path = await widget.pickPhoto(source);
    if (path == null || !mounted) return;

    setState(() => _reading = true);
    String text;
    try {
      text = await widget.textReader!.readText(path);
    } catch (_) {
      text = '';
    } finally {
      if (mounted) setState(() => _reading = false);
    }
    if (!mounted) return;

    if (text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('No text could be read. Try again in good light, with the whole prescription in the frame.'),
      ));
      return;
    }
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => TextEntryScreen(api: widget.api, initialText: text, fromPhoto: true),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final api = widget.api;
    final canScan = widget.textReader != null;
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
              if (canScan) ...[
                FilledButton.icon(
                  onPressed: _reading ? null : () => _scan(ImageSource.camera),
                  icon: _reading
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.photo_camera_outlined),
                  label: Text(_reading ? 'Reading the photo…' : 'Scan a prescription'),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: _reading ? null : () => _scan(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_outlined),
                  label: const Text('Choose a photo'),
                ),
                const SizedBox(height: 8),
              ],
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
