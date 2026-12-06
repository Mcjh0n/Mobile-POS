import 'package:file_picker/file_picker.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/app_text.dart';
import '../../../core/theme/design_tokens.dart';
import '../../../core/widgets/app_surfaces.dart';
import '../../auth/data/authentication.dart';
import '../../expenses/presentation/expenses_screen.dart';
import '../data/sales_repository.dart';
import '../domain/sales_range.dart';
import 'admin_sales_report_list.dart';
import 'cashier_sales_screen.dart';
import 'sales_filter_header.dart';
import 'sales_period_picker.dart';
import 'sales_view_tabs.dart';

export 'sales_view_tabs.dart'
    show SalesViewSegmentedControl, salesItemsViewProvider;

class SalesScreen extends ConsumerStatefulWidget {
  const SalesScreen({super.key});

  @override
  ConsumerState<SalesScreen> createState() => _SalesScreenState();
}

class _SalesScreenState extends ConsumerState<SalesScreen> {
  late SalesRange _range;
  String _periodLabel = '';
  bool _exporting = false;

  @override
  void initState() {
    super.initState();
    final today = localDay(ref.read(salesCalendarClockProvider)());
    _range = SalesRange(today, today);
  }

  Future<void> _pickPeriod() async {
    final selection = await showSalesPeriodPicker(
      context: context,
      current: _range,
    );
    if (!mounted || selection == null) {
      return;
    }
    setState(() {
      _range = selection.range;
      _periodLabel = selection.label;
    });
  }

  Future<void> _export(RangeSalesReport report) async {
    final l10n = appText(context);
    if (_exporting) return;
    setState(() => _exporting = true);
    final view = ref.read(salesItemsViewProvider);
    final items = view == 1;
    try {
      final bytes = await ref
          .read(salesRepositoryProvider)
          .exportRange(
            report.range,
            items: items,
            languageCode: l10n.localeName,
          );
      if (!mounted) return;
      final path = await FilePicker.saveFile(
        fileName: '${items ? 'items-sold' : 'sales'}_${report.filePeriod}.xlsx',
        bytes: bytes,
        mimeType:
            'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
        dialogTitle: l10n.salesSaveReport,
      );
      if (mounted && path != null) _message(l10n.salesReportSaved);
    } on SalesException {
      if (mounted) _message(l10n.salesExportFailed);
    } catch (_) {
      if (mounted) _message(l10n.salesExportFailed);
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  void _message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text), behavior: SnackBarBehavior.floating),
    );
  }

  String _periodText() {
    final l10n = appText(context);
    final end = _range.end;
    if (_range.start == null) {
      return l10n.salesAllTimeThrough(
        MaterialLocalizations.of(context).formatMediumDate(end),
      );
    }
    final start = _range.start!;
    if (start == end) {
      return MaterialLocalizations.of(context).formatMediumDate(end);
    }
    final startLabel = MaterialLocalizations.of(context)
        .formatMediumDate(start);
    final endLabel = MaterialLocalizations.of(context).formatMediumDate(end);
    return '$startLabel – $endLabel';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = appText(context);
    if (ref.watch(sessionProvider)?.isAdmin != true) {
      return const CashierSalesScreen();
    }

    final view = ref.watch(salesItemsViewProvider);
    if (view == 2) {
      return Semantics(
        key: const ValueKey('sales-embedded-expenses'),
        container: true,
        explicitChildNodes: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.lg,
                AppSpace.md,
                AppSpace.lg,
                AppSpace.sm,
              ),
              child: Semantics(
                header: true,
                child: Text(l10n.salesTitle, style: AppType.title),
              ),
            ),
            const SalesViewSegmentedControl(),
            Expanded(child: ExpensesScreen(range: _range, embedded: true)),
          ],
        ),
      );
    }

    final provider = rangeSalesProvider(_range);
    final report = ref.watch(provider);
    final data = report.asData?.value;
    final periodText = _periodText();

    return RefreshIndicator(
      onRefresh: () async => ref.refresh(provider.future),
      child: CustomScrollView(
        key: const ValueKey('sales-scroll-view'),
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.lg,
                AppSpace.md,
                AppSpace.lg,
                AppSpace.xs,
              ),
              child: Semantics(
                header: true,
                child: Text(l10n.salesTitle, style: AppType.title),
              ),
            ),
          ),
          const SliverToBoxAdapter(child: SalesViewSegmentedControl()),
          SliverPersistentHeader(
            pinned: true,
            delegate: SalesFilterHeaderDelegate(
              child: SalesFilterHeader(
                period: periodText,
                label: _periodLabel.isEmpty ? l10n.salesToday : _periodLabel,
                onPeriod: _pickPeriod,
                onExport: data == null || _exporting
                    ? () {}
                    : () => _export(data),
                canExport: data != null && !_exporting,
              ),
            ),
          ),
          ...report.when(
            skipLoadingOnRefresh: false,
            loading: () => [
              SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: AppSpace.page,
                  child: LoadingSkeleton(label: l10n.salesLoading),
                ),
              ),
            ],
            error: (_, _) => [
              SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: AppSpace.page,
                  child: ErrorState(
                    message: l10n.salesCouldNotLoad,
                    retry: () => ref.invalidate(provider),
                  ),
                ),
              ),
            ],
            data: (data) => [
              AdminSalesReportList(
                data: data,
                itemsView: view == 1,
                onPickPeriod: _pickPeriod,
              ),
              SliverToBoxAdapter(child: SizedBox(height: AppSpace.lg)),
            ],
          ),
        ],
      ),
    );
  }
}
