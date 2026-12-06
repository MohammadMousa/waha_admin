<p align="center"><img src="docs/icon/waha_admin_512.png" width="120" alt="Waha Admin"></p>

# Waha Admin

Browser-based admin dashboard for the [Waha](../waha) kiosk platform. Built with Flutter Web, it manages the full lifecycle of a multi-store self-service kiosk network — from catalog and pricing to marketing content, reporting, and Odoo ERP integration.

---

## Demo video

[![Waha Admin demo video](https://img.youtube.com/vi/Q9kyUXHV3BU/maxresdefault.jpg)](https://youtu.be/Q9kyUXHV3BU)

## Screenshots

### Dashboard
Revenue and order cards with trends, an overview per kiosk and revenue charts.

![Dashboard](docs/screenshots/dashboard.jpg)

### Orders
Order table with filters for branch, kiosk, status, payment type and date range, with CSV and PDF export.

![Orders](docs/screenshots/orders.jpg)

### Products
Catalog grid with category, status and store filters. Products have bilingual names, prices, images and categories.

![Products](docs/screenshots/products.jpg)

### Charts
Configurable reporting canvas (hourly, daily, monthly, performance) with line, bar and pie charts.

![Charts](docs/screenshots/charts.jpg)

### Advertisements
Kiosk slideshow images in a drag-to-reorder grid.

![Advertisements](docs/screenshots/advertisements.jpg)

### Offers
Percentage offers on products and categories with date ranges.

![Offers](docs/screenshots/offers.jpg)

### Coupons
Coupon codes with minimum order and usage limits.

![Coupons](docs/screenshots/coupons.jpg)

### System audit
A log of who changed what and when.

![System audit](docs/screenshots/audit.jpg)

### Mobile
The dashboard adapts to a phone.

<img src="docs/screenshots/mobile-dashboard.jpg" width="260">

---

## Features

**Reporting**
- Live dashboard: today's revenue/orders, totals, per-kiosk averages, sparklines, rolling revenue and monthly bar charts
- Orders table: multi-filter (branch, kiosk, status, payment, sync, date range), pagination, CSV + PDF export
- Products sales: per-product revenue breakdown, sortable columns
- Charts: on-demand generation per report group, multiple chart types, configurable layout, fullscreen popup

**Catalog**
- Products: create / edit with bilingual names, pricing, category, images (camera / gallery / files manager)
- Categories: bilingual name + image

**Administration**
- Stores: multi-store hierarchy — create branches under the parent store
- Accounts: user and role management
- Payment Methods: Stripe, MyFatoorah, terminal
- Receipt Info: customize receipt header and footer
- Files Manager: resource explorer scoped to the global store

**Marketing**
- Advertisements: drag-to-reorder kiosk slideshow, rename via dialog, per-card preview, kiosk-size HTML preview
- Pages: HTML landing page editor for kiosk screens, in-app kiosk preview
- Offers: percentage offers on products and categories, with date ranges
- Coupons: coupon codes with minimum order, usage limits and validity dates

**Integrations**
- Odoo: incremental catalog pull (categories + products), order sync queue with push
- Sync Logs: full integration activity trail

**System**
- Audit: a history of who changed what and when (offers, coupons, roles, settings)
- Phone layout: the dashboard and main screens adapt to a mobile browser

---

## Tech stack

| Layer | Technology |
|---|---|
| UI | Flutter Web (Dart 3) |
| State | Provider |
| HTTP | `package:http` |
| Charts | `fl_chart` |
| Backend | Spring Boot — see [`../waha`](../waha) |

---

## Running locally

**Prerequisites**
- Flutter SDK ≥ 3.44 (`flutter --version`)
- Chrome
- Waha backend running on port **8081** — see [`../waha/README.md`](../waha/README.md)

**Start the dev server**

```bash
flutter pub get
flutter run -d chrome --web-port=3001
```

The app opens at `http://localhost:3001`. Hot reload is active — changes to Dart files apply instantly.

**Custom backend URL**

```bash
flutter run -d chrome --web-port=3001 \
  --dart-define=API_BASE_URL=https://your-backend.example.com
```

**Production build**

```bash
flutter build web --dart-define=API_BASE_URL=https://your-backend.example.com
# Output: build/web/
```

---

## Project structure

```
lib/
  config/          # AppConfig (API base URL via --dart-define)
  models/          # Data classes (Store, Product, Order, …)
  router/          # Route constants and MaterialApp routing
  screens/         # One file per screen
  services/        # ApiClient — all HTTP calls
  state/           # AuthState (Provider)
  widgets/         # Shared widgets (AdminSidebar, ProductImage, …)
web/               # index.html and Flutter web bootstrap
docs/
  screenshots/     # UI screenshots used in this README
```
