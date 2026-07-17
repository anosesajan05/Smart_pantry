import 'package:flutter_test/flutter_test.dart';
import 'package:smart_pantry/main.dart';

void main() {
  test('Pantry item JSON round-trip preserves core fields', () {
    final item = PantryItem(
      id: '1',
      name: 'Milk',
      category: 'Dairy',
      quantity: 2,
      unit: 'L',
      location: 'Fridge',
      expiryDate: DateTime(2026, 7, 20),
      createdAt: DateTime(2026, 7, 17),
    );

    final restored = PantryItem.fromJson(item.toJson());

    expect(restored.name, 'Milk');
    expect(restored.quantity, 2);
    expect(restored.location, 'Fridge');
    expect(restored.expiryDate, DateTime(2026, 7, 20));
  });
}
