import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mediboy/app/router/route_names.dart';
import 'package:mediboy/core/theme/app_colors.dart';
import 'package:mediboy/core/theme/app_spacing.dart';
import 'package:mediboy/core/widgets/bottom_nav/mediboy_bottom_nav.dart';
import 'package:mediboy/core/widgets/order_card.dart';
import 'package:mediboy/core/widgets/address_card.dart';
import 'package:mediboy/core/widgets/app_image.dart';
import 'package:mediboy/core/widgets/status_pill.dart';
import 'package:mediboy/core/widgets/status_stepper.dart';
import 'package:mediboy/core/utils/text_utils.dart';
import 'package:mediboy/features/cart/presentation/cart_page.dart';
import 'package:mediboy/features/cart/presentation/checkout_page.dart';
import 'package:mediboy/features/cart/presentation/providers/checkout_provider.dart';
import 'package:mediboy/features/cart/presentation/providers/cart_provider.dart';
import 'package:mediboy/features/auth/presentation/login_page.dart';
import 'package:mediboy/features/auth/presentation/register_page.dart';
import 'package:mediboy/features/auth/presentation/reset_password_page.dart';
import 'package:mediboy/features/auth/presentation/providers/auth_provider.dart';
import 'package:mediboy/features/auth/domain/models/user_model.dart';
import 'package:mediboy/features/auth/data/mock_auth_repository_impl.dart';
import 'package:mediboy/features/address/domain/models/address_model.dart';
import 'package:mediboy/features/address/data/mock_address_repository_impl.dart';
import 'package:mediboy/features/address/presentation/add_address_sheet.dart';
import 'package:mediboy/features/address/presentation/guest_location_dialog.dart';
import 'package:mediboy/features/address/presentation/startup_gate.dart';
import 'package:mediboy/features/address/presentation/providers/address_provider.dart';
import 'package:mediboy/features/offers/presentation/offers_page.dart';
import 'package:mediboy/features/home/presentation/home_page.dart';
import 'package:mediboy/features/orders/domain/models/order_model.dart';
import 'package:mediboy/features/orders/data/mock_order_repository_impl.dart';
import 'package:mediboy/features/orders/presentation/my_orders_page.dart';
import 'package:mediboy/features/orders/presentation/order_confirmation_dialog.dart';
import 'package:mediboy/features/orders/presentation/order_detail_page.dart';
import 'package:mediboy/features/pharmacy/domain/models/pharmacy_model.dart';
import 'package:mediboy/features/product/domain/models/product_model.dart';
import 'package:mediboy/features/product/presentation/product_detail_page.dart';
import 'package:mediboy/features/product/data/catalog_api_service.dart';
import 'package:mediboy/features/profile/presentation/profile_page.dart';
import 'package:mediboy/features/prescriptions/presentation/prescriptions_page.dart';
import 'package:mediboy/features/prescriptions/presentation/providers/prescription_provider.dart';
import 'package:mediboy/core/providers/repository_providers.dart';
import 'package:mediboy/core/widgets/loading_skeleton.dart';

const _apiBanners = [
  BannerData(
    id: 'banner-1',
    title: 'Banner one',
    imageUrl: 'assets/images/image.png',
  ),
  BannerData(
    id: 'banner-2',
    title: 'Banner two',
    imageUrl: 'assets/images/medicine.png',
  ),
  BannerData(
    id: 'banner-3',
    title: 'Banner three',
    imageUrl: 'assets/images/dummy_medicine.png',
  ),
];

const _apiPharmacy = PharmacyModel(
  id: 'api-pharmacy-1',
  name: 'City Pharmacy',
  rating: 4.8,
  address: '1320 Narayanganj',
  hours: '9:00 AM - 10:00 PM',
  eta: '30 min',
  distanceKm: 1.2,
  imageUrl: 'https://cdn.mediboy.org/pharmacies/city-pharmacy.jpg',
  zoneId: 'zone-1',
  offerTotal: 140,
);

const _apiPharmacies = [_apiPharmacy];

const _checkoutPharmacy = PharmacyModel(
  id: 'pharmacy-1',
  name: 'Roni Pharmacy',
  rating: 4.8,
  address: '1320 Narayanganj',
  hours: '9:00 AM - 10:00 PM',
  eta: '30 min',
  distanceKm: 1.2,
  zoneId: 'pick-zone-1',
  offerTotal: 140,
);

const _seededCartItems = [
  OrderItemModel(
    product: ProductModel(
      id: 'prod_1',
      name: 'Sergel 20 mg',
      strength: '20 mg',
      form: 'Capsule',
      packSize: '10 capsules',
      genericName: 'Esomeprazole',
      manufacturer: 'Healthcare Pharmaceuticals Ltd.',
      price: 7,
      mrp: 10,
      description: 'Sergel',
      cartIncrement: 10,
      cartText: 'Capsule',
    ),
    quantity: 20,
    unitPrice: 7,
  ),
  OrderItemModel(
    product: ProductModel(
      id: 'prod_2',
      name: 'Ace XR 30 mg',
      strength: '30 mg',
      form: 'Tablet',
      packSize: '10 tablets',
      genericName: 'Paracetamol',
      manufacturer: 'Square Pharmaceuticals Ltd.',
      price: 7,
      mrp: 9,
      description: 'Ace XR',
    ),
    quantity: 1,
    unitPrice: 7,
  ),
];

