# Mediboy Live Commerce API Integration Design

**Date:** 2026-11-06  
**Status:** Approved design  
**Scope:** Product quantity, authenticated addresses, cart, pharmacy availability, delivery quotes, checkout totals, wallet rules, and dependent error states.

## Objective

Connect the existing Flutter application flows to the live Mediboy APIs without rebuilding the UI, routes, Riverpod architecture, backend contract, or core cart/checkout behavior. Authenticated server data is authoritative. Required live-API failures must be visible, retryable, and block only the dependent workflow; they must never silently fall back to mock or locally invented business data.

## Repository Instruction Change

Revise `.agents/AGENTS.md` narrowly so live Mediboy API integrations are permitted for authenticated production flows. Guest addresses remain locally persisted before authentication and are synchronized to the backend after login. Existing requirements for Riverpod, `go_router`, design tokens, modal conventions, and UI verification remain binding.

## Architectural Approach

Reuse the existing service, repository, provider, model, and screen boundaries. Wire the current production providers to their API implementations and introduce only the typed response models needed to keep business rules out of widgets. Do not replace the existing navigation, page structure, or state-management approach.

The relevant live endpoints are:

- Product details: `GET /user/product_details/{id}`
- Guest-address synchronization: `POST /user/save_guest_user_active_address`
- API #24 saved addresses: `GET /user/get_addresses`
- Address deletion: `DELETE /user/remove_address/{address_id}`
- API #27 set active address: `POST /set_active_delivery_address`
- API #28 active address: `GET /get_active_delivery_address`
- Cart: `POST /cart`, `GET /carts`, `POST /update_cart`, `POST /remove_cart`
- API #36 available pharmacies: `POST /user/item_available_pharmacies`
- API #37 delivery quote: `POST /user/delivery_fee_zone_to_zone`
- Current wallet: `GET /user/current_wallet`
- API #39 wallet rules: `GET /user/wallet_rule`
- Order placement: `POST /place_order`

## Product Quantity

Map the admin quantity step from `cart_quantity_increase`, `cart_inc_value`, and the existing compatible aliases. A missing, non-integral, non-positive, or unsafe value falls back to `1`. Pack-size display text must not override the admin step.

Generate exactly 100 selector rows:

`quantity(row) = effective increment × row`, for rows 1 through 100.

The selector value is the actual quantity. Add to Cart submits that value, never the row index. The unit label comes from the API cart text and falls back to the product form only when the server label is blank.

## Address Flow

### Guest

Before authentication, retain the existing local guest-address behavior. Keep the local address until synchronization succeeds.

### Login or registration

After authentication succeeds:

1. Send the active local guest address to `save_guest_user_active_address`.
2. If synchronization succeeds, clear the local guest copy.
3. Fetch API #24 and API #28.
4. Publish the active server address and refresh zone-dependent home content.

If synchronization fails, keep the local copy, show the server error with Retry, and do not pretend the address exists on the backend.

### Authenticated address management

- Load the list exclusively from API #24.
- Load the active selection exclusively from API #28 and merge it with the matching saved-address details.
- Selecting a different address calls API #27, then reloads APIs #24 and #28 before updating the active marker.
- Deletion requires confirmation before the delete endpoint is called.
- Disable the affected address actions during mutation.
- A failed request preserves the last confirmed UI state and exposes Retry.

## Server-Backed Cart

Keep `CartNotifier`, but make the authenticated server cart authoritative:

- `refresh` loads `GET /carts`.
- add, update, increment, decrement, and remove use their existing API methods and refresh or reconcile only after success.
- A failed mutation does not optimistically leave an unconfirmed quantity or removal in the UI.
- Cart changes invalidate the selected pharmacy and delivery quote.

Define a distinct-product count from unique product IDs. Use it for the bottom-navigation cart badge and the Shopping Cart header. Product quantities continue to drive prices and API payloads.

The Add More action navigates with `go_router` to the selected product's existing detail route. It does not mutate quantity directly. Removal requires a confirmation sheet before calling the API.

## Pharmacy Availability

Obtain location-based service-pharmacy IDs for the active address, then call API #36 with:

- those pharmacy IDs;
- the chosen pickup type;
- every cart product ID and actual quantity.

API #36 is the sole source of fulfillable pharmacies and pharmacy offer pricing for checkout. Normalize response envelopes but require each usable result to contain a pharmacy ID, pickup zone, and offer total. Exclude incomplete rows. If no valid results remain, show a blocking retryable state.

Keep the existing pharmacy picker layout, remove the redundant arrow icon from pharmacy cards, and display the API-provided pharmacy offer total.

## Delivery Quotes

