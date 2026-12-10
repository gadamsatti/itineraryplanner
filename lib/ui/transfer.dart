// Export / import a trip as text, so it can be saved, shared or restored
// without any server.

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/models.dart';
import '../data/store.dart';
import 'widgets.dart';

Future<void> exportTripDialog(BuildContext context, Trip trip) async {
  final text = TripStore.exportTrip(trip);
  await showDialog<void>(
    context: context,
    builder: (c) => AlertDialog(
      icon: const Icon(Icons.ios_share_rounded),
      title: Text('Export “${trip.name}”'),
      content: SizedBox(
        width: 480,
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Copy this text and keep it as a backup or send it to a friend. '
              'They can paste it in Import to get the whole trip. '
              'Photos, videos and bills stay on this device and are not included.'),
          const SizedBox(height: 12),
          Container(
            constraints: const BoxConstraints(maxHeight: 220),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Theme.of(c).colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(12),
            ),
            child: SingleChildScrollView(
              child: SelectableText(text, style: const TextStyle(fontFamily: 'monospace', fontSize: 11)),
            ),
          ),
        ]),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c), child: const Text('Close')),
        FilledButton.icon(
          icon: const Icon(Icons.copy_rounded),
          label: const Text('Copy'),
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: text));
            if (c.mounted) Navigator.pop(c);
            if (context.mounted) toast(context, 'Trip copied. Paste it anywhere to save it.');
          },
        ),
      ],
    ),
  );
}

/// Asks for exported text. With [replace] the trip's contents are replaced
/// (its id is kept); otherwise a new trip is added. Returns the trip.
Future<Trip?> importTripDialog(BuildContext context, {Trip? replace}) async {
  final ctl = TextEditingController();
  final clip = await Clipboard.getData(Clipboard.kTextPlain);
  if (clip?.text != null && clip!.text!.trimLeft().startsWith('{')) ctl.text = clip.text!;
  if (!context.mounted) return null;
  String? error;
  final parsed = await showDialog<Trip>(
    context: context,
    builder: (c) => StatefulBuilder(
      builder: (c, setState) => AlertDialog(
        icon: Icon(replace == null ? Icons.download_rounded : Icons.swap_horiz_rounded),
        title: Text(replace == null ? 'Import a trip' : 'Replace “${replace.name}”'),
        content: SizedBox(
          width: 480,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(replace == null
                ? 'Paste a trip that was exported from this app.'
                : 'Paste an exported trip. Everything in “${replace.name}” will be replaced by it.'),
            const SizedBox(height: 12),
            TextField(
              controller: ctl,
              minLines: 5,
              maxLines: 8,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
              decoration: InputDecoration(hintText: '{ "name": … }', errorText: error, errorMaxLines: 3),
            ),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              try {
                Navigator.pop(c, TripStore.parseTrip(ctl.text));
              } on FormatException catch (e) {
                setState(() => error = e.message);
              }
            },
            child: Text(replace == null ? 'Import' : 'Replace'),
          ),
        ],
      ),
    ),
  );
  if (parsed == null || !context.mounted) return null;
  final store = TripScope.read(context);
  if (replace != null) {
    store.replace(replace, parsed);
    toast(context, 'Trip replaced');
    return store.byId(replace.id);
  }
  final fresh = store.byId(parsed.id) == null ? parsed : parsed.copy(freshId: true);
  store.add(fresh);
  toast(context, 'Imported “${fresh.name}”');
  return fresh;
}
