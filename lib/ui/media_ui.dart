// Picking, showing and viewing photos, videos and bills.

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:open_filex/open_filex.dart';
import 'package:video_player/video_player.dart';

import '../data/media.dart';
import '../data/models.dart';
import '../data/store.dart';
import 'format.dart';
import 'widgets.dart';

// ---------------------------------------------------------------------------
// Picking
// ---------------------------------------------------------------------------

/// Asks what to add, then copies the picked files (full quality) into the
/// app. [visualOnly] hides the bills option (used by Memories).
Future<List<Attachment>> pickAttachments(BuildContext context, {bool visualOnly = false}) async {
  if (!MediaStore.supported) {
    toast(context, 'Photos and bills can be added in the Android and iOS app.');
    return [];
  }
  final choice = await showModalBottomSheet<String>(
    context: context,
    builder: (c) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            Expanded(child: _PickOption(emoji: '🖼️', label: 'Gallery', hint: 'Photos & videos', onTap: () => Navigator.pop(c, 'gallery'))),
            const SizedBox(width: 10),
            Expanded(child: _PickOption(emoji: '📸', label: 'Camera', hint: 'Take a photo', onTap: () => Navigator.pop(c, 'camera'))),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: _PickOption(emoji: '🎬', label: 'Video', hint: 'Record now', onTap: () => Navigator.pop(c, 'video'))),
            const SizedBox(width: 10),
            Expanded(
              child: visualOnly
                  ? const SizedBox.shrink()
                  : _PickOption(emoji: '🧾', label: 'Bill / file', hint: 'PDF, receipt…', onTap: () => Navigator.pop(c, 'file')),
            ),
          ]),
        ]),
      ),
    ),
  );
  if (choice == null) return [];

  final picker = ImagePicker();
  final paths = <(String, String?)>[];
  try {
    switch (choice) {
      case 'gallery':
        // No size or quality limits: the originals are kept.
        for (final x in await picker.pickMultipleMedia()) {
          paths.add((x.path, x.name));
        }
      case 'camera':
        final x = await picker.pickImage(source: ImageSource.camera);
        if (x != null) paths.add((x.path, x.name));
      case 'video':
        final x = await picker.pickVideo(source: ImageSource.camera);
        if (x != null) paths.add((x.path, x.name));
      case 'file':
        for (final f in await FilePicker.pickFiles()) {
          if (f.path != null) paths.add((f.path!, f.name));
        }
    }
  } on PlatformException catch (e) {
    if (context.mounted) toast(context, 'Could not open the picker: ${e.message ?? e.code}');
    return [];
  }

  final out = <Attachment>[];
  for (final (path, name) in paths) {
    final a = await MediaStore.import(path, name: name);
    if (a != null) out.add(a);
  }
  if (out.isNotEmpty) HapticFeedback.lightImpact();
  return out;
}

class _PickOption extends StatelessWidget {
  const _PickOption({required this.emoji, required this.label, required this.hint, required this.onTap});
  final String emoji, label, hint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Entrance(
        child: Pressable(
          onTap: onTap,
          child: Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
              child: Column(children: [
                Text(emoji, style: const TextStyle(fontSize: 32)),
                const SizedBox(height: 6),
                Text(label, style: const TextStyle(fontWeight: FontWeight.w800)),
                Text(hint, style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
              ]),
            ),
          ),
        ),
      );
}

// ---------------------------------------------------------------------------
// Thumbnails
// ---------------------------------------------------------------------------

class AttachmentThumb extends StatelessWidget {
  const AttachmentThumb({super.key, required this.attachment, this.size = 72, this.radius = 14});

  final Attachment attachment;
  final double size;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final a = attachment;
    final f = MediaStore.file(a);
    final missing = f == null || !f.existsSync();
    Widget child;
    if (missing) {
      child = ColoredBox(
        color: scheme.surfaceContainerHigh,
        child: Icon(Icons.broken_image_outlined, color: scheme.onSurfaceVariant),
      );
    } else if (a.kind == AttachmentKind.photo) {
      final px = (size * MediaQuery.devicePixelRatioOf(context)).round();
      child = Image.file(
        f,
        fit: BoxFit.cover,
        cacheWidth: px,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => ColoredBox(color: scheme.surfaceContainerHigh, child: const Icon(Icons.image_outlined)),
      );
    } else if (a.kind == AttachmentKind.video) {
      child = DecoratedBox(
        decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF263238), Color(0xFF000000)])),
        child: Center(
          child: Container(
            padding: const EdgeInsets.all(6),
            decoration: const BoxDecoration(color: Colors.white24, shape: BoxShape.circle),
            child: Icon(Icons.play_arrow_rounded, color: Colors.white, size: size * 0.3),
          ),
        ),
      );
    } else {
      final pdf = a.name.toLowerCase().endsWith('.pdf');
      child = ColoredBox(
        color: const Color(0xFFFFF3E0),
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(pdf ? Icons.picture_as_pdf_rounded : Icons.receipt_long_rounded, color: const Color(0xFFE65100), size: size * 0.32),
            if (size >= 64)
              Text(a.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10, color: Color(0xFFE65100))),
          ]),
        ),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox.square(dimension: size, child: child),
    );
  }
}

