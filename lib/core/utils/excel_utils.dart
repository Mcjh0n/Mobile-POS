import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:excel/excel.dart';
import 'package:xml/xml.dart';

TextCellValue safeExcelText(String value) =>
    TextCellValue(RegExp(r'^[=+\-@]').hasMatch(value) ? "'$value" : value);

DoubleCellValue excelPesos(int centavos) {
  final pesos = centavos ~/ 100;
  final cents = centavos.remainder(100);
  return DoubleCellValue(pesos.toDouble() + cents / 100);
}

DateTimeCellValue excelLocalDate(DateTime value) =>
    DateTimeCellValue.fromDateTime(value.toLocal());

CellStyle get excelMoneyStyle =>
    CellStyle(numberFormat: NumFormat.custom(formatCode: '#,##0.00'));

CellStyle get excelDateStyle =>
    CellStyle(numberFormat: NumFormat.custom(formatCode: 'yyyy-mm-dd hh:mm'));

CellStyle get excelPercentStyle =>
    CellStyle(numberFormat: NumFormat.custom(formatCode: '0.00%'));

void formatExcelHeader(Sheet sheet, int rowIndex, int columnCount) {
  for (var column = 0; column < columnCount; column++) {
    final cell = sheet.cell(
      CellIndex.indexByColumnRow(columnIndex: column, rowIndex: rowIndex),
    );
    cell.cellStyle = (cell.cellStyle ?? CellStyle()).copyWith(boldVal: true);
    sheet.setColumnAutoFit(column);
  }
}

void formatExcelColumns(
  Sheet sheet, {
  required int firstRow,
  required int rowCount,
  required Iterable<int> moneyColumns,
  Iterable<int> percentColumns = const [],
  Iterable<int> dateColumns = const [],
}) {
  for (var row = firstRow; row < rowCount; row++) {
    for (final column in moneyColumns) {
      _styleCell(sheet, row, column, excelMoneyStyle.numberFormat);
    }
    for (final column in dateColumns) {
      _styleCell(sheet, row, column, excelDateStyle.numberFormat);
    }
    for (final column in percentColumns) {
      _styleCell(sheet, row, column, excelPercentStyle.numberFormat);
    }
  }
}

void formatExcelCell(Sheet sheet, int row, int column, NumFormat format) =>
    _styleCell(sheet, row, column, format);

void boldExcelRow(Sheet sheet, int rowIndex, int columnCount) {
  for (var column = 0; column < columnCount; column++) {
    final cell = sheet.cell(
      CellIndex.indexByColumnRow(columnIndex: column, rowIndex: rowIndex),
    );
    cell.cellStyle = (cell.cellStyle ?? CellStyle()).copyWith(boldVal: true);
  }
}

FormulaCellValue excelSum(int columnIndex, int firstRow, int lastRow) {
  if (lastRow < firstRow) {
    return FormulaCellValue('SUM(0)');
  }
  final column = _excelColumnName(columnIndex);
  return FormulaCellValue('SUM($column${firstRow + 1}:$column${lastRow + 1})');
}

Uint8List encodeExcel(
  Excel workbook, {
  required Map<int, int> frozenRows,
  Map<int, Set<int>> hiddenColumns = const {},
}) {
  final encoded = workbook.encode();
  if (encoded == null) {
    throw const FormatException('Could not create Excel file.');
  }
  if (frozenRows.isEmpty && hiddenColumns.isEmpty) {
    return Uint8List.fromList(encoded);
  }

  final archive = ZipDecoder().decodeBytes(encoded);
  for (final entry in frozenRows.entries) {
    final file = archive.files
        .where((file) => file.name == 'xl/worksheets/sheet${entry.key}.xml')
        .firstOrNull;
    if (file == null || !file.isFile) continue;
    final document = XmlDocument.parse(utf8.decode(file.content as List<int>));
    final worksheet = document.rootElement;
    var views = worksheet.findElements('sheetViews').firstOrNull;
    if (views == null) {
      views = XmlElement(XmlName('sheetViews'));
      final format = worksheet.findElements('sheetFormatPr').firstOrNull;
      final insertAt = format == null
          ? worksheet.children.length
          : worksheet.children.indexOf(format);
      worksheet.children.insert(insertAt, views);
    }
    var view = views.findElements('sheetView').firstOrNull;
    if (view == null) {
      view = XmlElement(XmlName('sheetView'), [
        XmlAttribute(XmlName('workbookViewId'), '0'),
      ]);
      views.children.add(view);
    }
    view.children.removeWhere(
      (node) =>
          node is XmlElement &&
          (node.name.local == 'pane' || node.name.local == 'selection'),
    );
    final rows = entry.value;
    final firstVisible = rows + 1;
    view.children.insert(
      0,
      XmlElement(XmlName('pane'), [
        XmlAttribute(XmlName('ySplit'), '$rows'),
        XmlAttribute(XmlName('topLeftCell'), 'A$firstVisible'),
        XmlAttribute(XmlName('activePane'), 'bottomLeft'),
        XmlAttribute(XmlName('state'), 'frozen'),
      ]),
    );
    view.children.add(
      XmlElement(XmlName('selection'), [
        XmlAttribute(XmlName('pane'), 'bottomLeft'),
        XmlAttribute(XmlName('activeCell'), 'A$firstVisible'),
        XmlAttribute(XmlName('sqref'), 'A$firstVisible'),
      ]),
    );
    archive.addFile(ArchiveFile.string(file.name, document.toXmlString()));
  }
  for (final entry in hiddenColumns.entries) {
    final file = archive.files
        .where((file) => file.name == 'xl/worksheets/sheet${entry.key}.xml')
        .firstOrNull;
    if (file == null || !file.isFile) continue;
    final document = XmlDocument.parse(utf8.decode(file.content as List<int>));
    final worksheet = document.rootElement;
    final oldColumns = worksheet.findElements('cols').firstOrNull;
    final columns = oldColumns ?? XmlElement(XmlName('cols'));
    if (oldColumns == null) {
      final sheetData = worksheet.findElements('sheetData').firstOrNull;
      final at = sheetData == null
          ? worksheet.children.length
          : worksheet.children.indexOf(sheetData);
      worksheet.children.insert(at, columns);
    }
    for (final index in entry.value) {
      columns.children.add(
        XmlElement(XmlName('col'), [
          XmlAttribute(XmlName('min'), '${index + 1}'),
          XmlAttribute(XmlName('max'), '${index + 1}'),
          XmlAttribute(XmlName('width'), '0'),
          XmlAttribute(XmlName('hidden'), '1'),
          XmlAttribute(XmlName('customWidth'), '1'),
        ]),
      );
    }
    archive.addFile(ArchiveFile.string(file.name, document.toXmlString()));
  }
  final zipped = ZipEncoder().encode(archive);
  if (zipped == null) {
    throw const FormatException('Could not create Excel file.');
  }
  return Uint8List.fromList(zipped);
}

void _styleCell(Sheet sheet, int row, int column, NumFormat format) {
  final cell = sheet.cell(
    CellIndex.indexByColumnRow(columnIndex: column, rowIndex: row),
  );
  cell.cellStyle = (cell.cellStyle ?? CellStyle()).copyWith(
    numberFormat: format,
  );
}

String _excelColumnName(int index) {
  var column = index + 1;
  var name = '';
  while (column > 0) {
    final remainder = (column - 1) % 26;
    name = String.fromCharCode(65 + remainder) + name;
    column = (column - remainder - 1) ~/ 26;
  }
  return name;
}
