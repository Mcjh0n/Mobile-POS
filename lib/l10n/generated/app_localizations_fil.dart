// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Filipino Pilipino (`fil`).
class AppLocalizationsFil extends AppLocalizations {
  AppLocalizationsFil([String locale = 'fil']) : super(locale);

  @override
  String get shopFallback => 'Aking tindahan';

  @override
  String get navHome => 'Bahay';

  @override
  String get navInventory => 'Imbentaryo';

  @override
  String get navCashier => 'Kahera';

  @override
  String get navSales => 'Benta';

  @override
  String get navSettings => 'Mga setting';

  @override
  String get languageTitle => 'Wika';

  @override
  String get languageSystem => 'Gamitin ang wika ng telepono';

  @override
  String get languageEnglish => 'Ingles';

  @override
  String get languageFilipino => 'Filipino';

  @override
  String get save => 'I-save';

  @override
  String get cancel => 'Kanselahin';

  @override
  String get apply => 'Ilapat';

  @override
  String get storeTemplateTitle => 'Uri ng tindahan';

  @override
  String get storeTemplateDescription =>
      'Piliin ang mga panimulang kategorya at default. Mananatili ang kasalukuyang data.';

  @override
  String get templateGeneralRetail => 'Pangkalahatang tingi';

  @override
  String get templateAutoMotorParts => 'Piyesa ng sasakyan at motorsiklo';

  @override
  String get templateHardware => 'Hardware';

  @override
  String get templateSchoolOffice => 'Pang-eskuwela at pang-opisina';

  @override
  String get templateMobileAccessories => 'Mga aksesorya ng cellphone';

