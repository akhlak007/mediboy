# Mediboy — Agent Rules & UI/UX Update Specification

> **Scope:** Flutter frontend connected to the live Mediboy API. Public catalogue and
> location data use public endpoints; authenticated account, address, cart, pharmacy,
> delivery, wallet, prescription, and order flows use bearer-authenticated endpoints.
> Guest addresses remain local until successful synchronization after login. Required
> authenticated API failures must be visible and retryable, with no mock fallback.

---

## 0. Project Map (quick reference)

| Layer | Path |
|---|---|
| App entry / router | `lib/app/` |
| Auth state | `lib/features/auth/presentation/providers/auth_provider.dart` |
| Address state | `lib/features/address/presentation/providers/address_provider.dart` |
| Home screen | `lib/features/home/presentation/home_page.dart` |
| Bottom nav widget | `lib/core/widgets/bottom_nav/mediboy_bottom_nav.dart` |
| Address onboarding | `lib/features/address/presentation/address_onboarding_page.dart` |
| Guest address form | `lib/features/address/presentation/add_address_sheet.dart` |
| Startup gate | `lib/features/address/presentation/startup_gate.dart` |
| Design tokens | `lib/core/theme/` (`app_colors.dart`, `app_typography.dart`, `app_spacing.dart`) |
| Design system doc | `design.md` (single source of truth for all tokens) |

---

## 1. Authentication & Location Selection Flow

### 1.1 Guest (Not Logged In) — Location Capture Modal

**Trigger condition:** App launch when `authStateProvider` status is **not** `AuthStatus.authenticated`
(i.e., `guestNoAddress`, `guestWithAddress`, or `unknown`).

**Implementation notes:**

- **Do NOT** navigate away from `HomePage` / show a separate page.
  Show the modal **as an overlay** on top of the Home Screen using `showDialog` or a `Stack`-based barrier so the home content remains visible behind a blur (`BackdropFilter` with `ImageFilter.blur`).
- **No close/dismiss (X) button.** The only way to dismiss is completing the form and tapping "Save & Continue".
- **Required fields — all 5 must be non-empty before the primary button is enabled:**
  1. Division (dropdown — use `addressCascadeProvider`)
  2. District (dropdown — cascades from Division)
  3. Thana (dropdown — cascades from District)
  4. Area (dropdown — cascades from Thana)
  5. Pickup Point / Drop Point (free-text `AppTextField`)
- **Do NOT collect:** Full Name or Contact Number in this modal.
- **On Save:**
  1. Call `activeAddressProvider.notifier.saveNewAddress(...)` (local/`shared_preferences` only — no API).
  2. Dismiss the modal.
  3. Trigger a refresh of home content (`ref.invalidate(pharmaciesProvider)` + `ref.invalidate(popularProductsProvider)`).

**Validation:** Button stays disabled until all 5 fields are filled. Show inline error text if user taps "Save" without completing.

---

### 1.2 Authenticated User — Active Address Selector

**UI:** `DeliveryAddressesSheet` bottom modal (already exists at `lib/features/address/presentation/delivery_addresses_sheet.dart`).

**Data source:** Live saved-address list from API #24 through `savedAddressesProvider` (display at most 3 addresses).

**Behaviour:**
- List/carousel of saved addresses; tapping one calls API #27 through `activeAddressProvider.notifier.setActive(...)`, then reloads APIs #24 and #28.
- After switching the active address, invalidate `pharmaciesProvider` and `popularProductsProvider` to re-render home content with new zone data.
- Name and Contact Number are pre-filled from the authenticated API session (`authStateProvider.state.user`).

---

## 2. Authentication Forms

### 2.1 Sign-Up (`RegisterPage` — `lib/features/auth/presentation/register_page.dart`)

| Field | Type | Notes |
|---|---|---|
| Full Name | `AppTextField` | Required |
| Contact Number | `AppTextField` (phone keyboard) | Required |
| Password | `AppTextField` (obscured) | Required |

