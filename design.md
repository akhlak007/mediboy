# Mediboy Design System (`design.md`)

This document is the **Single Source of Truth** for the Mediboy Flutter application. Every color, typography style, spacing value, component spec, and animation standard across all screens must reference the tokens defined below.

---

## 1. Brand & Color Tokens

### 1.1 Brand Palette
| Token Name | Hex Code | Usage |
| :--- | :--- | :--- |
| `primary` | `#001B50` | Navy headers, navigation, primary buttons, active items |
| `primaryHover` | `#00143D` | Pressed state for primary buttons and interactive elements |
| `primaryLight` | `#EAF1FF` | Background tint for active chips, search inputs, selected cards |
| `secondary` | `#0EA5E9` | Secondary highlights, info tags, badge accents |
| `secondaryLight` | `#E0F2FE` | Background tint for secondary indicators |
| `accent` | `#F59E0B` | Ratings, promo badges, star highlights |
| `accentLight` | `#FEF3C7` | Rating tag background tint |

### 1.2 Status Color Pairs (Semantic)
*Rule: Status icon background and icon/text color MUST always use these matched pairs.*

| Status Token | Background Tint (`bg`) | Text & Icon (`foreground`) | Usage |
| :--- | :--- | :--- | :--- |
| `statusPending` | `#FEF3C7` (Amber 100) | `#D97706` (Amber 700) | Order pending approval/processing |
| `statusConfirmed` | `#DBEAFE` (Blue 100) | `#2563EB` (Blue 600) | Order confirmed by pharmacy |
| `statusOnTheWay` | `#E0E7FF` (Indigo 100) | `#4F46E5` (Indigo 600) | Order out for delivery (45 min ETA) |
| `statusDelivered` | `#D1FAE5` (Emerald 100)| `#059669` (Emerald 600)| Order successfully delivered |
| `statusCancelled` | `#FEE2E2` (Red 100) | `#DC2626` (Red 600) | Order cancelled |
| `statusProcessing` | `#F3E8FF` (Purple 100) | `#9333EA` (Purple 600) | Prescriptions under review |

### 1.3 Payment Status Tokens
| Payment Status Token | Background Tint (`bg`) | Text Color (`foreground`) | Usage |
| :--- | :--- | :--- | :--- |
| `payPaid` | `#D1FAE5` | `#059669` | Payment complete |
| `payPartial` | `#FEF3C7` | `#D97706` | Advance paid, balance pending |
| `payPending` | `#FFEDD5` | `#EA580C` | Payment pending cash on delivery |
| `payFailed` | `#FEE2E2` | `#DC2626` | Payment failed |
| `payCancelled` | `#F3F4F6` | `#6B7280` | Payment request cancelled |
| `payRefunded` | `#E0E7FF` | `#4F46E5` | Refund processed to wallet |

### 1.4 Payment Method Tokens
| Method Token | Background Tint (`bg`) | Text & Icon (`foreground`) | Usage |
| :--- | :--- | :--- | :--- |
| `methodCash` | `#F3F4F6` | `#374151` | Cash on Delivery badge |
| `methodPrepaid` | `#EEF2FF` | `#5844D5` | Online payment / Prepaid badge |

### 1.5 Neutral Scale & Backgrounds
| Token Name | Hex Code | Usage |
| :--- | :--- | :--- |
| `background` | `#F8FAFC` | App page background |
| `surface` | `#FFFFFF` | Cards, modals, top bar, bottom bar surface |
| `surfaceSecondary`| `#F1F5F9` | Input field fill, disabled state background |
| `textPrimary` | `#0F172A` | Main headers, product titles, key values |
| `textSecondary` | `#64748B` | Subtitles, generic drug names, addresses, timestamps |
| `textMuted` | `#94A3B8` | Placeholders, disabled text, MRP strikethrough |
| `border` | `#E2E8F0` | Card outlines, input borders, divider lines |
| `borderFocus` | `#001B50` | Focused input border |

---

## 2. Typography Scale

Font Family: **Inter / Roboto** (System fallback font with full support for currency `৳`).

| Style Token | Size (sp) | Weight | Line Height | Letter Spacing | Usage |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `h1` | 24 | Bold (700) | 32 | -0.5 | Main section title, onboarding headers |
| `h2` | 20 | Bold (700) | 26 | -0.3 | Page titles, modal sheet titles |
| `h3` | 18 | SemiBold (600)| 24 | -0.2 | Card section headers, order number |
| `h4` | 16 | SemiBold (600)| 22 | 0.0 | Product names, pharmacy names |
| `bodyLarge` | 16 | Regular (400) | 24 | 0.0 | Long descriptions, disclaimer body |
| `bodyMedium` | 14 | Regular (400) | 20 | 0.0 | Default form text, order details, list subtitles |
| `bodySmall` | 12 | Regular (400) | 16 | 0.0 | Helper text, secondary specs, generic drug name |
| `caption` | 11 | Medium (500) | 14 | 0.2 | Timestamps, badge labels, ETA notes |
| `button` | 14 | SemiBold (600)| 18 | 0.1 | Primary & outline button text |
| `priceMain` | 16 | Bold (700) | 20 | 0.0 | Main price display (e.g. `৳ 7.00`) |
| `priceMRP` | 12 | Regular (400) | 16 | 0.0 | Strikethrough price display (e.g. `MRP ৳ 10.00`) |
| `pillLabel` | 11 | SemiBold (600)| 14 | 0.1 | Status pills, payment status chips |

---

## 3. Spacing, Radius & Elevation System

