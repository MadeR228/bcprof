import 'dart:typed_data';

import 'avatar_cache_none.dart'
    if (dart.library.io) 'avatar_cache_device.dart'
    as platform;

/// Avatars kept on the device between runs of the application, so that a
/// photo is downloaded once and not each time the application starts.
abstract class AvatarCache {
  /// The cache of this device, or null where the application keeps none of
  /// its own: in a browser, which keeps the photos itself.
  static AvatarCache? onDevice() => platform.deviceAvatarCache();

  /// The photo behind [avatarUrl], when it is kept.
  Future<Uint8List?> read(String avatarUrl);

  /// Keeps [bytes] as the photo behind [avatarUrl].
  Future<void> write(String avatarUrl, Uint8List bytes);

  /// Forgets every photo: they were shown to the account that signed out.
  Future<void> clear();
}
