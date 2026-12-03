# Architecture readiness for general retail

3 December 2026. Scope is the Android working tree and its release and demo data, including uncommitted work. This is a source audit. No phone benchmark, fault injection or repeated test run was performed. Paths are repository relative. Small means a localized change, medium spans multiple layers, and large involves a durable data migration or new accounting or distributed behavior.

**Decision:** Pilot one shop, one register and products sold by the piece. The checkout transaction, integer money and historical receipts are sound foundations. Do not promise shared stock, customer credit or weighted quantities on the present model.

## Project handoff

JRT Sales is an Android-first, offline POS written in Flutter. Riverpod provides session and feature state, go_router handles navigation, and Drift runs the local SQLite database. Feature folders under lib/features contain screens, domain types and repositories. Shared authentication, database, routing and theme code live in lib/core. This audit describes the local working tree, including uncommitted changes. It does not identify what is installed on a particular phone.

| Workflow | Code to read first |
|---|---|
| Startup and access | lib/main.dart, lib/core/router/app_router.dart, lib/core/auth/route_access.dart and lib/features/auth/data/authentication.dart connect startup, session and role checks. |
| Checkout to receipt | cashier_screen.dart passes the cart, discounts, payment and request ID to checkout_repository.dart. The repository validates the sale, commits stock changes through stock_repository.dart, then returns the stored receipt. receipt_screen.dart and printer_repository.dart handle sharing and printing. |
| Products and stock | inventory_repository.dart owns product edits. category_repository.dart handles category management. stock_repository.dart applies stock changes and writes stock logs. Inventory valuation has separate domain and presentation files under inventory. |
| Sales and expenses | sales_repository.dart and range_reports.dart handle reporting, receipt lookup and reversals. expense_repository.dart handles expenses, categories, voids and exports. |
| Backup and upgrade | lib/core/db/app_database.dart defines tables, indexes and schema upgrades. backup_repository.dart validates and restores SQLite backups. RELEASE.md documents Android signing and updates. |

### Using this audit with Claude

Share this file and AGENTS.md for architecture discussions. For implementation, provide the relevant repository, screen, schema and test files, or give Claude access to the repository at the intended revision. For example, include test/checkout_test.dart for checkout or test/backup_test.dart and test/demo_restore_test.dart for restore. File names above are repository search terms. Live shop databases and signing credentials are unnecessary for this handoff.

> Summarize the current checkout, stock and reporting flow. Distinguish implemented behavior from proposals in the audit. For each change you propose, identify the source and tests you need to inspect. Treat the code at the supplied revision as authoritative.

## 1. Retail data model — Needs work · large

lib/core/db/app_database.dart defines schema 13. Local integer keys join users, products, categories, sales, lines, reversals and stock logs. Money is integer centavos; quantities, minimums and stock changes are whole integers. Products have name, barcode, category, price, cost and stock. No required engine or vehicle-fitment fields. Category ID coexists with legacy category text. Archiving products, hiding categories and deactivating users preserve some references, but physical deletion is still possible. Event creation dates are not a general updated_at, deleted_at or revision scheme.

| Capability | Current blocker and proposed model | Effort |
|---|---|---|
| Units and packs | lib/features/inventory/domain/product.dart and lib/features/cashier/domain/receipt.dart assume integral counts. Add a base unit, fixed quantity scale, pack conversions and line rounding. Snapshot unit sold on receipts and refunds. | Large |
| Variants | One SKU has one barcode, balance and cost. Separate products work today. Add variant attributes and parent product while keeping each sellable SKU independent. | Medium |
| Utang | Receipt customer text cannot reconcile balances. Add customer identity, credit charges, repayments, split tender and a receivables ledger. | Large |
| Expenses | Expense entries and categories exist, including voids and reporting. Cash drawer reconciliation and a full accounting ledger remain separate work. | Small to retain, large to extend |
| Cash drawer | Tender and change on sales cannot explain the opening float, paid-outs or counted close. Add register shifts and cash movements. | Large |
| Expiry | No received lots, expiry dates or lot-level depletion and returns. | Large |
| Branches | One settings row and one balance per product. Add location-specific balances, transfers, register identity and scoped permissions. | Large |

## 2. Offline sync — Blocker · large

lib/core/db/app_database.dart, lib/core/db/stock_repository.dart and lib/features/cashier/data/checkout_repository.dart use local IDs. Stock reasons and receipt numbers embed local sale IDs. There is no tenant boundary, durable outbox, pull cursor or conflict protocol. Treat stock balances as projections, not values to merge by timestamp.

