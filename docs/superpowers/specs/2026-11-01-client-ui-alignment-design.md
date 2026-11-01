# Mediboy Client UI Alignment Design

**Date:** 2026-11-01  
**Status:** Approved in chat; pending written-spec review

## Objective

Align the Flutter app with the client's latest beta-site requirements without
changing the application's main concept, navigation model, API behavior, or
cart business logic.

The beta reference inspected at `https://beta.mediboy.org` confirms that guest
address capture includes optional name and contact fields, required cascading
location fields and pickup point, and optional delivery information. It also
uses a password visibility control on login.

These latest client requirements explicitly override the older repository rule
that prohibited name and contact fields in the guest address modal. All other
repository design, state-management, navigation, and styling rules remain in
effect.

## Scope

### 1. Full-Page Cart

- Remove the cart body's centered `maxWidth: 600` card presentation and outer
  floating-card margin.
- Present Cart as a normal full-page screen, consistent with the Offers and
  Orders pages.
- Preserve the existing app bar/header behavior, cart item cards, delivery
  type controls, total calculation, checkout action, bottom navigation, API
  calls, loading/error state, and empty-cart behavior.
- On wide screens, content may use normal responsive page padding but must not
  revert to a narrow modal/card concept.
- The cart must show only real server items when live API mode is enabled;
  mock fallback items remain limited to mock/test mode.

### 2. Password Visibility

- Add an eye visibility control to every password-entry field:
  - Login password
  - Registration password
  - Reset-password new password
  - Reset-password confirmation
- Each field is obscured by default.
- Each eye control toggles only its associated field and uses native Material
  visibility icons.
- The controls must have accessibility tooltips/semantic labels for showing
  and hiding the password.
- No password value is logged, persisted, or displayed outside its input.

### 3. Guest Address Fields

Keep the existing non-dismissible blurred Home overlay and cascading location
behavior. The form order and validation will be:

1. Full Name — optional
2. Contact Number — optional, phone keyboard
3. Division — required
4. District — required
5. Thana — required
6. Area — required
7. Pickup Point / Describe Place — required
8. Extra Info for Delivery — optional

The Save button remains disabled until all required location fields, a valid
zone, and Pickup Point are present. Optional Name and Contact never block a
guest save. Saved values are included in `AddressModel`; empty values remain
empty and the existing login guest-address migration fills profile defaults
when appropriate.

### 4. Authenticated Address Fields

- Preserve the existing authenticated Add/Edit Address sheet.
- Full Name and Contact Number remain mandatory.
- Division, District, Thana, Area, valid zone, and Pickup Point remain
  mandatory.
- Extra Info remains optional.
- Improve labels to clearly indicate required versus optional fields without
  changing the screen's concept or API payload.
- Continue pre-filling authenticated profile information where already
  provided by the existing flow.

## Architecture and Boundaries

- Continue using Riverpod state and existing address/cart providers.
- Continue using go_router for page navigation.
- Reuse `AppTextField`, `AppDropdown`, `AppButton`, design tokens, and native
  icons.
- Password visibility remains widget-local transient UI state.
- No repository, endpoint, cart calculation, checkout payload, or navigation
  contract changes are required.
- Do not copy unrelated beta website layout or web-only behavior into the app.

## Error Handling

- Address save keeps existing API error behavior and does not dismiss the form
  on failure.
- Authenticated address validation produces a clear inline message for missing
  mandatory identity or location data.
- Guest optional fields do not create validation errors.
- Password visibility toggles must not clear or alter entered values.

## Verification

- Widget test that Cart no longer contains the narrow `maxWidth: 600` wrapper
  and still renders the fixed header, scrollable item region, and footer.
- Widget tests for independent show/hide controls on Login, Registration, and
  Reset Password.
- Widget/provider tests proving guest Name/Contact/Extra Info are optional and
  retained when entered.
- Tests proving authenticated Name and Contact remain mandatory.
- Run the existing full `flutter test` suite.
- Run `flutter analyze`; introduce no new diagnostics.
- Run `git diff --check`.
- Run `flutter build apk --debug`.
- Manually verify the affected screens preserve the established visual concept
  and guest/auth navigation behavior.

## Non-Goals

- No redesign of Home, Offers, Orders, Checkout, or bottom navigation.
- No changes to API endpoints, authentication protocol, cart mutations, or
  order placement.
- No use of the supplied beta credential in source code, tests, logs, or app
  defaults.
- No attempt to clone the beta website wholesale; it is a behavior reference
  for these explicit client requirements only.
