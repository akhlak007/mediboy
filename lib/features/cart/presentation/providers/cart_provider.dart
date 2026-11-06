import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../orders/domain/models/order_model.dart';
import '../../../pharmacy/domain/models/pharmacy_model.dart';
import '../../../product/domain/models/product_model.dart';

class CartCheckoutDraft {
  final String pharmacyId;
  final PharmacyModel pharmacy;
  final bool selfPickup;
  final String priority;

  const CartCheckoutDraft({
    required this.pharmacyId,
    required this.pharmacy,
    required this.selfPickup,
    this.priority = 'standard',
  });
}

final cartCheckoutDraftProvider = StateProvider<CartCheckoutDraft?>(
  (ref) => null,
);

class CartState {
  final List<OrderItemModel> items;
  final bool isLoading;
  final String? errorMessage;

  const CartState({
    this.items = const [],
    this.isLoading = false,
    this.errorMessage,
  });

  int get totalItemCount => items.fold(0, (sum, item) => sum + item.quantity);
  double get subtotal => items.fold(0, (sum, item) => sum + item.totalPrice);
  double get mrpTotal =>
      items.fold(0, (sum, item) => sum + (item.product.mrp * item.quantity));
  double get offerTotal => (mrpTotal - subtotal).clamp(0, double.infinity);
  double get deliveryFee => items.isEmpty ? 0 : 30;
  double get grandTotal => subtotal + deliveryFee;
}

final cartProvider = StateNotifierProvider<CartNotifier, CartState>((ref) {
  return CartNotifier(ref: ref);
});

class CartNotifier extends StateNotifier<CartState> {
  final Ref? _ref;

  CartNotifier({List<OrderItemModel>? initialItems, Ref? ref})
    : _ref = ref,
      super(CartState(items: initialItems ?? const []));

  Future<void> refresh() async {}

  Future<void> addToCart(ProductModel product, {int? quantity}) async {
    final quantityToAdd = quantity ?? product.effectiveCartIncrement;
    final index = state.items.indexWhere(
      (item) => item.product.id == product.id,
    );
    if (index < 0) {
      state = CartState(
        items: [
          ...state.items,
          OrderItemModel(
            product: product,
            quantity: quantityToAdd,
            unitPrice: product.price,
          ),
        ],
      );
      _clearCheckoutDraft();
      return;
    }

    final existing = state.items[index];
    final updated = OrderItemModel(
      cartItemId: existing.cartItemId,
      product: product,
      quantity: existing.quantity + quantityToAdd,
      unitPrice: product.price,
    );
    final items = List<OrderItemModel>.from(state.items)..[index] = updated;
    state = CartState(items: items);
    _clearCheckoutDraft();
  }

  Future<void> incrementQuantity(String productId) async {
    final item = state.items
        .where((cartItem) => cartItem.product.id == productId)
        .firstOrNull;
    if (item == null) return;
    await updateQuantity(
      productId,
      item.quantity + item.product.effectiveCartIncrement,
    );
  }

  Future<void> updateQuantity(String productId, int quantity) async {
    if (quantity <= 0) {
      await removeFromCart(productId);
      return;
    }
    state = CartState(
      items: state.items.map((item) {
        if (item.product.id != productId) return item;
        return OrderItemModel(
          cartItemId: item.cartItemId,
          product: item.product,
          quantity: quantity,
          unitPrice: item.unitPrice,
        );
      }).toList(),
    );
    _clearCheckoutDraft();
  }

  Future<void> removeFromCart(String productId) async {
    final items = state.items
        .where((item) => item.product.id != productId)
        .toList();
    state = CartState(items: items);
    _clearCheckoutDraft();
  }

  Future<void> clearCart() async {
    state = const CartState();
    _clearCheckoutDraft();
  }

  void resetLocal() {
    state = const CartState();
    _clearCheckoutDraft();
  }

  void _clearCheckoutDraft() {
    _ref?.read(cartCheckoutDraftProvider.notifier).state = null;
  }
}