### 3.1 Spacing Scale (4pt Grid)
| Token | Value (dp) | Usage |
| :--- | :--- | :--- |
| `spaceXs` | 4 | Micro padding inside pills, icon-to-text gap |
| `spaceSm` | 8 | Compact padding, internal element margins |
| `spaceMd` | 12 | Standard card inner padding, horizontal list gap |
| `spaceLg` | 16 | Screen edge padding, major card margins |
| `spaceXl` | 24 | Section spacing, top bar bottom offset |
| `spaceXxl` | 32 | Modal sheet top/bottom gap, empty state illustration offset |

### 3.2 Corner Radius Tokens
| Token | Value (dp) | Shape Description | Usage |
| :--- | :--- | :--- | :--- |
| `radiusSm` | 6 | Small rounded corners | Quantity stepper buttons, mini tags |
| `radiusMd` | 10 | Medium rounded corners | Buttons, input fields, dropdown triggers |
| `radiusLg` | 16 | Large rounded corners | Product cards, pharmacy cards, order cards |
| `radiusModal` | 20 (top only) | Sheet top corners | Bottom sheet modals (Add Address, Address List) |
| `radiusFull` | 999 | Pill/capsule shape | Status badges, category chips, count pills |

### 3.3 Elevation & Shadows
| Token | Offset & Blur | Opacity / Color | Usage |
| :--- | :--- | :--- | :--- |
| `elevationLow` | `0px 2px 8px` | `rgba(15, 23, 42, 0.04)` | Subtle product/pharmacy card elevation |
| `elevationMedium` | `0px 4px 16px` | `rgba(88, 68, 213, 0.08)` | Bottom navigation bar, floating action bar |
| `elevationModal` | `0px -4px 24px` | `rgba(15, 23, 42, 0.12)` | Bottom sheet modal backdrop & sheet shadow |

---

## 4. Component Anatomy & Specs

### 4.1 Top App Bar (Header & Location Selector)
- **Location Selector**: Header shows `Deliver To {Name}` + Area/Thana selector button with chevron down. Tapping opens `Delivery Addresses` modal.
- **Search Bar**: Rounded input pill (`radiusFull`) with left search icon, placeholder *"search medicine, healthcare, personal care"*, right trailing microphone or filter icon.
- **Cart Badge Icon**: Shopping cart icon top right with active count badge pill (`primary` fill, white text).

### 4.2 Status Stepper (5-Step Order Progress)
- **Steps**: `1: Pending` → `2: Confirmed` → `3: On the Way` → `4: Delivered` (with `Cancelled` as branch override).
- **Appearance**: Horizontal line connecting numbered/icon circles. Active steps use `primary` fill, completed steps use `statusDelivered` fill with checkmark, cancelled steps use `statusCancelled` fill with cross icon.
- **Text Labels**: Displayed under each step circle in `caption` font.

### 4.3 Order Card
- **Header**: Order `#123456` + Date & Time (`03 June 2026, 22:10:30`) + Status Pill (`statusConfirmed`).
- **Body**: Item count (`3 Items`) + Grand Total (`৳ 120.00`) + Payment Method badge (`Prepaid`).
- **Actions**: `View Details` (Primary outline button) and optional `Cancel Order` (Text button/Red tint if in cancellable state).

### 4.4 Pharmacy Card
- **Content**: Name (`MediPlus Pharmacy`), Rating badge (`★ 4.5`), Address (`BB. Road Dhaka Narayanganj Link Road`), Delivery ETA Pill (`45 min`), Opening Hours (`10 AM - 12 PM`).
- **Actions**: Location icon button.

### 4.5 Add New Address Bottom Sheet
- **Form Fields**:
  1. Full Name (`AppTextField`)
  2. Contact Number (`AppTextField` with `+880` prefix)
  3. Division Dropdown (`AppDropdown`)
  4. District Dropdown (Cascading: disabled until Division is selected)
  5. Thana Dropdown (Cascading: disabled until District is selected)
  6. Area Dropdown (Cascading: disabled until Thana is selected)
  7. Pickup Point / Describe Place (`AppTextField`)
  8. Extra Delivery Info (`AppTextField`, optional)
- **Footer**: Full width `Save Address` primary button.

### 4.6 Delivery Addresses List Sheet
- **Content**: Scrollable list of address cards. Active address gets an `Active` badge pill and indigo outline border.
- **Card Actions**: Set active radio check `✓`, Edit `✎`, Delete `🗑`.
- **Bottom Action**: Ghost border row `+ Add New Address`.

### 4.7 Product Card (Grid Item)
- **Badge**: `OTC Medicine` tag top left (`primaryLight` background, `primary` text).
- **Content**: Image placeholder/asset + Product Title (`Ace XR 30 mg`) + Form (`Tablet`) + Price (`৳ 7.00`).
- **Footer CTA**: Full width or corner `Add to Cart` button.

---

## 5. Iconography Rules
- **Library**: Phosphor Icons / Lucide SVG assets via `flutter_svg`.
- **Stroke & Size**: Standard icon size `20dp` or `24dp` with `1.5dp` line width.
- **Rule**: Status icons inside status pills MUST take their color directly from the status token's `foreground` value (e.g. `AppColors.statusConfirmedForeground`). Never hardcode hex values inside custom widgets.

---

## 6. Motion & Animation Standards
- **Modal Sheet Slide**: 250ms duration, `Curves.easeOutCubic` bottom-to-top transition.
- **Tab Transitions**: Fast 150ms cross-fade between main tabs.
- **Loading Skeleton**: Shimmer effect moving left-to-right (`surfaceSecondary` base color to `#FFFFFF` highlight) for skeleton cards and text blocks.

---

## 7. Responsive & Grid Rules
- **Base Width**: 375dp - 414dp (Mobile First).
- **Horizontal Screen Padding**: `16dp` (`spaceLg`).
- **Grid Gutter**: `12dp` (`spaceMd`) for 2-column product grids.
- **Safe Area**: Enforce top & bottom `SafeArea` across all pages.
