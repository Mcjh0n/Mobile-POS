part of 'settings_screen.dart';

mixin _SettingsScreenActions on ConsumerState<SettingsScreen> {
  bool _saving = false;
  Future<void> _chooseLanguage(AppLanguage selected) async {
    final l10n = appText(context);
    final choice = await showLanguagePreferenceSheet(
      context,
      selected: selected,
    );
    if (!mounted || choice == null || choice == selected) return;
    setState(() => _saving = true);
    try {
      await ref.read(settingsRepositoryProvider).saveLanguagePreference(choice);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.couldNotSavePreferences)));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _chooseTemplate(StoreTemplate selected) async {
    final l10n = appText(context);
    if (ref.read(cartActivityProvider).paying) return;
    final choice = await showStoreTemplateSheet(context, selected: selected);
    if (!mounted || choice == null || choice == selected) return;
    setState(() => _saving = true);
    try {
      await ref.read(categoryRepositoryProvider).applyStoreTemplate(choice);
      ref.invalidate(storeTemplateProvider);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.couldNotSavePreferences)));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _changeUser() async {
    final l10n = appText(context);
    final activity = ref.read(cartActivityProvider);
    if (activity.paying) return;
    if (activity.hasItems) {
      final discard = await showPosDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          scrollable: true,
          title: Text(l10n.settingsChangeUserQuestion),
          content: Text(l10n.settingsCartWillClear),
          actions: [
            AppButtonColumn(
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: Text(l10n.settingsKeepCart),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: Text(l10n.settingsDiscardAndChange),
                ),
              ],
            ),
          ],
        ),
      );
      if (!mounted ||
          discard != true ||
          ref.read(cartActivityProvider).paying) {
        return;
      }
    }
    ref
        .read(cartActivityProvider.notifier)
        .update(hasItems: false, paying: false);
    ref.read(sessionProvider.notifier).logout();
    if (mounted) context.go('/login');
  }

  Future<void> _setAutoPrint(bool enabled) async {
    final l10n = appText(context);
    setState(() => _saving = true);
    try {
      await ref.read(printerRepositoryProvider).setAutoPrint(enabled);
      ref.invalidate(printerAutoPrintProvider);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.settingsCouldNotSavePrinter)));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _setHomeInventoryValue(bool enabled) async {
    final l10n = appText(context);
    setState(() => _saving = true);
    try {
      await ref
          .read(settingsRepositoryProvider)
          .setInventoryDisplay(showOnHome: enabled);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.settingsCouldNotSaveDisplay)),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}
