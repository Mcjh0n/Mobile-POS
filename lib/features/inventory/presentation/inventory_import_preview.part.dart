part of 'inventory_import.dart';

class _ImportProgress extends StatelessWidget {
  const _ImportProgress({required this.step});
  final int step;

  @override
  Widget build(BuildContext context) {
    final l10n = appText(context);
    final labels = [
      l10n.inventoryImportChooseFile,
      l10n.inventoryImportReviewRows,
      l10n.inventoryImportConfirmStep,
    ];
    return PosSurface(
      padding: const EdgeInsets.all(PosStyle.gap),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.inventoryImportStep(step + 1, labels.length, labels[step]),
            style: PosStyle.cardTitle,
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(value: (step + 1) / labels.length),
          const SizedBox(height: 8),
          Text(labels.join(' · '), style: PosStyle.subtitle),
        ],
      ),
    );
  }
}

class _ImportRowsPreview extends StatelessWidget {
  const _ImportRowsPreview({required this.rows, required this.existing});

  final List<ImportRow> rows;
  final Set<String> existing;

  @override
  Widget build(BuildContext context) {
    final l10n = appText(context);
    return SizedBox(
      height: 360,
      child: ListView.separated(
        itemCount: rows.length,
        separatorBuilder: (_, _) => const SizedBox(height: PosStyle.small),
        itemBuilder: (context, index) {
          final row = rows[index];
          if (row.product case final product?) {
            return PosSurface(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.inventoryImportProductRow(row.number, product.name),
                    style: PosStyle.cardTitle,
                  ),
                  const SizedBox(height: PosStyle.small),
                  Text(
                    l10n.inventoryImportUpdateOrAdd(
                      existing.contains(product.barcode)
                          ? l10n.inventoryImportUpdate
                          : l10n.inventoryImportAdd,
                      product.barcode,
                      product.category,
                    ),
                    style: PosStyle.subtitle,
                  ),
                  const SizedBox(height: PosStyle.small),
                  Wrap(
                    spacing: PosStyle.small,
                    runSpacing: PosStyle.small,
                    children: [
                      PosLabeledMoney(
                        '${l10n.productSellingPrice} ',
                        pesos(product.price),
                      ),
                      PosLabeledMoney(
                        '${l10n.productCostPrice} ',
                        pesos(product.cost!),
                      ),
                      Text(
                        l10n.inventoryImportStockSummary(
                          product.stock,
                          product.lowStockLevel,
                        ),
                        style: PosStyle.subtitle,
                      ),
                    ],
                  ),
                ],
              ),
            );
          }
          return PosSurface(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.error_outline, color: PosStyle.error),
                const SizedBox(width: PosStyle.small),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.inventoryImportErrorRow(row.number),
                        style: PosStyle.cardTitle,
                      ),
                      const SizedBox(height: PosStyle.small),
                      Text(
                        row.error ?? l10n.inventoryImportRowHasErrors,
                        style: PosStyle.subtitle,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
