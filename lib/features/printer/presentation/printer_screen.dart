import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';

import '../../../core/db/app_database.dart';
import '../../../core/theme/app_theme.dart';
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
      if (mounted) _message = error.message;
    } catch (_) {
      if (mounted) _message = 'Printer action failed. Please try again.';
    } finally {
      if (mounted) {
        ref.invalidate(printerConnectedProvider);
        setState(() => _working = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final shopName =
        ref.watch(shopNameProvider).asData?.value ?? defaultShopName;
    final admin = ref.watch(sessionProvider)?.isAdmin == true;
    final status = ref.watch(printerConnectedProvider);
    final connected = status.asData?.value == true;
    final supported = ref.watch(printerRepositoryProvider).supported;
    final paperWidth = ref
        .watch(receiptOptionsProvider)
        .asData
        ?.value
        .paperWidth;

    return Scaffold(
      appBar: AppBar(title: Text(shopName)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(PosStyle.inset),
          children: [
            Text(
              'Bluetooth printer',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            PosSurface(
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  connected
                      ? Icons.bluetooth_connected
                      : Icons.bluetooth_outlined,
                ),
                title: connected
                    ? const Align(
                        alignment: Alignment.centerLeft,
                        child: PosChip(
                          'Connected',
                          icon: Icons.check_circle_outline,
                          tone: PosTone.success,
                        ),
                      )
                    : Text(
                        !supported
                            ? 'Available on Android'
                            : status.isLoading
                            ? 'Checking connection...'
                            : 'Not connected',
                      ),
                subtitle: Text('${paperWidth ?? 58} mm ESC/POS'),
              ),
            ),
            if (_working) const LinearProgressIndicator(),
            if (_message case final message?)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: PosStyle.gap),
                child: Text(message),
              ),
            if (supported) ...[
              if (admin)
                OutlinedButton.icon(
                  onPressed: _working
                      ? null
                      : () => _run(() async {
                          _returningFromPairing = true;
                          try {
                            await _printer.openPairing();
                          } catch (_) {
                            _returningFromPairing = false;
                            rethrow;
                          }
                        }),
                  icon: const Icon(Icons.add_link_outlined),
                  label: const Text('Add / Pair printer'),
                ),
              OutlinedButton.icon(
                onPressed: _working
                    ? null
                    : () => _load(requestPermission: true),
                icon: const Icon(Icons.bluetooth_searching),
                label: const Text('Find paired printers'),
              ),
              if (_loadedDevices && _devices.isEmpty)
                const PosState(
                  'No paired printers found.',
                  Icons.bluetooth_disabled_outlined,
                ),
              for (final device in _devices)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    device.name.isEmpty ? 'Bluetooth device' : device.name,
                  ),
                  subtitle: Text(device.macAdress),
                  trailing: TextButton(
                    onPressed: _working
                        ? null
                        : () => _run(() => _printer.connect(device.macAdress)),
                    child: const Text('Connect'),
                  ),
                ),
              FilledButton.icon(
                onPressed: _working || !connected
                    ? null
                    : () => _run(() async {
                        await _printer.testPrint(shopName);
                        if (mounted) _message = 'Test print sent.';
                      }),
                icon: const Icon(Icons.print_outlined),
                label: const Text('Test print'),
              ),
            ],
            if (admin && _autoPrint != null)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Auto-print receipt'),
                subtitle: const Text('Print after payment when connected'),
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
