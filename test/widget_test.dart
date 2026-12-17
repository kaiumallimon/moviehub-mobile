import 'package:flutter_test/flutter_test.dart';
import 'package:moviehub/main.dart';
void main() {
  testWidgets('app builds', (tester) async {
    await tester.pumpWidget(const MovieHubApp());
    expect(find.text('MovieHub'), findsOneWidget);
  });
}
