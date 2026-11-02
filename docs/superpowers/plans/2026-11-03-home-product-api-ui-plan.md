# Mediboy Home and Product Details API/UI Implementation Plan

**Design:** `docs/superpowers/specs/2026-11-03-home-product-api-ui-design.md`

## Goal

Match the supplied previous-app Home and Product Details screenshots while
using the approved catalog endpoints with screen-scoped local fallback. Keep
all other screens, repositories, and business logic unchanged.

## Constraints

- Preserve unrelated dirty-worktree changes.
- Only Home and Product Details may use the approved catalog endpoints.
- Banner remains API-only; product sections, pharmacies, and product details
  fall back to existing mocks.
- Implement test-first and use Riverpod, named `go_router`, design tokens, and
  existing local cart/auth behavior.

## Task 1: Add Typed Catalog Mapping and Fallback Providers

**Files:**

- Modify: `lib/features/product/data/api_product_repository_impl.dart`
- Modify: `lib/core/providers/repository_providers.dart`
- Modify: `lib/features/home/presentation/home_page.dart`
- Modify: `lib/features/product/presentation/product_detail_page.dart`
- Create: `test/home_catalog_provider_test.dart`
- Create: `test/product_detail_provider_test.dart`

**Steps:**

1. Add failing tests for API product-section mapping, pharmacy API success,
   product-details success, empty/error fallback, and banner no-fallback.
2. Expose reusable product JSON mapping and typed product-section results from
   the API repository without changing the global repository interface.
3. Add screen-scoped API and mock repository providers.
4. Add Home product-section and Home pharmacy providers with API-first local
   fallback.
5. Update Product Details provider to use API-first matching mock fallback.
6. Run both focused provider tests.

## Task 2: Rebuild Home Structure from the Screenshots

**Files:**

- Modify: `lib/features/home/presentation/home_page.dart`
- Modify: `lib/core/widgets/loading_skeleton.dart`
- Modify: `lib/core/theme/app_colors.dart` only if a semantic token is missing
- Create: `test/home_previous_ui_test.dart`

**Steps:**

1. Add failing tests for exact section order: Pharmacy Availability, Quick
   Order, API banner, How to use Mediboy, product sections, benefits.
2. Restore the screenshot-style vertical pharmacy card with cart item badge
   and at most ten entries.
3. Restore the three-action Quick Order card.
4. Retain the existing API-only banner carousel and in-app video player.
5. Render typed API product sections dynamically with screenshot-style
   horizontal cards and See all actions.
6. Update skeletons to match the restored geometry.
7. Run the focused Home test.

## Task 3: Complete Home Interactions and Refresh

**Files:**

- Modify: `lib/features/home/presentation/home_page.dart`
- Modify: `lib/app/router/app_router.dart` only if section context requires it
- Modify: `test/home_previous_ui_test.dart`

**Steps:**

1. Test product-card navigation with API IDs, authenticated local add-to-cart,
   guest sign-in gating, See all, banner link metadata, and pull-to-refresh.
2. Wire known internal banner destinations and ignore unsupported link types.
3. Invalidate all three Home API-backed providers on refresh.
4. Preserve vertical scrolling when users horizontally swipe product rows.
5. Re-run the focused test.

## Task 4: Rebuild Product Details from the Screenshots

**Files:**

- Modify: `lib/features/product/presentation/product_detail_page.dart`
- Modify: `lib/core/widgets/loading_skeleton.dart`
- Create: `test/product_detail_previous_ui_test.dart`

**Steps:**

1. Add failing tests for image card, conditional badges, non-duplicated brand
   and strength, pack chip, manufacturer, generic, form, correct prices, pack
   selector, Add to Cart, description card, and disclaimer.
2. Recompose the page into focused image, information, description, and
   disclaimer widgets matching the screenshots.
3. Keep shared header, bottom navigation, guest sign-in gating, and local cart
   behavior.
4. Show Retry when API and matching mock fallback both fail.
5. Run the focused Product Details test.

## Task 5: Sanitize API Description Content

**Files:**

- Modify: `lib/features/product/data/api_product_repository_impl.dart`
- Modify: `lib/core/utils/text_utils.dart` if a shared decoder is appropriate
- Modify: `test/product_detail_provider_test.dart`
- Modify: `test/product_detail_previous_ui_test.dart`

**Steps:**

1. Add tests for HTML tag removal and decoding of common entities including
   `&gt;`, `&lt;`, `&amp;`, `&nbsp;`, and numeric entities.
2. Implement deterministic sanitization without fabricating content.
3. Verify long serif descriptions render without overflow or truncation.
4. Run the focused mapping and widget tests.

## Task 6: Responsive and Accessibility Verification

**Files:**

- Modify: focused widget tests as needed

**Steps:**

1. Pump Home and Product Details at 360, 375, 390, and 414 logical pixels.
2. Repeat critical layouts at 2x text scale.
3. Assert no Flutter exceptions or `RenderFlex` overflow.
4. Verify vertical pharmacy rows and horizontal product cards remain usable.
5. Scan changed widget files for hardcoded colors and inline font sizes.

## Task 7: Integration, Review, and Build

**Steps:**

1. Run `dart format` on changed Dart files.
2. Run all new focused tests.
3. Run `flutter analyze`.
4. Run the complete `flutter test` suite.
5. Run `git diff --check`.
6. Run the widget hardcoded-color scan.
7. Run `flutter build apk --debug`.
8. Request independent code review and resolve all Critical/Important issues.
9. Confirm the final diff changes no out-of-scope screen or global repository
   behavior.

## Completion Criteria

- Home and Product Details match the supplied screenshot hierarchy and visual
  proportions.
- Approved catalog APIs populate both screens.
- Product/pharmacy/detail fallback behavior is covered by tests.
- Banner never substitutes local promotional content.
- Cart/auth interactions remain local and unchanged.
- Analysis, full tests, diff checks, responsive tests, review, and APK build
  pass.
