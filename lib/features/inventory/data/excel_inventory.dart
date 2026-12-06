import 'dart:typed_data';

import 'package:excel/excel.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show Locale;

import '../../../core/utils/excel_utils.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/product.dart';
import '../domain/inventory_value.dart';

const inventoryColumns = [
  'name',
  'barcode',
  'category',
  'cost',
  'price',
  'stock',
  'low_stock_level',
];
const maxInventoryImportBytes = 10 * 1024 * 1024;
const maxInventoryImportRows = 10000;
const maxInventoryTextLength = 120;
const maxInventoryBarcodeLength = 80;
const maxInventoryCategoryLength = 30;
const maxInventoryMoneyCentavos = 1000000000000;
const maxInventoryQuantity = 100000;

class ImportRow {
  const ImportRow(this.number, {this.product, this.error});
  final int number;
  final Product? product;
  final String? error;
}

List<ImportRow> previewWorkbook(Uint8List bytes, {String languageCode = 'en'}) {
  final text = lookupAppLocalizations(Locale(languageCode));
  if (bytes.length > maxInventoryImportBytes) {
    throw FormatException(text.inventoryImportLimit);
  }
  final workbook = Excel.decodeBytes(bytes);
  final sheet = workbook.tables.values.firstOrNull;
  final rows = sheet?.rows ?? [];
  if (rows.isEmpty) throw FormatException(text.inventoryImportWorkbookEmpty);
  if (rows.length - 1 > maxInventoryImportRows) {
    throw FormatException(text.inventoryImportTooManyRows);
  }

  final headers = rows.first
      .map((cell) => _value(cell?.value)?.trim().toLowerCase())
      .toList();
  final positions = inventoryColumns.map(headers.indexOf).toList();
  if (positions.contains(-1) ||
      inventoryColumns.any(
        (column) => headers.where((value) => value == column).length != 1,
      )) {
    throw FormatException(text.inventoryImportMissingColumns);
  }

  final seenBarcodes = <String>{};
  final preview = <ImportRow>[];
  for (var index = 1; index < rows.length; index++) {
    final row = rows[index];
    if (row.every((cell) => _value(cell?.value)?.trim().isEmpty == true)) {
      continue;
    }
    final number = index + 1;
    try {
      final product = Product.fromFields([
        for (final position in positions)
          position < row.length
              ? _value(row[position]?.value) ??
                    (throw FormatException(
                      text.inventoryImportUnsupportedCell(headers[position]!),
                    ))
              : '',
      ], text: text);
      if (product.name.length > maxInventoryTextLength ||
          product.barcode.length > maxInventoryBarcodeLength ||
          product.category.length > maxInventoryCategoryLength) {
        throw FormatException(text.inventoryImportTooLong);
      }
      if (product.stock > maxInventoryQuantity ||
          product.lowStockLevel > maxInventoryQuantity ||
          product.price > maxInventoryMoneyCentavos ||
          (product.cost ?? 0) > maxInventoryMoneyCentavos) {
        throw FormatException(text.inventoryImportNumberRange);
      }
      if (!seenBarcodes.add(product.barcode)) {
        throw FormatException(text.inventoryImportDuplicateBarcode);
      }
      preview.add(ImportRow(number, product: product));
    } on FormatException catch (error) {
      preview.add(ImportRow(number, error: error.message));
    }
  }
  return preview;
}

