import 'package:flutter_test/flutter_test.dart';

import 'package:recipe_project/main.dart';

void main() {
  testWidgets('RecipeApp inicializa corretamente', (WidgetTester tester) async {
    await tester.pumpWidget(const RecipeApp());

    expect(find.byType(RecipeApp), findsOneWidget);
  });
}
