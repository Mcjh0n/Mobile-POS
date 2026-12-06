// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get shopFallback => 'My shop';

  @override
  String get navHome => 'Home';

  @override
  String get navInventory => 'Inventory';

  @override
  String get navCashier => 'Cashier';

  @override
  String get navSales => 'Sales';

  @override
  String get navSettings => 'Settings';

  @override
  String get languageTitle => 'Language';

  @override
  String get languageSystem => 'Use phone language';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageFilipino => 'Filipino';

  @override
  String get save => 'Save';

  @override
  String get cancel => 'Cancel';

  @override
  String get apply => 'Apply';

  @override
  String get storeTemplateTitle => 'Store template';

  @override
  String get storeTemplateDescription =>
      'Choose starting categories and defaults. Existing data stays as it is.';

  @override
  String get templateGeneralRetail => 'General retail';

  @override
  String get templateAutoMotorParts => 'Auto and motor parts';

  @override
  String get templateHardware => 'Hardware';

  @override
  String get templateSchoolOffice => 'School and office supplies';

  @override
  String get templateMobileAccessories => 'Mobile accessories';

  @override
  String templateCategoryCount(int count, int level) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count categories',
      one: '1 category',
    );
    return '$_temp0 · Low-stock level: $level';
  }

  @override
  String get settingsPreferences => 'Preferences';

  @override
  String get settingsShop => 'Shop';

  @override
  String get settingsDevices => 'Devices';

  @override
  String get settingsData => 'Data';

  @override
  String get settingsAccount => 'Account';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get customerNoteOptional => 'Customer note (optional)';

  @override
  String get customerNameOptional => 'Name (optional)';

  @override
  String get addCustomer => 'Add customer';

  @override
  String get cashReceived => 'Cash received';

  @override
  String get completeSale => 'Complete sale';

  @override
  String get processing => 'Processing…';

  @override
  String get enterCashToEnable => 'Enter the cash received to enable payment.';

  @override
  String get change => 'Change';

  @override
  String get receiptCustomer => 'Customer:';

  @override
  String get receiptNote => 'Customer note:';

  @override
  String get receiptCashier => 'Cashier:';

  @override
  String get receiptSubtotal => 'Subtotal';

  @override
  String get receiptDiscount => 'Discount';

  @override
  String get receiptTotal => 'TOTAL';

  @override
  String get receiptCash => 'Cash';

  @override
  String get receiptChange => 'Change';

  @override
  String get duplicateCopy => 'DUPLICATE COPY';

  @override
  String get voidReceipt => 'VOID';

  @override
  String get productBasics => 'Basics';

  @override
  String get productName => 'Name';

  @override
  String get productBarcode => 'Barcode';

  @override
  String get scanBarcode => 'Scan barcode';

  @override
  String get productPricing => 'Pricing';

  @override
  String get productCostPrice => 'Cost price';

  @override
  String get productSellingPrice => 'Selling price';

  @override
  String get productStock => 'Stock';

  @override
  String get productStartingStock => 'Starting stock';

  @override
  String get productLowStockLevel => 'Low stock level';

  @override
  String get productAdjustStock => 'Adjust or correct stock';

  @override
  String get productStockOnHandHelper => 'Enter the quantity on hand.';

  @override
  String get productStockHistoryHelper =>
      'Any stock change is recorded in stock history.';

  @override
  String get productLowStockHelper =>
      'The item is marked low at or below this amount.';

  @override
  String get productStockReason => 'Reason for stock change';

  @override
  String get reason => 'Reason';

  @override
  String get reasonDamaged => 'Damaged';

  @override
  String get reasonLost => 'Lost';

  @override
  String get reasonCountCorrection => 'Count correction';

  @override
  String get reasonOther => 'Other';

  @override
  String get productBelowCostWarning =>
      'The selling price is below cost. Each sale may lose money.';

  @override
  String get productSelectCategory => 'Select a category.';

  @override
  String get productSelectValidCategory => 'Select a valid category.';

  @override
  String get productSaveError => 'Could not save product. Please try again.';

  @override
  String get productLowStockAlert => 'Low stock alert at';

  @override
  String get settingsLanguageRow => 'Language';

  @override
  String get settingsTemplateRow => 'Store template';

  @override
  String get couldNotLoadLanguage => 'Could not load language settings.';

  @override
  String get couldNotLoadTemplate => 'Could not load store template.';

  @override
  String get couldNotSavePreferences =>
      'Could not save preferences. Try again.';

  @override
  String get cashPayment => 'Cash payment';

  @override
  String get receiptNumberLabel => 'Receipt #';

  @override
  String get receiptPayment => 'Payment:';

  @override
  String receiptSummary(int itemCount, int unitCount) {
    String _temp0 = intl.Intl.pluralLogic(
      itemCount,
      locale: localeName,
      other: '$itemCount items',
      one: '1 item',
    );
    String _temp1 = intl.Intl.pluralLogic(
      unitCount,
      locale: localeName,
      other: '$unitCount units',
      one: '1 unit',
    );
    return 'Summary: $_temp0 · $_temp1';
  }

  @override
  String get receiptDisclaimer => 'This is not an official receipt';

  @override
  String get paymentComplete => 'Payment complete';

  @override
  String get paid => 'Paid';

  @override
  String get saleSummary => 'Sale summary';

  @override
  String get showFewerItems => 'Show fewer items';

  @override
  String showAllItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
    );
    return 'Show all $_temp0';
  }

  @override
  String get receiptPreview => 'Receipt preview';

  @override
  String get sendingPrintJob => 'Sending print job…';

  @override
  String get printJobSent => 'Print job sent.';

  @override
  String get couldNotPrintReceipt =>
      'Could not print receipt. The sale is saved.';

  @override
  String get retryPrint => 'Retry print';

  @override
  String get printReceiptAgain => 'Print receipt again';

  @override
  String get printReceipt => 'Print receipt';

  @override
  String get connectPrinterToPrint => 'Connect printer to print';

  @override
  String get shareReceipt => 'Share receipt';

  @override
  String get newSale => 'New sale';

  @override
  String get skip => 'Skip';

  @override
  String get receiptCouldNotBeShared =>
      'Receipt could not be shared. Please try again.';

  @override
  String headerGreeting(String name) {
    return 'Hi, $name!';
  }

  @override
  String headerGreetingWithShop(String name, String shop) {
    return 'Hi, $name! · $shop';
  }

  @override
  String get lowStockAlerts => 'Low stock alerts';

  @override
  String get settingsChangeUserQuestion => 'Change user?';

  @override
  String get settingsCartWillClear => 'The current cart will be cleared.';

  @override
  String get settingsKeepCart => 'Keep cart';

  @override
  String get settingsDiscardAndChange => 'Discard and change';

  @override
  String get settingsCouldNotSavePrinter => 'Could not save printer settings.';

  @override
  String get settingsCouldNotSaveDisplay => 'Could not save display settings.';

  @override
  String get settingsCheckingConnection => 'Checking connection…';

  @override
  String get settingsConnected => 'Connected';

  @override
  String get settingsNotConnected => 'Not connected';

  @override
  String get settingsRecoveryPrompt =>
      'Save an admin recovery code to regain access if you forget your PIN.';

  @override
  String get settingsSetUp => 'Set up';

  @override
  String get settingsCouldNotLoadShop => 'Could not load shop info.';

  @override
  String get settingsShopInfo => 'Shop info';

  @override
  String get settingsCouldNotLoadReceipt => 'Could not load receipt settings.';

  @override
  String get settingsReceipt => 'Receipt settings';

  @override
  String settingsCopyCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count copies',
      one: '1 copy',
    );
    return '$_temp0';
  }

  @override
  String get settingsPrinter => 'Printer';

  @override
  String get settingsAutoPrint => 'Auto-print receipt';

  @override
  String get settingsOn => 'On';

  @override
  String get settingsOff => 'Off';

  @override
  String get settingsCouldNotLoadAutoPrint =>
      'Could not load auto-print settings.';

  @override
  String get settingsHomeInventoryValue => 'Home inventory value';

  @override
  String get settingsCategories => 'Categories';

  @override
  String get settingsManageCategories => 'Manage product categories';

  @override
  String get settingsBackupRestore => 'Backup and restore';

  @override
  String get settingsManageSavedData => 'Manage saved data';

  @override
  String get settingsAuditLog => 'Audit log';

  @override
  String get settingsReadChanges => 'Read security and data changes';

  @override
  String get settingsSecurity => 'Security';

  @override
  String get settingsAutoLockRecovery => 'Auto-lock and recovery';

  @override
  String get settingsChangePin => 'Change PIN';

  @override
  String get settingsUpdatePin => 'Update your sign-in PIN';

  @override
  String get settingsUsers => 'Users';

  @override
  String get settingsManageCashiers => 'Manage cashier accounts';

  @override
  String get settingsChangeUser => 'Change user';

  @override
  String get backupSaveTitle => 'Save POS backup';

  @override
  String get backupSaved => 'Backup saved.';

  @override
  String get backupRestoreTitle => 'Restore POS backup?';

  @override
  String backupRestoreDescription(String fileName) {
    return 'Replace all local sales, inventory, users, and settings with $fileName? Save a backup first if you need the current data. You will sign in again using an account from the restored backup.';
  }

  @override
  String get backupOperationFailed =>
      'Could not complete the backup operation.';

  @override
  String get backupTitle => 'Backup and restore';

  @override
  String get backupSafety =>
      'Backups include shop data and account PIN hashes. Keep each file private.';

  @override
  String get backupProtection => 'Backup protection';

  @override
  String get backupPasswordProtection => 'Protect backups with a password';

  @override
  String get backupPasswordForgot =>
      'If you forget this password, the backup cannot be opened.';

  @override
  String get backupPasswordUnprotected =>
      'Plain backups are not protected and can be opened by anyone with the file.';

  @override
  String get backupPassword => 'Backup password';

  @override
  String get backupAtLeastEight => 'At least 8 characters';

  @override
  String get backupPasswordHelper =>
      'Use at least 8 characters. Password is not stored.';

  @override
  String get backupSaveOrRestore => 'Save or restore';

  @override
  String get backupSave => 'Save backup';

  @override
  String get backupShare => 'Share backup';

  @override
  String get backupRestore => 'Restore from file';

  @override
  String get backupEncrypted => 'Encrypted backup';

  @override
  String get backupEnterPassword => 'Enter password';

  @override
  String get backupContinue => 'Continue';

  @override
  String get backupShareSubject => 'backup';

  @override
  String get homeReady => 'Ready for the next customer';

  @override
  String get homeNewSale => 'New sale';

  @override
  String get homeAddExpense => 'Add expense';

  @override
  String get homeLowStock => 'Low stock';

  @override
  String get homeMore => 'More';

  @override
  String get homeCouldNotLoadInventory => 'Could not load inventory.';

  @override
  String get homeNoLowStockItems => 'No low-stock items.';

  @override
  String get homeRecentSales => 'Recent sales';

  @override
  String get homeCouldNotLoadRecentSales => 'Could not load recent sales.';

  @override
  String get homeNoSalesYet => 'No sales yet.';

  @override
  String get homeCouldNotLoadTodaySales => 'Could not load today’s sales.';

  @override
  String get homeSalesToday => 'Sales today';

  @override
  String get homeProfitToday => 'Est. profit today';

  @override
  String get homeExpensesToday => 'Expenses today';

  @override
  String get homeInventoryValue => 'Inventory value';

  @override
  String lowStockAlertsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Low stock alerts ($count)',
      one: 'Low stock alerts (1)',
    );
    return '$_temp0';
  }

  @override
  String get homeCloseAlerts => 'Close alerts';

  @override
  String get homeCouldNotLoadAlerts => 'Could not load alerts.';

  @override
  String get homeViewInventory => 'View inventory';

  @override
  String get homeOutOfStock => 'Out of stock';

  @override
  String homeStockLowCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count in stock · LOW',
      one: '1 in stock · LOW',
    );
    return '$_temp0';
  }

  @override
  String homeMinimumLevel(int count) {
    return 'Min $count';
  }

  @override
  String get homeAddStock => 'Add stock';

  @override
  String get homePlusStock => '+ Stock';

  @override
  String get registerCartEmpty => 'Cart is empty';

  @override
  String get registerScanSearch => 'Scan or search a product to start a sale.';

  @override
  String get registerScanItem => 'Scan an item';

  @override
  String registerCartCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
    );
    return 'Cart ($_temp0)';
  }

  @override
  String get registerClear => 'Clear';

  @override
  String get registerSavingSale => 'Saving sale…';

  @override
  String get registerAddItemToEnable => 'Add an item to enable payment.';

  @override
  String get registerReviewTotal => 'Review the cart total and discount.';

  @override
  String registerDiscountLabel(String discount) {
    return 'Discount $discount';
  }

  @override
  String get registerAddDiscount => 'Add discount';

  @override
  String get registerSubtotal => 'Subtotal';

  @override
  String get registerDiscount => 'Discount';

  @override
  String get registerTotal => 'Total';

  @override
  String get registerPay => 'Pay';

  @override
  String registerPayAmount(String amount) {
    return 'Pay $amount';
  }

  @override
  String get registerClearCartQuestion => 'Clear cart?';

  @override
  String registerClearCartMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
    );
    return 'Remove $_temp0 from this cart?';
  }

  @override
  String get registerConfirmClear => 'Clear';

  @override
  String get registerUndo => 'Undo';

  @override
  String registerRemovedItem(String name) {
    return 'Removed $name';
  }

  @override
  String registerAddedItem(String name) {
    return 'Added: $name';
  }

  @override
  String registerStockLimit(String name) {
    return 'Stock limit reached for $name.';
  }

  @override
  String registerRemoveBeforeAdd(String name) {
    return 'Remove $name before adding it again.';
  }

  @override
  String get registerEnterQuantity => 'Enter quantity';

  @override
  String get registerDecreaseQuantity => 'Decrease quantity';

  @override
  String get registerIncreaseQuantity => 'Increase quantity';

  @override
  String get searchNameOrBarcode => 'Search name or barcode';

  @override
  String get searchClear => 'Clear search';

  @override
  String get searchScanBarcode => 'Scan barcode';

  @override
  String get searchSearching => 'Searching…';

  @override
  String get searchCouldNotFindProducts => 'Could not search products.';

  @override
  String get searchNoProductFound => 'No product found';

  @override
  String get searchAddProduct => 'Add product';

  @override
  String get searchNoBarcode => 'No barcode';

  @override
  String searchAddProductNamed(String name) {
    return 'Add $name';
  }

  @override
  String get searchOutOfStock => 'Out of stock';

  @override
  String searchStockLowCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count in stock · LOW',
      one: '1 in stock · LOW',
    );
    return '$_temp0';
  }

  @override
  String searchStockCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count in stock',
      one: '1 in stock',
    );
    return '$_temp0';
  }

  @override
  String cartPriceEach(String price) {
    return '$price each';
  }

  @override
  String get cartRemoveItem => 'Remove item';

  @override
  String cartOnlyStock(int count) {
    return 'Only $count in stock';
  }

  @override
  String get registerAddDiscountTitle => 'Add discount';

  @override
  String get registerCartDiscountTitle => 'Cart discount';

  @override
  String registerDiscountPreview(String oldTotal, String newTotal) {
    return '$oldTotal → $newTotal';
  }

  @override
  String get registerEnterDiscountAmount => 'Enter an amount';

  @override
  String get registerRemoveDiscount => 'Remove discount';

  @override
  String get registerDiscountType => 'Discount type';

  @override
  String get registerFixedPeso => 'Fixed peso';

  @override
  String get registerPercentage => 'Percentage';

  @override
  String get registerPercentageLabel => 'Percentage (%)';

  @override
  String get registerAmountPeso => 'Amount (P)';

  @override
  String get registerMaxPercent => 'Max 100%';

  @override
  String get registerDiscountExceeds => 'Discount exceeds the subtotal.';

  @override
  String registerDiscountNewTotal(String discount, String total) {
    return 'Discount $discount · New total $total';
  }

  @override
  String get registerAdminPinRequired => 'Admin PIN required to apply';

  @override
  String get registerApply => 'Apply';

  @override
  String get registerRemove => 'Remove';

  @override
  String get registerApproveDiscount => 'Approve discount';

  @override
  String get registerAdminPin => 'Admin PIN';

  @override
  String get registerOwnerApprovalLocked =>
      'Owner approval is temporarily locked.';

  @override
  String get registerApprove => 'Approve';

  @override
  String get scannerPermissionRequired =>
      'Camera permission is required to scan barcodes.';

  @override
  String get scannerBackToSearch => 'Back to search';

  @override
  String get scannerCameraUnavailable =>
      'Camera unavailable. Go back to search by barcode.';

  @override
  String get scannerClose => 'Close scanner';

  @override
  String get scannerToggleTorch => 'Toggle torch';

  @override
  String get registerQuantity => 'Quantity';

  @override
  String get done => 'Done';

  @override
  String get scannerClosed => 'Scanner closed.';

  @override
  String scannerBarcodeNotFound(String barcode) {
    return 'Barcode $barcode not found';
  }

  @override
  String scannerAddedDetails(String price, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count in stock',
      one: '1 in stock',
    );
    return '$price each · $_temp0';
  }

  @override
  String get salesTitle => 'Sales';

  @override
  String get salesTransactions => 'Transactions';

  @override
  String get salesItemsSold => 'Items sold';

  @override
  String get salesSearchReceiptNumber => 'Search receipt number';

  @override
  String get salesSearchNameBarcode => 'Search name or barcode';

  @override
  String get salesSearchNameBarcodeHint => 'Name or barcode';

  @override
  String get salesReceiptNumberHint => 'Receipt number';

  @override
  String get salesSortItems => 'Sort items';

  @override
  String get salesMostSold => 'Most sold';

  @override
  String get salesAlphabetical => 'A to Z';

  @override
  String get salesLoading => 'Loading sales';

  @override
  String get salesCouldNotLoad => 'Could not load sales.';

  @override
  String get salesNoItemsInPeriod => 'No items sold in this period.';

  @override
  String get salesNoTransactionsInPeriod => 'No transactions in this period.';

  @override
  String get salesExportExcel => 'Export Excel';

  @override
  String get salesSaveReport => 'Save sales report';

  @override
  String get salesReportSaved => 'Sales report saved.';

  @override
  String get salesExportFailed => 'Could not export the sales report.';

  @override
  String salesAllTimeThrough(String date) {
    return 'All time through $date';
  }

  @override
  String get salesToday => 'Today';

  @override
  String get salesAllTimeLabel => 'All time';

  @override
  String get salesPickDate => 'Pick date';

  @override
  String get salesSelectPeriod => 'Select period';

  @override
  String get salesOneDate => 'One date';

  @override
  String get salesDateRange => 'Date range';

  @override
  String get salesYesterday => 'Yesterday';

  @override
  String get salesLast7Days => 'Last 7 days';

  @override
  String get salesThisMonth => 'This month';

  @override
  String get salesCustomRange => 'Custom range';

  @override
  String get inventoryTitle => 'Inventory';

  @override
  String get inventoryAll => 'All';

  @override
  String get inventoryLowStock => 'Low stock';

  @override
  String get inventoryNoCostPrice => 'No cost price';

  @override
  String get inventoryAddProduct => 'Add product';

  @override
  String get inventoryActions => 'More inventory actions';

  @override
  String get inventoryLoading => 'Loading inventory';

  @override
  String get inventoryCouldNotLoad => 'Could not load inventory.';

  @override
  String get inventorySort => 'Sort';

  @override
  String get inventorySortProducts => 'Sort products';

  @override
  String get inventorySortName => 'A to Z';

  @override
  String get inventorySortStock => 'Lowest stock';

  @override
  String get inventorySortPrice => 'Highest price';

  @override
  String get inventoryCategory => 'Category';

  @override
  String get inventoryClearCategory => 'Clear category filter';

  @override
  String get inventoryRetryCategories => 'Could not load categories. Retry';

  @override
  String get inventoryNoProductsAdmin =>
      'Add your first product to start tracking stock.';

  @override
  String get inventoryNoProductsCashier =>
      'There are no products to browse yet. Ask the owner to add products.';

  @override
  String get inventoryNoResults => 'No products match these filters.';

  @override
  String get inventoryClearFilters => 'Clear filters';

  @override
  String get inventorySearch => 'Search products';

  @override
  String get inventorySearchHint => 'Name or barcode';

  @override
  String inventoryMinStock(int count) {
    return 'Min $count';
  }

  @override
  String get inventoryPrice => 'Price';

  @override
  String inventoryCost(String amount) {
    return 'Cost $amount';
  }

  @override
  String inventoryStockCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count in stock',
      one: '1 in stock',
      zero: '0 in stock · OUT',
    );
    return '$_temp0';
  }

  @override
  String inventoryStockLowCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count in stock · LOW',
      one: '1 in stock · LOW',
    );
    return '$_temp0';
  }

  @override
  String get inventoryActionsTitle => 'Inventory actions';

  @override
  String get inventoryImportExcel => 'Import Excel';

  @override
  String get inventoryExportExcel => 'Export Excel';

  @override
  String get inventorySaved => 'Inventory report saved.';

  @override
  String get inventoryExportFailed => 'Could not export inventory.';

  @override
  String get inventoryActionFailed =>
      'Could not complete the action. Please try again.';

  @override
  String get inventoryValue => 'Inventory value';

  @override
  String get inventoryValueByCategory => 'Inventory value by category';

  @override
  String get inventoryAboutValue => 'About inventory value';

  @override
  String get inventoryCollapseValue => 'Collapse inventory value';

  @override
  String get inventoryExpandValue => 'Expand inventory value';

  @override
  String get inventoryLoadingValue => 'Loading inventory value';

  @override
  String get inventoryCouldNotLoadValue => 'Could not load inventory value.';

  @override
  String get inventoryRetry => 'Retry';

  @override
  String get inventoryTotalCost => 'Total cost';

  @override
  String get inventoryRetailValue => 'Retail value';

  @override
  String get inventoryPotentialProfit => 'Potential profit';

  @override
  String get inventoryViewByCategory => 'View by category';

  @override
  String inventoryMissingCostCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count products without a cost price',
      one: '1 product without a cost price',
    );
    return '$_temp0';
  }

  @override
  String get inventoryViewNoCost => 'View products with no cost';

  @override
  String inventoryNegativeStockCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count products with negative stock excluded',
      one: '1 product with negative stock excluded',
    );
    return '$_temp0';
  }

  @override
  String get inventoryNoStockOnHand => 'No products with stock on hand.';

  @override
  String get inventoryValueExplanation =>
      'Total cost is unit cost × stock on hand. Retail value is regular price × stock on hand. Potential profit is retail value minus total cost. Only active products with positive stock count toward product and unit counts or value. Products with no cost still count toward retail value. Negative stock is excluded and flagged.';

  @override
  String get exportProduct => 'Product';

  @override
  String get exportBarcode => 'Barcode';

  @override
  String get exportCategory => 'Category';

  @override
  String get exportStock => 'Stock';

  @override
  String get exportLowStockLevel => 'Low stock alert at';

  @override
  String get exportUnitPricePhp => 'Unit price (PHP)';

  @override
  String get exportCostPhp => 'Cost (PHP)';

  @override
  String get exportTotalCostPhp => 'Total cost (PHP)';

  @override
  String get exportRetailValuePhp => 'Retail value (PHP)';

  @override
  String get exportTotal => 'TOTAL';

  @override
  String get exportStatus => 'Status';

  @override
  String get exportActive => 'Active';

  @override
  String get exportHidden => 'Hidden';

  @override
  String get salesExportPeriod => 'Period';

  @override
  String get salesExportNetTotal => 'Net total (PHP)';

  @override
  String get salesExportNetSales => 'Net sales (PHP)';

  @override
  String get salesExportEstimatedProfit => 'Estimated profit';

  @override
  String get salesExportProfitNote =>
      'Estimated profit; excludes rent, salaries and other expenses';

  @override
  String get salesExportEstimatedCost => 'Est. cost (PHP)';

  @override
  String get salesExportEstimatedProfitPhp => 'Est. profit (PHP)';

  @override
  String get salesExportMargin => 'Margin (%)';

  @override
  String get salesExportCompletedTransactions => 'Completed transactions';

  @override
  String get salesExportExpenses => 'Expenses (PHP)';

  @override
  String get salesExportNetAfterExpenses => 'Net after expenses (PHP)';

  @override
  String get salesExportChartPeriodStart => 'Chart period start';

  @override
  String get salesExportAmount => 'Amount (PHP)';

  @override
  String get salesExportCost => 'Cost (PHP)';

  @override
  String get salesExportProfit => 'Profit (PHP)';

  @override
  String get salesExportUnitsSold => 'Units sold';

  @override
  String get salesExportDifferentProducts => 'Different products';

  @override
  String get salesExportQuantity => 'Quantity';

  @override
  String get salesExportDiscount => 'Discount (PHP)';

  @override
  String get salesExportCash => 'Cash (PHP)';

  @override
  String get salesExportChange => 'Change (PHP)';

  @override
  String get salesExportGross => 'Gross (PHP)';

  @override
  String get salesExportItemDiscount => 'Item discount (PHP)';

  @override
  String get salesExportNet => 'Net (PHP)';

  @override
  String get salesExportCompleted => 'Completed';

  @override
  String get salesExportPaid => 'Paid';

  @override
  String get salesExportDateTime => 'Date and time';

  @override
  String get salesExportCashier => 'Cashier';

  @override
  String get salesExportRefunded => 'Refunded';

  @override
  String get salesExportVoided => 'Voided';

  @override
  String get salesExportPeriodDaily => 'Daily';

  @override
  String get salesExportPeriodWeekly => 'Weekly';

  @override
  String get salesExportPeriodMonthly => 'Monthly';

  @override
  String get salesExportPeriodTotal => 'All time';

  @override
  String get close => 'Close';

  @override
  String get sampleCashier => 'Sample cashier';

  @override
  String get sampleCustomer => 'Sample customer';

  @override
  String get sampleCustomerNote => 'Customer requested a call before pickup';

  @override
  String get sampleProductOne => 'Sample product A';

  @override
  String get sampleProductTwo => 'Sample product B';

  @override
  String get printerTitle => 'Printer';

  @override
  String get printerBack => 'Back';

  @override
  String printerConnectedTo(String name) {
    return 'Connected to $name';
  }

  @override
  String get printerAvailableOnAndroid => 'Available on Android';

  @override
  String get printerCheckingConnection => 'Checking connection…';

  @override
  String get printerNotConnected => 'Not connected';

  @override
  String printerPaperType(int width) {
    return '$width mm paper · ESC/POS';
  }

  @override
  String get printerSettingsLoading => 'Receipt settings are still loading.';

  @override
  String get printerActionFailed => 'Printer action failed. Please try again.';

  @override
  String get printerAddPair => 'Add / Pair printer';

  @override
  String get printerFindPaired => 'Find paired printers';

  @override
  String get printerTest => 'Test print';

  @override
  String get printerTestSent => 'Test print sent.';

  @override
  String get printerConnectFirst => 'Connect a printer first';

  @override
  String get printerNone => 'No printer yet';

  @override
  String get printerPairInAndroid =>
      'Pair a printer in Android Bluetooth settings first.';

  @override
  String get printerBluetoothDevice => 'Bluetooth device';

  @override
  String get printerConnected => 'Connected';

  @override
  String get printerConnect => 'Connect';

  @override
  String get printerForgetDevice =>
      'Forget this device in Android Bluetooth settings';

  @override
  String get printerForget => 'Forget';

  @override
  String get printerOptions => 'Options';

  @override
  String get printerPaperWidth => 'Paper width';

  @override
  String get printerAutoPrint => 'Auto-print receipt';

  @override
  String get printerAutoPrintHelper => 'Print after payment when connected';

  @override
  String get printerTestPrintLine => 'Bluetooth test print';

  @override
  String get recoveryCodePrintTitle => 'Admin recovery code';

  @override
  String get recoveryStoreSecurely => 'Store this securely.';

  @override
  String get recoveryAnyoneCanReset =>
      'Anyone with this code can reset the admin PIN.';

  @override
  String get recoveryShareSubject => 'Admin recovery code';

  @override
  String recoveryShareText(String code) {
    return 'Admin recovery code: $code\nKeep it private. Anyone with this code can reset the admin PIN.';
  }

  @override
  String get recoveryScreenTitle => 'Save your recovery code';

  @override
  String get recoveryScreenIntro =>
      'Store this code somewhere safe. It is shown only once. Anyone with it can reset your admin PIN.';

  @override
  String get recoveryCodeUnavailable =>
      'This code is no longer available. Sign in and generate a new one in Security settings.';

  @override
  String get recoveryCopyCode => 'Copy code';

  @override
  String get recoveryShareCode => 'Share code';

  @override
  String get recoveryConfirmSaved => 'I saved my recovery code';

  @override
  String get recoveryCodeCopied => 'Code copied.';

  @override
  String get recoverySaveFailed =>
      'Could not save your recovery code. Tap Retry.';

  @override
  String get recoveryReminderFailed => 'Could not set the reminder. Tap Retry.';

  @override
  String get recoveryContinue => 'Continue';

  @override
  String get recoveryRetry => 'Retry';

  @override
  String get recoveryRemindLater => 'Remind me later';

  @override
  String get pleaseWait => 'Please wait…';

  @override
  String get auditLoggedIn => 'Logged in';

  @override
  String get auditWrongPin => 'Wrong PIN';

  @override
  String get auditAccountLocked => 'Account locked';

  @override
  String get auditRecoveryCodeGenerated => 'New recovery code created';

  @override
  String get auditRecoveryCodeSaved => 'Recovery code saved';

  @override
  String get auditRecoveryCodeUsed => 'Recovery code used';

  @override
  String get auditRecoveryFailed => 'Recovery attempt failed';

  @override
  String get auditRecoveryReminderPostponed => 'Recovery reminder postponed';

  @override
  String get auditPinChanged => 'PIN changed';

  @override
  String get auditPinReset => 'PIN reset';

  @override
  String get auditAdminApprovalCompleted => 'Admin approval completed';

  @override
  String get auditAdminApprovalFailed => 'Admin approval failed';

  @override
  String get auditPinConfirmationFailed => 'PIN confirmation failed';

  @override
  String get auditProductAdded => 'Product added';

  @override
  String get auditProductEdited => 'Product edited';

  @override
  String get auditProductDeleted => 'Product deleted';

  @override
  String get auditProductArchived => 'Product archived';

  @override
  String get auditPriceOrCostChanged => 'Price or cost changed';

  @override
  String get auditPriceChanged => 'Price changed';

  @override
  String get auditStockAdded => 'Stock added';

  @override
  String get auditStockAdditionUndone => 'Stock addition undone';

  @override
  String get auditStockAdjusted => 'Stock adjusted';

  @override
  String get auditSaleCompleted => 'Sale completed';

  @override
  String get auditSaleVoided => 'Sale voided';

  @override
  String get auditSaleRefunded => 'Sale refunded';

  @override
  String get auditDiscountApplied => 'Discount applied';

  @override
  String get auditItemDiscountApplied => 'Item discount applied';

  @override
  String get auditCashierItemDiscountLimitChanged =>
      'Cashier item discount limit changed';

  @override
  String get auditReceiptReprinted => 'Receipt reprinted';

  @override
  String get auditExcelImported => 'Excel file imported';

  @override
  String get auditExcelExported => 'Excel file exported';

  @override
  String get auditBackupCreated => 'Backup created';

  @override
  String get auditBackupRestored => 'Backup restored';

  @override
  String get auditShopInfoChanged => 'Shop information changed';

  @override
  String get auditReceiptSettingsChanged => 'Receipt settings changed';

  @override
  String get auditSecuritySettingsChanged => 'Security settings changed';

  @override
  String get auditUserAdded => 'User added';

  @override
  String get auditUserEdited => 'User edited';

  @override
  String get auditUserDeactivated => 'User deactivated';

  @override
  String get auditPrinterConnected => 'Printer connected';

  @override
  String get auditActivityRecorded => 'Activity recorded';

  @override
  String get auditCategoryFailedAttempts => 'Failed attempts';

  @override
  String get auditCategoryAccount => 'Account';

  @override
  String get auditCategoryInventory => 'Inventory';

  @override
  String get auditCategorySales => 'Sales';

  @override
  String get auditCategoryData => 'Data';

  @override
  String get auditCategorySettings => 'Settings';

  @override
  String get auditCategoryOther => 'Other';

  @override
  String get auditTitle => 'Audit log';

  @override
  String get auditLoadFailed => 'Could not load activity. Please try again.';

  @override
  String get auditNoResults => 'No results for these filters.';

  @override
  String get auditNoActivity => 'No activity yet.';

  @override
  String get auditLoadingEntries => 'Loading entries';

  @override
  String get auditLoadMore => 'Load more';

  @override
  String get auditChooseDateRange => 'Choose date range';

  @override
  String get auditAnyDate => 'Any date';

  @override
  String get auditChooseDate => 'Pick date or range';

  @override
  String get auditCustomRange => 'Custom range';

  @override
  String get auditChooseUser => 'Choose user';

  @override
  String get auditAllUsers => 'All users';

  @override
  String get auditChooseAction => 'Choose action';

  @override
  String get auditAllActions => 'All actions';

  @override
  String get auditCouldNotLoadFilter => 'Could not load this filter.';

  @override
  String get auditUser => 'User';

  @override
  String get auditDateAndTime => 'Date and time';

  @override
  String get auditTarget => 'Target';

  @override
  String get auditDetails => 'Details';

  @override
  String get auditBeforeAfter => 'Before → after';

  @override
  String get auditDeviceVersion => 'Device / app version';

  @override
  String get auditNotRecorded => 'Not recorded in this audit entry.';

  @override
  String get auditSearchActivity => 'Search activity';

  @override
  String auditEntryCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entries',
      one: '1 entry',
    );
    return '$_temp0';
  }

  @override
  String get auditClearFilters => 'Clear filters';

  @override
  String auditSemanticEvent(
    String category,
    String title,
    String subtitle,
    String time,
  ) {
    return '$category: $title. $subtitle. $time';
  }

  @override
  String get auditSystem => 'System';

  @override
  String get pinClear => 'Clear';

  @override
  String get pinBackspace => 'Backspace';

  @override
  String get pinLabel => 'PIN';

  @override
  String pinDigitsEntered(int count) {
    return '$count of 4 PIN digits entered';
  }

  @override
  String get loginSelectUser => 'Select user';

  @override
  String get loginOwner => 'Owner';

  @override
  String get loginCashier => 'Cashier';

  @override
  String get loginAccount => 'Account';

  @override
  String get loginWhoSigningIn => 'Who’s signing in?';

  @override
  String get loginEnterFourDigitPin => 'Enter your 4-digit PIN';

  @override
  String get loginNoActiveUsers =>
      'No active users are available. Ask the owner to check your account.';

  @override
  String get loginCouldNotLoadUsers => 'Could not load users.';

  @override
  String get loginFourDigitPin => '4-digit PIN';

  @override
  String get loginChangePin => 'Change your PIN';

  @override
  String loginPinResetBy(String name, String datePart) {
    return 'Your PIN was reset by $name$datePart.';
  }

  @override
  String loginDatePart(String date) {
    return ' on $date';
  }

  @override
  String get loginSetPersonalPin =>
      'Set a personal PIN before using the register.';

  @override
  String get pinStrengthHint => 'Use 4 digits. Avoid 1234 and repeated digits.';

  @override
  String get pinNew => 'New PIN';

  @override
  String get pinConfirmNew => 'Confirm new PIN';

  @override
  String get pinForgot => 'Forgot PIN?';

  @override
  String get pinChooseStrong =>
      'Choose 4 digits other than 1234 or repeated digits.';

  @override
  String get pinMismatch => 'PINs do not match. Enter your new PIN again.';

  @override
  String get pinCouldNotUpdate => 'Could not update the PIN. Try again.';

  @override
  String get pinIncorrect => 'Incorrect PIN. Try again.';

  @override
  String get pinDatabaseFailed => 'Could not access the database. Try again.';

  @override
  String get loginButton => 'Log in';

  @override
  String get pinSave => 'Save PIN';

  @override
  String get loginLogout => 'Log out';

  @override
  String pinLockout(String time) {
    return 'Try again in $time.';
  }

  @override
  String get forgotTitle => 'Forgot PIN?';

  @override
  String get forgotNoUsers => 'No active users are available.';

  @override
  String get forgotBackToSignIn => 'Back to sign-in';

  @override
  String get forgotCouldNotCheckAccount => 'Could not check this account.';

  @override
  String get forgotAskOwner => 'Ask the owner to reset your PIN';

  @override
  String get forgotTemporaryPin =>
      'The owner can give you a temporary PIN that expires after 24 hours.';

  @override
  String get forgotUseRecoveryCode => 'Use your recovery code';

  @override
  String get forgotRecoveryCode => 'Recovery code';

  @override
  String get forgotResetPin => 'Reset PIN';

  @override
  String get forgotCouldNotRecover =>
      'Could not recover this account. Try again.';

  @override
  String get forgotPinMismatch => 'PINs do not match.';

  @override
  String get forgotCouldNotLoadUsers => 'Could not load users.';

  @override
  String get changePinCurrent => 'Current PIN';

  @override
  String get pinChangeTitle => 'Change PIN';

  @override
  String pinDigitsEnteredTotal(int count, int total) {
    return '$count of $total PIN digits entered';
  }

  @override
  String get changePinEnterCurrent => 'Enter your current PIN.';

  @override
  String get changePinChooseNew =>
      'Choose 4 digits other than 1234 or repeated digits.';

  @override
  String get changePinDifferent =>
      'Choose a PIN different from your current PIN.';

  @override
  String get changePinEnterAgain => 'Enter the new PIN again.';

  @override
  String get changePinEnterFourDigits => 'Enter 4 digits.';

  @override
  String get changePinSuccess => 'PIN changed successfully.';

  @override
  String get changePinFailed => 'Could not change the PIN. Please try again.';

  @override
  String get changePinIncorrectCurrent =>
      'Current PIN is incorrect. Try again.';

  @override
  String get shopInfoDiscardTitle => 'Discard changes?';

  @override
  String get shopInfoDiscardMessage => 'Your unsaved changes will be lost.';

  @override
  String get shopInfoKeepEditing => 'Keep editing';

  @override
  String get shopInfoDiscard => 'Discard changes';

  @override
  String get shopInfoBack => 'Back';

  @override
  String get shopInfoName => 'Shop name';

  @override
  String get shopInfoEnterName => 'Enter shop name';

  @override
  String get shopInfoNameHelper => 'Shown in the app header and on receipts.';

  @override
  String get shopInfoAddress => 'Address';

  @override
  String get shopInfoEnterAddress => 'Enter shop address';

  @override
  String get shopInfoAddressHelper => 'Printed beneath the shop name.';

  @override
  String get shopInfoPhone => 'Phone';

  @override
  String get shopInfoEnterPhone => 'Enter phone number';

  @override
  String get shopInfoPhoneHelper =>
      'Optional contact number shown on receipts.';

  @override
  String get shopInfoTinPermit => 'TIN / permit text';

  @override
  String get shopInfoEnterTinPermit => 'Enter TIN or permit text';

  @override
  String get shopInfoTinPermitHelper => 'Optional text printed on receipts.';

  @override
  String get shopInfoCouldNotSave => 'Could not save shop info.';

  @override
  String get saving => 'Saving…';

  @override
  String get receiptPaperPrinting => 'Paper and printing';

  @override
  String get receiptPaperWidth => 'Paper width';

  @override
  String get receiptCopies => 'Copies';

  @override
  String get receiptTextSection => 'Text on receipt';

  @override
  String get receiptFooterText => 'Footer text';

  @override
  String get receiptFooterExample => 'Salamat po! Balik po kayo!';

  @override
  String get receiptFooterTip => 'Tip: add a thank-you message';

  @override
  String get receiptReturnPolicy => 'Return / exchange policy';

  @override
  String get receiptReturnExample =>
      'Example: No return without receipt within 7 days';

  @override
  String get receiptShowSection => 'Show on receipt';

  @override
  String get receiptCashierName => 'Cashier name';

  @override
  String get receiptCustomerName => 'Customer name';

  @override
  String get receiptNumberBarcode => 'Receipt number barcode';

  @override
  String get receiptShowDisclaimer => 'Show disclaimer';

  @override
  String get receiptTryIt => 'Try it';

  @override
  String get receiptPreviewButton => 'Preview receipt';

  @override
  String get receiptPrinting => 'Printing…';

  @override
  String get receiptPrintTest => 'Print test receipt';

  @override
  String get receiptTestSent => 'Test receipt sent.';

  @override
  String get receiptTestFailed => 'Test receipt failed. Please try again.';

  @override
  String get receiptCouldNotSaveSettings => 'Could not save receipt settings.';

  @override
  String get receiptCouldNotLoadSettings => 'Could not load receipt settings.';

  @override
  String get receiptCashierTitle => 'Cashier';

  @override
  String get receiptCustomerTitle => 'Customer';

  @override
  String get receiptBarcodeTitle => 'Barcode';

  @override
  String get receiptOfficialDisclaimerTitle => 'Not an official receipt';

  @override
  String get usersDescription => 'Cashier accounts on this device.';

  @override
  String usersAdminAccountCount(int count, int active) {
    return '$count admin accounts exist ($active active). Existing accounts were kept; adding admins is disabled.';
  }

  @override
  String get usersLoadFailed => 'Could not load accounts.';

  @override
  String get usersEmpty => 'No user accounts yet.';

  @override
  String get usersAddCashier => 'Add cashier';

  @override
  String get usersTemporaryPin => 'Temporary PIN';

  @override
  String get usersEnterTemporaryPin =>
      'Enter a 4-digit PIN. It expires in 24 hours.';

  @override
  String get usersCashierName => 'Cashier name';

  @override
  String get usersCreateAccount => 'Create account';

  @override
  String get usersConfirmPinReset => 'Confirm PIN reset';

  @override
  String usersResetPinDescription(String name) {
    return 'Enter your own admin PIN to reset $name.';
  }

  @override
  String usersTemporaryPinMessage(String name) {
    return '$name must change this PIN after signing in. It expires in 24 hours and is shown once.';
  }

  @override
  String get usersCopy => 'Copy';

  @override
  String get usersShare => 'Share';

  @override
  String usersTemporaryPinShareSubject(String name) {
    return 'Temporary PIN for $name';
  }

  @override
  String usersTemporaryPinShareText(String pin) {
    return 'Temporary POS PIN: $pin. Change it after signing in.';
  }

  @override
  String usersDeactivateQuestion(String name) {
    return 'Deactivate $name?';
  }

  @override
  String get usersDeactivateDescription =>
      'This cashier will no longer be able to sign in. Past sales stay in the records.';

  @override
  String get usersDeactivate => 'Deactivate';

  @override
  String get usersEditCashierName => 'Edit cashier name';

  @override
  String usersManageAccount(String name) {
    return 'Manage $name';
  }

  @override
  String get usersResetPin => 'Reset PIN';

  @override
  String get usersEditName => 'Edit name';

  @override
  String get usersCouldNotSave => 'Could not save the user account.';

  @override
  String get usersActive => 'Active';

  @override
  String get usersDeactivated => 'Deactivated';

  @override
  String get usersMustChangePin => 'Must change PIN';

  @override
  String get securityRecoveryConfirm => 'Confirm recovery code change';

  @override
  String get securityRecoveryConfirmDescription =>
      'Enter your current admin PIN. The previous recovery code will stop working.';

  @override
  String get securityCouldNotGenerateCode =>
      'Could not generate a recovery code.';

  @override
  String get securityCouldNotSave => 'Could not save security settings.';

  @override
  String get securityTitle => 'Security';

  @override
  String get securityAutoLock => 'Auto-lock';

  @override
  String get securityAutoLockDescription =>
      'Lock after the selected time with no touches in the app. Switching apps for under two minutes keeps this screen and cart open.';

  @override
  String get securityLockAfterIdle => 'Lock after idle';

  @override
  String get securityCouldNotLoadAutoLock =>
      'Could not load auto-lock setting.';

  @override
  String get securityOff => 'Off';

  @override
  String securityMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minutes',
      one: '1 minute',
    );
    return '$_temp0';
  }

  @override
  String get securityAdminRecovery => 'Admin recovery';

  @override
  String get securityCouldNotCheckRecovery =>
      'Could not check recovery-code status.';

  @override
  String get securityRecoverySaved => 'Recovery code saved';

  @override
  String get securityRecoverySavePrompt =>
      'Save a recovery code so you can regain admin access.';

  @override
  String get securityGenerateNewCode => 'Generate new code';

  @override
  String get securityOpenAuditLog => 'Open audit log';

  @override
  String countUnits(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count units',
      one: '1 unit',
    );
    return '$_temp0';
  }

  @override
  String get salesNetSales => 'Net sales';

  @override
  String salesTransactionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count transactions',
      one: '1 transaction',
    );
    return '$_temp0';
  }

  @override
  String get salesEstimatedProfit => 'Est. profit';

  @override
  String get salesMargin => 'Margin';

  @override
  String get salesExpenses => 'Expenses';

  @override
  String get salesNetAfterExpenses => 'Net after expenses';

  @override
  String get salesCouldNotLoadExpenses => 'Could not load expenses.';

  @override
  String salesItemsWithoutCost(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items without a cost price',
      one: '1 item without a cost price',
    );
    return '$_temp0';
  }

  @override
  String get salesFixInInventory => 'Fix in Inventory';

  @override
  String salesReceiptNumber(int id) {
    return 'Receipt #$id';
  }

  @override
  String get salesPaidStatus => 'Paid';

  @override
  String salesEstimatedProfitAmount(String amount) {
    return 'Est. profit $amount';
  }

  @override
  String get salesTrend => 'Sales trend';

  @override
  String get salesChartMetric => 'Chart metric';

  @override
  String get salesMetricSales => 'Sales';

  @override
  String get salesMetricProfit => 'Profit';

  @override
  String get salesMetricExpenses => 'Expenses';

  @override
  String get salesReceiptNumberSearchLabel => 'Search receipt number';

  @override
  String get salesReceiptNumberSearchHint => 'Receipt number';

  @override
  String get salesTransactionsHeading => 'Transactions';

  @override
  String get salesNoReceiptsMatch => 'No receipts match this search.';

  @override
  String get salesNoItemsMatch => 'No items match this search.';

  @override
  String get salesChangePeriod => 'Change period';

  @override
  String get salesClearSearch => 'Clear search';

  @override
  String get salesTopFive => 'Top 5 best sellers';

  @override
  String get salesSearchByNameOrBarcode => 'Search by name or barcode';

  @override
  String get salesProductNameOrBarcode => 'Product name or barcode';

  @override
  String get salesHighestSales => 'Highest sales';

  @override
  String get salesHighestProfit => 'Highest profit';

  @override
  String salesBarcodeValue(String barcode) {
    return 'Barcode $barcode';
  }

  @override
  String get salesItemSales => 'Sales';

  @override
  String get salesItemTransactions => 'Item transactions';

  @override
  String get saleCouldNotLoad => 'Could not load transaction.';

  @override
  String get saleRetry => 'Retry';

  @override
  String get saleAdminEstimate => 'Admin estimate';

  @override
  String get saleCost => 'Cost';

  @override
  String get saleProfit => 'Profit';

  @override
  String get saleMargin => 'Margin';

  @override
  String get saleShareReceipt => 'Share receipt';

  @override
  String get saleVoid => 'Void sale';

  @override
  String get saleRefund => 'Refund sale';

  @override
  String saleReverseTitle(String action, int id) {
    return '$action receipt #$id';
  }

  @override
  String saleReverseDescription(String amount, String count) {
    return 'This will return $amount to the customer and restore $count to stock.';
  }

  @override
  String get saleReverseFailed =>
      'Could not reverse the sale. Please try again.';

  @override
  String get salePrintJobSent => 'Print job sent.';

  @override
  String get saleCouldNotReprint => 'Could not reprint the receipt.';

  @override
  String get saleCouldNotShare => 'Could not share receipt.';

  @override
  String get saleUnknownError => 'Something went wrong. Please try again.';

  @override
  String get saleVoidComplete => 'Sale voided and stock restored.';

  @override
  String get saleRefundComplete => 'Sale refunded and stock restored.';

  @override
  String get saleVoided => 'Voided';

  @override
  String get saleRefunded => 'Refunded';

  @override
  String get saleVoidAction => 'Void';

  @override
  String get saleRefundAction => 'Refund';

  @override
  String get saleRetryReprint => 'Retry reprint';

  @override
  String get saleReprint => 'Reprint';

  @override
  String get saleConnectPrinter => 'Connect printer';

  @override
  String salesItemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
    );
    return '$_temp0';
  }

  @override
  String salesUnitCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count units',
      one: '1 unit',
    );
    return '$_temp0';
  }

  @override
  String get inventoryCategories => 'Categories';

  @override
  String inventoryProductCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count products',
      one: '1 product',
    );
    return '$_temp0';
  }

  @override
  String get inventoryActiveCategories => 'Active categories';

  @override
  String get inventoryNoActiveCategories => 'No active categories.';

  @override
  String get inventoryAddCategory => 'Add category';

  @override
  String get inventoryCategoryName => 'Category name';

  @override
  String get inventoryCategoryNameLabel => 'Name';

  @override
  String get inventoryHiddenCategory => 'Hidden';

  @override
  String get inventoryRenameCategory => 'Rename category';

  @override
  String get inventoryDeleteCategory => 'Delete category';

  @override
  String get inventoryMoveCategoryUp => 'Move up';

  @override
  String get inventoryMoveCategoryDown => 'Move down';

  @override
  String get inventoryArchiveCategoryQuestion => 'Archive category?';

  @override
  String get inventoryArchive => 'Archive';

  @override
  String get inventoryCategoryMigrationReport => 'Category migration report';

  @override
  String inventoryCategoryMappingCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count existing category mappings',
      one: '1 existing category mapping',
    );
    return '$_temp0';
  }

  @override
  String get inventoryCategoryLoadFailed => 'Could not load categories. Retry.';

  @override
  String get inventoryMigrationLoadFailed =>
      'Could not load the migration report.';

  @override
  String get inventoryCategoryAddFailed => 'Could not add the category.';

  @override
  String get inventoryCategoryMigrationEmpty =>
      'No legacy category names needed migration.';

  @override
  String get inventoryProductDetails => 'Product details';

  @override
  String get inventoryProductUnavailable => 'This product is not available.';

  @override
  String get inventoryPricing => 'Pricing';

  @override
  String get inventorySellingPrice => 'Selling price';

  @override
  String get inventoryCostPrice => 'Cost price';

  @override
  String get inventoryStock => 'Stock';

  @override
  String get inventoryOnHand => 'On hand';

  @override
  String get inventoryLowStockAlertAt => 'Low stock alert at';

  @override
  String get inventoryDetails => 'Details';

  @override
  String get inventoryNoBarcode => 'No barcode';

  @override
  String get inventoryEditProduct => 'Edit product';

  @override
  String get inventoryAddStock => '+ Stock';

  @override
  String get inventoryDeleteOrArchiveProduct => 'Delete or archive product';

  @override
  String inventoryArchiveProductTitle(String name) {
    return 'Archive $name?';
  }

  @override
  String inventoryDeleteProductTitle(String name) {
    return 'Delete $name?';
  }

  @override
  String get inventoryArchiveProductMessage =>
      'This product has past sales. Archiving keeps receipt history intact.';

  @override
  String get inventoryDeleteProductMessage =>
      'This removes the product from inventory. Stock history is retained.';

  @override
  String inventoryProductAction(String action) {
    return '$action product';
  }

  @override
  String get inventoryLoadingProduct => 'Loading product';

  @override
  String get inventoryCouldNotLoadProduct => 'Could not load product.';

  @override
  String get inventoryOutOfStock => 'Out of stock';

  @override
  String inventoryInStock(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count in stock',
      one: '1 in stock',
    );
    return '$_temp0';
  }

  @override
  String get inventoryLowStatus => 'Low';

  @override
  String get inventorySelectCategoryTitle => 'Select category';

  @override
  String get inventoryAddNewCategory => '+ Add new category';

  @override
  String get inventoryCategoryHidden => 'Hidden';

  @override
  String get inventoryConfirmLargeRestock => 'Confirm large restock';

  @override
  String get inventoryConfirmRestock => 'Confirm restock';

  @override
  String inventoryNowStock(int count) {
    return 'Now: $count';
  }

  @override
  String get inventoryDecreaseQuantity => 'Decrease quantity';

  @override
  String get inventoryIncreaseQuantity => 'Increase quantity';

  @override
  String get inventoryQuantity => 'Quantity';

  @override
  String get inventoryAddNote => 'Add note';

  @override
  String get inventoryNote => 'Note';

  @override
  String get inventorySupplierReceiptHint => 'Supplier or delivery receipt';

  @override
  String get inventoryUpdateCostPrice => 'Update cost price';

  @override
  String get inventoryNewCostPrice => 'New cost price';

  @override
  String inventoryAddStockAmount(int count) {
    return 'Add $count stock';
  }

  @override
  String inventoryNoBarcodeProduct(String barcode) {
    return 'No active product uses barcode $barcode.';
  }

  @override
  String get inventoryReceiveStock => 'Receive stock';

  @override
  String get inventoryStockHistory => 'Stock history';

  @override
  String get inventoryCameraUnavailable =>
      'Camera unavailable. Enter the barcode manually.';

  @override
  String get inventoryCancel => 'Cancel';

  @override
  String get inventoryImportTitle => 'Import Excel';

  @override
  String inventoryImportRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count product rows',
      one: '1 product row',
    );
    return 'Imported $_temp0.';
  }

  @override
  String inventoryRequiredColumns(String columns) {
    return 'Required columns: $columns';
  }

  @override
  String get inventoryChooseExcelFile => 'Choose Excel file';

  @override
  String get inventoryLoadingCategoriesForImport =>
      'Loading categories before import…';

  @override
  String get inventoryEmptyWorksheet => 'This worksheet has no product rows.';

  @override
  String get inventoryUnknownCategories => 'Unknown categories';

  @override
  String get inventoryChooseCategoryImportAction =>
      'Choose how to import these category names.';

  @override
  String get inventoryCreateCategories => 'Create new categories';

  @override
  String get inventoryPutInOthers => 'Put in Others';

  @override
  String get inventoryReviewImport => 'Review import';

  @override
  String get inventoryConfirmImport => 'Confirm import';

  @override
  String get inventoryConfirmAndImport => 'Confirm and import';

  @override
  String get inventoryBackToReview => 'Back to review';

  @override
  String inventoryImportErrorRow(int row) {
    return 'Row $row · Error';
  }

  @override
  String inventoryImportProductRow(int row, String name) {
    return 'Row $row · $name';
  }

  @override
  String inventoryImportUpdateOrAdd(
    String action,
    String barcode,
    String category,
  ) {
    return '$action · $barcode · $category';
  }

  @override
  String inventoryImportStockSummary(int count, int level) {
    return '$count in stock · Low stock level $level';
  }

  @override
  String get inventoryImportAdd => 'Add';

  @override
  String get inventoryImportUpdate => 'Update';

  @override
  String get inventoryDiscardUnsavedTitle => 'Discard unsaved changes?';

  @override
  String get inventorySearchCategories => 'Search categories';

  @override
  String get inventoryNoMatchingCategories => 'No matching categories.';

  @override
  String get inventoryManageCategoriesAdmin =>
      'Manage the categories used by products.';

  @override
  String get inventoryBrowseCategoriesCashier =>
      'Product categories are available for browsing and filtering.';

  @override
  String get inventoryNoCategories =>
      'No categories yet. Add one to organize products.';

  @override
  String inventoryHiddenCategoriesCount(int count) {
    return 'Hidden categories ($count)';
  }

  @override
  String get inventoryHideCategory => 'Hide category';

  @override
  String get inventoryShowCategory => 'Show category';

  @override
  String inventoryArchiveCategoryDescription(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Its $count products remain',
      one: 'Its 1 product remains',
    );
    return 'This hides $name from category choices. $_temp0 in inventory with their existing category.';
  }

  @override
  String inventoryMappedToProducts(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count products',
      one: '1 product',
    );
    return 'Mapped to $name · $_temp0';
  }

  @override
  String get inventoryRenameCategoryDialog => 'Rename category';

  @override
  String get inventoryAdd => 'Add';

  @override
  String get inventoryDelete => 'Delete';

  @override
  String inventoryStockAddedMessage(int quantity, String name, int stock) {
    return 'Added $quantity to $name (now $stock)';
  }

  @override
  String get inventoryUndo => 'Undo';

  @override
  String inventoryStockUndoMessage(String name, int stock) {
    return 'Restock undone for $name (now $stock)';
  }

  @override
  String get inventoryStockAmountPrompt =>
      'Choose or enter an amount to continue.';

  @override
  String get inventoryMaxStockQuantity => 'Enter no more than 100,000 units.';

  @override
  String get inventoryStockLimitReached => 'Stock cannot exceed 100,000 units.';

  @override
  String get inventoryStockQuantityRange =>
      'Enter a quantity from 1 to 100,000.';

  @override
  String inventoryConfirmRestockName(int count, String name) {
    return 'Add $count units to $name?';
  }

  @override
  String get inventoryStockAddedInSession => 'Received in this session';

  @override
  String get inventoryScanToReceive => 'Scan a product barcode to add stock.';

  @override
  String get inventoryProductFoundEnterQuantity =>
      'Product found. Enter the quantity.';

  @override
  String inventoryReceivedCount(int quantity, int stock) {
    return '+$quantity · $stock on hand';
  }

  @override
  String get inventoryCameraError =>
      'The camera could not start. Check camera access and try again.';

  @override
  String get inventoryImportLimit => 'Excel files must be 10 MB or smaller.';

  @override
  String get inventoryImportReadFailed => 'Could not read the Excel workbook.';

  @override
  String get inventoryImportInstructions =>
      'Use the first worksheet of an .xlsx file. Enter prices in pesos, e.g. 123.50. Format barcodes as text to preserve leading zeros. Matching barcodes update existing products.';

  @override
  String inventoryImportRowSummary(int valid, int warnings, int errors) {
    return '$valid valid rows · $warnings category warnings · $errors error rows';
  }

  @override
  String get inventoryNewCategoriesCreated => 'New categories will be created.';

  @override
  String get inventoryProductsUseOthers => 'Products will use Others.';

  @override
  String inventoryImportProductSummary(int count, int invalid) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count products will be added or updated',
      one: '1 product will be added or updated',
    );
    return '$_temp0. $invalid invalid rows will be skipped.';
  }

  @override
  String get inventoryImportUnknownCategoriesFollowChoice =>
      'Unrecognized categories will follow your choice above.';

  @override
  String get inventoryImportChooseFile => 'Choose file';

  @override
  String get inventoryImportReviewRows => 'Review rows';

  @override
  String get inventoryImportConfirmStep => 'Confirm import';

  @override
  String get inventoryInvalidCostPrice => 'Enter a valid cost price.';

  @override
  String get inventoryRestockCostDiffers =>
      'New cost differs from the current cost.';

  @override
  String get inventoryAddProductTitle => 'Add product';

  @override
  String get inventoryEditProductTitle => 'Edit product';

  @override
  String get inventoryProductDiscardMessage =>
      'Your product changes will be lost if you leave this page.';

  @override
  String get inventoryDiscardChanges => 'Discard changes';

  @override
  String get inventoryKeepEditing => 'Keep editing';

  @override
  String get inventoryLoadingCategories => 'Loading categories…';

  @override
  String get inventorySelectCategoryPrompt => 'Select a category';

  @override
  String get inventorySaveChanges => 'Save changes';

  @override
  String get inventorySaveProduct => 'Save product';

  @override
  String inventoryImportStep(int step, int total, String label) {
    return 'Step $step of $total · $label';
  }

  @override
  String get inventoryImportRowHasErrors => 'This row has errors.';

  @override
  String get inventoryLoadingStockHistory => 'Loading stock history';

  @override
  String get inventoryStockHistoryLoadFailed => 'Could not load stock history.';

  @override
  String get inventoryNoStockChanges => 'No stock changes yet.';

  @override
  String get inventoryShowRecentStockChanges => 'Show recent changes';

  @override
  String inventoryViewAllStockChanges(int count) {
    return 'View all $count changes';
  }

  @override
  String inventoryStockQuantity(String quantity, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'units',
      one: 'unit',
    );
    return '$quantity $_temp0';
  }

  @override
  String inventoryStockBeforeAfter(int before, int after) {
    return 'Before $before · After $after';
  }

  @override
  String get inventoryReasonDamaged => 'Damaged';

  @override
  String get inventoryReasonLost => 'Lost';

  @override
  String get inventoryReasonCountCorrection => 'Count correction';

  @override
  String get inventoryReasonOther => 'Other';

  @override
  String get inventoryReasonRestock => 'Restock';

  @override
  String get inventoryReasonUndoRestock => 'Undo restock';

  @override
  String get expenseExport => 'Export expenses to Excel';

  @override
  String get expenseTotal => 'Total expenses';

  @override
  String get expenseLoading => 'Loading expenses';

  @override
  String get expenseEmpty => 'No expenses in this period.';

  @override
  String get expenseOwnEmpty => 'You have not added an expense today.';

  @override
  String get expenseInventoryNote =>
      'Inventory purchases are not expenses. Their cost is counted when the items are sold.';

  @override
  String get expenseInventoryFormNote =>
      'Inventory purchases are not expenses. Their cost is counted when sold.';

  @override
  String get expenseByCategory => 'Spending by category';

  @override
  String get expenseSaveReport => 'Save expenses report';

  @override
  String get expenseReportSaved => 'Expenses report saved.';

  @override
  String get expenseExportFailed => 'Could not export expenses.';

  @override
  String get expenseConfirm => 'Confirm expense';

  @override
  String expenseAmountCheck(String amount) {
    return 'Is $amount correct?';
  }

  @override
  String expenseSaved(String amount, String category) {
    return 'Expense saved: $amount ($category)';
  }

  @override
  String expenseEnteredBy(String name) {
    return 'Entered by $name';
  }

  @override
  String expenseReason(String reason) {
    return 'Reason: $reason';
  }

  @override
  String get expenseVoid => 'Void expense';

  @override
  String get expenseUpdated => 'Expense updated.';

  @override
  String get expenseEdit => 'Edit expense';

  @override
  String get expenseAmount => 'Amount';

  @override
  String get expenseChooseCategory => 'Choose category';

  @override
  String get expenseNoteOptional => 'Note (optional)';

  @override
  String get expenseAddNote => 'Add a note';

  @override
  String get expenseDate => 'Date';

  @override
  String get expenseEnterAmount => 'Enter an amount';

  @override
  String get expenseCheckNote => 'Check the note';

  @override
  String get expenseAddCategory => 'Add expense category';

  @override
  String get expenseSaveFailed => 'Could not save the expense.';

  @override
  String get expenseExportAmount => 'Amount (PHP)';

  @override
  String get expenseExportEnteredBy => 'Entered by';

  @override
  String get commonCategory => 'Category';

  @override
  String get commonEdit => 'Edit';

  @override
  String get commonConfirm => 'Confirm';

  @override
  String get commonLoading => 'Loading';

  @override
  String get commonChooseOption => 'Select an option';

  @override
  String get pageUnavailable => 'This page isn\'t available';

  @override
  String get pageGoHome => 'Go to Home';

  @override
  String get registerExactCash => 'Exact';

  @override
  String registerCashShortBy(String amount) {
    return 'Short by $amount';
  }

  @override
  String get registerSaleFailed => 'Could not save the sale. Please try again.';

  @override
  String get receiptLanguage => 'Receipt language';

  @override
  String get expenseExportStatus => 'Status';

  @override
  String get auditExpenseAdded => 'Expense added';

  @override
  String get auditExpenseEdited => 'Expense edited';

  @override
  String get auditExpenseVoided => 'Expense voided';

  @override
  String get auditExpenseCategoryAdded => 'Expense category added';

  @override
  String get auditCategoryCreated => 'Product category added';

  @override
  String get auditStoreTemplateChanged => 'Store template changed';

  @override
  String get inventoryImportWorkbookEmpty => 'The workbook is empty.';

  @override
  String get inventoryImportTooManyRows =>
      'Excel files can contain up to 10,000 data rows.';

  @override
  String get inventoryImportMissingColumns =>
      'The first worksheet must contain each required column once in row 1.';

  @override
  String inventoryImportUnsupportedCell(String column) {
    return 'Unsupported cell value in $column.';
  }

  @override
  String get inventoryImportTooLong =>
      'Name, barcode, or category text is longer than allowed.';

  @override
  String get inventoryImportNumberRange =>
      'A number is outside the supported range.';

  @override
  String get inventoryImportDuplicateBarcode =>
      'Duplicate barcode in this workbook.';

  @override
  String get receiptLanguageFollowApp => 'Use the POS language';

  @override
  String get receiptLanguageDescription =>
      'Choose the language for new receipts.';

  @override
  String get auditLanguageChanged => 'Language changed';

  @override
  String get auditReceiptLanguageChanged => 'Receipt language changed';

  @override
  String get appTitle => 'POS';

  @override
  String get pinEnterFour => 'Enter a 4-digit PIN.';

  @override
  String get pinIncorrectAdmin => 'Incorrect admin PIN.';

  @override
  String get loginUnlockCurrentUser =>
      'Enter the current user’s PIN to unlock this register.';

  @override
  String get loginAccountUnavailable => 'This account is unavailable.';

  @override
  String get loginTemporaryPinExpired =>
      'Temporary PIN expired. Ask an admin to reset it.';

  @override
  String get forgotPinRule =>
      'Choose a 4-digit PIN that is not 1234 or all the same digit.';

  @override
  String expenseChartPercent(String category, int percent) {
    return '$category: $percent percent of expenses';
  }

  @override
  String expenseCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count expenses',
      one: '1 expense',
    );
    return '$_temp0';
  }

  @override
  String get inventoryExportAllProducts => 'All products';

  @override
  String salesExportFromTo(String start, String end) {
    return '$start to $end';
  }

  @override
  String settingsReceiptSummary(int width, String copies) {
    return '$width mm · $copies';
  }

  @override
  String get productRequiredFields =>
      'Name, barcode and category are required.';

  @override
  String productNonnegativeQuantity(String field) {
    return '$field must be a nonnegative whole number.';
  }

  @override
  String productInvalidMoney(String field) {
    return '$field must be a peso amount with up to two decimal places.';
  }

  @override
  String get productCostField => 'Cost';

  @override
  String get inventoryExportProducts => 'Products';

  @override
  String get inventoryExportUnits => 'Units';

  @override
  String get inventoryExportTotalCost => 'Total cost (PHP)';

  @override
  String get inventoryExportRetail => 'Retail value (PHP)';

  @override
  String get inventoryExportPotentialProfit => 'Potential profit (PHP)';

  @override
  String get inventoryReasonInitialStock => 'Initial stock';

  @override
  String get receiptPageTitle => 'Receipt';

  @override
  String get printerNoAccess =>
      'You do not have access to this printer action.';

  @override
  String get printerBusy => 'The printer is busy. Try again in a moment.';

  @override
  String get printerAndroidRequired =>
      'Bluetooth printing is available on Android.';

  @override
  String get printerNearbyPermission =>
      'Allow Nearby devices access for the POS app in Android settings.';

  @override
  String get printerBluetoothOff => 'Turn on Bluetooth and try again.';

  @override
  String get sessionChanged => 'Your session changed.';

  @override
  String get printerAndroidPairing => 'Pair printers from an Android device.';

  @override
  String get printerPairFirst =>
      'Pair the printer in Android Bluetooth settings first.';

  @override
  String get printerConnectionFailed =>
      'Could not connect. Check that the printer is on and try again.';

  @override
  String get printerConnectBluetooth => 'Connect a Bluetooth printer first.';

  @override
  String get printerWriteFailed =>
      'Could not send the print job. Reconnect the printer and retry.';

  @override
  String get checkoutSignIn => 'Please sign in to check out.';

  @override
  String get checkoutInvalidPayment => 'Enter valid payment details.';

  @override
  String get checkoutRequestChanged => 'Payment request has changed.';

  @override
  String get checkoutEnterAdminPin => 'Enter a 4-digit admin PIN.';

  @override
  String get checkoutInvalidQuantity => 'Invalid cart quantity.';

  @override
  String get checkoutItemUnavailable => 'A cart item is no longer available.';

  @override
  String checkoutStockOrPriceChanged(String name) {
    return 'Stock or price changed for $name. Review the cart.';
  }

  @override
  String get checkoutTotalTooLarge => 'The cart total is too large.';

  @override
  String get checkoutInsufficientCash => 'Cash received is below the total.';

  @override
  String get salesTabReceipts => 'Receipts';

  @override
  String get salesTabItems => 'Items sold';

  @override
  String get salesTabExpenses => 'Expenses';

  @override
  String inventoryDuplicateBarcode(String name) {
    return 'That barcode already belongs to $name.';
  }

  @override
  String get inventoryChangeReasonRequired =>
      'Enter a reason for the stock change.';

  @override
  String inventoryArchivedBarcode(String barcode, String name) {
    return 'Barcode $barcode belongs to archived product $name.';
  }

  @override
  String inventoryMoveProductsFirst(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count products',
      one: '1 product',
    );
    return 'Move $_temp0 first.';
  }

  @override
  String get inventoryCategoryNameRequired => 'Enter a category name.';

  @override
  String get inventoryStockFilter => 'Stock';

  @override
  String get inventoryStockAny => 'Any';

  @override
  String get inventoryStockLowChip => 'Stock: Low stock';

  @override
  String get inventoryStockZeroChip => 'Stock: 0 (out)';

  @override
  String get inventoryStockZeroOption => '0 in stock (out of stock)';

  @override
  String inventoryStockLeftChip(int count) {
    return 'Stock: $count left';
  }

  @override
  String get inventoryStockExactNumber => 'Exact number...';

  @override
  String inventoryStockExactLabel(int count) {
    return 'Exactly $count in stock';
  }

  @override
  String inventoryStockNoResults(int count) {
    return 'No products with exactly $count in stock';
  }

  @override
  String get inventoryStockClear => 'Clear';

  @override
  String get inventorySortHighestStock => 'Highest stock first';

  @override
  String get inventoryCheckStock => 'Check stock';

  @override
  String get inventoryStockSheetTitle => 'Filter by stock';

  @override
  String get inventoryStockApplyFilter => 'Apply filter';

  @override
  String get inventoryLoadMore => 'Load more products';

  @override
  String get inventoryStockExcelHelper => 'Active stock helper';

  @override
  String get inventoryStockExcelNote =>
      'Colors show stock urgency. Names are grouped by exact stock count.';

  @override
  String inventoryStockExcelColumn(int count) {
    return '$count left';
  }

  @override
  String get inventoryStockExcelReorderSoon => 'Reorder soon';

  @override
  String get inventoryStockExcelLow => 'Low';

  @override
  String get inventoryStockExcelVeryLow => 'Very low';

  @override
  String get inventoryStockExcelOut => 'Out of stock';
}
