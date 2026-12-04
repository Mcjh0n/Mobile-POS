import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../core/theme/design_tokens.dart';
import '../core/widgets/app_button_column.dart';
import '../core/widgets/app_buttons.dart';
import '../core/widgets/app_choices.dart';
import '../core/widgets/app_fields.dart';
import '../core/widgets/app_lists.dart';
import '../core/widgets/app_overlays.dart';
import '../core/widgets/app_surfaces.dart';
import '../core/widgets/docked_bottom_nav.dart';
import '../core/widgets/pin_dots.dart';
import '../core/widgets/pin_keypad.dart';
import '../core/widgets/settings_row.dart';

void main() {
  if (kDebugMode) runApp(const DesignGalleryApp());
}

class DesignGalleryApp extends StatelessWidget {
  const DesignGalleryApp({super.key, this.initialScale = 1});

  final double initialScale;

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Design gallery',
    theme: buildAppTheme(),
    home: DesignGallery(initialScale: initialScale),
  );
}

class DesignGallery extends StatefulWidget {
  const DesignGallery({super.key, required this.initialScale});

  final double initialScale;

  @override
  State<DesignGallery> createState() => _DesignGalleryState();
}

class _DesignGalleryState extends State<DesignGallery> {
  static const _shop = 'Sample shop';
  static const _sections = {
    0: 'Headers and cards',
    1: 'Buttons and fields',
    2: 'Selections and feedback',
    3: 'Lists and PIN entry',
  };
  static const _categories = {'brakes': 'Brakes', 'electrical': 'Electrical'};

  late double _scale = widget.initialScale;
  int _section = 0;
  int _destination = 0;
  String _selection = 'left';
  String? _category;
  bool _filter = false;
  String _pin = '';

  void _noop() {}

  @override
  Widget build(BuildContext context) => MediaQuery(
    data: MediaQuery.of(context)
        .copyWith(textScaler: TextScaler.linear(_scale)),
    child: Scaffold(
      appBar: const AppPageBar(title: 'Design gallery', shop: _shop),
      body: ListView(
        padding: AppSpace.page,
        children: [
          AppSegmentedControl(
            label: 'Text scale',
            options: {1.0: '1.0×', 1.3: '1.3×'},
            value: _scale,
            onChanged: (value) => setState(() => _scale = value),
          ),
          const SizedBox(height: AppSpace.md),
          DropdownButton<int>(
            value: _section,
            isExpanded: true,
            itemHeight: AppSpace.largeTarget,
            onChanged: (value) {
              if (value != null) setState(() => _section = value);
            },
            items: [
              for (final entry in _sections.entries)
                DropdownMenuItem(value: entry.key, child: Text(entry.value)),
            ],
          ),
          const SizedBox(height: AppSpace.xl),
          ...switch (_section) {
            0 => _surfaces(),
            1 => _inputs(),
            2 => _feedback(context),
            _ => _lists(),
          }.expand((widget) => [widget, const SizedBox(height: AppSpace.md)]),
          const SizedBox(height: AppSpace.xl),
        ],
      ),
      bottomNavigationBar: DockedBottomNav(
        currentIndex: _destination,
        onSelected: (value) => setState(() => _destination = value),
      ),
    ),
  );

  List<Widget> _surfaces() => [
    AppHeader(shop: _shop, user: 'Mika', home: true, onAlerts: _noop),
    AppHeader(shop: _shop, onAlerts: _noop),
    AppSectionHeader(
      title: 'Today',
      action: AppButton(
        label: 'See details',
        kind: AppButtonKind.text,
        onPressed: _noop,
      ),
    ),
    const AppHeroCard(label: 'Net sales', centavos: 123450),
    const StatCard(label: 'Transactions', value: '24'),
    const AppCard(label: 'Cart total', child: MoneyText(123450)),
  ];

  List<Widget> _inputs() => [
    AppButtonColumn(
      children: [
        AppButton(label: 'Primary', onPressed: _noop, large: true),
        AppButton(
          label: 'Secondary',
          kind: AppButtonKind.secondary,
          onPressed: _noop,
        ),
        AppButton(
          label: 'Text action',
          kind: AppButtonKind.text,
          onPressed: _noop,
        ),
        AppButton(
          label: 'Delete',
          kind: AppButtonKind.danger,
          onPressed: _noop,
        ),
        const AppButton(label: 'Disabled', onPressed: null),
        const AppButton(label: 'Saving', onPressed: null, loading: true),
      ],
    ),
    Wrap(
      spacing: AppSpace.sm,
      children: [
        AppIconButton(
          icon: Icons.qr_code_scanner_outlined,
          tooltip: 'Scan barcode',
          onPressed: _noop,
          filled: true,
        ),
        AppIconButton(
          icon: Icons.add_outlined,
          tooltip: 'Add item',
          onPressed: _noop,
        ),
        const AppIconButton(
          icon: Icons.print_outlined,
          tooltip: 'Printer unavailable',
          onPressed: null,
        ),
      ],
    ),
    const AppTextField(
      label: 'Product name',
      hint: 'Enter a name',
      helper: 'Use the name on the label.',
    ),
    const AppTextField(label: 'Barcode', error: 'Enter a valid barcode.'),
    const AppTextField(label: 'Locked field', enabled: false),
    const AppAmountField(
      label: 'Selling price',
      helper: 'Enter the amount in pesos.',
    ),
    AppDropdownField(
      label: 'Category',
      options: _categories,
      value: _category,
      onChanged: (value) => setState(() => _category = value),
    ),
    const AppDropdownField(
      label: 'Archived category',
      options: _categories,
      value: 'brakes',
      onChanged: null,
    ),
    const AppSearchField(label: 'Search inventory', hint: 'Name or barcode'),
  ];

