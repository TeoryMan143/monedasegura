import 'package:flutter/services.dart';
import 'package:monedasegura/core/theme/app_theme.dart';

/// Finds the app's assets from this tool.
///
/// The kit loads its icons as `assets/icons/…`, relative to the app. Seen from another
/// package, Flutter bundles them under `packages/monedasegura/assets/…`, so this bundle
/// adds that prefix. The fonts are registered by [loadAppFont].
class MonedaSeguraAssetBundle extends CachingAssetBundle {
  MonedaSeguraAssetBundle([AssetBundle? parent])
    : _parent = parent ?? rootBundle;

  final AssetBundle _parent;

  static String resolve(String key) =>
      key.startsWith('assets/') ? 'packages/monedasegura/$key' : key;

  @override
  Future<ByteData> load(String key) => _parent.load(resolve(key));
}

/// Registers the app's font under the name its theme uses.
///
/// The app declares Plus Jakarta Sans in its own pubspec, so Flutter bundles the files
/// for this tool under `packages/monedasegura/…`, but names the family
/// `packages/monedasegura/PlusJakartaSans`. The theme asks for `PlusJakartaSans`.
Future<void> loadAppFont() async {
  final font = FontLoader(AppText.fontFamily);
  for (final style in ['Regular', 'Italic', 'Medium', 'SemiBold', 'Bold']) {
    font.addFont(
      rootBundle.load(
        MonedaSeguraAssetBundle.resolve(
          'assets/fonts/PlusJakartaSans-$style.ttf',
        ),
      ),
    );
  }
  await font.load();
}
