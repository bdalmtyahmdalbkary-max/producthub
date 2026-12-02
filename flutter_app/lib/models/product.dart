/// Product model mapped to the JSON returned by GET /api/products.
class Product {
  const Product({
    required this.id,
    required this.name,
    required this.category,
    required this.price,
    required this.description,
    required this.imageUrl,
    required this.stock,
    this.isFavorite = false,
  });

  final int id;
  final String name;
  final String category;
  final double price;
  final String description;
  final String imageUrl;
  final int stock;
  final bool isFavorite;

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: (json['id'] as num).toInt(),
      name: json['name'] as String? ?? '',
      category: json['category'] as String? ?? 'General',
      price: (json['price'] as num?)?.toDouble() ?? 0,
      description: json['description'] as String? ?? '',
      imageUrl: json['image_url'] as String? ?? '',
      stock: (json['stock'] as num?)?.toInt() ?? 0,
      isFavorite: json['is_favorite'] as bool? ?? false,
    );
  }

  Product copyWith({bool? isFavorite}) {
    return Product(
      id: id,
      name: name,
      category: category,
      price: price,
      description: description,
      imageUrl: imageUrl,
      stock: stock,
      isFavorite: isFavorite ?? this.isFavorite,
    );
  }

  /// e.g. 139.0 -> "$139.00"
  String get formattedPrice => '\$${price.toStringAsFixed(2)}';

  String get stockLabel => stock > 0 ? '$stock in stock' : 'Out of stock';
}