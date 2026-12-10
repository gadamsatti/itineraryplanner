import 'package:material_ui/material_ui.dart';

import 'data/media.dart';
import 'data/store.dart';
import 'ui/screens/home_screen.dart';
import 'ui/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await MediaStore.init();
  final store = TripStore(PrefsStorage())..load();
  runApp(ItineraryApp(store: store));
}

class ItineraryApp extends StatefulWidget {
  const ItineraryApp({super.key, required this.store});
  final TripStore store;

  @override
  State<ItineraryApp> createState() => _ItineraryAppState();
}

class _ItineraryAppState extends State<ItineraryApp> {
  // Write pending changes the moment the app is backgrounded or closed.
  late final AppLifecycleListener _lifecycle = AppLifecycleListener(
    onPause: widget.store.flush,
    onHide: widget.store.flush,
    onDetach: widget.store.flush,
  );

  @override
  void initState() {
    super.initState();
    _lifecycle;
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TripScope(
      store: widget.store,
      child: MaterialApp(
        title: 'Itinerary Planner',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        home: const HomeScreen(),
      ),
    );
  }
}
