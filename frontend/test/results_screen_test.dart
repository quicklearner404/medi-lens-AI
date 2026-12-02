import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:medilens/models/analysis.dart';
import 'package:medilens/screens/results_screen.dart';
import 'package:medilens/theme.dart';
import 'package:medilens/widgets/medicine_card.dart';

Analysis _sample() => Analysis.fromJson(
    jsonDecode(File('test/fixtures/analyze_response.json').readAsStringSync()) as Map<String, dynamic>);

Future<void> _show(WidgetTester tester, Analysis analysis) async {
  await tester.binding.setSurfaceSize(const Size(500, 3000));
  await tester.pumpWidget(MaterialApp(theme: buildTheme(), home: ResultsScreen(analysis: analysis)));
}

void main() {
  testWidgets('shows a card per medicine and the disclaimer', (tester) async {
    await _show(tester, _sample());

    expect(find.text('4 medicines'), findsOneWidget);
    // The list builds cards lazily, so scroll to each one.
    for (final name in ['Lexapro', 'Esita', 'omeprazol', 'Calpol']) {
      await tester.scrollUntilVisible(find.text(name), 300);
      expect(find.text(name), findsOneWidget);
    }
    await tester.scrollUntilVisible(find.textContaining('not medical advice'), 300);
    expect(find.textContaining('not medical advice'), findsOneWidget);
  });

  testWidgets('the stop-gradually warning appears only where the label has one', (tester) async {
    await _show(tester, _sample());

    expect(find.byType(StopGraduallyBanner), findsOneWidget);
    final banner = find.ancestor(of: find.byType(StopGraduallyBanner), matching: find.byType(MedicineCardView));
    expect(find.descendant(of: banner, matching: find.text('Lexapro')), findsOneWidget);
  });

  testWidgets('unrecognised medicine says so and still shows its directions', (tester) async {
    await _show(tester, _sample());

    expect(find.text('Not recognised'), findsOneWidget);
    expect(find.textContaining('"Esita" was not recognised'), findsOneWidget);
    expect(find.text('Once a day.'), findsOneWidget);
  });

  testWidgets('spelling-corrected match asks the user to confirm', (tester) async {
    await _show(tester, _sample());

    expect(find.textContaining('Read as "omeprazole". Please confirm'), findsOneWidget);
  });

  testWidgets('empty result explains what to check', (tester) async {
    await _show(tester, const Analysis(medicines: [], disclaimer: 'x'));

    expect(find.textContaining('No medicines were found'), findsOneWidget);
  });
}
