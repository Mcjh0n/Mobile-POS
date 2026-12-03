import 'dart:typed_data';

import 'package:excel/excel.dart';

import '../../../core/utils/excel_utils.dart';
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

List<ImportRow> previewWorkbook(Uint8List bytes) {
  if (bytes.length > maxInventoryImportBytes) {
    throw const FormatException('Excel files must be 10 MB or smaller.');
  }
  final workbook = Excel.decodeBytes(bytes);
  final sheet = workbook.tables.values.firstOrNull;
  final rows = sheet?.rows ?? [];
  if (rows.isEmpty) throw const FormatException('The workbook is empty.');
  if (rows.length - 1 > maxInventoryImportRows) {
    throw const FormatException(
      'Excel files can contain up to 10,000 data rows.',
    );
  }

  final headers = rows.first
      .map((cell) => _value(cell?.value)?.trim().toLowerCase())
      .toList();
  final positions = inventoryColumns.map(headers.indexOf).toList();
  if (positions.contains(-1) ||
      inventoryColumns.any(
        (column) => headers.where((value) => value == column).length != 1,
      )) {
    throw const FormatException(
      'The first worksheet must contain each required column once in row 1.',
    );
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
                      'Unsupported cell value in ${headers[position]}.',
                    ))
              : '',
      ]);
      if (product.name.length > maxInventoryTextLength ||
          product.barcode.length > maxInventoryBarcodeLength ||
          product.category.length > maxInventoryCategoryLength) {
        throw const FormatException(
          'Name, barcode, or category text is longer than allowed.',
        );
      }
      if (product.stock > maxInventoryQuantity ||
          product.lowStockLevel > maxInventoryQuantity ||
          product.price > maxInventoryMoneyCentavos ||
          (product.cost ?? 0) > maxInventoryMoneyCentavos) {
        throw const FormatException('A number is outside the supported range.');
      }
      if (!seenBarcodes.add(product.barcode)) {
        throw const FormatException('Duplicate barcode in this workbook.');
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
}) {
  final workbook = Excel.createExcel();
  final sheet = workbook['Sheet1'];
  const headerRow = 0;
  const firstDataRow = 1;
  sheet.appendRow(
    [
      'Product',
      'Barcode',
      'Category',
      'Stock',
      'Low stock alert at',
      'Unit price (PHP)',
      'Cost (PHP)',
      'Total cost (PHP)',
      'Retail value (PHP)',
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
    TextCellValue('TOTAL'),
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
  categorySheet.appendRow([TextCellValue('Category'), TextCellValue('Status')]);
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
      TextCellValue(category.active ? 'Active' : 'Hidden'),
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
        'Category',
        'Products',
        'Units',
        'Total cost (PHP)',
        'Retail value (PHP)',
        'Potential profit (PHP)',
      ])
        TextCellValue(label),
    ]);
    summary.appendRow([
      TextCellValue('All products'),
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
