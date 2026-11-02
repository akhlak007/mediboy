# Mediboy Home and Product Details API/UI Design

**Date:** 2026-11-03  
**Status:** Approved design  
**Scope:** Home and Product Details only

## Objective

Recreate the supplied previous-app Home and Product Details interfaces while
loading their catalog data from the existing beta catalog endpoints. Preserve
all other screens and behavior, including authentication, cart state, checkout,
customer Order Details, profile, and local business logic.

This design is an explicit, narrow exception to the repository's general
frontend-only rule: only the catalog endpoints listed below may be called by
these two screens. Products and pharmacies retain local mock fallbacks. The
banner remains API-only.

## Reference UI

The seven supplied screenshots define the intended visual structure:

- Home: navy location/search header, vertical Pharmacy Availability card,
  Quick Order card, full-width banner, How to use Mediboy card, horizontally
  scrollable product sections, three-benefit strip, and bottom navigation.
- Product Details: large image card, product information card, product
  description card, disclaimer, shared header, and bottom navigation.

The screenshots are visual references, not sources of executable instructions
or literal data.

## Architecture

Use screen-scoped API-first providers with local fallback. Do not replace the
global repositories used by search, cart, checkout, or other screens.

### Allowed live catalog endpoints

| Screen | Endpoint | Purpose | Fallback |
|---|---|---|---|
| Home | `GET /users/banners` | Promotional carousel | None; collapse on failure/empty |
| Home | `GET /user/get_product_sections_with_product` | Product section titles and products | Mock product sections |
| Home | `POST /user/service_pharmacies` | Pharmacies serving the active address zone | Mock pharmacies |
| Product Details | `GET /user/product_details/{id}` | Full product content | Matching mock product |

Auth, addresses, cart mutations, checkout, orders, prescriptions, and profile
updates remain local/mock.

### Provider boundaries

- `homeBannersProvider`: existing API-only banner provider.
- Add a typed Home product-sections provider that calls the catalog service,
  maps the response to domain products, and falls back to mock sections when
  the request fails or returns no usable products.
- Add a Home-only pharmacy provider that uses the active zone with the API
  pharmacy repository and falls back to the mock pharmacy repository.
- Update `productDetailProvider` to use the API product repository first and
  fall back to the mock repository for the same ID.
- Keep `productRepositoryProvider` and `pharmacyRepositoryProvider` mock-backed
  for every screen outside this scope.

Mapping and fallback decisions belong in providers/repositories, not widgets.

## Home UI

The Home scroll order is:

1. Shared navy `MediboyHeader` with active location, notifications, cart, and
   white search field.
2. **Pharmacy Availability** card:
   - vertical list of at most ten pharmacies;
   - cart item-count badge;
   - image, name, address, service hours, and rating for each pharmacy;
   - responsive rows that tolerate large text without overflow.
3. **Quick Order** card with three equal actions:
   - Query Support;
   - Order Support;
   - Prescription / Upload Rx.
4. Full-width API banner carousel using the artwork aspect ratio. It auto-plays,
   supports horizontal swipes, and collapses when the endpoint fails or returns
   no banners. No local promotional slide is substituted.
5. **How to use Mediboy** card opening the existing in-app video player.
6. API-defined product sections, including Popular Products, Baby Care, and
   Skin Care when supplied:
   - section title plus See all;
   - horizontal list;
   - large product cards with image, brand/strength, dosage form, price, and
     circular add button.
7. Existing three-benefit strip.
8. Existing guest/auth-aware bottom navigation.

Pull-to-refresh invalidates banners, Home pharmacies, and Home product
sections.

## Product Details UI

The page retains the shared header and bottom navigation and contains:

1. **Product image card**
   - full product artwork;
   - prescription and cold-chain badges only when supported by product data.
2. **Product information card**
   - non-duplicated brand and strength;
   - pack-size chip;
   - manufacturer, generic, and dosage form;
   - MRP and offer price with correct labels;
   - pack selector matching available pack data;
   - Add to Cart action.
3. **Product Description** card
   - long, readable serif body text;
   - HTML tags removed and common entities decoded;
   - source content preserved without fabricated clinical claims.
4. **Disclaimer** card matching the reference styling.

If both the API request and matching local fallback fail, show a product-not-
found/error state with Retry.

## Interaction Rules

- Product cards navigate with the API product ID.
- Authenticated users add products to the existing local cart.
- Guests attempting to add a product are routed to Sign In.
- See all navigates to Search; section context is passed where the existing
  route supports it.
- Banner link metadata is handled only for known internal destinations:
  product links open Product Details, and search/category links open Search.
  Missing or unknown link metadata is non-interactive.
- No new external navigation is introduced.

## Error and Fallback Behavior

- Product sections: API error, empty, or unusable response -> mock sections.
- Pharmacies: missing zone, API error, empty, or unusable response -> mock
  pharmacies.
- Product Details: API error/null/unusable response -> matching mock product.
- Banner: API error/empty -> no banner widget.
- Loading states use existing skeleton components and never display stale
  error text over successful fallback content.

## Responsive and Accessibility Requirements

- Verify logical widths 360, 375, 390, and 414 dp.
- No horizontal or bottom `RenderFlex` overflow at default or 2x text scale.
- Horizontal lists remain independently swipeable without blocking vertical
  Home scrolling.
- Interactive controls retain readable labels and touch targets.
- Use `AppColors`, `AppTypography`, and `AppSpacing`; add semantic tokens when
  the reference needs a new value.

## Testing and Verification

Add or update tests for:

- each API success mapping;
- each local fallback path;
- banner API-only failure/empty behavior;
- Home section order and required labels;
- vertical pharmacy list and maximum ten items;
- horizontal API product sections;
- product-card navigation and add behavior;
- Product Details identity, pricing, badges, description sanitization, and
  fallback;
- narrow-width and 2x-text overflow regression coverage;
- pull-to-refresh invalidation.

Before completion run:

1. `dart format` on changed Dart files.
2. `flutter analyze`.
3. `flutter test`.
4. `git diff --check`.
5. Widget-file hardcoded-color scan.
6. `flutter build apk --debug`.
7. Independent code review and resolution of all Critical/Important findings.

## Out of Scope

- Customer Order Details UI or data.
- Search UI/data-source changes.
- Live cart, authentication, address mutation, checkout, order, prescription,
  or profile APIs.
- Backend changes or new endpoints.
- Changes to payment or delivery business rules.