void main() {
  testWidgets(
    'LoginPage renders a centered account hero with a titleless AppBar',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(MockAuthRepositoryImpl()),
          ],
          child: const MaterialApp(home: LoginPage()),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.widget<AppBar>(find.byType(AppBar)).title, isNull);
      expect(find.byIcon(Icons.person_outline), findsOneWidget);
      expect(find.byIcon(Icons.local_pharmacy_rounded), findsNothing);
      expect(find.text('Welcome Back'), findsOneWidget);
      expect(
        find.text('Log in to manage orders, wallet & prescriptions'),
        findsOneWidget,
      );
      expect(find.text('01616815056'), findsNothing);
      expect(find.text('Enter phone number'), findsOneWidget);
    },
  );

  testWidgets('LoginPage password visibility can be toggled', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(MockAuthRepositoryImpl()),
        ],
        child: const MaterialApp(home: LoginPage()),
      ),
    );

    final editableFields = tester
        .widgetList<EditableText>(find.byType(EditableText))
        .toList();
    expect(editableFields, hasLength(2));
    expect(editableFields.first.controller.text, isEmpty);
    expect(editableFields.last.controller.text, isEmpty);

    final passwordField = find.byType(EditableText).last;
    expect(tester.widget<EditableText>(passwordField).obscureText, isTrue);
    await tester.tap(find.byTooltip('Show password'));
    await tester.pump(const Duration(milliseconds: 150));
    expect(tester.widget<EditableText>(passwordField).obscureText, isFalse);
    expect(find.byTooltip('Hide password'), findsOneWidget);
  });

  testWidgets(
    'RegisterPage renders two-step registration hero and required fields',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(MockAuthRepositoryImpl()),
          ],
          child: const MaterialApp(home: RegisterPage()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.person_add_outlined), findsOneWidget);
      expect(find.text('Create your account'), findsOneWidget);
      expect(
        find.text('Join Mediboy to order medicines with ease.'),
        findsOneWidget,
      );
      expect(find.text('First Name'), findsOneWidget);
      expect(find.text('Last Name'), findsOneWidget);
      expect(find.text('Phone Number'), findsOneWidget);
      expect(find.text('Password'), findsOneWidget);
      expect(find.text('Referral ID (Optional)'), findsOneWidget);
      expect(find.byKey(const Key('register-terms-checkbox')), findsOneWidget);
      expect(find.text('Next'), findsOneWidget);
      expect(find.text('Sign in'), findsOneWidget);
      expect(find.text('Verification code'), findsNothing);
    },
  );

  testWidgets('RegisterPage password visibility can be toggled', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(MockAuthRepositoryImpl()),
        ],
        child: const MaterialApp(home: RegisterPage()),
      ),
    );
    await tester.pumpAndSettle();

    final passwordField = find.descendant(
      of: find.byKey(const Key('register-password')),
      matching: find.byType(EditableText),
    );
    expect(tester.widget<EditableText>(passwordField).obscureText, isTrue);
    await tester.tap(find.byTooltip('Show password'));
    await tester.pump(const Duration(milliseconds: 150));
    expect(tester.widget<EditableText>(passwordField).obscureText, isFalse);
  });

  testWidgets(
    'RegisterPage validates, sends OTP, supports resend/back, and registers',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final repo = _RecordingAuthRepository();
      final router = GoRouter(
        initialLocation: '/register',
        routes: [
          GoRoute(
            path: '/',
            name: RouteNames.home,
            builder: (_, __) => const Scaffold(body: Text('Home Destination')),
          ),
          GoRoute(
            path: '/login',
            name: RouteNames.login,
            builder: (_, __) => const Scaffold(body: Text('Login Destination')),
          ),
          GoRoute(
            path: '/register',
            name: RouteNames.register,
            builder: (_, __) => const RegisterPage(),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(repo),
            addressRepositoryProvider.overrideWithValue(
              MockAddressRepositoryImpl(),
            ),
            cartProvider.overrideWith((ref) => CartNotifier()),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();

      // Missing fields fails validation without calling API
      final nextBtn = find.byKey(const Key('register-next-button'));
      await tester.ensureVisible(nextBtn);
      await tester.tap(nextBtn);
      await tester.pumpAndSettle();
      expect(find.text('First name is required.'), findsOneWidget);
      expect(repo.sentOtpPhones, isEmpty);

      // Fill Step 1 form
      await tester.enterText(
        find.byKey(const Key('register-first-name')),
        'Fazle',
      );
      await tester.enterText(
        find.byKey(const Key('register-last-name')),
        'Rabbi',
      );
      await tester.enterText(
        find.byKey(const Key('register-phone')),
        '01779160450',
      );
      await tester.enterText(
        find.byKey(const Key('register-password')),
        'password123',
      );
      await tester.enterText(
        find.byKey(const Key('register-referral-id')),
        '99',
      );

      // Unchecked terms checkbox stops submission
      await tester.ensureVisible(nextBtn);
      await tester.tap(nextBtn);
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Please agree to the Terms and Conditions, Return Policy and Privacy Policy.',
        ),
        findsOneWidget,
      );
      expect(repo.sentOtpPhones, isEmpty);

      // Accept terms and proceed to Step 2
      final checkbox = find.byKey(const Key('register-terms-checkbox'));
      await tester.ensureVisible(checkbox);
      await tester.tap(checkbox);
      await tester.pump();
      await tester.ensureVisible(nextBtn);
      await tester.tap(nextBtn);
      await tester.pumpAndSettle();

      expect(repo.sentOtpPhones, ['01779160450']);
      expect(find.text('Verify your phone'), findsOneWidget);
      expect(
        find.text('We sent a verification code to 01779160450.'),
        findsOneWidget,
      );
      expect(find.text('Verification code'), findsOneWidget);
      expect(find.text('Verify & Register'), findsOneWidget);

      // Resend OTP triggers another sendRegistrationOtp call
      final resendBtn = find.byKey(const Key('register-resend-otp-button'));
      await tester.ensureVisible(resendBtn);
      await tester.tap(resendBtn);
      await tester.pumpAndSettle();
      expect(repo.sentOtpPhones, ['01779160450', '01779160450']);
      expect(
        find.text('A new verification code has been sent.'),
        findsOneWidget,
      );

      // Change details returns cleanly to Step 1 with inputs preserved
      final changeBtn = find.byKey(const Key('register-change-details-button'));
      await tester.ensureVisible(changeBtn);
      await tester.tap(changeBtn);
      await tester.pumpAndSettle();
      expect(find.text('Create your account'), findsOneWidget);
      expect(find.text('Fazle'), findsOneWidget);

      // Advance back to Step 2 and verify OTP submission
      await tester.ensureVisible(nextBtn);
      await tester.tap(nextBtn);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('register-otp-field')),
        '4567',
      );
      final verifyBtn = find.byKey(const Key('register-verify-button'));
      await tester.ensureVisible(verifyBtn);
      await tester.tap(verifyBtn);
      await tester.pumpAndSettle();

      expect(repo.lastRegistered, {
        'firstName': 'Fazle',
        'lastName': 'Rabbi',
        'phone': '01779160450',
        'password': 'password123',
        'otp': '4567',
        'referralId': '99',
      });
      expect(find.text('Home Destination'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('ResetPasswordPage advances through OTP verification', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(MockAuthRepositoryImpl()),
        ],
        child: const MaterialApp(home: ResetPasswordPage()),
      ),
    );
    await tester.enterText(find.byType(TextFormField).first, '01700000000');
    await tester.tap(find.text('Send OTP'));
    await tester.pumpAndSettle();

    expect(find.text('OTP Code'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).last, '7008');
    await tester.tap(find.text('Verify OTP'));
    await tester.pumpAndSettle();

    expect(find.text('New Password'), findsOneWidget);
    expect(find.text('Confirm Password'), findsOneWidget);
    expect(find.text('Reset Password'), findsAtLeastNWidgets(1));

    final passwordFields = tester
        .widgetList<EditableText>(find.byType(EditableText))
        .skip(1)
        .toList();
    expect(passwordFields.every((field) => field.obscureText), isTrue);
    await tester.tap(find.byTooltip('Show new password'));
    await tester.pump();
    final updatedFields = tester
        .widgetList<EditableText>(find.byType(EditableText))
        .skip(1)
        .toList();
    expect(updatedFields.first.obscureText, isFalse);
    expect(updatedFields.last.obscureText, isTrue);
    await tester.tap(find.byTooltip('Show confirm password'));
    await tester.pump();
    final confirmToggledFields = tester
        .widgetList<EditableText>(find.byType(EditableText))
        .skip(1)
        .toList();
    expect(confirmToggledFields.first.obscureText, isFalse);
    expect(confirmToggledFields.last.obscureText, isFalse);
    expect(find.byTooltip('Hide confirm password'), findsOneWidget);
  });

  testWidgets('Guest address shows optional personal and delivery fields', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(600, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: GuestLocationDialog())),
    );
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();

    expect(find.text('Full Name (Optional)'), findsOneWidget);
    expect(find.text('Contact Number (Optional)'), findsOneWidget);
    expect(find.text('Extra Info for Delivery (Optional)'), findsOneWidget);
    expect(find.text('Address Information'), findsOneWidget);
    expect(find.text('Division *'), findsOneWidget);
    expect(find.text('Pickup Point / Describe Place *'), findsOneWidget);
    expect(find.byIcon(Icons.close), findsNothing);
  });

  testWidgets(
    'Guest dialog saves the required location with the resolved zone',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(600, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      final repository = _CapturingAddressRepository();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            addressRepositoryProvider.overrideWithValue(repository),
            addressCascadeProvider.overrideWith(_SeededCascadeNotifier.new),
          ],
          child: MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: ElevatedButton(
                  onPressed: () => GuestLocationDialog.show(context),
                  child: const Text('Set location'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Set location'));
      await tester.pumpAndSettle();
      expect(find.byType(BackdropFilter), findsOneWidget);
      expect(tester.widget<PopScope>(find.byType(PopScope)).canPop, isFalse);
      expect(
        tester
            .widgetList<ModalBarrier>(find.byType(ModalBarrier))
            .where((barrier) => barrier.dismissible == false),
        isNotEmpty,
      );

      final fields = find.byType(TextFormField);
      expect(fields, findsNWidgets(4));
      await tester.enterText(fields.at(2), 'House 12');
      await tester.pump();
      await tester.ensureVisible(find.text('Save & Continue'));
      await tester.tap(find.text('Save & Continue'));
      await tester.pumpAndSettle();

      expect(find.text('Where should we deliver?'), findsNothing);
      expect(repository.saved?.fullName, isEmpty);
      expect(repository.saved?.contactNumber, isEmpty);
      expect(repository.saved?.extraInfo, isNull);
      expect(repository.saved?.zoneId, 'zone-1');
    },
  );

  testWidgets('Authenticated address keeps name and contact mandatory', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(600, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: Scaffold(body: SingleChildScrollView(child: AddAddressSheet())),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();

    expect(find.text('Full Name *'), findsOneWidget);
    expect(find.text('Contact Number *'), findsOneWidget);
    await tester.ensureVisible(find.text('Save Address'));
    await tester.tap(find.text('Save Address'));
    await tester.pump();
    expect(
      find.text(
        'Please complete your name, phone number and full delivery address.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('PrescriptionsPage lists and selects a saved prescription', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith(_AuthenticatedAuthNotifier.new),
          prescriptionProvider.overrideWith(_SeededPrescriptionNotifier.new),
        ],
        child: const MaterialApp(home: PrescriptionsPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('rx-test.pdf'), findsOneWidget);
    await tester.tap(find.byType(Checkbox).first);
    await tester.pump();
    await tester.scrollUntilVisible(
      find.text('Use Selected (1)'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Use Selected (1)'), findsOneWidget);
  });

  testWidgets('PrescriptionsPage uses a responsive two-column preview grid', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith(_AuthenticatedAuthNotifier.new),
          prescriptionProvider.overrideWith(_SeededPrescriptionNotifier.new),
        ],
        child: const MaterialApp(home: PrescriptionsPage()),
      ),
    );
    await tester.pumpAndSettle();

    final grid = tester.widget<GridView>(
      find.byKey(const Key('prescription-grid')),
    );
    final delegate =
        grid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
    expect(delegate.crossAxisCount, 2);
    expect(find.byIcon(Icons.picture_as_pdf_outlined), findsOneWidget);
    expect(find.byTooltip('Delete prescription'), findsOneWidget);
  });

  testWidgets('PromotionCarousel hides when the banner API fails', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          homeBannersProvider.overrideWith(
            (ref) => Future.error(StateError('banner unavailable')),
          ),
        ],
        child: const MaterialApp(home: Scaffold(body: PromotionCarousel())),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byKey(const Key('promotion-page-view')), findsNothing);
    expect(find.byKey(const Key('promotion-api-banner-image')), findsNothing);
  });

  testWidgets('PromotionCarousel hides when the API returns no banners', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [homeBannersProvider.overrideWith((ref) async => const [])],
        child: const MaterialApp(home: Scaffold(body: PromotionCarousel())),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('promotion-page-view')), findsNothing);
    expect(find.byKey(const Key('promotion-api-banner-image')), findsNothing);
  });

  testWidgets('PromotionCarousel renders API banner as full-width artwork', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          homeBannersProvider.overrideWith(
            (ref) async => const [
              BannerData(
                id: 'banner-1',
                title: 'delivery-fast',
                imageUrl: 'assets/images/image.png',
              ),
            ],
          ),
        ],
        child: const MaterialApp(home: Scaffold(body: PromotionCarousel())),
      ),
    );
    await tester.pumpAndSettle();

    final artwork = find.byKey(const Key('promotion-api-banner-image'));
    expect(artwork, findsOneWidget);
    final size = tester.getSize(artwork);
    expect(size.width, 360);
    expect(size.width / size.height, closeTo(2214 / 710, 0.05));
    expect(find.byKey(const Key('promotion-dot-0-active')), findsOneWidget);
    expect(find.text('Mediboy'), findsNothing);
    expect(
      find.text('Medicines and healthcare, when you need them.'),
      findsNothing,
    );
  });

  testWidgets('PromotionCarousel never substitutes local promotional copy', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          homeBannersProvider.overrideWith(
            (ref) async => const [
              BannerData(
                id: 'broken-banner',
                title: 'Broken banner',
                imageUrl: '',
              ),
            ],
          ),
        ],
        child: const MaterialApp(home: Scaffold(body: PromotionCarousel())),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Your medicines,\ndelivered fast.'), findsNothing);
    expect(find.byKey(const Key('promotion-api-banner-image')), findsNothing);
  });

  testWidgets('PromotionCarousel constrains an unbounded horizontal viewport', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          homeBannersProvider.overrideWith(
            (ref) async => const [
              BannerData(
                id: 'banner-1',
                title: 'delivery-fast',
                imageUrl: 'assets/images/image.png',
              ),
            ],
          ),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: PromotionCarousel(),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('promotion-api-banner-image')), findsOneWidget);
  });

  testWidgets('Checkout shows server error and disables while loading', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith(_AuthenticatedAuthNotifier.new),
          authRepositoryProvider.overrideWithValue(MockAuthRepositoryImpl()),
          activeAddressProvider.overrideWith(_SeededAddressNotifier.new),
          cartProvider.overrideWith(
            (ref) => CartNotifier(initialItems: _seededCartItems),
          ),
          cartCheckoutDraftProvider.overrideWith(
            (ref) => const CartCheckoutDraft(
              pharmacyId: 'pharmacy-1',
              pharmacy: _checkoutPharmacy,
              selfPickup: false,
            ),
          ),
          checkoutProvider.overrideWith(
            (ref) => _SeededCheckoutNotifier(
              ref,
              const CheckoutState(
                isLoading: true,
                error: 'Unable to load checkout.',
              ),
            ),
          ),
        ],
        child: const MaterialApp(home: CheckoutPage()),
      ),
    );
    await tester.pump();
    await tester.fling(find.byType(ListView), const Offset(0, -2000), 2000);
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Unable to load checkout.'), findsOneWidget);
    final placeOrder = tester.widget<ElevatedButton>(
      find.widgetWithText(ElevatedButton, 'Place Order'),
    );
    expect(placeOrder.onPressed, isNull);
  });

  testWidgets('Checkout does not load prescriptions for a non-RX cart', (
    WidgetTester tester,
  ) async {
    late _TrackingPrescriptionNotifier prescriptions;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith(_AuthenticatedAuthNotifier.new),
          activeAddressProvider.overrideWith(_SeededAddressNotifier.new),
          cartProvider.overrideWith(
            (ref) => CartNotifier(initialItems: _seededCartItems),
          ),
          cartCheckoutDraftProvider.overrideWith(
            (ref) => const CartCheckoutDraft(
              pharmacyId: 'pharmacy-1',
              pharmacy: _checkoutPharmacy,
              selfPickup: false,
            ),
          ),
          prescriptionProvider.overrideWith((ref) {
            prescriptions = _TrackingPrescriptionNotifier(ref);
            return prescriptions;
          }),
          checkoutProvider.overrideWith(
            (ref) => _SeededCheckoutNotifier(ref, const CheckoutState()),
          ),
        ],
        child: const MaterialApp(home: CheckoutPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(prescriptions.loadCalls, 0);
  });

  testWidgets('Checkout shows the pharmacy selected from Cart as read-only', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith(_AuthenticatedAuthNotifier.new),
          activeAddressProvider.overrideWith(_SeededAddressNotifier.new),
          cartProvider.overrideWith(
            (ref) => CartNotifier(initialItems: _seededCartItems),
          ),
          cartCheckoutDraftProvider.overrideWith(
            (ref) => const CartCheckoutDraft(
              pharmacyId: 'pharmacy-1',
              pharmacy: _checkoutPharmacy,
              selfPickup: false,
            ),
          ),
          checkoutProvider.overrideWith(
            (ref) => _SeededCheckoutNotifier(
              ref,
              const CheckoutState(
                selectedPharmacy: CheckoutPharmacy(
                  id: 'pharmacy-1',
                  name: 'Roni Pharmacy',
                  pickZoneId: 'pick-zone-1',
                  address: '1320 Narayanganj',
                  offerTotal: 140,
                ),
                quote: DeliveryQuote(
                  estimateId: 'estimate-1',
                  fee: 30,
                  pickZoneId: 'pick-zone-1',
                  pharmacyId: 'pharmacy-1',
                  priority: 'standard',
                  cartFingerprint: 'fingerprint',
                  dropZoneId: 'zone-1',
                ),
                walletBalance: 300,
                walletRules: WalletRules(
                  minimumOrderAmount: 200,
                  minimumUsage: 10,
                  maximumUsage: 250,
                ),
              ),
            ),
          ),
        ],
        child: const MaterialApp(home: CheckoutPage()),
      ),
    );
    await tester.pump();
    expect(find.text('Sergel 20 mg'), findsOneWidget);
    expect(find.text('MRP ৳ 10'), findsOneWidget);
    expect(find.text('Capsule'), findsOneWidget);
    expect(find.text('Total : ৳ 200.00'), findsOneWidget);
    expect(find.text('Qty : 20'), findsOneWidget);
    await tester.fling(find.byType(ListView), const Offset(0, -700), 1200);
    await tester.pumpAndSettle();

    expect(find.text('Selected Pharmacy'), findsOneWidget);
    expect(find.text('Roni Pharmacy'), findsOneWidget);
    expect(find.text('1320 Narayanganj'), findsOneWidget);
    expect(find.text('Select Pharmacy'), findsNothing);
    expect(find.text('Delivery Method'), findsNothing);
    expect(find.text('Delivery Priority'), findsNothing);
    expect(find.byType(DropdownButtonFormField<String>), findsNothing);
    expect(
      find.text('Wallet available for orders of at least ৳ 200.00.'),
      findsOneWidget,
    );
    expect(find.text('Online'), findsOneWidget);
    expect(find.text('Online Payment'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Checkout requires an explicit pharmacy selection from Cart', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith(_AuthenticatedAuthNotifier.new),
          activeAddressProvider.overrideWith(_SeededAddressNotifier.new),
          cartProvider.overrideWith(
            (ref) => CartNotifier(initialItems: _seededCartItems),
          ),
        ],
        child: const MaterialApp(home: CheckoutPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Select a pharmacy from your cart before checkout.'),
      findsOneWidget,
    );
    expect(find.text('Back to Cart'), findsOneWidget);
    expect(find.text('Selected Pharmacy'), findsNothing);
  });

  testWidgets('Checkout item details wrap on narrow layouts with long values', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    const item = OrderItemModel(
      product: ProductModel(
        id: 'long-item',
        name: 'Long-name prescription medicine',
        genericName: 'Generic',
        manufacturer: 'Manufacturer',
        strength: '100 mg/5 ml',
        form: 'Powder for Oral Suspension',
        packSize: '100 ml',
        price: 12000,
        mrp: 12345.67,
        description: 'Medicine',
      ),
      quantity: 999,
      unitPrice: 12000,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith(_AuthenticatedAuthNotifier.new),
          activeAddressProvider.overrideWith(_SeededAddressNotifier.new),
          cartProvider.overrideWith(
            (ref) => CartNotifier(initialItems: const [item]),
          ),
          cartCheckoutDraftProvider.overrideWith(
            (ref) => const CartCheckoutDraft(
              pharmacyId: 'pharmacy-1',
              pharmacy: _checkoutPharmacy,
              selfPickup: false,
            ),
          ),
          checkoutProvider.overrideWith(
            (ref) => _SeededCheckoutNotifier(
              ref,
              const CheckoutState(
                selectedPharmacy: CheckoutPharmacy(
                  id: 'pharmacy-1',
                  name: 'Roni Pharmacy',
                  pickZoneId: 'pick-zone-1',
                  offerTotal: 12000000,
                ),
              ),
            ),
          ),
        ],
        child: const MaterialApp(home: CheckoutPage()),
      ),
    );
    await tester.pump();

    expect(find.text('Powder for Oral Suspension'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Confirm Order shows the uploaded selected prescription', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    const rxItem = OrderItemModel(
      product: ProductModel(
        id: 'rx-product',
        name: 'Prescription Medicine',
        genericName: 'Generic',
        manufacturer: 'Manufacturer',
        strength: '10 mg',
        form: 'Tablet',
        packSize: '10 tablets',
        price: 50,
        mrp: 55,
        description: 'Prescription medicine',
        requiresPrescription: true,
      ),
      quantity: 1,
      unitPrice: 50,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith(_AuthenticatedAuthNotifier.new),
          activeAddressProvider.overrideWith(_SeededAddressNotifier.new),
          cartProvider.overrideWith(
            (ref) => CartNotifier(initialItems: const [rxItem]),
          ),
          cartCheckoutDraftProvider.overrideWith(
            (ref) => const CartCheckoutDraft(
              pharmacyId: 'api-pharmacy-1',
              pharmacy: _apiPharmacy,
              selfPickup: false,
            ),
          ),
          prescriptionProvider.overrideWith(_SelectedPrescriptionNotifier.new),
          checkoutProvider.overrideWith(
            (ref) => _SeededCheckoutNotifier(
              ref,
              const CheckoutState(
                selectedPharmacy: CheckoutPharmacy(
                  id: 'api-pharmacy-1',
                  name: 'City Pharmacy',
                  pickZoneId: 'zone-1',
                  address: '1320 Narayanganj',
                  offerTotal: 50,
                ),
              ),
            ),
          ),
        ],
        child: const MaterialApp(home: CheckoutPage()),
      ),
    );
    await tester.pump();
    expect(find.text('MRP ৳ 55'), findsOneWidget);
    expect(find.textContaining('Tablet  Rx'), findsOneWidget);
    expect(find.textContaining('prescription required'), findsNothing);
    await tester.fling(find.byType(ListView), const Offset(0, -650), 1200);
    await tester.pumpAndSettle();

    expect(find.text('Prescription Required'), findsOneWidget);
    expect(find.text('doctor-prescription.pdf'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
    expect(find.byKey(const Key('prescription-upload-error')), findsOneWidget);
    expect(find.text('Prescription upload failed.'), findsOneWidget);
    final selectExisting = find.widgetWithText(
      ElevatedButton,
      'Select Existing',
    );
    await tester.scrollUntilVisible(
      selectExisting,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    tester.widget<ElevatedButton>(selectExisting).onPressed!();
    await tester.pumpAndSettle();

    expect(find.text('Select Prescription'), findsOneWidget);
    expect(find.text('Upload New Prescription'), findsOneWidget);
    expect(
      find.byKey(const Key('existing-prescription-card-rx-selected')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('existing-prescription-card-rx-image')),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.picture_as_pdf_rounded), findsOneWidget);
    final apiImage = tester.widget<AppImage>(
      find.byKey(const Key('existing-prescription-image-rx-image')),
    );
    expect(apiImage.imageUrl, 'https://cdn.mediboy.org/rx/second-rx.jpg');
    expect(find.text('Selected'), findsOneWidget);
    expect(find.text('Select'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'ProductDescriptionSection preserves source text with local serif styling',
    (WidgetTester tester) async {
      const description =
          'Take after a meal.\nKeep the original order and formatting exactly.';

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: ProductDescriptionSection(description: description),
          ),
        ),
      );

      expect(find.text(description), findsOneWidget);
      expect(find.text('Product Description'), findsOneWidget);
      expect(find.text('Product Overview'), findsNothing);
      expect(find.text('How to Use'), findsNothing);
      final descriptionIcon = tester.widget<Icon>(
        find.byIcon(Icons.description_outlined),
      );
      expect(descriptionIcon.size, 18);
      expect(descriptionIcon.color, AppColors.primary);
      final iconContainer = tester.widget<Container>(
        find
            .ancestor(
              of: find.byIcon(Icons.description_outlined),
              matching: find.byType(Container),
            )
            .first,
      );
      expect(iconContainer.constraints?.minWidth, 32);
      expect(iconContainer.constraints?.minHeight, 32);
      final iconDecoration = iconContainer.decoration as BoxDecoration;
      expect(iconDecoration.color, AppColors.primaryLight);
      expect(iconDecoration.shape, BoxShape.circle);
      final descriptionText = tester.widget<Text>(find.text(description));
      expect(descriptionText.style?.fontFamily, 'Times New Roman');
      final titleText = tester.widget<Text>(find.text('Product Description'));
      expect(titleText.style?.fontFamily, isNot('Times New Roman'));
      final card = tester.widget<Container>(
        find.ancestor(
          of: find.text('Product Description'),
          matching: find.byType(Container),
        ),
      );
      expect(card.padding, const EdgeInsets.all(AppSpacing.spaceLg));
      final cardDecoration = card.decoration as BoxDecoration;
      expect(cardDecoration.color, AppColors.surface);
      expect(cardDecoration.borderRadius, AppRadius.borderLg);
      expect(cardDecoration.boxShadow, AppElevation.elevationLow);
    },
  );

  testWidgets('AddressCard hides empty personal fields', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AddressCard(
            address: const AddressModel(
              id: 'guest-address',
              fullName: ' \u200B ',
              contactNumber: '\uFEFF',
              division: 'Dhaka',
              district: 'Narayanganj',
              thana: 'Sadar',
              area: 'BB Road',
              pickupPoint: '123',
              isActive: true,
            ),
            onSelectActive: () {},
            onEdit: () {},
            onDelete: () {},
          ),
        ),
      ),
    );

    expect(find.textContaining('Name:', findRichText: true), findsNothing);
    expect(find.textContaining('Contact:', findRichText: true), findsNothing);
    expect(find.textContaining('Address:', findRichText: true), findsOneWidget);
    expect(
      find.textContaining(
        '123, BB Road, Sadar, Narayanganj, Dhaka',
        findRichText: true,
      ),
      findsOneWidget,
    );
  });

  testWidgets('AddressCard shows filled personal fields for any user', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AddressCard(
            address: const AddressModel(
              id: 'filled-address',
              fullName: 'Guest User',
              contactNumber: '01600000000',
              division: 'Dhaka',
              district: 'Narayanganj',
              thana: 'Sadar',
              area: 'BB Road',
              pickupPoint: '123',
              isActive: true,
            ),
            onSelectActive: () {},
            onEdit: () {},
            onDelete: () {},
          ),
        ),
      ),
    );

    expect(
      find.textContaining('Name: Guest User', findRichText: true),
      findsOneWidget,
    );
    expect(
      find.textContaining('Contact: 01600000000', findRichText: true),
      findsOneWidget,
    );
  });

  testWidgets('Product Details restores the complete previous information UI', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    const product = ProductModel(
      id: 'sergel',
      name: 'Sergel 20 mg',
      strength: '20 mg',
      form: 'Capsule',
      packSize: '10 capsule in a strip',
      genericName: 'Esomeprazole Magnesium Trihydrate',
      manufacturer: 'Healthcare Pharmaceuticals Ltd.',
      price: 7,
      mrp: 10,
      description: 'Sergel is indicated for acid-related disorders.',
      imageUrl: 'assets/images/medicine.png',
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith(_AuthenticatedAuthNotifier.new),
          activeAddressProvider.overrideWith(_SeededAddressNotifier.new),
          productDetailDataProvider.overrideWith((ref, id) async => product),
        ],
        child: const MaterialApp(home: ProductDetailPage(productId: 'sergel')),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sergel 20 mg Capsule'), findsOneWidget);
    expect(find.text('Healthcare Pharmaceuticals Ltd.'), findsOneWidget);
    expect(find.text('10 capsule in a strip'), findsWidgets);
    expect(find.text('Add to Cart'), findsOneWidget);
    await tester.fling(
      find.byType(ListView).first,
      const Offset(0, -1800),
      1800,
    );
    await tester.pumpAndSettle();
    expect(find.text('Product Description'), findsOneWidget);
    expect(find.text('Disclaimer'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('Design system color tokens consistency', () {
    expect(AppColors.primary.toARGB32(), 0xFF001B50);
    expect(AppColors.statusPendingForeground.toARGB32(), 0xFFF5A623);
    expect(AppColors.statusConfirmedForeground.toARGB32(), 0xFF2D6CDF);
    expect(AppColors.statusOnTheWayForeground.toARGB32(), 0xFF9B59F6);
    expect(AppColors.statusDeliveredForeground.toARGB32(), 0xFF2ECC71);
    expect(AppColors.statusCancelledForeground.toARGB32(), 0xFFE74C3C);
  });

  testWidgets('StatusPill renders correctly with order status tokens', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: StatusPill.fromOrderStatus(OrderStatus.confirmed)),
      ),
    );
    expect(find.text('Confirmed'), findsOneWidget);
  });

  testWidgets('StatusStepper renders steps correctly', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatusStepper(currentStatus: OrderStatus.confirmed),
        ),
      ),
    );
    expect(find.text('Pending'), findsOneWidget);
    expect(find.text('Confirmed'), findsOneWidget);
    expect(find.text('Processing'), findsOneWidget);
    expect(find.text('On way'), findsOneWidget);
    expect(find.text('Delivered'), findsOneWidget);
  });

  testWidgets('OrderCard renders properly with details and action buttons', (
    WidgetTester tester,
  ) async {
    const dummyProduct = ProductModel(
      id: 'p1',
      name: 'Napa Extra',
      genericName: 'Paracetamol',
      manufacturer: 'Beximco',
      strength: '500mg',
      form: 'Tablet',
      packSize: '10s',
      price: 25.0,
      mrp: 30.0,
      description: 'Pain relief and fever medication',
      imageUrl: 'assets/images/dummy.png',
    );

    const dummyPharmacy = PharmacyModel(
      id: 'ph1',
      name: 'Central Pharma',
      address: 'Dhanmondi, Dhaka',
      rating: 4.8,
      hours: '24 Hours',
      eta: '30 mins',
      distanceKm: 1.2,
    );

    final dummyOrder = OrderModel(
      orderNumber: '123456',
      date: '03 june 2026',
      time: '22:10:30',
      status: OrderStatus.confirmed,
      paymentStatus: PaymentStatus.pending,
      paymentMethod: PaymentMethod.cashOnDelivery,
      grandTotal: 12000,
      pharmacy: dummyPharmacy,
      items: const [
        OrderItemModel(product: dummyProduct, quantity: 3, unitPrice: 4000),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: OrderCard(
            order: dummyOrder,
            onViewDetails: () {},
            onCancelOrder: () {},
          ),
        ),
      ),
    );

    expect(find.text('#123456'), findsOneWidget);
    expect(find.text('Confirmed'), findsOneWidget);
    expect(find.text('1 Item'), findsOneWidget);
    expect(find.text('COD'), findsOneWidget);
    expect(find.text('Pending'), findsOneWidget);
    expect(find.text('No'), findsOneWidget);
    expect(find.text('12000'), findsOneWidget);
    expect(find.text('View Details'), findsOneWidget);
    expect(find.text('Cancel Order'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: OrderCard(
            order: dummyOrder.copyWith(status: OrderStatus.processing),
            onViewDetails: () {},
            onCancelOrder: () {},
          ),
        ),
      ),
    );
    expect(find.text('Cancel Order'), findsNothing);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: OrderCard(
            order: OrderModel(
              orderNumber: '966586',
              date: '2026-11-10',
              time: '09:00 AM',
              status: OrderStatus.pending,
              paymentStatus: PaymentStatus.pending,
              paymentMethod: PaymentMethod.cash,
              paymentMethodRaw: 'cash',
              grandTotal: 402.99,
              pharmacy: dummyPharmacy,
              items: const [
                OrderItemModel(product: dummyProduct, quantity: 1, unitPrice: 10),
              ],
            ),
            onViewDetails: () {},
          ),
        ),
      ),
    );
    expect(find.text('cash'), findsOneWidget);
    expect(find.text('COD'), findsNothing);
  });

  testWidgets('Cancel order confirmation dialog asks user before cancelling', (
    WidgetTester tester,
  ) async {
    bool? dialogResult;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                dialogResult = await showCancelOrderConfirmationDialog(
                  context,
                  '743654',
                );
              },
              child: const Text('Show Dialog'),
            ),
          ),
        ),
      ),
    );

    // Open dialog
    await tester.tap(find.text('Show Dialog'));
    await tester.pumpAndSettle();

    expect(find.text('Cancel Order?'), findsOneWidget);
    expect(
      find.text(
        'Are you sure you want to cancel order #743654? This action cannot be undone.',
      ),
      findsOneWidget,
    );
    expect(find.text('No, Keep Order'), findsOneWidget);
    expect(find.text('Yes, Cancel'), findsOneWidget);

    // Dismiss with "No, Keep Order"
    await tester.tap(find.text('No, Keep Order'));
    await tester.pumpAndSettle();
    expect(dialogResult, isFalse);

    // Reopen and confirm with "Yes, Cancel"
    await tester.tap(find.text('Show Dialog'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Yes, Cancel'));
    await tester.pumpAndSettle();
    expect(dialogResult, isTrue);
  });

  testWidgets('Order Details maps the complete web information sections', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          orderRepositoryProvider.overrideWithValue(MockOrderRepositoryImpl()),
        ],
        child: MaterialApp(home: OrderDetailPage(orderNumber: 'MB1024')),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Order Summary'), findsOneWidget);
    expect(find.text('Delivery Confirmation Code'), findsOneWidget);
    expect(find.text('Pharmacy Information'), findsOneWidget);
    expect(find.text('Delivery Details'), findsOneWidget);
    expect(find.text('Delivery Information'), findsOneWidget);
    expect(find.text('Recipient'), findsOneWidget);
    expect(find.text('Address'), findsOneWidget);
    expect(find.text('Payment Summary'), findsOneWidget);
    expect(find.text('Subtotal'), findsOneWidget);
    expect(find.text('Delivery'), findsOneWidget);
    expect(find.text('Grand Total'), findsOneWidget);
    expect(find.text('Prepaid amount'), findsOneWidget);
    expect(find.text('Paid'), findsOneWidget);
    expect(find.text('Due'), findsOneWidget);
    expect(find.text('Delivery Code'), findsOneWidget);
    expect(find.byType(StatusStepper), findsOneWidget);

    // Complete Payment Now button is visible when requiredPrepaid is true
    final paymentButton = find.text('Complete Payment Now');
    expect(paymentButton, findsOneWidget);

    // Tapping button opens Online Payment Instructions bottom sheet
    await tester.ensureVisible(paymentButton);
    await tester.tap(paymentButton);
    await tester.pumpAndSettle();

    expect(find.text('Online Payment Instructions'), findsOneWidget);
    expect(find.text('bKash'), findsOneWidget);
    expect(find.text('Nagad'), findsOneWidget);
    expect(find.text('01616815056'), findsNWidgets(2));
    expect(find.text('Final Step'), findsOneWidget);
    expect(find.text('Messenger Support'), findsOneWidget);
    expect(find.text('Order Number:  '), findsOneWidget);
    expect(find.text('#MB1024'), findsOneWidget);
    expect(find.text('Last 4 digits of the sending number'), findsOneWidget);
    expect(find.text('Sent amount'), findsOneWidget);
    expect(find.text('Close'), findsOneWidget);

    // Tapping Close dismisses the modal
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Online Payment Instructions'), findsNothing);

    // Unpaid order should not render Payment History card
    expect(find.text('Payment History'), findsNothing);
  });

  testWidgets('Order Details shows Payment History card when payments exist', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          orderRepositoryProvider.overrideWithValue(_PaidOrderRepository()),
        ],
        child: const MaterialApp(home: OrderDetailPage(orderNumber: '57')),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Delivery Information'), findsOneWidget);
    expect(find.text('Payment History'), findsOneWidget);
    expect(find.text('৳20.00'), findsOneWidget);
    expect(find.text('wallet'), findsOneWidget);
    expect(find.text('2026-11-09T11:15:00.000000Z'), findsOneWidget);
    // One 'Paid' label in payment summary row + one badge in Payment History
    expect(find.text('Paid'), findsAtLeastNWidgets(1));
  });

  testWidgets('Order Details renders without overflow on narrow phone viewports', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          orderRepositoryProvider.overrideWithValue(_PaidOrderRepository()),
        ],
        child: const MaterialApp(home: OrderDetailPage(orderNumber: '57')),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Delivery Information'), findsOneWidget);
    expect(find.text('Delivery Details'), findsOneWidget);
    expect(find.text('Payment History'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Profile Edit updates personal information locally', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith(_AuthenticatedAuthNotifier.new),
          authRepositoryProvider.overrideWithValue(MockAuthRepositoryImpl()),
          activeAddressProvider.overrideWith(_SeededAddressNotifier.new),
        ],
        child: const MaterialApp(home: ProfilePage()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    expect(find.text('Edit Profile'), findsOneWidget);

    final fields = find.byType(TextFormField);
    expect(fields, findsNWidgets(2));
    await tester.enterText(fields.first, 'Updated');
    await tester.enterText(fields.last, 'Person');
    await tester.tap(find.text('Save Changes'));
    await tester.pumpAndSettle();

    expect(find.text('Updated'), findsOneWidget);
    expect(find.text('Person'), findsOneWidget);
    expect(find.text('Edit Profile'), findsNothing);
  });

  testWidgets('Profile opens Change Password in a bottom sheet', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith(_AuthenticatedAuthNotifier.new),
          activeAddressProvider.overrideWith(_SeededAddressNotifier.new),
        ],
        child: const MaterialApp(home: ProfilePage()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Change Password'));
    await tester.pumpAndSettle();

    expect(find.text('Current Password'), findsOneWidget);
    expect(find.text('New Password'), findsOneWidget);
    expect(find.text('Update Password'), findsOneWidget);
    expect(find.byType(BottomSheet), findsOneWidget);
  });

  testWidgets('Profile menu displays all actions including Help & Support', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith(_AuthenticatedAuthNotifier.new),
          activeAddressProvider.overrideWith(_SeededAddressNotifier.new),
        ],
        child: const MaterialApp(home: ProfilePage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('My Prescriptions'), findsOneWidget);
    expect(find.text('Change Password'), findsOneWidget);
    expect(find.text('Notifications'), findsOneWidget);
    expect(find.text('Help & Support'), findsOneWidget);
    expect(find.text('About Mediboy'), findsNothing);
  });

  testWidgets('Profile page dynamically displays cart badge from cartProvider', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith(_AuthenticatedAuthNotifier.new),
          activeAddressProvider.overrideWith(_SeededAddressNotifier.new),
          cartProvider.overrideWith(
            (ref) => CartNotifier(initialItems: [_seededCartItems.first]),
          ),
        ],
        child: const MaterialApp(home: ProfilePage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Cart'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(MediboyBottomNav),
        matching: find.text('1'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byType(MediboyBottomNav),
        matching: find.text('3'),
      ),
      findsNothing,
    );
  });

  testWidgets('MyOrdersPage renders header and summary without overflow', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith(_AuthenticatedAuthNotifier.new),
          orderRepositoryProvider.overrideWithValue(MockOrderRepositoryImpl()),
        ],
        child: const MaterialApp(home: MyOrdersPage()),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('My Orders'), findsNWidgets(2)); // Header + Summary card
    expect(find.text('Track my all orders'), findsOneWidget);
    expect(find.text('Pending'), findsWidgets);
    expect(find.text('Confirmed'), findsWidgets);
    expect(find.text('On the Way'), findsWidgets);
    expect(find.text('Delivered'), findsWidgets);
    expect(find.text('Cancelled'), findsWidgets);
    expect(find.text('search by order number'), findsOneWidget);
    expect(find.text('All Orders'), findsOneWidget);
    await tester.tap(find.text('All Orders'));
    await tester.pumpAndSettle();
    expect(find.text('Processing'), findsOneWidget);
    expect(find.text('On Way'), findsOneWidget);
    expect(find.text('Canceled'), findsOneWidget);
    expect(find.text('Packed'), findsNothing);
    expect(find.text('Returned'), findsNothing);
    expect(find.textContaining('Showing '), findsOneWidget);
    expect(find.textContaining('1 of '), findsOneWidget);
  });

  testWidgets('Orders fetch failure shows message and Load Again action', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith(_AuthenticatedAuthNotifier.new),
          orderRepositoryProvider.overrideWithValue(_FailingOrderRepository()),
        ],
        child: const MaterialApp(home: MyOrdersPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Order feed unavailable'), findsOneWidget);
    expect(find.text('Load Again'), findsOneWidget);
    await tester.tap(find.text('Load Again'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Order feed unavailable'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Load Again recovers the shared orders fetch', (
    WidgetTester tester,
  ) async {
    final repository = _FailOnceOrderRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith(_AuthenticatedAuthNotifier.new),
          orderRepositoryProvider.overrideWithValue(repository),
        ],
        child: const MaterialApp(home: MyOrdersPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Order feed temporarily unavailable'),
      findsOneWidget,
    );
    expect(repository.requestCount, 1);

    await tester.tap(find.text('Load Again'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Order feed temporarily unavailable'),
      findsNothing,
    );
    expect(find.textContaining('Showing '), findsOneWidget);
    expect(repository.requestCount, 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Order detail failure shows message and Load Again action', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          orderRepositoryProvider.overrideWithValue(_FailingOrderRepository()),
        ],
        child: const MaterialApp(
          home: OrderDetailPage(orderNumber: 'FAILED-ORDER'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Order details unavailable'), findsOneWidget);
    expect(find.text('Load Again'), findsOneWidget);
  });

  testWidgets('OffersPage renders Feature Coming Soon UI and interactions', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: OffersPage())),
    );

    await tester.pumpAndSettle();

    expect(find.text('Offers & Discounts'), findsOneWidget);
    expect(find.text('FEATURE COMING SOON'), findsOneWidget);
    expect(find.text('Exciting Offers Are On The Way! 🎉'), findsOneWidget);
    expect(find.text('Upcoming Exclusive Benefits'), findsOneWidget);
    expect(find.text('Seasonal Medicine Discounts'), findsOneWidget);
    expect(find.text('Free Express Delivery Perks'), findsOneWidget);
    expect(find.text('Prescription Upload Cashback'), findsOneWidget);
    expect(find.text('Browse Available Medicines'), findsOneWidget);

    // Tap the Notify Me button
    final notifyBtn = find.text('Notify Me When Available');
    expect(notifyBtn, findsOneWidget);
    await tester.tap(notifyBtn);
    await tester.pumpAndSettle();

    expect(find.text('Notification Enabled ✓'), findsOneWidget);
  });

  testWidgets('empty Cart fits a narrow phone viewport without overflow', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith(_AuthenticatedAuthNotifier.new),
          cartProvider.overrideWith(
            (ref) => CartNotifier(initialItems: const []),
          ),
        ],
        child: const MaterialApp(home: CartPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Your Cart is Empty'), findsOneWidget);
    expect(find.text('Checkout'), findsNothing);
    expect(find.text('Find Pharmacy'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'CartPage renders 3-zone fixed layout (top header, scrollable middle, fixed footer)',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authStateProvider.overrideWith(_AuthenticatedAuthNotifier.new),
            cartProvider.overrideWith(
              (ref) => CartNotifier(initialItems: _seededCartItems),
            ),
            cartPharmaciesProvider.overrideWith(
              (ref, selfPickup) async => _apiPharmacies,
            ),
          ],
          child: const MaterialApp(home: CartPage()),
        ),
      );

      await tester.pumpAndSettle();

      // 1. Zone 1 - Fixed Top Section
      expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);
      expect(find.textContaining('Shopping Cart ·'), findsOneWidget);
      expect(
        find.text('Choose a pharmacy that can fulfill your cart to continue.'),
        findsOneWidget,
      );
      expect(find.byType(DropdownButtonFormField<String>), findsNothing);

      // 2. Zone 2 - Scrollable Middle Section (Cart Items)
      expect(find.text('Sergel - 20 mg'), findsOneWidget);
      expect(find.text('Ace XR - 30 mg'), findsOneWidget);
      expect(find.text('capsule'), findsOneWidget);
      expect(find.text('tablet'), findsOneWidget);
      expect(find.text('Unit Mrp : ৳ 10   QTY : 20'), findsOneWidget);
      expect(find.text('Total: ৳ 200.00'), findsOneWidget);
      expect(find.text('Add More'), findsNWidgets(2));

      // 3. Zone 3 - Fixed Bottom Section (Total, Delivery switcher, Find Pharmacy)
      expect(find.text('Deliver to: '), findsNothing);
      expect(find.text('Home Delivery'), findsOneWidget);
      expect(find.text('Pickup'), findsOneWidget);
      expect(find.text('MRP Total'), findsOneWidget);
      expect(find.text('Offer Total'), findsNothing);
      expect(find.text('Delivery Fee'), findsNothing);
      expect(find.text('Grand Total'), findsNothing);
      expect(find.text('Checkout'), findsNothing);
      expect(find.text('Find Pharmacy'), findsOneWidget);

      final fullPageBody = tester.getSize(
        find.byKey(const Key('cart-full-page-body')),
      );
      expect(fullPageBody.width, greaterThanOrEqualTo(400));
      expect(
        tester
            .widgetList<ConstrainedBox>(find.byType(ConstrainedBox))
            .any((widget) => widget.constraints.maxWidth == 600),
        isFalse,
      );

      await tester.tap(find.text('Find Pharmacy'));
      await tester.pumpAndSettle();

      expect(find.text('Suggest Pharmacy'), findsOneWidget);
      expect(find.text('Delivery Fee'), findsOneWidget);
      expect(find.text('Standard'), findsOneWidget);
      expect(find.text('Express'), findsOneWidget);
      expect(find.text('Instant'), findsOneWidget);
      expect(find.text('Select pharmacy'), findsWidgets);
      final pharmacyImage = tester.widget<AppImage>(
        find.byKey(const Key('suggested-pharmacy-api-image')),
      );
      expect(
        pharmacyImage.imageUrl,
        'https://cdn.mediboy.org/pharmacies/city-pharmacy.jpg',
      );
      expect(pharmacyImage.fit, BoxFit.cover);
      expect(pharmacyImage.height, isNull);
      expect(
        tester
            .widget<AspectRatio>(
              find.ancestor(
                of: find.byKey(const Key('suggested-pharmacy-api-image')),
                matching: find.byType(AspectRatio),
              ),
            )
            .aspectRatio,
        3,
      );
      expect(pharmacyImage.fallbackAsset, 'assets/images/nearby_pharmacy.png');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Cart item details wrap on narrow layouts with long values', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    const item = OrderItemModel(
      product: ProductModel(
        id: 'long-cart-item',
        name: 'Long-name medicine',
        genericName: 'Generic',
        manufacturer: 'Manufacturer',
        strength: '100 mg/5 ml',
        form: 'Powder for Oral Suspension',
        packSize: '100 ml',
        price: 12000,
        mrp: 12345.67,
        description: 'Medicine',
      ),
      quantity: 999,
      unitPrice: 12000,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith(_AuthenticatedAuthNotifier.new),
          cartProvider.overrideWith(
            (ref) => CartNotifier(initialItems: const [item]),
          ),
        ],
        child: const MaterialApp(home: CartPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('powder for oral suspension'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Cart pharmacy modal hands selection and priority to Checkout', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final container = ProviderContainer(
      overrides: [
        authStateProvider.overrideWith(_AuthenticatedAuthNotifier.new),
        cartProvider.overrideWith(
          (ref) => CartNotifier(initialItems: _seededCartItems),
        ),
        cartPharmaciesProvider.overrideWith(
          (ref, selfPickup) async => _apiPharmacies,
        ),
      ],
    );
    addTearDown(container.dispose);
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          name: RouteNames.cart,
          builder: (context, state) => const CartPage(),
        ),
        GoRoute(
          path: '/checkout',
          name: RouteNames.checkout,
          builder: (context, state) => Consumer(
            builder: (context, ref, _) {
              final draft = ref.watch(cartCheckoutDraftProvider);
              return Scaffold(
                body: Text(
                  'Checkout ${draft?.pharmacyId ?? ''} ${draft?.priority ?? ''}',
                ),
              );
            },
          ),
        ),
        GoRoute(
          path: '/product/:id',
          name: RouteNames.productDetail,
          builder: (context, state) =>
              Scaffold(body: Text('Product ${state.pathParameters['id']}')),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Find Pharmacy'));
    await tester.pumpAndSettle();
    final firstSelect = find.text('Select pharmacy').first;
    await tester.ensureVisible(firstSelect);
    await tester.tap(firstSelect);
    await tester.pump();
    expect(find.text('Selected'), findsOneWidget);
    expect(find.text('Express'), findsOneWidget);
    expect(find.text('Instant'), findsOneWidget);
    final checkoutButtons = find.widgetWithText(ElevatedButton, 'Checkout');
    final checkoutWidgets = tester.widgetList<ElevatedButton>(checkoutButtons);
    final enabledCheckoutIndex = checkoutWidgets.toList().indexWhere(
      (button) => button.onPressed != null,
    );
    expect(enabledCheckoutIndex, isNonNegative);
    final modalCheckout = checkoutButtons.at(enabledCheckoutIndex);
    await tester.ensureVisible(modalCheckout);
    await tester.tap(modalCheckout);
    await tester.pumpAndSettle();

    final draft = container.read(cartCheckoutDraftProvider);
    expect(draft?.pharmacyId, 'api-pharmacy-1');
    expect(draft?.priority, 'standard');
    expect(draft?.selfPickup, isFalse);
    expect(find.text('Checkout api-pharmacy-1 standard'), findsOneWidget);

    router.pop();
    await tester.pumpAndSettle();
    expect(find.text('Find Pharmacy'), findsOneWidget);
    expect(find.text('Change Pharmacy'), findsNothing);
    final addMore = find.widgetWithText(OutlinedButton, 'Add More').first;
    await tester.drag(find.byType(ListView), const Offset(0, -120));
    await tester.pumpAndSettle();
    await tester.tap(addMore);
    await tester.pumpAndSettle();

    expect(find.text('Product prod_1'), findsOneWidget);
  });

  testWidgets('Find Pharmacy carousel supports large accessible text', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    final pageController = PageController();
    addTearDown(() {
      pageController.dispose();
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(2)),
          child: child!,
        ),
        home: Scaffold(
          body: SingleChildScrollView(
            child: SuggestedPharmacyCarousel(
              pharmacies: _apiPharmacies,
              controller: pageController,
              currentPage: 0,
              pharmacyTotal: 50,
              selectedPharmacyId: null,
              onPageChanged: (_) {},
              onSelect: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const Key('suggested-pharmacy-carousel')),
      findsOneWidget,
    );
    expect(find.text('City Pharmacy'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('pharmacy availability uses the restored vertical list', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    const pharmacies = [
      PharmacyModel(
        id: 'ph1',
        name: 'Care Pharmacy',
        address: 'Chashara, Narayanganj',
        rating: 4.8,
        hours: '24 Hours',
        eta: '30 min',
        distanceKm: 1.2,
        imageUrl: 'assets/images/dummy_pharmacy.png',
      ),
      PharmacyModel(
        id: 'ph2',
        name: 'Popular Pharmacy',
        address: 'Bangabandhu Road, Narayanganj',
        rating: 4.6,
        hours: '8 AM - 11 PM',
        eta: '35 min',
        distanceKm: 2.5,
        imageUrl: 'assets/images/dummy_pharmacy.png',
      ),
    ];

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: PharmacyAvailabilitySection(
            pharmacies: pharmacies,
            cartItemCount: 2,
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('pharmacy-vertical-list')), findsOneWidget);
    expect(find.text('Pharmacy Availability'), findsOneWidget);
    expect(find.byIcon(Icons.add_shopping_cart_outlined), findsOneWidget);
    expect(find.text('2 ITEMS'), findsNothing);
    expect(find.text('Care Pharmacy'), findsOneWidget);
    expect(find.text('Chashara, Narayanganj'), findsOneWidget);
    expect(find.text('24 Hours'), findsOneWidget);
    expect(find.text('4.8'), findsNothing);
    expect(find.byIcon(Icons.star_rounded), findsNothing);
    final avatar = tester.widgetList<AppImage>(find.byType(AppImage)).first;
    expect(avatar.width, 60);
    expect(avatar.height, 60);
    expect(avatar.borderRadius, AppRadius.borderFull);
    expect(avatar.fallbackAsset, 'assets/images/nearby_pharmacy.png');
    expect(find.text('Popular Pharmacy'), findsOneWidget);
    expect(find.text('Bangabandhu Road, Narayanganj'), findsOneWidget);
    expect(find.text('8 AM - 11 PM'), findsOneWidget);
  });

  testWidgets('pharmacy cards support large accessible text without overflow', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 700);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(2)),
          child: child!,
        ),
        home: const Scaffold(
          body: SingleChildScrollView(
            child: PharmacyAvailabilitySection(
              cartItemCount: 2,
              pharmacies: [
                PharmacyModel(
                  id: 'ph-long',
                  name: 'Narayanganj Community Pharmacy',
                  address: 'Bangabandhu Road, Chashara, Narayanganj',
                  rating: 4.8,
                  hours: '8 AM - 11 PM every day',
                  eta: '30 min',
                  distanceKm: 1.2,
                  imageUrl: 'assets/images/dummy_pharmacy.png',
                ),
              ],
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(
      find.text('Bangabandhu Road, Chashara, Narayanganj'),
      findsOneWidget,
    );
    expect(find.text('8 AM - 11 PM every day'), findsOneWidget);
  });

  testWidgets('pharmacy availability displays at most ten items', (
    WidgetTester tester,
  ) async {
    final pharmacies = List.generate(
      11,
      (index) => PharmacyModel(
        id: 'ph-$index',
        name: 'Pharmacy $index',
        address: 'Location $index',
        rating: 4.8,
        hours: '9:00 AM - 10:00 PM',
        eta: '30 min',
        distanceKm: index.toDouble(),
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: PharmacyAvailabilitySection(
              pharmacies: pharmacies,
              cartItemCount: 0,
            ),
          ),
        ),
      ),
    );

    expect(find.text('Pharmacy 9'), findsOneWidget);
    expect(find.text('Pharmacy 10'), findsNothing);
  });

  testWidgets('previous Home product row remains horizontally scrollable', (
    WidgetTester tester,
  ) async {
    const products = [
      ProductModel(
        id: 'medicine',
        name: 'Medicine',
        genericName: 'Generic',
        manufacturer: 'Maker',
        strength: '10mg',
        form: 'Tablet',
        packSize: '10s',
        price: 10,
        mrp: 12,
        description: 'Medicine product',
      ),
      ProductModel(
        id: 'baby-care',
        name: 'Baby Care',
        genericName: 'Baby Care',
        manufacturer: 'Maker',
        strength: '100ml',
        form: 'Lotion',
        packSize: '1 bottle',
        price: 100,
        mrp: 120,
        description: 'Baby care product',
        category: ProductCategory.babyCare,
      ),
      ProductModel(
        id: 'skin-care',
        name: 'Skin Care',
        genericName: 'Skin Care',
        manufacturer: 'Maker',
        strength: '50ml',
        form: 'Cream',
        packSize: '1 tube',
        price: 150,
        mrp: 170,
        description: 'Skin care product',
        category: ProductCategory.skinCare,
      ),
    ];

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(child: ProductRows(products: products)),
          ),
        ),
      ),
    );

    final popularRow = find.byKey(const Key('product-row-popular-products'));
    final list = tester.widget<ListView>(popularRow);
    expect(list.scrollDirection, Axis.horizontal);
    expect(
      find.descendant(of: popularRow, matching: find.text('Medicine 10mg')),
      findsOneWidget,
    );
    await tester.drag(popularRow, const Offset(-300, 0));
    await tester.pumpAndSettle();
    expect(find.text('Skin Care 50ml'), findsOneWidget);
  });

  testWidgets('Home omits the legacy benefits strip', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          homeBannersProvider.overrideWith((ref) async => const []),
          homePharmaciesProvider.overrideWith((ref) async => const []),
          homeProductSectionsProvider.overrideWith((ref) async => const []),
        ],
        child: const MaterialApp(home: HomePage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Biggest Supply of\nMedicine'), findsNothing);
    expect(find.text('100% Licensed\nPharmacy'), findsNothing);
    expect(find.text('45-Minute\nDelivery'), findsNothing);
    expect(find.textContaining('Best Price'), findsNothing);
  });

  testWidgets(
    'StartupGate does not reopen guest location when an active address exists',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      Widget buildGate(Key gateKey) => ProviderScope(
        overrides: [
          authStateProvider.overrideWith(_GuestWithAddressAuthNotifier.new),
          activeAddressProvider.overrideWith(_SeededAddressNotifier.new),
          homeBannersProvider.overrideWith((ref) async => const []),
          homePharmaciesProvider.overrideWith((ref) async => const []),
          homeProductSectionsProvider.overrideWith((ref) async => const []),
        ],
        child: MaterialApp(home: StartupGate(key: gateKey)),
      );

      await tester.pumpWidget(buildGate(const ValueKey('first-home')));
      await tester.pumpAndSettle();

      expect(find.byType(HomePage), findsOneWidget);
      expect(find.text('Where should we deliver?'), findsNothing);

      // Recreate Home as module navigation does. The persisted address must
      // remain the source of truth instead of widget-local launch state.
      await tester.pumpWidget(buildGate(const ValueKey('returning-home')));
      await tester.pumpAndSettle();

      expect(find.byType(HomePage), findsOneWidget);
      expect(find.text('Where should we deliver?'), findsNothing);
    },
  );

  testWidgets('promotion carousel changes slides with a horizontal swipe', (
    WidgetTester tester,
  ) async {
    final verticalController = ScrollController();
    addTearDown(verticalController.dispose);
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          homeBannersProvider.overrideWith((ref) async => _apiBanners),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              controller: verticalController,
              child: const Column(
                children: [
                  SizedBox(height: 300),
                  PromotionCarousel(),
                  SizedBox(height: 600),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -250),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('promotion-api-banner-image')), findsOneWidget);

    await tester.drag(
      find.byKey(const Key('promotion-page-view')),
      const Offset(-280, 0),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('promotion-dot-1-active')), findsOneWidget);

    await tester.drag(
      find.byKey(const Key('promotion-page-view')),
      const Offset(-280, 0),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('promotion-dot-2-active')), findsOneWidget);

    final verticalOffset = verticalController.offset;
    await tester.drag(
      find.byKey(const Key('promotion-page-view')),
      const Offset(0, -100),
    );
    await tester.pumpAndSettle();
    expect(verticalController.offset, greaterThan(verticalOffset));
  });

  testWidgets('promotion carousel advances automatically and loops', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          homeBannersProvider.overrideWith((ref) async => _apiBanners),
        ],
        child: const MaterialApp(home: Scaffold(body: PromotionCarousel())),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('promotion-dot-0-active')), findsOneWidget);

    await tester.pump(const Duration(seconds: 4));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('promotion-dot-1-active')), findsOneWidget);

    await tester.pump(const Duration(seconds: 4));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('promotion-dot-2-active')), findsOneWidget);

    await tester.pump(const Duration(seconds: 4));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('promotion-dot-0-active')), findsOneWidget);
  });

  testWidgets('promotion carousel waits after a manual drag', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          homeBannersProvider.overrideWith((ref) async => _apiBanners),
        ],
        child: const MaterialApp(home: Scaffold(body: PromotionCarousel())),
      ),
    );

    await tester.pump(const Duration(milliseconds: 3900));
    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(const Key('promotion-page-view'))),
    );
    await gesture.moveBy(const Offset(-40, 0));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const Key('promotion-dot-0-active')), findsOneWidget);

    await gesture.up();
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 3900));
    expect(find.byKey(const Key('promotion-dot-0-active')), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('promotion-dot-1-active')), findsOneWidget);
  });

  testWidgets('promotion carousel supports large accessibility text', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          homeBannersProvider.overrideWith((ref) async => _apiBanners),
        ],
        child: MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(2)),
            child: child!,
          ),
          home: const Scaffold(body: PromotionCarousel()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.drag(
      find.byKey(const Key('promotion-page-view')),
      const Offset(-280, 0),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('promotion-dot-1-active')), findsOneWidget);
  });

  test('truncateAtWordBoundary trims cleanly at word and comma boundaries', () {
    // Example from user request: "111, Main Area, Sadar Upazila, Narayanganj" -> "111, Main Area, Sadar..."
    expect(
      truncateAtWordBoundary(
        '111, Main Area, Sadar Upazila, Narayanganj',
        maxLength: 24,
      ),
      '111, Main Area, Sadar...',
    );

    // Short strings remain untouched
    expect(
      truncateAtWordBoundary('Chasara, Fatullah', maxLength: 24),
      'Chasara, Fatullah',
    );

    // Comma boundary cut
    expect(
      truncateAtWordBoundary(
        'Chasara, Fatullah, Narayanganj, Dhaka',
        maxLength: 20,
      ),
      'Chasara, Fatullah...',
    );
  });

  testWidgets('Skeleton shimmer widgets render smoothly without error', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: Column(
              children: [
                StatusSummarySkeleton(),
                OrderControlsSkeleton(),
                OrderCardSkeleton(),
                PharmacyCardsSkeleton(),
                PopularProductsSkeleton(),
                ProductGridCardSkeleton(),
                AddressCardSkeleton(),
                OrderDetailSkeleton(),
                ProductDetailSkeleton(),
              ],
            ),
          ),
        ),
      ),
    );

    expect(find.byType(StatusSummarySkeleton), findsOneWidget);
    expect(find.byType(OrderControlsSkeleton), findsOneWidget);
    expect(find.byType(OrderCardSkeleton), findsOneWidget);
    expect(find.byType(PharmacyCardsSkeleton), findsOneWidget);
    expect(find.byType(PopularProductsSkeleton), findsOneWidget);
  });
}

