# Mediboy Beta Web Parity Frontend Design

**Date:** 2026-11-02
**Status:** Approved in chat; pending written-spec review

## Objective

Align the full Mediboy Flutter customer journey with the visual language,
information hierarchy, terminology, and content model of
`https://beta.mediboy.org/`, adapted for a native mobile experience.

The beta website is the reference for what information each UI surface shows.
The binding rules in `.agents/AGENTS.md` remain authoritative for behavior,
architecture, and any conflict with the website or earlier design documents.
In particular, this phase is frontend-only: all state and simulated server
behavior use Riverpod, in-memory data, and local storage. No real API is used.

This design supersedes
`docs/superpowers/specs/2026-11-01-client-ui-alignment-design.md` wherever the
two documents conflict. The earlier document's live-API assumptions, optional
guest identity fields, and narrow scope do not apply to this implementation.

## Design Direction

Use mobile-adapted web parity rather than a literal desktop-page clone. Preserve
the beta site's navy-and-white identity, clean bordered cards, soft tinted
backgrounds, prominent search, rounded controls, product imagery, status
badges, and concise commerce language. Convert desktop rows and wide panels
into native mobile stacks, swipeable lists, sheets, and dedicated full-screen
transactional flows.

All colors, typography, spacing, radii, shadows, and motion values come from
the design tokens in `lib/core/theme/` and `design.md`. Add descriptive tokens
when the beta design needs a value that does not yet exist. Widgets must not
contain ad hoc color hex values or untracked font sizes. Use SVG or native
Material icons only.

## Scope

### Home and Guest Location

Home uses the beta site's content order, adapted for a compact mobile viewport:

1. Delivery destination and account-aware header.
2. White medicine search control with navy search icon.
3. Promotional/brand banner area.
4. Cart and pharmacy-matching summary.
5. Three equal support actions: prescription upload, order support, and query
   support.
6. In-app “How to Order” video card using the mascot asset.
7. Swipeable nearby-pharmacy and product sections.
8. Three equal value propositions: medicine supply, licensed pharmacy, and
   45-minute delivery.

For every unauthenticated launch, Home remains visible beneath a blurred,
non-dismissible guest-location overlay. The form contains exactly five required
inputs: Division, District, Thana, Area, and Pickup Point/Describe Place. It
does not collect Full Name, Contact Number, or optional delivery information.
Save remains disabled until all five inputs are present. Successful local save
dismisses the overlay and refreshes pharmacy and popular-product providers.

Authenticated users manage up to three locally stored addresses through the
existing delivery-address sheet. Switching the active address refreshes Home's
zone-dependent content.

### Search and Product Catalog

Search suggestions mirror the beta site's compact medicine identity rows. Each
row shows, when available:

- Product thumbnail.
- Brand name and strength on the primary line.
- Dosage form on the second line.
- Manufacturer on the third line.

Suggestion rows omit price and unrelated badges. Product names and units use
the website/backend nomenclature, including forms such as `20 mg Capsule`,
`500 mg Tablet`, and `400 ml Suspension`.

The full search result screen uses the same normalized product fields in
mobile product cards. Empty, loading, and retry states use shared application
components and preserve the search input.

### Product Details

Product Details follows the website's information hierarchy:

- Product image/gallery.
- Brand name and strength.
- Pack-size chip and prescription-required badge.
- Manufacturer, generic name, and dosage form.
- MRP and any locally simulated offer price.
- Package/quantity selector and Add to Cart action.
- Product description and locally available clinical-information sections.
- Service, supported-payment, disclaimer, and support information when the
  mock product contains it.

The content is responsive and scrollable, with the primary purchase action
remaining easy to reach on a phone. A guest attempting the authenticated cart
action receives the shared sign-in prompt and is routed to Login, never Profile.

### Authentication

Login, registration, and reset-password screens use the beta site's navy
identity header, white form surface, rounded fields, leading icons, password
visibility controls, prominent primary action, and clear cross-links.

Registration collects Full Name, Contact Number, and Password. Login collects
Contact Number and Password. Authentication remains a locally simulated
session. Successful login or registration returns to Home using named
`go_router` navigation.

### Guest Access Gating

Guest Cart and My Orders destinations do not expose authenticated content.
They show a website-styled empty state explaining that sign-in is required,
with a clear Login/Sign Up action. The guest Profile bottom-navigation item
uses all required cues: outline person icon, `Sign In` label, and red dot.
Authenticated Profile uses the filled person icon, `Profile` label, and no dot.

All guest sign-in entry points share one navigation rule and route directly to
Login.

### Cart and Pharmacy Matching

Cart is a dedicated full screen without the global search input. It includes:

- Back navigation and page title.
- The message “Choose a pharmacy that can fulfill your cart to continue”.
- Itemized products with normalized product identity, quantity controls, unit
  price, offer price where applicable, and line total.
- A pharmacy-selection action and selected-pharmacy summary.
- MRP Total, Offer Total, Delivery Fee, and Grand Total.
- A clear continuation action whose enabled state reflects cart and pharmacy
  selection validity.

Selecting a mock pharmacy updates its name, address, item availability, item
offers, and zone-to-zone delivery fee in local state. Totals are derived in one
provider so Cart and Checkout cannot disagree.

