# 💊 Mediboy

> **Mobile-First Pharmacy Ordering Application** built with **Flutter**, **Riverpod**, and **GoRouter**.

Mediboy provides a seamless digital pharmacy experience for ordering medicines, healthcare products, uploading prescriptions, and tracking deliveries in real time with localized address management.

---

## 🌟 Key Features

- 📍 **Location-First Startup Flow**: Customer specifies a complete delivery address to unlock the main store experience.
- 🔐 **Guest & Customer Authentication**: Guests can browse products and pharmacies, and quickly authenticate via phone number and password from the home header.
- 💊 **Product Catalog & OTC Medicine**: Browse medicines with OTC badges, dosage info, generic names, and pricing with MRP strikethroughs.
- 🏪 **Pharmacy Discovery**: Locate nearby partner pharmacies, complete with ratings, address info, ETA delivery badges, and operational hours.
- 🗺️ **Cascading Location Selector**: Dynamic 4-tier location selector (Division ➔ District ➔ Thana ➔ Area) in a modal bottom sheet.
- 📦 **5-Step Live Order Tracking**: Visual progress stepper supporting order lifecycle (`Pending` ➔ `Confirmed` ➔ `On the Way` ➔ `Delivered` / `Cancelled`).
- 📑 **Prescription Management**: Upload prescriptions for professional pharmacist review and processing.
- 🎨 **Design System Showcase**: Built-in design system showcase screen to audit color tokens, typography scales, buttons, pills, and steppers.

---

## 🎨 Design System & Token Specification

Mediboy adheres to a single source of truth design system (`design.md`):

### Color Tokens
- **Primary Navy**: `#001B50` (Header, navigation, primary actions)
- **Secondary Sky**: `#0EA5E9` (Highlights, secondary tags)
- **Accent Amber**: `#F59E0B` (Ratings, promos, star highlights)
- **Semantic Status Pairs**: Matched background tint and foreground text colors for `statusPending`, `statusConfirmed`, `statusOnTheWay`, `statusDelivered`, and `statusCancelled`.

### Spacing & Geometry
- **4pt Spacing Scale**: `xs` (4dp), `sm` (8dp), `md` (12dp), `lg` (16dp), `xl` (24dp), `xxl` (32dp)
- **Corner Radius**: `radiusSm` (6dp), `radiusMd` (10dp), `radiusLg` (16dp), `radiusModal` (20dp top), `radiusFull` (999dp)

---

## 📁 Architecture & Folder Structure

The project follows a feature-first modular architecture clean directory layout:

```
lib/
├── app/                      # App root widget & GoRouter router definition
│   ├── app.dart
│   └── router/               # AppRouter navigation configuration
├── core/                     # Shared design system, global providers & widgets
│   ├── providers/            # Location, user session, cart state providers
│   ├── theme/                # AppColors, AppTypography, AppTheme definitions
│   ├── utils/                # Constants and formatting helpers
│   └── widgets/              # Reusable UI components (StatusPill, StatusStepper, etc.)
└── features/                 # Modular feature domains
    ├── address/              # Address sheet, cascading location picker
    ├── auth/                 # Customer login & authentication state
    ├── cart/                 # Cart items & checkout summary
    ├── home/                 # Home page, category chips, banner section
    ├── orders/               # Order history & detail pages with 5-step stepper
    ├── pharmacy/             # Pharmacy directory & pharmacy details
    ├── prescriptions/        # Prescription upload & status review
    ├── product/              # Product details & catalog grid
    ├── profile/              # User profile & saved locations
    └── design_system_showcase/ # Visual token & component auditor
```

---

## 🚀 Getting Started

### Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install) (`^3.8.0`)
- Dart SDK (`^3.8.0`)

### Installation & Run

1. Clone the repository:
   ```sh
   git clone https://github.com/akhlak007/mediboy.git
   cd mediboy
   ```

2. Install dependencies:
   ```sh
   flutter pub get
   ```

3. Launch the application:
   ```sh
   flutter run
   ```

---

## 🧪 Verification & Testing

Run static code analysis:
```sh
flutter analyze
```

Run test suite:
```sh
flutter test
```

---

## 📄 License

This project is proprietary software created for Mediboy Pharmacy Ordering Platform. All rights reserved.
