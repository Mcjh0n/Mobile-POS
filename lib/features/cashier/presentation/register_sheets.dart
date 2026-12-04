part of 'cashier_screen.dart';

typedef _DiscountChoice = ({int cents, bool isPercent, String label});

Future<({_DiscountChoice choice, String? pin})?> _requestCartDiscount(
  BuildContext context, {
  required bool needsPin,
  required int? subtotal,
  required _DiscountChoice? previous,
}) async {
  final choice = await AppSheet.show<_DiscountChoice>(
    context,
    title: 'Add Discount',
    aboveDockedNavigation: true,
    builder: (_) => _DiscountSheet(
      needsPin: needsPin,
      subtotal: subtotal,
      previous: previous,
    ),
  );
  if (choice == null || !context.mounted) return null;
  if (!needsPin || choice.cents == 0) return (choice: choice, pin: null);
  await WidgetsBinding.instance.endOfFrame;
  if (!context.mounted) return null;
  final pin = await _requestDiscountPin(
    context,
    reason: 'Discount ${choice.label}',
  );
  return pin == null ? null : (choice: choice, pin: pin);
}

class _DiscountSheet extends StatefulWidget {
  const _DiscountSheet({
    required this.needsPin,
    required this.subtotal,
    this.previous,
  });

  final bool needsPin;
  final int? subtotal;
  final _DiscountChoice? previous;

  @override
  State<_DiscountSheet> createState() => _DiscountSheetState();
}

class _DiscountSheetState extends State<_DiscountSheet> {
  late final _controller = TextEditingController(
    text: widget.previous == null ? '' : pesoInput(widget.previous!.cents),
  );
  late bool _isPercent = widget.previous?.isPercent ?? false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final value = _amount(_controller.text);
    final valid = value != null && value > 0 && (!_isPercent || value <= 10000);
    final subtotal = widget.subtotal;
    final preview = !valid || subtotal == null
        ? null
        : _isPercent
        ? ((BigInt.from(subtotal) * BigInt.from(value) + BigInt.from(5000)) ~/
                  BigInt.from(10000))
              .toInt()
        : value;
    final choices = _isPercent ? [5, 10, 15] : [20, 50, 100];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.md,
      children: [
        AppSegmentedControl(
          label: 'Discount type',
          options: const {false: 'Fixed peso', true: 'Percentage'},
          value: _isPercent,
          onChanged: (value) => setState(() {
            _isPercent = value;
            _controller.clear();
          }),
        ),
        if (_isPercent)
          AppTextField(
            label: 'Percentage (%)',
            controller: _controller,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => setState(() {}),
            error: value != null && value > 10000 ? 'Max 100%' : null,
          )
        else
          AppAmountField(
            label: 'Amount (P)',
            controller: _controller,
            onChanged: (_) => setState(() {}),
          ),
        Wrap(
          spacing: AppSpace.sm,
          runSpacing: AppSpace.sm,
          children: [
            for (final choice in choices)
              AppFilterChip(
                label: _isPercent ? '$choice%' : 'P$choice',
                selected: value == choice * 100,
                onSelected: (_) => setState(() => _controller.text = '$choice'),
              ),
          ],
        ),
        if (preview != null)
          Text(
            preview > subtotal!
                ? 'Discount exceeds the subtotal.'
                : 'Discount ${pesos(preview)} · New total ${pesos(subtotal - preview)}',
            style: AppType.body,
          ),
        if (widget.needsPin)
          Text('Admin PIN required to apply', style: AppType.secondary),
        AppButton(
          label: 'Apply',
          large: true,
          onPressed: valid
              ? () => Navigator.pop(context, (
                  cents: value,
                  isPercent: _isPercent,
                  label: _isPercent
                      ? '${_controller.text.trim()}%'
                      : pesos(value),
                ))
              : null,
        ),
        if (widget.previous != null)
          AppButton(
            label: 'Remove',
            kind: AppButtonKind.text,
            onPressed: () =>
                Navigator.pop(context, (cents: 0, isPercent: false, label: '')),
          ),
      ],
    );
  }
}

