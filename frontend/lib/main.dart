import 'package:flutter/material.dart';

import 'screens/home_screen.dart';
import 'services/api_client.dart';
import 'theme.dart';

void main() {
  runApp(MediLensApp(api: MediLensApi()));
}

class MediLensApp extends StatelessWidget {
  const MediLensApp({super.key, required this.api});

  final MediLensApi api;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MediLens',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: HomeScreen(api: api),
    );
  }
}
