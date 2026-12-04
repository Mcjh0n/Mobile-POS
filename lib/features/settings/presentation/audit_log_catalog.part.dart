part of 'audit_log_screen.dart';

const auditKnownActionTitles = <String, String>{
  'login_success': 'Logged in',
  'login_failed': 'Wrong PIN',
  'lockout': 'Account locked',
  'recovery_code_generated': 'New recovery code created',
  'recovery_code_saved': 'Recovery code saved',
  'recovery_code_used': 'Recovery code used',
  'recovery_failed': 'Recovery attempt failed',
  'recovery_reminded_later': 'Recovery reminder postponed',
  'pin_changed': 'PIN changed',
  'pin_reset': 'PIN reset',
  'admin_pin_approved': 'Admin approval completed',
  'admin_pin_failed': 'Admin approval failed',
  'pin_confirmation_failed': 'PIN confirmation failed',
  'product_created': 'Product added',
  'product_edited': 'Product edited',
  'product_updated': 'Product edited',
  'product_deleted': 'Product deleted',
  'product_archived': 'Product archived',
  'product_price_or_cost_changed': 'Price or cost changed',
  'price_changed': 'Price changed',
  'stock_restock': 'Stock added',
  'stock_restock_undone': 'Stock addition undone',
  'stock_adjustment': 'Stock adjusted',
  'stock_added': 'Stock added',
  'stock_adjusted': 'Stock adjusted',
  'sale_completed': 'Sale completed',
  'sale_voided': 'Sale voided',
  'sale_refunded': 'Sale refunded',
  'discount_applied': 'Discount applied',
  'item_discount_applied': 'Item discount applied',
  'item_discount_limit_changed': 'Cashier item discount limit changed',
  'receipt_reprinted': 'Receipt reprinted',
  'excel_import': 'Excel file imported',
  'excel_export': 'Excel file exported',
  'backup_export': 'Backup created',
  'backup_restore': 'Backup restored',
  'shop_settings_changed': 'Shop information changed',
  'receipt_settings_changed': 'Receipt settings changed',
  'security_settings_changed': 'Security settings changed',
  'user_created': 'User added',
  'user_renamed': 'User edited',
  'user_deactivated': 'User deactivated',
  'printer_connected': 'Printer connected',
};

/// Turns stored audit keys into readable feed titles. Unknown keys are
/// formatted as sentence case so raw underscore keys are never shown.
String auditActionTitle(String action) {
  final known = auditKnownActionTitles[action];
  if (known != null) return known;
  final words = action.replaceAll('_', ' ').trim().toLowerCase();
  if (words.isEmpty) return 'Activity recorded';
  return '${words[0].toUpperCase()}${words.substring(1)}';
}

/// Keeps accidental PINs and credentials out of the readable audit UI.
String redactAuditSensitiveText(String value) => value.replaceAllMapped(
  RegExp(
    r'\b(pin|password|passcode|recovery\s+code|security\s+code)\b\s*(?:is|was|[:=])\s*([^\s,;]+)',
    caseSensitive: false,
  ),
  (match) => '${match[1]}: [hidden]',
);
