import '../../cashier/domain/receipt.dart';

enum SalesPeriod {
  daily('Daily'),
  weekly('Weekly'),
  monthly('Monthly'),
  total('Total');

  const SalesPeriod(this.label);
  final String label;

  DateTime start(DateTime date) => switch (this) {
    daily => DateTime(date.year, date.month, date.day),
    weekly => DateTime(date.year, date.month, date.day - date.weekday + 1),
    monthly => DateTime(date.year, date.month),
    total => throw StateError('Total has no start date.'),
  };

  DateTime offset(DateTime start, int steps) => switch (this) {
    daily => DateTime(start.year, start.month, start.day + steps),
    weekly => DateTime(start.year, start.month, start.day + steps * 7),
    monthly => DateTime(start.year, start.month + steps),
    total => throw StateError('Total has no time buckets.'),
  };
}

enum SaleReversal {
  voided('Voided'),
  refunded('Refunded');

  const SaleReversal(this.label);
  final String label;
}

typedef SaleTransaction = ({
  int id,
  DateTime createdAt,
  String cashier,
  int total,
  int discount,
  int gross,
  int itemDiscount,
  int cash,
  int quantity,
  SaleReversal? reversal,
});

typedef SalesBucket = ({DateTime start, int total, int count});
typedef ProfitBucket = ({DateTime start, int cost, int profit});

class AdminSaleProfit {
  const AdminSaleProfit({
    required this.cost,
    required this.profit,
    required this.noCostItems,
  });

  final int cost;
  final int profit;
  final int noCostItems;
  double? marginPercent(int netSales) =>
      netSales == 0 ? null : profit * 100 / netSales;
}

class AdminProfitSummary {
  const AdminProfitSummary({
    required this.cost,
    required this.profit,
    required this.noCostItems,
    required this.estimatedItems,
    required this.transactions,
    required this.buckets,
  });

  final int cost;
  final int profit;
  final int noCostItems;
  final int estimatedItems;
  final Map<int, AdminSaleProfit> transactions;
  final List<ProfitBucket> buckets;
  double? marginPercent(int netSales) =>
      netSales == 0 ? null : profit * 100 / netSales;
}

class SalesReport {
  const SalesReport({
    required this.period,
    required this.transactions,
    required this.buckets,
    required this.total,
    required this.count,
    this.adminProfit,
  });

  final SalesPeriod period;
  final List<SaleTransaction> transactions;
  final List<SalesBucket> buckets;
  final int total;
  final int count;
  final AdminProfitSummary? adminProfit;
}

typedef SaleDetail = ({
  SaleTransaction sale,
  Receipt receipt,
  AdminSaleProfit? adminProfit,
});
