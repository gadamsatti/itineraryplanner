// Keeps photos, videos and bills as files in the app's private folder.
// Files are copied byte for byte, so they stay at full quality, and they
// never leave the device.

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import 'models.dart';

class MediaStore {
  MediaStore._();

  static Directory? _dir;

  /// Attachments need a file system: available on Android and iOS, not web.
  static bool get supported => !kIsWeb && _dir != null;

  static Future<void> init() async {
    if (kIsWeb) return;
    try {
      final docs = await getApplicationDocumentsDirectory();
      final dir = Directory('${docs.path}/trip_media');
      await dir.create(recursive: true);
      _dir = dir;
    } catch (e) {
      debugPrint('Media folder unavailable: $e');
    }
  }

  static File? file(Attachment a) => _dir == null ? null : File('${_dir!.path}/${a.fileName}');

  static bool exists(Attachment a) => file(a)?.existsSync() ?? false;

  static const _photoExt = {'jpg', 'jpeg', 'png', 'heic', 'heif', 'webp', 'gif', 'bmp', 'dng'};
  static const _videoExt = {'mp4', 'mov', 'm4v', '3gp', 'webm', 'mkv', 'avi'};

  static String _ext(String path) {
    final name = path.split(RegExp(r'[/\\]')).last;
    final i = name.lastIndexOf('.');
    return i < 0 ? '' : name.substring(i + 1).toLowerCase();
  }

  static AttachmentKind kindFor(String path) {
    final e = _ext(path);
    if (_photoExt.contains(e)) return AttachmentKind.photo;
    if (_videoExt.contains(e)) return AttachmentKind.video;
    return AttachmentKind.file;
  }

  /// Copies [sourcePath] into the media folder and returns its attachment.
  static Future<Attachment?> import(String sourcePath, {String? name, AttachmentKind? kind}) async {
    if (_dir == null) return null;
    final id = newId();
    final ext = _ext(sourcePath);
    final fileName = ext.isEmpty ? id : '$id.$ext';
    await File(sourcePath).copy('${_dir!.path}/$fileName');
    return Attachment(
      id: id,
      kind: kind ?? kindFor(sourcePath),
      fileName: fileName,
      name: name ?? sourcePath.split(RegExp(r'[/\\]')).last,
    );
  }

  /// Deletes the file unless some trip still uses it (duplicated trips share
  /// files).
  static Future<void> deleteIfUnused(Attachment a, Iterable<Trip> trips) async {
    final used = trips.any((t) => t.allAttachments.any((x) => x.$1.fileName == a.fileName));
    if (used) return;
    try {
      await file(a)?.delete();
    } catch (_) {}
  }
}