  List<Widget> _feedback(BuildContext context) => [
    AppSegmentedControl(
      label: 'Report type',
      options: const {'left': 'Transactions', 'right': 'Items sold'},
      value: _selection,
      onChanged: (value) => setState(() => _selection = value),
    ),
    const AppSegmentedControl(
      label: 'Unavailable report',
      options: {'left': 'Transactions', 'right': 'Items sold'},
      value: 'left',
      onChanged: null,
    ),
    Wrap(
      spacing: AppSpace.sm,
      runSpacing: AppSpace.sm,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        AppFilterChip(
          label: 'Low stock',
          selected: _filter,
          onSelected: (value) => setState(() => _filter = value),
        ),
        const AppFilterChip(
          label: 'Disabled',
          selected: false,
          onSelected: null,
        ),
        const StatusChip(label: 'In stock', tone: StatusTone.success),
        const StatusChip(label: 'Low stock', tone: StatusTone.warning),
        const StatusChip(label: 'Out of stock', tone: StatusTone.danger),
        const StatusChip(label: 'Pending', tone: StatusTone.info),
        const AppBadge(label: '3 items'),
      ],
    ),
    AppButton(
      label: 'Open sheet',
      kind: AppButtonKind.secondary,
      onPressed: () => AppSheet.show<void>(
        context,
        title: 'Example sheet',
        aboveDockedNavigation: true,
        builder: (_) => const AppTextField(label: 'Notes'),
      ),
    ),
    AppButton(
      label: 'Open confirmation',
      kind: AppButtonKind.secondary,
      onPressed: () => showDialog<String>(
        context: context,
        builder: (_) => const AppConfirmDialog(
          title: 'Save changes?',
          message: 'Your changes will be saved.',
          confirmLabel: 'Save',
        ),
      ),
    ),
    AppButton(
      label: 'Open destructive confirmation',
      kind: AppButtonKind.secondary,
      onPressed: () => showDialog<String>(
        context: context,
        builder: (_) => const AppConfirmDialog(
          title: 'Void sale?',
          message: 'Stock will be restored.',
          confirmLabel: 'Void sale',
          destructive: true,
          reasonLabel: 'Reason',
        ),
      ),
    ),
    AppButton(
      label: 'Show snackbar',
      kind: AppButtonKind.secondary,
      onPressed: () =>
          AppSnackbar.show(context, 'Item removed.', onUndo: _noop),
    ),
    EmptyState(
      message: 'There are no items yet.',
      icon: Icons.inventory_2_outlined,
      actionLabel: 'Add your first item',
      onAction: _noop,
    ),
    ErrorState(message: 'Could not load items.', retry: _noop),
    const LoadingSkeleton(),
  ];

  List<Widget> _lists() => [
    AppCard(
      child: AppListRow(
        title: 'Receipt 1042',
        subtitle: 'Mika · 9:15 AM',
        icon: Icons.receipt_long_outlined,
        onTap: _noop,
      ),
    ),
    AppCard(
      child: SettingsRow(
        icon: Icons.print_outlined,
        title: 'Printer',
        subtitle: 'Bluetooth printer',
        onTap: _noop,
      ),
    ),
    SizedBox(
      height: AppSpace.nav * 3,
      child: AppSectionedList(
        sections: [
          for (final label in ['Today', 'Yesterday'])
            AppListSection(
              label: label,
              count: 3,
              builder: (_, index) => AppListRow(title: 'Receipt ${index + 1}'),
            ),
        ],
      ),
    ),
    PinDots(entered: _pin.length),
    const PinDots(entered: 4, error: true, label: 'Incorrect PIN'),
    PinKeypad(enabled: true, onKey: _press),
    PinKeypad(enabled: false, onKey: _press),
  ];

  void _press(String key) => setState(() {
    _pin = switch (key) {
      'clear' => '',
      'backspace' when _pin.isNotEmpty => _pin.substring(0, _pin.length - 1),
      'backspace' => '',
      _ when _pin.length < 4 => '$_pin$key',
      _ => _pin,
    };
  });
}
