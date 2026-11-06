# Mediboy Live Commerce API Integration Implementation Plan

**Design:** `docs/superpowers/specs/2026-11-06-live-commerce-api-integration-design.md`  
**Goal:** Make authenticated product, address, cart, pharmacy, delivery, checkout-price, and wallet flows authoritative from the live Mediboy API while preserving the current UI and architecture.

## Working Rules

- Preserve unrelated changes in the dirty worktree.
- Make the smallest change that satisfies each task.
- Add or update a failing test before changing production behavior.
- Do not add a mock fallback for authenticated commerce failures.
- Keep guest addresses local until successful post-login synchronization.
- Run the focused tests listed under each task before proceeding.
- Use existing Riverpod providers, `go_router`, design tokens, and modal components.

## Task 1: Permit Live Authenticated API Flows

**Files**

- Modify: `.agents/AGENTS.md`
- Test: `test/frontend_only_provider_test.dart` (rename or rewrite its assertions if its name remains for compatibility)
- Test: `test/api_integration_test.dart`

**Steps**

1. Add failing provider-selection assertions requiring API repositories for authenticated production flows.
2. Update `.agents/AGENTS.md` narrowly: allow live Mediboy API integrations for authenticated production flows; retain local guest-address persistence before login and all existing UI/state/navigation rules.
3. Replace or remove assertions that production must always select mock repositories.
4. Run:

   ```powershell
   flutter test test/frontend_only_provider_test.dart test/api_integration_test.dart
   ```

## Task 2: Complete Admin Cart-Quantity Mapping

**Files**

- Modify: `lib/features/product/data/api_product_repository_impl.dart`
- Verify: `lib/features/product/domain/models/product_model.dart`
- Test: `test/product_detail_api_test.dart`

**Steps**

1. Add a failing mapping test for `cart_quantity_increase` and API cart unit text.
2. Add `cart_quantity_increase` as a supported alias without changing the existing validated increment behavior.
3. Verify exactly 100 actual quantity values for increments 1, 5, and 10.
4. Verify Add to Cart submits the selected value, not the option index.
5. Run:

   ```powershell
   flutter test test/product_detail_api_test.dart test/checkout_rules_test.dart
   ```

## Task 3: Make Address Providers API-Backed for Authenticated Users

**Files**

- Modify: `lib/core/providers/repository_providers.dart`
- Modify: `lib/features/address/data/address_api_service.dart`
- Modify: `lib/features/address/data/api_address_repository_impl.dart`
- Modify: `lib/features/address/presentation/providers/address_provider.dart`
- Modify: `lib/features/auth/presentation/providers/auth_provider.dart`
- Test: `test/api_integration_test.dart`
- Test: `test/address_persistence_test.dart`
- Test: `test/widget_test.dart`

**Steps**

1. Add failing tests proving:
   - authenticated saved addresses use API #24;
   - active address uses API #28;
   - API #27 completes before the active marker changes;
   - guest data remains local on synchronization failure and clears only after success.
2. Wire `addressRepositoryProvider` to `ApiAddressRepositoryImpl`. The repository already branches on token presence, preserving local guest behavior.
3. Add explicit mutation/loading/error state to address management so a failed authenticated request preserves the last confirmed state.
4. Add retry methods for saved list, active address, set-active, guest synchronization, and delete operations.
5. After login/registration, synchronize the guest address and then reload APIs #24 and #28. Surface synchronization failure without discarding the local guest address.
6. Ensure address changes invalidate zone-dependent pharmacy/product state only after server confirmation.
7. Run:

   ```powershell
   flutter test test/api_integration_test.dart test/address_persistence_test.dart test/widget_test.dart
   ```

## Task 4: Wire the Authenticated Cart to Live APIs

**Files**

- Modify: `lib/features/cart/data/commerce_api_service.dart`
- Modify: `lib/features/cart/presentation/providers/cart_provider.dart`
- Modify: `lib/core/providers/repository_providers.dart`
- Modify mapping helpers as needed in the existing product/cart models
- Test: `test/api_integration_test.dart`
- Test: `test/checkout_rules_test.dart`

**Steps**