Uint8List exportInventoryWorkbook(
  List<Product> products, {
  List<Product> allStockProducts = const [],
  List<({String name, bool active})>? categories,
  InventoryValue? totals,
  String languageCode = 'en',
}) {
  final l10n = lookupAppLocalizations(Locale(languageCode));
  final workbook = Excel.createExcel();
  workbook.rename('Sheet1', 'Inventory');
  final sheet = workbook['Inventory'];
  const headerRow = 0;
  const firstDataRow = 1;
  sheet.appendRow(
    [
      l10n.exportProduct,
      l10n.exportBarcode,
      l10n.exportCategory,
      l10n.exportStock,
      l10n.exportLowStockLevel,
      l10n.exportUnitPricePhp,
      l10n.exportCostPhp,
      l10n.exportTotalCostPhp,
      l10n.exportRetailValuePhp,
    ].map(TextCellValue.new).toList(),
  );
  for (var index = 0; index < products.length; index++) {
    final product = products[index];
    final excelRow = firstDataRow + index + 1;
    sheet.appendRow([
      safeExcelText(product.name),
      safeExcelText(product.barcode),
      safeExcelText(product.category),
      IntCellValue(product.stock),
      IntCellValue(product.lowStockLevel),
      excelPesos(product.price),
      excelPesos(product.cost ?? 0),
      FormulaCellValue('MAX(D$excelRow,0)*G$excelRow'),
      FormulaCellValue('MAX(D$excelRow,0)*F$excelRow'),
    ]);
  }
  final totalRow = firstDataRow + products.length;
  sheet.appendRow([
    TextCellValue(l10n.exportTotal),
    null,
    null,
    products.isEmpty
        ? FormulaCellValue('SUM(0)')
        : FormulaCellValue('SUMIF(D2:D$totalRow,">0")'),
    null,
    null,
    null,
    excelSum(7, firstDataRow, totalRow - 1),
    excelSum(8, firstDataRow, totalRow - 1),
  ]);
  sheet.cell(CellIndex.indexByColumnRow(columnIndex: 9, rowIndex: 0)).value =
      TextCellValue(l10n.inventoryStockExcelHelper);
  for (var index = 0; index < allStockProducts.length; index++) {
    sheet
        .cell(CellIndex.indexByColumnRow(columnIndex: 9, rowIndex: index + 1))
        .value = IntCellValue(
      allStockProducts[index].stock,
    );
  }
  formatExcelHeader(sheet, headerRow, 9);
  boldExcelRow(sheet, totalRow, 9);
  formatExcelColumns(
    sheet,
    firstRow: firstDataRow,
    rowCount: totalRow + 1,
    moneyColumns: [5, 6, 7, 8],
  );
  final categorySheet = workbook['Categories'];
  categorySheet.appendRow([
    TextCellValue(l10n.exportCategory),
    TextCellValue(l10n.exportStatus),
  ]);
  final reference =
      categories ??
      products
          .map((product) => product.category)
          .toSet()
          .map((name) => (name: name, active: true))
          .toList();
  for (final category in reference) {
    categorySheet.appendRow([
      safeExcelText(category.name),
      TextCellValue(category.active ? l10n.exportActive : l10n.exportHidden),
    ]);
  }
  formatExcelHeader(categorySheet, 0, 2);
  formatExcelColumns(
    categorySheet,
    firstRow: 1,
    rowCount: reference.length + 1,
    moneyColumns: const [],
  );
  if (totals != null) {
    final summary = workbook['Summary'];
    summary.appendRow([
      for (final label in [
        l10n.exportCategory,
        l10n.inventoryExportProducts,
        l10n.inventoryExportUnits,
        l10n.inventoryExportTotalCost,
        l10n.inventoryExportRetail,
        l10n.inventoryExportPotentialProfit,
      ])
        TextCellValue(label),
    ]);
    summary.appendRow([
      TextCellValue(l10n.inventoryExportAllProducts),
      IntCellValue(totals.products),
      IntCellValue(totals.units),
      excelPesos(totals.cost),
      excelPesos(totals.retail),
      excelPesos(totals.potentialProfit),
    ]);
    for (final category in totals.categories) {
      summary.appendRow([
        safeExcelText(category.name),
        IntCellValue(category.products),
        IntCellValue(category.units),
        excelPesos(category.cost),
        excelPesos(category.retail),
        excelPesos(category.retail - category.cost),
      ]);
    }
    formatExcelHeader(summary, 0, 6);
    boldExcelRow(summary, 1, 6);
    formatExcelColumns(
      summary,
      firstRow: 1,
      rowCount: summary.maxRows,
      moneyColumns: [3, 4, 5],
    );
  }
  final stockSheet = workbook['Stock 0-3'];
  _writeStockSummary(stockSheet, allStockProducts, l10n);
  final countRow = 3 + _stockSummaryCount(allStockProducts);
  return encodeExcel(
    workbook,
    frozenRows: {1: 1, 2: countRow + 1},
    hiddenColumns: const {
      1: {9},
    },
  );
}

Uint8List exportInventoryWorkbookInBackground(Map<String, Object?> input) {
  Product readProduct(Map<Object?, Object?> row) => Product(
    id: row['id'] as int?,
    name: row['name']! as String,
    barcode: row['barcode']! as String,
    category: row['category']! as String,
    categoryId: row['categoryId'] as int?,
    cost: row['cost'] as int?,
    price: row['price']! as int,
    stock: row['stock']! as int,
    lowStockLevel: row['minimum']! as int,
  );

  final products = (input['products']! as List)
      .cast<Map<Object?, Object?>>()
      .map(readProduct)
      .toList();
  final allProducts = (input['allStockProducts']! as List)
      .cast<Map<Object?, Object?>>()
      .map(readProduct)
      .toList();
  final categoryRows = (input['categories']! as List)
      .cast<Map<Object?, Object?>>();
  final categories = [
    for (final category in categoryRows)
      (name: category['name']! as String, active: category['active']! as bool),
  ];
  final totalsMap = input['totals']! as Map<Object?, Object?>;
  final valueRows = (totalsMap['categories']! as List)
      .cast<Map<Object?, Object?>>();
  final totals = InventoryValue(
    products: totalsMap['products']! as int,
    units: totalsMap['units']! as int,
    cost: totalsMap['cost']! as int,
    retail: totalsMap['retail']! as int,
    missingCost: totalsMap['missingCost']! as int,
    negativeStock: totalsMap['negativeStock']! as int,
    categories: [
      for (final row in valueRows)
        (
          name: row['name']! as String,
          products: row['products']! as int,
          units: row['units']! as int,
          cost: row['cost']! as int,
          retail: row['retail']! as int,
        ),
    ],
  );
  return exportInventoryWorkbook(
    products,
    allStockProducts: allProducts,
    categories: categories,
    totals: totals,
    languageCode: input['languageCode']! as String,
  );
}

