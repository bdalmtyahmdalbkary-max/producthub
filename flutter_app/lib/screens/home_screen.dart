import 'package:flutter/material.dart';

import '../models/product.dart';
import '../providers/auth_scope.dart';
import '../services/api_exception.dart';
import '../utils/snack.dart';
import '../widgets/empty_state.dart';
import '../widgets/product_card.dart';

/// Product catalog loaded from GET /api/products with FutureBuilder.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => HomeScreenState();
}

class HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();

  late Future<List<Product>> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<List<Product>> _load() {
    final auth = AuthScope.read(context);
    return auth.productService.fetchProducts(search: _searchController.text);
  }

  /// Re-runs the request (pull-to-refresh, tab focus, retry).
  void reload() {
    if (!mounted) return;
    setState(() => _future = _load());
  }

  Future<void> _toggleFavorite(Product product) async {
    final service = AuthScope.read(context).productService;

    try {
      if (product.isFavorite) {
        await service.removeFavorite(product.id);
      } else {
        await service.addFavorite(product.id);
      }

      if (!mounted) return;
      reload();
      showAppSnackBar(
        context,
        product.isFavorite ? 'Removed from favorites' : 'Added to favorites',
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      showAppSnackBar(context, error.message, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
          child: TextField(
            controller: _searchController,
            textInputAction: TextInputAction.search,
            onChanged: (_) => setState(() {}), // keeps the clear icon in sync
            onSubmitted: (_) => reload(),
            decoration: InputDecoration(
              hintText: 'Search products...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _searchController.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear search',
                      icon: const Icon(Icons.close),
                      onPressed: () {
                        _searchController.clear();
                        reload();
                      },
                    ),
            ),
          ),
        ),
        Expanded(
          child: FutureBuilder<List<Product>>(
            future: _future,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (snapshot.hasError) {
                final error = snapshot.error;
                final message = error is ApiException
                    ? error.message
                    : 'Could not load products. Please try again.';

                return EmptyState(
                  icon: Icons.cloud_off_outlined,
                  title: 'Something went wrong',
                  message: message,
                  actionLabel: 'Try again',
                  onAction: reload,
                );
              }

              final products = snapshot.data ?? const <Product>[];

              if (products.isEmpty) {
                return EmptyState(
                  icon: Icons.inventory_2_outlined,
                  title: 'No products yet',
                  message: _searchController.text.isEmpty
                      ? 'The catalog is empty. Run the Laravel seeder to add products.'
                      : 'No products match "${_searchController.text}".',
                  actionLabel: _searchController.text.isEmpty ? 'Refresh' : 'Clear search',
                  actionIcon: _searchController.text.isEmpty ? Icons.refresh : Icons.close,
                  onAction: () {
                    if (_searchController.text.isNotEmpty) _searchController.clear();
                    reload();
                  },
                );
              }

              return RefreshIndicator(
                onRefresh: () async {
                  reload();
                  await Future<void>.delayed(const Duration(milliseconds: 400));
                },
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  itemCount: products.length + 1,
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 14, top: 2),
                        child: Text(
                          '${products.length} products available',
                          style: const TextStyle(
                            color: Color(0xFF64748B),
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      );
                    }

                    final product = products[index - 1];

                    return ProductCard(
                      product: product,
                      onFavoriteToggle: () => _toggleFavorite(product),
                    );
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}