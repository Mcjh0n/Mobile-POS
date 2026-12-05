import 'package:flutter/material.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';

import '../../../core/utils/app_text.dart';
import '../../../core/db/app_database.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_button_column.dart';
import '../../../core/widgets/app_surfaces.dart';
import '../../auth/data/authentication.dart';
import '../data/printer_repository.dart';
import '../../settings/data/settings_repository.dart';

class PrinterScreen extends ConsumerStatefulWidget {
  const PrinterScreen({super.key});

  @override
  ConsumerState<PrinterScreen> createState() => _PrinterScreenState();
}

class _PrinterScreenState extends ConsumerState<PrinterScreen> {
  late final AppLifecycleListener _lifecycle;
  List<BluetoothInfo> _devices = [];
  String? _configuredAddress;
  bool? _autoPrint;
  bool _loadedDevices = false;
  bool _working = false;
  bool _returningFromPairing = false;
  String? _message;

  PrinterRepository get _printer => ref.read(printerRepositoryProvider);

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () {
        if (_returningFromPairing) {
          _returningFromPairing = false;
          _load(requestPermission: true);
        } else if (!_working) {
          ref.invalidate(printerConnectedProvider);
        }
      },
    );
    Future.microtask(_load);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _load({bool requestPermission = false}) => _run(() async {
    final configuredAddress = await _printer.configuredPrinterAddress();
    if (!mounted) return;
    _configuredAddress = configuredAddress;
    if (ref.read(sessionProvider)?.isAdmin == true) {
      final autoPrint = await _printer.autoPrintEnabled();
      if (!mounted) return;
      _autoPrint = autoPrint;
    }
    if (!_printer.supported) return;
    try {
      final devices = await _printer.paired(
        requestPermission: requestPermission,
      );
      if (!mounted) return;
      _devices = devices;
      _loadedDevices = true;
    } on PrinterException {
      if (requestPermission) rethrow;
    }
  });

  Future<void> _openBluetoothSettings() => _run(() async {
    _returningFromPairing = true;
    try {
      await _printer.openPairing();
    } catch (_) {
      _returningFromPairing = false;
      rethrow;
    }
  });

  Future<void> _savePaperWidth(int width) async {
    final options = ref.read(receiptOptionsProvider).asData?.value;
    if (options == null) {
      if (mounted) {
        setState(() => _message = appText(context).printerSettingsLoading);
      }
      return;
    }
    await _run(() async {
      await ref.read(settingsRepositoryProvider).saveReceiptOptions((
        paperWidth: width,
        copies: options.copies,
        showCashier: options.showCashier,
        showCustomer: options.showCustomer,
        showBarcode: options.showBarcode,
        showDisclaimer: options.showDisclaimer,
        footer: options.footer,
        returnPolicy: options.returnPolicy,
      ));
      ref.invalidate(receiptOptionsProvider);
    });
  }

  Future<void> _run(Future<void> Function() action) async {
    if (!mounted || _working) return;
    setState(() {
      _working = true;
      _message = null;
    });
    try {
      await ref.read(printerStartupProvider.future);
      if (mounted) await action();
    } on PrinterException catch (error) {
      if (mounted) _message = error.localizedMessage(appText(context));
    } catch (_) {
      if (mounted) _message = appText(context).printerActionFailed;
    } finally {
      if (mounted) {
        ref.invalidate(printerConnectedProvider);
        setState(() => _working = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = appText(context);
    final shopName =
        ref.watch(shopNameProvider).asData?.value ?? defaultShopName;
    final admin = ref.watch(sessionProvider)?.isAdmin == true;
    final status = ref.watch(printerConnectedProvider);
    final connected = status.asData?.value == true;
    final supported = ref.watch(printerRepositoryProvider).supported;
    final receiptOptions = ref.watch(receiptOptionsProvider);
    final options = receiptOptions.asData?.value;
    String? connectedName;
    if (_configuredAddress != null) {
      for (final device in _devices) {
        if (device.macAdress == _configuredAddress) {
          connectedName = device.name.isEmpty ? l10n.printerTitle : device.name;
          break;
        }
      }
    }

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 72,
        automaticallyImplyLeading: false,
        leading: IconButton(
          tooltip: l10n.printerBack,
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/settings');
            }
          },
          icon: const Icon(Icons.arrow_back),
        ),
        title: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.printerTitle,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            Text(
              localizedShopName(context, shopName),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            PosStyle.inset,
            PosStyle.inset,
            PosStyle.inset,
            PosStyle.inset,
          ),
          children: [
            AppCard(
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  connected
                      ? Icons.bluetooth_connected
                      : Icons.bluetooth_outlined,
                ),
                title: Text(
                  connected
                      ? l10n.printerConnectedTo(
                          connectedName ?? l10n.printerTitle,
                        )
                      : !supported
                      ? l10n.printerAvailableOnAndroid
                      : status.isLoading
                      ? l10n.printerCheckingConnection
                      : l10n.printerNotConnected,
                  style: PosStyle.cardTitle,
                ),
                subtitle: Text(
                  l10n.printerPaperType(options?.paperWidth ?? 58),
                ),
              ),
            ),
            const SizedBox(height: PosStyle.inset),
            if (_working) const LinearProgressIndicator(),
            if (_message case final message?)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: PosStyle.gap),
                child: Text(message),
              ),
            if (supported) ...[
              Text(l10n.printerTitle, style: PosStyle.section),
              const SizedBox(height: PosStyle.gap),
              AppButtonColumn(
                children: [
                  if (admin)
                    SizedBox(
                      height: 56,
                      child: FilledButton.icon(
                        onPressed: _working ? null : _openBluetoothSettings,
                        icon: const Icon(Icons.add_link_outlined),
                        label: Text(l10n.printerAddPair),
                      ),
                    ),
                  SizedBox(
                    height: 56,
                    child: OutlinedButton.icon(
                      onPressed: _working
                          ? null
                          : () => _load(requestPermission: true),
                      icon: const Icon(Icons.bluetooth_searching),
                      label: Text(l10n.printerFindPaired),
                    ),
                  ),
                  SizedBox(
                    height: 56,
                    child: OutlinedButton.icon(
                      onPressed: _working || !connected
                          ? null
                          : () => _run(() async {
                              await _printer.testPrint(
                                shopName,
                                languageCode: l10n.localeName,
                              );
                              if (mounted) _message = l10n.printerTestSent;
                            }),
                      style: OutlinedButton.styleFrom(
                        backgroundColor: connected
                            ? PosStyle.white
                            : PosStyle.chip,
                        disabledBackgroundColor: PosStyle.chip,
                        disabledForegroundColor: PosStyle.hint,
                        foregroundColor: PosStyle.ink,
                      ),
                      icon: const Icon(Icons.print_outlined),
                      label: Text(l10n.printerTest),
                    ),
                  ),
                ],
              ),
              if (!connected)
                Padding(
                  padding: const EdgeInsets.only(top: PosStyle.small),
                  child: Text(
                    l10n.printerConnectFirst,
                    style: PosStyle.hintText,
                  ),
                ),
              if (_loadedDevices && _devices.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: PosStyle.inset),
                  child: AppCard(
                    child: Column(
                      children: [
                        const Icon(
                          Icons.bluetooth_disabled_outlined,
                          size: 32,
                          color: PosStyle.hint,
                        ),
                        const SizedBox(height: PosStyle.small),
                        Text(l10n.printerNone, style: PosStyle.cardTitle),
                        const SizedBox(height: PosStyle.small),
                        Text(
                          l10n.printerPairInAndroid,
                          textAlign: TextAlign.center,
                          style: PosStyle.subtitle,
                        ),
                      ],
                    ),
                  ),
                ),
              for (final device in _devices)
                Padding(
                  padding: const EdgeInsets.only(top: PosStyle.gap),
                  child: AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          device.name.isEmpty
                              ? l10n.printerBluetoothDevice
                              : device.name,
                          style: PosStyle.cardTitle,
                        ),
                        const SizedBox(height: PosStyle.ring),
                        Text(device.macAdress, style: PosStyle.subtitle),
                        const SizedBox(height: PosStyle.gap),
                        Wrap(
                          spacing: PosStyle.small,
                          runSpacing: PosStyle.small,
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            if (connected &&
                                device.macAdress == _configuredAddress)
                              PosChip(
                                l10n.printerConnected,
                                icon: Icons.check_circle_outline,
                                tone: PosTone.success,
                              )
                            else
                              OutlinedButton(
                                onPressed: _working
                                    ? null
                                    : () => _run(() async {
                                        await _printer.connect(
                                          device.macAdress,
                                        );
                                        _configuredAddress = device.macAdress;
                                      }),
                                child: Text(l10n.printerConnect),
                              ),
                            if (admin)
                              Tooltip(
                                message: l10n.printerForgetDevice,
                                child: TextButton.icon(
                                  onPressed: _working
                                      ? null
                                      : _openBluetoothSettings,
                                  icon: const Icon(Icons.bluetooth_disabled),
                                  label: Text(l10n.printerForget),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
            ],
            const SizedBox(height: PosStyle.roomy),
            Text(l10n.printerOptions, style: PosStyle.section),
            const SizedBox(height: PosStyle.gap),
            Text(l10n.printerPaperWidth, style: PosStyle.cardTitle),
            const SizedBox(height: PosStyle.small),
            SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 58, label: Text('58 mm')),
                ButtonSegment(value: 80, label: Text('80 mm')),
              ],
              selected: {options?.paperWidth ?? 58},
              onSelectionChanged: !_working && admin && options != null
                  ? (selected) => _savePaperWidth(selected.first)
                  : null,
            ),
            const SizedBox(height: PosStyle.gap),
            if (admin && _autoPrint != null)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.printerAutoPrint),
                subtitle: Text(l10n.printerAutoPrintHelper),
                value: _autoPrint!,
                onChanged: _working
                    ? null
                    : (value) => _run(() async {
                        await _printer.setAutoPrint(value);
                        if (mounted) ref.invalidate(printerAutoPrintProvider);
                        if (mounted) _autoPrint = value;
                      }),
              ),
          ],
        ),
      ),
    );
  }
}
