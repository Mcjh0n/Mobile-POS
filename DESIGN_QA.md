# Design QA report

## R6 final QA

**Overall: partial.** Automated widget checks and static source checks are available, but this machine has no Android emulator or connected phone. I could not inspect gesture navigation, three-button navigation, or camera behavior on Android. Page-level goldens now cover the five main tabs at both target widths and for both roles at 1.0× text; modal and secondary detail screens do not have individual goldens.

`PASS` means the screen has relevant automated widget or flow coverage. It does not claim a manual Android-device walkthrough. `PARTIAL` means related behavior is covered but the R6 size, text-scale, role, or state matrix is incomplete. `FAIL` means the requested screen is not present in the current UI. Sheet and dialog rows list the state that can be represented for that interaction; they do not have separate page loading states.

| # | Screen | State checked | Result | Fix / evidence |
|---:|---|---|---|---|
| 1 | Home | Normal, low-stock populated | PASS | Admin/cashier layout and low-stock flow covered by `task5c_accessibility_test.dart`; no additional layout fix needed. |
| 2 | Low-stock alerts | Normal | PASS | Sheet, count, and admin-only stock action checked in the Home/Register size, scale, and role matrix. |
| 3 | Cashier / Register | Empty cart, search results, payment dock | PASS | Responsive role matrix and keyboard inset check covered in `task5c_accessibility_test.dart`. |
| 4 | Barcode scanner | Camera running, paused | PARTIAL | Native camera screen cannot be exercised without Android hardware/emulator. |
| 5 | Barcode result | Added, not found | PARTIAL | Result feedback widget is covered; native scan-to-result flow is not device-tested. |
| 6 | Edit quantity | Normal, stock-limit hint | PASS | Exercised in the Register matrix at both sizes and text scales. |
| 7 | Clear cart confirmation | Normal confirmation | PASS | Item count and cancel path exercised in the Register matrix. |
| 8 | Item discount | Read-only / removed | PASS | Cashier-side item discount entry was removed per request; tests assert the old discount control is absent. |
| 9 | Cart discount | Normal, validation | PASS | Discount and owner-approval flow covered by checkout tests. |
| 10 | Owner PIN approval | Normal, lockout | PASS | PIN approval and lockout behavior covered by `item_discount_test.dart`. |
| 11 | Cash payment | Normal, short payment, keyboard open | PASS | Payment flow, change amount, and keyboard inset checked in the Register matrix. |
| 12 | Receipt after payment | Success, printer unavailable | PASS | Receipt layout and accessibility checks cover 360×800 and 412×915 at 1.0× and 1.3×. |
| 13 | Inventory | Normal, read-only cashier view | PASS | Both roles, sizes, and text scales checked; cashier cost and admin actions are absent. |
| 14 | Product details | Normal, empty stock history | PASS | Both roles and responsive matrix checked; cashier cost and edit/delete actions are absent. |
| 15 | Add product | Normal, validation | PASS | Add form layout checked at both sizes and text scales. |
| 16 | Edit product | Normal, validation | PASS | Edit form layout checked at both sizes and text scales. |
| 17 | Delete product confirmation | Normal confirmation | PARTIAL | Admin action is covered from product details, but the confirmation itself lacks the full R6 layout matrix. |
| 18 | Receive stock | Normal, validation | PARTIAL | Stock repository behavior is covered; no full screen matrix was found. |
| 19 | Quick add stock | Normal, validation | PASS | Sheet layout and quantity controls checked at both sizes and text scales. |
| 20 | Stock history | Empty, normal | PASS | Empty history state is checked from product details; populated history lacks the full matrix. |
| 21 | Import Excel | Normal, validation | PASS | Import page layout checked at both sizes and text scales. |
| 22 | Inventory value | Normal | PARTIAL | Admin value content and cashier exclusion are checked in inventory coverage; no standalone matrix. |
| 23 | Category picker | Normal, cashier read-only | PASS | Selection sheet checked across both sizes, scales, and roles. |
| 24 | Sales / Transactions | Normal, transaction data | PASS | Sales and cashier role layouts checked at both sizes and text scales. |
| 25 | Sales trend | Normal | PARTIAL | Chart sizing and period behavior have targeted coverage; no full role/size/state matrix. |
| 26 | Items sold | Normal, empty | PASS | Admin and cashier quantity-only views are covered by sales tests. |
| 27 | Item transactions | Normal | PARTIAL | Related sales detail behavior is covered, but this view has no dedicated R6 matrix. |
| 28 | Report period | Normal, date picker | PASS | Preset selection and custom date picker are exercised with accessibility checks. |
| 29 | Sale details | Normal | PARTIAL | Repository and detail behavior tests exist; no full responsive screen matrix. |
| 30 | Void sale | Confirmation | PARTIAL | Reversal behavior is covered; confirmation layout is not tested across all R6 variants. |
| 31 | Refund sale | Confirmation | PARTIAL | Reversal behavior is covered; confirmation layout is not tested across all R6 variants. |
| 32 | Expenses | Normal, cashier-owned view | PASS | Admin/cashier restrictions and responsive list layouts are covered in R4 tests. |
| 33 | Add expense | Normal, validation, keyboard open | PARTIAL | Category selection and save flow are widget-tested; not across all sizes and text scales. |
| 34 | Expense category picker | Normal, empty search | PARTIAL | Picker interaction is tested in the expense form flow; no complete size matrix. |
| 35 | Confirm expense | Normal confirmation | PARTIAL | Save flow is covered, but there is no separate confirmation layout matrix. |
| 36 | Expense details | Normal | PARTIAL | Details are exercised through expense flows; no dedicated full screen matrix. |
| 37 | Edit expense | Normal, validation | PARTIAL | Expense repository behavior is tested; no dedicated responsive screen matrix. |
| 38 | Void expense | Normal confirmation | PARTIAL | Void behavior is tested; confirmation layout lacks the full R6 matrix. |
| 39 | Settings | Normal, admin/cashier | PASS | R5 responsive layout and role visibility are covered. |
| 40 | Shop info | Normal, keyboard open | PASS | Responsive form and keyboard visibility checks are covered. |
| 41 | Receipt settings | Normal, cashier blocked | PASS | Settings accessibility matrix and cashier access checks are covered. |
| 42 | Receipt sample | Normal | PARTIAL | The payment receipt page has a responsive matrix; the settings preview sheet has no dedicated matrix. |
| 43 | Cashier discount limit | Unavailable | FAIL | No route, provider, or repository setting exists. Deferred under the R5 UI-only boundary with user agreement. |
| 44 | Bluetooth printer | Normal, disconnected | PARTIAL | Printer connection behavior is tested; full device and responsive UI coverage is incomplete. |
| 45 | Product categories | Normal, empty | PARTIAL | Category behavior and archive flows are covered; no complete visual matrix. |
| 46 | Add or rename category | Normal, validation | PARTIAL | Add/rename behavior is tested; no complete visual matrix. |
| 47 | Archive category | Confirmation | PARTIAL | Archive behavior and confirmation are tested; no full layout matrix. |
| 48 | Users | Normal, empty | PASS | Admin Users screen and accessibility checks cover both sizes and text scales; cashier access is blocked. |
| 49 | Add cashier | Normal, validation | PARTIAL | Creation flow is covered; the temporary-PIN dialog lacks a full visual matrix. |
| 50 | Edit cashier name | Normal, validation | PARTIAL | User update behavior is covered; no full visual matrix. |
| 51 | Temporary PIN | Normal, screen capture blocked | PARTIAL | Secure-screen behavior is tested directly; the complete add-cashier dialog is not matrix-tested. |
| 52 | Deactivate cashier | Confirmation | PARTIAL | Account and role behavior are covered; no full confirmation matrix. |
| 53 | Security | Normal | PASS | Security settings layout and accessibility coverage exist. |
| 54 | Audit log | Normal, empty | PASS | Audit feed layout, contrast, and tap-target checks cover both sizes and scales. |
| 55 | Audit filters | Normal, selected filters | PARTIAL | Filter interactions are covered; no complete visual matrix. |
| 56 | Audit event | Normal | PARTIAL | Event detail rendering is covered; no complete visual matrix. |
| 57 | Backup and restore | Normal | PARTIAL | Backup/restore operations are tested; screen variants lack full visual coverage. |
| 58 | Encrypted backup password | Normal, validation | PARTIAL | Password and backup behavior are covered; no dedicated responsive screen matrix. |
| 59 | Restore confirmation | Normal confirmation | PARTIAL | Restore behavior is tested; confirmation layout lacks full R6 coverage. |
| 60 | Change PIN in settings | Normal, validation | PASS | Settings route is checked for admin and cashier at both sizes and text scales. |
| 61 | PIN sign-in | Normal, lockout | PASS | Sign-in and lockout flows cover both sizes and text scales. |
| 62 | Required PIN change | Normal, validation | PASS | Required change flow and accessible controls are covered at both target sizes and scales. |
| 63 | Forgot PIN | Cashier and admin paths | PASS | Both role paths are checked at both target sizes and scales. |
| 64 | Save owner recovery code | Normal, secure screen | PASS | Copy/share/confirmation and secure-screen behavior are covered at both target sizes and scales. |
| 65 | Page unavailable | Normal | PASS | Error route and home/back actions are covered in sign-in and recovery tests. |