  @override
  String templateCategoryCount(int count, int level) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count kategorya',
      one: '1 kategorya',
    );
    return '$_temp0 · Hangganan ng kaunting stock: $level';
  }

  @override
  String get settingsPreferences => 'Mga kagustuhan';

  @override
  String get settingsShop => 'Tindahan';

  @override
  String get settingsDevices => 'Mga device';

  @override
  String get settingsData => 'Data';

  @override
  String get settingsAccount => 'Account';

  @override
  String get settingsTitle => 'Mga setting';

  @override
  String get customerNoteOptional => 'Tala ng customer (opsyonal)';

  @override
  String get customerNameOptional => 'Pangalan (opsyonal)';

  @override
  String get addCustomer => 'Magdagdag ng customer';

  @override
  String get cashReceived => 'Natanggap na pera';

  @override
  String get completeSale => 'Kumpletuhin ang benta';

  @override
  String get processing => 'Pinoproseso…';

  @override
  String get enterCashToEnable =>
      'Ilagay ang natanggap na pera upang magpatuloy sa bayad.';

  @override
  String get change => 'Sukli';

  @override
  String get receiptCustomer => 'Customer:';

  @override
  String get receiptNote => 'Tala ng customer:';

  @override
  String get receiptCashier => 'Kahera:';

  @override
  String get receiptSubtotal => 'Subtotal';

  @override
  String get receiptDiscount => 'Diskuwento';

  @override
  String get receiptTotal => 'KABUUAN';

  @override
  String get receiptCash => 'Bayad';

  @override
  String get receiptChange => 'Sukli';

  @override
  String get duplicateCopy => 'DUPLIKADONG KOPYA';

  @override
  String get voidReceipt => 'WALANG-BISA';

  @override
  String get productBasics => 'Pangunahing detalye';

  @override
  String get productName => 'Pangalan';

  @override
  String get productBarcode => 'Barcode';

  @override
  String get scanBarcode => 'I-scan ang barcode';

  @override
  String get productPricing => 'Pagpepresyo';

  @override
  String get productCostPrice => 'Gastos sa produkto';

  @override
  String get productSellingPrice => 'Presyo ng benta';

  @override
  String get productStock => 'Imbentaryo';

  @override
  String get productStartingStock => 'Panimulang dami';

  @override
  String get productLowStockLevel => 'Hangganan ng kaunting stock';

  @override
  String get productAdjustStock => 'Baguhin o itama ang stock';

  @override
  String get productStockOnHandHelper => 'Ilagay ang kasalukuyang dami.';

  @override
  String get productStockHistoryHelper =>
      'Itatala sa kasaysayan ng stock ang bawat pagbabago.';

  @override
  String get productLowStockHelper =>
      'Mamarkahang kaunti ang stock kapag umabot o bumaba sa daming ito.';

  @override
  String get productStockReason => 'Dahilan ng pagbabago sa stock';

  @override
  String get reason => 'Dahilan';

  @override
  String get reasonDamaged => 'Nasira';

  @override
  String get reasonLost => 'Nawala';

  @override
  String get reasonCountCorrection => 'Pagwawasto ng bilang';

  @override
  String get reasonOther => 'Iba pa';

  @override
  String get productBelowCostWarning =>
      'Mas mababa sa gastos ang presyo ng benta. Maaaring malugi sa bawat benta.';

  @override
  String get productSelectCategory => 'Pumili ng kategorya.';

  @override
  String get productSelectValidCategory => 'Pumili ng wastong kategorya.';

  @override
  String get productSaveError => 'Hindi na-save ang produkto. Subukang muli.';

  @override
  String get productLowStockAlert => 'Babala kapag kaunti na ang stock';

  @override
  String get settingsLanguageRow => 'Wika';

  @override
  String get settingsTemplateRow => 'Uri ng tindahan';

  @override
  String get couldNotLoadLanguage => 'Hindi ma-load ang mga setting ng wika.';

  @override
  String get couldNotLoadTemplate => 'Hindi ma-load ang uri ng tindahan.';

  @override
  String get couldNotSavePreferences =>
      'Hindi na-save ang mga kagustuhan. Subukang muli.';

  @override
  String get cashPayment => 'Bayad na cash';

  @override
  String get receiptNumberLabel => 'Resibo #';

  @override
  String get receiptPayment => 'Paraan ng bayad:';

  @override
  String receiptSummary(int itemCount, int unitCount) {
    String _temp0 = intl.Intl.pluralLogic(
      itemCount,
      locale: localeName,
      other: '$itemCount item',
      one: '1 item',
    );
    String _temp1 = intl.Intl.pluralLogic(
      unitCount,
      locale: localeName,
      other: '$unitCount piraso',
      one: '1 piraso',
    );
    return 'Buod: $_temp0 · $_temp1';
  }

  @override
  String get receiptDisclaimer => 'Hindi ito opisyal na resibo';

  @override
  String get paymentComplete => 'Kumpleto ang bayad';

  @override
  String get paid => 'Bayad na';

  @override
  String get saleSummary => 'Buod ng benta';

  @override
  String get showFewerItems => 'Magpakita ng mas kaunting item';

  @override
  String showAllItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count item',
      one: '1 item',
    );
    return 'Ipakita ang lahat ng $_temp0';
  }

  @override
  String get receiptPreview => 'Silipin ang resibo';

  @override
  String get sendingPrintJob => 'Ipinapadala ang pag-print…';

  @override
  String get printJobSent => 'Naipadala ang pag-print.';

  @override
  String get couldNotPrintReceipt =>
      'Hindi ma-print ang resibo. Naka-save ang benta.';

  @override
  String get retryPrint => 'Subukang i-print muli';

  @override
  String get printReceiptAgain => 'I-print muli ang resibo';

  @override
  String get printReceipt => 'I-print ang resibo';

  @override
  String get connectPrinterToPrint => 'Ikonekta ang printer para makapag-print';

  @override
  String get shareReceipt => 'Ibahagi ang resibo';

  @override
  String get newSale => 'Bagong benta';

  @override
  String get skip => 'Laktawan';

  @override
  String get receiptCouldNotBeShared =>
      'Hindi maibahagi ang resibo. Subukang muli.';

  @override
  String headerGreeting(String name) {
    return 'Kumusta, $name!';
  }

  @override
  String headerGreetingWithShop(String name, String shop) {
    return 'Kumusta, $name! · $shop';
  }

  @override
  String get lowStockAlerts => 'Mga babala sa kaunting stock';

  @override
  String get settingsChangeUserQuestion => 'Palitan ang user?';

  @override
  String get settingsCartWillClear =>
      'Mawawala ang mga item sa kasalukuyang cart.';

  @override
  String get settingsKeepCart => 'Panatilihin ang cart';

  @override
  String get settingsDiscardAndChange => 'Alisin at palitan';

  @override
  String get settingsCouldNotSavePrinter =>
      'Hindi na-save ang mga setting ng printer.';

  @override
  String get settingsCouldNotSaveDisplay =>
      'Hindi na-save ang mga setting ng display.';

  @override
  String get settingsCheckingConnection => 'Sinusuri ang koneksyon…';

  @override
  String get settingsConnected => 'Nakakonekta';

  @override
  String get settingsNotConnected => 'Hindi nakakonekta';

  @override
  String get settingsRecoveryPrompt =>
      'Mag-save ng recovery code ng admin para makabawi kapag nakalimutan ang PIN.';

  @override
  String get settingsSetUp => 'I-set up';

  @override
  String get settingsCouldNotLoadShop =>
      'Hindi ma-load ang impormasyon ng tindahan.';

  @override
  String get settingsShopInfo => 'Impormasyon ng tindahan';

  @override
  String get settingsCouldNotLoadReceipt =>
      'Hindi ma-load ang mga setting ng resibo.';

  @override
  String get settingsReceipt => 'Mga setting ng resibo';

  @override
  String settingsCopyCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count kopya',
      one: '1 kopya',
    );
    return '$_temp0';
  }

  @override
  String get settingsPrinter => 'Printer';

  @override
  String get settingsAutoPrint => 'Awtomatikong i-print ang resibo';

  @override
  String get settingsOn => 'Naka-on';

  @override
  String get settingsOff => 'Naka-off';

  @override
  String get settingsCouldNotLoadAutoPrint =>
      'Hindi ma-load ang mga setting ng auto-print.';

  @override
  String get settingsHomeInventoryValue => 'Halaga ng imbentaryo sa home';

  @override
  String get settingsCategories => 'Mga kategorya';

  @override
  String get settingsManageCategories =>
      'Pamahalaan ang mga kategorya ng produkto';

  @override
  String get settingsBackupRestore => 'Backup at restore';

  @override
  String get settingsManageSavedData => 'Pamahalaan ang naka-save na data';

  @override
  String get settingsAuditLog => 'Talaan ng pag-audit';

  @override
  String get settingsReadChanges =>
      'Tingnan ang mga pagbabago sa seguridad at data';

  @override
  String get settingsSecurity => 'Seguridad';

  @override
  String get settingsAutoLockRecovery => 'Auto-lock at recovery';

  @override
  String get settingsChangePin => 'Palitan ang PIN';

  @override
  String get settingsUpdatePin => 'I-update ang PIN sa pag-sign in';

  @override
  String get settingsUsers => 'Mga user';

  @override
  String get settingsManageCashiers => 'Pamahalaan ang mga account ng kahera';

  @override
  String get settingsChangeUser => 'Palitan ang user';

  @override
  String get backupSaveTitle => 'I-save ang backup ng POS';

  @override
  String get backupSaved => 'Na-save ang backup.';

  @override
  String get backupRestoreTitle => 'I-restore ang backup ng POS?';

  @override
  String backupRestoreDescription(String fileName) {
    return 'Palitan ang lahat ng lokal na benta, imbentaryo, user, at setting gamit ang $fileName? Mag-save muna ng backup kung kailangan mo pa ang kasalukuyang data. Mag-sign in muli gamit ang account mula sa na-restore na backup.';
  }

  @override
  String get backupOperationFailed => 'Hindi makumpleto ang backup.';

  @override
  String get backupTitle => 'Backup at restore';

  @override
  String get backupSafety =>
      'Kasama sa backup ang data ng tindahan at mga hash ng PIN. Panatilihing pribado ang bawat file.';

  @override
  String get backupProtection => 'Proteksyon ng backup';

  @override
  String get backupPasswordProtection =>
      'Protektahan ang backup gamit ang password';

  @override
  String get backupPasswordForgot =>
      'Hindi mabubuksan ang backup kapag nakalimutan ang password.';

  @override
  String get backupPasswordUnprotected =>
      'Walang proteksyon ang plain backup at mabubuksan ito ng sinumang may file.';

  @override
  String get backupPassword => 'Password ng backup';

  @override
  String get backupAtLeastEight => 'Hindi bababa sa 8 character';

  @override
  String get backupPasswordHelper =>
      'Gumamit ng hindi bababa sa 8 character. Hindi ise-save ang password.';

  @override
  String get backupSaveOrRestore => 'Mag-save o mag-restore';

  @override
  String get backupSave => 'I-save ang backup';

  @override
  String get backupShare => 'Ibahagi ang backup';

  @override
  String get backupRestore => 'I-restore mula sa file';

  @override
  String get backupEncrypted => 'Naka-encrypt na backup';

  @override
  String get backupEnterPassword => 'Ilagay ang password';

  @override
  String get backupContinue => 'Magpatuloy';

  @override
  String get backupShareSubject => 'backup';

  @override
  String get homeReady => 'Handa na para sa susunod na customer';

  @override
  String get homeNewSale => 'Bagong benta';

  @override
  String get homeAddExpense => 'Magdagdag ng gastos';

  @override
  String get homeLowStock => 'Kaunti na ang stock';

  @override
  String get homeMore => 'Higit pa';

  @override
  String get homeCouldNotLoadInventory => 'Hindi ma-load ang imbentaryo.';

  @override
  String get homeNoLowStockItems => 'Walang produktong kaunti na ang stock.';

  @override
  String get homeRecentSales => 'Mga kamakailang benta';

  @override
  String get homeCouldNotLoadRecentSales =>
      'Hindi ma-load ang mga kamakailang benta.';

  @override
  String get homeNoSalesYet => 'Wala pang benta.';

  @override
  String get homeCouldNotLoadTodaySales =>
      'Hindi ma-load ang benta ngayong araw.';

  @override
  String get homeSalesToday => 'Benta ngayong araw';

  @override
  String get homeProfitToday => 'Tinatayang tubo ngayong araw';

  @override
  String get homeExpensesToday => 'Gastos ngayong araw';

  @override
  String get homeInventoryValue => 'Halaga ng imbentaryo';

  @override
  String lowStockAlertsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count babala sa kaunting stock',
      one: '1 babala sa kaunting stock',
    );
    return '$_temp0';
  }

  @override
  String get homeCloseAlerts => 'Isara ang mga babala';

  @override
  String get homeCouldNotLoadAlerts => 'Hindi ma-load ang mga babala.';

  @override
  String get homeViewInventory => 'Tingnan ang imbentaryo';

  @override
  String get homeOutOfStock => 'Wala nang stock';

  @override
  String homeStockLowCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count na lang · KAUNTI',
      one: '1 na lang · KAUNTI',
    );
    return '$_temp0';
  }

  @override
  String homeMinimumLevel(int count) {
    return 'Minimum $count';
  }

  @override
  String get homeAddStock => 'Dagdagan ang stock';

  @override
  String get homePlusStock => '+ Stock';

  @override
  String get registerCartEmpty => 'Walang laman ang cart';

  @override
  String get registerScanSearch =>
      'I-scan o hanapin ang produkto para magsimula ng benta.';

  @override
  String get registerScanItem => 'Mag-scan ng item';

  @override
  String registerCartCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count item',
      one: '1 item',
    );
    return 'Cart ($_temp0)';
  }

  @override
  String get registerClear => 'I-clear';

  @override
  String get registerSavingSale => 'Sine-save ang benta…';

  @override
  String get registerAddItemToEnable =>
      'Magdagdag ng item para ma-enable ang bayad.';

  @override
  String get registerReviewTotal => 'Suriin ang kabuuan at diskuwento ng cart.';

  @override
  String registerDiscountLabel(String discount) {
    return 'Diskuwento $discount';
  }

  @override
  String get registerAddDiscount => 'Magdagdag ng diskuwento';

  @override
  String get registerSubtotal => 'Subtotal';

  @override
  String get registerDiscount => 'Diskuwento';

  @override
  String get registerTotal => 'Kabuuan';

  @override
  String get registerPay => 'Bayaran';

  @override
  String registerPayAmount(String amount) {
    return 'Bayaran ng $amount';
  }

  @override
  String get registerClearCartQuestion => 'I-clear ang cart?';

  @override
  String registerClearCartMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count item',
      one: '1 item',
    );
    return 'Alisin ang $_temp0 sa cart na ito?';
  }

  @override
  String get registerConfirmClear => 'I-clear';

  @override
  String get registerUndo => 'I-undo';

  @override
  String registerRemovedItem(String name) {
    return 'Inalis ang $name';
  }

  @override
  String registerAddedItem(String name) {
    return 'Naidagdag: $name';
  }

  @override
  String registerStockLimit(String name) {
    return 'Naabot ang limitasyon ng stock para sa $name.';
  }

  @override
  String registerRemoveBeforeAdd(String name) {
    return 'Alisin muna ang $name bago ito idagdag muli.';
  }

  @override
  String get registerEnterQuantity => 'Ilagay ang dami';

  @override
  String get registerDecreaseQuantity => 'Bawasan ang dami';

  @override
  String get registerIncreaseQuantity => 'Dagdagan ang dami';

  @override
  String get searchNameOrBarcode => 'Maghanap ayon sa pangalan o barcode';

  @override
  String get searchClear => 'I-clear ang paghahanap';

  @override
  String get searchScanBarcode => 'I-scan ang barcode';

  @override
  String get searchSearching => 'Naghahanap…';

  @override
  String get searchCouldNotFindProducts => 'Hindi mahanap ang mga produkto.';

  @override
  String get searchNoProductFound => 'Walang nahanap na produkto';

  @override
  String get searchAddProduct => 'Magdagdag ng produkto';

  @override
  String get searchNoBarcode => 'Walang barcode';

  @override
  String searchAddProductNamed(String name) {
    return 'Idagdag ang $name';
  }

  @override
  String get searchOutOfStock => 'Wala nang stock';

  @override
  String searchStockLowCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count na lang · KAUNTI',
      one: '1 na lang · KAUNTI',
    );
    return '$_temp0';
  }

  @override
  String searchStockCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count na lang',
      one: '1 na lang',
    );
    return '$_temp0';
  }

  @override
  String cartPriceEach(String price) {
    return '$price bawat isa';
  }

  @override
  String get cartRemoveItem => 'Alisin ang item';

  @override
  String cartOnlyStock(int count) {
    return '$count na lang ang stock';
  }

  @override
  String get registerAddDiscountTitle => 'Magdagdag ng diskuwento';

  @override
  String get registerCartDiscountTitle => 'Diskuwento sa cart';

  @override
  String registerDiscountPreview(String oldTotal, String newTotal) {
    return '$oldTotal → $newTotal';
  }

  @override
  String get registerEnterDiscountAmount => 'Maglagay ng halaga';

  @override
  String get registerRemoveDiscount => 'Alisin ang diskuwento';

  @override
  String get registerDiscountType => 'Uri ng diskuwento';

  @override
  String get registerFixedPeso => 'Nakatakdang halaga';

  @override
  String get registerPercentage => 'Porsiyento';

  @override
  String get registerPercentageLabel => 'Porsiyento (%)';

  @override
  String get registerAmountPeso => 'Halaga (P)';

  @override
  String get registerMaxPercent => 'Hanggang 100%';

  @override
  String get registerDiscountExceeds =>
      'Mas malaki sa subtotal ang diskuwento.';

  @override
  String registerDiscountNewTotal(String discount, String total) {
    return 'Diskuwento $discount · Bagong kabuuan $total';
  }

  @override
  String get registerAdminPinRequired =>
      'Kailangan ang PIN ng admin para ilapat';

  @override
  String get registerApply => 'Ilapat';

  @override
  String get registerRemove => 'Alisin';

  @override
  String get registerApproveDiscount => 'Aprubahan ang diskuwento';

  @override
  String get registerAdminPin => 'PIN ng admin';

  @override
  String get registerOwnerApprovalLocked =>
      'Pansamantalang naka-lock ang pag-apruba ng may-ari.';

  @override
  String get registerApprove => 'Aprubahan';

  @override
  String get scannerPermissionRequired =>
      'Kailangan ang pahintulot sa camera para mag-scan ng barcode.';

  @override
  String get scannerBackToSearch => 'Bumalik sa paghahanap';

  @override
  String get scannerCameraUnavailable =>
      'Hindi magamit ang camera. Bumalik sa paghahanap ayon sa barcode.';

  @override
  String get scannerClose => 'Isara ang scanner';

  @override
  String get scannerToggleTorch => 'I-on o i-off ang ilaw';

  @override
  String get registerQuantity => 'Dami';

  @override
  String get done => 'Tapos';

  @override
  String get scannerClosed => 'Isinara ang scanner.';

  @override
  String scannerBarcodeNotFound(String barcode) {
    return 'Hindi nahanap ang barcode na $barcode';
  }

  @override
  String scannerAddedDetails(String price, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count na lang ang stock',
      one: '1 na lang ang stock',
    );
    return '$price bawat isa · $_temp0';
  }

  @override
  String get salesTitle => 'Benta';

  @override
  String get salesTransactions => 'Mga transaksyon';

  @override
  String get salesItemsSold => 'Mga naibentang item';

  @override
  String get salesSearchReceiptNumber => 'Maghanap ng numero ng resibo';

  @override
  String get salesSearchNameBarcode => 'Maghanap ayon sa pangalan o barcode';

  @override
  String get salesSearchNameBarcodeHint => 'Pangalan o barcode';

  @override
  String get salesReceiptNumberHint => 'Numero ng resibo';

  @override
  String get salesSortItems => 'Ayusin ang mga item';

  @override
  String get salesMostSold => 'Pinakamaraming benta';

  @override
  String get salesAlphabetical => 'A hanggang Z';

  @override
  String get salesLoading => 'Naglo-load ng benta';

  @override
  String get salesCouldNotLoad => 'Hindi ma-load ang benta.';

  @override
  String get salesNoItemsInPeriod => 'Walang naibentang item sa panahong ito.';

  @override
  String get salesNoTransactionsInPeriod =>
      'Walang transaksyon sa panahong ito.';

  @override
  String get salesExportExcel => 'I-export sa Excel';

  @override
  String get salesSaveReport => 'I-save ang ulat ng benta';

  @override
  String get salesReportSaved => 'Na-save ang ulat ng benta.';

  @override
  String get salesExportFailed => 'Hindi ma-export ang ulat ng benta.';

  @override
  String salesAllTimeThrough(String date) {
    return 'Lahat hanggang $date';
  }

  @override
  String get salesToday => 'Ngayong araw';

  @override
  String get salesAllTimeLabel => 'Lahat ng panahon';

  @override
  String get salesPickDate => 'Pumili ng petsa';

  @override
  String get salesSelectPeriod => 'Pumili ng panahon';

  @override
  String get salesOneDate => 'Isang petsa';

  @override
  String get salesDateRange => 'Saklaw ng petsa';

  @override
  String get salesYesterday => 'Kahapon';

  @override
  String get salesLast7Days => 'Huling 7 araw';

  @override
  String get salesThisMonth => 'Ngayong buwan';

  @override
  String get salesCustomRange => 'Sariling saklaw';

  @override
  String get inventoryTitle => 'Imbentaryo';

  @override
  String get inventoryAll => 'Lahat';

  @override
  String get inventoryLowStock => 'Mababang stock';

  @override
  String get inventoryNoCostPrice => 'Walang halaga ng puhunan';

  @override
  String get inventoryAddProduct => 'Magdagdag ng produkto';

  @override
  String get inventoryActions => 'Iba pang aksyon sa imbentaryo';

  @override
  String get inventoryLoading => 'Naglo-load ng imbentaryo';

  @override
  String get inventoryCouldNotLoad => 'Hindi ma-load ang imbentaryo.';

  @override
  String get inventorySort => 'Ayusin';

  @override
  String get inventorySortProducts => 'Ayusin ang mga produkto';

  @override
  String get inventorySortName => 'A hanggang Z';

  @override
  String get inventorySortStock => 'Pinakamababang stock';

  @override
  String get inventorySortPrice => 'Pinakamataas na presyo';

  @override
  String get inventoryCategory => 'Kategorya';

  @override
  String get inventoryClearCategory => 'I-clear ang filter ng kategorya';

  @override
  String get inventoryRetryCategories =>
      'Hindi ma-load ang mga kategorya. Subukan muli';

  @override
  String get inventoryNoProductsAdmin =>
      'Magdagdag ng unang produkto para masubaybayan ang stock.';

  @override
  String get inventoryNoProductsCashier =>
      'Wala pang produktong makikita. Hilingin sa may-ari na magdagdag ng mga produkto.';

  @override
  String get inventoryNoResults =>
      'Walang produktong tumutugma sa mga filter na ito.';

  @override
  String get inventoryClearFilters => 'I-clear ang mga filter';

  @override
  String get inventorySearch => 'Maghanap ng produkto';

  @override
  String get inventorySearchHint => 'Pangalan o barcode';

  @override
  String inventoryMinStock(int count) {
    return 'Min $count';
  }

  @override
  String get inventoryPrice => 'Presyo';

  @override
  String inventoryCost(String amount) {
    return 'Puhunan $amount';
  }

  @override
  String inventoryStockCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ang stock',
      one: '1 ang stock',
      zero: '0 ang stock · UBOS',
    );
    return '$_temp0';
  }

  @override
  String inventoryStockLowCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ang stock · MABABA',
      one: '1 ang stock · MABABA',
    );
    return '$_temp0';
  }

  @override
  String get inventoryActionsTitle => 'Mga aksyon sa imbentaryo';

  @override
  String get inventoryImportExcel => 'Mag-import ng Excel';

  @override
  String get inventoryExportExcel => 'Mag-export ng Excel';

  @override
  String get inventorySaved => 'Na-save ang ulat ng imbentaryo.';

  @override
  String get inventoryExportFailed => 'Hindi ma-export ang imbentaryo.';

  @override
  String get inventoryActionFailed =>
      'Hindi nakumpleto ang aksyon. Subukan muli.';

  @override
  String get inventoryValue => 'Halaga ng imbentaryo';

  @override
  String get inventoryValueByCategory =>
      'Halaga ng imbentaryo ayon sa kategorya';

  @override
  String get inventoryAboutValue => 'Tungkol sa halaga ng imbentaryo';

  @override
  String get inventoryCollapseValue => 'Itago ang halaga ng imbentaryo';

  @override
  String get inventoryExpandValue => 'Ipakita ang halaga ng imbentaryo';

  @override
  String get inventoryLoadingValue => 'Kinakalkula ang halaga ng imbentaryo';

  @override
  String get inventoryCouldNotLoadValue =>
      'Hindi ma-load ang halaga ng imbentaryo.';

  @override
  String get inventoryRetry => 'Subukan muli';

  @override
  String get inventoryTotalCost => 'Kabuuang puhunan';

  @override
  String get inventoryRetailValue => 'Kabuuang halaga ng benta';

  @override
  String get inventoryPotentialProfit => 'Posibleng tubo';

  @override
  String get inventoryViewByCategory => 'Tingnan ayon sa kategorya';

  @override
  String inventoryMissingCostCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count produkto na walang puhunan',
      one: '1 produkto na walang puhunan',
    );
    return '$_temp0';
  }

  @override
  String get inventoryViewNoCost => 'Tingnan ang mga produktong walang puhunan';

  @override
  String inventoryNegativeStockCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count produktong may negatibong stock ang hindi isinama',
      one: '1 produktong may negatibong stock ang hindi isinama',
    );
    return '$_temp0';
  }

  @override
  String get inventoryNoStockOnHand =>
      'Walang produktong may natitirang stock.';

  @override
  String get inventoryValueExplanation =>
      'Ang kabuuang puhunan ay puhunan bawat yunit × natitirang stock. Ang halaga ng benta ay karaniwang presyo × natitirang stock. Ang posibleng tubo ay halaga ng benta bawas kabuuang puhunan. Mga aktibong produktong may positibong stock lamang ang kasama sa bilang at halaga. Kasama pa rin sa halaga ng benta ang mga produktong walang puhunan. Hindi kasama at minamarkahan ang negatibong stock.';

  @override
  String get exportProduct => 'Produkto';

  @override
  String get exportBarcode => 'Barcode';

  @override
  String get exportCategory => 'Kategorya';

  @override
  String get exportStock => 'Stock';

  @override
  String get exportLowStockLevel => 'Babala kapag mababa ang stock';

  @override
  String get exportUnitPricePhp => 'Presyo bawat yunit (PHP)';

  @override
  String get exportCostPhp => 'Puhunan (PHP)';

  @override
  String get exportTotalCostPhp => 'Kabuuang puhunan (PHP)';

  @override
  String get exportRetailValuePhp => 'Halaga ng benta (PHP)';

  @override
  String get exportTotal => 'KABUUAN';

  @override
  String get exportStatus => 'Katayuan';

  @override
  String get exportActive => 'Aktibo';

  @override
  String get exportHidden => 'Nakatago';

  @override
  String get salesExportPeriod => 'Panahon';

  @override
  String get salesExportNetTotal => 'Netong kabuuan (PHP)';

  @override
  String get salesExportNetSales => 'Netong benta (PHP)';

  @override
  String get salesExportEstimatedProfit => 'Tinatayang tubo';

  @override
  String get salesExportProfitNote =>
      'Tinatayang tubo; hindi kasama ang upa, sahod at iba pang gastos';

  @override
  String get salesExportEstimatedCost => 'Tinatayang puhunan (PHP)';

  @override
  String get salesExportEstimatedProfitPhp => 'Tinatayang tubo (PHP)';

  @override
  String get salesExportMargin => 'Margin (%)';

  @override
  String get salesExportCompletedTransactions => 'Mga nakumpletong transaksyon';

  @override
  String get salesExportExpenses => 'Mga gastos (PHP)';

  @override
  String get salesExportNetAfterExpenses => 'Netong halaga bawas gastos (PHP)';

  @override
  String get salesExportChartPeriodStart => 'Simula ng panahon ng chart';

  @override
  String get salesExportAmount => 'Halaga (PHP)';

  @override
  String get salesExportCost => 'Puhunan (PHP)';

  @override
  String get salesExportProfit => 'Tubo (PHP)';

  @override
  String get salesExportUnitsSold => 'Mga naibentang yunit';

  @override
  String get salesExportDifferentProducts => 'Iba\'t ibang produkto';

  @override
  String get salesExportQuantity => 'Dami';

  @override
  String get salesExportDiscount => 'Diskuwento (PHP)';

  @override
  String get salesExportCash => 'Cash (PHP)';

  @override
  String get salesExportChange => 'Sukli (PHP)';

  @override
  String get salesExportGross => 'Kabuuan bago diskuwento (PHP)';

  @override
  String get salesExportItemDiscount => 'Diskuwento sa item (PHP)';

  @override
  String get salesExportNet => 'Netong halaga (PHP)';

  @override
  String get salesExportCompleted => 'Nakumpleto';

  @override
  String get salesExportPaid => 'Bayad na';

  @override
  String get salesExportDateTime => 'Petsa at oras';

  @override
  String get salesExportCashier => 'Cashier';

  @override
  String get salesExportRefunded => 'Na-refund';

  @override
  String get salesExportVoided => 'Kinansela';

  @override
  String get salesExportPeriodDaily => 'Araw-araw';

  @override
  String get salesExportPeriodWeekly => 'Lingguhan';

  @override
  String get salesExportPeriodMonthly => 'Buwanan';

  @override
  String get salesExportPeriodTotal => 'Lahat ng panahon';

  @override
  String get close => 'Isara';

  @override
  String get sampleCashier => 'Halimbawang kahera';

  @override
  String get sampleCustomer => 'Halimbawang customer';

  @override
  String get sampleCustomerNote => 'Tumawag muna bago kunin ang order';

  @override
  String get sampleProductOne => 'Halimbawang produkto A';

  @override
  String get sampleProductTwo => 'Halimbawang produkto B';

  @override
  String get printerTitle => 'Printer';

  @override
  String get printerBack => 'Bumalik';

  @override
  String printerConnectedTo(String name) {
    return 'Nakakonekta sa $name';
  }

  @override
  String get printerAvailableOnAndroid => 'Magagamit sa Android';

  @override
  String get printerCheckingConnection => 'Sinusuri ang koneksyon…';

  @override
  String get printerNotConnected => 'Hindi nakakonekta';

  @override
  String printerPaperType(int width) {
    return '$width mm na papel · ESC/POS';
  }

  @override
  String get printerSettingsLoading =>
      'Naglo-load pa ang mga setting ng resibo.';

  @override
  String get printerActionFailed =>
      'Hindi nagawa ang aksyon sa printer. Subukan muli.';

  @override
  String get printerAddPair => 'Magdagdag o magkonekta ng printer';

  @override
  String get printerFindPaired => 'Hanapin ang mga nakakonektang printer';

  @override
  String get printerTest => 'Subukan ang pag-print';

  @override
  String get printerTestSent => 'Naipadala ang test print.';

  @override
  String get printerConnectFirst => 'Ikonekta muna ang printer';

  @override
  String get printerNone => 'Wala pang printer';

  @override
  String get printerPairInAndroid =>
      'Magkonekta muna ng printer sa mga setting ng Bluetooth ng Android.';

  @override
  String get printerBluetoothDevice => 'Bluetooth device';

  @override
  String get printerConnected => 'Nakakonekta';

  @override
  String get printerConnect => 'Ikonekta';

  @override
  String get printerForgetDevice =>
      'Alisin ang device na ito sa mga setting ng Bluetooth ng Android';

  @override
  String get printerForget => 'Alisin';

  @override
  String get printerOptions => 'Mga opsyon';

  @override
  String get printerPaperWidth => 'Lapad ng papel';

  @override
  String get printerAutoPrint => 'Awtomatikong mag-print ng resibo';

  @override
  String get printerAutoPrintHelper =>
      'Mag-print pagkatapos magbayad kapag nakakonekta';

  @override
  String get printerTestPrintLine => 'Test print sa Bluetooth';

  @override
  String get recoveryCodePrintTitle => 'Recovery code ng admin';

  @override
  String get recoveryStoreSecurely => 'Itago ito sa ligtas na lugar.';

  @override
  String get recoveryAnyoneCanReset =>
      'Maaaring i-reset ng sinumang may code na ito ang PIN ng admin.';

  @override
  String get recoveryShareSubject => 'Recovery code ng admin';

  @override
  String recoveryShareText(String code) {
    return 'Recovery code ng admin: $code\nPanatilihin itong pribado. Maaaring i-reset ng sinumang may code na ito ang PIN ng admin.';
  }

  @override
  String get recoveryScreenTitle => 'I-save ang recovery code';

  @override
  String get recoveryScreenIntro =>
      'Itago ang code sa ligtas na lugar. Isang beses lang ito ipapakita. Maaaring i-reset ng sinumang may code ang PIN ng admin.';

  @override
  String get recoveryCodeUnavailable =>
      'Hindi na available ang code na ito. Mag-sign in at gumawa ng bago sa Mga setting ng seguridad.';

  @override
  String get recoveryCopyCode => 'Kopyahin ang code';

  @override
  String get recoveryShareCode => 'Ibahagi ang code';

  @override
  String get recoveryConfirmSaved => 'Na-save ko ang recovery code';

  @override
  String get recoveryCodeCopied => 'Nakopya ang code.';

  @override
  String get recoverySaveFailed =>
      'Hindi na-save ang recovery code. I-tap ang Subukan muli.';

  @override
  String get recoveryReminderFailed =>
      'Hindi naitakda ang paalala. I-tap ang Subukan muli.';

  @override
  String get recoveryContinue => 'Magpatuloy';

  @override
  String get recoveryRetry => 'Subukan muli';

  @override
  String get recoveryRemindLater => 'Ipaalala sa akin mamaya';

  @override
  String get pleaseWait => 'Maghintay…';

  @override
  String get auditLoggedIn => 'Naka-sign in';

  @override
  String get auditWrongPin => 'Maling PIN';

  @override
  String get auditAccountLocked => 'Naka-lock ang account';

  @override
  String get auditRecoveryCodeGenerated => 'Gumawa ng bagong recovery code';

  @override
  String get auditRecoveryCodeSaved => 'Na-save ang recovery code';

  @override
  String get auditRecoveryCodeUsed => 'Ginamit ang recovery code';

  @override
  String get auditRecoveryFailed => 'Nabigo ang pagtatangkang mag-recover';

  @override
  String get auditRecoveryReminderPostponed =>
      'Ipinagpaliban ang paalala sa recovery code';

  @override
  String get auditPinChanged => 'Pinalitan ang PIN';

  @override
  String get auditPinReset => 'Ni-reset ang PIN';

  @override
  String get auditAdminApprovalCompleted =>
      'Nakumpleto ang pag-apruba ng admin';

  @override
  String get auditAdminApprovalFailed => 'Nabigo ang pag-apruba ng admin';

  @override
  String get auditPinConfirmationFailed => 'Nabigo ang pagkumpirma ng PIN';

  @override
  String get auditProductAdded => 'Nagdagdag ng produkto';

  @override
  String get auditProductEdited => 'In-edit ang produkto';

  @override
  String get auditProductDeleted => 'Binura ang produkto';

  @override
  String get auditProductArchived => 'In-archive ang produkto';

  @override
  String get auditPriceOrCostChanged => 'Binago ang presyo o puhunan';

  @override
  String get auditPriceChanged => 'Binago ang presyo';

  @override
  String get auditStockAdded => 'Nagdagdag ng stock';

  @override
  String get auditStockAdditionUndone => 'Inalis ang idinagdag na stock';

  @override
  String get auditStockAdjusted => 'Inayos ang stock';

  @override
  String get auditSaleCompleted => 'Nakumpleto ang benta';

  @override
  String get auditSaleVoided => 'Kinansela ang benta';

  @override
  String get auditSaleRefunded => 'Ni-refund ang benta';

  @override
  String get auditDiscountApplied => 'Nagbigay ng diskuwento';

  @override
  String get auditItemDiscountApplied => 'Nagbigay ng diskuwento sa item';

  @override
  String get auditCashierItemDiscountLimitChanged =>
      'Binago ang limitasyon ng diskuwento ng cashier';

  @override
  String get auditReceiptReprinted => 'Muling nag-print ng resibo';

  @override
  String get auditExcelImported => 'Nag-import ng Excel file';

  @override
  String get auditExcelExported => 'Nag-export ng Excel file';

  @override
  String get auditBackupCreated => 'Gumawa ng backup';

  @override
  String get auditBackupRestored => 'Ibinalik ang backup';

  @override
  String get auditShopInfoChanged => 'Binago ang impormasyon ng tindahan';

  @override
  String get auditReceiptSettingsChanged => 'Binago ang mga setting ng resibo';

  @override
  String get auditSecuritySettingsChanged =>
      'Binago ang mga setting ng seguridad';

  @override
  String get auditUserAdded => 'Nagdagdag ng user';

  @override
  String get auditUserEdited => 'In-edit ang user';

  @override
  String get auditUserDeactivated => 'Na-deactivate ang user';

  @override
  String get auditPrinterConnected => 'Ikinonekta ang printer';

  @override
  String get auditActivityRecorded => 'Naitala ang aktibidad';

  @override
  String get auditCategoryFailedAttempts => 'Mga bigong pagtatangka';

  @override
  String get auditCategoryAccount => 'Account';

  @override
  String get auditCategoryInventory => 'Imbentaryo';

  @override
  String get auditCategorySales => 'Benta';

  @override
  String get auditCategoryData => 'Data';

  @override
  String get auditCategorySettings => 'Mga setting';

  @override
  String get auditCategoryOther => 'Iba pa';

  @override
  String get auditTitle => 'Audit log';

  @override
  String get auditLoadFailed => 'Hindi ma-load ang aktibidad. Subukan muli.';

  @override
  String get auditNoResults => 'Walang resulta para sa mga filter na ito.';

  @override
  String get auditNoActivity => 'Wala pang aktibidad.';

  @override
  String get auditLoadingEntries => 'Naglo-load ng mga entry';

  @override
  String get auditLoadMore => 'Mag-load pa';

  @override
  String get auditChooseDateRange => 'Pumili ng saklaw ng petsa';

  @override
  String get auditAnyDate => 'Anumang petsa';

  @override
  String get auditChooseDate => 'Pumili ng petsa o saklaw';

  @override
  String get auditCustomRange => 'Sariling saklaw';

  @override
  String get auditChooseUser => 'Pumili ng user';

  @override
  String get auditAllUsers => 'Lahat ng user';

  @override
  String get auditChooseAction => 'Pumili ng aksyon';

  @override
  String get auditAllActions => 'Lahat ng aksyon';

  @override
  String get auditCouldNotLoadFilter => 'Hindi ma-load ang filter na ito.';

  @override
  String get auditUser => 'User';

  @override
  String get auditDateAndTime => 'Petsa at oras';

  @override
  String get auditTarget => 'Target';

  @override
  String get auditDetails => 'Mga detalye';

  @override
  String get auditBeforeAfter => 'Bago → pagkatapos';

  @override
  String get auditDeviceVersion => 'Device / bersyon ng app';

  @override
  String get auditNotRecorded => 'Hindi naitala sa entry na ito ng audit.';

  @override
  String get auditSearchActivity => 'Maghanap ng aktibidad';

  @override
  String auditEntryCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entry',
      one: '1 entry',
    );
    return '$_temp0';
  }

  @override
  String get auditClearFilters => 'I-clear ang mga filter';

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
  String get auditSystem => 'Systema';

  @override
  String get pinClear => 'I-clear';

  @override
  String get pinBackspace => 'Burahin ang huling digit';

  @override
  String get pinLabel => 'PIN';

  @override
  String pinDigitsEntered(int count) {
    return '$count sa 4 na digit ng PIN ang naipasok';
  }

  @override
  String get loginSelectUser => 'Pumili ng user';

  @override
  String get loginOwner => 'May-ari';

  @override
  String get loginCashier => 'Cashier';

  @override
  String get loginAccount => 'Account';

  @override
  String get loginWhoSigningIn => 'Sino ang magsa-sign in?';

  @override
  String get loginEnterFourDigitPin => 'Ilagay ang 4-digit na PIN';

  @override
  String get loginNoActiveUsers =>
      'Walang aktibong user. Hilingin sa may-ari na tingnan ang iyong account.';

  @override
  String get loginCouldNotLoadUsers => 'Hindi ma-load ang mga user.';

  @override
  String get loginFourDigitPin => '4-digit na PIN';

  @override
  String get loginChangePin => 'Palitan ang iyong PIN';

  @override
  String loginPinResetBy(String name, String datePart) {
    return 'Ni-reset ni $name ang iyong PIN$datePart.';
  }

  @override
  String loginDatePart(String date) {
    return ' noong $date';
  }

  @override
  String get loginSetPersonalPin =>
      'Gumawa ng personal na PIN bago gamitin ang rehistro.';

  @override
  String get pinStrengthHint =>
      'Gumamit ng 4 na digit. Iwasan ang 1234 at magkakaparehong digit.';

  @override
  String get pinNew => 'Bagong PIN';

  @override
  String get pinConfirmNew => 'Kumpirmahin ang bagong PIN';

  @override
  String get pinForgot => 'Nakalimutan ang PIN?';

  @override
  String get pinChooseStrong =>
      'Pumili ng 4 na digit maliban sa 1234 o magkakaparehong digit.';

  @override
  String get pinMismatch =>
      'Hindi magkapareho ang mga PIN. Ilagay muli ang bagong PIN.';

  @override
  String get pinCouldNotUpdate => 'Hindi na-update ang PIN. Subukan muli.';

  @override
  String get pinIncorrect => 'Mali ang PIN. Subukan muli.';

  @override
  String get pinDatabaseFailed => 'Hindi ma-access ang database. Subukan muli.';

  @override
  String get loginButton => 'Mag-sign in';

  @override
  String get pinSave => 'I-save ang PIN';

  @override
  String get loginLogout => 'Mag-sign out';

  @override
  String pinLockout(String time) {
    return 'Subukan muli sa loob ng $time.';
  }

  @override
  String get forgotTitle => 'Nakalimutan ang PIN?';

  @override
  String get forgotNoUsers => 'Walang aktibong user.';

  @override
  String get forgotBackToSignIn => 'Bumalik sa pag-sign in';

  @override
  String get forgotCouldNotCheckAccount => 'Hindi masuri ang account na ito.';

  @override
  String get forgotAskOwner => 'Hilingin sa may-ari na i-reset ang iyong PIN';

  @override
  String get forgotTemporaryPin =>
      'Maaaring magbigay ang may-ari ng pansamantalang PIN na mag-e-expire pagkalipas ng 24 oras.';

  @override
  String get forgotUseRecoveryCode => 'Gamitin ang recovery code';

  @override
  String get forgotRecoveryCode => 'Recovery code';

  @override
  String get forgotResetPin => 'I-reset ang PIN';

  @override
  String get forgotCouldNotRecover =>
      'Hindi ma-recover ang account na ito. Subukan muli.';

  @override
  String get forgotPinMismatch => 'Hindi magkapareho ang mga PIN.';

  @override
  String get forgotCouldNotLoadUsers => 'Hindi ma-load ang mga user.';

  @override
  String get changePinCurrent => 'Kasalukuyang PIN';

  @override
  String get pinChangeTitle => 'Palitan ang PIN';

  @override
  String pinDigitsEnteredTotal(int count, int total) {
    return '$count sa $total na digit ng PIN ang naipasok';
  }

  @override
  String get changePinEnterCurrent => 'Ilagay ang kasalukuyang PIN.';

  @override
  String get changePinChooseNew =>
      'Pumili ng 4 na digit maliban sa 1234 o magkakaparehong digit.';

  @override
  String get changePinDifferent =>
      'Pumili ng PIN na iba sa kasalukuyan mong PIN.';

  @override
  String get changePinEnterAgain => 'Ilagay muli ang bagong PIN.';

  @override
  String get changePinEnterFourDigits => 'Maglagay ng 4 na digit.';

  @override
  String get changePinSuccess => 'Napaltan ang PIN.';

  @override
  String get changePinFailed => 'Hindi napalitan ang PIN. Subukan muli.';

  @override
  String get changePinIncorrectCurrent =>
      'Mali ang kasalukuyang PIN. Subukan muli.';

  @override
  String get shopInfoDiscardTitle => 'Itapon ang mga pagbabago?';

  @override
  String get shopInfoDiscardMessage =>
      'Mawawala ang mga hindi na-save na pagbabago.';

  @override
  String get shopInfoKeepEditing => 'Magpatuloy sa pag-edit';

  @override
  String get shopInfoDiscard => 'Itapon ang mga pagbabago';

  @override
  String get shopInfoBack => 'Bumalik';

  @override
  String get shopInfoName => 'Pangalan ng tindahan';

  @override
  String get shopInfoEnterName => 'Ilagay ang pangalan ng tindahan';

  @override
  String get shopInfoNameHelper => 'Makikita sa header ng app at mga resibo.';

  @override
  String get shopInfoAddress => 'Address';

  @override
  String get shopInfoEnterAddress => 'Ilagay ang address ng tindahan';

  @override
  String get shopInfoAddressHelper =>
      'Ipiprint sa ilalim ng pangalan ng tindahan.';

  @override
  String get shopInfoPhone => 'Telepono';

  @override
  String get shopInfoEnterPhone => 'Ilagay ang numero ng telepono';

  @override
  String get shopInfoPhoneHelper => 'Opsyonal na contact number sa mga resibo.';

  @override
  String get shopInfoTinPermit => 'Text para sa TIN / permit';

  @override
  String get shopInfoEnterTinPermit => 'Ilagay ang TIN o detalye ng permit';

  @override
  String get shopInfoTinPermitHelper =>
      'Opsyonal na text na ipiprint sa mga resibo.';

  @override
  String get shopInfoCouldNotSave =>
      'Hindi ma-save ang impormasyon ng tindahan.';

  @override
  String get saving => 'Sine-save…';

  @override
  String get receiptPaperPrinting => 'Papel at pag-print';

  @override
  String get receiptPaperWidth => 'Lapad ng papel';

  @override
  String get receiptCopies => 'Bilang ng kopya';

  @override
  String get receiptTextSection => 'Text sa resibo';

  @override
  String get receiptFooterText => 'Text sa ibaba ng resibo';

  @override
  String get receiptFooterExample => 'Salamat po! Balik po kayo!';

  @override
  String get receiptFooterTip => 'Tip: magdagdag ng pasasalamat';

  @override
  String get receiptReturnPolicy => 'Patakaran sa pagsasauli o pagpapalit';

  @override
  String get receiptReturnExample =>
      'Halimbawa: Hindi maaaring magsauli nang walang resibo sa loob ng 7 araw';

  @override
  String get receiptShowSection => 'Ipakita sa resibo';

  @override
  String get receiptCashierName => 'Pangalan ng cashier';

  @override
  String get receiptCustomerName => 'Pangalan ng customer';

  @override
  String get receiptNumberBarcode => 'Barcode ng numero ng resibo';

  @override
  String get receiptShowDisclaimer => 'Ipakita ang paalala';

  @override
  String get receiptTryIt => 'Subukan';

  @override
  String get receiptPreviewButton => 'Silipin ang resibo';

  @override
  String get receiptPrinting => 'Nagpi-print…';

  @override
  String get receiptPrintTest => 'Mag-print ng test resibo';

  @override
  String get receiptTestSent => 'Naipadala ang test resibo.';

  @override
  String get receiptTestFailed =>
      'Hindi na-print ang test resibo. Subukan muli.';

  @override
  String get receiptCouldNotSaveSettings =>
      'Hindi ma-save ang mga setting ng resibo.';

  @override
  String get receiptCouldNotLoadSettings =>
      'Hindi ma-load ang mga setting ng resibo.';

  @override
  String get receiptCashierTitle => 'Cashier';

  @override
  String get receiptCustomerTitle => 'Customer';

  @override
  String get receiptBarcodeTitle => 'Barcode';

  @override
  String get receiptOfficialDisclaimerTitle => 'Hindi opisyal na resibo';

  @override
  String get usersDescription => 'Mga cashier account sa device na ito.';

  @override
  String usersAdminAccountCount(int count, int active) {
    return 'May $count admin account ($active aktibo). Pinanatili ang mga account; hindi maaaring magdagdag ng admin.';
  }

  @override
  String get usersLoadFailed => 'Hindi ma-load ang mga account.';

  @override
  String get usersEmpty => 'Wala pang user account.';

  @override
  String get usersAddCashier => 'Magdagdag ng cashier';

  @override
  String get usersTemporaryPin => 'Pansamantalang PIN';

  @override
  String get usersEnterTemporaryPin =>
      'Maglagay ng 4 na digit na PIN. Mag-e-expire ito pagkalipas ng 24 oras.';

  @override
  String get usersCashierName => 'Pangalan ng cashier';

  @override
  String get usersCreateAccount => 'Gumawa ng account';

  @override
  String get usersConfirmPinReset => 'Kumpirmahin ang pag-reset ng PIN';

  @override
  String usersResetPinDescription(String name) {
    return 'Ilagay ang sarili mong admin PIN para i-reset ang PIN ni $name.';
  }

  @override
  String usersTemporaryPinMessage(String name) {
    return 'Dapat palitan ni $name ang PIN na ito pagkatapos mag-sign in. Mag-e-expire ito pagkalipas ng 24 oras at isang beses lang ipapakita.';
  }

  @override
  String get usersCopy => 'Kopyahin';

  @override
  String get usersShare => 'Ibahagi';

  @override
  String usersTemporaryPinShareSubject(String name) {
    return 'Pansamantalang PIN para kay $name';
  }

  @override
  String usersTemporaryPinShareText(String pin) {
    return 'Pansamantalang POS PIN: $pin. Palitan ito pagkatapos mag-sign in.';
  }

  @override
  String usersDeactivateQuestion(String name) {
    return 'I-deactivate si $name?';
  }

  @override
  String get usersDeactivateDescription =>
      'Hindi na makakapag-sign in ang cashier na ito. Mananatili sa records ang mga naunang benta.';

  @override
  String get usersDeactivate => 'I-deactivate';

  @override
  String get usersEditCashierName => 'I-edit ang pangalan ng cashier';

  @override
  String usersManageAccount(String name) {
    return 'Pamahalaan si $name';
  }

  @override
  String get usersResetPin => 'I-reset ang PIN';

  @override
  String get usersEditName => 'I-edit ang pangalan';

  @override
  String get usersCouldNotSave => 'Hindi ma-save ang user account.';

  @override
  String get usersActive => 'Aktibo';

  @override
  String get usersDeactivated => 'Na-deactivate';

  @override
  String get usersMustChangePin => 'Kailangang palitan ang PIN';

  @override
  String get securityRecoveryConfirm =>
      'Kumpirmahin ang pagpapalit ng recovery code';

  @override
  String get securityRecoveryConfirmDescription =>
      'Ilagay ang kasalukuyang admin PIN. Hindi na gagana ang dating recovery code.';

  @override
  String get securityCouldNotGenerateCode => 'Hindi makagawa ng recovery code.';

  @override
  String get securityCouldNotSave =>
      'Hindi ma-save ang mga setting ng seguridad.';

  @override
  String get securityTitle => 'Seguridad';

  @override
  String get securityAutoLock => 'Awtomatikong lock';

  @override
  String get securityAutoLockDescription =>
      'Ila-lock pagkatapos ng napiling tagal na walang galaw sa app. Mananatiling bukas ang screen at cart kung lilipat ng app nang wala pang dalawang minuto.';

  @override
  String get securityLockAfterIdle => 'I-lock kapag walang galaw';

  @override
  String get securityCouldNotLoadAutoLock =>
      'Hindi ma-load ang setting ng auto-lock.';

  @override
  String get securityOff => 'Naka-off';

  @override
  String securityMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minuto',
      one: '1 minuto',
    );
    return '$_temp0';
  }

  @override
  String get securityAdminRecovery => 'Recovery ng admin';

  @override
  String get securityCouldNotCheckRecovery =>
      'Hindi masuri ang status ng recovery code.';

  @override
  String get securityRecoverySaved => 'Na-save ang recovery code';

  @override
  String get securityRecoverySavePrompt =>
      'Mag-save ng recovery code para maibalik ang access ng admin.';

  @override
  String get securityGenerateNewCode => 'Gumawa ng bagong code';

  @override
  String get securityOpenAuditLog => 'Buksan ang audit log';

  @override
  String countUnits(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count yunit',
      one: '1 yunit',
    );
    return '$_temp0';
  }

  @override
  String get salesNetSales => 'Netong benta';

  @override
  String salesTransactionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count transaksiyon',
      one: '1 transaksiyon',
    );
    return '$_temp0';
  }

  @override
  String get salesEstimatedProfit => 'Tinatayang tubo';

  @override
  String get salesMargin => 'Margin';

  @override
  String get salesExpenses => 'Mga gastos';

  @override
  String get salesNetAfterExpenses => 'Netong halaga matapos ang gastos';

  @override
  String get salesCouldNotLoadExpenses => 'Hindi ma-load ang mga gastos.';

  @override
  String salesItemsWithoutCost(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count item na walang halaga ng gastos',
      one: '1 item na walang halaga ng gastos',
    );
    return '$_temp0';
  }

  @override
  String get salesFixInInventory => 'Ayusin sa Imbentaryo';

  @override
  String salesReceiptNumber(int id) {
    return 'Resibo #$id';
  }

  @override
  String get salesPaidStatus => 'Bayad na';

  @override
  String salesEstimatedProfitAmount(String amount) {
    return 'Tinatayang tubo $amount';
  }

  @override
  String get salesTrend => 'Takbo ng benta';

  @override
  String get salesChartMetric => 'Sukatan ng chart';

  @override
  String get salesMetricSales => 'Benta';

  @override
  String get salesMetricProfit => 'Tubo';

  @override
  String get salesMetricExpenses => 'Mga gastos';

  @override
  String get salesReceiptNumberSearchLabel => 'Maghanap ng numero ng resibo';

  @override
  String get salesReceiptNumberSearchHint => 'Numero ng resibo';

  @override
  String get salesTransactionsHeading => 'Mga transaksiyon';

  @override
  String get salesNoReceiptsMatch =>
      'Walang resibong tugma sa paghahanap na ito.';

  @override
  String get salesNoItemsMatch => 'Walang item na tugma sa paghahanap na ito.';

  @override
  String get salesChangePeriod => 'Palitan ang panahon';

  @override
  String get salesClearSearch => 'I-clear ang paghahanap';

  @override
  String get salesTopFive => '5 nangungunang mabenta';

  @override
  String get salesSearchByNameOrBarcode =>
      'Maghanap ayon sa pangalan o barcode';

  @override
  String get salesProductNameOrBarcode => 'Pangalan ng produkto o barcode';

  @override
  String get salesHighestSales => 'Pinakamataas na benta';

  @override
  String get salesHighestProfit => 'Pinakamataas na tubo';

  @override
  String salesBarcodeValue(String barcode) {
    return 'Barcode $barcode';
  }

  @override
  String get salesItemSales => 'Benta';

  @override
  String get salesItemTransactions => 'Mga transaksiyon ng item';

  @override
  String get saleCouldNotLoad => 'Hindi ma-load ang transaksiyon.';

  @override
  String get saleRetry => 'Subukang muli';

  @override
  String get saleAdminEstimate => 'Tantiya ng admin';

  @override
  String get saleCost => 'Gastos';

  @override
  String get saleProfit => 'Tubo';

  @override
  String get saleMargin => 'Margin';

  @override
  String get saleShareReceipt => 'Ibahagi ang resibo';

  @override
  String get saleVoid => 'I-void ang benta';

  @override
  String get saleRefund => 'I-refund ang benta';

  @override
  String saleReverseTitle(String action, int id) {
    return '$action ang resibo #$id';
  }

  @override
  String saleReverseDescription(String amount, String count) {
    return 'Ibabalik sa customer ang $amount at ibabalik sa stock ang $count.';
  }

  @override
  String get saleReverseFailed => 'Hindi naibalik ang benta. Subukang muli.';

  @override
  String get salePrintJobSent => 'Naipadala ang pag-print.';

  @override
  String get saleCouldNotReprint => 'Hindi ma-print muli ang resibo.';

  @override
  String get saleCouldNotShare => 'Hindi maibahagi ang resibo.';

  @override
  String get saleUnknownError => 'Nagkaroon ng problema. Subukang muli.';

  @override
  String get saleVoidComplete => 'Na-void ang benta at naibalik ang stock.';

  @override
  String get saleRefundComplete => 'Na-refund ang benta at naibalik ang stock.';

  @override
  String get saleVoided => 'Na-void';

  @override
  String get saleRefunded => 'Na-refund';

  @override
  String get saleVoidAction => 'I-void';

  @override
  String get saleRefundAction => 'I-refund';

  @override
  String get saleRetryReprint => 'Subukang i-print muli';

  @override
  String get saleReprint => 'I-print muli';

  @override
  String get saleConnectPrinter => 'Ikonekta ang printer';

  @override
  String salesItemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count item',
      one: '1 item',
    );
    return '$_temp0';
  }

  @override
  String salesUnitCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count yunit',
      one: '1 yunit',
    );
    return '$_temp0';
  }

  @override
  String get inventoryCategories => 'Mga kategorya';

  @override
  String inventoryProductCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count produkto',
      one: '1 produkto',
    );
    return '$_temp0';
  }

  @override
  String get inventoryActiveCategories => 'Mga aktibong kategorya';

  @override
  String get inventoryNoActiveCategories => 'Walang aktibong kategorya.';

  @override
  String get inventoryAddCategory => 'Magdagdag ng kategorya';

  @override
  String get inventoryCategoryName => 'Pangalan ng kategorya';

  @override
  String get inventoryCategoryNameLabel => 'Pangalan';

  @override
  String get inventoryHiddenCategory => 'Nakatago';

  @override
  String get inventoryRenameCategory => 'Palitan ang pangalan ng kategorya';

  @override
  String get inventoryDeleteCategory => 'Burahin ang kategorya';

  @override
  String get inventoryMoveCategoryUp => 'Itaas';

  @override
  String get inventoryMoveCategoryDown => 'Ibaba';

  @override
  String get inventoryArchiveCategoryQuestion => 'I-archive ang kategorya?';

  @override
  String get inventoryArchive => 'I-archive';

  @override
  String get inventoryCategoryMigrationReport =>
      'Ulat sa paglilipat ng kategorya';

  @override
  String inventoryCategoryMappingCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count kasalukuyang pagtutugma ng kategorya',
      one: '1 kasalukuyang pagtutugma ng kategorya',
    );
    return '$_temp0';
  }

  @override
  String get inventoryCategoryLoadFailed =>
      'Hindi ma-load ang mga kategorya. Subukang muli.';

  @override
  String get inventoryMigrationLoadFailed =>
      'Hindi ma-load ang ulat sa paglilipat.';

  @override
  String get inventoryCategoryAddFailed => 'Hindi maidaragdag ang kategorya.';

  @override
  String get inventoryCategoryMigrationEmpty =>
      'Walang lumang pangalan ng kategoryang kailangang ilipat.';

  @override
  String get inventoryProductDetails => 'Detalye ng produkto';

  @override
  String get inventoryProductUnavailable =>
      'Hindi available ang produktong ito.';

  @override
  String get inventoryPricing => 'Pagpepresyo';

  @override
  String get inventorySellingPrice => 'Presyo ng benta';

  @override
  String get inventoryCostPrice => 'Halaga ng gastos';

  @override
  String get inventoryStock => 'Stock';

  @override
  String get inventoryOnHand => 'Kasalukuyang dami';

  @override
  String get inventoryLowStockAlertAt => 'Babala kapag umabot sa';

  @override
  String get inventoryDetails => 'Mga detalye';

  @override
  String get inventoryNoBarcode => 'Walang barcode';

  @override
  String get inventoryEditProduct => 'I-edit ang produkto';

  @override
  String get inventoryAddStock => '+ Stock';

  @override
  String get inventoryDeleteOrArchiveProduct =>
      'Burahin o i-archive ang produkto';

  @override
  String inventoryArchiveProductTitle(String name) {
    return 'I-archive ang $name?';
  }

  @override
  String inventoryDeleteProductTitle(String name) {
    return 'Burahin ang $name?';
  }

  @override
  String get inventoryArchiveProductMessage =>
      'May nakaraang benta ang produktong ito. Pinananatili ng pag-archive ang kasaysayan ng resibo.';

  @override
  String get inventoryDeleteProductMessage =>
      'Aalisin nito ang produkto sa imbentaryo. Mananatili ang kasaysayan ng stock.';

  @override
  String inventoryProductAction(String action) {
    return '$action ang produkto';
  }

  @override
  String get inventoryLoadingProduct => 'Nilo-load ang produkto';

  @override
  String get inventoryCouldNotLoadProduct => 'Hindi ma-load ang produkto.';

  @override
  String get inventoryOutOfStock => 'Ubos na ang stock';

  @override
  String inventoryInStock(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count may stock',
      one: '1 may stock',
    );
    return '$_temp0';
  }

  @override
  String get inventoryLowStatus => 'Kaunti na';

  @override
  String get inventorySelectCategoryTitle => 'Pumili ng kategorya';

  @override
  String get inventoryAddNewCategory => '+ Magdagdag ng kategorya';

  @override
  String get inventoryCategoryHidden => 'Nakatago';

  @override
  String get inventoryConfirmLargeRestock =>
      'Kumpirmahin ang malaking dagdag-stock';

  @override
  String get inventoryConfirmRestock => 'Kumpirmahin ang dagdag-stock';

  @override
  String inventoryNowStock(int count) {
    return 'Ngayon: $count';
  }

  @override
  String get inventoryDecreaseQuantity => 'Bawasan ang dami';

  @override
  String get inventoryIncreaseQuantity => 'Dagdagan ang dami';

  @override
  String get inventoryQuantity => 'Dami';

  @override
  String get inventoryAddNote => 'Magdagdag ng tala';

  @override
  String get inventoryNote => 'Tala';

  @override
  String get inventorySupplierReceiptHint => 'Supplier o resibo ng delivery';

  @override
  String get inventoryUpdateCostPrice => 'I-update ang halaga ng gastos';

  @override
  String get inventoryNewCostPrice => 'Bagong halaga ng gastos';

  @override
  String inventoryAddStockAmount(int count) {
    return 'Magdagdag ng $count stock';
  }

  @override
  String inventoryNoBarcodeProduct(String barcode) {
    return 'Walang aktibong produktong gumagamit ng barcode na $barcode.';
  }

  @override
  String get inventoryReceiveStock => 'Tanggapin ang stock';

  @override
  String get inventoryStockHistory => 'Kasaysayan ng stock';

  @override
  String get inventoryCameraUnavailable =>
      'Hindi magamit ang camera. Ilagay ang barcode nang mano-mano.';

  @override
  String get inventoryCancel => 'Kanselahin';

  @override
  String get inventoryImportTitle => 'Mag-import ng Excel';

  @override
  String inventoryImportRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hilera ng produkto',
      one: '1 hilera ng produkto',
    );
    return 'Na-import ang $_temp0.';
  }

  @override
  String inventoryRequiredColumns(String columns) {
    return 'Mga kailangang column: $columns';
  }

  @override
  String get inventoryChooseExcelFile => 'Pumili ng Excel file';

  @override
  String get inventoryLoadingCategoriesForImport =>
      'Nilo-load ang mga kategorya bago mag-import…';

  @override
  String get inventoryEmptyWorksheet =>
      'Walang hilera ng produkto sa worksheet na ito.';

  @override
  String get inventoryUnknownCategories => 'Mga hindi kilalang kategorya';

  @override
  String get inventoryChooseCategoryImportAction =>
      'Piliin kung paano i-import ang mga pangalan ng kategoryang ito.';

  @override
  String get inventoryCreateCategories => 'Gumawa ng mga bagong kategorya';

  @override
  String get inventoryPutInOthers => 'Ilagay sa Iba pa';

  @override
  String get inventoryReviewImport => 'Suriin ang pag-import';

  @override
  String get inventoryConfirmImport => 'Kumpirmahin ang pag-import';

  @override
  String get inventoryConfirmAndImport => 'Kumpirmahin at i-import';

  @override
  String get inventoryBackToReview => 'Bumalik sa pagsusuri';

  @override
  String inventoryImportErrorRow(int row) {
    return 'Hilera $row · Error';
  }

  @override
  String inventoryImportProductRow(int row, String name) {
    return 'Hilera $row · $name';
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
    return '$count may stock · Antas ng babala sa kaunting stock: $level';
  }

  @override
  String get inventoryImportAdd => 'Idagdag';

  @override
  String get inventoryImportUpdate => 'I-update';

  @override
  String get inventoryDiscardUnsavedTitle =>
      'Itapon ang mga hindi na-save na pagbabago?';

  @override
  String get inventorySearchCategories => 'Maghanap ng kategorya';

  @override
  String get inventoryNoMatchingCategories => 'Walang tugmang kategorya.';

  @override
  String get inventoryManageCategoriesAdmin =>
      'Pamahalaan ang mga kategoryang ginagamit ng mga produkto.';

  @override
  String get inventoryBrowseCategoriesCashier =>
      'Maaaring tingnan at salain ang mga kategorya ng produkto.';

  @override
  String get inventoryNoCategories =>
      'Wala pang kategorya. Magdagdag para maisaayos ang mga produkto.';

  @override
  String inventoryHiddenCategoriesCount(int count) {
    return 'Mga nakatagong kategorya ($count)';
  }

  @override
  String get inventoryHideCategory => 'Itago ang kategorya';

  @override
  String get inventoryShowCategory => 'Ipakita ang kategorya';

  @override
  String inventoryArchiveCategoryDescription(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Mananatili sa imbentaryo ang $count produkto',
      one: 'Mananatili sa imbentaryo ang 1 produkto',
    );
    return 'Itatago nito ang $name sa mga pagpipilian. $_temp0 sa kasalukuyang kategorya nito.';
  }

  @override
  String inventoryMappedToProducts(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count produkto',
      one: '1 produkto',
    );
    return 'Itinapat sa $name · $_temp0';
  }

  @override
  String get inventoryRenameCategoryDialog =>
      'Palitan ang pangalan ng kategorya';

  @override
  String get inventoryAdd => 'Idagdag';

  @override
  String get inventoryDelete => 'Burahin';

  @override
  String inventoryStockAddedMessage(int quantity, String name, int stock) {
    return 'Nagdagdag ng $quantity sa $name (ngayon ay $stock)';
  }

  @override
  String get inventoryUndo => 'I-undo';

  @override
  String inventoryStockUndoMessage(String name, int stock) {
    return 'Na-undo ang dagdag-stock para sa $name (ngayon ay $stock)';
  }

  @override
  String get inventoryStockAmountPrompt =>
      'Pumili o maglagay ng dami para magpatuloy.';

  @override
  String get inventoryMaxStockQuantity =>
      'Maglagay ng hindi hihigit sa 100,000 yunit.';

  @override
  String get inventoryStockLimitReached =>
      'Hindi lalampas sa 100,000 yunit ang stock.';

  @override
  String get inventoryStockQuantityRange =>
      'Maglagay ng daming mula 1 hanggang 100,000.';

  @override
  String inventoryConfirmRestockName(int count, String name) {
    return 'Magdagdag ng $count yunit sa $name?';
  }

  @override
  String get inventoryStockAddedInSession => 'Natanggap sa session na ito';

  @override
  String get inventoryScanToReceive =>
      'I-scan ang barcode ng produkto para magdagdag ng stock.';

  @override
  String get inventoryProductFoundEnterQuantity =>
      'Nakita ang produkto. Ilagay ang dami.';

  @override
  String inventoryReceivedCount(int quantity, int stock) {
    return '+$quantity · $stock kasalukuyang stock';
  }

  @override
  String get inventoryCameraError =>
      'Hindi ma-start ang camera. Tingnan ang access nito at subukang muli.';

  @override
  String get inventoryImportLimit => 'Dapat 10 MB o mas maliit ang Excel file.';

  @override
  String get inventoryImportReadFailed => 'Hindi mabasa ang Excel workbook.';

  @override
  String get inventoryImportInstructions =>
      'Gamitin ang unang worksheet ng .xlsx file. Ilagay ang presyo sa piso, hal. 123.50. I-format bilang text ang barcode para mapanatili ang mga zero sa unahan. Ina-update ng magkatugmang barcode ang kasalukuyang produkto.';

  @override
  String inventoryImportRowSummary(int valid, int warnings, int errors) {
    return '$valid wastong hilera · $warnings babala sa kategorya · $errors error na hilera';
  }

  @override
  String get inventoryNewCategoriesCreated => 'Gagawa ng mga bagong kategorya.';

  @override
  String get inventoryProductsUseOthers =>
      'Gagamitin ng mga produkto ang Iba pa.';

  @override
  String inventoryImportProductSummary(int count, int invalid) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Idadagdag o ia-update ang $count produkto',
      one: 'Idadagdag o ia-update ang 1 produkto',
    );
    return '$_temp0. Lalaktawan ang $invalid invalid na hilera.';
  }

  @override
  String get inventoryImportUnknownCategoriesFollowChoice =>
      'Susunod ang mga hindi kilalang kategorya sa pinili mo sa itaas.';

  @override
  String get inventoryImportChooseFile => 'Pumili ng file';

  @override
  String get inventoryImportReviewRows => 'Suriin ang mga hilera';

  @override
  String get inventoryImportConfirmStep => 'Kumpirmahin ang pag-import';

  @override
  String get inventoryInvalidCostPrice =>
      'Maglagay ng wastong halaga ng gastos.';

  @override
  String get inventoryRestockCostDiffers =>
      'Iba ang bagong halaga ng gastos sa kasalukuyan.';

  @override
  String get inventoryAddProductTitle => 'Magdagdag ng produkto';

  @override
  String get inventoryEditProductTitle => 'I-edit ang produkto';

  @override
  String get inventoryProductDiscardMessage =>
      'Mawawala ang mga pagbabago sa produkto kapag umalis ka sa pahinang ito.';

  @override
  String get inventoryDiscardChanges => 'Itapon ang mga pagbabago';

  @override
  String get inventoryKeepEditing => 'Magpatuloy sa pag-edit';

  @override
  String get inventoryLoadingCategories => 'Nilo-load ang mga kategorya…';

  @override
  String get inventorySelectCategoryPrompt => 'Pumili ng kategorya';

  @override
  String get inventorySaveChanges => 'I-save ang mga pagbabago';

  @override
  String get inventorySaveProduct => 'I-save ang produkto';

  @override
  String inventoryImportStep(int step, int total, String label) {
    return 'Hakbang $step sa $total · $label';
  }

  @override
  String get inventoryImportRowHasErrors => 'May error ang hilera na ito.';

  @override
  String get inventoryLoadingStockHistory =>
      'Nilo-load ang kasaysayan ng stock';

  @override
  String get inventoryStockHistoryLoadFailed =>
      'Hindi ma-load ang kasaysayan ng stock.';

  @override
  String get inventoryNoStockChanges => 'Wala pang pagbabago sa stock.';

  @override
  String get inventoryShowRecentStockChanges =>
      'Ipakita ang mga kamakailang pagbabago';

  @override
  String inventoryViewAllStockChanges(int count) {
    return 'Tingnan ang lahat ng $count pagbabago';
  }

  @override
  String inventoryStockQuantity(String quantity, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'yunit',
      one: 'yunit',
    );
    return '$quantity $_temp0';
  }

  @override
  String inventoryStockBeforeAfter(int before, int after) {
    return 'Bago $before · Pagkatapos $after';
  }

  @override
  String get inventoryReasonDamaged => 'Nasira';

  @override
  String get inventoryReasonLost => 'Nawala';

  @override
  String get inventoryReasonCountCorrection => 'Pagwawasto ng bilang';

  @override
  String get inventoryReasonOther => 'Iba pa';

  @override
  String get inventoryReasonRestock => 'Dagdag-stock';

  @override
  String get inventoryReasonUndoRestock => 'Binaligtad na dagdag-stock';

  @override
  String get expenseExport => 'I-export sa Excel ang mga gastos';

  @override
  String get expenseTotal => 'Kabuuang gastos';

  @override
  String get expenseLoading => 'Nilo-load ang mga gastos';

  @override
  String get expenseEmpty => 'Walang gastos sa panahong ito.';

  @override
  String get expenseOwnEmpty => 'Wala ka pang naitalang gastos ngayong araw.';

  @override
  String get expenseInventoryNote =>
      'Kasama sa gastos ng benta ang halaga ng biniling paninda kapag naibenta ito.';

  @override
  String get expenseInventoryFormNote =>
      'Kasama sa gastos ng benta ang halaga ng biniling paninda kapag naibenta ito.';

  @override
  String get expenseByCategory => 'Gastos ayon sa kategorya';

  @override
  String get expenseSaveReport => 'I-save ang ulat ng gastos';

  @override
  String get expenseReportSaved => 'Na-save ang ulat ng gastos.';

  @override
  String get expenseExportFailed => 'Hindi ma-export ang mga gastos.';

  @override
  String get expenseConfirm => 'Kumpirmahin ang gastos';

  @override
  String expenseAmountCheck(String amount) {
    return 'Tama ba ang $amount?';
  }

  @override
  String expenseSaved(String amount, String category) {
    return 'Naitala ang gastos na $amount ($category)';
  }

  @override
  String expenseEnteredBy(String name) {
    return 'Itinala ni $name';
  }

  @override
  String expenseReason(String reason) {
    return 'Dahilan: $reason';
  }

  @override
  String get expenseVoid => 'I-void ang gastos';

  @override
  String get expenseUpdated => 'Na-update ang gastos.';

  @override
  String get expenseEdit => 'I-edit ang gastos';

  @override
  String get expenseAmount => 'Halaga';

  @override
  String get expenseChooseCategory => 'Pumili ng kategorya';

  @override
  String get expenseNoteOptional => 'Tala (opsyonal)';

  @override
  String get expenseAddNote => 'Magdagdag ng tala';

  @override
  String get expenseDate => 'Petsa';

  @override
  String get expenseEnterAmount => 'Maglagay ng halaga';

  @override
  String get expenseCheckNote => 'Suriin ang tala';

  @override
  String get expenseAddCategory => 'Magdagdag ng kategorya ng gastos';

  @override
  String get expenseSaveFailed => 'Hindi na-save ang gastos.';

  @override
  String get expenseExportAmount => 'Halaga (PHP)';

  @override
  String get expenseExportEnteredBy => 'Nagtala';

  @override
  String get commonCategory => 'Kategorya';

  @override
  String get commonEdit => 'I-edit';

  @override
  String get commonConfirm => 'Kumpirmahin';

  @override
  String get commonLoading => 'Nilo-load';

  @override
  String get commonChooseOption => 'Pumili ng opsyon';

  @override
  String get pageUnavailable => 'Hindi available ang pahinang ito';

  @override
  String get pageGoHome => 'Pumunta sa Home';

  @override
  String get registerExactCash => 'Sakto';

  @override
  String registerCashShortBy(String amount) {
    return 'Kulang ng $amount';
  }

  @override
  String get registerSaleFailed => 'Hindi na-save ang benta. Subukang muli.';

  @override
  String get receiptLanguage => 'Wika ng resibo';

  @override
  String get expenseExportStatus => 'Katayuan';

  @override
  String get auditExpenseAdded => 'Naitala ang gastos';

  @override
  String get auditExpenseEdited => 'Na-edit ang gastos';

  @override
  String get auditExpenseVoided => 'Na-void ang gastos';

  @override
  String get auditExpenseCategoryAdded => 'Naidagdag ang kategorya ng gastos';

  @override
  String get auditCategoryCreated => 'Naidagdag ang kategorya ng produkto';

  @override
  String get auditStoreTemplateChanged => 'Napalitan ang uri ng tindahan';

  @override
  String get inventoryImportWorkbookEmpty => 'Walang laman ang workbook.';

  @override
  String get inventoryImportTooManyRows =>
      'Hanggang 10,000 hilera ng data ang puwede sa Excel file.';

  @override
  String get inventoryImportMissingColumns =>
      'Dapat lumitaw nang isang beses sa unang hilera ng unang worksheet ang bawat kailangang column.';

  @override
  String inventoryImportUnsupportedCell(String column) {
    return 'Hindi suportado ang laman ng cell sa $column.';
  }

  @override
  String get inventoryImportTooLong =>
      'Masyadong mahaba ang pangalan, barcode, o kategorya.';

  @override
  String get inventoryImportNumberRange =>
      'May numerong lampas sa pinapayagang saklaw.';

  @override
  String get inventoryImportDuplicateBarcode =>
      'May umuulit na barcode sa workbook na ito.';

  @override
  String get receiptLanguageFollowApp => 'Gamitin ang wika ng POS';

  @override
  String get receiptLanguageDescription =>
      'Piliin ang wika para sa mga bagong resibo.';

  @override
  String get auditLanguageChanged => 'Napalitan ang wika';

  @override
  String get auditReceiptLanguageChanged => 'Napalitan ang wika ng resibo';

  @override
  String get appTitle => 'POS';

  @override
  String get pinEnterFour => 'Ilagay ang 4 na digit ng PIN.';

  @override
  String get pinIncorrectAdmin => 'Mali ang PIN ng admin.';

  @override
  String get loginUnlockCurrentUser =>
      'Ilagay ang PIN ng kasalukuyang user para ma-unlock ang register.';

  @override
  String get loginAccountUnavailable => 'Hindi available ang account na ito.';

  @override
  String get loginTemporaryPinExpired =>
      'Nag-expire ang pansamantalang PIN. Magpa-reset nito sa admin.';

  @override
  String get forgotPinRule =>
      'Pumili ng 4 na digit na hindi 1234 o puro magkakapareho.';

  @override
  String expenseChartPercent(String category, int percent) {
    return '$category: $percent porsiyento ng mga gastos';
  }

  @override
  String expenseCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count gastos',
      one: '1 gastos',
    );
    return '$_temp0';
  }

  @override
  String get inventoryExportAllProducts => 'Lahat ng produkto';

  @override
  String salesExportFromTo(String start, String end) {
    return '$start hanggang $end';
  }

  @override
  String settingsReceiptSummary(int width, String copies) {
    return '$width mm · $copies';
  }

  @override
  String get productRequiredFields =>
      'Kailangan ang pangalan, barcode at kategorya.';

  @override
  String productNonnegativeQuantity(String field) {
    return 'Gumamit ng buong bilang na 0 o mas mataas para sa $field.';
  }

  @override
  String productInvalidMoney(String field) {
    return 'Ilagay ang $field sa piso na may hanggang dalawang decimal.';
  }

  @override
  String get productCostField => 'Gastos';

  @override
  String get inventoryExportProducts => 'Mga produkto';

  @override
  String get inventoryExportUnits => 'Mga yunit';

  @override
  String get inventoryExportTotalCost => 'Kabuuang gastos (PHP)';

  @override
  String get inventoryExportRetail => 'Halaga ng benta (PHP)';

  @override
  String get inventoryExportPotentialProfit => 'Tinatayang tubo (PHP)';

  @override
  String get inventoryReasonInitialStock => 'Panimulang stock';

  @override
  String get receiptPageTitle => 'Resibo';

  @override
  String get printerNoAccess => 'Wala kang access sa aksyong ito ng printer.';

  @override
  String get printerBusy =>
      'May ginagawa pa ang printer. Subukang muli mamaya.';

  @override
  String get printerAndroidRequired =>
      'Sa Android available ang pag-print sa Bluetooth.';

  @override
  String get printerNearbyPermission =>
      'Payagan ang access ng POS sa Nearby devices sa mga setting ng Android.';

  @override
  String get printerBluetoothOff => 'I-on ang Bluetooth at subukang muli.';

  @override
  String get sessionChanged => 'Nagbago ang iyong session.';

  @override
  String get printerAndroidPairing =>
      'I-pair ang printer gamit ang Android device.';

  @override
  String get printerPairFirst =>
      'I-pair muna ang printer sa mga setting ng Bluetooth sa Android.';

  @override
  String get printerConnectionFailed =>
      'Hindi makakonekta. Tingnan kung naka-on ang printer at subukang muli.';

  @override
  String get printerConnectBluetooth => 'Ikonekta muna ang Bluetooth printer.';

  @override
  String get printerWriteFailed =>
      'Hindi naipadala ang ipi-print. Ikonekta muli ang printer at subukan ulit.';

  @override
  String get checkoutSignIn => 'Mag-sign in para makapagbayad.';

  @override
  String get checkoutInvalidPayment => 'Maglagay ng wastong detalye ng bayad.';

  @override
  String get checkoutRequestChanged => 'Nagbago ang kahilingan sa pagbabayad.';

  @override
  String get checkoutEnterAdminPin => 'Ilagay ang 4 na digit ng PIN ng admin.';

  @override
  String get checkoutInvalidQuantity => 'Hindi wasto ang dami sa cart.';

  @override
  String get checkoutItemUnavailable =>
      'Hindi na available ang isang item sa cart.';

  @override
  String checkoutStockOrPriceChanged(String name) {
    return 'Nagbago ang stock o presyo ng $name. Suriin ang cart.';
  }

  @override
  String get checkoutTotalTooLarge => 'Masyadong malaki ang kabuuan ng cart.';

  @override
  String get checkoutInsufficientCash => 'Kulang ang natanggap na cash.';

  @override
  String get salesTabReceipts => 'Resibo';

  @override
  String get salesTabItems => 'Nabenta';

  @override
  String get salesTabExpenses => 'Gastos';

  @override
  String inventoryDuplicateBarcode(String name) {
    return 'Ginagamit na ng $name ang barcode na iyan.';
  }

  @override
  String get inventoryChangeReasonRequired =>
      'Maglagay ng dahilan sa pagbabago ng stock.';

  @override
  String inventoryArchivedBarcode(String barcode, String name) {
    return 'Ang barcode na $barcode ay para sa naka-archive na produktong $name.';
  }

  @override
  String inventoryMoveProductsFirst(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count produkto',
      one: '1 produkto',
    );
    return 'Ilipat muna ang $_temp0.';
  }

  @override
  String get inventoryCategoryNameRequired =>
      'Maglagay ng pangalan ng kategorya.';

  @override
  String get inventoryStockFilter => 'Stock';

  @override
  String get inventoryStockAny => 'Anumang dami';

  @override
  String get inventoryStockLowChip => 'Stock: Mababa';

  @override
  String get inventoryStockZeroChip => 'Stock: 0 (ubos)';

  @override
  String get inventoryStockZeroOption => '0 ang stock (ubos)';

  @override
  String inventoryStockLeftChip(int count) {
    return 'Stock: $count na lang';
  }

  @override
  String get inventoryStockExactNumber => 'Eksaktong bilang...';

  @override
  String inventoryStockExactLabel(int count) {
    return 'Eksaktong $count ang stock';
  }

  @override
  String inventoryStockNoResults(int count) {
    return 'Walang produktong may eksaktong $count stock';
  }

  @override
  String get inventoryStockClear => 'I-clear';

  @override
  String get inventorySortHighestStock => 'Pinakamataas na stock';

  @override
  String get inventoryCheckStock => 'Suriin ang stock';

  @override
  String get inventoryStockSheetTitle => 'I-filter ayon sa stock';

  @override
  String get inventoryStockApplyFilter => 'Ilapat ang filter';

  @override
  String get inventoryLoadMore => 'Mag-load ng iba pang produkto';

  @override
  String get inventoryStockExcelHelper => 'Pantulong na stock';

  @override
  String get inventoryStockExcelNote =>
      'Ipinapakita ng mga kulay ang antas ng stock. Pinangkat ang mga pangalan ayon sa eksaktong bilang.';

  @override
  String inventoryStockExcelColumn(int count) {
    return '$count na lang';
  }

  @override
  String get inventoryStockExcelReorderSoon => 'Mag-order muli';

  @override
  String get inventoryStockExcelLow => 'Mababa';

  @override
  String get inventoryStockExcelVeryLow => 'Napakababa';

  @override
  String get inventoryStockExcelOut => 'Ubos na';
}