Future<String?> _requestDiscountPin(
  BuildContext context, {
  required String reason,
}) => AppSheet.show<String>(
  context,
  title: 'Approve discount',
  aboveDockedNavigation: true,
  builder: (_) => _DiscountApprovalSheet(reason: reason),
);

class _DiscountApprovalSheet extends ConsumerStatefulWidget {
  const _DiscountApprovalSheet({required this.reason});

  final String reason;

  @override
  ConsumerState<_DiscountApprovalSheet> createState() =>
      _DiscountApprovalSheetState();
}

class _DiscountApprovalSheetState
    extends ConsumerState<_DiscountApprovalSheet> {
  String _pin = '';
  int _seconds = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    unawaited(_readLockout());
  }

  Future<void> _readLockout() async {
    final manager = LockoutManager(
      ref.read(databaseProvider),
      PlatformTrustedClock(),
    );
    try {
      final status = await manager.status(
        adminApprovalScope,
        0,
        persistClockNormalization: false,
      );
      if (!mounted || !status.isLocked) return;
      setState(() => _seconds = status.secondsRemaining);
      _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
        setState(() => _seconds--);
        if (_seconds == 0) timer.cancel();
      });
    } catch (_) {
      // Checkout still performs the authoritative lockout check.
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpace.md,
    children: [
      Text(widget.reason, style: AppType.body),
      PinDots(entered: _pin.length, label: 'Admin PIN'),
      if (_seconds > 0)
        const StatusChip(
          label: 'Owner approval is temporarily locked.',
          tone: StatusTone.danger,
        ),
      PinKeypad(
        compact: true,
        enabled: true,
        onKey: (key) => setState(() {
          _pin = switch (key) {
            'clear' => '',
            'backspace' when _pin.isNotEmpty => _pin.substring(
              0,
              _pin.length - 1,
            ),
            'backspace' => '',
            _ when _pin.length < 4 => '$_pin$key',
            _ => _pin,
          };
        }),
      ),
      AppButton(
        label: 'Approve',
        onPressed: _pin.length == 4 ? () => Navigator.pop(context, _pin) : null,
      ),
      AppButton(
        label: 'Cancel',
        kind: AppButtonKind.text,
        onPressed: () => Navigator.pop(context),
      ),
    ],
  );
}

class _QuantityEditor extends StatefulWidget {
  const _QuantityEditor({required this.initial, required this.maximum});

  final int initial;
  final int maximum;

  @override
  State<_QuantityEditor> createState() => _QuantityEditorState();
}

class _QuantityEditorState extends State<_QuantityEditor> {
  late final _controller = TextEditingController(text: '${widget.initial}');

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final value = int.tryParse(_controller.text);
    final valid = value != null && value >= 1 && value <= widget.maximum;
    return Column(
      spacing: AppSpace.md,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          spacing: AppSpace.sm,
          children: [
            AppIconButton(
              icon: Icons.remove,
              tooltip: 'Decrease quantity',
              onPressed: value != null && value > 1
                  ? () => setState(() => _controller.text = '${value - 1}')
                  : null,
            ),
            Expanded(
              child: AppTextField(
                label: 'Quantity',
                controller: _controller,
                keyboardType: TextInputType.number,
                formatters: [FilteringTextInputFormatter.digitsOnly],
                onChanged: (_) => setState(() {}),
              ),
            ),
            AppIconButton(
              icon: Icons.add,
              tooltip: 'Increase quantity',
              onPressed: value != null && value < widget.maximum
                  ? () => setState(() => _controller.text = '${value + 1}')
                  : null,
            ),
          ],
        ),
        Text('Only ${widget.maximum} in stock', style: AppType.secondary),
        AppButton(
          label: 'Done',
          onPressed: valid ? () => Navigator.pop(context, value) : null,
        ),
        AppButton(
          label: 'Cancel',
          kind: AppButtonKind.text,
          onPressed: () => Navigator.pop(context),
        ),
      ],
    );
  }
}
