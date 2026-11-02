# Mediboy Beta Web Parity Frontend Implementation Plan

**Design:** `docs/superpowers/specs/2026-11-02-beta-web-parity-frontend-design.md`

## Goal

Implement mobile-adapted UI and information parity with `beta.mediboy.org`
across Home, Search, Product Details, Authentication, Cart, Checkout, Orders,
and Order Details while keeping every flow frontend-only and locally simulated.

## Working Constraints

- Preserve all unrelated uncommitted work. Inspect the diff before editing any
  file already modified in the worktree.
- `.agents/AGENTS.md` overrides the beta website and older design documents.
- Keep repository providers on mock/local implementations. Do not connect any
  API service, token store, or network client to an implemented screen.
- Use Riverpod, named `go_router` navigation, design tokens, SVG/native icons,
  and reusable focused widgets.
- Implement each task test-first. Run the focused test before and after its
  implementation, then run the accumulated relevant suite.

## Task 1: Establish a Frontend-Only Baseline

**Files:**

- Modify: `lib/core/providers/repository_providers.dart`
- Modify: `lib/main.dart`
- Modify: `lib/features/prescriptions/presentation/providers/prescription_provider.dart`
- Create: `test/frontend_only_provider_test.dart`

**Steps:**

1. Add provider tests proving the default auth, address, product, pharmacy,
   order, and prescription flows resolve to mock/local implementations.
2. Run `flutter test test/frontend_only_provider_test.dart` and confirm the
   current live-service wiring is exposed by failures where applicable.
3. Make the default provider graph unconditionally frontend-only. Retain
   unrelated API source files in the dirty worktree, but do not import or
   instantiate them from the default application graph.
4. Replace the prescription notifier's service dependency with local mock
   persistence and in-memory file metadata. Upload, select, and delete remain
   simulated operations.
5. Re-run the focused test and `flutter analyze` on the changed files.

## Task 2: Extend the Token System and Shared Web-Parity Components

**Files:**

- Modify: `design.md`
- Modify: `lib/core/theme/app_colors.dart`
- Modify: `lib/core/theme/app_spacing.dart`
- Modify: `lib/core/theme/app_typography.dart`
- Modify: `lib/core/widgets/empty_state.dart`
- Modify: `lib/core/widgets/product_card.dart`
- Modify: `lib/core/widgets/pharmacy_card.dart`
- Create: `lib/core/widgets/product_identity_row.dart`
- Create: `lib/core/widgets/info_banner.dart`
- Create: `lib/core/widgets/price_breakdown_card.dart`
- Create: `lib/core/widgets/auth_required_state.dart`
- Create: `test/web_parity_components_test.dart`

**Steps:**

1. Add widget tests for token-based product rows, information banners, price
   breakdowns, authentication prompts, touch targets, and overflow behavior at
   375 logical pixels.
2. Run `flutter test test/web_parity_components_test.dart` to capture failures.
3. Add only the missing semantic tokens needed by the beta-inspired surfaces,
   including support-card tints and guest-indicator color.
4. Implement the shared components with data passed through constructors and
   callbacks; they must not read repositories or navigate internally.
5. Update `ProductCard` and `PharmacyCard` to compose the shared primitives.
6. Re-run the focused test and scan widget files for hardcoded colors and font
   sizes.

## Task 3: Normalize Product and Pharmacy Domain Data

**Files:**

- Modify: `lib/features/product/domain/models/product_model.dart`
- Modify: `lib/features/product/data/mock_product_repository_impl.dart`
- Modify: `lib/features/pharmacy/domain/models/pharmacy_model.dart`
- Modify: `lib/features/pharmacy/data/mock_pharmacy_repository_impl.dart`
- Modify: `lib/core/utils/text_utils.dart`
- Create: `test/catalog_formatting_test.dart`

**Steps:**

1. Add tests for normalized display names such as `Sergel 20 mg Capsule`, pack
   sizes, manufacturer lines, prescription state, and pharmacy-specific offer
   availability.
2. Add explicit model fields for brand, strength, dosage form, pack size,
   generic name, manufacturer, image, MRP, offer price, description sections,
   and cold-chain status while preserving compatibility accessors used by
   existing screens.
3. Expand mock catalog and pharmacy fixtures with realistic beta-site-shaped
   data and deterministic zone/offer/delivery-fee values.
4. Centralize product title and unit formatting in domain/model helpers rather
   than duplicating string concatenation in widgets.
5. Run `flutter test test/catalog_formatting_test.dart`.

## Task 4: Enforce the Guest Location and Authenticated Address Rules

**Files:**