class _AuthenticatedAuthNotifier extends AuthNotifier {
  _AuthenticatedAuthNotifier(super.ref) {
    state = const AuthState(
      status: AuthStatus.authenticated,
      user: UserModel(
        id: 'user-1',
        firstName: 'Test',
        lastName: 'User',
        phone: '01700000000',
      ),
    );
  }

  @override
  Future<void> checkAuthStatus() async {}
}

class _GuestWithAddressAuthNotifier extends AuthNotifier {
  _GuestWithAddressAuthNotifier(super.ref) {
    state = const AuthState(status: AuthStatus.guestWithAddress);
  }

  @override
  Future<void> checkAuthStatus() async {}
}

class _SeededPrescriptionNotifier extends PrescriptionNotifier {
  _SeededPrescriptionNotifier(super.ref) {
    state = const PrescriptionState(
      items: [
        PrescriptionRecord(
          id: 'rx-1',
          fileName: 'rx-test.pdf',
          fileUrl: 'rx-test.pdf',
        ),
      ],
    );
  }

  @override
  Future<void> load() async {}
}

class _TrackingPrescriptionNotifier extends PrescriptionNotifier {
  int loadCalls = 0;

  _TrackingPrescriptionNotifier(super.ref);

  @override
  Future<void> load() async {
    loadCalls++;
  }
}

