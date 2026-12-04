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
  Filipino/English labels. Use the brand token below for redesign tasks.
- Run `flutter analyze` after each task and fix all issues.
- Don't build features that I didn't ask for in the current task.

## Redesign rules (apply to every R-task)

Scope
- UI and layout only. Never change business logic, the database schema,
  routes, permissions or security behavior. If a change would need that,
  stop and tell me.
- Keep Semantics labels, test keys and route names. When a test fails
  because the intended UI changed, update the test and list it in the
  report. Never delete or weaken a test to make it pass.
- Split any file over about 400 lines into small widgets as you touch it
  (cashier_screen, sales_screen, inventory_screen, audit_log_screen,
  settings_screen, product_editor, app_theme).
- One task per session. Run flutter analyze and the full flutter test at
  the end. Report the root cause of anything that broke and the files
  changed.

Visual language
- Friendly, rounded, readable. Brand color is ONE token (default
  #1452D4) so other store templates can change it. Light theme now; keep
  tokens structured so a dark theme can be added later.
- Cards are flat with a 1px border. Shadows only on hero cards. Sheets
  have 28px top radius. Buttons and chips are pills. Outlined 24px icons.
- Exactly one primary (filled) action per screen or sheet.
- Never show information by color alone: status chips always have an icon
  and text.

Layout and behavior
- 16px screen margins, 12px between cards, 24px between sections. Labels
  above fields (no floating labels). Long forms are full pages with a
  sticky Save bar and an unsaved-changes confirmation, not dialogs.
- The bottom nav is docked full width (Home, Inventory, center Cashier,
  Sales, Settings) with the safe-area inset inside it. Nothing hides
  behind it, the keyboard or the gesture bar. Sheets open above the nav.
- Every screen has loading, empty and error states. Empty states have an
  icon, one sentence and the next action.
- Pagination or lazy loading for long lists. Never rebuild the whole
  screen while typing in a search field.

Accessibility and text
- Text min 14px, body 16, letterSpacing 0 (small labels may use 0.5),
  contrast 4.5:1, tap targets 48px, icon-only buttons need a tooltip and a
  Semantics label.
- No overflow or cut-off text at 360px wide and at 1.3x system font size.
- Sentence case. No raw keys such as login_success. Correct singular and
  plural ("1 item", "2 items"). Money is always "P1,234.50" with tabular
  figures. No new hardcoded "Motor Parts" text: use the shop name and
  template config.

Roles (must stay enforced in repositories and providers, and hidden in the
UI, never just blurred)
- Cashier: Home without profit or expense numbers; Register; Inventory
  read-only without cost or admin actions; Sales shows only Transactions
  and Items sold (quantities only, no peso amounts), for Today, Yesterday
  and Last 7 days, with no hero card, chart, profit, cost, expenses or
  export. Cashier can add an expense and sees only their own entries for
  today. Cashier discounts need the owner PIN. Optional admin settings:
  "Cashier sees only their own receipts" and "Show cashier their own total
  today" (both off by default).
- Admin: everything, including cost, profit, expenses, audit log, backup
  and users.
- Item discounts are set by the admin on the product (Inventory). The
  cashier only sees them as read-only on the cart line.
- PIN is exactly 4 digits. There is one admin account. The in-app "erase
  all data" path does not exist. FLAG_SECURE only on the recovery code and
  temporary PIN screens.

Screenshots and tests
- Add golden or widget tests for each redesigned screen at 360x800 and
  412x915, text scale 1.0 and 1.3, for admin and cashier where they
  differ, plus the contrast and tap-target guidelines.
