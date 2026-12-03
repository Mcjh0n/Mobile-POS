# Preserve Flutter's plugin entry points and the secure-storage bridge.
-keep class io.flutter.plugins.** { *; }
-keep class com.it_nomads.fluttersecurestorage.** { *; }

# mobile_scanner 7.5.0 packages its ML Kit keep rules as consumer rules.
# Bluetooth printing uses Android Bluetooth APIs; SQLite/Drift uses native
# FFI, while file_picker and share_plus use manifest-declared components.
# Those plugins do not require broader application-level keep rules.
