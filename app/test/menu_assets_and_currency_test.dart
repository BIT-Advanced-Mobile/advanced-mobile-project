import 'package:app/core/utils/currency_format.dart';
import 'package:app/features/menu/data/menu_repository.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('prices are formatted as grouped whole FCFA amounts', () {
    expect(formatFcfa(1500).replaceAll('\u202f', ' '), '1 500 FCFA');
    expect(formatFcfa(2000).replaceAll('\u202f', ' '), '2 000 FCFA');
  });

  test(
    'mock menu contains the five local dishes and every photo is bundled',
    () async {
      SharedPreferences.setMockInitialValues({});
      final preferences = await SharedPreferences.getInstance();
      final dishes = await MockMenuRepository(preferences).refreshMenu();

      expect(dishes.map((dish) => dish.name), [
        'Riz gras',
        'Riz au soumbala',
        'Riz sauce tomate',
        'Attiéké',
        'Poulet grillé',
      ]);
      for (final dish in dishes) {
        final image = await rootBundle.load(dish.imageAsset);
        expect(image.lengthInBytes, greaterThan(1000), reason: dish.name);
      }
      expect(dishes.map((dish) => dish.price), [1500, 1700, 1500, 2000, 2500]);
    },
  );
}
