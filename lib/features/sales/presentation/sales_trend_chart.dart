import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/design_tokens.dart';
import '../../../core/utils/money_format.dart';
import '../../../core/utils/app_text.dart';
import '../domain/sales_range.dart';
import '../domain/sales_report.dart';

String _date(DateTime date, String locale) =>
    DateFormat.yMMMd(locale).format(date);
int _axisStep(int peakCentavos) {
  final target = math.max(1, (peakCentavos / 400).ceil());
  var magnitude = 1;
  while (magnitude * 10 < target) {
    magnitude *= 10;
  }
  return [1, 2, 2.5, 5, 10]
      .map((step) => (step * magnitude).round())
      .firstWhere((step) => step >= target);
}

String _wholePesos(int amount) =>
    '${amount < 0 ? '-P' : 'P'}${amount.abs().toString().replaceAllMapped(RegExp(r'\d(?=(\d{3})+$)'), (digit) => '${digit[0]},')}';

class SalesTrendChart extends StatelessWidget {
  const SalesTrendChart({
    super.key,
    required this.buckets,
    required this.profitBuckets,
    required this.expenseBuckets,
    required this.chartMode,
    required this.selected,
    required this.onSelect,
  });
  final List<SalesBucket> buckets;
  final List<ProfitBucket> profitBuckets;
  final List<SalesBucket> expenseBuckets;
  final int chartMode;
  final DateTime selected;
  final ValueChanged<DateTime> onSelect;