- Modify: `lib/features/address/presentation/guest_location_dialog.dart`
- Modify: `lib/features/address/presentation/startup_gate.dart`
- Modify: `lib/features/address/presentation/providers/address_provider.dart`
- Modify: `lib/features/address/data/mock_address_repository_impl.dart`
- Modify: `lib/features/address/presentation/delivery_addresses_sheet.dart`
- Modify: `lib/features/address/presentation/add_address_sheet.dart`
- Create: `test/guest_location_flow_test.dart`
- Create: `test/authenticated_address_flow_test.dart`

**Steps:**

1. Add widget/provider tests proving the guest dialog is blurred,
   non-dismissible, has exactly the five required fields, contains no Name or
   Contact field, and disables Save until valid.
2. Add tests for local persistence, provider refresh after save, active-address
   switching, profile prefill, and the three-address maximum.
3. Remove guest-only identity/extra-info controls and ensure back, barrier tap,
   and escape cannot dismiss the overlay.
4. Keep authenticated address management separate and profile-aware.
5. Run both focused test files plus existing address persistence tests.

## Task 5: Centralize Account-Aware Navigation and Bottom Navigation

**Files:**

- Modify: `lib/app/router/route_names.dart`
- Modify: `lib/app/router/app_router.dart`
- Modify: `lib/core/widgets/bottom_nav/mediboy_bottom_nav.dart`
- Create: `lib/core/navigation/account_navigation.dart`
- Modify: screens that currently duplicate `_navigate` helpers
- Create: `test/account_navigation_test.dart`
- Create: `test/bottom_navigation_state_test.dart`

**Steps:**

1. Add tests for guest Cart, Orders, Profile, Product Details sign-in, and
   authenticated Profile destinations.
2. Add bottom-navigation tests for the white surface, active/inactive states,
   guest outline icon, `Sign In` label, red dot, and authenticated filled icon.
3. Implement one account-aware navigation helper and replace duplicated route
   arrays in Home, Cart, Orders, Offers, Product Details, and Profile.
4. Ensure all page navigation uses named `go_router` methods.
5. Run the two focused tests.

## Task 6: Recompose Home from the Beta Information Hierarchy

**Files:**

- Modify: `lib/features/home/presentation/home_page.dart`
- Modify: `lib/core/widgets/app_bar/mediboy_header.dart`
- Modify: `lib/core/widgets/loading_skeleton.dart`
- Verify: `assets/images/mascot.png`
- Verify: `assets/icons/prescription.svg`
- Verify: support SVG assets in `assets/icons/`
- Create: `test/home_web_parity_test.dart`

**Steps:**

1. Add tests for header/search appearance, promotional content, cart/pharmacy
   summary, exactly three support actions, the inline video dialog, horizontal
   pharmacy/product lists, and exactly three value propositions.
2. Recompose Home into small private widgets following the approved mobile
   order. Keep provider reads in the page layer.
3. Use the mascot for the How to Order card and keep playback inside the app.
4. Make pharmacy and product sections swipeable with target card sizes and
   responsive semantics.
5. Update loading skeletons to match the new geometry.
6. Run `flutter test test/home_web_parity_test.dart`.

## Task 7: Align Search Suggestions, Results, and Product Details

**Files:**

- Modify: `lib/core/widgets/search/search_suggestion_bar.dart`
- Modify: `lib/features/search/presentation/search_page.dart`
- Modify: `lib/features/product/presentation/product_detail_page.dart`
- Modify: `lib/core/widgets/loading_skeleton.dart`
- Modify: `test/search_suggestion_bar_test.dart`
- Create: `test/product_detail_web_parity_test.dart`

**Steps:**

1. Update suggestion tests to require thumbnail, brand/strength, dosage form,
   and manufacturer, and to reject price text.
2. Add Product Details tests for the gallery, pack and prescription badges,
   manufacturer, generic, form, MRP, package selector, description sections,
   and guest sign-in route.
3. Implement a debounced beta-style suggestion overlay using
   `ProductIdentityRow`.
4. Update Search results to use normalized product cards and preserve the query
   across loading, empty, and retry states.
5. Recompose Product Details into focused responsive sections and use the
   shared account-aware navigation helper.
6. Run both focused test files.

## Task 8: Align Login, Registration, and Reset Password

**Files:**

- Modify: `lib/features/auth/presentation/login_page.dart`
- Modify: `lib/features/auth/presentation/register_page.dart`
- Modify: `lib/features/auth/presentation/reset_password_page.dart`
- Modify: `lib/features/auth/presentation/providers/auth_provider.dart`
- Modify: `lib/features/auth/data/mock_auth_repository_impl.dart`
- Create: `test/auth_web_parity_test.dart`

**Steps:**

1. Add tests for required fields, password visibility, inline error messages,
   account cross-links, and successful named-route navigation to Home.
2. Apply the website-inspired navy identity header and clean white form layout
   using existing app form/button components.
3. Keep all credentials and tokens local and simulated; do not log passwords.
4. Run `flutter test test/auth_web_parity_test.dart`.

