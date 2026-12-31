import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'controllers/game_controller.dart';
import 'screens/game_screen.dart';
import 'screens/home_screen.dart';
import 'services/sound_service.dart';
import 'services/storage_service.dart';
import 'theme/ludo_palette.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: LudoPalette.royalBottom,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  final storage = await StorageService.create();
  final sound = SoundService();
  await sound.init();

  runApp(OfflineLudoApp(storage: storage, sound: sound));
}

class OfflineLudoApp extends StatefulWidget {
  const OfflineLudoApp({
    super.key,
    required this.storage,
    required this.sound,
    this.controller,
  });

  final StorageService storage;
  final SoundService sound;
  final GameController? controller;

  @override
  State<OfflineLudoApp> createState() => _OfflineLudoAppState();
}

class _OfflineLudoAppState extends State<OfflineLudoApp>
    with WidgetsBindingObserver {
  late final GameController _controller;
  late final bool _ownsController;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ownsController = widget.controller == null;
    _controller =
        widget.controller ??
        GameController(storage: widget.storage, sound: widget.sound);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      _controller.onAppPaused();
    } else if (state == AppLifecycleState.resumed) {
      _controller.onAppResumed();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (_ownsController) {
      _controller.dispose();
    }
    widget.sound.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Offline Ludo',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: LudoPalette.royalTop,
        colorScheme: ColorScheme.fromSeed(
          seedColor: LudoPalette.bluePrimary,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          return _controller.state == null
              ? HomeScreen(controller: _controller)
              : GameScreen(controller: _controller);
        },
      ),
    );
  }
}
