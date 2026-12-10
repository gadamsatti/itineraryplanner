// Every photo, video and bill from the trip, bundled as memories.

import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../data/media.dart';
import '../../data/models.dart';
import '../decor.dart';
import '../media_ui.dart';
import '../widgets.dart';
import 'trip_screen.dart';

enum _Filter { all, photos, videos, bills }

/// An attachment, where it came from, and the list that owns it.
typedef _Item = ({Attachment a, String source, List<Attachment> owner});

List<_Item> _collect(Trip trip) => [
      for (final m in trip.memories) (a: m, source: 'Memories', owner: trip.memories),
      for (final x in trip.activities)
        for (final m in x.attachments) (a: m, source: x.title, owner: x.attachments),
      for (final x in trip.hotels)
        for (final m in x.attachments) (a: m, source: x.name, owner: x.attachments),
      for (final x in trip.tickets)
        for (final m in x.attachments) (a: m, source: x.title, owner: x.attachments),
      for (final x in trip.expenses)
        for (final m in x.attachments) (a: m, source: x.title, owner: x.attachments),
    ];

class MemoriesTab extends StatefulWidget {
  const MemoriesTab({super.key, required this.trip});
  final Trip trip;

  @override
  State<MemoriesTab> createState() => _MemoriesTabState();
}

class _MemoriesTabState extends State<MemoriesTab> {
  _Filter _filter = _Filter.all;

  @override
  Widget build(BuildContext context) {
    final trip = widget.trip;
    final scheme = Theme.of(context).colorScheme;
    final items = _collect(trip);

    if (!MediaStore.supported) {
      return const TabScroll(storageKey: 'memories', slivers: [
        SliverFillRemaining(
          hasScrollBody: false,
          child: EmptyState(
            emoji: '📱',
            title: 'Memories live on your phone',
            message: 'Photos, videos and bills are saved on the device in full quality. Open the Android or iOS app to add them.',
          ),
        ),
      ]);
    }

    if (items.isEmpty) {
      return TabScroll(storageKey: 'memories', slivers: [
        SliverFillRemaining(
          hasScrollBody: false,
          child: EmptyState(
            emoji: '📸',
            title: 'Bundle your trip memories',
            message: 'Add photos and videos in full quality. Bills and photos added to plans, bookings and expenses show up here too.',
            action: FilledButton.icon(
              onPressed: () => addMemories(context, trip),
              icon: const Icon(Icons.add_photo_alternate_rounded),
              label: const Text('Add photos & videos'),
            ),
          ),
        ),
      ]);
    }

    final photos = items.where((i) => i.a.kind == AttachmentKind.photo).toList();
    final videos = items.where((i) => i.a.kind == AttachmentKind.video).length;
    final bills = items.where((i) => i.a.kind == AttachmentKind.file).length;
    final shown = items.where((i) => switch (_filter) {
          _Filter.all => true,
          _Filter.photos => i.a.kind == AttachmentKind.photo,
          _Filter.videos => i.a.kind == AttachmentKind.video,
          _Filter.bills => i.a.kind == AttachmentKind.file,
        });
    final groups = <String, List<_Item>>{};
    for (final i in shown) {
      groups.putIfAbsent(i.source, () => []).add(i);
    }
    final sources = {for (final i in items) i.a.id: i.source};

    return TabScroll(storageKey: 'memories', slivers: [
      if (photos.isNotEmpty)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
            child: _Highlights(items: photos.reversed.take(12).toList(), all: items, sources: sources),
          ),
        ),
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Row(children: [
            _Count(emoji: '📸', n: photos.length, label: 'photos'),
            _Count(emoji: '🎬', n: videos, label: 'videos'),
            _Count(emoji: '🧾', n: bills, label: 'bills'),
          ]),
        ),
      ),
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
          child: PillSegments<_Filter>(
            values: _Filter.values,
            selected: _filter,
            label: (f) => switch (f) {
              _Filter.all => 'All',
              _Filter.photos => 'Photos',
              _Filter.videos => 'Videos',
              _Filter.bills => 'Bills',
            },
            onChanged: (f) => setState(() => _filter = f),
          ),
        ),
      ),
      if (groups.isEmpty)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Center(child: Text('Nothing here yet', style: TextStyle(color: scheme.onSurfaceVariant))),
          ),
        ),
      for (final entry in groups.entries) ...[
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverToBoxAdapter(
            child: SectionTitle(entry.key,
                trailing: Text('${entry.value.length}', style: TextStyle(color: scheme.onSurfaceVariant, fontWeight: FontWeight.w700))),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverGrid.builder(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, mainAxisSpacing: 6, crossAxisSpacing: 6),
            itemCount: entry.value.length,
            itemBuilder: (context, i) {
              final it = entry.value[i];
              return Entrance(
                key: ValueKey(it.a.id),
                index: i,
                child: Pressable(
                  scale: 0.95,
                  onTap: () => openAttachment(context, items.map((x) => x.a).toList(), it.a, sources: sources),
                  onLongPress: () => _remove(context, it),
                  child: LayoutBuilder(
                    builder: (context, box) => AttachmentThumb(attachment: it.a, size: box.maxWidth, radius: 14),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    ]);
  }

  Future<void> _remove(BuildContext context, _Item it) async {
    final ok = await confirm(
      context,
      'Remove this ${it.a.kind == AttachmentKind.file ? 'bill' : it.a.kind.name}?',
      'It will be deleted from “${it.source}” and from this device.',
      ok: 'Remove',
    );
    if (ok && context.mounted) await removeAttachment(context, it.owner, it.a, trip: widget.trip);
  }
}

class _Count extends StatelessWidget {
  const _Count({required this.emoji, required this.n, required this.label});
  final String emoji, label;
  final int n;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 3),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(color: scheme.surfaceContainerLow, borderRadius: BorderRadius.circular(16), border: Border.all(color: scheme.outlineVariant)),
        child: Column(children: [
          Text(emoji, style: const TextStyle(fontSize: 18)),
          const SizedBox(height: 2),
          AnimatedNumber(value: n.toDouble(), format: (v) => v.round().toString(), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          Text(label, style: TextStyle(fontSize: 11.5, color: scheme.onSurfaceVariant, fontWeight: FontWeight.w600)),
        ]),
      ),
    );
  }
}