class _SelectedPrescriptionNotifier extends PrescriptionNotifier {
  _SelectedPrescriptionNotifier(super.ref) {
    state = const PrescriptionState(
      items: [
        PrescriptionRecord(
          id: 'rx-selected',
          fileName: 'doctor-prescription.pdf',
          fileUrl: 'doctor-prescription.pdf',
        ),
        PrescriptionRecord(
          id: 'rx-image',
          fileName: 'second-rx.jpg',
          fileUrl: 'https://cdn.mediboy.org/rx/second-rx.jpg',
        ),
      ],
      selectedIds: {'rx-selected'},
      error: 'Prescription upload failed.',
    );
  }

  @override
  Future<void> load() async {}

  @override
  void clearSelection() {}
}

class _SeededAddressNotifier extends ActiveAddressNotifier {
  _SeededAddressNotifier(super.ref) {
    state = const AsyncValue.data(
      AddressModel(
        id: 'address-1',
        fullName: 'Test User',
        contactNumber: '01700000000',
        division: 'Dhaka',
        district: 'Dhaka',
        thana: 'Test Thana',
        area: 'Test Area',
        pickupPoint: 'Test Road',
        zoneId: '5',
      ),
    );
  }

  @override
  Future<void> loadActiveAddress({bool throwOnError = false}) async {}
}

