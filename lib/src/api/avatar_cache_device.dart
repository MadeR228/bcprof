import 'dart:io';
import 'dart:typed_data';

import 'avatar_cache.dart';

AvatarCache? deviceAvatarCache() {
  // Only where the temporary directory is the application's own. On a
  // desktop it is shared with everything else the person runs.
  if (!Platform.isAndroid && !Platform.isIOS) return null;
  return FileAvatarCache(Directory('${Directory.systemTemp.path}/avatars'));
}

/// Avatars as files of [directory], one a photo.
///
/// A file is named by whose photo it is and by the photo's version, both
/// taken from its address. A changed photo has another address, so a kept
/// file never goes out of date, and the earlier one is removed.
class FileAvatarCache implements AvatarCache {
  FileAvatarCache(this.directory, {this.maxFiles = 1000});

  final Directory directory;

  /// How many photos are kept at most, at 5-8 KB each.
  final int maxFiles;

  static final _address = RegExp(
    r'^/api/avatars/([0-9a-f-]{36})\?v=([0-9a-f]{48})$',
  );
  static const _extension = '.webp';

  /// After how many photos kept the directory is put in order again.
  static const _tidyEvery = 25;

  Future<void> _last = Future.value();
  int _written = 0;

  File? _file(String avatarUrl) {
    final match = _address.firstMatch(avatarUrl);
    if (match == null) return null;
    return File('${directory.path}/${match[1]}_${match[2]}$_extension');
  }

  /// Changes to the directory are made one after another, so a photo that
  /// is still being written is not left behind by [clear].
  Future<void> _inTurn(Future<void> Function() change) {
    // What is kept is a convenience: when it cannot be kept, the photo is
    // downloaded the next time, and nothing is reported.
    return _last = _last.then((_) => change()).catchError((Object _) {});
  }

  @override
  Future<Uint8List?> read(String avatarUrl) async {
    final file = _file(avatarUrl);
    if (file == null) return null;
    try {
      final bytes = await file.readAsBytes();
      if (_isWebp(bytes)) return bytes;
      await file.delete();
    } on FileSystemException {
      // Not kept, or not readable: it is downloaded.
    }
    return null;
  }

  @override
  Future<void> write(String avatarUrl, Uint8List bytes) => _inTurn(() async {
    final file = _file(avatarUrl);
    if (file == null || !_isWebp(bytes)) return;
    await directory.create(recursive: true);
    // Written beside its place and moved there whole.
    final unfinished = File('${file.path}.part');
    await unfinished.writeAsBytes(bytes, flush: true);
    await unfinished.rename(file.path);
    if (_written++ % _tidyEvery == 0) await _tidy();
  });

  @override
  Future<void> clear() => _inTurn(() async {
    if (await directory.exists()) await directory.delete(recursive: true);
  });

  /// Removes what a write left unfinished, every photo but the latest of
  /// each account, and, above [maxFiles], the photos kept the longest.
  Future<void> _tidy() async {
    final latest = <String, _Kept>{};
    final leaving = <File>[];
    await for (final entry in directory.list()) {
      if (entry is! File) continue;
      final name = entry.uri.pathSegments.last;
      final owner = name.split('_').first;
      if (!name.endsWith(_extension) || owner == name) {
        leaving.add(entry);
        continue;
      }
      final kept = _Kept(entry, (await entry.stat()).modified);
      final other = latest[owner];
      if (other == null) {
        latest[owner] = kept;
      } else if (kept.modified.isAfter(other.modified)) {
        leaving.add(other.file);
        latest[owner] = kept;
      } else {
        leaving.add(entry);
      }
    }
    final byAge = latest.values.toList()
      ..sort((a, b) => a.modified.compareTo(b.modified));
    final tooMany = byAge.length - maxFiles;
    if (tooMany > 0) leaving.addAll(byAge.take(tooMany).map((k) => k.file));
    for (final file in leaving) {
      try {
        await file.delete();
      } on FileSystemException {
        // Gone already.
      }
    }
  }

  static bool _isWebp(Uint8List bytes) =>
      bytes.length > 12 &&
      String.fromCharCodes(bytes, 0, 4) == 'RIFF' &&
      String.fromCharCodes(bytes, 8, 12) == 'WEBP';
}

class _Kept {
  const _Kept(this.file, this.modified);

  final File file;
  final DateTime modified;
}
