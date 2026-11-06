import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/providers/repository_providers.dart';
import '../../../core/theme/app_spacing.dart';

import '../../../core/widgets/product_card.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/loading_skeleton.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../features/cart/presentation/providers/cart_provider.dart';
import '../../../features/product/domain/models/product_model.dart';
import '../../../app/router/route_names.dart';

final searchQueryStateProvider = StateProvider<String>((ref) => '');

final searchResultsProvider = FutureProvider<List<ProductModel>>((ref) async {
  final query = ref.watch(searchQueryStateProvider);
  return ref.watch(productRepositoryProvider).searchProducts(query);
});

class SearchPage extends ConsumerWidget {
  const SearchPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final searchResultsAsync = ref.watch(searchResultsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Search Medicines')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpacing.spaceLg),
            child: AppTextField(
              hintText: 'search medicine,healthcare,personalcare',
              prefixIcon: const Icon(Icons.search_rounded),
              onChanged: (val) {
                ref.read(searchQueryStateProvider.notifier).state = val;
              },
            ),
          ),
          Expanded(
            child: searchResultsAsync.when(
              data: (products) {
                if (products.isEmpty) {
                  return const EmptyState(
                    icon: Icons.search_off_rounded,
                    title: 'No Medicines Found',
                    description:
                        'Try searching with another keyword like "Sergel" or "Ace".',
                  );
                }

                return GridView.builder(
                  padding: const EdgeInsets.all(AppSpacing.spaceLg),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 0.70,
                    crossAxisSpacing: AppSpacing.spaceMd,
                    mainAxisSpacing: AppSpacing.spaceMd,
                  ),
                  itemCount: products.length,
                  itemBuilder: (context, index) {
                    final product = products[index];
                    return ProductCard(
                      product: product,
                      onTap: () {
                        context.pushNamed(
                          RouteNames.productDetail,
                          pathParameters: {'id': product.id},
                        );
                      },
                      onAddToCart: () async {
                        try {
                          final detailedProduct = await ref.read(
                            productDetailDataProvider(product.id).future,
                          );
                          if (!context.mounted) return;
                          if (detailedProduct == null) {
                            ref.invalidate(
                              productDetailDataProvider(product.id),
                            );
                            _showCartError(context);
                            return;
                          }
                          await ref
                              .read(cartProvider.notifier)
                              .addToCart(detailedProduct);
                          if (!context.mounted) return;
                          if (ref.read(cartProvider).errorMessage != null) {
                            _showCartError(context);
                          }
                        } catch (_) {
                          if (!context.mounted) return;
                          ref.invalidate(productDetailDataProvider(product.id));
                          _showCartError(context);
                        }
                      },
                    );
                  },
                );
              },
              loading: () => GridView.builder(
                padding: const EdgeInsets.all(AppSpacing.spaceLg),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  childAspectRatio: 0.70,
                  crossAxisSpacing: AppSpacing.spaceMd,
                  mainAxisSpacing: AppSpacing.spaceMd,
                ),
                itemCount: 4,
                itemBuilder: (_, __) => const ProductGridCardSkeleton(),
              ),
              error: (_, __) =>
                  const Center(child: Text('Error carrying out search')),
            ),
          ),
        ],
      ),
    );
  }

  void _showCartError(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Unable to load this product. Please try again.'),
      ),
    );
  }
}
