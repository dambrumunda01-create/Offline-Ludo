import 'package:flutter_test/flutter_test.dart';
import 'package:ludo_offline/controllers/game_controller.dart';
import 'package:ludo_offline/main.dart';
import 'package:ludo_offline/services/storage_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Home screen launches AI match, renders board, Undo badge, and bottom-left menu options', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final storage = await StorageService.create();
    final sound = RecordingSoundService();
    final controller = GameController(
      storage: storage,
      sound: sound,
      random: SequenceRandom([4]),
      diceRollDuration: Duration.zero,
      stepHopDuration: Duration.zero,
      noMoveNoticeDuration: Duration.zero,
    );

    tester.view.physicalSize = const Size(1080, 2280);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      OfflineLudoApp(storage: storage, sound: sound, controller: controller),
    );
    await tester.pumpAndSettle();

    expect(find.text('Offline Ludo'), findsOneWidget);
    expect(find.text('You vs 3 AI Bots'), findsOneWidget);
    expect(find.text('Pass & Play'), findsOneWidget);

    await tester.tap(find.byKey(const Key('start_vs_ai_card')));
    await tester.pumpAndSettle();

    // Board & HUD rendered cleanly.
    expect(find.byKey(const Key('dice_roll_button')), findsOneWidget);
    expect(find.byKey(const Key('undo_button')), findsOneWidget);
    expect(find.byKey(const Key('undo_badge')), findsOneWidget);
    expect(find.text('1'), findsOneWidget); // initial Undo charge badge
    expect(controller.canUndoNow, isFalse); // no move yet

    // Open bottom-left menu sheet and verify all requested items.
    await tester.tap(find.byKey(const Key('bottom_left_menu_button')));
    await tester.pumpAndSettle();

    expect(find.text('Restart Match'), findsOneWidget);
    expect(find.text('Sound Effects'), findsOneWidget);
    expect(find.text('1 per match'), findsOneWidget);
    expect(find.text('1 per turn'), findsOneWidget);
    expect(find.text('3-Consecutive-6s Forfeit'), findsOneWidget);
    expect(find.text('Exit'), findsOneWidget);

    // Toggle Undo limit setting to "1 per turn".
    await tester.tap(find.byKey(const Key('undo_limit_turn')));
    await tester.pumpAndSettle();
    expect(controller.settings.undoLimitMode.name, 'perTurn');

    controller.dispose();
  });
}
