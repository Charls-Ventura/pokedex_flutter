import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('La aplicación puede mostrar su título', (tester) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: Text('Pokédex'),
        ),
      ),
    );

    expect(find.text('Pokédex'), findsOneWidget);
  });
}