class _SeededCascadeNotifier extends AddressCascadeNotifier {
  _SeededCascadeNotifier(super.ref) {
    state = const AddressCascadeState(
      selectedDivision: 'division-1',
      selectedDistrict: 'district-1',
      selectedThana: 'thana-1',
      selectedArea: 'area-1',
      selectedZoneId: 'zone-1',
      divisions: [LocationItem(id: 'division-1', name: 'Dhaka')],
      districts: [LocationItem(id: 'district-1', name: 'Dhaka City')],
      thanas: [LocationItem(id: 'thana-1', name: 'Dhanmondi')],
      areas: [LocationItem(id: 'area-1', name: 'Road 27')],
    );
  }

  @override
  Future<void> loadDivisions() async {}
}

class _CapturingAddressRepository extends MockAddressRepositoryImpl {
  AddressModel? saved;

  @override
  Future<void> saveAddress(AddressModel address) async {
    saved = address;
  }

  @override
  Future<AddressModel?> getActiveAddress() async => saved;
}

class _SeededCheckoutNotifier extends CheckoutNotifier {
  _SeededCheckoutNotifier(super.ref, CheckoutState initialState) {
    state = initialState;
  }

  @override
  Future<void> initialize(
    AddressModel address,
    List<OrderItemModel> items, {
    String? preferredPharmacyId,
    PharmacyModel? preferredPharmacy,
    bool selfPickup = false,
    String priority = 'standard',
    double? fallbackDeliveryFee,
  }) async {}
}

