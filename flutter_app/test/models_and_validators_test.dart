import 'package:flutter_test/flutter_test.dart';
import 'package:producthub/models/product.dart';
import 'package:producthub/models/user.dart';
import 'package:producthub/utils/validators.dart';

void main() {
  group('Validators', () {
    test('name rejects empty and short values', () {
      expect(Validators.name(''), isNotNull);
      expect(Validators.name('Al'), isNotNull);
      expect(Validators.name('Sara Ali'), isNull);
    });

    test('email accepts valid addresses and rejects malformed ones', () {
      expect(Validators.email(''), isNotNull);
      expect(Validators.email('not-an-email'), isNotNull);
      expect(Validators.email('sara@example.com'), isNull);
    });

    test('password requires 8+ characters with letters and numbers', () {
      expect(Validators.password('short1'), isNotNull);
      expect(Validators.password('onlyletters'), isNotNull);
      expect(Validators.password('12345678'), isNotNull);
      expect(Validators.password('Password123'), isNull);
    });

    test('confirmPassword must match the original password', () {
      expect(Validators.confirmPassword('Password123', 'Password123'), isNull);
      expect(Validators.confirmPassword('Password124', 'Password123'), isNotNull);
    });

    test('code requires exactly six digits', () {
      expect(Validators.code('12345'), isNotNull);
      expect(Validators.code('abcdef'), isNotNull);
      expect(Validators.code('123456'), isNull);
    });
  });

  group('Product model', () {
    test('fromJson maps the Laravel resource payload', () {
      final product = Product.fromJson({
        'id': 3,
        'name': 'Lumen Desk Lamp',
        'category': 'Home',
        'price': 79,
        'description': 'Minimal LED desk lamp.',
        'image_url': 'https://example.com/lamp.jpg',
        'stock': 40,
        'is_favorite': true,
      });

      expect(product.id, 3);
      expect(product.price, 79.0);
      expect(product.formattedPrice, '\$79.00');
      expect(product.isFavorite, isTrue);
      expect(product.stockLabel, '40 in stock');
    });

    test('copyWith toggles favorite without touching other fields', () {
      const product = Product(
        id: 1,
        name: 'Mug',
        category: 'Home',
        price: 24,
        description: 'Ceramic mug',
        imageUrl: '',
        stock: 0,
      );

      final updated = product.copyWith(isFavorite: true);

      expect(updated.isFavorite, isTrue);
      expect(updated.name, product.name);
      expect(updated.stockLabel, 'Out of stock');
    });
  });

  group('User model', () {
    test('fromJson and initials', () {
      final user = User.fromJson({
        'id': 7,
        'name': 'Sara Ali',
        'email': 'sara@example.com',
        'member_since': '2026-01-05',
        'favorites_count': 2,
      });

      expect(user.initials, 'SA');
      expect(user.favoritesCount, 2);
      expect(user.memberSince, '2026-01-05');
    });

    test('single-word name produces one initial', () {
      const user = User(id: 1, name: 'Sara', email: 's@example.com');
      expect(user.initials, 'S');
    });
  });
}