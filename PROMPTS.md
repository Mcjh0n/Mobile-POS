# Motor Parts POS: Codex Prompt Pack

How to use:
1. Save Prompt 0 as `AGENTS.md` in the project root.
2. Paste ONE task prompt at a time (Task 1 to Task 7).
3. After each task: run `flutter analyze`, test on your phone, then commit.
4. If Codex goes off track, say: "Only do Task N. Don't touch other features."

---

## Prompt 0: Project rules (save as AGENTS.md)

```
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
```

---

## Task 1: Foundation, database, login

```
Task 1: Foundation.
- Set up theme, router, Riverpod, and the folder structure.
- Create the drift DB: users, products (name, barcode unique, category,
  cost, price, stock, low_stock_level), sales, sale_items, stock_logs,
  settings (shop name, address, receipt footer, printer, auto_print).
- Seed a default admin (PIN 1234) and force a PIN change on first login.
- Login screen: pick user, PIN keypad (4 digits), wrong-PIN handling.
- Session provider holding the current user and role.
- Bottom nav: Cashier, Inventory, Sales, Settings (placeholder screens).
- Header shows shop name from settings.
Done when: I can log in as admin, see the tabs, and log out.
```

## Task 2: Inventory

```
Task 2: Inventory.
- List with search by name or barcode, and a "Low stock only" filter.
- Admin: Add/Edit product form (barcode scan button), Delete with a
  confirmation dialog, Import Excel (columns: name, barcode, category,
  cost, price, stock, low_stock_level; show a preview and error rows
  before saving; update existing rows by barcode).
- Cashier: view only, no cost price shown, no edit/delete/import.
- Low stock items show a "LOW" label (not color only).
- Stock edits write stock_logs with user and reason.
Done when: all of the above works for both roles.
```

## Task 3: Cashier and checkout

```
Task 3: Cashier.
- Search by name/barcode and a camera barcode scanner (continuous
  add on scan, beep or vibrate).
- Cart with +/- qty, remove item, block qty above stock.
- Discount (cashier needs admin PIN), total, cash received, change.
- Checkout in one transaction: save sale and sale_items, reduce stock,
  write stock_logs. Checkout must work even with no printer.
- After payment, show a success screen with Print, Skip, and Share
  receipt (PDF or image).
Done when: a sale reduces stock correctly and appears in the DB.
```

## Task 4: Bluetooth receipt printer

```
Task 4: Bluetooth receipt printer (58mm ESC/POS).
- Request the Android 12+ Bluetooth permissions properly.
- Settings > Printer: status, add/pair a printer, list paired printers,
  Connect, Test print. Cashier can only use Test print and Connect.
- Auto-reconnect to the last printer on app start.
- Receipt: shop name, address, date, cashier, items, total, cash,
  change, footer.
- If no printer is connected at checkout, show: Connect printer /
  Skip / Share. Printing failure must never lose the sale (show Retry).
- Setting: Auto-print receipt on/off.
Done when: test print and a real receipt print on my printer.
```

## Task 5: Sales

```
Task 5: Sales.
- Tabs: Daily, Weekly, Monthly, Total with totals and transaction count.
- Bar chart (fl_chart) for the last 7 days / weeks / months.
- Transaction list with detail view and Reprint.
- Admin: Export Excel (summary + transactions) and Void/Refund with
  admin PIN (restores stock and logs it).
- Cashier: view only, no export, no void.
Done when: the numbers match the sales I created in Task 3.
```

## Task 6: Settings, users, backup

```
Task 6: Settings and Backup.
- Settings screen: logged-in user card, Shop info (admin edit),
  Printer, Auto-print, Backup, Users, Change user (returns to
  login; confirm first if the cart is not empty).
- Users (admin): add/edit cashier, reset PIN, deactivate.
- Backup (admin): save the SQLite file to a chosen folder, send via
  email/share, Restore from file with a warning and admin PIN, then
  restart the app state safely. Validate the file before restoring.
Done when: backup, wipe data, restore brings everything back.
```

## Task 7: Final review and polish

```
Task 7: Review the whole app against AGENTS.md.
List any place where a cashier can reach an admin-only function, fix
it, and add tests for role guards, checkout stock changes, and Excel
import. Then fix analyze warnings and empty or error states.
```

---

## Tips
- After each task, ask Codex to run the app and tell you what it tested. Then test it yourself.
- Test the Bluetooth printer on a real Android phone, not an emulator.
- Change the default admin PIN (1234) right after the first login.
- Later ideas: close shift / end-of-day report, motor-specific fields (brand, compatible model, shelf location).