## Cross-screen checks

- `flutter analyze`: passed with no issues.
- `flutter test --reporter expanded`: passed, 227 tests.
- Theme typography and contrast tests: passed.
- Added a source guard for raw `Colors.*` / `Color(0x...)` values and nonzero numeric `EdgeInsets` outside `lib/core/theme`.
- Replaced remaining literal UI colors with theme tokens and replaced numeric screen padding with spacing tokens. Font-size scan found no values below 14 in screen code.
- Role routing tests cover cashier access to admin-only inventory and settings pages. Sales, inventory, home, and settings widget tests check the cashier-specific omissions.
- Existing design-gallery goldens cover 360×800 and 412×915 at 1.0× and 1.3×. Added 20 main-tab goldens for Home, Register, Inventory, Sales, and Settings at both target widths for admin and cashier. Existing widget matrices cover 1.0× and 1.3× text for many screens; the table marks remaining gaps.
- Android gesture navigation, three-button navigation, and physical camera checks remain unverified because no Android device or emulator is available.

## Files changed in R6

- Theme tokens: `lib/core/theme/design_tokens.dart`, `lib/core/theme/app_theme.dart`.
- Token use: scanner, receipt preview/settings, audit feed, bottom navigation, sheet overlays, category/product/expense/settings screens, and admin PIN dialog.
- Regression guards and screen snapshots: `test/theme_typography_test.dart`, `test/task5c_accessibility_test.dart`, and `test/goldens/r6_*.png`.
- This report: `DESIGN_QA.md`.
