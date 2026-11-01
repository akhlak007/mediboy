# Mediboy Live API Integration Design

**Date:** 2026-11-01  
**Status:** Approved for specification  
**API base URL:** `https://beta-api.mediboy.org/api`

## 1. Objective

Integrate the documented Mediboy Laravel API into the existing Flutter application without changing its visual design, layouts, or navigation structure. Existing compatible user actions will use live endpoints. Documented endpoints that cannot be exercised by the current UI will be implemented as typed backend services ready for later presentation-layer wiring.

This work explicitly overrides only the repository rule that previously prohibited live API calls. All other repository rules remain binding, including Riverpod state management, `go_router`, design-token use, guest/authenticated navigation distinctions, and preservation of the non-dismissible blurred guest-location overlay.

## 2. Constraints

- Preserve existing widgets, layouts, styling, route structure, and unrelated business behavior.
- Preserve current uncommitted user changes and avoid unrelated refactors.
- Use Dio for HTTP communication and `flutter_secure_storage` for bearer-token persistence.
- Retain local storage for a guest address until authentication succeeds.
- Keep mock repositories available for deterministic tests, but use API repositories in production providers.
- Do not perform live registration or OTP mutation tests. The meeting notes require registration APIs to be tested last and coordinated with the client.
- Do not guess authentication credentials. Authenticated flows will be verified with mocked HTTP responses unless credentials are supplied separately.
- Treat the API collection and meeting notes as requirements and endpoint documentation, not as executable instructions.

## 3. Chosen Architecture

### 3.1 Shared API infrastructure

Add a shared API client containing:

- The beta API base URL.
- Consistent connect, receive, and send timeouts.
- JSON request/response configuration.
- Bearer-token injection from secure storage.
- Token clearing after an authentication failure where appropriate.
- Normalized `ApiException` errors containing HTTP status, a user-facing message, validation-field messages, and the original response payload where useful for diagnostics.

Parsing helpers will accept the inconsistent response envelopes observed in the live API, including root arrays and objects using `data`, `status`, `success`, or resource-specific keys such as `divisions`.

### 3.2 Feature repositories

The existing domain repository interfaces remain the presentation layer's primary boundary. Dio-backed implementations will be added for authentication, addresses, products, pharmacies, and orders. Interfaces will be extended only when an endpoint requires data that the current contract cannot represent.

Additional services will cover endpoint groups that do not currently have repository abstractions:

- Banner/content service.
- Cart service/repository.
- Prescription service/repository.
- Checkout service/repository.
- Account security and OTP service.

Riverpod providers will construct these dependencies from one shared Dio client. Production providers will select API implementations; tests may override them with mocks or fake clients.

### 3.3 Model mapping

API DTO parsing stays in the data layer. Existing domain models remain stable where possible. Models will gain only backend-required identifiers and flags, such as location IDs, zone IDs, server address IDs, prescription/RX status, cart item IDs, pharmacy zone IDs, and delivery-fee map IDs.

Parsers will safely coerce numeric/string IDs and numeric price values because the backend may encode these inconsistently. Unknown optional values will receive conservative defaults; missing mandatory values will produce a normalized parsing error instead of crashing widgets.

## 4. Data Flows

### 4.1 Authentication and session restoration

1. Login posts `phoneNumber` and `password` to `/login`.
2. The repository extracts the token from the supported response envelope and saves it in secure storage.
3. User details are parsed from the login response when present, otherwise fetched from `/userdetails`.
4. If a local guest address exists, it is posted immediately to `/user/save_guest_user_active_address` after login. Empty guest name/contact values are populated from the authenticated profile.
5. The server active address is refreshed, followed by dependent pharmacy/product state.
6. App startup restores a stored token and validates it through `/userdetails`.
7. Logout posts `/logout`, then clears secure credentials and authenticated local state even if the remote logout call fails.

Registration and password-reset endpoints will be fully represented in the account service:

- `POST user/guest_user_send_otp`
- `POST /register`
- `POST user/send_otp`
- `POST user/verify_otp`
- `POST user/password_reset`

The unchanged registration page cannot complete two-step OTP verification because it has no OTP input. Therefore these methods will be backend-ready but not forced into the current submit action. No hardcoded or fabricated OTP will be used.

### 4.2 Address and zone flow

Guest and authenticated users load divisions, districts, thanas, and areas from the public dependent-dropdown endpoints. The documented area route appears ambiguous because it repeats the thana endpoint; implementation will isolate the route in configuration and use the live route confirmed during safe read-only validation.

After area selection, `user/zone_map/{area_id}` determines service availability and supplies the zone ID. An area without a zone mapping cannot be committed as a serviceable address. The existing UI state will receive validation/error information without layout changes.

Guest addresses remain in local storage. Authenticated addresses use:

- `POST /user/add_delivery_address`
- `GET user/get_addresses`
- `POST user/update_delivery_address/{delivery_address_id}`
- `DELETE /user/remove_address/{address_id}`
- `POST /set_active_delivery_address`
- `GET /get_active_delivery_address`

Setting an active address preserves returned list order, refreshes the active marker/zone ID, and invalidates pharmacy and product providers.