  double _labelWidth(BuildContext context, String text, TextStyle style) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final width = painter.width.ceilToDouble();
    painter.dispose();
    return width;
  }

  @override
  Widget build(BuildContext context) {
    final locale = appText(context).localeName;
    final points = [
      for (final bucket in buckets)
        (
          start: bucket.start,
          value: switch (chartMode) {
            1 =>
              profitBuckets
                      .where((profit) => profit.start == bucket.start)
                      .firstOrNull
                      ?.profit ??
                  0,
            2 =>
              expenseBuckets
                      .where((expense) => expense.start == bucket.start)
                      .firstOrNull
                      ?.total ??
                  0,
            _ => bucket.total,
          },
        ),
    ];
    final minValue = points.fold<int>(
      0,
      (min, point) => math.min(min, point.value),
    );
    final maxValue = points.fold<int>(
      0,
      (max, point) => math.max(max, point.value),
    );
    final step = _axisStep(maxValue - minValue);
    final topPesos = maxValue == 0 && minValue == 0
        ? step
        : maxValue <= 0
        ? 0
        : (maxValue / 100 / step).ceil() * step;
    final bottomPesos = minValue >= 0
        ? 0
        : (minValue / 100 / step).floor() * step;
    final plotRange = math.max(step, topPesos - bottomPesos).toDouble();
    final tickValues = [
      for (var value = topPesos; value >= bottomPesos; value -= step) value,
    ];
    const plotHeight = 148.0;
    final textScaler = MediaQuery.textScalerOf(context);
    final labelStyle = PosStyle.chartLabel;
    final labelHeight =
        textScaler.scale(labelStyle.fontSize!) * labelStyle.height! +
        PosStyle.ring;
    final ticks = tickValues.map(_wholePesos).toList();
    final tickWidths = [
      for (final tick in ticks) _labelWidth(context, tick, labelStyle),
    ];
    final axisWidth = math.min(
      104.0,
      tickWidths.reduce(math.max) + PosStyle.small,
    );
    final daily =
        buckets.length == 1 || buckets[1].start == nextDay(buckets.first.start);
    final weekly =
        !daily && buckets[1].start == nextDay(buckets.first.start, 7);
    final labelStride = (buckets.length / 12).ceil();
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: axisWidth,
          height: plotHeight + 2 * labelHeight,
          child: Stack(
            children: [
              for (var tick = 0; tick < ticks.length; tick++)
                if (tickWidths[tick] <= axisWidth - PosStyle.small)
                  Positioned(
                    top:
                        labelHeight +
                        (topPesos - tickValues[tick]) / plotRange * plotHeight -
                        labelHeight / 2,
                    left: 0,
                    right: PosStyle.small,
                    height: labelHeight,
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: Text(ticks[tick], style: labelStyle, maxLines: 1),
                    ),
                  ),
            ],
          ),
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final minCellWidth = math.max(
                64.0,
                points.fold<double>(
                  0,
                  (width, point) => math.max(
                    width,
                    _labelWidth(
                          context,
                          _wholePesos(point.value),
                          PosStyle.chartMoney,
                        ) +
                        PosStyle.gap,
                  ),
                ),
              );
              final cellWidth = math.max(
                minCellWidth,
                constraints.maxWidth / points.length,
              );
              final scrolls =
                  points.length > 7 ||
                  cellWidth * points.length > constraints.maxWidth;
              final plot = Row(
                children: [
                  for (final (index, point) in points.indexed)
                    SizedBox(
                      width: cellWidth,
                      child: _bar(
                        context,
                        start: point.start,
                        value: point.value,
                        width: cellWidth,
                        plotHeight: plotHeight,
                        labelHeight: labelHeight,
                        topPesos: topPesos,
                        bottomPesos: bottomPesos,
                        plotRange: plotRange,
                        tickCount: tickValues.length,
                        chartMode: chartMode,
                        label:
                            index % labelStride == 0 ||
                                point.start == selected ||
                                index == points.length - 1
                            ? daily
                                  ? '${point.start.day}'
                                  : weekly
                                  ? DateFormat.Md(locale).format(point.start)
                                  : DateFormat.MMM(locale).format(point.start)
                            : '',
                      ),
                    ),
                ],
              );
              return scrolls
                  ? SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: plot,
                    )
                  : plot;
            },
          ),
        ),
      ],
    );
  }

  Widget _bar(
    BuildContext context, {
    required DateTime start,
    required int value,
    required double width,
    required double plotHeight,
    required double labelHeight,
    required int topPesos,
    required int bottomPesos,
    required double plotRange,
    required int tickCount,
    required int chartMode,
    required String label,
  }) {
    final active = start == selected;
    final color = chartMode == 1
        ? value < 0
              ? PosStyle.error
              : AppColors.moneyProfitLight
        : chartMode == 2
        ? AppColors.moneyExpenseLight
        : AppColors.moneyNetSalesLight;
    final amount = _wholePesos((value / 100).round());
    final showAmount =
        value != 0 &&
        _labelWidth(context, amount, PosStyle.chartMoney) <=
            width - PosStyle.ring;
    final showLabel =
        label.isNotEmpty &&
        _labelWidth(context, label, PosStyle.chartLabel) <=
            width - PosStyle.ring;
    final zeroY = topPesos / plotRange * plotHeight;
    final height = value == 0
        ? 3.0
        : value.abs() / 100 / plotRange * plotHeight;
    final barTop = value >= 0 ? zeroY - height : zeroY;
    void select() => onSelect(start);
    return Semantics(
      label:
          '${_date(start, appText(context).localeName)}, ${value == 0 ? pesos(value) : amount}',
      button: true,
      selected: active,
      onTap: select,
      child: ExcludeSemantics(
        child: InkWell(
          onTap: select,
          child: SizedBox(
            height: plotHeight + labelHeight * 2,
            child: Stack(
              children: [
                for (var tick = 0; tick < tickCount; tick++)
                  Positioned(
                    top: labelHeight + tick * plotHeight / (tickCount - 1),
                    left: 0,
                    right: 0,
                    child: const ColoredBox(
                      color: PosStyle.border,
                      child: SizedBox(height: 1),
                    ),
                  ),
                Positioned(
                  left: 0,
                  right: 0,
                  top: labelHeight + barTop,
                  child: Center(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: color,
                        border: active
                            ? Border.all(color: PosStyle.navy, width: 2)
                            : null,
                        borderRadius: BorderRadius.circular(PosStyle.ring),
                      ),
                      child: SizedBox(width: 18, height: height),
                    ),
                  ),
                ),
                if (showAmount)
                  Positioned(
                    left: 0,
                    right: 0,
                    top: value >= 0
                        ? math.max(0, labelHeight + barTop - labelHeight)
                        : math.min(
                            labelHeight + plotHeight,
                            labelHeight + zeroY + height,
                          ),
                    child: Center(
                      child: Text(
                        amount,
                        style: PosStyle.chartMoney.copyWith(
                          color: value < 0
                              ? PosStyle.error
                              : PosStyle.secondary,
                        ),
                        maxLines: 1,
                      ),
                    ),
                  ),
                if (showLabel)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: labelHeight,
                    child: Center(
                      child: Text(
                        label,
                        style: PosStyle.chartLabel,
                        maxLines: 1,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