class _FailingOrderRepository extends MockOrderRepositoryImpl {
  @override
  Future<List<OrderModel>> getOrders({
    OrderStatus? filterStatus,
    String? searchQuery,
  }) async => throw StateError('Order feed unavailable');

  @override
  Future<OrderModel?> getOrderByNumber(String orderNumber) async =>
      throw StateError('Order details unavailable');
}

class _FailOnceOrderRepository extends MockOrderRepositoryImpl {
  int requestCount = 0;

  @override
  Future<List<OrderModel>> getOrders({
    OrderStatus? filterStatus,
    String? searchQuery,
  }) async {
    requestCount += 1;
    if (requestCount == 1) {
      throw StateError('Order feed temporarily unavailable');
    }
    return super.getOrders(
      filterStatus: filterStatus,
      searchQuery: searchQuery,
    );
  }
}

class _PaidOrderRepository extends MockOrderRepositoryImpl {
  @override
  Future<OrderModel?> getOrderByNumber(String orderNumber) async {
    final base = await super.getOrderByNumber('MB1025');
    if (base == null) return null;
    return base.copyWith(
      paidAmount: 20.0,
      payments: const [
        OrderPaymentModel(
          id: '1',
          amount: 20.0,
          method: 'wallet',
          status: 'Paid',
          date: '2026-11-09T11:15:00.000000Z',
        ),
      ],
    );
  }
}

class _RecordingAuthRepository extends MockAuthRepositoryImpl {
  final List<String> sentOtpPhones = [];
  Map<String, String?>? lastRegistered;

  @override
  Future<void> sendRegistrationOtp(String phone) async {
    sentOtpPhones.add(phone);
  }

  @override
  Future<UserModel> register(
    String firstName,
    String lastName,
    String phone,
    String password,
    String otp, {
    String? referralId,
  }) async {
    lastRegistered = {
      'firstName': firstName,
      'lastName': lastName,
      'phone': phone,
      'password': password,
      'otp': otp,
      'referralId': referralId,
    };
    return UserModel(
      id: 'usr_recorded',
      firstName: firstName,
      lastName: lastName,
      phone: phone,
    );
  }
}
