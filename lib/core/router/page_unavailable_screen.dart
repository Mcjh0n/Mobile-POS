import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/data/authentication.dart';
import '../db/app_database.dart';
import '../theme/design_tokens.dart';
import '../utils/app_text.dart';
import '../widgets/app_buttons.dart';
import '../widgets/app_surfaces.dart';

class PageUnavailableScreen extends ConsumerWidget {
  const PageUnavailableScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shop = ref.watch(shopNameProvider).asData?.value ?? defaultShopName;
    return Scaffold(
      body: Column(
        children: [
          AppHeader(shop: shop, showMark: true),
          Expanded(
            child: SafeArea(
              top: false,
              child: Center(
                child: SingleChildScrollView(
                  padding: AppSpace.page,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: AppSpace.authMaxWidth,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.link_off_outlined,
                          size: AppSpace.xxl,
                          color: AppColors.info,
                        ),
                        const SizedBox(height: AppSpace.md),
                        Semantics(
                          header: true,
                          child: Text(
                            appText(context).pageUnavailable,
                            textAlign: TextAlign.center,
                            style: AppType.title,
                          ),
                        ),
                        const SizedBox(height: AppSpace.xl),
                        AppButton(
                          label: appText(context).pageGoHome,
                          onPressed: () => context.go('/home'),
                        ),
                        AppButton(
                          label: appText(context).shopInfoBack,
                          kind: AppButtonKind.text,
                          onPressed: () {
                            if (context.canPop()) {
                              context.pop();
                            } else {
                              context.go('/cashier');
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
