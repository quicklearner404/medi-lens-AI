import 'package:flutter/material.dart';

import 'theme.dart';

void main() {
  runApp(const MediLensApp());
}

class MediLensApp extends StatelessWidget {
  const MediLensApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MediLens',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('MediLens')),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Understand what is on your prescription: what each medicine is, '
            'how you were told to take it, and what to watch out for.',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
