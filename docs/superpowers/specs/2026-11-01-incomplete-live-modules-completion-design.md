# Mediboy Incomplete Live Modules Completion Design

**Date:** 2026-11-01  
**Status:** Approved in chat; pending written-spec review

## Objective

Complete the live API user journeys that are currently backend-ready but not
usable end to end from the Flutter UI: registration OTP, forgotten-password
OTP, prescription management, dynamic home banners, and checkout/order
placement.

The existing application concept remains unchanged. Guest and authenticated
states, the home-first navigation model, address capture and selection,
Riverpod state management, go_router navigation, design tokens, and the current
screen hierarchy remain authoritative. The work adds only the missing UI and
state connections required to use the documented Mediboy APIs.

The repository's frontend-only/no-live-backend rule is explicitly overridden
for this integration by the user's earlier approval. All other repository
rules remain binding.

## Scope

### 1. Registration OTP

- Preserve the current registration page and its name, phone, and password
  fields.
- The first submission validates the fields and calls
  `POST /user/guest_user_send_otp`.
- After a successful send, the same flow presents an OTP field and clear resend
  action without replacing the existing visual concept.
- Final submission calls `POST /register` with the original registration data
  and OTP.
- When registration returns a token, bootstrap the authenticated user exactly
  like login, synchronize any guest address, refresh cart/address state, and
  navigate home.
- Display server validation messages for duplicate phones, invalid/expired OTP,
  and other API failures.

### 2. Forgotten Password

- Add a `Forgot Password?` entry to the existing login screen.
- Use a focused go_router page that follows the existing authentication styling.
- Step 1 sends an OTP with `POST /user/send_otp`.
- Step 2 verifies the OTP with `POST /user/verify_otp`.
- Step 3 collects and confirms the new password, then calls
  `POST /user/password_reset` using the verified phone and OTP.
- On success, return to login with a visible success message. Do not log the
  user in implicitly unless the API itself returns and documents a token.
- Resend, loading, validation, and API error states remain visible and
  retryable.

### 3. Prescription Management

- Replace the static prescription screen behavior with Riverpod-managed server
  state backed by `PrescriptionApiService`.
- Authenticated users can list, upload, select, and delete prescriptions.
- Accept JPG, JPEG, PNG, and PDF files up to 2 MB, matching the supplied API
  document and existing service validation.
- Use a platform file picker and send multipart fields as `Files[index]`.
- Deletion requires a confirmation dialog and refreshes the server list after
  success.
- The screen handles loading, empty, error, upload-progress/busy, and retry
  states without changing its main visual purpose.
- Guests are sent to login before any authenticated prescription operation.

### 4. Dynamic Home Banners

- Bind the existing home banner/carousel container to
  `GET /users/banners?placement=home_top&platform=mobile_app`.
- Preserve the current container dimensions, paging behavior, and surrounding
  layout.
- Resolve API image URLs through the existing image component.
- If the API is loading, empty, malformed, or unavailable, retain the existing
  local banner as a fallback so Home remains usable.
- Banner aspect ratio remains approximately 16:9; production artwork should be
  prepared at 1280x720 or another 16:9 resolution.

### 5. Checkout and Place Order

- Preserve the current checkout sections and overall ordering. Replace static
  pharmacy, delivery fee, wallet, and prescription values with live data.
- Require an authenticated session and an active delivery address with a valid
  zone before checkout can proceed.
- Convert cart items to typed `OrderProductInput` values. Product prescription
  requirements must be known; an unknown value blocks placement and prompts a
  retry rather than guessing.
- Load service/available pharmacies for the active zone and cart contents.
- Require an explicit pharmacy selection when multiple pharmacies are
  available; preselect only when exactly one valid option exists.
- For home delivery, calculate the delivery fee through
  `POST /user/delivery_fee_zone_to_zone` and retain the returned estimate/map
  identifier needed by order placement.
- Load wallet balance and wallet rules. Validate any entered wallet amount
  against both values before submission.
- When any cart item is RX, require either a selected saved prescription or a
  newly uploaded-and-selected prescription.
- Build `PlaceOrderRequest` only from values selected or returned by the APIs:
  pharmacy, pickup type, products, payment method, priority, delivery estimate,
  contact/address, pick/drop zones, wallet amount, coupon, and prescriptions.
- Call `POST /place_order` once per deliberate tap, disable the button during
  submission, clear the cart only after confirmed success, refresh orders, and
  navigate to the returned order detail.
- Preserve Pickup when supported by the existing UI; fields specific to home
  delivery are omitted for Pickup.

### 6. Payment Handling

- Cash on Delivery is enabled using the documented order payment value accepted
  by the backend.
- Online Payment remains visibly unavailable because the supplied API
  collection contains no gateway-initiation, transaction-verification, or
  callback endpoint.
- The app must never simulate a successful online payment or silently convert
  an online selection to cash.

## Architecture

- Keep raw HTTP and response normalization in existing API service classes.
- Add small Riverpod controllers for OTP state, prescriptions, banners, and
  checkout orchestration; UI widgets do not call Dio directly.
- Reuse the existing repository/service providers and live-API flag.
- Add typed presentation models only where API values must survive across
  checkout steps, such as a delivery quote or selected prescription.
- Keep route additions limited to the forgotten-password flow. Registration
  remains on its existing route.
- Continue using `ApiException` as the normalized user-facing failure source.

## Data and Safety Rules

- Authentication tokens remain in secure storage and are never logged.
- OTPs and passwords remain in memory only and are cleared when their flow
  completes or is disposed.
- Prescription paths are used only to construct the upload request and are not
  persisted as credentials or session data.
- Destructive prescription deletion requires confirmation.
- No real order is placed during automated tests. Order tests use a mocked Dio
  adapter and assert the exact request payload.
- Live smoke tests remain read-only unless the user separately authorizes a
  real transactional test with suitable test-account data.

## Error Handling

- Every asynchronous action exposes loading and error state and prevents
  duplicate requests.
- Server validation text is shown when safe; transport failures use a concise
  retryable message.
- Expired authentication follows the existing centralized 401/session-expiry
  path.
- Missing zone, pharmacy, delivery quote, RX state, or required prescription
  blocks place order with a specific corrective message.
- Failed uploads, fee calculations, or order placement preserve the user's
  current selections and cart.

## Verification

- Unit/API tests cover OTP payloads, reset sequence, prescription mapping and
  multipart uploads, banner parsing/fallback, checkout validation, fee/wallet
  rules, RX enforcement, and the exact place-order payload.
- Widget tests cover registration OTP, forgotten password, prescription list
  and selection, banner fallback, checkout disabled/enabled states, and server
  error display.
- Run `flutter test`.
- Run `flutter analyze`; no new errors or warnings may be introduced by this
  work.
- Run `flutter build apk --debug`.
- Run the existing opt-in read-only live smoke test.
- Manually verify guest/auth navigation and the repository UI checklist where
  the affected screens overlap it.

## Explicit Non-Goals

- No redesign of Home, authentication, prescription, cart, or checkout pages.
- No replacement of the existing navigation concept.
- No invented payment gateway, fake online payment success, or undocumented
  backend behavior.
- No unrelated refactoring or cleanup of pre-existing UI changes.
- No automated mutation of production user, prescription, wallet, or order data.