/// Horizontal strip of attachments with an "Add" tile. Used in the editors.
class AttachmentStrip extends StatelessWidget {
  const AttachmentStrip({super.key, required this.attachments, required this.onAdd, required this.onRemove, this.label = 'Bills, photos & videos'});

  final List<Attachment> attachments;
  final ValueChanged<List<Attachment>> onAdd;
  final ValueChanged<Attachment> onRemove;
  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Icon(Icons.attach_file_rounded, size: 18, color: scheme.primary),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
        const Spacer(),
        if (attachments.isNotEmpty)
          Text('${attachments.length}', style: TextStyle(color: scheme.onSurfaceVariant, fontWeight: FontWeight.w700)),
      ]),
      const SizedBox(height: 10),
      SizedBox(
        height: 76,
        child: ListView(scrollDirection: Axis.horizontal, children: [
          Pressable(
            onTap: () async {
              final picked = await pickAttachments(context);
              if (picked.isNotEmpty) onAdd(picked);
            },
            child: Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: scheme.primaryContainer.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: scheme.primary.withValues(alpha: 0.4), width: 1.5),
              ),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(Icons.add_photo_alternate_rounded, color: scheme.primary),
                const SizedBox(height: 2),
                Text('Add', style: TextStyle(color: scheme.primary, fontWeight: FontWeight.w800, fontSize: 12)),
              ]),
            ),
          ),
          for (final (i, a) in attachments.indexed)
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Entrance(
                key: ValueKey(a.id),
                index: i,
                axis: Axis.horizontal,
                child: Stack(clipBehavior: Clip.none, children: [
                  Pressable(
                    onTap: () => openAttachment(context, attachments, a),
                    child: AttachmentThumb(attachment: a, size: 76, radius: 16),
                  ),
                  Positioned(
                    top: -6,
                    right: -6,
                    child: GestureDetector(
                      onTap: () => onRemove(a),
                      child: Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(color: scheme.inverseSurface, shape: BoxShape.circle),
                        child: Icon(Icons.close_rounded, size: 14, color: scheme.onInverseSurface),
                      ),
                    ),
                  ),
                ]),
              ),
            ),
        ]),
      ),
    ]);
  }
}

/// Little "📎 3" badge for cards.
class AttachmentBadge extends StatelessWidget {
  const AttachmentBadge({super.key, required this.attachments, this.light = false});
  final List<Attachment> attachments;
  final bool light;

  @override
  Widget build(BuildContext context) {
    if (attachments.isEmpty) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    final photos = attachments.where((a) => a.isVisual).toList();
    return Pressable(
      onTap: () => openAttachment(context, attachments, attachments.first),
      child: Container(
        padding: const EdgeInsets.fromLTRB(4, 4, 8, 4),
        decoration: BoxDecoration(
          color: light ? Colors.white24 : scheme.secondaryContainer,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (photos.isNotEmpty)
            AttachmentThumb(attachment: photos.first, size: 20, radius: 10)
          else
            Icon(Icons.attach_file_rounded, size: 16, color: light ? Colors.white : scheme.onSecondaryContainer),
          const SizedBox(width: 4),
          Text('${attachments.length}',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: light ? Colors.white : scheme.onSecondaryContainer)),
        ]),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Viewing
// ---------------------------------------------------------------------------

/// Opens a bill in the phone's viewer, or photos/videos full screen.
Future<void> openAttachment(BuildContext context, List<Attachment> all, Attachment a, {Map<String, String>? sources}) async {
  if (a.kind == AttachmentKind.file) {
    final f = MediaStore.file(a);
    if (f == null || !f.existsSync()) {
      toast(context, 'That file is no longer on this device.');
      return;
    }
    final r = await OpenFilex.open(f.path);
    if (r.type != ResultType.done && context.mounted) toast(context, 'No app found to open ${a.name}');
    return;
  }
  final visual = all.where((x) => x.isVisual).toList();
  await Navigator.of(context).push(PageRouteBuilder(
    opaque: false,
    barrierColor: Colors.black,
    pageBuilder: (_, _, _) => MediaViewer(items: visual, initial: visual.indexOf(a), sources: sources),
    transitionsBuilder: (_, anim, _, child) => FadeTransition(
      opacity: anim,
      child: ScaleTransition(scale: Tween(begin: 0.94, end: 1.0).animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic)), child: child),
    ),
  ));
}

