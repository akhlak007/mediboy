import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/network/json_utils.dart';
import '../../../../core/providers/repository_providers.dart';
import '../../data/commerce_api_service.dart';
import '../../../orders/domain/models/order_model.dart';
import '../../../pharmacy/domain/models/pharmacy_model.dart';
import '../../../product/data/catalog_api_service.dart';
import '../../../product/domain/models/product_model.dart';

class CartCheckoutDraft {
  final String pharmacyId;
  final PharmacyModel pharmacy;
  final bool selfPickup;
  final String priority;
  final double? deliveryFee;

  const CartCheckoutDraft({
    required this.pharmacyId,
    required this.pharmacy,
    required this.selfPickup,
    this.priority = 'standard',
    this.deliveryFee,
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

  CartState copyWith({
    List<OrderItemModel>? items,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) => CartState(
    items: items ?? this.items,
    isLoading: isLoading ?? this.isLoading,
    errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
  );

  int get totalItemCount => items.fold(0, (sum, item) => sum + item.quantity);
  int get uniqueItemCount =>
      items.map((item) => item.product.id).toSet().length;
  double get subtotal => items.fold(0, (sum, item) => sum + item.totalPrice);
  double get mrpTotal =>
      items.fold(0, (sum, item) => sum + (item.product.mrp * item.quantity));
  double get offerTotal => (mrpTotal - subtotal).clamp(0, double.infinity);
  double get deliveryFee => items.isEmpty ? 0 : 30;
  double get grandTotal => subtotal + deliveryFee;
}

final cartProvider = StateNotifierProvider<CartNotifier, CartState>((ref) {
  return CartNotifier(ref: ref, api: ref.watch(commerceApiServiceProvider));
});

class CartNotifier extends StateNotifier<CartState> {
  final Ref? _ref;
  final CommerceApiService? _api;
  int _requestGeneration = 0;

  CartNotifier({
    List<OrderItemModel>? initialItems,
    Ref? ref,
    CommerceApiService? api,
  }) : _ref = ref,
       _api = api,
       super(CartState(items: initialItems ?? const []));

  Future<void> refresh() async {
    final api = _api;
    if (api == null) return;
    final generation = ++_requestGeneration;
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final rows = await api.cartItems();
      if (generation != _requestGeneration) return;
      state = CartState(items: rows.map(_itemFromApi).toList(growable: false));
    } catch (error) {
      if (generation != _requestGeneration) return;
      state = state.copyWith(isLoading: false, errorMessage: _message(error));
    }
  }

  Future<void> addToCart(ProductModel product, {int? quantity}) async {
    final quantityToAdd = quantity ?? product.effectiveCartIncrement;
    final api = _api;
    if (api != null) {
      await _mutate(
        () => api.addToCart(productId: product.id, quantity: quantityToAdd),
      );
      return;
    }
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
    final api = _api;
    if (api != null) {
      final item = state.items
          .where((cartItem) => cartItem.product.id == productId)
          .firstOrNull;
      final cartItemId = item?.cartItemId;
      if (cartItemId == null || cartItemId.isEmpty) {
        state = state.copyWith(
          errorMessage:
              'This cart item could not be updated. Refresh and retry.',
        );
        return;
      }
      await _mutate(
        () => api.updateCartItem(cartItemId: cartItemId, quantity: quantity),
      );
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
    final api = _api;
    if (api != null) {
      final item = state.items
          .where((cartItem) => cartItem.product.id == productId)
          .firstOrNull;
      final cartItemId = item?.cartItemId;
      if (cartItemId == null || cartItemId.isEmpty) {
        state = state.copyWith(
          errorMessage:
              'This cart item could not be removed. Refresh and retry.',
        );
        return;
      }
      await _mutate(() => api.removeCartItem(cartItemId));
      return;
    }
    final items = state.items
        .where((item) => item.product.id != productId)
        .toList();
    state = CartState(items: items);
    _clearCheckoutDraft();
  }

  Future<void> clearCart() async {
    final api = _api;
    if (api != null) {
      state = state.copyWith(isLoading: true, clearError: true);
      try {
        for (final item in state.items) {
          final cartItemId = item.cartItemId;
          if (cartItemId == null || cartItemId.isEmpty) {
            throw const ApiException('The cart could not be cleared safely.');
          }
          await api.removeCartItem(cartItemId);
        }
        await refresh();
      } catch (error) {
        state = state.copyWith(isLoading: false, errorMessage: _message(error));
      }
      return;
    }
    state = const CartState();
    _clearCheckoutDraft();
  }

  void resetLocal() {
    _requestGeneration++;
    state = const CartState();
    _clearCheckoutDraft();
  }

  void _clearCheckoutDraft() {
    _ref?.read(cartCheckoutDraftProvider.notifier).state = null;
  }

  Future<void> _mutate(Future<Object?> Function() request) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await request();
      _clearCheckoutDraft();
      await refresh();
    } catch (error) {
      state = state.copyWith(isLoading: false, errorMessage: _message(error));
    }
  }

  OrderItemModel _itemFromApi(Map<String, dynamic> row) {
    final productJson = row['product'] is Map
        ? asJsonMap(row['product'], context: 'cart product')
        : row;
    final productId = stringValue(productJson['id'] ?? row['product_id']);
    final quantity = intValue(row['quantity']);
    if (productId.isEmpty || quantity <= 0) {
      throw const ApiException('The server returned an invalid cart item.');
    }
    final rxValue =
        productJson['prescription_item'] ?? productJson['prescription'];
    final rx = rxValue == null ? null : strictBoolValue(rxValue);
    final mrp = doubleValue(
      productJson['retail_max_price'] ??
          productJson['mrp'] ??
          row['mrp'] ??
          row['unit_price'],
    );
    final unitPrice = doubleValue(
      row['pharmacy_unit_price'] ??
          row['unit_price'] ??
          productJson['offer_price'] ??
          productJson['sale_price'] ??
          productJson['price'] ??
          mrp,
      fallback: mrp,
    );
    final company = productJson['company'];
    final product = ProductModel(
      id: productId,
      name: stringValue(productJson['productName'] ?? productJson['name']),
      strength: stringValue(productJson['quantity'] ?? productJson['strength']),
      form: stringValue(productJson['type'] ?? productJson['form']),
      packSize: stringValue(
        productJson['unit_in_pack'] ?? productJson['pack_size'],
      ),
      genericName: stringValue(
        productJson['genericName'] ?? productJson['generic_name'],
      ),
      manufacturer: company is Map
          ? stringValue(company['name'])
          : stringValue(
              productJson['company_name'] ?? productJson['manufacturer'],
            ),
      price: unitPrice,
      mrp: mrp,
      isOtc: rx == false,
      requiresPrescription: rx,
      description: stringValue(productJson['description']),
      imageUrl: catalogMediaUrl(
        productJson['product_cover_image_path'] ?? productJson['image'],
      ),
      cartIncrement: ProductModel.normalizeCartIncrement(
        intValue(
          productJson['cart_qty_inc'] ??
              productJson['cartQtyInc'] ??
              productJson['cart_quantity_increase'] ??
              productJson['cart_inc_value'] ??
              productJson['cart_increment_value'] ??
              productJson['cartIncValue'] ??
              productJson['cart-increase-value'] ??
              productJson['cart_quantity_increment'] ??
              productJson['cartQuantityIncrease'] ??
              productJson['cartQuantityIncrement'] ??
              productJson['quantity_increase'] ??
              productJson['quantity_increment'] ??
              productJson['unit_increment'] ??
              productJson['increment_factor'] ??
              productJson['cart_increment'] ??
              productJson['cart_step'] ??
              productJson['step'],
          fallback: 1,
        ),
      ),
      cartText: stringValue(
        productJson['cart_text'] ??
            productJson['cartText'] ??
            productJson['cart_unit'] ??
            productJson['unit'] ??
            productJson['unit_label'],
      ),
    );
    return OrderItemModel(
      cartItemId: _optionalString(row['cart_item_id'] ?? row['id']),
      product: product,
      quantity: quantity,
      unitPrice: unitPrice,
    );
  }

  String _message(Object error) =>
      error is ApiException ? error.message : error.toString();

  String? _optionalString(Object? value) {
    final result = stringValue(value).trim();
    return result.isEmpty ? null : result;
  }
}
