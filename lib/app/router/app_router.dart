import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'route_names.dart';
import '../../features/address/presentation/startup_gate.dart';
import '../../features/cart/presentation/cart_page.dart';
import '../../features/orders/presentation/my_orders_page.dart';
import '../../features/orders/presentation/order_detail_page.dart';
import '../../features/search/presentation/search_page.dart';
import '../../features/product/presentation/product_detail_page.dart';
import '../../features/offers/presentation/offers_page.dart';
import '../../features/profile/presentation/profile_page.dart';
import '../../features/auth/presentation/login_page.dart';
import '../../features/auth/presentation/register_page.dart';
import '../../features/auth/presentation/reset_password_page.dart';
import '../../features/prescriptions/presentation/prescriptions_page.dart';
import '../../features/support/presentation/support_page.dart';
import '../../features/about/presentation/about_page.dart';
import '../../features/design_system_showcase/presentation/design_system_page.dart';
import '../../features/cart/presentation/checkout_page.dart';

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        name: RouteNames.home,
        builder: (context, state) => const StartupGate(),
      ),
      GoRoute(
        path: '/cart',
        name: RouteNames.cart,
        builder: (context, state) => const CartPage(),
      ),
      GoRoute(
        path: '/checkout',
        name: RouteNames.checkout,
        builder: (context, state) => const CheckoutPage(),
      ),
      GoRoute(
        path: '/orders',
        name: RouteNames.orders,
        builder: (context, state) => const MyOrdersPage(),
      ),
      GoRoute(
        path: '/orders/:orderNumber',
        name: RouteNames.orderDetail,
        builder: (context, state) {
          final orderNumber = state.pathParameters['orderNumber'] ?? '#123456';
          return OrderDetailPage(orderNumber: orderNumber);
        },
      ),
      GoRoute(
        path: '/search',
        name: RouteNames.search,
        builder: (context, state) => const SearchPage(),
      ),
      GoRoute(
        path: '/product/:id',
        name: RouteNames.productDetail,
        builder: (context, state) {
          final id = state.pathParameters['id'] ?? 'prod_1';
          return ProductDetailPage(productId: id);
        },
      ),
      GoRoute(
        path: '/offers',
        name: RouteNames.offers,
        builder: (context, state) => const OffersPage(),
      ),
      GoRoute(
        path: '/profile',
        name: RouteNames.profile,
        builder: (context, state) => const ProfilePage(),
      ),
      GoRoute(
        path: '/login',
        name: RouteNames.login,
        builder: (context, state) => const LoginPage(),
      ),
      GoRoute(
        path: '/register',
        name: RouteNames.register,
        builder: (context, state) => const RegisterPage(),
      ),
      GoRoute(
        path: '/reset-password',
        name: RouteNames.resetPassword,
        builder: (context, state) => const ResetPasswordPage(),
      ),
      GoRoute(
        path: '/prescriptions',
        name: RouteNames.prescriptions,
        builder: (context, state) => const PrescriptionsPage(),
      ),
      GoRoute(
        path: '/support',
        name: RouteNames.support,
        builder: (context, state) => const SupportPage(),
      ),
      GoRoute(
        path: '/about',
        name: RouteNames.about,
        builder: (context, state) => const AboutPage(),
      ),
      GoRoute(
        path: '/notifications',
        name: RouteNames.notifications,
        builder: (context, state) => Scaffold(
          appBar: AppBar(title: const Text('Notifications')),
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.notifications_active_outlined,
                  size: 64,
                  color: Theme.of(context).primaryColor.withValues(alpha: 0.5),
                ),
                const SizedBox(height: 16),
                Text(
                  'Coming Soon!',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).primaryColor,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'We are working hard to bring you this feature.',
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(color: Colors.grey[600]),
                ),
              ],
            ),
          ),
        ),
      ),
      GoRoute(
        path: '/design-system',
        name: RouteNames.designSystem,
        builder: (context, state) => const DesignSystemPage(),
      ),
    ],
  );
});
