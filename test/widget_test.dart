import 'package:flutter_test/flutter_test.dart';
import 'package:moviehub/main.dart';

void main() {
  testWidgets('spike app builds', (tester) async {
    await tester.pumpWidget(const SpikeApp());
    expect(find.text('MovieHub — Phase 0 spike'), findsOneWidget);
  });
}