1. Back up and validate installed databases. Retain integer PK/FK joins and receipt numbers. Add stable UUIDs alongside them, backfill once, validate uniqueness and references, then enforce constraints. Assign tenant, branch and register at enrollment. Explicitly detect two devices enrolling copies of one backup.
2. Add UTC updated_at, revision and tombstones on mutable records. Sales, reversals and stock deltas need immutable operation IDs and typed references. Establish opening balances and reconcile old movements before switching to event replay.
3. Write a local outbox entry in the same transaction as each mutation. Server authenticates tenant membership and deduplicates operation IDs. Apply pulled batches and advance the server cursor atomically. Resolve concurrent product edits by revision. Define offline overselling or reserved stock rules before sending multiple tills offline.
4. Test repeat uploads, reordered events, restoring stale backups, concurrent final-unit sales, tenant isolation and subscription expiry. Keep checkout independent of subscription/network state. Roll out locally first, then one tenant with daily reconciliation.

## 3. Business logic — Needs work · medium

**Ready locally:** CheckoutRepository.checkout rereads product price and available stock, rejects duplicate lines and guards subtotal overflow. The sale, lines with unit-cost snapshots, StockRepository deductions/logs and encoded receipt commit in one transaction. Printing and sharing run afterward. Reprint from the snapshot. Legacy cost backfills are estimates; missing costs can overstate gross profit. See lib/features/sales/data/range_reports.dart and lib/features/cashier/domain/receipt.dart.

**Gaps:** The cashier supplies a request ID. A unique database index and payload check let checkout return the saved receipt when the same request is retried. The ID lives in screen state and the repository argument is optional. Verify recovery across process death and callers without a request ID. lib/features/sales/data/sales_repository.dart reverse() restores stock and records a single reversal atomically. A missing legacy product blocks the reversal. The public command reverses an entire sale. Report arithmetic accommodating a lowered net total does not implement partial returns of selected units. Specify refunded units, restockability, allocated discount and original cost. Local transactions do not arbitrate disconnected devices. lib/features/backup/data/backup_repository.dart records restore audit after applying data, so a subsequent audit error can obscure successful replacement.

## 4. Business text, money and language — Needs work · medium

* lib/core/db/app_database.dart contains defaultShopName, motorcycle category seeds and legacy aliases. Use opt-in store templates; never rename merchants' existing categories during a language change.
* lib/features/cashier/presentation/cashier_screen.dart asks for motorcycle model/plate. Its data flows through checkout_repository.dart, domain/receipt.dart, presentation/receipt_screen.dart and lib/features/settings/presentation/receipt_settings_screen.dart (sample vehicle). Make the field configurable and preserve old receipt decoding.
* lib/features/backup/presentation/backup_screen.dart share subject, lib/features/backup/data/backup_repository.dart validation error and lib/features/printer/data/printer_repository.dart permission instructions say Motor Parts POS.
* android/app/src/main/AndroidManifest.xml, pubspec.yaml and assets/branding contain product branding. sample_data/README.md and both demo files, AGENTS.md, PROMPTS.md and printer/cashier/sales test fixtures refer to parts stores. RELEASE.md and tools/setup_release_signing.ps1 reference the historic signing name. Changing a template never requires a new signing key.
* lib/features/inventory/domain/product.dart defines peso input/display. lib/features/sales/presentation/sales_screen.dart has separate chart formatting. Excel numeric conversions and PHP headers span lib/core/utils/excel_utils.dart, lib/features/inventory/data/excel_inventory.dart and both Sales repository files. Receipt PDF/share and printer output need the same currency policy. Preserve centavos for PHP; record currency before supporting a second one.
* There is no app-wide Filipino/English catalog or locale switch. Include screen copy, date/month names, plurals, semantics, keypad, dialogs, error messages, printer instructions, receipts and Excel column labels. Audit keys, import schemas, and category IDs must remain stable. The appendix lists source files to inspect for strings; not every SQL or diagnostic literal should be translated.

## 5. Performance at 50,000 sales — Needs work · medium

lib/features/sales/data/range_reports.dart rangeReport() loads every matching header, item summaries and grouped item-by-sale detail regardless of selected view. Several summary/bucket subqueries group all sale_items before the outer date filter. All time can materialize 50k headers plus line details. lib/features/sales/data/sales_repository.dart repeats similar scans. Existing sales_by_date, sale_items_by_sale and sale_items_by_product_sale indexes help selective queries but cannot bound an unpaginated result.

