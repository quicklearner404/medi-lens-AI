import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:medilens/services/api_client.dart';

/// A real response from the backend (generated, not hand-written), so the app
/// and the API can't drift apart without this test failing.
final _response = File('test/fixtures/analyze_response.json').readAsStringSync();

void main() {
  test('parses a real /analyze response into cards', () async {
    late http.Request sent;
    final api = MediLensApi(
      baseUrl: 'https://api.example/',
      client: MockClient((request) async {
        sent = request;
        return http.Response(_response, 200, headers: {'content-type': 'application/json'});
      }),
    );

    final analysis = await api.analyze('Tab Lexapro 10mg 1+0+0');

    expect(sent.url.toString(), 'https://api.example/analyze');
    expect(jsonDecode(sent.body), {'text': 'Tab Lexapro 10mg 1+0+0'});
    expect(analysis.medicines.map((m) => m.writtenName), ['Lexapro', 'Esita', 'omeprazol', 'Calpol']);
    expect(analysis.disclaimer, contains('not medical advice'));

    final lexapro = analysis.medicines.first;
    expect(lexapro.genericName, 'escitalopram');
    expect(lexapro.directions.summary, '1 tablet, once a day (morning), for 1 month.');
    expect(lexapro.info!.stopGradually, contains('reduce dosage gradually'));
    expect(lexapro.info!.sources.map((s) => s.name), contains('MedlinePlus'));

    final esita = analysis.medicines[1];
    expect(esita.recognised, isFalse);
    expect(esita.info, isNull);
    expect(esita.needsReview.single, contains('was not recognised'));

    expect(analysis.medicines[2].needsReview.single, contains('Please confirm'));
    expect(analysis.medicines[3].directions.asNeeded, isTrue);
  });

  test('network failure becomes a readable message', () async {
    final api = MediLensApi(client: MockClient((_) async => throw http.ClientException('offline')));

    expect(api.analyze('x'), throwsA(isA<ApiException>().having((e) => e.message, 'message', contains('internet'))));
  });

  test('server errors become a readable message', () async {
    final api = MediLensApi(client: MockClient((_) async => http.Response('boom', 500)));

    expect(api.analyze('x'), throwsA(isA<ApiException>()));
  });

  test('rejected input explains why', () async {
    final api = MediLensApi(client: MockClient((_) async => http.Response('{}', 422)));

    expect(api.analyze(''), throwsA(isA<ApiException>().having((e) => e.message, 'message', contains('empty'))));
  });
}