After selecting a pharmacy, call API #37 with the selected pharmacy ID, its pickup zone, the active address drop zone, and current cart products.

The quote model contains at least:

- delivery estimate/map ID;
- fee;
- pickup zone;
- drop zone;
- pharmacy ID;
- delivery type or priority;
- availability and display metadata returned by the API;
- a cart fingerprint.

Changing the address, cart, pharmacy, pickup type, or delivery priority invalidates the previous quote. Retain generation checks so stale asynchronous results cannot replace newer state.

Standard and Instant Delivery remain visible. If the live response does not provide an available Instant quote, display it as unavailable and disabled. Never invent its fee or ETA.

## Checkout Pricing

Use these values:

- `Items Total (MRP) = Σ(product MRP × quantity)`
- `Pharmacy Offer Total = API #36 offered total`
- `Savings = max(0, MRP total − pharmacy offer total)`
- `Gross Total = pharmacy offer total + API #37 delivery fee`
- `Due Amount = max(0, gross total − applied wallet amount)`

Show Pharmacy Offer Total explicitly and render Savings in a dedicated `Save ৳XX` badge. Delivery fees must come only from API #37. Do not use the existing local fixed fee.

## Wallet Rules

During checkout initialization, load the current wallet balance and API #39. Parse the response into a typed rule model containing:

- minimum order total required for wallet use;
- minimum wallet amount that may be applied;
- maximum wallet amount that may be applied.

Accept known response-envelope and field-name variations, but require finite non-negative values and a coherent minimum/maximum range. Invalid payloads produce a blocking retryable wallet-rule error.

Wallet input validation must consider the order total, server balance, minimum use, maximum use, and gross total. Show the exact validation reason inline. Place Order remains disabled while an entered wallet amount is invalid. Valid input updates Due Amount immediately.

## Delivery and Payment Rules

- Self Pickup exposes Online Payment only and has no delivery fee.
- Home Delivery exposes COD and Online Payment.
- Instant Delivery remains visible even when unavailable.
- Place Order is disabled while required address, cart, pharmacy, quote, wallet, prescription, or payment data is loading, stale, invalid, or failed.

The place-order payload reuses the existing request object and includes the live pharmacy, delivery estimate, zones, actual cart quantities, payment method, wallet amount, coupon, and selected prescriptions.

## Error and Retry Model

Each API-dependent state owns `loading`, `error`, and retry behavior. Retry repeats only the failed stage:

- address list or active address;
- guest-address synchronization;
- cart refresh or mutation;
- pharmacy availability;
- delivery quote;
- wallet rules or balance;
- order placement.

Preserve a last confirmed state during failed mutations where safe, but block downstream actions that depend on an unconfirmed result. Display safe server messages through the existing API exception layer. No authenticated flow substitutes mock addresses, carts, pharmacies, fees, prices, or wallet rules.

## UI Constraints

- Preserve current page structure and visual design.
- Use existing design tokens and `AppModalSheet` conventions.
- Use `go_router` for Add More navigation.
- Confirmation sheets for address and cart deletion contain Cancel and destructive Delete actions.
- Do not add dependencies unless an existing project facility cannot satisfy a requirement.

## Verification

Automated coverage must include:

1. Admin increments 1, 5, and 10 generate exactly 100 rows and submit actual selected quantities.
2. Missing or malformed increments safely fall back to 1.
3. Guest-address synchronization retains local data on failure and clears it on success.
4. API #24 and #28 populate saved and active address state.
5. API #27 runs before the UI marks a new address active.
6. Address and cart deletion require confirmation.
7. Distinct product count is independent of total quantity.
8. Add More navigates to the correct product detail route.
9. Cart refresh and mutations use live payloads and preserve confirmed state on failure.
10. API #36 receives location pharmacy IDs and every cart product/quantity, and maps offer totals.
11. API #37 receives both zones and cart products, rejects stale responses, and controls delivery availability.
12. Instant Delivery remains visible when unavailable.
13. MRP, pharmacy offer, savings, delivery, gross, wallet, and due calculations are correct.
14. API #39 limits and wallet balance block invalid inputs and update due totals in real time.
15. Self Pickup and Home Delivery expose only their allowed payment methods.
16. Every required API failure has an error, Retry, and blocked dependent action.

Run `dart format`, `flutter analyze`, focused tests for each flow, and the complete `flutter test` suite before completion.

## Non-Goals

- No backend or database schema changes.
- No redesign of product details, cart, pharmacy picker, checkout, or address screens.
- No replacement of Riverpod or `go_router`.
- No mock fallback for authenticated commerce data.
- No unrelated cleanup or refactoring.