Page headers by (created_at,id); separate aggregate queries from list and on-tap detail. lib/core/db/stock_repository.dart searches stock_logs by product/reason and product history by descending ID; investigate a product/id index and typed unique sale-line reference. lib/features/inventory/data/inventory_repository.dart reads the catalog for inventory, while exact barcode lookup is indexed. Workbook creation/encoding in report exporters and lib/core/utils/excel_utils.dart warrants isolate/memory profiling; inventory import already uses compute for preview. Benchmark cold/warm Home, Today, All time, checkout, history and export on a low-memory device with realistic lines per sale. Inspect EXPLAIN QUERY PLAN, peak RAM and dropped frames before setting performance targets. No measured latency is claimed.

## 6. Security and roles — Needs work · medium

lib/core/auth/route_access.dart and lib/core/router/app_router.dart guard navigation. Inventory excludes cost from cashier projections; Sales omits admin-profit data; checkout reads cost internally to snapshot it. Repository session checks protect stock, accounts, backup and export. The trusted local process can access lib/core/db/database_provider.dart directly; none of these checks substitute for future server-side tenant authorization.

The earlier approval rollback finding has been addressed in the paths reviewed. Checkout completes the PIN check transaction before throwing on rejection, and sale reversal checks approval before its write transaction. Verify persistence across restart and session changes. Admin range reports require admin access. The dedicated cashier report is limited to a recent seven-day window and does not filter by cashier ID. Confirm whether store-wide recent activity matches the intended access policy. Cashiers can also enter expenses and view their own entries for today. Admins control expense management and exports.

lib/core/auth/pin_hash.dart, lockout.dart and secure_store.dart protect local credentials. Four-digit PINs have a small offline guessing space. Plain backups and the main SQLite file contain commercially sensitive data. Password-protected backup is optional. Do not upload PIN/recovery hashes, backup passwords or lockout state in ordinary retail sync. Local audit history is not independently tamper-evident.

## 7. Tests — Needs work · medium

test/checkout_test.dart, inventory_test.dart, categories_test.dart, sales_test.dart, sales_profit_test.dart and items_sold_test.dart cover money, stock, permissions, reversals and reporting. backup_test.dart and demo_restore_test.dart cover backup operations and current demo restore. security_hardening_test.dart, auto_lock_guard_test.dart and pin_keypad_test.dart exercise authentication. printer_test.dart, save_refresh_test.dart, cashier_screen_test.dart and accessibility tests cover receipt/rendering and interaction. integration_test/pos_flow_test.dart supplies a device flow.

Missing evidence includes approval persistence across restart, payment retry after process death, two devices, disk exhaustion, every deployed schema, 50k histories and physical printer disconnect during a committed sale. No particular flaky test was established. Clock boundaries, widget settling and device permissions are candidates for repeated controlled runs, not verified flakes.

## 8. Release and update safety — Needs work · medium

lib/core/db/app_database.dart implements upgrades through v13, including item discounts and checkout request tracking, expenses, and inventory display settings. test/sales_test.dart covers a constructed v1 path and test/categories_test.dart covers v6. Restore validates the file, migrates older copies, compares column names and copies by name in a transaction. This replaces the earlier exact CREATE TABLE text check that rejected the demo. Cross-version compatibility still requires historical fixtures covering constraints, lossless restore, interrupted upgrades and fresh versus migrated databases.

RELEASE.md, android/app/build.gradle.kts, android/app/proguard-rules.pro and android/app/src/release/AndroidManifest.xml document/configure signed, shrunk offline releases. Preserve package identity, signing key and per-build symbols; a signature mismatch already prevented an in-place install. lib/main.dart and pubspec.yaml show no crash-reporting service. Add scrubbed offline diagnostics with consent before cloud upload. Release currently removes INTERNET.

## 9. Code health and dependencies — Needs work · medium

lib/features/cashier/presentation/cashier_screen.dart (~59 KB), lib/features/settings/presentation/audit_log_screen.dart (~42 KB), lib/features/sales/presentation/sales_screen.dart (~40 KB), lib/core/theme/app_theme.dart (~28 KB) and lib/features/inventory/presentation/inventory_screen.dart (~27 KB) concentrate several responsibilities. Split on behavior when editing. Period and range SQL in sales_repository.dart and range_reports.dart duplicate totals/bucket logic. Prove parity before retiring either. Handwritten schema paths and positional restore increase maintenance risk. No direct lib imports found for fl_chart or cupertino_icons; confirm assets and platform/test usage before removing. No whole-program dead-code claim.