## Task 9: Build the Dedicated Cart and Local Pharmacy-Matching Flow

**Files:**

- Modify: `lib/features/cart/presentation/cart_page.dart`
- Modify: `lib/features/cart/presentation/providers/cart_provider.dart`
- Create: `lib/features/cart/domain/models/cart_pricing.dart`
- Create: `lib/features/cart/presentation/widgets/pharmacy_selection_sheet.dart`
- Create: `test/cart_web_parity_test.dart`
- Create: `test/cart_pricing_test.dart`

**Steps:**

1. Add guest-gating and dedicated full-screen layout tests, including the
   required pharmacy message and the absence of a page search bar.
2. Add provider tests for quantity changes, item availability, pharmacy offer
   prices, zone delivery fee, MRP Total, Offer Total, and Grand Total.
3. Extract a pure `CartPricing` calculation model used by both Cart and
   Checkout.
4. Implement mock pharmacy selection and update pricing atomically when the
   selected pharmacy changes.
5. Make the continue action depend on a non-empty valid cart and selected
   fulfilling pharmacy.
6. Run both focused test files.

## Task 10: Implement Checkout Delivery, Payment, and Prescription Rules

**Files:**

- Modify: `lib/features/cart/presentation/checkout_page.dart`
- Modify: `lib/features/cart/presentation/providers/checkout_provider.dart`
- Modify: `lib/features/prescriptions/presentation/providers/prescription_provider.dart`
- Modify: `lib/features/prescriptions/presentation/prescriptions_page.dart`
- Create: `test/checkout_rules_test.dart`
- Create: `test/prescription_selection_test.dart`

**Steps:**

1. Add provider/widget tests proving Home Delivery permits COD and online
   payment while Self Pickup permits online payment only.
2. Add tests proving a newly uploaded local prescription is immediately active
   and required prescription products block placement without one.
3. Recompose Checkout into address, pharmacy, items, delivery, prescription,
   payment, and summary sections using shared components.
4. Correct incompatible payment state immediately when delivery method changes.
5. Create a local order on simulated success and clear the cart only after the
   repository operation completes.
6. Run both focused test files.

## Task 11: Complete Orders, Order Details, and Prepaid Logic

**Files:**

- Modify: `lib/features/orders/domain/models/order_model.dart`
- Modify: `lib/features/orders/domain/repositories/order_repository.dart`
- Modify: `lib/features/orders/data/mock_order_repository_impl.dart`
- Modify: `lib/features/orders/presentation/my_orders_page.dart`
- Modify: `lib/features/orders/presentation/order_detail_page.dart`
- Modify: `lib/core/widgets/order_card.dart`
- Modify: `lib/core/widgets/status_pill.dart`
- Modify: `lib/core/widgets/status_stepper.dart`
- Create: `test/order_details_web_parity_test.dart`
- Create: `test/order_prepaid_test.dart`

**Steps:**

1. Add tests for guest gating, order cards, retryable detail errors, pharmacy
   information, delivery code, item rows, and the full price breakdown.
2. Add model/repository tests for `requiredPrepaid`, prepaid balance, cold-chain
   orders, and simulated payment completion.
3. Normalize Cash on Delivery presentation to `COD` across cards, pills, and
   details while maintaining model compatibility where needed.
4. Recompose Order Details and show `Complete Payment Now` only while an
   outstanding prepaid requirement exists.
5. Simulate payment locally, refresh the detail provider, and verify the action
   disappears.
6. Run both focused test files.

## Task 12: Integration, Accessibility, and Visual Verification

**Files:**

- Modify: focused test files as needed
- Modify: `test/widget_test.dart` only for obsolete expectations that overlap
  the approved redesign

**Steps:**

1. Run `dart format lib test`.
2. Run all focused tests added above.
3. Run the complete `flutter test` suite.
4. Run `flutter analyze` and resolve diagnostics introduced by this work.
5. Run `git diff --check`.
6. Run `flutter build apk --debug`.
7. Launch the app with mock/local state and manually verify guest and
   authenticated flows at 375, 390, and 414 logical pixels.
8. Complete every checkbox in `.agents/AGENTS.md`, including non-dismissible
   guest location, three-action Home layout, horizontal content lists,
   guest/authenticated bottom navigation, and absence of live API calls.
9. Review the final diff to confirm unrelated pre-existing changes were not
   reverted, reformatted, or accidentally committed.

## Completion Criteria

- Every screen in the approved design uses the beta website as its information
  and visual reference while remaining mobile-native.
- All business behavior is mock/local and deterministic.
- Guest and authenticated states are visually and behaviorally distinct.
- Cart, checkout, payment, prescription, and prepaid rules are covered by
  automated tests.
- Formatting, analysis, tests, diff checks, build, and the repository checklist
  pass, or any clearly pre-existing failure is documented with evidence.