1. Add failing tests for cart refresh, add, update, increment, remove, server-error preservation, and cart response mapping.
2. Inject `CommerceApiService` into `CartNotifier` through the existing provider.
3. Implement `refresh()` from `GET /carts` and map cart IDs, products, quantities, and server prices.
4. Make mutations call their documented endpoints. Commit local state only after success or refresh from the server response.
5. Preserve the last confirmed cart on failure and expose a retryable `errorMessage`.
6. Invalidate `cartCheckoutDraftProvider` after every confirmed cart change.
7. Add `uniqueItemCount` based on distinct product IDs; retain quantity-based calculations for MRP and payloads.
8. Run:

   ```powershell
   flutter test test/api_integration_test.dart test/checkout_rules_test.dart
   ```

## Task 5: Update Cart Interactions Without Redesign

**Files**

- Modify: `lib/features/cart/presentation/cart_page.dart`
- Modify: `lib/core/widgets/bottom_nav/mediboy_bottom_nav.dart` only if its API needs a naming clarification
- Modify all current cart-badge callers identified by `rg "totalItemCount" lib`
- Test: `test/widget_test.dart`
- Test: `test/core/widgets/mediboy_bottom_nav_test.dart`

**Steps**

1. Add failing widget tests proving:
   - badges and the Shopping Cart header show distinct products;
   - Add More navigates to `/product/:id` without mutating the cart;
   - removal does not occur before confirmation;
   - confirmed removal calls the notifier and failed removal remains visible.
2. Replace badge/header inputs with `uniqueItemCount`.
3. Route Add More using `context.pushNamed(RouteNames.productDetail, pathParameters: {'id': productId})`.
4. Use `AppModalSheet` for Cancel/Delete confirmation before cart removal.
5. Show existing loading/error UI with Retry for failed cart operations.
6. Run:

   ```powershell
   flutter test test/widget_test.dart test/core/widgets/mediboy_bottom_nav_test.dart
   ```

## Task 6: Add Address Deletion Confirmation and Retry UI

**Files**

- Modify: `lib/features/address/presentation/delivery_addresses_sheet.dart`
- Modify: `lib/core/widgets/address_card.dart` only if action disabling is required
- Test: `test/widget_test.dart`

**Steps**

1. Add failing widget tests for Cancel, confirmed Delete, set-active loading, API failure, and Retry.
2. Add an `AppModalSheet` confirmation with Cancel and destructive Delete.
3. Disable edit/delete/select actions for the affected address while a mutation runs.
4. Render clear saved-address and active-address error states with Retry.
5. Do not mark an address active until API #27 and the subsequent #24/#28 reload succeed.
6. Run:

   ```powershell
   flutter test test/widget_test.dart
   ```

## Task 7: Model and Load API #36 Pharmacy Offers

**Files**

- Modify: `lib/features/cart/data/commerce_api_service.dart`
- Modify: `lib/features/cart/presentation/providers/checkout_provider.dart`
- Modify: `lib/features/cart/presentation/cart_page.dart`
- Modify: `lib/features/pharmacy/domain/models/pharmacy_model.dart` or add a checkout-specific offer model beside `checkout_provider.dart`
- Test: `test/api_integration_test.dart`
- Test: `test/widget_test.dart`

**Steps**

1. Add failing tests for the API #36 request payload containing location pharmacy IDs, pickup type, and every product/actual quantity.
2. Add response fixtures for envelopes and supported field aliases. Require pharmacy ID, pickup zone, and finite non-negative offer total.
3. During the cart pharmacy-picker load:
   - fetch location service pharmacies for the active address;
   - pass their IDs and cart inputs to API #36;
   - expose loading, error, Retry, and empty states.
4. Store the selected API pharmacy offer in `CartCheckoutDraft`.
5. Display the offer total on each card and remove the redundant arrow icon.
6. Reject incomplete entries instead of using a local subtotal or mock zone.
7. Run:

   ```powershell
   flutter test test/api_integration_test.dart test/widget_test.dart
   ```

## Task 8: Replace Local Delivery Fees with API #37 Quotes

**Files**

- Modify: `lib/features/cart/presentation/providers/checkout_provider.dart`
- Modify: `lib/features/cart/presentation/cart_page.dart`
- Modify: `lib/features/cart/presentation/checkout_page.dart`
- Test: `test/api_integration_test.dart`
- Test: `test/checkout_rules_test.dart`
- Test: `test/widget_test.dart`

**Steps**