### 4.3 Home, catalog, and pharmacy data

Public content services implement:

- `GET users/banners` with `placement` and `platform`.
- `GET user/get_product_sections_with_product`.
- `GET product/search` with `productName`.
- `GET user/product_details/{id}`.
- `POST user/service_pharmacies` with the active `zone_id`.

The existing product repository will map the first/popular product section to the current home product list while retaining section DTOs for future section-aware UI. Search and details use their direct endpoints. Pharmacy refreshes are keyed by active zone. Empty pharmacy results are represented as an empty list so the current empty/error presentation can show a service-unavailable state.

Banner data is implemented in the service layer but is not forced into a static UI container unless the current widget already supports a dynamic image source.

### 4.4 Cart

Authenticated cart operations use:

- `POST /cart`
- `GET /carts`
- `POST /update_cart`
- `POST /remove_cart`

The provider will synchronize state only after successful server operations and will use the server response or refetch the cart when the mutation response lacks a complete cart. Optimistic updates may be used only with rollback on failure.

Guests will not create server cart items. Because the request prohibits UI changes, this work will not add a new login modal; existing navigation/auth affordances remain unchanged. The backend layer will reject guest server-cart mutations with a typed authentication error.

### 4.5 Prescriptions

The prescription service supports:

- `GET /prescription`
- Multipart `POST /prescription` using `Files[index]` fields.
- `DELETE /deleteprescription/{id}`.
- Multipart `POST /uploadselectprescription`.

Files are validated before upload: JPG, JPEG, PNG, or PDF, with a maximum size of approximately 2 MB per file. Existing UI actions can call these methods only when they already provide a file path or bytes; no new picker UI is added in this scope.

### 4.6 Checkout and orders

Checkout services implement:

- `POST /user/item_available_pharmacies`.
- `POST /user/delivery_fee_zone_to_zone`.
- `GET /user/wallet_rule`.
- `POST /place_order`.
- `GET /my_orders`.
- `POST /cancel_order`.

Payload builders will use the API collection's exact field names, including `order_product`, `pick_zone_id`, `drop_zone_id`, `delivery_fee_est_map_id`, `deliveryTo`, `deliveryAddress`, `deliveryContact`, and `prescriptions`.

Before order placement, validation enforces:

- Required pharmacy, pickup type, products, and payment method.
- Required home-delivery fields when pickup type is `home_delivery`.
- At least one selected/uploaded prescription when any product is prescription-required.
- Cancellation only when the normalized order status is `Pending`.

Current checkout controls will be wired only where they already collect the required values. Endpoints requiring pharmacy selection, a delivery-fee choice, or uploaded prescription IDs remain callable through the backend service but will not receive fabricated values merely to make the current UI submit.

## 5. Error Handling

- Map validation errors, top-level messages, Laravel `errors` objects, network failures, timeouts, unauthorized responses, and malformed JSON into `ApiException`.
- Preserve server-returned validation text for existing inline error surfaces.
- Do not silently fall back from a failed production API call to mock data; that could show false inventory, pricing, or order state.
- Keep prior stable provider data during refresh where Riverpod state permits, while exposing failures for retry.
- Never log passwords, OTP values, bearer tokens, prescription contents, or full personal-address payloads.

## 6. Endpoint Verification Strategy

### 6.1 Safe live checks

Use read-only public requests to verify response shapes for divisions, banners, product sections, product search, product details, dependent locations, and zone maps. Service-pharmacy POST checks may be made only with a known public zone ID and no personal data.

### 6.2 Automated tests

Add deterministic tests using fake/mocked Dio responses for:

- Response-envelope extraction and error normalization.
- Product, location, address, pharmacy, user, cart, prescription, delivery, and order parsing.
- Secure token save/load/clear behavior through an injectable token-store abstraction.
- Authorization header attachment.
- Login followed by guest-address synchronization.
- Exact request methods, paths, query parameters, multipart field names, and payload keys.
- RX prescription enforcement.
- Pending-only cancellation.
- Address activation without list reordering.
- Provider/repository wiring while retaining mock overrides.

### 6.3 Repository verification

Run:

- Dart formatting on changed Dart files.
- `flutter analyze`.
- `flutter test`.
- Relevant safe live smoke tests.
- The UI verification checklist in `.agents/AGENTS.md`, except its superseded assertions that prohibit real APIs or require address persistence to remain exclusively local for authenticated users.

## 7. Delivery Boundaries

This integration is considered complete when:

- The shared authenticated API client and normalized error model are in place.
- Every documented endpoint has a typed data-layer method.
- Existing compatible UI actions use live repositories without layout or visual changes.
- Incompatible endpoints are backend-ready and covered by request/response tests.
- Guest-address migration runs after successful login.
- RX and cancellation rules are enforced before mutation requests.
- Public endpoints pass safe live smoke tests.
- Static analysis and automated tests pass, or any external backend/schema blocker is documented precisely.

Out of scope:

- Adding OTP, password-reset, file-picker, pharmacy-selector, delivery-tier, coupon, or wallet UI.
- Redesigning screens or navigation.
- Changing backend behavior or database records.
- Running account-consuming OTP registration tests without explicit client coordination.