class MediaViewer extends StatefulWidget {
  const MediaViewer({super.key, required this.items, required this.initial, this.sources});
  final List<Attachment> items;
  final int initial;

  /// attachment id -> where it came from, shown as a caption.
  final Map<String, String>? sources;

  @override
  State<MediaViewer> createState() => _MediaViewerState();
}

class _MediaViewerState extends State<MediaViewer> {
  late final PageController _pages = PageController(initialPage: widget.initial.clamp(0, widget.items.length - 1));
  late int _index = widget.initial.clamp(0, widget.items.length - 1);
  bool _chrome = true;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.items[_index];
    final source = widget.sources?[a.id];
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(children: [
        GestureDetector(
          onTap: () => setState(() => _chrome = !_chrome),
          onVerticalDragEnd: (d) {
            if ((d.primaryVelocity ?? 0).abs() > 700) Navigator.pop(context);
          },
          child: PageView.builder(
            controller: _pages,
            itemCount: widget.items.length,
            onPageChanged: (i) => setState(() => _index = i),
            itemBuilder: (context, i) {
              final item = widget.items[i];
              final f = MediaStore.file(item);
              if (f == null || !f.existsSync()) {
                return const Center(child: Icon(Icons.broken_image_outlined, color: Colors.white54, size: 48));
              }
              if (item.kind == AttachmentKind.video) return _VideoPage(key: ValueKey(item.id), attachment: item);
              return InteractiveViewer(
                maxScale: 6,
                child: Center(child: Image.file(f, fit: BoxFit.contain)),
              );
            },
          ),
        ),
        AnimatedOpacity(
          opacity: _chrome ? 1 : 0,
          duration: const Duration(milliseconds: 200),
          child: IgnorePointer(
            ignoring: !_chrome,
            child: Column(children: [
              Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.black54, Colors.transparent]),
                ),
                child: SafeArea(
                  bottom: false,
                  child: Row(children: [
                    IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close_rounded, color: Colors.white)),
                    Expanded(
                      child: Text('${_index + 1} / ${widget.items.length}',
                          textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                    ),
                    const SizedBox(width: 48),
                  ]),
                ),
              ),
              const Spacer(),
              Container(
                width: double.infinity,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(begin: Alignment.bottomCenter, end: Alignment.topCenter, colors: [Colors.black54, Colors.transparent]),
                ),
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      if (source != null)
                        Text(source, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
                      Text(fmtDateTime(a.addedAt), style: const TextStyle(color: Colors.white70)),
                    ]),
                  ),
                ),
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}

class _VideoPage extends StatefulWidget {
  const _VideoPage({super.key, required this.attachment});
  final Attachment attachment;

  @override
  State<_VideoPage> createState() => _VideoPageState();
}

class _VideoPageState extends State<_VideoPage> {
  late final VideoPlayerController _c = VideoPlayerController.file(MediaStore.file(widget.attachment)!);
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _c.initialize().then((_) {
      if (!mounted) return;
      setState(() => _ready = true);
      _c.play();
    }).catchError((_) {});
    _c.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) return const Center(child: CircularProgressIndicator(color: Colors.white));
    final v = _c.value;
    return GestureDetector(
      onDoubleTap: () => v.isPlaying ? _c.pause() : _c.play(),
      child: Stack(alignment: Alignment.center, children: [
        Center(child: AspectRatio(aspectRatio: v.aspectRatio, child: VideoPlayer(_c))),
        AnimatedOpacity(
          opacity: v.isPlaying ? 0 : 1,
          duration: const Duration(milliseconds: 200),
          child: IconButton.filled(
            iconSize: 40,
            style: IconButton.styleFrom(backgroundColor: Colors.white24),
            onPressed: () => v.isPlaying ? _c.pause() : _c.play(),
            icon: const Icon(Icons.play_arrow_rounded, color: Colors.white),
          ),
        ),
        Positioned(
          left: 20,
          right: 20,
          bottom: 90,
          child: VideoProgressIndicator(_c, allowScrubbing: true, colors: const VideoProgressColors(playedColor: Colors.white)),
        ),
      ]),
    );
  }
}

/// Removes an attachment from [list] and deletes its file if unused.
Future<void> removeAttachment(BuildContext context, List<Attachment> list, Attachment a, {Trip? trip}) async {
  list.remove(a);
  final store = TripScope.read(context);
  if (trip != null) store.touch(trip);
  await MediaStore.deleteIfUnused(a, store.trips);
}