- On submit, call the live registration flow through `authStateProvider.notifier.register(...)`.
- Persist the returned authenticated token/profile using the existing secure session store.
- On success -> `context.goNamed(RouteNames.home)`.

### 2.2 Sign-In (`LoginPage` — `lib/features/auth/presentation/login_page.dart`)

| Field | Type | Notes |
|---|---|---|
| Contact Number | `AppTextField` (phone keyboard) | Required |
| Password | `AppTextField` (obscured) | Required |

- Call the live login flow through `authStateProvider.notifier.login(phone, password)`.
- On success -> persist the API token/profile and synchronize any guest address -> `context.goNamed(RouteNames.home)`.
- On failure -> display `authState.errorMessage` inline (already wired).

---

## 3. Home Screen UI/UX Revisions (`home_page.dart`)

### 3.1 Search Bar & Top App Bar (`MediboyHeader`)

- Search bar container background: **`#FFFFFF`** (white).
- Search icon color: **Navy Blue** (`AppColors.primary` = `#001B50`).
- Ensure the header uses the design system tokens — do not hardcode color values.

---

### 3.2 "How to Order" Video Card (`_HowToBanner`)

**Current state:** Static card with `assets/images/image.png` placeholder and play button.

**Required changes:**

1. Replace the placeholder background image with the **brand mascot graphic** (transparent PNG/SVG asset, to be placed at `assets/images/mascot.png` or `assets/images/mascot.svg`).
2. Wrap the card in a `GestureDetector`. On tap -> open an **in-app modal** (`showDialog` or bottom sheet) containing an embedded YouTube player.
3. Use the `youtube_player_flutter` package (add to `pubspec.yaml` if not present). Video must play **inline inside the modal** — never redirect to an external YouTube app.
4. Add the YouTube video ID to a constant (e.g., `const kHowToOrderVideoId = 'YOUR_VIDEO_ID_HERE'`) in `home_page.dart` or a config file.

**Package to add to `pubspec.yaml`:**
```yaml
dependencies:
  youtube_player_flutter: ^8.1.2
```

---

### 3.3 Support & Service Actions (`_QuickActions`)

**Current state:** 4-item row (Upload Prescription, Order Support/WhatsApp, Query Support, Track My Order).

**Required changes:**
- **Remove "Track My Order"** from the quick-actions row (reduce to 3 items).
- Keep: Upload Prescription, Order Support (Call/WhatsApp), Query Support.
- Keep the **static grid/row layout** — do NOT convert to a swipeable carousel.
- Replace any bitmap/raster icon files with **vector SVG icons** (already using `flutter_svg` + `SvgPicture.asset`). Verify all 3 icons are proper SVG files in `assets/icons/`.
- The 3 remaining items must fill the row evenly (use `Expanded` on each).

---

### 3.4 Horizontal Content Lists (Pharmacies & Products)

**Nearest Pharmacies (`_PharmacyCards` -> `_PharmacyCardTile`):**
- Convert from a fixed 3-column `Row` to a **horizontal `ListView` / `PageView`** so it is swipeable left-to-right.
- Increase card `width` to at least `160dp` and `height` of the image area to at least `100dp`.
- Increase pharmacy name font to `12sp` bold, address/hours to `10sp`.

**Popular Products (`_PopularProducts` -> `_PopularProductTile`):**
- Same conversion: fixed 3-column `Row` -> horizontal `ListView` swipeable left-to-right.
- Increase card height to at least `200dp`.
- Increase product name font to `11sp` bold, form/category label to `10sp`.
- Price label: `12sp` bold (`AppColors.primary`).

Both lists remain populated from their existing providers (`pharmaciesProvider`, `popularProductsProvider`) using live Mediboy API data.

---

### 3.5 Value Proposition Badges (`_BenefitsStrip`)

