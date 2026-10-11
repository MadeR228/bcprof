import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

/// A photo as it is sent to become an avatar.
class AvatarPicture {
  const AvatarPicture(this.bytes, this.mimeType);

  final Uint8List bytes;
  final String mimeType;
}

/// What the shorter side of a photo is brought down to. The server keeps
/// avatars at 256 px: this leaves it the choice of the square to cut out
/// and enough detail to scale from.
const avatarUploadSide = 512;

/// A file this small is sent as it is.
const _sentAsIs = 256 * 1024;

/// Makes a photo small enough to send. A picture from a phone's camera is
/// thousands of pixels a side and megabytes in size, and an avatar needs
/// neither.
///
/// The picture keeps its proportions. One that cannot be read here, or does
/// not get smaller, is sent as it was: the server checks and converts every
/// upload itself.
Future<AvatarPicture> prepareAvatarPicture(
  Uint8List bytes,
  String mimeType,
) async {
  final original = AvatarPicture(bytes, mimeType);
  if (bytes.length <= _sentAsIs) return original;
  try {
    final codec = await ui.instantiateImageCodecWithSize(
      await ui.ImmutableBuffer.fromUint8List(bytes),
      getTargetSize: (width, height) {
        final shorter = math.min(width, height);
        if (shorter <= avatarUploadSide) {
          return ui.TargetImageSize(width: width, height: height);
        }
        final scale = avatarUploadSide / shorter;
        return ui.TargetImageSize(
          width: math.max(1, (width * scale).round()),
          height: math.max(1, (height * scale).round()),
        );
      },
    );
    try {
      final image = (await codec.getNextFrame()).image;
      try {
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        if (data == null || data.lengthInBytes >= bytes.length) return original;
        return AvatarPicture(
          data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
          'image/png',
        );
      } finally {
        image.dispose();
      }
    } finally {
      codec.dispose();
    }
  } catch (_) {
    return original;
  }
}
