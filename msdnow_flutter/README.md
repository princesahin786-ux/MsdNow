# MsdNow Flutter MVP

A starter Android shopping app prototype for MsdNow. Includes Home, category browsing, product details, cart, a demo checkout, sample order tracking, and account screens.

## Run
1. Install Flutter SDK and Android Studio.
2. Extract this folder.
3. From this folder run `flutter pub get`.
4. Connect an Android phone with USB debugging enabled or start an emulator.
5. Run `flutter run`.

## Important prototype limitations
- Products and prices are sample data, not live supplier inventory or verified offers.
- Checkout is a local demo only. No real order is transmitted or stored.
- Online payment is a placeholder; no payment gateway is connected.
- No login, database, admin dashboard, rider panel, live GPS, notifications, or production security yet.
- Delivery dates and PIN-code serviceability must be confirmed operationally before showing promises to customers.

## Next production steps
Connect a secure backend/database, OTP authentication, supplier/admin order workflow, server-verified payment gateway, COD reconciliation, rider assignment, PIN-code serviceability, invoice/returns policy, and production testing.
