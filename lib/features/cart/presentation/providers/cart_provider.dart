import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../orders/domain/models/order_model.dart';
import '../../../product/domain/models/product_model.dart';

class CartState {
  final List<OrderItemModel> items;

  const CartState({this.items = const []});

  int get totalItemCount => items.fold(0, (sum, i) => sum + i.quantity);

  double get subtotal => items.fold(0, (sum, i) => sum + i.totalPrice);

  double get deliveryFee => items.isEmpty ? 0.00 : 30.00;

  double get grandTotal => subtotal + deliveryFee;
}

final cartProvider = StateNotifierProvider<CartNotifier, CartState>((ref) {
  return CartNotifier();
});

class CartNotifier extends StateNotifier<CartState> {
  CartNotifier()
    : super(
        const CartState(
          items: [
            OrderItemModel(
              product: ProductModel(
                id: 'prod_1',
                name: 'Sergel 20 mg',
                strength: '20 mg',
                form: 'Capsule',
                packSize: '10 capsule in a strip',
                genericName: 'Esomeprazole Magnesium Trihydrate',
                manufacturer: 'Healthcare Pharmaceutical company',
                price: 7.00,
                mrp: 10.00,
                isOtc: true,
                description: 'Sergel 20 mg Capsule',
              ),
              quantity: 2,
              unitPrice: 7.00,
            ),
            OrderItemModel(
              product: ProductModel(
                id: 'prod_2',
                name: 'Ace XR 30 mg',
                strength: '30 mg',
                form: 'Tablet',
                packSize: '10 tablet in a strip',
                genericName: 'Paracetamol Extended Release',
                manufacturer: 'Square Pharmaceuticals Ltd.',
                price: 7.00,
                mrp: 9.00,
                isOtc: true,
                description: 'Ace XR 30 mg Tablet',
              ),
              quantity: 1,
              unitPrice: 7.00,
            ),
          ],
        ),
      );

  void addToCart(ProductModel product, {int quantity = 1}) {
    final index = state.items.indexWhere((i) => i.product.id == product.id);
    if (index >= 0) {
      final existing = state.items[index];
      final updated = OrderItemModel(
        product: product,
        quantity: existing.quantity + quantity,
        unitPrice: product.price,
      );
      final newList = List<OrderItemModel>.from(state.items);
      newList[index] = updated;
      state = CartState(items: newList);
    } else {
      state = CartState(
        items: [
          ...state.items,
          OrderItemModel(
            product: product,
            quantity: quantity,
            unitPrice: product.price,
          ),
        ],
      );
    }
  }

  void updateQuantity(String productId, int quantity) {
    if (quantity <= 0) {
      removeFromCart(productId);
      return;
    }
    final newList = state.items.map((item) {
      if (item.product.id == productId) {
        return OrderItemModel(
          product: item.product,
          quantity: quantity,
          unitPrice: item.unitPrice,
        );
      }
      return item;
    }).toList();
    state = CartState(items: newList);
  }

  void removeFromCart(String productId) {
    state = CartState(
      items: state.items.where((i) => i.product.id != productId).toList(),
    );
  }

  void clearCart() {
    state = const CartState(items: []);
  }
}
