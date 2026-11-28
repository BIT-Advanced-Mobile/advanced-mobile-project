import 'package:campuseats_app/app.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('renders the CampusEats application shell', (tester) async {
    await tester.pumpWidget(const CampusEatsApp());

    expect(find.text('CampusEats'), findsOneWidget);
  });
}
