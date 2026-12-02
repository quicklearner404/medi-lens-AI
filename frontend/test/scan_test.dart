import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image_picker/image_picker.dart';

import 'package:medilens/screens/home_screen.dart';
import 'package:medilens/services/api_client.dart';
import 'package:medilens/services/text_reader.dart';

class _FakeReader implements TextReader {
  _FakeReader(this.text);

  final String text;
  String? readPath;

  @override
  Future<String> readText(String imagePath) async {
    readPath = imagePath;
    return text;
  }
}

final _api = MediLensApi(client: MockClient((_) async => http.Response('{}', 500)));

Future<void> _home(WidgetTester tester, {TextReader? reader, String? photo = '/photos/rx.jpg'}) async {
  await tester.binding.setSurfaceSize(const Size(500, 1000));
  await tester.pumpWidget(MaterialApp(
    home: HomeScreen(api: _api, textReader: reader, pickPhoto: (ImageSource _) async => photo),
  ));
}

void main() {
  testWidgets('recognised text opens for checking before anything is sent', (tester) async {
    final reader = _FakeReader('Rx\n1. Tab Lexapro 10mg 1+0+0');
    await _home(tester, reader: reader);

    await tester.tap(find.text('Scan a prescription'));
    await tester.pumpAndSettle();

    expect(reader.readPath, '/photos/rx.jpg');
    expect(find.text('Check the text'), findsOneWidget);
    expect(find.text('Rx\n1. Tab Lexapro 10mg 1+0+0'), findsOneWidget);
  });

  testWidgets('a photo with no readable text explains what to try', (tester) async {
    await _home(tester, reader: _FakeReader('   '));

    await tester.tap(find.text('Choose a photo'));
    await tester.pumpAndSettle();

    expect(find.textContaining('No text could be read'), findsOneWidget);
    expect(find.text('Check the text'), findsNothing);
  });

  testWidgets('cancelling the camera does nothing', (tester) async {
    final reader = _FakeReader('Tab X OD');
    await _home(tester, reader: reader, photo: null);

    await tester.tap(find.text('Scan a prescription'));
    await tester.pumpAndSettle();

    expect(reader.readPath, isNull);
    expect(find.text('Check the text'), findsNothing);
  });

  testWidgets('without on-device text reading (web) only typing is offered', (tester) async {
    await _home(tester);

    expect(find.text('Scan a prescription'), findsNothing);
    expect(find.text('Type or paste text'), findsOneWidget);
  });
}
