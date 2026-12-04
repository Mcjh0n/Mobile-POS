part of 'cashier_screen.dart';

typedef _CashPayment = ({int cash, String? customer, String? vehicle});

Future<_CashPayment?> _requestCashPayment(
  BuildContext context, {
  required int total,
}) {
  FocusManager.instance.primaryFocus?.unfocus();
  return AppSheet.show<_CashPayment>(
    context,
    title: 'Cash payment',
    aboveDockedNavigation: true,
    scrollContent: false,
    builder: (_) => AutoLockPause(child: _PaySheet(total: total)),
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
);

class _PaySheet extends StatefulWidget {
  const _PaySheet({required this.total});

  final int total;

  @override
  State<_PaySheet> createState() => _PaySheetState();
}

class _PaySheetState extends State<_PaySheet> {
  final _cashController = TextEditingController();
  String _customer = '';
  String _vehicle = '';
  bool _confirming = false;

  static const _choices = [
    (label: 'Exact', value: null),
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
              Text('Total', style: AppType.secondary),
              MoneyText(widget.total),
              const SizedBox(height: AppSpace.md),
              AppAmountField(
                label: 'Cash received',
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
                      label: choice.label,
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
                title: const Text('Add customer'),
                children: [
                  AppTextField(
                    label: 'Name (optional)',
                    onChanged: (value) => _customer = value,
                  ),
                  const SizedBox(height: AppSpace.md),
                  AppTextField(
                    label: 'Motorcycle model / plate (optional)',
                    onChanged: (value) => _vehicle = value,
                  ),
                ],
              ),
            ],
          ),
        ),
        if (change == null)
          Text(
            'Enter the cash received to enable payment.',
            style: AppType.secondary,
          )
        else if (change < 0 && _cashController.text.isNotEmpty)
          StatusChip(
            label: 'Short by ${pesos(-change)}',
            tone: StatusTone.danger,
          )
        else if (change < 0)
          Text(
            'Enter the cash received to enable payment.',
            style: AppType.secondary,
          )
        else
          Row(
            children: [
              Expanded(child: Text('Change', style: AppType.row)),
              Flexible(child: MoneyText(change, color: AppColors.success)),
            ],
          ),
        AppButton(
          label: _confirming ? 'Processing…' : 'Complete sale',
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
