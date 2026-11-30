Project: Motor Parts POS (Flutter, Android first, offline-first).
Roles: admin (owner) and cashier only.

Stack: Riverpod, go_router, drift (SQLite), mobile_scanner,
print_bluetooth_thermal + esc_pos_utils_plus, excel, fl_chart,
file_picker, share_plus, path_provider, crypto (PIN hash).
Add packages with `flutter pub add` (latest versions, don't guess).

Structure: lib/core (db, theme, utils, auth), lib/features/<name>/
(data, domain, presentation): auth, cashier, inventory, sales,
printer, settings, backup.

Rules:
- Store money as integer centavos. Show as P1,234.00.
- Every stock change goes through one repository method inside a
  DB transaction and writes a stock_logs row.
- Hash PINs, never store plain text.
- Cashier never sees cost price and cannot add, edit, delete or
  import products, export Excel, or access backup/users.
  Enforce this in the router AND in the repositories/providers,
  not only by hiding buttons.
- Every screen shows the shop name in the header.
- UI: Material 3, large touch targets (44px+), line icons,
  accent color #C2410C, Filipino/English labels.
- Run `flutter analyze` after each task and fix all issues.
- Don't build features that I didn't ask for in the current task.
