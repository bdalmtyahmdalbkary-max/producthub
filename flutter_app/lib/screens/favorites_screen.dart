import 'package:flutter/material.dart';

import '../models/product.dart';
import '../providers/auth_scope.dart';
import '../services/api_exception.dart';
import '../utils/snack.dart';
import '../widgets/empty_state.dart';
import '../widgets/product_card.dart';

/// Saved products, loaded from GET /api/favorites.
class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => FavoritesScreenState();
}

class FavoritesScreenState extends State<FavoritesScreen> {
  late Future<List<Product>> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<Product>> _load() => AuthScope.read(context).productService.fetchFavorites();

  void reload() {
    if (!mounted) return;
    setState(() => _future = _load());
  }

  Future<void> _remove(Product product) async {
    try {
      await AuthScope.read(context).productService.removeFavorite(product.id);
      if (!mounted) return;
      reload();
      showAppSnackBar(context, 'Removed from favorites');
    } on ApiException catch (error) {
      if (!mounted) return;
      showAppSnackBar(context, error.message, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Product>>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          final error = snapshot.error;
          return EmptyState(
            icon: Icons.cloud_off_outlined,
            title: 'Could not load favorites',
            message: error is ApiException ? error.message : 'Please try again.',
            actionLabel: 'Try again',
            onAction: reload,
          );
        }

        final products = snapshot.data ?? const <Product>[];

        if (products.isEmpty) {
          return const EmptyState(
            icon: Icons.favorite_border,
            title: 'No favorites yet',
            message:
                'Tap the heart on any product in Home and it will appear here, saved to your account.',
          );
        }

        return RefreshIndicator(
          onRefresh: () async {
            reload();
            await Future<void>.delayed(const Duration(milliseconds: 400));
          },
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            itemCount: products.length,
            itemBuilder: (context, index) {
              final product = products[index];
              return ProductCard(
                product: product,
                onFavoriteToggle: () => _remove(product),
              );
            },
          ),
        );
      },
    );
  }
}