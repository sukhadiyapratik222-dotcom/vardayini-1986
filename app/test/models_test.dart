import 'package:flutter_test/flutter_test.dart';
import 'package:app/models/product_model.dart';
import 'package:app/models/cart_item_model.dart';
import 'package:app/models/user_model.dart';

void main() {
  group('Data Models Unit Tests', () {
    test('UserModel serialization and deserialization', () {
      final json = {
        'id': 42,
        'name': 'Pratik Patel',
        'phone': '9876543210',
        'email': 'pratik@example.com',
        'role': 'customer',
        'address': 'Navjivan, Kalol',
        'city': 'Kalol',
        'pincode': '382721',
      };

      final user = UserModel.fromJson(json);
      expect(user.id, equals(42));
      expect(user.name, equals('Pratik Patel'));
      expect(user.phone, equals('9876543210'));
      expect(user.city, equals('Kalol'));

      final out = user.toJson();
      expect(out['id'], equals(42));
      expect(out['email'], equals('pratik@example.com'));
    });

    test('ProductModel and ProductVariantModel deserialization', () {
      final json = {
        'id': 1,
        'name': 'Kesar Peda',
        'slug': 'kesar-peda',
        'category': 'Mithai',
        'description': 'Rich saffron milk peda',
        'imageUrl': '/images/kesar-peda.jpg',
        'isBestseller': true,
        'isSpecial': false,
        'variants': [
          {
            'id': 101,
            'productId': 1,
            'weight': '500 g',
            'price': 400.0,
            'discountedPrice': 360.0,
            'stock': 25,
            'isDefault': true,
          },
          {
            'id': 102,
            'productId': 1,
            'weight': '1 kg',
            'price': 780.0,
            'stock': 15,
            'isDefault': false,
          }
        ],
      };

      final product = ProductModel.fromJson(json);
      expect(product.id, equals(1));
      expect(product.name, equals('Kesar Peda'));
      expect(product.isBestseller, isTrue);
      expect(product.variants.length, equals(2));

      final defaultVar = product.defaultVariant;
      expect(defaultVar, isNotNull);
      expect(defaultVar!.weight, equals('500 g'));
      expect(defaultVar.effectivePrice, equals(360.0));
      expect(defaultVar.discountedPrice, equals(360.0));
    });

    test('CartItemModel calculations and conversions', () {
      final item = CartItemModel(
        id: 1,
        variantId: 101,
        productId: 1,
        name: 'Kesar Peda',
        slug: 'kesar-peda',
        rawImageUrl: '/images/kesar-peda.jpg',
        weight: '500 g',
        quantity: 3,
        price: 400.0,
        discountedPrice: 360.0,
        stock: 20,
      );

      expect(item.unitPrice, equals(360.0));
      expect(item.lineTotal, equals(1080.0));

      final fromLine = CartItemModel.fromLineJson({
        'id': 5,
        'variant_id': 202,
        'product_id': 2,
        'name': 'Nylon Khaman',
        'slug': 'nylon-khaman',
        'image_url': '/images/khaman.jpg',
        'weight': '250 g',
        'quantity': 2,
        'price': 90.0,
        'stock': 40,
      });

      expect(fromLine.variantId, equals(202));
      expect(fromLine.name, equals('Nylon Khaman'));
      expect(fromLine.unitPrice, equals(90.0));
      expect(fromLine.lineTotal, equals(180.0));
    });
  });
}
