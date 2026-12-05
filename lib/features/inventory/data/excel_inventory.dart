import 'dart:typed_data';

import 'package:excel/excel.dart';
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
  List<({String name, bool active})>? categories,
  InventoryValue? totals,
  String languageCode = 'en',
}) {
  final l10n = lookupAppLocalizations(Locale(languageCode));
  final workbook = Excel.createExcel();
  final sheet = workbook['Sheet1'];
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
  return encodeExcel(workbook, frozenRows: const {1: 1});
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
