import 'package:flutter_test/flutter_test.dart';

import 'package:medilens/main.dart';

void main() {
  testWidgets('app opens on the home screen', (tester) async {
    await tester.pumpWidget(const MediLensApp());

    expect(find.text('MediLens'), findsOneWidget);
    expect(find.textContaining('Understand what is on your prescription'), findsOneWidget);
  });
}
