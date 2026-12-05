import 'package:flutter/material.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/utils/app_text.dart';
import '../../../core/config/app_language.dart';
import '../../../core/config/store_template.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_button_column.dart';
import '../../../core/widgets/app_surfaces.dart';
import '../../../core/widgets/settings_row.dart';
import '../../auth/data/authentication.dart';
import '../../cashier/presentation/cart_activity.dart';
import '../../printer/data/printer_repository.dart';
import '../../auth/data/recovery_repository.dart';
import '../../inventory/data/category_repository.dart';
import '../data/settings_repository.dart';
import 'settings_group_card.dart';
import 'settings_preferences_sheet.dart';

part 'settings_screen_actions.part.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen>
    with _SettingsScreenActions {
  @override
  Widget build(BuildContext context) {
    final l10n = appText(context);
    final session = ref.watch(sessionProvider);
    final activity = ref.watch(cartActivityProvider);
    final admin = session?.isAdmin == true;
    final shop = admin ? ref.watch(shopInfoProvider) : null;
    final receiptOptions = admin ? ref.watch(receiptOptionsProvider) : null;
    final recovery = admin ? ref.watch(recoveryStatusProvider) : null;
    final autoPrint = admin ? ref.watch(printerAutoPrintProvider) : null;
    final printerStatus = ref.watch(printerConnectedProvider);
    final printerLabel = printerStatus.isLoading
        ? l10n.settingsCheckingConnection
        : printerStatus.asData?.value == true
        ? l10n.settingsConnected
        : l10n.settingsNotConnected;
    final language = ref.watch(appLanguageProvider);
    final template = admin ? ref.watch(storeTemplateProvider) : null;

    return ListView(
      padding: posPagePadding(context),
      children: [
        Padding(
          padding: EdgeInsets.only(bottom: PosStyle.gap),
          child: Text(l10n.settingsTitle, style: PosStyle.greeting),
        ),
        SettingsGroupCard(
          title: l10n.settingsPreferences,
          rows: [
            language.when(
              loading: PosSkeleton.new,
              error: (_, _) => PosState(
                l10n.couldNotLoadLanguage,
                Icons.error_outline,
                onRetry: () => ref.invalidate(appLanguageProvider),
              ),
              data: (value) => SettingsRow(
                icon: Icons.language_outlined,
                title: l10n.settingsLanguageRow,
                subtitle: languageName(l10n, value),
                trailing: _chevron,
                onTap: _saving ? null : () => _chooseLanguage(value),
              ),
            ),
            if (admin)
              template!.when(
                loading: PosSkeleton.new,
                error: (_, _) => PosState(
                  l10n.couldNotLoadTemplate,
                  Icons.error_outline,
                  onRetry: () => ref.invalidate(storeTemplateProvider),
                ),
                data: (value) => SettingsRow(
                  icon: Icons.storefront_outlined,
                  title: l10n.settingsTemplateRow,
                  subtitle: templateName(l10n, value),
                  trailing: _chevron,
                  onTap: _saving ? null : () => _chooseTemplate(value),
                ),
              ),
          ],
        ),
        if (admin && recovery?.asData?.value.saved == false)
          AppCard(
            child: Row(
              children: [
                const Icon(Icons.key_outlined, color: PosStyle.blue),
                const SizedBox(width: PosStyle.gap),
                Expanded(
                  child: Text(
                    l10n.settingsRecoveryPrompt,
                    style: PosStyle.body,
                  ),
                ),
                TextButton(
                  onPressed: () => context.push('/settings/security'),
                  child: Text(l10n.settingsSetUp),
                ),
              ],
            ),
          ),
        if (admin)
          SettingsGroupCard(
            title: l10n.settingsShop,
            rows: [
              shop!.when(
                loading: PosSkeleton.new,
                error: (_, _) => PosState(
                  l10n.settingsCouldNotLoadShop,
                  Icons.error_outline,
                  onRetry: () => ref.invalidate(shopInfoProvider),
                ),
                data: (info) => SettingsRow(
                  title: l10n.settingsShopInfo,
                  icon: Icons.storefront_outlined,
                  subtitle: info.name,
                  trailing: _chevron,
                  onTap: () => context.push('/settings/shop-info'),
                ),
              ),
              receiptOptions!.when(
                loading: PosSkeleton.new,
                error: (_, _) => PosState(
                  l10n.settingsCouldNotLoadReceipt,
                  Icons.error_outline,
                  onRetry: () => ref.invalidate(receiptOptionsProvider),
                ),
                data: (options) => SettingsRow(
                  title: l10n.settingsReceipt,
                  icon: Icons.receipt_long_outlined,
                  subtitle: l10n.settingsReceiptSummary(
                    options.paperWidth,
                    l10n.settingsCopyCount(options.copies),
                  ),
                  trailing: _chevron,
                  onTap: () => context.push('/settings/receipt'),
                ),
              ),
            ],
          ),
        SettingsGroupCard(
          title: l10n.settingsDevices,
          rows: [
            _link(
              context,
              l10n.settingsPrinter,
              Icons.print_outlined,
              '/settings/printer',
              subtitle: printerLabel,
            ),
            if (autoPrint?.asData case final value? when admin)
              SettingsRow(
                icon: Icons.receipt_long_outlined,
                title: l10n.settingsAutoPrint,
                subtitle: value.value ? l10n.settingsOn : l10n.settingsOff,
                onTap: _saving ? null : () => _setAutoPrint(!value.value),
                trailing: MergeSemantics(
                  child: Semantics(
                    label: l10n.settingsAutoPrint,
                    child: Switch(
                      activeThumbColor: PosStyle.blue,
                      value: value.value,
                      onChanged: _saving ? null : _setAutoPrint,
                    ),
                  ),
                ),
              ),
            if (admin && autoPrint?.isLoading == true)
              const LinearProgressIndicator(),
            if (admin && autoPrint?.hasError == true)
              PosState(
                l10n.settingsCouldNotLoadAutoPrint,
                Icons.error_outline,
                onRetry: () => ref.invalidate(printerAutoPrintProvider),
              ),
          ],
        ),
        if (admin)
          SettingsGroupCard(
            title: l10n.settingsData,
            rows: [
              if (ref.watch(inventoryDisplayProvider).value case final display?)
                SettingsRow(
                  icon: Icons.inventory_2_outlined,
                  title: l10n.settingsHomeInventoryValue,
                  subtitle: display.showOnHome
                      ? l10n.settingsOn
                      : l10n.settingsOff,
                  trailingWidth: 64,
                  onTap: _saving
                      ? null
                      : () => _setHomeInventoryValue(!display.showOnHome),
                  trailing: MergeSemantics(
                    child: Semantics(
                      label: l10n.settingsHomeInventoryValue,
                      child: Switch(
                        value: display.showOnHome,
                        onChanged: _saving ? null : _setHomeInventoryValue,
                      ),
                    ),
                  ),
                ),
              _link(
                context,
                l10n.settingsCategories,
                Icons.category_outlined,
                '/settings/categories',
                subtitle: l10n.settingsManageCategories,
              ),
              _link(
                context,
                l10n.settingsBackupRestore,
                Icons.backup_outlined,
                '/settings/backup',
                subtitle: l10n.settingsManageSavedData,
                enabled: !activity.paying,
              ),
              _link(
                context,
                l10n.settingsAuditLog,
                Icons.history_outlined,
                '/settings/audit-log',
                subtitle: l10n.settingsReadChanges,
              ),
            ],
          ),
        SettingsGroupCard(
          title: l10n.settingsAccount,
          rows: [
            if (admin)
              _link(
                context,
                l10n.settingsSecurity,
                Icons.security_outlined,
                '/settings/security',
                subtitle: l10n.settingsAutoLockRecovery,
              ),
            if (session != null)
              _link(
                context,
                l10n.settingsChangePin,
                Icons.password_outlined,
                '/settings/change-pin',
                subtitle: l10n.settingsUpdatePin,
              ),
            if (admin)
              _link(
                context,
                l10n.settingsUsers,
                Icons.group_outlined,
                '/settings/users',
                subtitle: l10n.settingsManageCashiers,
              ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: PosStyle.inset),
          child: OutlinedButton.icon(
            onPressed: _saving || activity.paying ? null : _changeUser,
            icon: const Icon(Icons.switch_account_outlined),
            label: Text(l10n.settingsChangeUser),
          ),
        ),
      ],
    );
  }

  Widget _link(
    BuildContext context,
    String label,
    IconData icon,
    String route, {
    required String subtitle,
    bool enabled = true,
  }) => SettingsRow(
    icon: icon,
    title: label,
    subtitle: subtitle,
    trailing: _chevron,
    onTap: enabled ? () => context.push(route) : null,
  );

  static const _chevron = Icon(
    Icons.chevron_right,
    size: PosStyle.roomy,
    color: PosStyle.blue,
  );
}
