import 'sales_report.dart';

DateTime localDay(DateTime value) {
  final date = value.toLocal();
  return DateTime(date.year, date.month, date.day);
}

DateTime nextDay(DateTime date, [int days = 1]) =>
    DateTime(date.year, date.month, date.day + days);

String isoDay(DateTime date) => date.toIso8601String().split('T').first;

class SalesRange {
  SalesRange(DateTime? start, DateTime end, {DateTime? now})
    : start = start == null ? null : localDay(start),
      end = localDay(end) {
    if (this.end.isAfter(localDay(now ?? DateTime.now())) ||
        (this.start?.isAfter(this.end) ?? false)) {
      throw ArgumentError('Choose a date range ending today or earlier.');
    }
  }

  final DateTime? start;
  final DateTime end;
  DateTime get endExclusive => nextDay(end);

  @override
  bool operator ==(Object other) =>
      other is SalesRange && start == other.start && end == other.end;

  @override
  int get hashCode => Object.hash(start, end);
}

typedef ItemSale = ({
  int receiptId,
  DateTime date,
  String cashier,
  int quantity,
  int amount,
});

class SoldItem {
  SoldItem({
    required this.name,
    required this.barcode,
    required this.quantity,
    required this.amount,
    required this.cost,
    required this.sales,
    this.noCostQuantity = 0,
    this.gross = 0,
    this.itemDiscount = 0,
  });

  final String name;
  final String? barcode;
  final int quantity;
  final int amount;
  final int? cost;
  final List<ItemSale> sales;
  final int noCostQuantity;
  final int gross, itemDiscount;
  int? get profit => cost == null ? null : amount - cost!;
  double? get marginPercent =>
      profit == null || amount == 0 ? null : profit! * 100 / amount;
}

class RangeSalesReport {
  const RangeSalesReport({
    required this.range,
    required this.start,
    required this.transactions,
    required this.items,
    required this.buckets,
    required this.total,
    required this.count,
    this.totalQuantity,
    this.adminProfit,
    this.expenseBuckets = const [],
  });

  final SalesRange range;
  final DateTime start;
  final List<SaleTransaction> transactions;
  final List<SoldItem> items;
  final List<SalesBucket> buckets;
  final int total;
  final int count;
  final int? totalQuantity;
  final AdminProfitSummary? adminProfit;
  final List<SalesBucket> expenseBuckets;
  int get quantity =>
      totalQuantity ?? items.fold(0, (total, item) => total + item.quantity);
  String get filePeriod => '${isoDay(start)}_to_${isoDay(range.end)}';
}

typedef CashierSoldItem = ({
  String name,
  String category,
  String? barcode,
  int quantity,
});

typedef CashierSaleTransaction = ({
  int id,
  DateTime createdAt,
  String cashier,
  int quantity,
  SaleReversal? reversal,
});

typedef CashierSales = ({
  List<CashierSaleTransaction> transactions,
  List<CashierSoldItem> items,
});
