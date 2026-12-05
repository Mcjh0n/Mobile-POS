part of 'cashier_screen.dart';

typedef _CashPayment = ({int cash, String? customer, String? vehicle});

Future<_CashPayment?> _requestCashPayment(
  BuildContext context, {
  required int total,
  required bool showCustomerNote,
}) {
  FocusManager.instance.primaryFocus?.unfocus();
  return AppSheet.show<_CashPayment>(
    context,
    title: appText(context).cashPayment,
    aboveDockedNavigation: true,
    scrollContent: false,
    builder: (_) => AutoLockPause(
      child: _PaySheet(total: total, showCustomerNote: showCustomerNote),
    ),
  );
}

Future<Receipt> _saveRegisterPayment(
  CheckoutRepository repository,
  Iterable<_RegisterLine> lines, {
  required String requestId,
  required int discount,
  required int cash,
  required String? pin,
  required String? customer,
  required String? vehicle,
  required String languageCode,
  required AppLocalizations uiText,
}) => repository.checkout(
  [
    for (final line in lines)
      (
        id: line.product.id!,
        barcode: line.product.barcode,
        price: line.product.price,
        quantity: line.quantity,
      ),
  ],
  discount: discount,
  cash: cash,
  adminPin: pin,
  requestId: requestId,
  customer: customer,
  vehicle: vehicle,
  languageCode: languageCode,
  uiText: uiText,
);

class _PaySheet extends StatefulWidget {
  const _PaySheet({required this.total, required this.showCustomerNote});

  final int total;
  final bool showCustomerNote;

  @override
  State<_PaySheet> createState() => _PaySheetState();
}

class _PaySheetState extends State<_PaySheet> {
  final _cashController = TextEditingController();
  String _customer = '';
  String _vehicle = '';
  bool _confirming = false;

  static const _choices = [
    (label: null, value: null),
    (label: 'P100', value: 10000),
    (label: 'P200', value: 20000),
    (label: 'P500', value: 50000),
    (label: 'P1,000', value: 100000),
  ];

  @override
  void dispose() {
    _cashController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = appText(context);
    final cash = _amount(_cashController.text);
    final change = cash == null ? null : cash - widget.total;
    final canConfirm = !_confirming && cash != null && cash >= widget.total;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.sm,
      children: [
        Flexible(
          child: ListView(
            shrinkWrap: true,
            children: [
              Text(l10n.receiptTotal, style: AppType.secondary),
              MoneyText(widget.total),
              const SizedBox(height: AppSpace.md),
              AppAmountField(
                label: l10n.cashReceived,
                controller: _cashController,
                autofocus: true,
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: AppSpace.md),
              Wrap(
                spacing: AppSpace.sm,
                runSpacing: AppSpace.sm,
                children: [
                  for (final choice in _choices)
                    AppFilterChip(
                      label: choice.label ?? l10n.registerExactCash,
                      solidSelected: true,
                      selected: cash == (choice.value ?? widget.total),
                      onSelected: (_) => setState(() {
                        final text = pesoInput(choice.value ?? widget.total);
                        _cashController.value = TextEditingValue(
                          text: text,
                          selection: TextSelection.collapsed(
                            offset: text.length,
                          ),
                        );
                      }),
                    ),
                ],
              ),
              const SizedBox(height: AppSpace.sm),
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: Text(l10n.addCustomer),
                children: [
                  AppTextField(
                    label: l10n.customerNameOptional,
                    onChanged: (value) => _customer = value,
                  ),
                  if (widget.showCustomerNote) ...[
                    const SizedBox(height: AppSpace.md),
                    AppTextField(
                      label: l10n.customerNoteOptional,
                      onChanged: (value) => _vehicle = value,
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
        if (change == null)
          Text(l10n.enterCashToEnable, style: AppType.secondary)
        else if (change < 0 && _cashController.text.isNotEmpty)
          StatusChip(
            label: l10n.registerCashShortBy(pesos(-change)),
            tone: StatusTone.danger,
          )
        else if (change < 0)
          Text(l10n.enterCashToEnable, style: AppType.secondary)
        else
          Row(
            children: [
              Expanded(child: Text(l10n.change, style: AppType.row)),
              Flexible(child: MoneyText(change, color: AppColors.success)),
            ],
          ),
        AppButton(
          label: _confirming ? l10n.processing : l10n.completeSale,
          large: true,
          onPressed: canConfirm
              ? () {
                  setState(() => _confirming = true);
                  Navigator.pop(context, (
                    cash: cash,
                    customer: _customer.trim().isEmpty
                        ? null
                        : _customer.trim(),
                    vehicle: _vehicle.trim().isEmpty ? null : _vehicle.trim(),
                  ));
                }
              : null,
        ),
      ],
    );
  }
}
