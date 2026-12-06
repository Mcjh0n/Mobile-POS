import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_fil.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('fil'),
  ];

  /// No description provided for @shopFallback.
  ///
  /// In en, this message translates to:
  /// **'My shop'**
  String get shopFallback;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navInventory.
  ///
  /// In en, this message translates to:
  /// **'Inventory'**
  String get navInventory;

  /// No description provided for @navCashier.
  ///
  /// In en, this message translates to:
  /// **'Cashier'**
  String get navCashier;

  /// No description provided for @navSales.
  ///
  /// In en, this message translates to:
  /// **'Sales'**
  String get navSales;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @languageTitle.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageTitle;

  /// No description provided for @languageSystem.
  ///
  /// In en, this message translates to:
  /// **'Use phone language'**
  String get languageSystem;

  /// No description provided for @languageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @languageFilipino.
  ///
  /// In en, this message translates to:
  /// **'Filipino'**
  String get languageFilipino;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @apply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get apply;

  /// No description provided for @storeTemplateTitle.
  ///
  /// In en, this message translates to:
  /// **'Store template'**
  String get storeTemplateTitle;

  /// No description provided for @storeTemplateDescription.
  ///
  /// In en, this message translates to:
  /// **'Choose starting categories and defaults. Existing data stays as it is.'**
  String get storeTemplateDescription;

  /// No description provided for @templateGeneralRetail.
  ///
  /// In en, this message translates to:
  /// **'General retail'**
  String get templateGeneralRetail;

  /// No description provided for @templateAutoMotorParts.
  ///
  /// In en, this message translates to:
  /// **'Auto and motor parts'**
  String get templateAutoMotorParts;

  /// No description provided for @templateHardware.
  ///
  /// In en, this message translates to:
  /// **'Hardware'**
  String get templateHardware;

  /// No description provided for @templateSchoolOffice.
  ///
  /// In en, this message translates to:
  /// **'School and office supplies'**
  String get templateSchoolOffice;

  /// No description provided for @templateMobileAccessories.
  ///
  /// In en, this message translates to:
  /// **'Mobile accessories'**
  String get templateMobileAccessories;

  /// No description provided for @templateCategoryCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 category} other{{count} categories}} · Low-stock level: {level}'**
  String templateCategoryCount(int count, int level);

  /// No description provided for @settingsPreferences.
  ///
  /// In en, this message translates to:
  /// **'Preferences'**
  String get settingsPreferences;

  /// No description provided for @settingsShop.
  ///
  /// In en, this message translates to:
  /// **'Shop'**
  String get settingsShop;

  /// No description provided for @settingsDevices.
  ///
  /// In en, this message translates to:
  /// **'Devices'**
  String get settingsDevices;

  /// No description provided for @settingsData.
  ///
  /// In en, this message translates to:
  /// **'Data'**
  String get settingsData;

  /// No description provided for @settingsAccount.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get settingsAccount;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @customerNoteOptional.
  ///
  /// In en, this message translates to:
  /// **'Customer note (optional)'**
  String get customerNoteOptional;

  /// No description provided for @customerNameOptional.
  ///
  /// In en, this message translates to:
  /// **'Name (optional)'**
  String get customerNameOptional;

  /// No description provided for @addCustomer.
  ///
  /// In en, this message translates to:
  /// **'Add customer'**
  String get addCustomer;

  /// No description provided for @cashReceived.
  ///
  /// In en, this message translates to:
  /// **'Cash received'**
  String get cashReceived;

  /// No description provided for @completeSale.
  ///
  /// In en, this message translates to:
  /// **'Complete sale'**
  String get completeSale;

  /// No description provided for @processing.
  ///
  /// In en, this message translates to:
  /// **'Processing…'**
  String get processing;

  /// No description provided for @enterCashToEnable.
  ///
  /// In en, this message translates to:
  /// **'Enter the cash received to enable payment.'**
  String get enterCashToEnable;

  /// No description provided for @change.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get change;

  /// No description provided for @receiptCustomer.
  ///
  /// In en, this message translates to:
  /// **'Customer:'**
  String get receiptCustomer;

  /// No description provided for @receiptNote.
  ///
  /// In en, this message translates to:
  /// **'Customer note:'**
  String get receiptNote;

  /// No description provided for @receiptCashier.
  ///
  /// In en, this message translates to:
  /// **'Cashier:'**
  String get receiptCashier;

  /// No description provided for @receiptSubtotal.
  ///
  /// In en, this message translates to:
  /// **'Subtotal'**
  String get receiptSubtotal;

  /// No description provided for @receiptDiscount.
  ///
  /// In en, this message translates to:
  /// **'Discount'**
  String get receiptDiscount;

  /// No description provided for @receiptTotal.
  ///
  /// In en, this message translates to:
  /// **'TOTAL'**
  String get receiptTotal;

  /// No description provided for @receiptCash.
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get receiptCash;

  /// No description provided for @receiptChange.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get receiptChange;

  /// No description provided for @duplicateCopy.
  ///
  /// In en, this message translates to:
  /// **'DUPLICATE COPY'**
  String get duplicateCopy;

  /// No description provided for @voidReceipt.
  ///
  /// In en, this message translates to:
  /// **'VOID'**
  String get voidReceipt;

  /// No description provided for @productBasics.
  ///
  /// In en, this message translates to:
  /// **'Basics'**
  String get productBasics;

  /// No description provided for @productName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get productName;

  /// No description provided for @productBarcode.
  ///
  /// In en, this message translates to:
  /// **'Barcode'**
  String get productBarcode;

  /// No description provided for @scanBarcode.
  ///
  /// In en, this message translates to:
  /// **'Scan barcode'**
  String get scanBarcode;

  /// No description provided for @productPricing.
  ///
  /// In en, this message translates to:
  /// **'Pricing'**
  String get productPricing;

  /// No description provided for @productCostPrice.
  ///
  /// In en, this message translates to:
  /// **'Cost price'**
  String get productCostPrice;

  /// No description provided for @productSellingPrice.
  ///
  /// In en, this message translates to:
  /// **'Selling price'**
  String get productSellingPrice;

  /// No description provided for @productStock.
  ///
  /// In en, this message translates to:
  /// **'Stock'**
  String get productStock;

  /// No description provided for @productStartingStock.
  ///
  /// In en, this message translates to:
  /// **'Starting stock'**
  String get productStartingStock;

  /// No description provided for @productLowStockLevel.
  ///
  /// In en, this message translates to:
  /// **'Low stock level'**
  String get productLowStockLevel;

  /// No description provided for @productAdjustStock.
  ///
  /// In en, this message translates to:
  /// **'Adjust or correct stock'**
  String get productAdjustStock;

  /// No description provided for @productStockOnHandHelper.
  ///
  /// In en, this message translates to:
  /// **'Enter the quantity on hand.'**
  String get productStockOnHandHelper;

  /// No description provided for @productStockHistoryHelper.
  ///
  /// In en, this message translates to:
  /// **'Any stock change is recorded in stock history.'**
  String get productStockHistoryHelper;

  /// No description provided for @productLowStockHelper.
  ///
  /// In en, this message translates to:
  /// **'The item is marked low at or below this amount.'**
  String get productLowStockHelper;

  /// No description provided for @productStockReason.
  ///
  /// In en, this message translates to:
  /// **'Reason for stock change'**
  String get productStockReason;

  /// No description provided for @reason.
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get reason;

  /// No description provided for @reasonDamaged.
  ///
  /// In en, this message translates to:
  /// **'Damaged'**
  String get reasonDamaged;

  /// No description provided for @reasonLost.
  ///
  /// In en, this message translates to:
  /// **'Lost'**
  String get reasonLost;

  /// No description provided for @reasonCountCorrection.
  ///
  /// In en, this message translates to:
  /// **'Count correction'**
  String get reasonCountCorrection;

  /// No description provided for @reasonOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get reasonOther;

  /// No description provided for @productBelowCostWarning.
  ///
  /// In en, this message translates to:
  /// **'The selling price is below cost. Each sale may lose money.'**
  String get productBelowCostWarning;

  /// No description provided for @productSelectCategory.
  ///
  /// In en, this message translates to:
  /// **'Select a category.'**
  String get productSelectCategory;

  /// No description provided for @productSelectValidCategory.
  ///
  /// In en, this message translates to:
  /// **'Select a valid category.'**
  String get productSelectValidCategory;

  /// No description provided for @productSaveError.
  ///
  /// In en, this message translates to:
  /// **'Could not save product. Please try again.'**
  String get productSaveError;

  /// No description provided for @productLowStockAlert.
  ///
  /// In en, this message translates to:
  /// **'Low stock alert at'**
  String get productLowStockAlert;

  /// No description provided for @settingsLanguageRow.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguageRow;

  /// No description provided for @settingsTemplateRow.
  ///
  /// In en, this message translates to:
  /// **'Store template'**
  String get settingsTemplateRow;

  /// No description provided for @couldNotLoadLanguage.
  ///
  /// In en, this message translates to:
  /// **'Could not load language settings.'**
  String get couldNotLoadLanguage;

  /// No description provided for @couldNotLoadTemplate.
  ///
  /// In en, this message translates to:
  /// **'Could not load store template.'**
  String get couldNotLoadTemplate;

  /// No description provided for @couldNotSavePreferences.
  ///
  /// In en, this message translates to:
  /// **'Could not save preferences. Try again.'**
  String get couldNotSavePreferences;

  /// No description provided for @cashPayment.
  ///
  /// In en, this message translates to:
  /// **'Cash payment'**
  String get cashPayment;

  /// No description provided for @receiptNumberLabel.
  ///
  /// In en, this message translates to:
  /// **'Receipt #'**
  String get receiptNumberLabel;

  /// No description provided for @receiptPayment.
  ///
  /// In en, this message translates to:
  /// **'Payment:'**
  String get receiptPayment;

  /// No description provided for @receiptSummary.
  ///
  /// In en, this message translates to:
  /// **'Summary: {itemCount, plural, =1{1 item} other{{itemCount} items}} · {unitCount, plural, =1{1 unit} other{{unitCount} units}}'**
  String receiptSummary(int itemCount, int unitCount);

  /// No description provided for @receiptDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'This is not an official receipt'**
  String get receiptDisclaimer;

  /// No description provided for @paymentComplete.
  ///
  /// In en, this message translates to:
  /// **'Payment complete'**
  String get paymentComplete;

  /// No description provided for @paid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get paid;

  /// No description provided for @saleSummary.
  ///
  /// In en, this message translates to:
  /// **'Sale summary'**
  String get saleSummary;

  /// No description provided for @showFewerItems.
  ///
  /// In en, this message translates to:
  /// **'Show fewer items'**
  String get showFewerItems;

  /// No description provided for @showAllItems.
  ///
  /// In en, this message translates to:
  /// **'Show all {count, plural, =1{1 item} other{{count} items}}'**
  String showAllItems(int count);

  /// No description provided for @receiptPreview.
  ///
  /// In en, this message translates to:
  /// **'Receipt preview'**
  String get receiptPreview;

  /// No description provided for @sendingPrintJob.
  ///
  /// In en, this message translates to:
  /// **'Sending print job…'**
  String get sendingPrintJob;

  /// No description provided for @printJobSent.
  ///
  /// In en, this message translates to:
  /// **'Print job sent.'**
  String get printJobSent;

  /// No description provided for @couldNotPrintReceipt.
  ///
  /// In en, this message translates to:
  /// **'Could not print receipt. The sale is saved.'**
  String get couldNotPrintReceipt;

  /// No description provided for @retryPrint.
  ///
  /// In en, this message translates to:
  /// **'Retry print'**
  String get retryPrint;

  /// No description provided for @printReceiptAgain.
  ///
  /// In en, this message translates to:
  /// **'Print receipt again'**
  String get printReceiptAgain;

  /// No description provided for @printReceipt.
  ///
  /// In en, this message translates to:
  /// **'Print receipt'**
  String get printReceipt;

  /// No description provided for @connectPrinterToPrint.
  ///
  /// In en, this message translates to:
  /// **'Connect printer to print'**
  String get connectPrinterToPrint;

  /// No description provided for @shareReceipt.
  ///
  /// In en, this message translates to:
  /// **'Share receipt'**
  String get shareReceipt;

  /// No description provided for @newSale.
  ///
  /// In en, this message translates to:
  /// **'New sale'**
  String get newSale;

  /// No description provided for @skip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skip;

  /// No description provided for @receiptCouldNotBeShared.
  ///
  /// In en, this message translates to:
  /// **'Receipt could not be shared. Please try again.'**
  String get receiptCouldNotBeShared;

  /// No description provided for @headerGreeting.
  ///
  /// In en, this message translates to:
  /// **'Hi, {name}!'**
  String headerGreeting(String name);

  /// No description provided for @headerGreetingWithShop.
  ///
  /// In en, this message translates to:
  /// **'Hi, {name}! · {shop}'**
  String headerGreetingWithShop(String name, String shop);

  /// No description provided for @lowStockAlerts.
  ///
  /// In en, this message translates to:
  /// **'Low stock alerts'**
  String get lowStockAlerts;

  /// No description provided for @settingsChangeUserQuestion.
  ///
  /// In en, this message translates to:
  /// **'Change user?'**
  String get settingsChangeUserQuestion;

  /// No description provided for @settingsCartWillClear.
  ///
  /// In en, this message translates to:
  /// **'The current cart will be cleared.'**
  String get settingsCartWillClear;

  /// No description provided for @settingsKeepCart.
  ///
  /// In en, this message translates to:
  /// **'Keep cart'**
  String get settingsKeepCart;

  /// No description provided for @settingsDiscardAndChange.
  ///
  /// In en, this message translates to:
  /// **'Discard and change'**
  String get settingsDiscardAndChange;

  /// No description provided for @settingsCouldNotSavePrinter.
  ///
  /// In en, this message translates to:
  /// **'Could not save printer settings.'**
  String get settingsCouldNotSavePrinter;

  /// No description provided for @settingsCouldNotSaveDisplay.
  ///
  /// In en, this message translates to:
  /// **'Could not save display settings.'**
  String get settingsCouldNotSaveDisplay;

  /// No description provided for @settingsCheckingConnection.
  ///
  /// In en, this message translates to:
  /// **'Checking connection…'**
  String get settingsCheckingConnection;

  /// No description provided for @settingsConnected.
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get settingsConnected;

  /// No description provided for @settingsNotConnected.
  ///
  /// In en, this message translates to:
  /// **'Not connected'**
  String get settingsNotConnected;

  /// No description provided for @settingsRecoveryPrompt.
  ///
  /// In en, this message translates to:
  /// **'Save an admin recovery code to regain access if you forget your PIN.'**
  String get settingsRecoveryPrompt;

  /// No description provided for @settingsSetUp.
  ///
  /// In en, this message translates to:
  /// **'Set up'**
  String get settingsSetUp;

  /// No description provided for @settingsCouldNotLoadShop.
  ///
  /// In en, this message translates to:
  /// **'Could not load shop info.'**
  String get settingsCouldNotLoadShop;

  /// No description provided for @settingsShopInfo.
  ///
  /// In en, this message translates to:
  /// **'Shop info'**
  String get settingsShopInfo;

  /// No description provided for @settingsCouldNotLoadReceipt.
  ///
  /// In en, this message translates to:
  /// **'Could not load receipt settings.'**
  String get settingsCouldNotLoadReceipt;

  /// No description provided for @settingsReceipt.
  ///
  /// In en, this message translates to:
  /// **'Receipt settings'**
  String get settingsReceipt;

  /// No description provided for @settingsCopyCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 copy} other{{count} copies}}'**
  String settingsCopyCount(int count);

  /// No description provided for @settingsPrinter.
  ///
  /// In en, this message translates to:
  /// **'Printer'**
  String get settingsPrinter;

  /// No description provided for @settingsAutoPrint.
  ///
  /// In en, this message translates to:
  /// **'Auto-print receipt'**
  String get settingsAutoPrint;

  /// No description provided for @settingsOn.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get settingsOn;

  /// No description provided for @settingsOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get settingsOff;

  /// No description provided for @settingsCouldNotLoadAutoPrint.
  ///
  /// In en, this message translates to:
  /// **'Could not load auto-print settings.'**
  String get settingsCouldNotLoadAutoPrint;

  /// No description provided for @settingsHomeInventoryValue.
  ///
  /// In en, this message translates to:
  /// **'Home inventory value'**
  String get settingsHomeInventoryValue;

  /// No description provided for @settingsCategories.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get settingsCategories;

  /// No description provided for @settingsManageCategories.
  ///
  /// In en, this message translates to:
  /// **'Manage product categories'**
  String get settingsManageCategories;

  /// No description provided for @settingsBackupRestore.
  ///
  /// In en, this message translates to:
  /// **'Backup and restore'**
  String get settingsBackupRestore;

  /// No description provided for @settingsManageSavedData.
  ///
  /// In en, this message translates to:
  /// **'Manage saved data'**
  String get settingsManageSavedData;

  /// No description provided for @settingsAuditLog.
  ///
  /// In en, this message translates to:
  /// **'Audit log'**
  String get settingsAuditLog;

  /// No description provided for @settingsReadChanges.
  ///
  /// In en, this message translates to:
  /// **'Read security and data changes'**
  String get settingsReadChanges;

  /// No description provided for @settingsSecurity.
  ///
  /// In en, this message translates to:
  /// **'Security'**
  String get settingsSecurity;

  /// No description provided for @settingsAutoLockRecovery.
  ///
  /// In en, this message translates to:
  /// **'Auto-lock and recovery'**
  String get settingsAutoLockRecovery;

  /// No description provided for @settingsChangePin.
  ///
  /// In en, this message translates to:
  /// **'Change PIN'**
  String get settingsChangePin;

  /// No description provided for @settingsUpdatePin.
  ///
  /// In en, this message translates to:
  /// **'Update your sign-in PIN'**
  String get settingsUpdatePin;

  /// No description provided for @settingsUsers.
  ///
  /// In en, this message translates to:
  /// **'Users'**
  String get settingsUsers;

  /// No description provided for @settingsManageCashiers.
  ///
  /// In en, this message translates to:
  /// **'Manage cashier accounts'**
  String get settingsManageCashiers;

  /// No description provided for @settingsChangeUser.
  ///
  /// In en, this message translates to:
  /// **'Change user'**
  String get settingsChangeUser;

  /// No description provided for @backupSaveTitle.
  ///
  /// In en, this message translates to:
  /// **'Save POS backup'**
  String get backupSaveTitle;

  /// No description provided for @backupSaved.
  ///
  /// In en, this message translates to:
  /// **'Backup saved.'**
  String get backupSaved;

  /// No description provided for @backupRestoreTitle.
  ///
  /// In en, this message translates to:
  /// **'Restore POS backup?'**
  String get backupRestoreTitle;

  /// No description provided for @backupRestoreDescription.
  ///
  /// In en, this message translates to:
  /// **'Replace all local sales, inventory, users, and settings with {fileName}? Save a backup first if you need the current data. You will sign in again using an account from the restored backup.'**
  String backupRestoreDescription(String fileName);

  /// No description provided for @backupOperationFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not complete the backup operation.'**
  String get backupOperationFailed;

  /// No description provided for @backupTitle.
  ///
  /// In en, this message translates to:
  /// **'Backup and restore'**
  String get backupTitle;

  /// No description provided for @backupSafety.
  ///
  /// In en, this message translates to:
  /// **'Backups include shop data and account PIN hashes. Keep each file private.'**
  String get backupSafety;

  /// No description provided for @backupProtection.
  ///
  /// In en, this message translates to:
  /// **'Backup protection'**
  String get backupProtection;

  /// No description provided for @backupPasswordProtection.
  ///
  /// In en, this message translates to:
  /// **'Protect backups with a password'**
  String get backupPasswordProtection;

  /// No description provided for @backupPasswordForgot.
  ///
  /// In en, this message translates to:
  /// **'If you forget this password, the backup cannot be opened.'**
  String get backupPasswordForgot;

  /// No description provided for @backupPasswordUnprotected.
  ///
  /// In en, this message translates to:
  /// **'Plain backups are not protected and can be opened by anyone with the file.'**
  String get backupPasswordUnprotected;

  /// No description provided for @backupPassword.
  ///
  /// In en, this message translates to:
  /// **'Backup password'**
  String get backupPassword;

  /// No description provided for @backupAtLeastEight.
  ///
  /// In en, this message translates to:
  /// **'At least 8 characters'**
  String get backupAtLeastEight;

  /// No description provided for @backupPasswordHelper.
  ///
  /// In en, this message translates to:
  /// **'Use at least 8 characters. Password is not stored.'**
  String get backupPasswordHelper;

  /// No description provided for @backupSaveOrRestore.
  ///
  /// In en, this message translates to:
  /// **'Save or restore'**
  String get backupSaveOrRestore;

  /// No description provided for @backupSave.
  ///
  /// In en, this message translates to:
  /// **'Save backup'**
  String get backupSave;

  /// No description provided for @backupShare.
  ///
  /// In en, this message translates to:
  /// **'Share backup'**
  String get backupShare;

  /// No description provided for @backupRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore from file'**
  String get backupRestore;

  /// No description provided for @backupEncrypted.
  ///
  /// In en, this message translates to:
  /// **'Encrypted backup'**
  String get backupEncrypted;

  /// No description provided for @backupEnterPassword.
  ///
  /// In en, this message translates to:
  /// **'Enter password'**
  String get backupEnterPassword;

  /// No description provided for @backupContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get backupContinue;

  /// No description provided for @backupShareSubject.
  ///
  /// In en, this message translates to:
  /// **'backup'**
  String get backupShareSubject;

  /// No description provided for @homeReady.
  ///
  /// In en, this message translates to:
  /// **'Ready for the next customer'**
  String get homeReady;

  /// No description provided for @homeNewSale.
  ///
  /// In en, this message translates to:
  /// **'New sale'**
  String get homeNewSale;

  /// No description provided for @homeAddExpense.
  ///
  /// In en, this message translates to:
  /// **'Add expense'**
  String get homeAddExpense;

  /// No description provided for @homeLowStock.
  ///
  /// In en, this message translates to:
  /// **'Low stock'**
  String get homeLowStock;

  /// No description provided for @homeMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get homeMore;

  /// No description provided for @homeCouldNotLoadInventory.
  ///
  /// In en, this message translates to:
  /// **'Could not load inventory.'**
  String get homeCouldNotLoadInventory;

  /// No description provided for @homeNoLowStockItems.
  ///
  /// In en, this message translates to:
  /// **'No low-stock items.'**
  String get homeNoLowStockItems;

  /// No description provided for @homeRecentSales.
  ///
  /// In en, this message translates to:
  /// **'Recent sales'**
  String get homeRecentSales;

  /// No description provided for @homeCouldNotLoadRecentSales.
  ///
  /// In en, this message translates to:
  /// **'Could not load recent sales.'**
  String get homeCouldNotLoadRecentSales;

  /// No description provided for @homeNoSalesYet.
  ///
  /// In en, this message translates to:
  /// **'No sales yet.'**
  String get homeNoSalesYet;

  /// No description provided for @homeCouldNotLoadTodaySales.
  ///
  /// In en, this message translates to:
  /// **'Could not load today’s sales.'**
  String get homeCouldNotLoadTodaySales;

  /// No description provided for @homeSalesToday.
  ///
  /// In en, this message translates to:
  /// **'Sales today'**
  String get homeSalesToday;

  /// No description provided for @homeProfitToday.
  ///
  /// In en, this message translates to:
  /// **'Est. profit today'**
  String get homeProfitToday;

  /// No description provided for @homeExpensesToday.
  ///
  /// In en, this message translates to:
  /// **'Expenses today'**
  String get homeExpensesToday;

  /// No description provided for @homeInventoryValue.
  ///
  /// In en, this message translates to:
  /// **'Inventory value'**
  String get homeInventoryValue;

  /// No description provided for @lowStockAlertsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Low stock alerts (1)} other{Low stock alerts ({count})}}'**
  String lowStockAlertsCount(int count);

  /// No description provided for @homeCloseAlerts.
  ///
  /// In en, this message translates to:
  /// **'Close alerts'**
  String get homeCloseAlerts;

  /// No description provided for @homeCouldNotLoadAlerts.
  ///
  /// In en, this message translates to:
  /// **'Could not load alerts.'**
  String get homeCouldNotLoadAlerts;

  /// No description provided for @homeViewInventory.
  ///
  /// In en, this message translates to:
  /// **'View inventory'**
  String get homeViewInventory;

  /// No description provided for @homeOutOfStock.
  ///
  /// In en, this message translates to:
  /// **'Out of stock'**
  String get homeOutOfStock;

  /// No description provided for @homeStockLowCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 in stock · LOW} other{{count} in stock · LOW}}'**
  String homeStockLowCount(int count);

  /// No description provided for @homeMinimumLevel.
  ///
  /// In en, this message translates to:
  /// **'Min {count}'**
  String homeMinimumLevel(int count);

  /// No description provided for @homeAddStock.
  ///
  /// In en, this message translates to:
  /// **'Add stock'**
  String get homeAddStock;

  /// No description provided for @homePlusStock.
  ///
  /// In en, this message translates to:
  /// **'+ Stock'**
  String get homePlusStock;

  /// No description provided for @registerCartEmpty.
  ///
  /// In en, this message translates to:
  /// **'Cart is empty'**
  String get registerCartEmpty;

  /// No description provided for @registerScanSearch.
  ///
  /// In en, this message translates to:
  /// **'Scan or search a product to start a sale.'**
  String get registerScanSearch;

  /// No description provided for @registerScanItem.
  ///
  /// In en, this message translates to:
  /// **'Scan an item'**
  String get registerScanItem;

  /// No description provided for @registerCartCount.
  ///
  /// In en, this message translates to:
  /// **'Cart ({count, plural, =1{1 item} other{{count} items}})'**
  String registerCartCount(int count);

  /// No description provided for @registerClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get registerClear;

  /// No description provided for @registerSavingSale.
  ///
  /// In en, this message translates to:
  /// **'Saving sale…'**
  String get registerSavingSale;

  /// No description provided for @registerAddItemToEnable.
  ///
  /// In en, this message translates to:
  /// **'Add an item to enable payment.'**
  String get registerAddItemToEnable;

  /// No description provided for @registerReviewTotal.
  ///
  /// In en, this message translates to:
  /// **'Review the cart total and discount.'**
  String get registerReviewTotal;

  /// No description provided for @registerDiscountLabel.
  ///
  /// In en, this message translates to:
  /// **'Discount {discount}'**
  String registerDiscountLabel(String discount);

  /// No description provided for @registerAddDiscount.
  ///
  /// In en, this message translates to:
  /// **'Add discount'**
  String get registerAddDiscount;

  /// No description provided for @registerSubtotal.
  ///
  /// In en, this message translates to:
  /// **'Subtotal'**
  String get registerSubtotal;

  /// No description provided for @registerDiscount.
  ///
  /// In en, this message translates to:
  /// **'Discount'**
  String get registerDiscount;

  /// No description provided for @registerTotal.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get registerTotal;

  /// No description provided for @registerPay.
  ///
  /// In en, this message translates to:
  /// **'Pay'**
  String get registerPay;

  /// No description provided for @registerPayAmount.
  ///
  /// In en, this message translates to:
  /// **'Pay {amount}'**
  String registerPayAmount(String amount);

  /// No description provided for @registerClearCartQuestion.
  ///
  /// In en, this message translates to:
  /// **'Clear cart?'**
  String get registerClearCartQuestion;

  /// No description provided for @registerClearCartMessage.
  ///
  /// In en, this message translates to:
  /// **'Remove {count, plural, =1{1 item} other{{count} items}} from this cart?'**
  String registerClearCartMessage(int count);

  /// No description provided for @registerConfirmClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get registerConfirmClear;

  /// No description provided for @registerUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get registerUndo;

  /// No description provided for @registerRemovedItem.
  ///
  /// In en, this message translates to:
  /// **'Removed {name}'**
  String registerRemovedItem(String name);

  /// No description provided for @registerAddedItem.
  ///
  /// In en, this message translates to:
  /// **'Added: {name}'**
  String registerAddedItem(String name);

  /// No description provided for @registerStockLimit.
  ///
  /// In en, this message translates to:
  /// **'Stock limit reached for {name}.'**
  String registerStockLimit(String name);

  /// No description provided for @registerRemoveBeforeAdd.
  ///
  /// In en, this message translates to:
  /// **'Remove {name} before adding it again.'**
  String registerRemoveBeforeAdd(String name);

  /// No description provided for @registerEnterQuantity.
  ///
  /// In en, this message translates to:
  /// **'Enter quantity'**
  String get registerEnterQuantity;

  /// No description provided for @registerDecreaseQuantity.
  ///
  /// In en, this message translates to:
  /// **'Decrease quantity'**
  String get registerDecreaseQuantity;

  /// No description provided for @registerIncreaseQuantity.
  ///
  /// In en, this message translates to:
  /// **'Increase quantity'**
  String get registerIncreaseQuantity;

  /// No description provided for @searchNameOrBarcode.
  ///
  /// In en, this message translates to:
  /// **'Search name or barcode'**
  String get searchNameOrBarcode;

  /// No description provided for @searchClear.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get searchClear;

  /// No description provided for @searchScanBarcode.
  ///
  /// In en, this message translates to:
  /// **'Scan barcode'**
  String get searchScanBarcode;

  /// No description provided for @searchSearching.
  ///
  /// In en, this message translates to:
  /// **'Searching…'**
  String get searchSearching;

  /// No description provided for @searchCouldNotFindProducts.
  ///
  /// In en, this message translates to:
  /// **'Could not search products.'**
  String get searchCouldNotFindProducts;

  /// No description provided for @searchNoProductFound.
  ///
  /// In en, this message translates to:
  /// **'No product found'**
  String get searchNoProductFound;

  /// No description provided for @searchAddProduct.
  ///
  /// In en, this message translates to:
  /// **'Add product'**
  String get searchAddProduct;

  /// No description provided for @searchNoBarcode.
  ///
  /// In en, this message translates to:
  /// **'No barcode'**
  String get searchNoBarcode;

  /// No description provided for @searchAddProductNamed.
  ///
  /// In en, this message translates to:
  /// **'Add {name}'**
  String searchAddProductNamed(String name);

  /// No description provided for @searchOutOfStock.
  ///
  /// In en, this message translates to:
  /// **'Out of stock'**
  String get searchOutOfStock;

  /// No description provided for @searchStockLowCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 in stock · LOW} other{{count} in stock · LOW}}'**
  String searchStockLowCount(int count);

  /// No description provided for @searchStockCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 in stock} other{{count} in stock}}'**
  String searchStockCount(int count);

  /// No description provided for @cartPriceEach.
  ///
  /// In en, this message translates to:
  /// **'{price} each'**
  String cartPriceEach(String price);

  /// No description provided for @cartRemoveItem.
  ///
  /// In en, this message translates to:
  /// **'Remove item'**
  String get cartRemoveItem;

  /// No description provided for @cartOnlyStock.
  ///
  /// In en, this message translates to:
  /// **'Only {count} in stock'**
  String cartOnlyStock(int count);

  /// No description provided for @registerAddDiscountTitle.
  ///
  /// In en, this message translates to:
  /// **'Add discount'**
  String get registerAddDiscountTitle;

  /// No description provided for @registerCartDiscountTitle.
  ///
  /// In en, this message translates to:
  /// **'Cart discount'**
  String get registerCartDiscountTitle;

  /// No description provided for @registerDiscountPreview.
  ///
  /// In en, this message translates to:
  /// **'{oldTotal} → {newTotal}'**
  String registerDiscountPreview(String oldTotal, String newTotal);

  /// No description provided for @registerEnterDiscountAmount.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount'**
  String get registerEnterDiscountAmount;

  /// No description provided for @registerRemoveDiscount.
  ///
  /// In en, this message translates to:
  /// **'Remove discount'**
  String get registerRemoveDiscount;

  /// No description provided for @registerDiscountType.
  ///
  /// In en, this message translates to:
  /// **'Discount type'**
  String get registerDiscountType;

  /// No description provided for @registerFixedPeso.
  ///
  /// In en, this message translates to:
  /// **'Fixed peso'**
  String get registerFixedPeso;

  /// No description provided for @registerPercentage.
  ///
  /// In en, this message translates to:
  /// **'Percentage'**
  String get registerPercentage;

  /// No description provided for @registerPercentageLabel.
  ///
  /// In en, this message translates to:
  /// **'Percentage (%)'**
  String get registerPercentageLabel;

  /// No description provided for @registerAmountPeso.
  ///
  /// In en, this message translates to:
  /// **'Amount (P)'**
  String get registerAmountPeso;

  /// No description provided for @registerMaxPercent.
  ///
  /// In en, this message translates to:
  /// **'Max 100%'**
  String get registerMaxPercent;

  /// No description provided for @registerDiscountExceeds.
  ///
  /// In en, this message translates to:
  /// **'Discount exceeds the subtotal.'**
  String get registerDiscountExceeds;

  /// No description provided for @registerDiscountNewTotal.
  ///
  /// In en, this message translates to:
  /// **'Discount {discount} · New total {total}'**
  String registerDiscountNewTotal(String discount, String total);

  /// No description provided for @registerAdminPinRequired.
  ///
  /// In en, this message translates to:
  /// **'Admin PIN required to apply'**
  String get registerAdminPinRequired;

  /// No description provided for @registerApply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get registerApply;

  /// No description provided for @registerRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get registerRemove;

  /// No description provided for @registerApproveDiscount.
  ///
  /// In en, this message translates to:
  /// **'Approve discount'**
  String get registerApproveDiscount;

  /// No description provided for @registerAdminPin.
  ///
  /// In en, this message translates to:
  /// **'Admin PIN'**
  String get registerAdminPin;

  /// No description provided for @registerOwnerApprovalLocked.
  ///
  /// In en, this message translates to:
  /// **'Owner approval is temporarily locked.'**
  String get registerOwnerApprovalLocked;

  /// No description provided for @registerApprove.
  ///
  /// In en, this message translates to:
  /// **'Approve'**
  String get registerApprove;

  /// No description provided for @scannerPermissionRequired.
  ///
  /// In en, this message translates to:
  /// **'Camera permission is required to scan barcodes.'**
  String get scannerPermissionRequired;

  /// No description provided for @scannerBackToSearch.
  ///
  /// In en, this message translates to:
  /// **'Back to search'**
  String get scannerBackToSearch;

  /// No description provided for @scannerCameraUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Camera unavailable. Go back to search by barcode.'**
  String get scannerCameraUnavailable;

  /// No description provided for @scannerClose.
  ///
  /// In en, this message translates to:
  /// **'Close scanner'**
  String get scannerClose;

  /// No description provided for @scannerToggleTorch.
  ///
  /// In en, this message translates to:
  /// **'Toggle torch'**
  String get scannerToggleTorch;

  /// No description provided for @registerQuantity.
  ///
  /// In en, this message translates to:
  /// **'Quantity'**
  String get registerQuantity;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @scannerClosed.
  ///
  /// In en, this message translates to:
  /// **'Scanner closed.'**
  String get scannerClosed;

  /// No description provided for @scannerBarcodeNotFound.
  ///
  /// In en, this message translates to:
  /// **'Barcode {barcode} not found'**
  String scannerBarcodeNotFound(String barcode);

  /// No description provided for @scannerAddedDetails.
  ///
  /// In en, this message translates to:
  /// **'{price} each · {count, plural, =1{1 in stock} other{{count} in stock}}'**
  String scannerAddedDetails(String price, int count);

  /// No description provided for @salesTitle.
  ///
  /// In en, this message translates to:
  /// **'Sales'**
  String get salesTitle;

  /// No description provided for @salesTransactions.
  ///
  /// In en, this message translates to:
  /// **'Transactions'**
  String get salesTransactions;

  /// No description provided for @salesItemsSold.
  ///
  /// In en, this message translates to:
  /// **'Items sold'**
  String get salesItemsSold;

  /// No description provided for @salesSearchReceiptNumber.
  ///
  /// In en, this message translates to:
  /// **'Search receipt number'**
  String get salesSearchReceiptNumber;

  /// No description provided for @salesSearchNameBarcode.
  ///
  /// In en, this message translates to:
  /// **'Search name or barcode'**
  String get salesSearchNameBarcode;

  /// No description provided for @salesSearchNameBarcodeHint.
  ///
  /// In en, this message translates to:
  /// **'Name or barcode'**
  String get salesSearchNameBarcodeHint;

  /// No description provided for @salesReceiptNumberHint.
  ///
  /// In en, this message translates to:
  /// **'Receipt number'**
  String get salesReceiptNumberHint;

  /// No description provided for @salesSortItems.
  ///
  /// In en, this message translates to:
  /// **'Sort items'**
  String get salesSortItems;

  /// No description provided for @salesMostSold.
  ///
  /// In en, this message translates to:
  /// **'Most sold'**
  String get salesMostSold;

  /// No description provided for @salesAlphabetical.
  ///
  /// In en, this message translates to:
  /// **'A to Z'**
  String get salesAlphabetical;

  /// No description provided for @salesLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading sales'**
  String get salesLoading;

  /// No description provided for @salesCouldNotLoad.
  ///
  /// In en, this message translates to:
  /// **'Could not load sales.'**
  String get salesCouldNotLoad;

  /// No description provided for @salesNoItemsInPeriod.
  ///
  /// In en, this message translates to:
  /// **'No items sold in this period.'**
  String get salesNoItemsInPeriod;

  /// No description provided for @salesNoTransactionsInPeriod.
  ///
  /// In en, this message translates to:
  /// **'No transactions in this period.'**
  String get salesNoTransactionsInPeriod;

  /// No description provided for @salesExportExcel.
  ///
  /// In en, this message translates to:
  /// **'Export Excel'**
  String get salesExportExcel;

  /// No description provided for @salesSaveReport.
  ///
  /// In en, this message translates to:
  /// **'Save sales report'**
  String get salesSaveReport;

  /// No description provided for @salesReportSaved.
  ///
  /// In en, this message translates to:
  /// **'Sales report saved.'**
  String get salesReportSaved;

  /// No description provided for @salesExportFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not export the sales report.'**
  String get salesExportFailed;

  /// No description provided for @salesAllTimeThrough.
  ///
  /// In en, this message translates to:
  /// **'All time through {date}'**
  String salesAllTimeThrough(String date);

  /// No description provided for @salesToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get salesToday;

  /// No description provided for @salesAllTimeLabel.
  ///
  /// In en, this message translates to:
  /// **'All time'**
  String get salesAllTimeLabel;

  /// No description provided for @salesPickDate.
  ///
  /// In en, this message translates to:
  /// **'Pick date'**
  String get salesPickDate;

  /// No description provided for @salesSelectPeriod.
  ///
  /// In en, this message translates to:
  /// **'Select period'**
  String get salesSelectPeriod;

  /// No description provided for @salesOneDate.
  ///
  /// In en, this message translates to:
  /// **'One date'**
  String get salesOneDate;

  /// No description provided for @salesDateRange.
  ///
  /// In en, this message translates to:
  /// **'Date range'**
  String get salesDateRange;

  /// No description provided for @salesYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get salesYesterday;

  /// No description provided for @salesLast7Days.
  ///
  /// In en, this message translates to:
  /// **'Last 7 days'**
  String get salesLast7Days;

  /// No description provided for @salesThisMonth.
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get salesThisMonth;

  /// No description provided for @salesCustomRange.
  ///
  /// In en, this message translates to:
  /// **'Custom range'**
  String get salesCustomRange;

  /// No description provided for @inventoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Inventory'**
  String get inventoryTitle;

  /// No description provided for @inventoryAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get inventoryAll;

  /// No description provided for @inventoryLowStock.
  ///
  /// In en, this message translates to:
  /// **'Low stock'**
  String get inventoryLowStock;

  /// No description provided for @inventoryNoCostPrice.
  ///
  /// In en, this message translates to:
  /// **'No cost price'**
  String get inventoryNoCostPrice;

  /// No description provided for @inventoryAddProduct.
  ///
  /// In en, this message translates to:
  /// **'Add product'**
  String get inventoryAddProduct;

  /// No description provided for @inventoryActions.
  ///
  /// In en, this message translates to:
  /// **'More inventory actions'**
  String get inventoryActions;

  /// No description provided for @inventoryLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading inventory'**
  String get inventoryLoading;

  /// No description provided for @inventoryCouldNotLoad.
  ///
  /// In en, this message translates to:
  /// **'Could not load inventory.'**
  String get inventoryCouldNotLoad;

  /// No description provided for @inventorySort.
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get inventorySort;

  /// No description provided for @inventorySortProducts.
  ///
  /// In en, this message translates to:
  /// **'Sort products'**
  String get inventorySortProducts;

  /// No description provided for @inventorySortName.
  ///
  /// In en, this message translates to:
  /// **'A to Z'**
  String get inventorySortName;

  /// No description provided for @inventorySortStock.
  ///
  /// In en, this message translates to:
  /// **'Lowest stock'**
  String get inventorySortStock;

  /// No description provided for @inventorySortPrice.
  ///
  /// In en, this message translates to:
  /// **'Highest price'**
  String get inventorySortPrice;

  /// No description provided for @inventoryCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get inventoryCategory;

  /// No description provided for @inventoryClearCategory.
  ///
  /// In en, this message translates to:
  /// **'Clear category filter'**
  String get inventoryClearCategory;

  /// No description provided for @inventoryRetryCategories.
  ///
  /// In en, this message translates to:
  /// **'Could not load categories. Retry'**
  String get inventoryRetryCategories;

  /// No description provided for @inventoryNoProductsAdmin.
  ///
  /// In en, this message translates to:
  /// **'Add your first product to start tracking stock.'**
  String get inventoryNoProductsAdmin;

  /// No description provided for @inventoryNoProductsCashier.
  ///
  /// In en, this message translates to:
  /// **'There are no products to browse yet. Ask the owner to add products.'**
  String get inventoryNoProductsCashier;

  /// No description provided for @inventoryNoResults.
  ///
  /// In en, this message translates to:
  /// **'No products match these filters.'**
  String get inventoryNoResults;

  /// No description provided for @inventoryClearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get inventoryClearFilters;

  /// No description provided for @inventorySearch.
  ///
  /// In en, this message translates to:
  /// **'Search products'**
  String get inventorySearch;

  /// No description provided for @inventorySearchHint.
  ///
  /// In en, this message translates to:
  /// **'Name or barcode'**
  String get inventorySearchHint;

  /// No description provided for @inventoryMinStock.
  ///
  /// In en, this message translates to:
  /// **'Min {count}'**
  String inventoryMinStock(int count);

  /// No description provided for @inventoryPrice.
  ///
  /// In en, this message translates to:
  /// **'Price'**
  String get inventoryPrice;

  /// No description provided for @inventoryCost.
  ///
  /// In en, this message translates to:
  /// **'Cost {amount}'**
  String inventoryCost(String amount);

  /// No description provided for @inventoryStockCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{0 in stock · OUT} =1{1 in stock} other{{count} in stock}}'**
  String inventoryStockCount(int count);

  /// No description provided for @inventoryStockLowCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 in stock · LOW} other{{count} in stock · LOW}}'**
  String inventoryStockLowCount(int count);

  /// No description provided for @inventoryActionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Inventory actions'**
  String get inventoryActionsTitle;

  /// No description provided for @inventoryImportExcel.
  ///
  /// In en, this message translates to:
  /// **'Import Excel'**
  String get inventoryImportExcel;

  /// No description provided for @inventoryExportExcel.
  ///
  /// In en, this message translates to:
  /// **'Export Excel'**
  String get inventoryExportExcel;

  /// No description provided for @inventorySaved.
  ///
  /// In en, this message translates to:
  /// **'Inventory report saved.'**
  String get inventorySaved;

  /// No description provided for @inventoryExportFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not export inventory.'**
  String get inventoryExportFailed;

  /// No description provided for @inventoryActionFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not complete the action. Please try again.'**
  String get inventoryActionFailed;

  /// No description provided for @inventoryValue.
  ///
  /// In en, this message translates to:
  /// **'Inventory value'**
  String get inventoryValue;

  /// No description provided for @inventoryValueByCategory.
  ///
  /// In en, this message translates to:
  /// **'Inventory value by category'**
  String get inventoryValueByCategory;

  /// No description provided for @inventoryAboutValue.
  ///
  /// In en, this message translates to:
  /// **'About inventory value'**
  String get inventoryAboutValue;

  /// No description provided for @inventoryCollapseValue.
  ///
  /// In en, this message translates to:
  /// **'Collapse inventory value'**
  String get inventoryCollapseValue;

  /// No description provided for @inventoryExpandValue.
  ///
  /// In en, this message translates to:
  /// **'Expand inventory value'**
  String get inventoryExpandValue;

  /// No description provided for @inventoryLoadingValue.
  ///
  /// In en, this message translates to:
  /// **'Loading inventory value'**
  String get inventoryLoadingValue;

  /// No description provided for @inventoryCouldNotLoadValue.
  ///
  /// In en, this message translates to:
  /// **'Could not load inventory value.'**
  String get inventoryCouldNotLoadValue;

  /// No description provided for @inventoryRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get inventoryRetry;

  /// No description provided for @inventoryTotalCost.
  ///
  /// In en, this message translates to:
  /// **'Total cost'**
  String get inventoryTotalCost;

  /// No description provided for @inventoryRetailValue.
  ///
  /// In en, this message translates to:
  /// **'Retail value'**
  String get inventoryRetailValue;

  /// No description provided for @inventoryPotentialProfit.
  ///
  /// In en, this message translates to:
  /// **'Potential profit'**
  String get inventoryPotentialProfit;

  /// No description provided for @inventoryViewByCategory.
  ///
  /// In en, this message translates to:
  /// **'View by category'**
  String get inventoryViewByCategory;

  /// No description provided for @inventoryMissingCostCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 product without a cost price} other{{count} products without a cost price}}'**
  String inventoryMissingCostCount(int count);

  /// No description provided for @inventoryViewNoCost.
  ///
  /// In en, this message translates to:
  /// **'View products with no cost'**
  String get inventoryViewNoCost;

  /// No description provided for @inventoryNegativeStockCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 product with negative stock excluded} other{{count} products with negative stock excluded}}'**
  String inventoryNegativeStockCount(int count);

  /// No description provided for @inventoryNoStockOnHand.
  ///
  /// In en, this message translates to:
  /// **'No products with stock on hand.'**
  String get inventoryNoStockOnHand;

  /// No description provided for @inventoryValueExplanation.
  ///
  /// In en, this message translates to:
  /// **'Total cost is unit cost × stock on hand. Retail value is regular price × stock on hand. Potential profit is retail value minus total cost. Only active products with positive stock count toward product and unit counts or value. Products with no cost still count toward retail value. Negative stock is excluded and flagged.'**
  String get inventoryValueExplanation;

  /// No description provided for @exportProduct.
  ///
  /// In en, this message translates to:
  /// **'Product'**
  String get exportProduct;

  /// No description provided for @exportBarcode.
  ///
  /// In en, this message translates to:
  /// **'Barcode'**
  String get exportBarcode;

  /// No description provided for @exportCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get exportCategory;

  /// No description provided for @exportStock.
  ///
  /// In en, this message translates to:
  /// **'Stock'**
  String get exportStock;

  /// No description provided for @exportLowStockLevel.
  ///
  /// In en, this message translates to:
  /// **'Low stock alert at'**
  String get exportLowStockLevel;

  /// No description provided for @exportUnitPricePhp.
  ///
  /// In en, this message translates to:
  /// **'Unit price (PHP)'**
  String get exportUnitPricePhp;

  /// No description provided for @exportCostPhp.
  ///
  /// In en, this message translates to:
  /// **'Cost (PHP)'**
  String get exportCostPhp;

  /// No description provided for @exportTotalCostPhp.
  ///
  /// In en, this message translates to:
  /// **'Total cost (PHP)'**
  String get exportTotalCostPhp;

  /// No description provided for @exportRetailValuePhp.
  ///
  /// In en, this message translates to:
  /// **'Retail value (PHP)'**
  String get exportRetailValuePhp;

  /// No description provided for @exportTotal.
  ///
  /// In en, this message translates to:
  /// **'TOTAL'**
  String get exportTotal;

  /// No description provided for @exportStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get exportStatus;

  /// No description provided for @exportActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get exportActive;

  /// No description provided for @exportHidden.
  ///
  /// In en, this message translates to:
  /// **'Hidden'**
  String get exportHidden;

  /// No description provided for @salesExportPeriod.
  ///
  /// In en, this message translates to:
  /// **'Period'**
  String get salesExportPeriod;

  /// No description provided for @salesExportNetTotal.
  ///
  /// In en, this message translates to:
  /// **'Net total (PHP)'**
  String get salesExportNetTotal;

  /// No description provided for @salesExportNetSales.
  ///
  /// In en, this message translates to:
  /// **'Net sales (PHP)'**
  String get salesExportNetSales;

  /// No description provided for @salesExportEstimatedProfit.
  ///
  /// In en, this message translates to:
  /// **'Estimated profit'**
  String get salesExportEstimatedProfit;

  /// No description provided for @salesExportProfitNote.
  ///
  /// In en, this message translates to:
  /// **'Estimated profit; excludes rent, salaries and other expenses'**
  String get salesExportProfitNote;

  /// No description provided for @salesExportEstimatedCost.
  ///
  /// In en, this message translates to:
  /// **'Est. cost (PHP)'**
  String get salesExportEstimatedCost;

  /// No description provided for @salesExportEstimatedProfitPhp.
  ///
  /// In en, this message translates to:
  /// **'Est. profit (PHP)'**
  String get salesExportEstimatedProfitPhp;

  /// No description provided for @salesExportMargin.
  ///
  /// In en, this message translates to:
  /// **'Margin (%)'**
  String get salesExportMargin;

  /// No description provided for @salesExportCompletedTransactions.
  ///
  /// In en, this message translates to:
  /// **'Completed transactions'**
  String get salesExportCompletedTransactions;

  /// No description provided for @salesExportExpenses.
  ///
  /// In en, this message translates to:
  /// **'Expenses (PHP)'**
  String get salesExportExpenses;

  /// No description provided for @salesExportNetAfterExpenses.
  ///
  /// In en, this message translates to:
  /// **'Net after expenses (PHP)'**
  String get salesExportNetAfterExpenses;

  /// No description provided for @salesExportChartPeriodStart.
  ///
  /// In en, this message translates to:
  /// **'Chart period start'**
  String get salesExportChartPeriodStart;

  /// No description provided for @salesExportAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount (PHP)'**
  String get salesExportAmount;

  /// No description provided for @salesExportCost.
  ///
  /// In en, this message translates to:
  /// **'Cost (PHP)'**
  String get salesExportCost;

  /// No description provided for @salesExportProfit.
  ///
  /// In en, this message translates to:
  /// **'Profit (PHP)'**
  String get salesExportProfit;

  /// No description provided for @salesExportUnitsSold.
  ///
  /// In en, this message translates to:
  /// **'Units sold'**
  String get salesExportUnitsSold;

  /// No description provided for @salesExportDifferentProducts.
  ///
  /// In en, this message translates to:
  /// **'Different products'**
  String get salesExportDifferentProducts;

  /// No description provided for @salesExportQuantity.
  ///
  /// In en, this message translates to:
  /// **'Quantity'**
  String get salesExportQuantity;

  /// No description provided for @salesExportDiscount.
  ///
  /// In en, this message translates to:
  /// **'Discount (PHP)'**
  String get salesExportDiscount;

  /// No description provided for @salesExportCash.
  ///
  /// In en, this message translates to:
  /// **'Cash (PHP)'**
  String get salesExportCash;

  /// No description provided for @salesExportChange.
  ///
  /// In en, this message translates to:
  /// **'Change (PHP)'**
  String get salesExportChange;

  /// No description provided for @salesExportGross.
  ///
  /// In en, this message translates to:
  /// **'Gross (PHP)'**
  String get salesExportGross;

  /// No description provided for @salesExportItemDiscount.
  ///
  /// In en, this message translates to:
  /// **'Item discount (PHP)'**
  String get salesExportItemDiscount;

  /// No description provided for @salesExportNet.
  ///
  /// In en, this message translates to:
  /// **'Net (PHP)'**
  String get salesExportNet;

  /// No description provided for @salesExportCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get salesExportCompleted;

  /// No description provided for @salesExportPaid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get salesExportPaid;

  /// No description provided for @salesExportDateTime.
  ///
  /// In en, this message translates to:
  /// **'Date and time'**
  String get salesExportDateTime;

  /// No description provided for @salesExportCashier.
  ///
  /// In en, this message translates to:
  /// **'Cashier'**
  String get salesExportCashier;

  /// No description provided for @salesExportRefunded.
  ///
  /// In en, this message translates to:
  /// **'Refunded'**
  String get salesExportRefunded;

  /// No description provided for @salesExportVoided.
  ///
  /// In en, this message translates to:
  /// **'Voided'**
  String get salesExportVoided;

  /// No description provided for @salesExportPeriodDaily.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get salesExportPeriodDaily;

  /// No description provided for @salesExportPeriodWeekly.
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get salesExportPeriodWeekly;

  /// No description provided for @salesExportPeriodMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get salesExportPeriodMonthly;

  /// No description provided for @salesExportPeriodTotal.
  ///
  /// In en, this message translates to:
  /// **'All time'**
  String get salesExportPeriodTotal;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @sampleCashier.
  ///
  /// In en, this message translates to:
  /// **'Sample cashier'**
  String get sampleCashier;

  /// No description provided for @sampleCustomer.
  ///
  /// In en, this message translates to:
  /// **'Sample customer'**
  String get sampleCustomer;

  /// No description provided for @sampleCustomerNote.
  ///
  /// In en, this message translates to:
  /// **'Customer requested a call before pickup'**
  String get sampleCustomerNote;

  /// No description provided for @sampleProductOne.
  ///
  /// In en, this message translates to:
  /// **'Sample product A'**
  String get sampleProductOne;

  /// No description provided for @sampleProductTwo.
  ///
  /// In en, this message translates to:
  /// **'Sample product B'**
  String get sampleProductTwo;

  /// No description provided for @printerTitle.
  ///
  /// In en, this message translates to:
  /// **'Printer'**
  String get printerTitle;

  /// No description provided for @printerBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get printerBack;

  /// No description provided for @printerConnectedTo.
  ///
  /// In en, this message translates to:
  /// **'Connected to {name}'**
  String printerConnectedTo(String name);

  /// No description provided for @printerAvailableOnAndroid.
  ///
  /// In en, this message translates to:
  /// **'Available on Android'**
  String get printerAvailableOnAndroid;

  /// No description provided for @printerCheckingConnection.
  ///
  /// In en, this message translates to:
  /// **'Checking connection…'**
  String get printerCheckingConnection;

  /// No description provided for @printerNotConnected.
  ///
  /// In en, this message translates to:
  /// **'Not connected'**
  String get printerNotConnected;

  /// No description provided for @printerPaperType.
  ///
  /// In en, this message translates to:
  /// **'{width} mm paper · ESC/POS'**
  String printerPaperType(int width);

  /// No description provided for @printerSettingsLoading.
  ///
  /// In en, this message translates to:
  /// **'Receipt settings are still loading.'**
  String get printerSettingsLoading;

  /// No description provided for @printerActionFailed.
  ///
  /// In en, this message translates to:
  /// **'Printer action failed. Please try again.'**
  String get printerActionFailed;

  /// No description provided for @printerAddPair.
  ///
  /// In en, this message translates to:
  /// **'Add / Pair printer'**
  String get printerAddPair;

  /// No description provided for @printerFindPaired.
  ///
  /// In en, this message translates to:
  /// **'Find paired printers'**
  String get printerFindPaired;

  /// No description provided for @printerTest.
  ///
  /// In en, this message translates to:
  /// **'Test print'**
  String get printerTest;

  /// No description provided for @printerTestSent.
  ///
  /// In en, this message translates to:
  /// **'Test print sent.'**
  String get printerTestSent;

  /// No description provided for @printerConnectFirst.
  ///
  /// In en, this message translates to:
  /// **'Connect a printer first'**
  String get printerConnectFirst;

  /// No description provided for @printerNone.
  ///
  /// In en, this message translates to:
  /// **'No printer yet'**
  String get printerNone;

  /// No description provided for @printerPairInAndroid.
  ///
  /// In en, this message translates to:
  /// **'Pair a printer in Android Bluetooth settings first.'**
  String get printerPairInAndroid;

  /// No description provided for @printerBluetoothDevice.
  ///
  /// In en, this message translates to:
  /// **'Bluetooth device'**
  String get printerBluetoothDevice;

  /// No description provided for @printerConnected.
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get printerConnected;

  /// No description provided for @printerConnect.
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get printerConnect;

  /// No description provided for @printerForgetDevice.
  ///
  /// In en, this message translates to:
  /// **'Forget this device in Android Bluetooth settings'**
  String get printerForgetDevice;

  /// No description provided for @printerForget.
  ///
  /// In en, this message translates to:
  /// **'Forget'**
  String get printerForget;

  /// No description provided for @printerOptions.
  ///
  /// In en, this message translates to:
  /// **'Options'**
  String get printerOptions;

  /// No description provided for @printerPaperWidth.
  ///
  /// In en, this message translates to:
  /// **'Paper width'**
  String get printerPaperWidth;

  /// No description provided for @printerAutoPrint.
  ///
  /// In en, this message translates to:
  /// **'Auto-print receipt'**
  String get printerAutoPrint;

  /// No description provided for @printerAutoPrintHelper.
  ///
  /// In en, this message translates to:
  /// **'Print after payment when connected'**
  String get printerAutoPrintHelper;

  /// No description provided for @printerTestPrintLine.
  ///
  /// In en, this message translates to:
  /// **'Bluetooth test print'**
  String get printerTestPrintLine;

  /// No description provided for @recoveryCodePrintTitle.
  ///
  /// In en, this message translates to:
  /// **'Admin recovery code'**
  String get recoveryCodePrintTitle;

  /// No description provided for @recoveryStoreSecurely.
  ///
  /// In en, this message translates to:
  /// **'Store this securely.'**
  String get recoveryStoreSecurely;

  /// No description provided for @recoveryAnyoneCanReset.
  ///
  /// In en, this message translates to:
  /// **'Anyone with this code can reset the admin PIN.'**
  String get recoveryAnyoneCanReset;

  /// No description provided for @recoveryShareSubject.
  ///
  /// In en, this message translates to:
  /// **'Admin recovery code'**
  String get recoveryShareSubject;

  /// No description provided for @recoveryShareText.
  ///
  /// In en, this message translates to:
  /// **'Admin recovery code: {code}\nKeep it private. Anyone with this code can reset the admin PIN.'**
  String recoveryShareText(String code);

  /// No description provided for @recoveryScreenTitle.
  ///
  /// In en, this message translates to:
  /// **'Save your recovery code'**
  String get recoveryScreenTitle;

  /// No description provided for @recoveryScreenIntro.
  ///
  /// In en, this message translates to:
  /// **'Store this code somewhere safe. It is shown only once. Anyone with it can reset your admin PIN.'**
  String get recoveryScreenIntro;

  /// No description provided for @recoveryCodeUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This code is no longer available. Sign in and generate a new one in Security settings.'**
  String get recoveryCodeUnavailable;

  /// No description provided for @recoveryCopyCode.
  ///
  /// In en, this message translates to:
  /// **'Copy code'**
  String get recoveryCopyCode;

  /// No description provided for @recoveryShareCode.
  ///
  /// In en, this message translates to:
  /// **'Share code'**
  String get recoveryShareCode;

  /// No description provided for @recoveryConfirmSaved.
  ///
  /// In en, this message translates to:
  /// **'I saved my recovery code'**
  String get recoveryConfirmSaved;

  /// No description provided for @recoveryCodeCopied.
  ///
  /// In en, this message translates to:
  /// **'Code copied.'**
  String get recoveryCodeCopied;

  /// No description provided for @recoverySaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save your recovery code. Tap Retry.'**
  String get recoverySaveFailed;

  /// No description provided for @recoveryReminderFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not set the reminder. Tap Retry.'**
  String get recoveryReminderFailed;

  /// No description provided for @recoveryContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get recoveryContinue;

  /// No description provided for @recoveryRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get recoveryRetry;

  /// No description provided for @recoveryRemindLater.
  ///
  /// In en, this message translates to:
  /// **'Remind me later'**
  String get recoveryRemindLater;

  /// No description provided for @pleaseWait.
  ///
  /// In en, this message translates to:
  /// **'Please wait…'**
  String get pleaseWait;

  /// No description provided for @auditLoggedIn.
  ///
  /// In en, this message translates to:
  /// **'Logged in'**
  String get auditLoggedIn;

  /// No description provided for @auditWrongPin.
  ///
  /// In en, this message translates to:
  /// **'Wrong PIN'**
  String get auditWrongPin;

  /// No description provided for @auditAccountLocked.
  ///
  /// In en, this message translates to:
  /// **'Account locked'**
  String get auditAccountLocked;

  /// No description provided for @auditRecoveryCodeGenerated.
  ///
  /// In en, this message translates to:
  /// **'New recovery code created'**
  String get auditRecoveryCodeGenerated;

  /// No description provided for @auditRecoveryCodeSaved.
  ///
  /// In en, this message translates to:
  /// **'Recovery code saved'**
  String get auditRecoveryCodeSaved;

  /// No description provided for @auditRecoveryCodeUsed.
  ///
  /// In en, this message translates to:
  /// **'Recovery code used'**
  String get auditRecoveryCodeUsed;

  /// No description provided for @auditRecoveryFailed.
  ///
  /// In en, this message translates to:
  /// **'Recovery attempt failed'**
  String get auditRecoveryFailed;

  /// No description provided for @auditRecoveryReminderPostponed.
  ///
  /// In en, this message translates to:
  /// **'Recovery reminder postponed'**
  String get auditRecoveryReminderPostponed;

  /// No description provided for @auditPinChanged.
  ///
  /// In en, this message translates to:
  /// **'PIN changed'**
  String get auditPinChanged;

  /// No description provided for @auditPinReset.
  ///
  /// In en, this message translates to:
  /// **'PIN reset'**
  String get auditPinReset;

  /// No description provided for @auditAdminApprovalCompleted.
  ///
  /// In en, this message translates to:
  /// **'Admin approval completed'**
  String get auditAdminApprovalCompleted;

  /// No description provided for @auditAdminApprovalFailed.
  ///
  /// In en, this message translates to:
  /// **'Admin approval failed'**
  String get auditAdminApprovalFailed;

  /// No description provided for @auditPinConfirmationFailed.
  ///
  /// In en, this message translates to:
  /// **'PIN confirmation failed'**
  String get auditPinConfirmationFailed;

  /// No description provided for @auditProductAdded.
  ///
  /// In en, this message translates to:
  /// **'Product added'**
  String get auditProductAdded;

  /// No description provided for @auditProductEdited.
  ///
  /// In en, this message translates to:
  /// **'Product edited'**
  String get auditProductEdited;

  /// No description provided for @auditProductDeleted.
  ///
  /// In en, this message translates to:
  /// **'Product deleted'**
  String get auditProductDeleted;

  /// No description provided for @auditProductArchived.
  ///
  /// In en, this message translates to:
  /// **'Product archived'**
  String get auditProductArchived;

  /// No description provided for @auditPriceOrCostChanged.
  ///
  /// In en, this message translates to:
  /// **'Price or cost changed'**
  String get auditPriceOrCostChanged;

  /// No description provided for @auditPriceChanged.
  ///
  /// In en, this message translates to:
  /// **'Price changed'**
  String get auditPriceChanged;

  /// No description provided for @auditStockAdded.
  ///
  /// In en, this message translates to:
  /// **'Stock added'**
  String get auditStockAdded;

  /// No description provided for @auditStockAdditionUndone.
  ///
  /// In en, this message translates to:
  /// **'Stock addition undone'**
  String get auditStockAdditionUndone;

  /// No description provided for @auditStockAdjusted.
  ///
  /// In en, this message translates to:
  /// **'Stock adjusted'**
  String get auditStockAdjusted;

  /// No description provided for @auditSaleCompleted.
  ///
  /// In en, this message translates to:
  /// **'Sale completed'**
  String get auditSaleCompleted;

  /// No description provided for @auditSaleVoided.
  ///
  /// In en, this message translates to:
  /// **'Sale voided'**
  String get auditSaleVoided;

  /// No description provided for @auditSaleRefunded.
  ///
  /// In en, this message translates to:
  /// **'Sale refunded'**
  String get auditSaleRefunded;

  /// No description provided for @auditDiscountApplied.
  ///
  /// In en, this message translates to:
  /// **'Discount applied'**
  String get auditDiscountApplied;

  /// No description provided for @auditItemDiscountApplied.
  ///
  /// In en, this message translates to:
  /// **'Item discount applied'**
  String get auditItemDiscountApplied;

  /// No description provided for @auditCashierItemDiscountLimitChanged.
  ///
  /// In en, this message translates to:
  /// **'Cashier item discount limit changed'**
  String get auditCashierItemDiscountLimitChanged;

  /// No description provided for @auditReceiptReprinted.
  ///
  /// In en, this message translates to:
  /// **'Receipt reprinted'**
  String get auditReceiptReprinted;

  /// No description provided for @auditExcelImported.
  ///
  /// In en, this message translates to:
  /// **'Excel file imported'**
  String get auditExcelImported;

  /// No description provided for @auditExcelExported.
  ///
  /// In en, this message translates to:
  /// **'Excel file exported'**
  String get auditExcelExported;

  /// No description provided for @auditBackupCreated.
  ///
  /// In en, this message translates to:
  /// **'Backup created'**
  String get auditBackupCreated;

  /// No description provided for @auditBackupRestored.
  ///
  /// In en, this message translates to:
  /// **'Backup restored'**
  String get auditBackupRestored;

  /// No description provided for @auditShopInfoChanged.
  ///
  /// In en, this message translates to:
  /// **'Shop information changed'**
  String get auditShopInfoChanged;

  /// No description provided for @auditReceiptSettingsChanged.
  ///
  /// In en, this message translates to:
  /// **'Receipt settings changed'**
  String get auditReceiptSettingsChanged;

  /// No description provided for @auditSecuritySettingsChanged.
  ///
  /// In en, this message translates to:
  /// **'Security settings changed'**
  String get auditSecuritySettingsChanged;

  /// No description provided for @auditUserAdded.
  ///
  /// In en, this message translates to:
  /// **'User added'**
  String get auditUserAdded;

  /// No description provided for @auditUserEdited.
  ///
  /// In en, this message translates to:
  /// **'User edited'**
  String get auditUserEdited;

  /// No description provided for @auditUserDeactivated.
  ///
  /// In en, this message translates to:
  /// **'User deactivated'**
  String get auditUserDeactivated;

  /// No description provided for @auditPrinterConnected.
  ///
  /// In en, this message translates to:
  /// **'Printer connected'**
  String get auditPrinterConnected;

  /// No description provided for @auditActivityRecorded.
  ///
  /// In en, this message translates to:
  /// **'Activity recorded'**
  String get auditActivityRecorded;

  /// No description provided for @auditCategoryFailedAttempts.
  ///
  /// In en, this message translates to:
  /// **'Failed attempts'**
  String get auditCategoryFailedAttempts;

  /// No description provided for @auditCategoryAccount.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get auditCategoryAccount;

  /// No description provided for @auditCategoryInventory.
  ///
  /// In en, this message translates to:
  /// **'Inventory'**
  String get auditCategoryInventory;

  /// No description provided for @auditCategorySales.
  ///
  /// In en, this message translates to:
  /// **'Sales'**
  String get auditCategorySales;

  /// No description provided for @auditCategoryData.
  ///
  /// In en, this message translates to:
  /// **'Data'**
  String get auditCategoryData;

  /// No description provided for @auditCategorySettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get auditCategorySettings;

  /// No description provided for @auditCategoryOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get auditCategoryOther;

  /// No description provided for @auditTitle.
  ///
  /// In en, this message translates to:
  /// **'Audit log'**
  String get auditTitle;

  /// No description provided for @auditLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load activity. Please try again.'**
  String get auditLoadFailed;

  /// No description provided for @auditNoResults.
  ///
  /// In en, this message translates to:
  /// **'No results for these filters.'**
  String get auditNoResults;

  /// No description provided for @auditNoActivity.
  ///
  /// In en, this message translates to:
  /// **'No activity yet.'**
  String get auditNoActivity;

  /// No description provided for @auditLoadingEntries.
  ///
  /// In en, this message translates to:
  /// **'Loading entries'**
  String get auditLoadingEntries;

  /// No description provided for @auditLoadMore.
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get auditLoadMore;

  /// No description provided for @auditChooseDateRange.
  ///
  /// In en, this message translates to:
  /// **'Choose date range'**
  String get auditChooseDateRange;

  /// No description provided for @auditAnyDate.
  ///
  /// In en, this message translates to:
  /// **'Any date'**
  String get auditAnyDate;

  /// No description provided for @auditChooseDate.
  ///
  /// In en, this message translates to:
  /// **'Pick date or range'**
  String get auditChooseDate;

  /// No description provided for @auditCustomRange.
  ///
  /// In en, this message translates to:
  /// **'Custom range'**
  String get auditCustomRange;

  /// No description provided for @auditChooseUser.
  ///
  /// In en, this message translates to:
  /// **'Choose user'**
  String get auditChooseUser;

  /// No description provided for @auditAllUsers.
  ///
  /// In en, this message translates to:
  /// **'All users'**
  String get auditAllUsers;

  /// No description provided for @auditChooseAction.
  ///
  /// In en, this message translates to:
  /// **'Choose action'**
  String get auditChooseAction;

  /// No description provided for @auditAllActions.
  ///
  /// In en, this message translates to:
  /// **'All actions'**
  String get auditAllActions;

  /// No description provided for @auditCouldNotLoadFilter.
  ///
  /// In en, this message translates to:
  /// **'Could not load this filter.'**
  String get auditCouldNotLoadFilter;

  /// No description provided for @auditUser.
  ///
  /// In en, this message translates to:
  /// **'User'**
  String get auditUser;

  /// No description provided for @auditDateAndTime.
  ///
  /// In en, this message translates to:
  /// **'Date and time'**
  String get auditDateAndTime;

  /// No description provided for @auditTarget.
  ///
  /// In en, this message translates to:
  /// **'Target'**
  String get auditTarget;

  /// No description provided for @auditDetails.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get auditDetails;

  /// No description provided for @auditBeforeAfter.
  ///
  /// In en, this message translates to:
  /// **'Before → after'**
  String get auditBeforeAfter;

  /// No description provided for @auditDeviceVersion.
  ///
  /// In en, this message translates to:
  /// **'Device / app version'**
  String get auditDeviceVersion;

  /// No description provided for @auditNotRecorded.
  ///
  /// In en, this message translates to:
  /// **'Not recorded in this audit entry.'**
  String get auditNotRecorded;

  /// No description provided for @auditSearchActivity.
  ///
  /// In en, this message translates to:
  /// **'Search activity'**
  String get auditSearchActivity;

  /// No description provided for @auditEntryCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 entry} other{{count} entries}}'**
  String auditEntryCount(int count);

  /// No description provided for @auditClearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get auditClearFilters;

  /// No description provided for @auditSemanticEvent.
  ///
  /// In en, this message translates to:
  /// **'{category}: {title}. {subtitle}. {time}'**
  String auditSemanticEvent(
    String category,
    String title,
    String subtitle,
    String time,
  );

  /// No description provided for @auditSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get auditSystem;

  /// No description provided for @pinClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get pinClear;

  /// No description provided for @pinBackspace.
  ///
  /// In en, this message translates to:
  /// **'Backspace'**
  String get pinBackspace;

  /// No description provided for @pinLabel.
  ///
  /// In en, this message translates to:
  /// **'PIN'**
  String get pinLabel;

  /// No description provided for @pinDigitsEntered.
  ///
  /// In en, this message translates to:
  /// **'{count} of 4 PIN digits entered'**
  String pinDigitsEntered(int count);

  /// No description provided for @loginSelectUser.
  ///
  /// In en, this message translates to:
  /// **'Select user'**
  String get loginSelectUser;

  /// No description provided for @loginOwner.
  ///
  /// In en, this message translates to:
  /// **'Owner'**
  String get loginOwner;

  /// No description provided for @loginCashier.
  ///
  /// In en, this message translates to:
  /// **'Cashier'**
  String get loginCashier;

  /// No description provided for @loginAccount.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get loginAccount;

  /// No description provided for @loginWhoSigningIn.
  ///
  /// In en, this message translates to:
  /// **'Who’s signing in?'**
  String get loginWhoSigningIn;

  /// No description provided for @loginEnterFourDigitPin.
  ///
  /// In en, this message translates to:
  /// **'Enter your 4-digit PIN'**
  String get loginEnterFourDigitPin;

  /// No description provided for @loginNoActiveUsers.
  ///
  /// In en, this message translates to:
  /// **'No active users are available. Ask the owner to check your account.'**
  String get loginNoActiveUsers;

  /// No description provided for @loginCouldNotLoadUsers.
  ///
  /// In en, this message translates to:
  /// **'Could not load users.'**
  String get loginCouldNotLoadUsers;

  /// No description provided for @loginFourDigitPin.
  ///
  /// In en, this message translates to:
  /// **'4-digit PIN'**
  String get loginFourDigitPin;

  /// No description provided for @loginChangePin.
  ///
  /// In en, this message translates to:
  /// **'Change your PIN'**
  String get loginChangePin;

  /// No description provided for @loginPinResetBy.
  ///
  /// In en, this message translates to:
  /// **'Your PIN was reset by {name}{datePart}.'**
  String loginPinResetBy(String name, String datePart);

  /// No description provided for @loginDatePart.
  ///
  /// In en, this message translates to:
  /// **' on {date}'**
  String loginDatePart(String date);

  /// No description provided for @loginSetPersonalPin.
  ///
  /// In en, this message translates to:
  /// **'Set a personal PIN before using the register.'**
  String get loginSetPersonalPin;

  /// No description provided for @pinStrengthHint.
  ///
  /// In en, this message translates to:
  /// **'Use 4 digits. Avoid 1234 and repeated digits.'**
  String get pinStrengthHint;

  /// No description provided for @pinNew.
  ///
  /// In en, this message translates to:
  /// **'New PIN'**
  String get pinNew;

  /// No description provided for @pinConfirmNew.
  ///
  /// In en, this message translates to:
  /// **'Confirm new PIN'**
  String get pinConfirmNew;

  /// No description provided for @pinForgot.
  ///
  /// In en, this message translates to:
  /// **'Forgot PIN?'**
  String get pinForgot;

  /// No description provided for @pinChooseStrong.
  ///
  /// In en, this message translates to:
  /// **'Choose 4 digits other than 1234 or repeated digits.'**
  String get pinChooseStrong;

  /// No description provided for @pinMismatch.
  ///
  /// In en, this message translates to:
  /// **'PINs do not match. Enter your new PIN again.'**
  String get pinMismatch;

  /// No description provided for @pinCouldNotUpdate.
  ///
  /// In en, this message translates to:
  /// **'Could not update the PIN. Try again.'**
  String get pinCouldNotUpdate;

  /// No description provided for @pinIncorrect.
  ///
  /// In en, this message translates to:
  /// **'Incorrect PIN. Try again.'**
  String get pinIncorrect;

  /// No description provided for @pinDatabaseFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not access the database. Try again.'**
  String get pinDatabaseFailed;

  /// No description provided for @loginButton.
  ///
  /// In en, this message translates to:
  /// **'Log in'**
  String get loginButton;

  /// No description provided for @pinSave.
  ///
  /// In en, this message translates to:
  /// **'Save PIN'**
  String get pinSave;

  /// No description provided for @loginLogout.
  ///
  /// In en, this message translates to:
  /// **'Log out'**
  String get loginLogout;

  /// No description provided for @pinLockout.
  ///
  /// In en, this message translates to:
  /// **'Try again in {time}.'**
  String pinLockout(String time);

  /// No description provided for @forgotTitle.
  ///
  /// In en, this message translates to:
  /// **'Forgot PIN?'**
  String get forgotTitle;

  /// No description provided for @forgotNoUsers.
  ///
  /// In en, this message translates to:
  /// **'No active users are available.'**
  String get forgotNoUsers;

  /// No description provided for @forgotBackToSignIn.
  ///
  /// In en, this message translates to:
  /// **'Back to sign-in'**
  String get forgotBackToSignIn;

  /// No description provided for @forgotCouldNotCheckAccount.
  ///
  /// In en, this message translates to:
  /// **'Could not check this account.'**
  String get forgotCouldNotCheckAccount;

  /// No description provided for @forgotAskOwner.
  ///
  /// In en, this message translates to:
  /// **'Ask the owner to reset your PIN'**
  String get forgotAskOwner;

  /// No description provided for @forgotTemporaryPin.
  ///
  /// In en, this message translates to:
  /// **'The owner can give you a temporary PIN that expires after 24 hours.'**
  String get forgotTemporaryPin;

  /// No description provided for @forgotUseRecoveryCode.
  ///
  /// In en, this message translates to:
  /// **'Use your recovery code'**
  String get forgotUseRecoveryCode;

  /// No description provided for @forgotRecoveryCode.
  ///
  /// In en, this message translates to:
  /// **'Recovery code'**
  String get forgotRecoveryCode;

  /// No description provided for @forgotResetPin.
  ///
  /// In en, this message translates to:
  /// **'Reset PIN'**
  String get forgotResetPin;

  /// No description provided for @forgotCouldNotRecover.
  ///
  /// In en, this message translates to:
  /// **'Could not recover this account. Try again.'**
  String get forgotCouldNotRecover;

  /// No description provided for @forgotPinMismatch.
  ///
  /// In en, this message translates to:
  /// **'PINs do not match.'**
  String get forgotPinMismatch;

  /// No description provided for @forgotCouldNotLoadUsers.
  ///
  /// In en, this message translates to:
  /// **'Could not load users.'**
  String get forgotCouldNotLoadUsers;

  /// No description provided for @changePinCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current PIN'**
  String get changePinCurrent;

  /// No description provided for @pinChangeTitle.
  ///
  /// In en, this message translates to:
  /// **'Change PIN'**
  String get pinChangeTitle;

  /// No description provided for @pinDigitsEnteredTotal.
  ///
  /// In en, this message translates to:
  /// **'{count} of {total} PIN digits entered'**
  String pinDigitsEnteredTotal(int count, int total);

  /// No description provided for @changePinEnterCurrent.
  ///
  /// In en, this message translates to:
  /// **'Enter your current PIN.'**
  String get changePinEnterCurrent;

  /// No description provided for @changePinChooseNew.
  ///
  /// In en, this message translates to:
  /// **'Choose 4 digits other than 1234 or repeated digits.'**
  String get changePinChooseNew;

  /// No description provided for @changePinDifferent.
  ///
  /// In en, this message translates to:
  /// **'Choose a PIN different from your current PIN.'**
  String get changePinDifferent;

  /// No description provided for @changePinEnterAgain.
  ///
  /// In en, this message translates to:
  /// **'Enter the new PIN again.'**
  String get changePinEnterAgain;

  /// No description provided for @changePinEnterFourDigits.
  ///
  /// In en, this message translates to:
  /// **'Enter 4 digits.'**
  String get changePinEnterFourDigits;

  /// No description provided for @changePinSuccess.
  ///
  /// In en, this message translates to:
  /// **'PIN changed successfully.'**
  String get changePinSuccess;

  /// No description provided for @changePinFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not change the PIN. Please try again.'**
  String get changePinFailed;

  /// No description provided for @changePinIncorrectCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current PIN is incorrect. Try again.'**
  String get changePinIncorrectCurrent;

  /// No description provided for @shopInfoDiscardTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard changes?'**
  String get shopInfoDiscardTitle;

  /// No description provided for @shopInfoDiscardMessage.
  ///
  /// In en, this message translates to:
  /// **'Your unsaved changes will be lost.'**
  String get shopInfoDiscardMessage;

  /// No description provided for @shopInfoKeepEditing.
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get shopInfoKeepEditing;

  /// No description provided for @shopInfoDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard changes'**
  String get shopInfoDiscard;

  /// No description provided for @shopInfoBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get shopInfoBack;

  /// No description provided for @shopInfoName.
  ///
  /// In en, this message translates to:
  /// **'Shop name'**
  String get shopInfoName;

  /// No description provided for @shopInfoEnterName.
  ///
  /// In en, this message translates to:
  /// **'Enter shop name'**
  String get shopInfoEnterName;

  /// No description provided for @shopInfoNameHelper.
  ///
  /// In en, this message translates to:
  /// **'Shown in the app header and on receipts.'**
  String get shopInfoNameHelper;

  /// No description provided for @shopInfoAddress.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get shopInfoAddress;

  /// No description provided for @shopInfoEnterAddress.
  ///
  /// In en, this message translates to:
  /// **'Enter shop address'**
  String get shopInfoEnterAddress;

  /// No description provided for @shopInfoAddressHelper.
  ///
  /// In en, this message translates to:
  /// **'Printed beneath the shop name.'**
  String get shopInfoAddressHelper;

  /// No description provided for @shopInfoPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get shopInfoPhone;

  /// No description provided for @shopInfoEnterPhone.
  ///
  /// In en, this message translates to:
  /// **'Enter phone number'**
  String get shopInfoEnterPhone;

  /// No description provided for @shopInfoPhoneHelper.
  ///
  /// In en, this message translates to:
  /// **'Optional contact number shown on receipts.'**
  String get shopInfoPhoneHelper;

  /// No description provided for @shopInfoTinPermit.
  ///
  /// In en, this message translates to:
  /// **'TIN / permit text'**
  String get shopInfoTinPermit;

  /// No description provided for @shopInfoEnterTinPermit.
  ///
  /// In en, this message translates to:
  /// **'Enter TIN or permit text'**
  String get shopInfoEnterTinPermit;

  /// No description provided for @shopInfoTinPermitHelper.
  ///
  /// In en, this message translates to:
  /// **'Optional text printed on receipts.'**
  String get shopInfoTinPermitHelper;

  /// No description provided for @shopInfoCouldNotSave.
  ///
  /// In en, this message translates to:
  /// **'Could not save shop info.'**
  String get shopInfoCouldNotSave;

  /// No description provided for @saving.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get saving;

  /// No description provided for @receiptPaperPrinting.
  ///
  /// In en, this message translates to:
  /// **'Paper and printing'**
  String get receiptPaperPrinting;

  /// No description provided for @receiptPaperWidth.
  ///
  /// In en, this message translates to:
  /// **'Paper width'**
  String get receiptPaperWidth;

  /// No description provided for @receiptCopies.
  ///
  /// In en, this message translates to:
  /// **'Copies'**
  String get receiptCopies;

  /// No description provided for @receiptTextSection.
  ///
  /// In en, this message translates to:
  /// **'Text on receipt'**
  String get receiptTextSection;

  /// No description provided for @receiptFooterText.
  ///
  /// In en, this message translates to:
  /// **'Footer text'**
  String get receiptFooterText;

  /// No description provided for @receiptFooterExample.
  ///
  /// In en, this message translates to:
  /// **'Salamat po! Balik po kayo!'**
  String get receiptFooterExample;

  /// No description provided for @receiptFooterTip.
  ///
  /// In en, this message translates to:
  /// **'Tip: add a thank-you message'**
  String get receiptFooterTip;

  /// No description provided for @receiptReturnPolicy.
  ///
  /// In en, this message translates to:
  /// **'Return / exchange policy'**
  String get receiptReturnPolicy;

  /// No description provided for @receiptReturnExample.
  ///
  /// In en, this message translates to:
  /// **'Example: No return without receipt within 7 days'**
  String get receiptReturnExample;

  /// No description provided for @receiptShowSection.
  ///
  /// In en, this message translates to:
  /// **'Show on receipt'**
  String get receiptShowSection;

  /// No description provided for @receiptCashierName.
  ///
  /// In en, this message translates to:
  /// **'Cashier name'**
  String get receiptCashierName;

  /// No description provided for @receiptCustomerName.
  ///
  /// In en, this message translates to:
  /// **'Customer name'**
  String get receiptCustomerName;

  /// No description provided for @receiptNumberBarcode.
  ///
  /// In en, this message translates to:
  /// **'Receipt number barcode'**
  String get receiptNumberBarcode;

  /// No description provided for @receiptShowDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'Show disclaimer'**
  String get receiptShowDisclaimer;

  /// No description provided for @receiptTryIt.
  ///
  /// In en, this message translates to:
  /// **'Try it'**
  String get receiptTryIt;

  /// No description provided for @receiptPreviewButton.
  ///
  /// In en, this message translates to:
  /// **'Preview receipt'**
  String get receiptPreviewButton;

  /// No description provided for @receiptPrinting.
  ///
  /// In en, this message translates to:
  /// **'Printing…'**
  String get receiptPrinting;

  /// No description provided for @receiptPrintTest.
  ///
  /// In en, this message translates to:
  /// **'Print test receipt'**
  String get receiptPrintTest;

  /// No description provided for @receiptTestSent.
  ///
  /// In en, this message translates to:
  /// **'Test receipt sent.'**
  String get receiptTestSent;

  /// No description provided for @receiptTestFailed.
  ///
  /// In en, this message translates to:
  /// **'Test receipt failed. Please try again.'**
  String get receiptTestFailed;

  /// No description provided for @receiptCouldNotSaveSettings.
  ///
  /// In en, this message translates to:
  /// **'Could not save receipt settings.'**
  String get receiptCouldNotSaveSettings;

  /// No description provided for @receiptCouldNotLoadSettings.
  ///
  /// In en, this message translates to:
  /// **'Could not load receipt settings.'**
  String get receiptCouldNotLoadSettings;

  /// No description provided for @receiptCashierTitle.
  ///
  /// In en, this message translates to:
  /// **'Cashier'**
  String get receiptCashierTitle;

  /// No description provided for @receiptCustomerTitle.
  ///
  /// In en, this message translates to:
  /// **'Customer'**
  String get receiptCustomerTitle;

  /// No description provided for @receiptBarcodeTitle.
  ///
  /// In en, this message translates to:
  /// **'Barcode'**
  String get receiptBarcodeTitle;

  /// No description provided for @receiptOfficialDisclaimerTitle.
  ///
  /// In en, this message translates to:
  /// **'Not an official receipt'**
  String get receiptOfficialDisclaimerTitle;

  /// No description provided for @usersDescription.
  ///
  /// In en, this message translates to:
  /// **'Cashier accounts on this device.'**
  String get usersDescription;

  /// No description provided for @usersAdminAccountCount.
  ///
  /// In en, this message translates to:
  /// **'{count} admin accounts exist ({active} active). Existing accounts were kept; adding admins is disabled.'**
  String usersAdminAccountCount(int count, int active);

  /// No description provided for @usersLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load accounts.'**
  String get usersLoadFailed;

  /// No description provided for @usersEmpty.
  ///
  /// In en, this message translates to:
  /// **'No user accounts yet.'**
  String get usersEmpty;

  /// No description provided for @usersAddCashier.
  ///
  /// In en, this message translates to:
  /// **'Add cashier'**
  String get usersAddCashier;

  /// No description provided for @usersTemporaryPin.
  ///
  /// In en, this message translates to:
  /// **'Temporary PIN'**
  String get usersTemporaryPin;

  /// No description provided for @usersEnterTemporaryPin.
  ///
  /// In en, this message translates to:
  /// **'Enter a 4-digit PIN. It expires in 24 hours.'**
  String get usersEnterTemporaryPin;

  /// No description provided for @usersCashierName.
  ///
  /// In en, this message translates to:
  /// **'Cashier name'**
  String get usersCashierName;

  /// No description provided for @usersCreateAccount.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get usersCreateAccount;

  /// No description provided for @usersConfirmPinReset.
  ///
  /// In en, this message translates to:
  /// **'Confirm PIN reset'**
  String get usersConfirmPinReset;

  /// No description provided for @usersResetPinDescription.
  ///
  /// In en, this message translates to:
  /// **'Enter your own admin PIN to reset {name}.'**
  String usersResetPinDescription(String name);

  /// No description provided for @usersTemporaryPinMessage.
  ///
  /// In en, this message translates to:
  /// **'{name} must change this PIN after signing in. It expires in 24 hours and is shown once.'**
  String usersTemporaryPinMessage(String name);

  /// No description provided for @usersCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get usersCopy;

  /// No description provided for @usersShare.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get usersShare;

  /// No description provided for @usersTemporaryPinShareSubject.
  ///
  /// In en, this message translates to:
  /// **'Temporary PIN for {name}'**
  String usersTemporaryPinShareSubject(String name);

  /// No description provided for @usersTemporaryPinShareText.
  ///
  /// In en, this message translates to:
  /// **'Temporary POS PIN: {pin}. Change it after signing in.'**
  String usersTemporaryPinShareText(String pin);

  /// No description provided for @usersDeactivateQuestion.
  ///
  /// In en, this message translates to:
  /// **'Deactivate {name}?'**
  String usersDeactivateQuestion(String name);

  /// No description provided for @usersDeactivateDescription.
  ///
  /// In en, this message translates to:
  /// **'This cashier will no longer be able to sign in. Past sales stay in the records.'**
  String get usersDeactivateDescription;

  /// No description provided for @usersDeactivate.
  ///
  /// In en, this message translates to:
  /// **'Deactivate'**
  String get usersDeactivate;

  /// No description provided for @usersEditCashierName.
  ///
  /// In en, this message translates to:
  /// **'Edit cashier name'**
  String get usersEditCashierName;

  /// No description provided for @usersManageAccount.
  ///
  /// In en, this message translates to:
  /// **'Manage {name}'**
  String usersManageAccount(String name);

  /// No description provided for @usersResetPin.
  ///
  /// In en, this message translates to:
  /// **'Reset PIN'**
  String get usersResetPin;

  /// No description provided for @usersEditName.
  ///
  /// In en, this message translates to:
  /// **'Edit name'**
  String get usersEditName;

  /// No description provided for @usersCouldNotSave.
  ///
  /// In en, this message translates to:
  /// **'Could not save the user account.'**
  String get usersCouldNotSave;

  /// No description provided for @usersActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get usersActive;

  /// No description provided for @usersDeactivated.
  ///
  /// In en, this message translates to:
  /// **'Deactivated'**
  String get usersDeactivated;

  /// No description provided for @usersMustChangePin.
  ///
  /// In en, this message translates to:
  /// **'Must change PIN'**
  String get usersMustChangePin;

  /// No description provided for @securityRecoveryConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm recovery code change'**
  String get securityRecoveryConfirm;

  /// No description provided for @securityRecoveryConfirmDescription.
  ///
  /// In en, this message translates to:
  /// **'Enter your current admin PIN. The previous recovery code will stop working.'**
  String get securityRecoveryConfirmDescription;

  /// No description provided for @securityCouldNotGenerateCode.
  ///
  /// In en, this message translates to:
  /// **'Could not generate a recovery code.'**
  String get securityCouldNotGenerateCode;

  /// No description provided for @securityCouldNotSave.
  ///
  /// In en, this message translates to:
  /// **'Could not save security settings.'**
  String get securityCouldNotSave;

  /// No description provided for @securityTitle.
  ///
  /// In en, this message translates to:
  /// **'Security'**
  String get securityTitle;

  /// No description provided for @securityAutoLock.
  ///
  /// In en, this message translates to:
  /// **'Auto-lock'**
  String get securityAutoLock;

  /// No description provided for @securityAutoLockDescription.
  ///
  /// In en, this message translates to:
  /// **'Lock after the selected time with no touches in the app. Switching apps for under two minutes keeps this screen and cart open.'**
  String get securityAutoLockDescription;

  /// No description provided for @securityLockAfterIdle.
  ///
  /// In en, this message translates to:
  /// **'Lock after idle'**
  String get securityLockAfterIdle;

  /// No description provided for @securityCouldNotLoadAutoLock.
  ///
  /// In en, this message translates to:
  /// **'Could not load auto-lock setting.'**
  String get securityCouldNotLoadAutoLock;

  /// No description provided for @securityOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get securityOff;

  /// No description provided for @securityMinutes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 minute} other{{count} minutes}}'**
  String securityMinutes(int count);

  /// No description provided for @securityAdminRecovery.
  ///
  /// In en, this message translates to:
  /// **'Admin recovery'**
  String get securityAdminRecovery;

  /// No description provided for @securityCouldNotCheckRecovery.
  ///
  /// In en, this message translates to:
  /// **'Could not check recovery-code status.'**
  String get securityCouldNotCheckRecovery;

  /// No description provided for @securityRecoverySaved.
  ///
  /// In en, this message translates to:
  /// **'Recovery code saved'**
  String get securityRecoverySaved;

  /// No description provided for @securityRecoverySavePrompt.
  ///
  /// In en, this message translates to:
  /// **'Save a recovery code so you can regain admin access.'**
  String get securityRecoverySavePrompt;

  /// No description provided for @securityGenerateNewCode.
  ///
  /// In en, this message translates to:
  /// **'Generate new code'**
  String get securityGenerateNewCode;

  /// No description provided for @securityOpenAuditLog.
  ///
  /// In en, this message translates to:
  /// **'Open audit log'**
  String get securityOpenAuditLog;

  /// No description provided for @countUnits.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 unit} other{{count} units}}'**
  String countUnits(int count);

  /// No description provided for @salesNetSales.
  ///
  /// In en, this message translates to:
  /// **'Net sales'**
  String get salesNetSales;

  /// No description provided for @salesTransactionCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 transaction} other{{count} transactions}}'**
  String salesTransactionCount(int count);

  /// No description provided for @salesEstimatedProfit.
  ///
  /// In en, this message translates to:
  /// **'Est. profit'**
  String get salesEstimatedProfit;

  /// No description provided for @salesMargin.
  ///
  /// In en, this message translates to:
  /// **'Margin'**
  String get salesMargin;

  /// No description provided for @salesExpenses.
  ///
  /// In en, this message translates to:
  /// **'Expenses'**
  String get salesExpenses;

  /// No description provided for @salesNetAfterExpenses.
  ///
  /// In en, this message translates to:
  /// **'Net after expenses'**
  String get salesNetAfterExpenses;

  /// No description provided for @salesCouldNotLoadExpenses.
  ///
  /// In en, this message translates to:
  /// **'Could not load expenses.'**
  String get salesCouldNotLoadExpenses;

  /// No description provided for @salesItemsWithoutCost.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item without a cost price} other{{count} items without a cost price}}'**
  String salesItemsWithoutCost(int count);

  /// No description provided for @salesFixInInventory.
  ///
  /// In en, this message translates to:
  /// **'Fix in Inventory'**
  String get salesFixInInventory;

  /// No description provided for @salesReceiptNumber.
  ///
  /// In en, this message translates to:
  /// **'Receipt #{id}'**
  String salesReceiptNumber(int id);

  /// No description provided for @salesPaidStatus.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get salesPaidStatus;

  /// No description provided for @salesEstimatedProfitAmount.
  ///
  /// In en, this message translates to:
  /// **'Est. profit {amount}'**
  String salesEstimatedProfitAmount(String amount);

  /// No description provided for @salesTrend.
  ///
  /// In en, this message translates to:
  /// **'Sales trend'**
  String get salesTrend;

  /// No description provided for @salesChartMetric.
  ///
  /// In en, this message translates to:
  /// **'Chart metric'**
  String get salesChartMetric;

  /// No description provided for @salesMetricSales.
  ///
  /// In en, this message translates to:
  /// **'Sales'**
  String get salesMetricSales;

  /// No description provided for @salesMetricProfit.
  ///
  /// In en, this message translates to:
  /// **'Profit'**
  String get salesMetricProfit;

  /// No description provided for @salesMetricExpenses.
  ///
  /// In en, this message translates to:
  /// **'Expenses'**
  String get salesMetricExpenses;

  /// No description provided for @salesReceiptNumberSearchLabel.
  ///
  /// In en, this message translates to:
  /// **'Search receipt number'**
  String get salesReceiptNumberSearchLabel;

  /// No description provided for @salesReceiptNumberSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Receipt number'**
  String get salesReceiptNumberSearchHint;

  /// No description provided for @salesTransactionsHeading.
  ///
  /// In en, this message translates to:
  /// **'Transactions'**
  String get salesTransactionsHeading;

  /// No description provided for @salesNoReceiptsMatch.
  ///
  /// In en, this message translates to:
  /// **'No receipts match this search.'**
  String get salesNoReceiptsMatch;

  /// No description provided for @salesNoItemsMatch.
  ///
  /// In en, this message translates to:
  /// **'No items match this search.'**
  String get salesNoItemsMatch;

  /// No description provided for @salesChangePeriod.
  ///
  /// In en, this message translates to:
  /// **'Change period'**
  String get salesChangePeriod;

  /// No description provided for @salesClearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get salesClearSearch;

  /// No description provided for @salesTopFive.
  ///
  /// In en, this message translates to:
  /// **'Top 5 best sellers'**
  String get salesTopFive;

  /// No description provided for @salesSearchByNameOrBarcode.
  ///
  /// In en, this message translates to:
  /// **'Search by name or barcode'**
  String get salesSearchByNameOrBarcode;

  /// No description provided for @salesProductNameOrBarcode.
  ///
  /// In en, this message translates to:
  /// **'Product name or barcode'**
  String get salesProductNameOrBarcode;

  /// No description provided for @salesHighestSales.
  ///
  /// In en, this message translates to:
  /// **'Highest sales'**
  String get salesHighestSales;

  /// No description provided for @salesHighestProfit.
  ///
  /// In en, this message translates to:
  /// **'Highest profit'**
  String get salesHighestProfit;

  /// No description provided for @salesBarcodeValue.
  ///
  /// In en, this message translates to:
  /// **'Barcode {barcode}'**
  String salesBarcodeValue(String barcode);

  /// No description provided for @salesItemSales.
  ///
  /// In en, this message translates to:
  /// **'Sales'**
  String get salesItemSales;

  /// No description provided for @salesItemTransactions.
  ///
  /// In en, this message translates to:
  /// **'Item transactions'**
  String get salesItemTransactions;

  /// No description provided for @saleCouldNotLoad.
  ///
  /// In en, this message translates to:
  /// **'Could not load transaction.'**
  String get saleCouldNotLoad;

  /// No description provided for @saleRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get saleRetry;

  /// No description provided for @saleAdminEstimate.
  ///
  /// In en, this message translates to:
  /// **'Admin estimate'**
  String get saleAdminEstimate;

  /// No description provided for @saleCost.
  ///
  /// In en, this message translates to:
  /// **'Cost'**
  String get saleCost;

  /// No description provided for @saleProfit.
  ///
  /// In en, this message translates to:
  /// **'Profit'**
  String get saleProfit;

  /// No description provided for @saleMargin.
  ///
  /// In en, this message translates to:
  /// **'Margin'**
  String get saleMargin;

  /// No description provided for @saleShareReceipt.
  ///
  /// In en, this message translates to:
  /// **'Share receipt'**
  String get saleShareReceipt;

  /// No description provided for @saleVoid.
  ///
  /// In en, this message translates to:
  /// **'Void sale'**
  String get saleVoid;

  /// No description provided for @saleRefund.
  ///
  /// In en, this message translates to:
  /// **'Refund sale'**
  String get saleRefund;

  /// No description provided for @saleReverseTitle.
  ///
  /// In en, this message translates to:
  /// **'{action} receipt #{id}'**
  String saleReverseTitle(String action, int id);

  /// No description provided for @saleReverseDescription.
  ///
  /// In en, this message translates to:
  /// **'This will return {amount} to the customer and restore {count} to stock.'**
  String saleReverseDescription(String amount, String count);

  /// No description provided for @saleReverseFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not reverse the sale. Please try again.'**
  String get saleReverseFailed;

  /// No description provided for @salePrintJobSent.
  ///
  /// In en, this message translates to:
  /// **'Print job sent.'**
  String get salePrintJobSent;

  /// No description provided for @saleCouldNotReprint.
  ///
  /// In en, this message translates to:
  /// **'Could not reprint the receipt.'**
  String get saleCouldNotReprint;

  /// No description provided for @saleCouldNotShare.
  ///
  /// In en, this message translates to:
  /// **'Could not share receipt.'**
  String get saleCouldNotShare;

  /// No description provided for @saleUnknownError.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get saleUnknownError;

  /// No description provided for @saleVoidComplete.
  ///
  /// In en, this message translates to:
  /// **'Sale voided and stock restored.'**
  String get saleVoidComplete;

  /// No description provided for @saleRefundComplete.
  ///
  /// In en, this message translates to:
  /// **'Sale refunded and stock restored.'**
  String get saleRefundComplete;

  /// No description provided for @saleVoided.
  ///
  /// In en, this message translates to:
  /// **'Voided'**
  String get saleVoided;

  /// No description provided for @saleRefunded.
  ///
  /// In en, this message translates to:
  /// **'Refunded'**
  String get saleRefunded;

  /// No description provided for @saleVoidAction.
  ///
  /// In en, this message translates to:
  /// **'Void'**
  String get saleVoidAction;

  /// No description provided for @saleRefundAction.
  ///
  /// In en, this message translates to:
  /// **'Refund'**
  String get saleRefundAction;

  /// No description provided for @saleRetryReprint.
  ///
  /// In en, this message translates to:
  /// **'Retry reprint'**
  String get saleRetryReprint;

  /// No description provided for @saleReprint.
  ///
  /// In en, this message translates to:
  /// **'Reprint'**
  String get saleReprint;

  /// No description provided for @saleConnectPrinter.
  ///
  /// In en, this message translates to:
  /// **'Connect printer'**
  String get saleConnectPrinter;

  /// No description provided for @salesItemCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item} other{{count} items}}'**
  String salesItemCount(int count);

  /// No description provided for @salesUnitCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 unit} other{{count} units}}'**
  String salesUnitCount(int count);

  /// No description provided for @inventoryCategories.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get inventoryCategories;

  /// No description provided for @inventoryProductCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 product} other{{count} products}}'**
  String inventoryProductCount(int count);

  /// No description provided for @inventoryActiveCategories.
  ///
  /// In en, this message translates to:
  /// **'Active categories'**
  String get inventoryActiveCategories;

  /// No description provided for @inventoryNoActiveCategories.
  ///
  /// In en, this message translates to:
  /// **'No active categories.'**
  String get inventoryNoActiveCategories;

  /// No description provided for @inventoryAddCategory.
  ///
  /// In en, this message translates to:
  /// **'Add category'**
  String get inventoryAddCategory;

  /// No description provided for @inventoryCategoryName.
  ///
  /// In en, this message translates to:
  /// **'Category name'**
  String get inventoryCategoryName;

  /// No description provided for @inventoryCategoryNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get inventoryCategoryNameLabel;

  /// No description provided for @inventoryHiddenCategory.
  ///
  /// In en, this message translates to:
  /// **'Hidden'**
  String get inventoryHiddenCategory;

  /// No description provided for @inventoryRenameCategory.
  ///
  /// In en, this message translates to:
  /// **'Rename category'**
  String get inventoryRenameCategory;

  /// No description provided for @inventoryDeleteCategory.
  ///
  /// In en, this message translates to:
  /// **'Delete category'**
  String get inventoryDeleteCategory;

  /// No description provided for @inventoryMoveCategoryUp.
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get inventoryMoveCategoryUp;

  /// No description provided for @inventoryMoveCategoryDown.
  ///
  /// In en, this message translates to:
  /// **'Move down'**
  String get inventoryMoveCategoryDown;

  /// No description provided for @inventoryArchiveCategoryQuestion.
  ///
  /// In en, this message translates to:
  /// **'Archive category?'**
  String get inventoryArchiveCategoryQuestion;

  /// No description provided for @inventoryArchive.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get inventoryArchive;

  /// No description provided for @inventoryCategoryMigrationReport.
  ///
  /// In en, this message translates to:
  /// **'Category migration report'**
  String get inventoryCategoryMigrationReport;

  /// No description provided for @inventoryCategoryMappingCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 existing category mapping} other{{count} existing category mappings}}'**
  String inventoryCategoryMappingCount(int count);

  /// No description provided for @inventoryCategoryLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load categories. Retry.'**
  String get inventoryCategoryLoadFailed;

  /// No description provided for @inventoryMigrationLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load the migration report.'**
  String get inventoryMigrationLoadFailed;

  /// No description provided for @inventoryCategoryAddFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not add the category.'**
  String get inventoryCategoryAddFailed;

  /// No description provided for @inventoryCategoryMigrationEmpty.
  ///
  /// In en, this message translates to:
  /// **'No legacy category names needed migration.'**
  String get inventoryCategoryMigrationEmpty;

  /// No description provided for @inventoryProductDetails.
  ///
  /// In en, this message translates to:
  /// **'Product details'**
  String get inventoryProductDetails;

  /// No description provided for @inventoryProductUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This product is not available.'**
  String get inventoryProductUnavailable;

  /// No description provided for @inventoryPricing.
  ///
  /// In en, this message translates to:
  /// **'Pricing'**
  String get inventoryPricing;

  /// No description provided for @inventorySellingPrice.
  ///
  /// In en, this message translates to:
  /// **'Selling price'**
  String get inventorySellingPrice;

  /// No description provided for @inventoryCostPrice.
  ///
  /// In en, this message translates to:
  /// **'Cost price'**
  String get inventoryCostPrice;

  /// No description provided for @inventoryStock.
  ///
  /// In en, this message translates to:
  /// **'Stock'**
  String get inventoryStock;

  /// No description provided for @inventoryOnHand.
  ///
  /// In en, this message translates to:
  /// **'On hand'**
  String get inventoryOnHand;

  /// No description provided for @inventoryLowStockAlertAt.
  ///
  /// In en, this message translates to:
  /// **'Low stock alert at'**
  String get inventoryLowStockAlertAt;

  /// No description provided for @inventoryDetails.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get inventoryDetails;

  /// No description provided for @inventoryNoBarcode.
  ///
  /// In en, this message translates to:
  /// **'No barcode'**
  String get inventoryNoBarcode;

  /// No description provided for @inventoryEditProduct.
  ///
  /// In en, this message translates to:
  /// **'Edit product'**
  String get inventoryEditProduct;

  /// No description provided for @inventoryAddStock.
  ///
  /// In en, this message translates to:
  /// **'+ Stock'**
  String get inventoryAddStock;

  /// No description provided for @inventoryDeleteOrArchiveProduct.
  ///
  /// In en, this message translates to:
  /// **'Delete or archive product'**
  String get inventoryDeleteOrArchiveProduct;

  /// No description provided for @inventoryArchiveProductTitle.
  ///
  /// In en, this message translates to:
  /// **'Archive {name}?'**
  String inventoryArchiveProductTitle(String name);

  /// No description provided for @inventoryDeleteProductTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}?'**
  String inventoryDeleteProductTitle(String name);

  /// No description provided for @inventoryArchiveProductMessage.
  ///
  /// In en, this message translates to:
  /// **'This product has past sales. Archiving keeps receipt history intact.'**
  String get inventoryArchiveProductMessage;

  /// No description provided for @inventoryDeleteProductMessage.
  ///
  /// In en, this message translates to:
  /// **'This removes the product from inventory. Stock history is retained.'**
  String get inventoryDeleteProductMessage;

  /// No description provided for @inventoryProductAction.
  ///
  /// In en, this message translates to:
  /// **'{action} product'**
  String inventoryProductAction(String action);

  /// No description provided for @inventoryLoadingProduct.
  ///
  /// In en, this message translates to:
  /// **'Loading product'**
  String get inventoryLoadingProduct;

  /// No description provided for @inventoryCouldNotLoadProduct.
  ///
  /// In en, this message translates to:
  /// **'Could not load product.'**
  String get inventoryCouldNotLoadProduct;

  /// No description provided for @inventoryOutOfStock.
  ///
  /// In en, this message translates to:
  /// **'Out of stock'**
  String get inventoryOutOfStock;

  /// No description provided for @inventoryInStock.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 in stock} other{{count} in stock}}'**
  String inventoryInStock(int count);

  /// No description provided for @inventoryLowStatus.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get inventoryLowStatus;

  /// No description provided for @inventorySelectCategoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Select category'**
  String get inventorySelectCategoryTitle;

  /// No description provided for @inventoryAddNewCategory.
  ///
  /// In en, this message translates to:
  /// **'+ Add new category'**
  String get inventoryAddNewCategory;

  /// No description provided for @inventoryCategoryHidden.
  ///
  /// In en, this message translates to:
  /// **'Hidden'**
  String get inventoryCategoryHidden;

  /// No description provided for @inventoryConfirmLargeRestock.
  ///
  /// In en, this message translates to:
  /// **'Confirm large restock'**
  String get inventoryConfirmLargeRestock;

  /// No description provided for @inventoryConfirmRestock.
  ///
  /// In en, this message translates to:
  /// **'Confirm restock'**
  String get inventoryConfirmRestock;

  /// No description provided for @inventoryNowStock.
  ///
  /// In en, this message translates to:
  /// **'Now: {count}'**
  String inventoryNowStock(int count);

  /// No description provided for @inventoryDecreaseQuantity.
  ///
  /// In en, this message translates to:
  /// **'Decrease quantity'**
  String get inventoryDecreaseQuantity;

  /// No description provided for @inventoryIncreaseQuantity.
  ///
  /// In en, this message translates to:
  /// **'Increase quantity'**
  String get inventoryIncreaseQuantity;

  /// No description provided for @inventoryQuantity.
  ///
  /// In en, this message translates to:
  /// **'Quantity'**
  String get inventoryQuantity;

  /// No description provided for @inventoryAddNote.
  ///
  /// In en, this message translates to:
  /// **'Add note'**
  String get inventoryAddNote;

  /// No description provided for @inventoryNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get inventoryNote;

  /// No description provided for @inventorySupplierReceiptHint.
  ///
  /// In en, this message translates to:
  /// **'Supplier or delivery receipt'**
  String get inventorySupplierReceiptHint;

  /// No description provided for @inventoryUpdateCostPrice.
  ///
  /// In en, this message translates to:
  /// **'Update cost price'**
  String get inventoryUpdateCostPrice;

  /// No description provided for @inventoryNewCostPrice.
  ///
  /// In en, this message translates to:
  /// **'New cost price'**
  String get inventoryNewCostPrice;

  /// No description provided for @inventoryAddStockAmount.
  ///
  /// In en, this message translates to:
  /// **'Add {count} stock'**
  String inventoryAddStockAmount(int count);

  /// No description provided for @inventoryNoBarcodeProduct.
  ///
  /// In en, this message translates to:
  /// **'No active product uses barcode {barcode}.'**
  String inventoryNoBarcodeProduct(String barcode);

  /// No description provided for @inventoryReceiveStock.
  ///
  /// In en, this message translates to:
  /// **'Receive stock'**
  String get inventoryReceiveStock;

  /// No description provided for @inventoryStockHistory.
  ///
  /// In en, this message translates to:
  /// **'Stock history'**
  String get inventoryStockHistory;

  /// No description provided for @inventoryCameraUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Camera unavailable. Enter the barcode manually.'**
  String get inventoryCameraUnavailable;

  /// No description provided for @inventoryCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get inventoryCancel;

  /// No description provided for @inventoryImportTitle.
  ///
  /// In en, this message translates to:
  /// **'Import Excel'**
  String get inventoryImportTitle;

  /// No description provided for @inventoryImportRows.
  ///
  /// In en, this message translates to:
  /// **'Imported {count, plural, =1{1 product row} other{{count} product rows}}.'**
  String inventoryImportRows(int count);

  /// No description provided for @inventoryRequiredColumns.
  ///
  /// In en, this message translates to:
  /// **'Required columns: {columns}'**
  String inventoryRequiredColumns(String columns);

  /// No description provided for @inventoryChooseExcelFile.
  ///
  /// In en, this message translates to:
  /// **'Choose Excel file'**
  String get inventoryChooseExcelFile;

  /// No description provided for @inventoryLoadingCategoriesForImport.
  ///
  /// In en, this message translates to:
  /// **'Loading categories before import…'**
  String get inventoryLoadingCategoriesForImport;

  /// No description provided for @inventoryEmptyWorksheet.
  ///
  /// In en, this message translates to:
  /// **'This worksheet has no product rows.'**
  String get inventoryEmptyWorksheet;

  /// No description provided for @inventoryUnknownCategories.
  ///
  /// In en, this message translates to:
  /// **'Unknown categories'**
  String get inventoryUnknownCategories;

  /// No description provided for @inventoryChooseCategoryImportAction.
  ///
  /// In en, this message translates to:
  /// **'Choose how to import these category names.'**
  String get inventoryChooseCategoryImportAction;

  /// No description provided for @inventoryCreateCategories.
  ///
  /// In en, this message translates to:
  /// **'Create new categories'**
  String get inventoryCreateCategories;

  /// No description provided for @inventoryPutInOthers.
  ///
  /// In en, this message translates to:
  /// **'Put in Others'**
  String get inventoryPutInOthers;

  /// No description provided for @inventoryReviewImport.
  ///
  /// In en, this message translates to:
  /// **'Review import'**
  String get inventoryReviewImport;

  /// No description provided for @inventoryConfirmImport.
  ///
  /// In en, this message translates to:
  /// **'Confirm import'**
  String get inventoryConfirmImport;

  /// No description provided for @inventoryConfirmAndImport.
  ///
  /// In en, this message translates to:
  /// **'Confirm and import'**
  String get inventoryConfirmAndImport;

  /// No description provided for @inventoryBackToReview.
  ///
  /// In en, this message translates to:
  /// **'Back to review'**
  String get inventoryBackToReview;

  /// No description provided for @inventoryImportErrorRow.
  ///
  /// In en, this message translates to:
  /// **'Row {row} · Error'**
  String inventoryImportErrorRow(int row);

  /// No description provided for @inventoryImportProductRow.
  ///
  /// In en, this message translates to:
  /// **'Row {row} · {name}'**
  String inventoryImportProductRow(int row, String name);

  /// No description provided for @inventoryImportUpdateOrAdd.
  ///
  /// In en, this message translates to:
  /// **'{action} · {barcode} · {category}'**
  String inventoryImportUpdateOrAdd(
    String action,
    String barcode,
    String category,
  );

  /// No description provided for @inventoryImportStockSummary.
  ///
  /// In en, this message translates to:
  /// **'{count} in stock · Low stock level {level}'**
  String inventoryImportStockSummary(int count, int level);

  /// No description provided for @inventoryImportAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get inventoryImportAdd;

  /// No description provided for @inventoryImportUpdate.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get inventoryImportUpdate;

  /// No description provided for @inventoryDiscardUnsavedTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard unsaved changes?'**
  String get inventoryDiscardUnsavedTitle;

  /// No description provided for @inventorySearchCategories.
  ///
  /// In en, this message translates to:
  /// **'Search categories'**
  String get inventorySearchCategories;

  /// No description provided for @inventoryNoMatchingCategories.
  ///
  /// In en, this message translates to:
  /// **'No matching categories.'**
  String get inventoryNoMatchingCategories;

  /// No description provided for @inventoryManageCategoriesAdmin.
  ///
  /// In en, this message translates to:
  /// **'Manage the categories used by products.'**
  String get inventoryManageCategoriesAdmin;

  /// No description provided for @inventoryBrowseCategoriesCashier.
  ///
  /// In en, this message translates to:
  /// **'Product categories are available for browsing and filtering.'**
  String get inventoryBrowseCategoriesCashier;

  /// No description provided for @inventoryNoCategories.
  ///
  /// In en, this message translates to:
  /// **'No categories yet. Add one to organize products.'**
  String get inventoryNoCategories;

  /// No description provided for @inventoryHiddenCategoriesCount.
  ///
  /// In en, this message translates to:
  /// **'Hidden categories ({count})'**
  String inventoryHiddenCategoriesCount(int count);

  /// No description provided for @inventoryHideCategory.
  ///
  /// In en, this message translates to:
  /// **'Hide category'**
  String get inventoryHideCategory;

  /// No description provided for @inventoryShowCategory.
  ///
  /// In en, this message translates to:
  /// **'Show category'**
  String get inventoryShowCategory;

  /// No description provided for @inventoryArchiveCategoryDescription.
  ///
  /// In en, this message translates to:
  /// **'This hides {name} from category choices. {count, plural, =1{Its 1 product remains} other{Its {count} products remain}} in inventory with their existing category.'**
  String inventoryArchiveCategoryDescription(String name, int count);

  /// No description provided for @inventoryMappedToProducts.
  ///
  /// In en, this message translates to:
  /// **'Mapped to {name} · {count, plural, =1{1 product} other{{count} products}}'**
  String inventoryMappedToProducts(String name, int count);

  /// No description provided for @inventoryRenameCategoryDialog.
  ///
  /// In en, this message translates to:
  /// **'Rename category'**
  String get inventoryRenameCategoryDialog;

  /// No description provided for @inventoryAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get inventoryAdd;

  /// No description provided for @inventoryDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get inventoryDelete;

  /// No description provided for @inventoryStockAddedMessage.
  ///
  /// In en, this message translates to:
  /// **'Added {quantity} to {name} (now {stock})'**
  String inventoryStockAddedMessage(int quantity, String name, int stock);

  /// No description provided for @inventoryUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get inventoryUndo;

  /// No description provided for @inventoryStockUndoMessage.
  ///
  /// In en, this message translates to:
  /// **'Restock undone for {name} (now {stock})'**
  String inventoryStockUndoMessage(String name, int stock);

  /// No description provided for @inventoryStockAmountPrompt.
  ///
  /// In en, this message translates to:
  /// **'Choose or enter an amount to continue.'**
  String get inventoryStockAmountPrompt;

  /// No description provided for @inventoryMaxStockQuantity.
  ///
  /// In en, this message translates to:
  /// **'Enter no more than 100,000 units.'**
  String get inventoryMaxStockQuantity;

  /// No description provided for @inventoryStockLimitReached.
  ///
  /// In en, this message translates to:
  /// **'Stock cannot exceed 100,000 units.'**
  String get inventoryStockLimitReached;

  /// No description provided for @inventoryStockQuantityRange.
  ///
  /// In en, this message translates to:
  /// **'Enter a quantity from 1 to 100,000.'**
  String get inventoryStockQuantityRange;

  /// No description provided for @inventoryConfirmRestockName.
  ///
  /// In en, this message translates to:
  /// **'Add {count} units to {name}?'**
  String inventoryConfirmRestockName(int count, String name);

  /// No description provided for @inventoryStockAddedInSession.
  ///
  /// In en, this message translates to:
  /// **'Received in this session'**
  String get inventoryStockAddedInSession;

  /// No description provided for @inventoryScanToReceive.
  ///
  /// In en, this message translates to:
  /// **'Scan a product barcode to add stock.'**
  String get inventoryScanToReceive;

  /// No description provided for @inventoryProductFoundEnterQuantity.
  ///
  /// In en, this message translates to:
  /// **'Product found. Enter the quantity.'**
  String get inventoryProductFoundEnterQuantity;

  /// No description provided for @inventoryReceivedCount.
  ///
  /// In en, this message translates to:
  /// **'+{quantity} · {stock} on hand'**
  String inventoryReceivedCount(int quantity, int stock);

  /// No description provided for @inventoryCameraError.
  ///
  /// In en, this message translates to:
  /// **'The camera could not start. Check camera access and try again.'**
  String get inventoryCameraError;

  /// No description provided for @inventoryImportLimit.
  ///
  /// In en, this message translates to:
  /// **'Excel files must be 10 MB or smaller.'**
  String get inventoryImportLimit;

  /// No description provided for @inventoryImportReadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not read the Excel workbook.'**
  String get inventoryImportReadFailed;

  /// No description provided for @inventoryImportInstructions.
  ///
  /// In en, this message translates to:
  /// **'Use the first worksheet of an .xlsx file. Enter prices in pesos, e.g. 123.50. Format barcodes as text to preserve leading zeros. Matching barcodes update existing products.'**
  String get inventoryImportInstructions;

  /// No description provided for @inventoryImportRowSummary.
  ///
  /// In en, this message translates to:
  /// **'{valid} valid rows · {warnings} category warnings · {errors} error rows'**
  String inventoryImportRowSummary(int valid, int warnings, int errors);

  /// No description provided for @inventoryNewCategoriesCreated.
  ///
  /// In en, this message translates to:
  /// **'New categories will be created.'**
  String get inventoryNewCategoriesCreated;

  /// No description provided for @inventoryProductsUseOthers.
  ///
  /// In en, this message translates to:
  /// **'Products will use Others.'**
  String get inventoryProductsUseOthers;

  /// No description provided for @inventoryImportProductSummary.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 product will be added or updated} other{{count} products will be added or updated}}. {invalid} invalid rows will be skipped.'**
  String inventoryImportProductSummary(int count, int invalid);

  /// No description provided for @inventoryImportUnknownCategoriesFollowChoice.
  ///
  /// In en, this message translates to:
  /// **'Unrecognized categories will follow your choice above.'**
  String get inventoryImportUnknownCategoriesFollowChoice;

  /// No description provided for @inventoryImportChooseFile.
  ///
  /// In en, this message translates to:
  /// **'Choose file'**
  String get inventoryImportChooseFile;

  /// No description provided for @inventoryImportReviewRows.
  ///
  /// In en, this message translates to:
  /// **'Review rows'**
  String get inventoryImportReviewRows;

  /// No description provided for @inventoryImportConfirmStep.
  ///
  /// In en, this message translates to:
  /// **'Confirm import'**
  String get inventoryImportConfirmStep;

  /// No description provided for @inventoryInvalidCostPrice.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid cost price.'**
  String get inventoryInvalidCostPrice;

  /// No description provided for @inventoryRestockCostDiffers.
  ///
  /// In en, this message translates to:
  /// **'New cost differs from the current cost.'**
  String get inventoryRestockCostDiffers;

  /// No description provided for @inventoryAddProductTitle.
  ///
  /// In en, this message translates to:
  /// **'Add product'**
  String get inventoryAddProductTitle;

  /// No description provided for @inventoryEditProductTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit product'**
  String get inventoryEditProductTitle;

  /// No description provided for @inventoryProductDiscardMessage.
  ///
  /// In en, this message translates to:
  /// **'Your product changes will be lost if you leave this page.'**
  String get inventoryProductDiscardMessage;

  /// No description provided for @inventoryDiscardChanges.
  ///
  /// In en, this message translates to:
  /// **'Discard changes'**
  String get inventoryDiscardChanges;

  /// No description provided for @inventoryKeepEditing.
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get inventoryKeepEditing;

  /// No description provided for @inventoryLoadingCategories.
  ///
  /// In en, this message translates to:
  /// **'Loading categories…'**
  String get inventoryLoadingCategories;

  /// No description provided for @inventorySelectCategoryPrompt.
  ///
  /// In en, this message translates to:
  /// **'Select a category'**
  String get inventorySelectCategoryPrompt;

  /// No description provided for @inventorySaveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get inventorySaveChanges;

  /// No description provided for @inventorySaveProduct.
  ///
  /// In en, this message translates to:
  /// **'Save product'**
  String get inventorySaveProduct;

  /// No description provided for @inventoryImportStep.
  ///
  /// In en, this message translates to:
  /// **'Step {step} of {total} · {label}'**
  String inventoryImportStep(int step, int total, String label);

  /// No description provided for @inventoryImportRowHasErrors.
  ///
  /// In en, this message translates to:
  /// **'This row has errors.'**
  String get inventoryImportRowHasErrors;

  /// No description provided for @inventoryLoadingStockHistory.
  ///
  /// In en, this message translates to:
  /// **'Loading stock history'**
  String get inventoryLoadingStockHistory;

  /// No description provided for @inventoryStockHistoryLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load stock history.'**
  String get inventoryStockHistoryLoadFailed;

  /// No description provided for @inventoryNoStockChanges.
  ///
  /// In en, this message translates to:
  /// **'No stock changes yet.'**
  String get inventoryNoStockChanges;

  /// No description provided for @inventoryShowRecentStockChanges.
  ///
  /// In en, this message translates to:
  /// **'Show recent changes'**
  String get inventoryShowRecentStockChanges;

  /// No description provided for @inventoryViewAllStockChanges.
  ///
  /// In en, this message translates to:
  /// **'View all {count} changes'**
  String inventoryViewAllStockChanges(int count);

  /// No description provided for @inventoryStockQuantity.
  ///
  /// In en, this message translates to:
  /// **'{quantity} {count, plural, =1{unit} other{units}}'**
  String inventoryStockQuantity(String quantity, int count);

  /// No description provided for @inventoryStockBeforeAfter.
  ///
  /// In en, this message translates to:
  /// **'Before {before} · After {after}'**
  String inventoryStockBeforeAfter(int before, int after);

  /// No description provided for @inventoryReasonDamaged.
  ///
  /// In en, this message translates to:
  /// **'Damaged'**
  String get inventoryReasonDamaged;

  /// No description provided for @inventoryReasonLost.
  ///
  /// In en, this message translates to:
  /// **'Lost'**
  String get inventoryReasonLost;

  /// No description provided for @inventoryReasonCountCorrection.
  ///
  /// In en, this message translates to:
  /// **'Count correction'**
  String get inventoryReasonCountCorrection;

  /// No description provided for @inventoryReasonOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get inventoryReasonOther;

  /// No description provided for @inventoryReasonRestock.
  ///
  /// In en, this message translates to:
  /// **'Restock'**
  String get inventoryReasonRestock;

  /// No description provided for @inventoryReasonUndoRestock.
  ///
  /// In en, this message translates to:
  /// **'Undo restock'**
  String get inventoryReasonUndoRestock;

  /// No description provided for @expenseExport.
  ///
  /// In en, this message translates to:
  /// **'Export expenses to Excel'**
  String get expenseExport;

  /// No description provided for @expenseTotal.
  ///
  /// In en, this message translates to:
  /// **'Total expenses'**
  String get expenseTotal;

  /// No description provided for @expenseLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading expenses'**
  String get expenseLoading;

  /// No description provided for @expenseEmpty.
  ///
  /// In en, this message translates to:
  /// **'No expenses in this period.'**
  String get expenseEmpty;

  /// No description provided for @expenseOwnEmpty.
  ///
  /// In en, this message translates to:
  /// **'You have not added an expense today.'**
  String get expenseOwnEmpty;

  /// No description provided for @expenseInventoryNote.
  ///
  /// In en, this message translates to:
  /// **'Inventory purchases are not expenses. Their cost is counted when the items are sold.'**
  String get expenseInventoryNote;

  /// No description provided for @expenseInventoryFormNote.
  ///
  /// In en, this message translates to:
  /// **'Inventory purchases are not expenses. Their cost is counted when sold.'**
  String get expenseInventoryFormNote;

  /// No description provided for @expenseByCategory.
  ///
  /// In en, this message translates to:
  /// **'Spending by category'**
  String get expenseByCategory;

  /// No description provided for @expenseSaveReport.
  ///
  /// In en, this message translates to:
  /// **'Save expenses report'**
  String get expenseSaveReport;

  /// No description provided for @expenseReportSaved.
  ///
  /// In en, this message translates to:
  /// **'Expenses report saved.'**
  String get expenseReportSaved;

  /// No description provided for @expenseExportFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not export expenses.'**
  String get expenseExportFailed;

  /// No description provided for @expenseConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm expense'**
  String get expenseConfirm;

  /// No description provided for @expenseAmountCheck.
  ///
  /// In en, this message translates to:
  /// **'Is {amount} correct?'**
  String expenseAmountCheck(String amount);

  /// No description provided for @expenseSaved.
  ///
  /// In en, this message translates to:
  /// **'Expense saved: {amount} ({category})'**
  String expenseSaved(String amount, String category);

  /// No description provided for @expenseEnteredBy.
  ///
  /// In en, this message translates to:
  /// **'Entered by {name}'**
  String expenseEnteredBy(String name);

  /// No description provided for @expenseReason.
  ///
  /// In en, this message translates to:
  /// **'Reason: {reason}'**
  String expenseReason(String reason);

  /// No description provided for @expenseVoid.
  ///
  /// In en, this message translates to:
  /// **'Void expense'**
  String get expenseVoid;

  /// No description provided for @expenseUpdated.
  ///
  /// In en, this message translates to:
  /// **'Expense updated.'**
  String get expenseUpdated;

  /// No description provided for @expenseEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit expense'**
  String get expenseEdit;

  /// No description provided for @expenseAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get expenseAmount;

  /// No description provided for @expenseChooseCategory.
  ///
  /// In en, this message translates to:
  /// **'Choose category'**
  String get expenseChooseCategory;

  /// No description provided for @expenseNoteOptional.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get expenseNoteOptional;

  /// No description provided for @expenseAddNote.
  ///
  /// In en, this message translates to:
  /// **'Add a note'**
  String get expenseAddNote;

  /// No description provided for @expenseDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get expenseDate;

  /// No description provided for @expenseEnterAmount.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount'**
  String get expenseEnterAmount;

  /// No description provided for @expenseCheckNote.
  ///
  /// In en, this message translates to:
  /// **'Check the note'**
  String get expenseCheckNote;

  /// No description provided for @expenseAddCategory.
  ///
  /// In en, this message translates to:
  /// **'Add expense category'**
  String get expenseAddCategory;

  /// No description provided for @expenseSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save the expense.'**
  String get expenseSaveFailed;

  /// No description provided for @expenseExportAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount (PHP)'**
  String get expenseExportAmount;

  /// No description provided for @expenseExportEnteredBy.
  ///
  /// In en, this message translates to:
  /// **'Entered by'**
  String get expenseExportEnteredBy;

  /// No description provided for @commonCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get commonCategory;

  /// No description provided for @commonEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get commonEdit;

  /// No description provided for @commonConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get commonConfirm;

  /// No description provided for @commonLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get commonLoading;

  /// No description provided for @commonChooseOption.
  ///
  /// In en, this message translates to:
  /// **'Select an option'**
  String get commonChooseOption;

  /// No description provided for @pageUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This page isn\'t available'**
  String get pageUnavailable;

  /// No description provided for @pageGoHome.
  ///
  /// In en, this message translates to:
  /// **'Go to Home'**
  String get pageGoHome;

  /// No description provided for @registerExactCash.
  ///
  /// In en, this message translates to:
  /// **'Exact'**
  String get registerExactCash;

  /// No description provided for @registerCashShortBy.
  ///
  /// In en, this message translates to:
  /// **'Short by {amount}'**
  String registerCashShortBy(String amount);

  /// No description provided for @registerSaleFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save the sale. Please try again.'**
  String get registerSaleFailed;

  /// No description provided for @receiptLanguage.
  ///
  /// In en, this message translates to:
  /// **'Receipt language'**
  String get receiptLanguage;

  /// No description provided for @expenseExportStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get expenseExportStatus;

  /// No description provided for @auditExpenseAdded.
  ///
  /// In en, this message translates to:
  /// **'Expense added'**
  String get auditExpenseAdded;

  /// No description provided for @auditExpenseEdited.
  ///
  /// In en, this message translates to:
  /// **'Expense edited'**
  String get auditExpenseEdited;

  /// No description provided for @auditExpenseVoided.
  ///
  /// In en, this message translates to:
  /// **'Expense voided'**
  String get auditExpenseVoided;

  /// No description provided for @auditExpenseCategoryAdded.
  ///
  /// In en, this message translates to:
  /// **'Expense category added'**
  String get auditExpenseCategoryAdded;

  /// No description provided for @auditCategoryCreated.
  ///
  /// In en, this message translates to:
  /// **'Product category added'**
  String get auditCategoryCreated;

  /// No description provided for @auditStoreTemplateChanged.
  ///
  /// In en, this message translates to:
  /// **'Store template changed'**
  String get auditStoreTemplateChanged;

  /// No description provided for @inventoryImportWorkbookEmpty.
  ///
  /// In en, this message translates to:
  /// **'The workbook is empty.'**
  String get inventoryImportWorkbookEmpty;

  /// No description provided for @inventoryImportTooManyRows.
  ///
  /// In en, this message translates to:
  /// **'Excel files can contain up to 10,000 data rows.'**
  String get inventoryImportTooManyRows;

  /// No description provided for @inventoryImportMissingColumns.
  ///
  /// In en, this message translates to:
  /// **'The first worksheet must contain each required column once in row 1.'**
  String get inventoryImportMissingColumns;

  /// No description provided for @inventoryImportUnsupportedCell.
  ///
  /// In en, this message translates to:
  /// **'Unsupported cell value in {column}.'**
  String inventoryImportUnsupportedCell(String column);

  /// No description provided for @inventoryImportTooLong.
  ///
  /// In en, this message translates to:
  /// **'Name, barcode, or category text is longer than allowed.'**
  String get inventoryImportTooLong;

  /// No description provided for @inventoryImportNumberRange.
  ///
  /// In en, this message translates to:
  /// **'A number is outside the supported range.'**
  String get inventoryImportNumberRange;

  /// No description provided for @inventoryImportDuplicateBarcode.
  ///
  /// In en, this message translates to:
  /// **'Duplicate barcode in this workbook.'**
  String get inventoryImportDuplicateBarcode;

  /// No description provided for @receiptLanguageFollowApp.
  ///
  /// In en, this message translates to:
  /// **'Use the POS language'**
  String get receiptLanguageFollowApp;

  /// No description provided for @receiptLanguageDescription.
  ///
  /// In en, this message translates to:
  /// **'Choose the language for new receipts.'**
  String get receiptLanguageDescription;

  /// No description provided for @auditLanguageChanged.
  ///
  /// In en, this message translates to:
  /// **'Language changed'**
  String get auditLanguageChanged;

  /// No description provided for @auditReceiptLanguageChanged.
  ///
  /// In en, this message translates to:
  /// **'Receipt language changed'**
  String get auditReceiptLanguageChanged;

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'POS'**
  String get appTitle;

  /// No description provided for @pinEnterFour.
  ///
  /// In en, this message translates to:
  /// **'Enter a 4-digit PIN.'**
  String get pinEnterFour;

  /// No description provided for @pinIncorrectAdmin.
  ///
  /// In en, this message translates to:
  /// **'Incorrect admin PIN.'**
  String get pinIncorrectAdmin;

  /// No description provided for @loginUnlockCurrentUser.
  ///
  /// In en, this message translates to:
  /// **'Enter the current user’s PIN to unlock this register.'**
  String get loginUnlockCurrentUser;

  /// No description provided for @loginAccountUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This account is unavailable.'**
  String get loginAccountUnavailable;

  /// No description provided for @loginTemporaryPinExpired.
  ///
  /// In en, this message translates to:
  /// **'Temporary PIN expired. Ask an admin to reset it.'**
  String get loginTemporaryPinExpired;

  /// No description provided for @forgotPinRule.
  ///
  /// In en, this message translates to:
  /// **'Choose a 4-digit PIN that is not 1234 or all the same digit.'**
  String get forgotPinRule;

  /// No description provided for @expenseChartPercent.
  ///
  /// In en, this message translates to:
  /// **'{category}: {percent} percent of expenses'**
  String expenseChartPercent(String category, int percent);

  /// No description provided for @expenseCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 expense} other{{count} expenses}}'**
  String expenseCount(int count);

  /// No description provided for @inventoryExportAllProducts.
  ///
  /// In en, this message translates to:
  /// **'All products'**
  String get inventoryExportAllProducts;

  /// No description provided for @salesExportFromTo.
  ///
  /// In en, this message translates to:
  /// **'{start} to {end}'**
  String salesExportFromTo(String start, String end);

  /// No description provided for @settingsReceiptSummary.
  ///
  /// In en, this message translates to:
  /// **'{width} mm · {copies}'**
  String settingsReceiptSummary(int width, String copies);

  /// No description provided for @productRequiredFields.
  ///
  /// In en, this message translates to:
  /// **'Name, barcode and category are required.'**
  String get productRequiredFields;

  /// No description provided for @productNonnegativeQuantity.
  ///
  /// In en, this message translates to:
  /// **'{field} must be a nonnegative whole number.'**
  String productNonnegativeQuantity(String field);

  /// No description provided for @productInvalidMoney.
  ///
  /// In en, this message translates to:
  /// **'{field} must be a peso amount with up to two decimal places.'**
  String productInvalidMoney(String field);

  /// No description provided for @productCostField.
  ///
  /// In en, this message translates to:
  /// **'Cost'**
  String get productCostField;

  /// No description provided for @inventoryExportProducts.
  ///
  /// In en, this message translates to:
  /// **'Products'**
  String get inventoryExportProducts;

  /// No description provided for @inventoryExportUnits.
  ///
  /// In en, this message translates to:
  /// **'Units'**
  String get inventoryExportUnits;

  /// No description provided for @inventoryExportTotalCost.
  ///
  /// In en, this message translates to:
  /// **'Total cost (PHP)'**
  String get inventoryExportTotalCost;

  /// No description provided for @inventoryExportRetail.
  ///
  /// In en, this message translates to:
  /// **'Retail value (PHP)'**
  String get inventoryExportRetail;

  /// No description provided for @inventoryExportPotentialProfit.
  ///
  /// In en, this message translates to:
  /// **'Potential profit (PHP)'**
  String get inventoryExportPotentialProfit;

  /// No description provided for @inventoryReasonInitialStock.
  ///
  /// In en, this message translates to:
  /// **'Initial stock'**
  String get inventoryReasonInitialStock;

  /// No description provided for @receiptPageTitle.
  ///
  /// In en, this message translates to:
  /// **'Receipt'**
  String get receiptPageTitle;

  /// No description provided for @printerNoAccess.
  ///
  /// In en, this message translates to:
  /// **'You do not have access to this printer action.'**
  String get printerNoAccess;

  /// No description provided for @printerBusy.
  ///
  /// In en, this message translates to:
  /// **'The printer is busy. Try again in a moment.'**
  String get printerBusy;

  /// No description provided for @printerAndroidRequired.
  ///
  /// In en, this message translates to:
  /// **'Bluetooth printing is available on Android.'**
  String get printerAndroidRequired;

  /// No description provided for @printerNearbyPermission.
  ///
  /// In en, this message translates to:
  /// **'Allow Nearby devices access for the POS app in Android settings.'**
  String get printerNearbyPermission;

  /// No description provided for @printerBluetoothOff.
  ///
  /// In en, this message translates to:
  /// **'Turn on Bluetooth and try again.'**
  String get printerBluetoothOff;

  /// No description provided for @sessionChanged.
  ///
  /// In en, this message translates to:
  /// **'Your session changed.'**
  String get sessionChanged;

  /// No description provided for @printerAndroidPairing.
  ///
  /// In en, this message translates to:
  /// **'Pair printers from an Android device.'**
  String get printerAndroidPairing;

  /// No description provided for @printerPairFirst.
  ///
  /// In en, this message translates to:
  /// **'Pair the printer in Android Bluetooth settings first.'**
  String get printerPairFirst;

  /// No description provided for @printerConnectionFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not connect. Check that the printer is on and try again.'**
  String get printerConnectionFailed;

  /// No description provided for @printerConnectBluetooth.
  ///
  /// In en, this message translates to:
  /// **'Connect a Bluetooth printer first.'**
  String get printerConnectBluetooth;

  /// No description provided for @printerWriteFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not send the print job. Reconnect the printer and retry.'**
  String get printerWriteFailed;

  /// No description provided for @checkoutSignIn.
  ///
  /// In en, this message translates to:
  /// **'Please sign in to check out.'**
  String get checkoutSignIn;

  /// No description provided for @checkoutInvalidPayment.
  ///
  /// In en, this message translates to:
  /// **'Enter valid payment details.'**
  String get checkoutInvalidPayment;

  /// No description provided for @checkoutRequestChanged.
  ///
  /// In en, this message translates to:
  /// **'Payment request has changed.'**
  String get checkoutRequestChanged;

  /// No description provided for @checkoutEnterAdminPin.
  ///
  /// In en, this message translates to:
  /// **'Enter a 4-digit admin PIN.'**
  String get checkoutEnterAdminPin;

  /// No description provided for @checkoutInvalidQuantity.
  ///
  /// In en, this message translates to:
  /// **'Invalid cart quantity.'**
  String get checkoutInvalidQuantity;

  /// No description provided for @checkoutItemUnavailable.
  ///
  /// In en, this message translates to:
  /// **'A cart item is no longer available.'**
  String get checkoutItemUnavailable;

  /// No description provided for @checkoutStockOrPriceChanged.
  ///
  /// In en, this message translates to:
  /// **'Stock or price changed for {name}. Review the cart.'**
  String checkoutStockOrPriceChanged(String name);

  /// No description provided for @checkoutTotalTooLarge.
  ///
  /// In en, this message translates to:
  /// **'The cart total is too large.'**
  String get checkoutTotalTooLarge;

  /// No description provided for @checkoutInsufficientCash.
  ///
  /// In en, this message translates to:
  /// **'Cash received is below the total.'**
  String get checkoutInsufficientCash;

  /// No description provided for @salesTabReceipts.
  ///
  /// In en, this message translates to:
  /// **'Receipts'**
  String get salesTabReceipts;

  /// No description provided for @salesTabItems.
  ///
  /// In en, this message translates to:
  /// **'Items sold'**
  String get salesTabItems;

  /// No description provided for @salesTabExpenses.
  ///
  /// In en, this message translates to:
  /// **'Expenses'**
  String get salesTabExpenses;

  /// No description provided for @inventoryDuplicateBarcode.
  ///
  /// In en, this message translates to:
  /// **'That barcode already belongs to {name}.'**
  String inventoryDuplicateBarcode(String name);

  /// No description provided for @inventoryChangeReasonRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a reason for the stock change.'**
  String get inventoryChangeReasonRequired;

  /// No description provided for @inventoryArchivedBarcode.
  ///
  /// In en, this message translates to:
  /// **'Barcode {barcode} belongs to archived product {name}.'**
  String inventoryArchivedBarcode(String barcode, String name);

  /// No description provided for @inventoryMoveProductsFirst.
  ///
  /// In en, this message translates to:
  /// **'Move {count, plural, =1{1 product} other{{count} products}} first.'**
  String inventoryMoveProductsFirst(int count);

  /// No description provided for @inventoryCategoryNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a category name.'**
  String get inventoryCategoryNameRequired;

  /// No description provided for @inventoryStockFilter.
  ///
  /// In en, this message translates to:
  /// **'Stock'**
  String get inventoryStockFilter;

  /// No description provided for @inventoryStockAny.
  ///
  /// In en, this message translates to:
  /// **'Any'**
  String get inventoryStockAny;

  /// No description provided for @inventoryStockLowChip.
  ///
  /// In en, this message translates to:
  /// **'Stock: Low stock'**
  String get inventoryStockLowChip;

  /// No description provided for @inventoryStockZeroChip.
  ///
  /// In en, this message translates to:
  /// **'Stock: 0 (out)'**
  String get inventoryStockZeroChip;

  /// No description provided for @inventoryStockZeroOption.
  ///
  /// In en, this message translates to:
  /// **'0 in stock (out of stock)'**
  String get inventoryStockZeroOption;

  /// No description provided for @inventoryStockLeftChip.
  ///
  /// In en, this message translates to:
  /// **'Stock: {count} left'**
  String inventoryStockLeftChip(int count);

  /// No description provided for @inventoryStockExactNumber.
  ///
  /// In en, this message translates to:
  /// **'Exact number...'**
  String get inventoryStockExactNumber;

  /// No description provided for @inventoryStockExactLabel.
  ///
  /// In en, this message translates to:
  /// **'Exactly {count} in stock'**
  String inventoryStockExactLabel(int count);

  /// No description provided for @inventoryStockNoResults.
  ///
  /// In en, this message translates to:
  /// **'No products with exactly {count} in stock'**
  String inventoryStockNoResults(int count);

  /// No description provided for @inventoryStockClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get inventoryStockClear;

  /// No description provided for @inventorySortHighestStock.
  ///
  /// In en, this message translates to:
  /// **'Highest stock first'**
  String get inventorySortHighestStock;

  /// No description provided for @inventoryCheckStock.
  ///
  /// In en, this message translates to:
  /// **'Check stock'**
  String get inventoryCheckStock;

  /// No description provided for @inventoryStockSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Filter by stock'**
  String get inventoryStockSheetTitle;

  /// No description provided for @inventoryStockApplyFilter.
  ///
  /// In en, this message translates to:
  /// **'Apply filter'**
  String get inventoryStockApplyFilter;

  /// No description provided for @inventoryLoadMore.
  ///
  /// In en, this message translates to:
  /// **'Load more products'**
  String get inventoryLoadMore;

  /// No description provided for @inventoryStockExcelHelper.
  ///
  /// In en, this message translates to:
  /// **'Active stock helper'**
  String get inventoryStockExcelHelper;

  /// No description provided for @inventoryStockExcelNote.
  ///
  /// In en, this message translates to:
  /// **'Colors show stock urgency. Names are grouped by exact stock count.'**
  String get inventoryStockExcelNote;

  /// No description provided for @inventoryStockExcelColumn.
  ///
  /// In en, this message translates to:
  /// **'{count} left'**
  String inventoryStockExcelColumn(int count);

  /// No description provided for @inventoryStockExcelReorderSoon.
  ///
  /// In en, this message translates to:
  /// **'Reorder soon'**
  String get inventoryStockExcelReorderSoon;

  /// No description provided for @inventoryStockExcelLow.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get inventoryStockExcelLow;

  /// No description provided for @inventoryStockExcelVeryLow.
  ///
  /// In en, this message translates to:
  /// **'Very low'**
  String get inventoryStockExcelVeryLow;

  /// No description provided for @inventoryStockExcelOut.
  ///
  /// In en, this message translates to:
  /// **'Out of stock'**
  String get inventoryStockExcelOut;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'fil'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'fil':
      return AppLocalizationsFil();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