### Checkout

Checkout presents separate, focused sections for delivery address, pharmacy,
items, delivery method, prescription, payment method, and order summary.

- Home Delivery allows COD or Online Payment.
- Self Pickup allows Online Payment only. Selecting Self Pickup immediately
  clears or replaces an incompatible COD selection.
- A newly uploaded mock prescription becomes the active checkout prescription
  automatically.
- Validation explains the first incomplete or incompatible requirement without
  losing the user's current selections.
- Placing an order creates a local mock order and clears the local cart only
  after simulated success.

### Orders and Order Details

My Orders uses clean website-aligned cards with order number, date, status,
item count, grand total, and payment method. Order Details includes:

- Order identity and status.
- Tracking progression.
- Pharmacy name and address.
- Delivery method, delivery address or pickup details, and delivery code where
  applicable.
- Itemized product rows.
- Payment method label using `COD`, not `Cash`.
- MRP Total, Offer Total, Delivery Fee, prepaid amount, and Grand Total.
- Retryable loading/error state that preserves the order number.

Mock temperature-sensitive items can set `requiredPrepaid` and a prepaid
balance on the local order. When either indicates an outstanding advance, the
screen shows `Complete Payment Now`. Simulated successful payment clears both
values and removes the action.

## Component Architecture

Keep screens focused by extracting reusable, token-driven components with
clear inputs and no repository access. The shared component set includes:

- Product identity row and product card.
- Pharmacy summary and pharmacy-selection card.
- Section header and information banner.
- Authentication-required empty state.
- Delivery-method and payment-method selectors.
- Prescription selector.
- Price-breakdown card.
- Order-status and payment-status presentation.

Screens read providers and compose these components. Repository interfaces
provide mock/local domain data. Components do not perform navigation or mutate
global state unless an explicit callback is supplied.

## State and Data Flow

Riverpod remains the only reactive state layer. Existing providers are reused
where possible and extended narrowly where the approved UI needs new state.

- `authStateProvider` owns the local guest/authenticated session.
- Address providers own the cascade, active address, and saved addresses.
- Cart state owns selected products and quantities.
- Checkout state owns selected pharmacy, derived pricing, delivery method,
  payment method, and active prescription.
- Order repositories/providers expose locally created orders and mock payment
  transitions.

Product models consistently expose brand, strength, dosage form, pack size,
generic name, manufacturer, prescription requirement, MRP, offer price, image,
and descriptive content. Order models expose delivery/payment information,
price breakdowns, delivery code, `requiredPrepaid`, and prepaid balance.

No provider or repository in the implemented flows calls a real endpoint.
Existing live-API files in the dirty worktree are not connected to the app by
this work and are not deleted or overwritten unless separately authorized.

## Navigation

Use named `go_router` routes exclusively. Shared helpers resolve account-aware
destinations so the same guest action cannot route differently from Home,
Product Details, Cart, Orders, or bottom navigation. New page navigation must
not use `Navigator.push`.

Bottom navigation has a white surface, border, navy active state, and muted
inactive state. Guest and authenticated variations follow `.agents/AGENTS.md`.

## Error and Empty States

- Validation errors appear adjacent to the relevant section or field.
- Asynchronous mock operations expose loading states and prevent duplicate
  submission.
- Search, pharmacy matching, cart, prescriptions, and orders have intentional
  empty states with a useful next action.
- Order-detail failure includes Retry and retains the requested order number.
- Image failures fall back to a branded local placeholder.
- Incompatible delivery/payment combinations are corrected immediately and
  explained briefly.

## Accessibility and Responsive Behavior

- All controls meet practical touch-target sizing and expose semantic labels.
- Text scales without clipping at common accessibility sizes.
- Status and validation never rely on color alone.
- Layouts are verified at 375, 390, and 414 logical pixels wide.
- Horizontal product and pharmacy lists remain keyboard/semantics accessible.
- Modals and sheets respect safe areas and the defined 250 ms motion token.

## Verification

Automated verification must cover:

- Guest location overlay visibility, non-dismissibility, five-field
  validation, local persistence, and Home refresh.
- Authenticated address selection and three-address limit.
- Website-style product formatting and price-free search suggestions.
- Product Details guest sign-in routing.
- Guest Cart, Orders, and Profile gating.
- Pharmacy-dependent availability, offers, delivery fee, and totals.
- Home Delivery versus Self Pickup payment-method rules.
- Automatic activation of a newly uploaded prescription.
- `COD` labeling and conditional prepaid-payment action.
- Simulated payment clearing `requiredPrepaid`.

Before completion, run formatting, `flutter analyze`, the complete Flutter test
suite, `git diff --check`, and the full verification checklist in
`.agents/AGENTS.md`. Perform visual review of the principal guest and
authenticated screens at the target mobile widths. Any pre-existing failure
must be reported separately from failures introduced by this work.

## Non-Goals

- No real backend, API integration, network authentication, payment gateway,
  address sync, or file upload.
- No literal desktop layout squeezed into a mobile viewport.
- No new product, pricing, medical, or fulfillment claims that do not exist in
  approved mock data or the beta reference.
- No deletion or broad cleanup of unrelated uncommitted repository work.