void _writeStockSummary(
  Sheet sheet,
  List<Product> products,
  AppLocalizations l10n,
) {
  const columns = [3, 2, 1, 0];
  const fills = ['FF2E7D32', 'FFFDD835', 'FFBF5B04', 'FFC62828'];
  const foreground = ['FFFFFFFF', 'FF111827', 'FFFFFFFF', 'FFFFFFFF'];
  final statuses = [
    l10n.inventoryStockExcelReorderSoon,
    l10n.inventoryStockExcelLow,
    l10n.inventoryStockExcelVeryLow,
    l10n.inventoryStockExcelOut,
  ];
  sheet.appendRow([TextCellValue(l10n.inventoryStockExcelNote)]);
  sheet
      .cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 0))
      .cellStyle = CellStyle(
    fontFamily: 'Arial',
    textWrapping: TextWrapping.WrapText,
  );
  sheet.appendRow(
    columns
        .map((count) => TextCellValue(l10n.inventoryStockExcelColumn(count)))
        .toList(),
  );
  sheet.appendRow(statuses.map(TextCellValue.new).toList());
  for (var column = 0; column < columns.length; column++) {
    for (final row in [1, 2]) {
      final cell = sheet.cell(
        CellIndex.indexByColumnRow(columnIndex: column, rowIndex: row),
      );
      cell.cellStyle = CellStyle(
        backgroundColorHex: ExcelColor.fromHexString(fills[column]),
        fontColorHex: ExcelColor.fromHexString(foreground[column]),
        bold: true,
        fontFamily: 'Arial',
        verticalAlign: VerticalAlign.Center,
        textWrapping: TextWrapping.WrapText,
      );
    }
  }
  final groups = [
    for (final count in columns)
      products
          .where((product) => product.stock == count)
          .map((product) => product.name)
          .toList()
        ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase())),
  ];
  final maxRows = groups.fold<int>(
    0,
    (max, group) => group.length > max ? group.length : max,
  );
  final dataRows = maxRows == 0 ? 1 : maxRows;
  for (var row = 0; row < dataRows; row++) {
    for (var column = 0; column < columns.length; column++) {
      final cell = sheet.cell(
        CellIndex.indexByColumnRow(columnIndex: column, rowIndex: row + 3),
      );
      cell.value = groups[column].isEmpty && row == 0
          ? safeExcelText('None')
          : row < groups[column].length
          ? safeExcelText(groups[column][row])
          : null;
      cell.cellStyle = CellStyle(
        fontFamily: 'Arial',
        textWrapping: TextWrapping.WrapText,
        bottomBorder: Border(
          borderStyle: BorderStyle.Thin,
          borderColorHex: ExcelColor.fromHexString('FFD1D5DB'),
        ),
      );
    }
  }
  final countRow = dataRows + 3;
  final helperEndRow = products.isEmpty ? 2 : products.length + 1;
  for (var column = 0; column < columns.length; column++) {
    final cell = sheet.cell(
      CellIndex.indexByColumnRow(columnIndex: column, rowIndex: countRow),
    );
    cell.value = FormulaCellValue(
      'COUNTIF(Inventory!\$J\$2:\$J\$$helperEndRow,${columns[column]})',
    );
    cell.cellStyle = CellStyle(
      fontFamily: 'Arial',
      numberFormat: NumFormat.custom(formatCode: '0 "products"'),
      bottomBorder: Border(
        borderStyle: BorderStyle.Thin,
        borderColorHex: ExcelColor.fromHexString('FFD1D5DB'),
      ),
    );
  }
  for (var column = 0; column < columns.length; column++) {
    sheet.setColumnWidth(column, 30);
  }
}

int _stockSummaryCount(List<Product> products) {
  final max = [0, 1, 2, 3]
      .map(
        (stock) => products.where((product) => product.stock == stock).length,
      )
      .fold(0, (max, count) => count > max ? count : max);
  return max == 0 ? 1 : max;
}

String? _value(CellValue? value) => switch (value) {
  null => '',
  TextCellValue() => value.toString(),
  IntCellValue(:final value) => value.toString(),
  DoubleCellValue(:final value) =>
    value.toString().endsWith('.0')
        ? value.toString().split('.').first
        : value.toString(),
  _ => null,
};
