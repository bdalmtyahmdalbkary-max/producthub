import '../models/product.dart';
import 'api_client.dart';

/// Catalog and favorites endpoints (all protected by Sanctum).
class ProductService {
  ProductService(this._api);

  final ApiClient _api;

  Future<List<Product>> fetchProducts({String? search, String? category}) async {
    final query = <String, String>{
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      if (category != null && category.isNotEmpty) 'category': category,
    };

    final json = await _api.get('/products', query: query.isEmpty ? null : query);
    final list = json['data'] as List<dynamic>? ?? const [];

    return list
        .map((item) => Product.fromJson(item as Map<String, dynamic>))
        .toList(growable: false);
  }

  Future<Product> fetchProduct(int id) async {
    final json = await _api.get('/products/$id');
    return Product.fromJson(json['data'] as Map<String, dynamic>);
  }

  Future<List<Product>> fetchFavorites() async {
    final json = await _api.get('/favorites');
    final list = json['data'] as List<dynamic>? ?? const [];

    return list
        .map((item) => Product.fromJson(item as Map<String, dynamic>))
        .toList(growable: false);
  }

  Future<void> addFavorite(int productId) => _api.post('/favorites/$productId');

  Future<void> removeFavorite(int productId) => _api.delete('/favorites/$productId');
}