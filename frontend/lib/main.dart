import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import 'screens/home_screen.dart';
import 'services/api_client.dart';
import 'services/text_reader.dart';
import 'theme.dart';

void main() {
  runApp(MediLensApp(api: MediLensApi(), textReader: kIsWeb ? null : OnDeviceTextReader()));
}

class MediLensApp extends StatelessWidget {
  const MediLensApp({super.key, required this.api, this.textReader});

  final MediLensApi api;
  final TextReader? textReader;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MediLens',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: HomeScreen(api: api, textReader: textReader),
    );
  }
}
