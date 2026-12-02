import 'package:flutter/material.dart';

import '../models/product.dart';
import '../providers/auth_scope.dart';
import '../services/api_exception.dart';
import '../utils/snack.dart';
import '../widgets/product_card.dart';

class ProductDetailsScreen extends StatefulWidget {
  const ProductDetailsScreen({super.key, required this.product});

  final Product product;

  @override
  State<ProductDetailsScreen> createState() => _ProductDetailsScreenState();
}

class _ProductDetailsScreenState extends State<ProductDetailsScreen> {
  late Product _product = widget.product;
  bool _updating = false;

  Future<void> _toggleFavorite() async {
    setState(() => _updating = true);

    final service = AuthScope.read(context).productService;

    try {
      if (_product.isFavorite) {
        await service.removeFavorite(_product.id);
      } else {
        await service.addFavorite(_product.id);
      }

      if (!mounted) return;
      setState(() {
        _product = _product.copyWith(isFavorite: !_product.isFavorite);
        _updating = false;
      });
      showAppSnackBar(
        context,
        _product.isFavorite ? 'Added to favorites' : 'Removed from favorites',
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _updating = false);
      showAppSnackBar(context, error.message, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Product Details'),
        actions: [
          IconButton(
            tooltip: _product.isFavorite ? 'Remove from favorites' : 'Add to favorites',
            onPressed: _updating ? null : _toggleFavorite,
            icon: _updating
                ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(
                    _product.isFavorite ? Icons.favorite : Icons.favorite_border,
                    color: _product.isFavorite ? const Color(0xFFE11D48) : null,
                  ),
          ),
        ],
      ),
      body: ListView(
        children: [
          AspectRatio(
            aspectRatio: 1.15,
            child: Hero(
              tag: 'product-${_product.id}',
              child: ProductImage(url: _product.imageUrl),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Text(
                    _product.category,
                    style: TextStyle(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w600,
                      fontSize: 12.5,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  _product.name,
                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, height: 1.25),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Text(
                      _product.formattedPrice,
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: _product.stock > 0
                            ? const Color(0xFFECFDF5)
                            : const Color(0xFFFEF2F2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        _product.stockLabel,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: _product.stock > 0
                              ? const Color(0xFF047857)
                              : const Color(0xFFB91C1C),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                const Divider(),
                const SizedBox(height: 20),
                const Text(
                  'Description',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                Text(
                  _product.description,
                  style: const TextStyle(
                    color: Color(0xFF475569),
                    height: 1.65,
                    fontSize: 14.5,
                  ),
                ),
                const SizedBox(height: 28),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _updating ? null : _toggleFavorite,
                    icon: Icon(
                      _product.isFavorite ? Icons.favorite : Icons.favorite_border,
                      size: 20,
                    ),
                    label: Text(
                      _product.isFavorite ? 'Remove from Favorites' : 'Add to Favorites',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}