**Current state:** 4 items in a navy row:
1. Biggest Supply of Medicines
2. Licensed Pharmacies
3. **Best Price** <- REMOVE
4. Delivered in 45 min.

**Required changes:**
- **Remove "Best Price"** item entirely.
- Keep exactly **3 items**:
  1. Biggest Supply of Medicine
  2. 100% Licensed Pharmacy (update label text)
  3. 45-Minute Delivery (update label text)
- The 3 remaining cards must **fill the row evenly** (use `Expanded` or `Flexible` with equal `flex`).
- Enlarge text from `8sp` to **`10sp`** bold, icon size from `20dp` to **`24dp`**.

---

### 3.6 Bottom Navigation Bar — Guest vs. Logged-In Visual State

**File:** `lib/core/widgets/bottom_nav/mediboy_bottom_nav.dart`

**Current state:** Navy blue bar, all icons white. Profile tab icon: `Icons.person_outline_rounded`, label "Profile".

#### Base Styling (both states)
- Bar background: **solid `#FFFFFF`** (white) — change from current `AppColors.primary` navy.
- **Active tab:** Navy Blue icon (`AppColors.primary`) + bold label.
- **Inactive tab:** Muted gray icon + regular label (e.g., `Color(0xFF94A3B8)`).
- Top border: `1dp` solid `AppColors.border` (`#E2E8F0`).

#### Logged-In State (visual only)
- Profile/Account tab shows filled account icon: `Icons.person_rounded`.
- Label: **"Profile"**.
- No dot badge on Profile tab.

#### Guest State — all three cues are REQUIRED
Apply these simultaneously when `!showAuthenticatedBadges` (user is not logged in):

1. **Outline/unfilled icon:** Use `Icons.person_outline_rounded` for the Profile tab icon.
2. **Label change:** Display **"Sign In"** instead of "Profile" / "Account".
3. **Badge indicator:** Show a small `8dp` colored dot (e.g., `Color(0xFFE11D48)` red) positioned top-right of the Profile icon using `Positioned` inside a `Stack`. Always visible for guests — distinct from numeric count badge.

**Optional secondary guest cues (implement if feasible):**
- Apply a thin dashed or muted top border on the nav bar for guests.
- Reduce opacity of non-essential tabs (Cart, Orders, Offers) to ~`0.5` for guests.

#### Tap Behaviour (Guest Profile Tab)
- Tapping the Profile/Account tab while **not logged in** -> navigate to `RouteNames.login`.
- Tapping while **logged in** -> navigate to `RouteNames.profile` (existing behaviour).
- Update the `_navigate` helper in `home_page.dart`:

```dart
void _navigate(BuildContext context, int index, bool isAuthenticated) {
  if (index == 4 && !isAuthenticated) {
    context.goNamed(RouteNames.login);
    return;
  }
  final routes = [
    RouteNames.home,
    RouteNames.cart,
    RouteNames.orders,
    RouteNames.offers,
    RouteNames.profile,
  ];
  context.goNamed(routes[index]);
}
```

Pass `isAuthenticated` from `authStateProvider` wherever `MediboyBottomNav.onTap` is wired.

---

## 4. General Implementation Rules

### 4.1 Live Mediboy API Integration
- Use the existing API service/repository boundaries for public and authenticated data.
- Authenticated address, cart, pharmacy availability, delivery quote, wallet, prescription, and order data must come from the live API.
- Guest pre-login addresses remain in `shared_preferences` until successful post-login synchronization.
- On required authenticated API failure, show a clear error with Retry and block the dependent action. Never substitute mock/local business data.
- Preserve the documented request/response structure; do not change the backend or database schema.

### 4.2 Design Token Compliance
- **Always** use tokens from `lib/core/theme/app_colors.dart`, `app_typography.dart`, and `app_spacing.dart`.
- Never hardcode color hex values or font sizes inline in widgets — reference the token constants.
- If a new token is needed (e.g., a guest-indicator color), add it to `app_colors.dart` with a descriptive name and a comment.

