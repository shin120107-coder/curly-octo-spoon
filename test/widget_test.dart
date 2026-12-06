import 'package:flutter_test/flutter_test.dart';
import 'package:sample/main.dart';

void main() {
  testWidgets('App builds smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const TrainingLogApp());
    expect(find.byType(TrainingLogApp), findsOneWidget);
  });
}
