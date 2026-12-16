# Hmart (Hostel Mart)

A production-ready Flutter Android quick-commerce application for college hostel students across **Blocks A through F**.

## Features

1. **Customer Storefront (Default Home)**
   - Browse 36 pre-seeded shelf-stable SKUs across **Maggi & Noodles**, **Snacks ₹10+**, **Biscuits**, and **Hostel Essentials**.
   - Search bar + category/restock filter chips (`All`, `Mid-Week Restock`, `Maggi & Noodles`, `Snacks ₹10+`, `Biscuits`, `Hostel Essentials`).
   - Clear stock badges:
     - **Ready Now** (`in_stock`, green)
     - **Mid-Week Restock** (`mid_week`, amber — pre-bookable into cart)
     - **Sold Out** (`sold_out`, grey — `+ ADD` disabled)
   - Cart bottom bar & bottom sheet with `+` / `−` quantity steppers, dynamic delivery fee (**₹10** below ₹99, **FREE** at ₹99+), and **Place Order via WhatsApp** (`https://wa.me/...`).
   - Strictly hides wholesale buy costs, margins, and owner controls from customers.

2. **Owner Admin Dashboard (Hidden Behind PIN `2027`)**
   - Discreet access: **Long-press** the `Hmart` header badge, or tap the top-right settings/tune button and select **Owner Mode**.
   - **KPI Row:** Wholesale Buy Cost (₹), Expected Sell Value (₹), Est. Gross Profit (₹), and Gross Margin (%).
   - **Stock & Restock Manager:** Filter by category/status, edit buy cost / sell price / buy qty, switch status (`Ready Now` / `Mid-Week Restock` / `Sold Out`), add/delete SKUs, and export/share a **CSV Wholesale Buy List**.
   - **Orders Tab:** View incoming student orders (name, block, room, items, total) and toggle status (`Pending` ↔ `Delivered`).

3. **Real-Time Sync + Instant Local Fallback**
   - **With Supabase keys:** Streams real-time product & order updates across all installed APKs (`supabase/schema.sql`).
   - **Without Supabase keys:** Automatically runs on an offline `SharedPreferences`-backed repository pre-seeded with all 36 SKUs so the app works immediately on launch.

---

## Project Structure

- `lib/core/config/app_config.dart` — Build-time `--dart-define` configuration, delivery fee rules, and hostel block list.
- `lib/models/` — `Product`, `CartItem`, `HostelOrder`.
- `lib/data/seed_catalog.dart` — All 36 pre-seeded hostel SKUs.
- `lib/repositories/` — `MartRepository`, `SupabaseMartRepository`, `LocalMartRepository`.
- `lib/state/mart_store.dart` — Reactive store for storefront, cart, KPIs, and orders.
- `lib/services/` — `WhatsAppService` (`url_launcher`) and `CsvExportService` (`path_provider` + `share_plus`).
- `lib/ui/customer/` — `StorefrontScreen` and `CartCheckoutSheet`.
- `lib/ui/owner/` — `OwnerPinDialog` and `OwnerAdminScreen`.
- `supabase/schema.sql` — Supabase tables, triggers, Realtime publication, and RLS policies.
- `android/app/build.gradle` — Configured with `applicationId = "com.mitaliindustries.petpooja"`.
- `android/app/src/main/AndroidManifest.xml` — App label `Hmart` and `<queries>` for `https://wa.me`.

---

## Supabase Setup (Optional for Multi-Device Live Sync)

1. Create a free project at [supabase.com](https://supabase.com).
2. Open the **SQL Editor** in your Supabase dashboard and run the contents of [`supabase/schema.sql`](supabase/schema.sql).
3. Copy your **Project URL** and **Anon Public Key** from **Project Settings → API**.
4. When the app first launches with Supabase configured, it automatically seeds the 36 catalog SKUs if the `products` table is empty.

---

## Step-by-Step APK Build Instructions

### Prerequisites
- [Flutter SDK](https://docs.flutter.dev/get-started/install) (`>= 3.3.0` Dart SDK)
- Android Studio / Android SDK (API 34+ platform & build-tools) + Java 17

### 1. Fetch Dependencies
```bash
cd petpooja_hostel_mart
flutter pub get
```

### 2. Verify Tests & Static Analysis
```bash
flutter analyze
flutter test
```

### 3. Build Release APK

**Option A — Connected to Supabase + Your WhatsApp Number (Recommended for Hostel Deployment):**
```bash
flutter build apk --release \
  --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=YOUR_SUPABASE_ANON_KEY \
  --dart-define=OWNER_WHATSAPP=919876543210 \
  --dart-define=OWNER_PIN=2027
```

**Option B — Quick Offline Demo APK (Uses Local Fallback Catalog):**
```bash
flutter build apk --release \
  --dart-define=OWNER_WHATSAPP=919876543210
```

### 4. Share the APK
The compiled Android installer will be generated at:
```
build/app/outputs/flutter-apk/app-release.apk
```
Share `app-release.apk` directly in your hostel WhatsApp group for students across Blocks A–F to install.