### 4.3 State Management
- Use `flutter_riverpod` (`ConsumerWidget` / `ConsumerStatefulWidget`) for all reactive state.
- `authStateProvider` -> `AuthStatus` enum (`unknown | guestNoAddress | guestWithAddress | authenticated`).
- `activeAddressProvider` -> currently active `AddressModel?` (guest local storage or authenticated API #28).
- `savedAddressesProvider` -> authenticated saved-address list from API #24.
- `addressCascadeProvider` -> manages Division/District/Thana/Area cascade dropdown state.

### 4.4 SVG Icons
- Use `flutter_svg` (`SvgPicture.asset(...)`) for all quick-action icons.
- All SVG files go in `assets/icons/`. Ensure they are declared in `pubspec.yaml` under `flutter: > assets:`.
- Standard icon size: `24dp` (or `25dp` for quick-action row to match current sizing).

### 4.5 Navigation
- Use `go_router` (`context.goNamed(...)` / `context.pushNamed(...)`).
- Route name constants are in `lib/app/router/route_names.dart`.
- **Do not** use `Navigator.push` for new routes; use go_router exclusively.

### 4.6 Modal / Bottom Sheets
- All modals use `AppModalSheet.show(...)` from `lib/core/widgets/app_modal_sheet.dart`.
- Guest location modal is an **exception** — use `showDialog` or a `Stack` overlay with `BackdropFilter` blur so the Home Screen stays visible behind it.
- Modal slide animation: 250ms, `Curves.easeOutCubic` (as defined in `design.md` section 6).

### 4.7 YouTube Player
- Add `youtube_player_flutter` to `pubspec.yaml` dependencies.
- Use `YoutubePlayerController` with `autoPlay: true` and `mute: false`.
- Wrap the player in a dialog/bottom-sheet; dispose the controller in the widget's `dispose()`.
- Never open the YouTube app externally.

### 4.8 Code Style
- Follow existing file/class naming conventions (snake_case files, PascalCase classes).
- Private widget classes use underscore prefix (`_QuickActions`, `_HowToBanner`, etc.).
- Keep widget classes small and focused; extract sub-widgets as private classes when a build method exceeds ~60 lines.
- Preserve all existing comments and docstrings unrelated to your changes.

---

## 5. Verification Checklist

Before marking any task complete, confirm:

- [ ] Guest modal appears over Home Screen (blurred background) with no X button.
- [ ] All 5 address fields (Division -> District -> Thana -> Area -> Pickup Point) are required; button disabled until all filled.
- [ ] Name and Contact Number are NOT collected in the guest modal.
- [ ] Saving address persists to local storage and dismisses the modal.
- [ ] Logged-in address selector shows up to 3 saved addresses; switching active address refreshes home content.
- [ ] Search bar has white background, navy search icon.
- [ ] "How to Order" card taps open in-app YouTube modal (no redirect).
- [ ] Quick-actions row shows exactly 3 items (no "Track My Order"); static layout.
- [ ] Pharmacy and Product lists are horizontal swipeable (not fixed 3-column rows); cards are larger.
- [ ] Benefits strip shows exactly 3 badges ("Best Price" removed); text/icons enlarged.
- [ ] Bottom nav bar has white background, navy active tab, gray inactive tabs.
- [ ] Guest Profile tab: outline icon + "Sign In" label + red dot badge.
- [ ] Tapping Profile tab as guest -> navigates to login screen.
- [ ] Logged-in Profile tab: filled icon + "Profile" label + no dot badge.
- [ ] No hardcoded hex values in widget files (all via `AppColors.*` tokens).
- [ ] Authenticated address/cart/pharmacy/delivery/wallet/prescription/order flows use the live Mediboy API.
- [ ] Required authenticated API failures show a clear Retry action and never fall back to mock/local business data.