1. Add failing tests for #37 payloads, required quote fields, stale response rejection, and unavailable Instant Delivery.
2. Replace the local `30/60` calculation with `CommerceApiService.deliveryFee`.
3. Parse estimate ID, fee, zones, availability, priority/type, ETA, and server display text into typed quote/option models.
4. Keep Standard and Instant visible. Disable Instant when no available API quote exists.
5. Invalidate quotes on cart, address, pharmacy, pickup type, or priority changes.
6. Self Pickup uses a zero fee by rule and only Online Payment; Home Delivery uses the selected live quote and supports COD/Online.
7. Block checkout on quote error and expose Retry.
8. Run:

   ```powershell
   flutter test test/api_integration_test.dart test/checkout_rules_test.dart test/widget_test.dart
   ```

## Task 9: Integrate API #39 Wallet Rules and Live Totals

**Files**

- Modify: `lib/features/cart/presentation/providers/checkout_provider.dart`
- Modify: `lib/features/cart/presentation/checkout_page.dart`
- Modify: `lib/features/auth/data/account_api_service.dart` only if wallet parsing needs compatible aliases
- Test: `test/api_integration_test.dart`
- Test: `test/checkout_rules_test.dart`
- Test: `test/widget_test.dart`

**Steps**

1. Add failing tests for current balance, rule envelopes/aliases, malformed rules, minimum-order, minimum-use, maximum-use, balance cap, gross-total cap, and real-time due amount.
2. Add a typed `WalletRules` model with validated finite non-negative fields and coherent bounds.
3. Load wallet balance and API #39 during checkout initialization. A failed/invalid response blocks wallet-dependent checkout and provides Retry.
4. Enable the existing wallet control, listen to controller changes, and validate inline.
5. Calculate:
   - MRP total from cart MRP;
   - pharmacy offer total from API #36;
   - savings as non-negative MRP minus offer;
   - gross as offer plus live delivery;
   - due as non-negative gross minus valid wallet amount.
6. Rename the label to `Items Total (MRP)`, show `Pharmacy Offer Total`, and add the `Save ৳XX` badge using existing tokens.
7. Disable Place Order for invalid wallet input or stale/missing required server state.
8. Run:

   ```powershell
   flutter test test/api_integration_test.dart test/checkout_rules_test.dart test/widget_test.dart
   ```

## Task 10: Place Orders Through the Live API

**Files**

- Modify: `lib/features/cart/presentation/providers/checkout_provider.dart`
- Modify: `lib/features/orders/data/api_order_repository_impl.dart`
- Modify: `lib/core/providers/repository_providers.dart`
- Test: `test/api_integration_test.dart`
- Test: `test/checkout_rules_test.dart`

**Steps**

1. Add a failing end-to-end provider test for the complete place-order payload.
2. Wire `orderRepositoryProvider` to `ApiOrderRepositoryImpl` for authenticated production flows.
3. Have checkout place the order through `CommerceApiService.placeOrder` using the live pharmacy, estimate ID, zones, actual quantities, payment method, wallet amount, and prescriptions.
4. On success, refresh the server cart and orders. Do not clear confirmed cart state on a failed order.
5. Preserve safe server error messages and allow retry without duplicating an already confirmed order request.
6. Run:

   ```powershell
   flutter test test/api_integration_test.dart test/checkout_rules_test.dart
   ```

## Task 11: Final Integration and Regression Verification

**Files**

- Update only tests or implementation directly required by failures caused by Tasks 1–10.

**Steps**

1. Search for remaining mock/local authenticated commerce paths:

   ```powershell
   rg -n "MockAddressRepositoryImpl|MockPharmacyRepositoryImpl|MockOrderRepositoryImpl|mock-pick-zone|local-|Wallet payment is unavailable|priority == 'express'" lib
   ```

2. Search for old quantity-based badge usage and old checkout labels:

   ```powershell
   rg -n "cartBadge:.*totalItemCount|Shopping Cart.*totalItemCount|label: 'Items Total'" lib
   ```

3. Format changed Dart files:

   ```powershell
   dart format lib test
   ```

4. Run static analysis:

   ```powershell
   flutter analyze
   ```

5. Run the complete test suite:

   ```powershell
   flutter test
   ```

6. Perform a final read-only code review against the approved design, fixing every Critical or Important issue before handoff.

## Completion Criteria

- Every approved endpoint is reached through existing service/repository boundaries.
- Authenticated API failures are visible, retryable, and never replaced with mock commerce data.
- Distinct-item counts, product navigation, confirmations, pharmacy offers, delivery quotes, wallet limits, totals, and payment restrictions match the approved design.
- No unrelated UI, backend contract, database schema, dependency, or architecture changes are included.
- `flutter analyze` succeeds and the complete test suite passes, aside from explicitly documented pre-existing skips.
