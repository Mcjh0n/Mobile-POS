part of 'cashier_screen.dart';

typedef _ScanResult = ({
  String message,
  String? details,
  bool added,
  bool notFound,
});

void _showRegisterScanner(
  BuildContext context, {
  required String shop,
  required bool admin,
  required VoidCallback onAddProduct,
  required Future<_ScanResult> Function(String) onBarcode,
}) {
  Navigator.of(context, rootNavigator: true).push<void>(
    MaterialPageRoute(
      builder: (_) => AutoLockPause(
        child: _CashierScanner(
          shopName: shop,
          onBarcode: onBarcode,
          isAdmin: admin,
          onAddProduct: onAddProduct,
        ),
      ),
    ),
  );
}

class _CashierScanner extends StatefulWidget {
  const _CashierScanner({
    required this.shopName,
    required this.onBarcode,
    required this.isAdmin,
    this.onAddProduct,
  });

  final String shopName;
  final Future<_ScanResult> Function(String) onBarcode;
  final bool isAdmin;
  final VoidCallback? onAddProduct;

  @override
  State<_CashierScanner> createState() => _CashierScannerState();
}

class _CashierScannerState extends State<_CashierScanner>
    with WidgetsBindingObserver {
  final _camera = MobileScannerController(detectionTimeoutMs: 350);
  _ScanResult? _result;
  String? _lastBarcode;
  final _clock = Stopwatch()..start();
  int? _lastSeen;
  bool _torchOn = false;
  bool _permissionDenied = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_camera.start());
    } else {
      unawaited(_camera.stop());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _camera.dispose();
    super.dispose();
  }

  Future<void> _detect(BarcodeCapture capture) async {
    if (!mounted) return;
    for (final barcode in capture.barcodes) {
      final value = barcode.rawValue;
      if (value == null || value.isEmpty) continue;
      final now = _clock.elapsedMilliseconds;
      // 1.5 second debounce for same barcode
      final repeated =
          value == _lastBarcode && _lastSeen != null && now - _lastSeen! < 1500;
      _lastSeen = now;
      _lastBarcode = value;
      if (repeated) return;
      final result = await widget.onBarcode(value);
      if (!mounted) return;
      setState(() => _result = result);
      if (result.added) {
        HapticFeedback.mediumImpact();
      }
      return;
    }
  }

  void _toggleTorch() {
    _camera.toggleTorch();
    setState(() => _torchOn = !_torchOn);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = appText(context);
    if (_permissionDenied) {
      return Scaffold(
        backgroundColor: PosStyle.scannerBackdrop,
        appBar: AppBar(
          title: Text(localizedShopName(context, widget.shopName)),
          backgroundColor: PosStyle.transparent,
          foregroundColor: PosStyle.scannerOnBackdrop,
        ),
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: PosStyle.page,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.camera_alt_outlined,
                    color: PosStyle.scannerMutedOnBackdrop,
                    size: 64,
                  ),
                  const SizedBox(height: PosStyle.gap),
                  Text(
                    l10n.scannerPermissionRequired,
                    style: TextStyle(
                      color: PosStyle.scannerOnBackdrop,
                      fontSize: 16,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: PosStyle.gap),
                  FilledButton(
                    onPressed: () {
                      // AppSettings.openAppSettings() – not available,
                      // so just pop back
                      Navigator.of(context).pop();
                    },
                    child: Text(l10n.scannerBackToSearch),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: PosStyle.scannerBackdrop,
      body: SafeArea(
        child: Stack(
          children: [
            // Camera
            Positioned.fill(
              child: MobileScanner(
                controller: _camera,
                onDetect: (capture) => unawaited(_detect(capture)),
                errorBuilder: (context, error) {
                  if (error.errorCode ==
                      MobileScannerErrorCode.permissionDenied) {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted) setState(() => _permissionDenied = true);
                    });
                  }
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(PosStyle.inset),
                      child: Text(
                        l10n.scannerCameraUnavailable,
                        style: TextStyle(color: PosStyle.scannerOnBackdrop),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                },
              ),
            ),

            // Scan frame overlay
            Center(
              child: Container(
                width: 260,
                height: 260,
                decoration: BoxDecoration(
                  border: Border.all(
                    color: PosStyle.scannerMutedOnBackdrop,
                    width: 2,
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),

            // Top bar: close + torch
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Padding(
                padding: const EdgeInsets.all(PosStyle.inset),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: IconButton.styleFrom(
                        backgroundColor: PosStyle.scannerCardBackdrop,
                        foregroundColor: PosStyle.scannerOnBackdrop,
                      ),
                      icon: const Icon(Icons.close),
                      tooltip: l10n.scannerClose,
                    ),
                    Expanded(
                      child: DecoratedBox(
                        decoration: const BoxDecoration(
                          color: PosStyle.scannerStrongBackdrop,
                          borderRadius: AppSpace.pill,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpace.sm),
                          child: Text(
                            localizedShopName(context, widget.shopName),
                            style: AppType.row.copyWith(
                              color: AppColors.surface,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: _toggleTorch,
                      style: IconButton.styleFrom(
                        backgroundColor: PosStyle.scannerCardBackdrop,
                        foregroundColor: PosStyle.scannerOnBackdrop,
                      ),
                      icon: Icon(_torchOn ? Icons.flash_on : Icons.flash_off),
                      tooltip: l10n.scannerToggleTorch,
                    ),
                  ],
                ),
              ),
            ),

            if (_result case final result?)
              Positioned(
                bottom: AppSpace.xl,
                left: AppSpace.lg,
                right: AppSpace.lg,
                child: RegisterScanFeedback(
                  message: result.message,
                  details: result.details,
                  added: result.added,
                  onAddProduct: result.notFound && widget.isAdmin
                      ? () {
                          Navigator.pop(context);
                          widget.onAddProduct?.call();
                        }
                      : null,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
