import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:medilens/main.dart';
import 'package:medilens/services/api_client.dart';
import 'package:medilens/widgets/medicine_card.dart';

final _response = File('test/fixtures/analyze_response.json').readAsStringSync();

MediLensApi _api(Future<http.Response> Function(http.Request) handler) =>
    MediLensApi(baseUrl: 'https://api.example', client: MockClient(handler));

Future<void> _openTextEntry(WidgetTester tester, MediLensApi api) async {
  await tester.binding.setSurfaceSize(const Size(500, 1000));
  await tester.pumpWidget(MediLensApp(api: api));
  await tester.tap(find.text('Type or paste text'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('home screen explains the app and shows the disclaimer', (tester) async {
    await tester.pumpWidget(MediLensApp(api: _api((_) async => http.Response('', 500))));

    expect(find.text('Understand your prescription'), findsOneWidget);
    expect(find.textContaining('Not medical advice'), findsOneWidget);
  });

  testWidgets('typed prescription is analysed and the cards are shown', (tester) async {
    String? sentText;
    await _openTextEntry(tester, _api((request) async {
      sentText = request.body;
      return http.Response(_response, 200);
    }));

    await tester.tap(find.text('Try an example'));
    await tester.tap(find.text('Explain my medicines'));
    await tester.pumpAndSettle();

    expect(sentText, contains('Lexapro'));
    expect(find.text('4 medicines'), findsOneWidget);
    expect(find.byType(StopGraduallyBanner), findsOneWidget);
  });

  testWidgets('empty text is caught before calling the server', (tester) async {
    var called = false;
    await _openTextEntry(tester, _api((_) async {
      called = true;
      return http.Response(_response, 200);
    }));

    await tester.tap(find.text('Explain my medicines'));
    await tester.pump();

    expect(find.text('Type or paste the prescription first.'), findsOneWidget);
    expect(called, isFalse);
  });

  testWidgets('a network failure is shown as a readable message', (tester) async {
    await _openTextEntry(tester, _api((_) async => throw http.ClientException('offline')));

    await tester.enterText(find.byKey(const Key('prescription-text')), 'Tab Panadol 500mg SOS');
    await tester.tap(find.text('Explain my medicines'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Could not reach MediLens'), findsOneWidget);
  });
}
