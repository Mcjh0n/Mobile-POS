part of 'cashier_screen.dart';

mixin _RegisterFeedback on ConsumerState<CashierScreen> {
  OverlayEntry? _toastOverlay;
  Timer? _toastTimer;

  @override
  void dispose() {
    _removeToastOverlay();
    super.dispose();
  }

  void _showAddedToast(String message) {
    _removeToastOverlay();
    final overlay = Overlay.of(context, rootOverlay: false);
    _toastOverlay = OverlayEntry(
      builder: (context) => Positioned(
        top: MediaQuery.paddingOf(context).top + PosStyle.inset,
        left: PosStyle.inset,
        right: PosStyle.inset,
        child: IgnorePointer(
          child: Center(
            child: Material(
              borderRadius: PosStyle.pill,
              color: PosStyle.navy,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: PosStyle.inset,
                  vertical: PosStyle.small,
                ),
                child: Text(
                  message,
                  style: PosStyle.body.copyWith(color: PosStyle.white),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    overlay.insert(_toastOverlay!);
    _toastTimer = Timer(const Duration(milliseconds: 1500), () {
      if (mounted) _removeToastOverlay();
    });
  }

  void _removeToastOverlay() {
    _toastTimer?.cancel();
    _toastTimer = null;
    _toastOverlay?.remove();
    _toastOverlay?.dispose();
    _toastOverlay = null;
  }

  void _showToast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }
}
