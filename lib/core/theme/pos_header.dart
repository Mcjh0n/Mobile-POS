part of 'app_theme.dart';

class PosHeader extends StatelessWidget {
  const PosHeader({
    super.key,
    required this.shop,
    this.user,
    this.onAlerts,
    this.action,
    this.bottom,
    this.full = true,
    this.avatarName,
    this.showMark = false,
  });

  final String shop;
  final String? user;
  final VoidCallback? onAlerts;
  final Widget? action;
  final Widget? bottom;
  final bool full;
  final String? avatarName;
  final bool showMark;

  String get _avatarInitial {
    final name = (avatarName ?? shop).trim();
    return name.isEmpty ? 'P' : name.characters.first.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = appText(context);
    return AnnotatedRegion(
      value: PosStyle.overlay,
      child: ClipRRect(
        borderRadius: PosStyle.headerRadius,
        child: CustomPaint(
          painter: const _HeaderCircles(),
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: full
                  ? showMark && user == null
                        ? const EdgeInsets.symmetric(
                            horizontal: PosStyle.inset,
                            vertical: PosStyle.gap,
                          )
                        : PosStyle.page
                  : EdgeInsets.symmetric(
                      horizontal: PosStyle.inset,
                      vertical: bottom == null ? PosStyle.ring : PosStyle.inset,
                    ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      if (full || showMark)
                        Container(
                          width: PosStyle.target,
                          height: PosStyle.target,
                          decoration: const BoxDecoration(
                            color: PosStyle.glass,
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            _avatarInitial,
                            maxLines: 1,
                            style: PosStyle.cardTitle.copyWith(
                              color: PosStyle.white,
                            ),
                          ),
                        ),
                      if (full || showMark) const SizedBox(width: PosStyle.gap),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user == null
                                  ? shop
                                  : full
                                  ? l10n.headerGreeting(user!)
                                  : l10n.headerGreetingWithShop(user!, shop),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style:
                                  (full ? PosStyle.greeting : PosStyle.rowTitle)
                                      .copyWith(color: PosStyle.white),
                            ),
                            if (user != null && full)
                              Text(
                                shop,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: PosStyle.body.copyWith(
                                  color: PosStyle.headerText,
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (onAlerts != null)
                        IconButton(
                          tooltip: l10n.lowStockAlerts,
                          onPressed: onAlerts,
                          style: IconButton.styleFrom(
                            backgroundColor: PosStyle.glass,
                            foregroundColor: PosStyle.white,
                            minimumSize: const Size.square(PosStyle.target),
                          ),
                          icon: const Icon(Icons.notifications_none_outlined),
                        ),
                      ?action,
                    ],
                  ),
                  if (bottom != null) ...[
                    const SizedBox(height: PosStyle.gap),
                    bottom!,
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

EdgeInsets posPagePadding(
  BuildContext context, {
  bool includeBottomNav = true,
}) => EdgeInsets.fromLTRB(
  PosStyle.inset,
  PosStyle.inset,
  PosStyle.inset,
  (includeBottomNav ? PosStyle.navHeight + PosStyle.inset : PosStyle.inset) +
      MediaQuery.viewPaddingOf(context).bottom,
);