/// Auto-playing slideshow of recent photos with a slow pan-and-zoom.
class _Highlights extends StatefulWidget {
  const _Highlights({required this.items, required this.all, required this.sources});
  final List<_Item> items;
  final List<_Item> all;
  final Map<String, String> sources;

  @override
  State<_Highlights> createState() => _HighlightsState();
}

class _HighlightsState extends State<_Highlights> with SingleTickerProviderStateMixin {
  final _pages = PageController();
  late final AnimationController _zoom = AnimationController(vsync: this, duration: const Duration(seconds: 5))..forward();
  Timer? _timer;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted || widget.items.length < 2 || !_pages.hasClients) return;
      _pages.animateToPage((_index + 1) % widget.items.length, duration: const Duration(milliseconds: 700), curve: Curves.easeInOutCubic);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pages.dispose();
    _zoom.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: SizedBox(
        height: 230,
        child: Stack(children: [
          PageView.builder(
            controller: _pages,
            itemCount: widget.items.length,
            onPageChanged: (i) {
              setState(() => _index = i);
              _zoom.forward(from: 0);
            },
            itemBuilder: (context, i) {
              final it = widget.items[i];
              final f = MediaStore.file(it.a);
              return GestureDetector(
                onTap: () => openAttachment(context, widget.all.map((x) => x.a).toList(), it.a, sources: widget.sources),
                child: AnimatedBuilder(
                  animation: _zoom,
                  builder: (context, child) => Transform.scale(
                    scale: 1.0 + (i == _index ? 0.08 * Curves.easeOut.transform(_zoom.value) : 0),
                    child: child,
                  ),
                  child: f == null
                      ? const SizedBox()
                      : Image.file(f, fit: BoxFit.cover, width: double.infinity, height: double.infinity, cacheWidth: 1200),
                ),
              );
            },
          ),
          const Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(begin: Alignment.center, end: Alignment.bottomCenter, colors: [Colors.transparent, Colors.black54]),
                ),
              ),
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 14,
            child: Row(children: [
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  child: Text(
                    widget.items[_index.clamp(0, widget.items.length - 1)].source,
                    key: ValueKey(_index),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16),
                  ),
                ),
              ),
              for (var i = 0; i < widget.items.length && i < 8; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  margin: const EdgeInsets.only(left: 4),
                  width: i == _index ? 16 : 6,
                  height: 6,
                  decoration: BoxDecoration(color: i == _index ? Colors.white : Colors.white54, borderRadius: BorderRadius.circular(3)),
                ),
            ]),
          ),
        ]),
      ),
    );
  }
}