flutter pub outdated on the audit date reported direct runtime gaps: archive 3.6.1 → 4.7.1, xml 6.6.1 → 7.1.0, pdf 3.12.0 → 3.13.1, cupertino_icons 1.0.9 → 2.0.0 and go_router 18.1.4 → 18.1.5. Only the router patch is directly upgradable within the current resolution among these. pubspec.yaml pins archive and xml exactly. Validate Excel/PDF round trips before changing constraints. A version gap does not prove abandonment; long-term maintainer support for printer/scanner plugins is unverified.

## File inventory for the language pass

Candidate Dart sources containing quoted text, including internal strings. Historical snapshots and machine keys need compatibility treatment.
- lib/core/auth/admin_pin_dialog.dart
- lib/core/auth/admin_pin.dart
- lib/core/auth/auto_lock_activity.dart
- lib/core/auth/auto_lock_guard.dart
- lib/core/auth/lockout.dart
- lib/core/auth/pin_hash.dart
- lib/core/auth/recovery_code.dart
- lib/core/auth/route_access.dart
- lib/core/auth/secure_screen.dart
- lib/core/auth/secure_store.dart
- lib/core/db/app_database.dart
- lib/core/db/audit_log.dart
- lib/core/db/database_provider.dart
- lib/core/db/stock_repository.dart
- lib/core/router/app_router.dart
- lib/core/theme/app_theme.dart
- lib/core/utils/excel_utils.dart
- lib/core/widgets/app_button_column.dart
- lib/core/widgets/settings_row.dart
- lib/features/auth/data/authentication.dart
- lib/features/auth/data/recovery_repository.dart
- lib/features/auth/domain/session.dart
- lib/features/auth/presentation/forgot_pin_screen.dart
- lib/features/auth/presentation/pin_screen.dart
- lib/features/auth/presentation/recovery_code_screen.dart
- lib/features/backup/data/backup_repository.dart
- lib/features/backup/presentation/backup_screen.dart
- lib/features/cashier/data/checkout_repository.dart
- lib/features/cashier/domain/receipt.dart
- lib/features/cashier/presentation/cart_activity.dart
- lib/features/cashier/presentation/cashier_screen.dart
- lib/features/cashier/presentation/receipt_screen.dart
- lib/features/home/presentation/home_screen.dart
- lib/features/inventory/data/category_repository.dart
- lib/features/inventory/data/excel_inventory.dart
- lib/features/inventory/data/inventory_repository.dart
- lib/features/inventory/domain/product.dart
- lib/features/inventory/presentation/categories_screen.dart
- lib/features/inventory/presentation/category_picker_sheet.dart
- lib/features/inventory/presentation/inventory_error.dart
- lib/features/inventory/presentation/inventory_import.dart
- lib/features/inventory/presentation/inventory_screen.dart
- lib/features/inventory/presentation/product_editor.dart
- lib/features/inventory/presentation/quick_add_stock_sheet.dart
- lib/features/inventory/presentation/receive_stock_screen.dart
- lib/features/printer/data/esc_pos_receipt.dart
- lib/features/printer/data/printer_repository.dart
- lib/features/printer/presentation/printer_screen.dart
- lib/features/sales/data/range_reports.dart
- lib/features/sales/data/sales_repository.dart
- lib/features/sales/domain/sales_range.dart
- lib/features/sales/domain/sales_report.dart
- lib/features/sales/presentation/sale_detail_screen.dart
- lib/features/sales/presentation/sales_screen.dart
- lib/features/settings/data/settings_repository.dart
- lib/features/settings/presentation/audit_log_screen.dart
- lib/features/settings/presentation/change_pin_screen.dart
- lib/features/settings/presentation/receipt_settings_screen.dart
- lib/features/settings/presentation/security_screen.dart
- lib/features/settings/presentation/settings_screen.dart
- lib/features/settings/presentation/shop_info_screen.dart
- lib/features/settings/presentation/users_screen.dart
- lib/main.dart

## Recommended order of work

1. Verify approval failure persistence and prove backup and upgrade compatibility on historical fixtures.
2. Verify payment retry recovery after restart. Reconcile stock, refunds and profit under injected failures.
3. Benchmark the 50k dataset, page reports and profile workbook generation.
4. Pilot whole-piece stores with selectable templates and Filipino/English resources.
5. Agree on units, tender, returns and branch policies with pilot stores. Add stable identity, accounting and stock ledgers before extending credit, drawer or lot features.
6. Roll out local migrations first, then pilot tenant-scoped cloud sync with replay, reconciliation and recovery tests before charging for it.
