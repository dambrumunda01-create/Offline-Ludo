import 'package:flutter_test/flutter_test.dart';
import 'package:ludo_offline/controllers/game_controller.dart';
import 'package:ludo_offline/main.dart';
import 'package:ludo_offline/models/ludo_enums.dart';
import 'package:ludo_offline/services/storage_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Full multi-screen glossy flow: Home -> Select Token & Game -> Choose Theme -> Choose Color & Name -> GameScreen', (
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

    // Home screen: vibrant glossy buttons, NO ads/coins/gems/social tabs.
    expect(find.text('OFFLINE'), findsWidgets);
    expect(find.byKey(const Key('start_vs_ai_card')), findsOneWidget);
    expect(find.byKey(const Key('start_pass_play_card')), findsOneWidget);
    expect(find.byKey(const Key('start_team_up_card')), findsOneWidget);
    expect(find.byKey(const Key('saved_games_pill')), findsOneWidget);
    expect(find.text('NO ADS'), findsNothing);

    // Go to Select Token & Game screen via PASS N PLAY.
    await tester.tap(find.byKey(const Key('start_pass_play_card')));
    await tester.pumpAndSettle();

    expect(find.text('SELECT TOKEN'), findsWidgets);
    expect(find.text('SELECT GAME'), findsWidgets);
    expect(find.text('QUICK'), findsWidgets);

    // Select Crown Pawn skin and QUICK game rule.
    await tester.tap(find.byKey(const Key('skin_crownPawn')));
    await tester.tap(find.byKey(const Key('rule_quick')));
    await tester.pumpAndSettle();
    expect(controller.settings.selectedTokenSkin, TokenSkin.crownPawn);

    // Tap Next -> Choose Theme modal opens.
    await tester.tap(find.byKey(const Key('select_game_next_button')));
    await tester.pumpAndSettle();

    expect(find.text('Choose Theme'), findsWidgets);
    expect(find.text('CLASSIC BLUE'), findsWidgets);
    // Cycle right -> Royal Wood.
    await tester.tap(find.byKey(const Key('theme_next_arrow')));
    await tester.pumpAndSettle();
    expect(find.text('ROYAL WOOD'), findsWidgets);

    // Confirm theme -> Choose Color & Name screen.
    await tester.tap(find.byKey(const Key('theme_confirm_button')));
    await tester.pumpAndSettle();
    expect(controller.settings.selectedTheme, BoardThemeId.royalWood);
    expect(find.text('CHOOSE COLOR AND NAME'), findsWidgets);
    expect(find.byKey(const Key('load_saved_games_pill')), findsOneWidget);

    // Switch to 2P and pick Red+Yellow diagonal pair, then launch One Token Out!
    await tester.tap(find.byKey(const Key('count_pill_2p')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('pair_red_yellow')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('play_one_token_out_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // Verify GameScreen launched with corner dice pods, One Token Out, Undo badge, and NO "Tap dice to roll" pill!
    expect(controller.state!.gameRule, GameRule.quick);
    expect(controller.state!.oneTokenOut, isTrue);
    expect(controller.state!.currentPlayerIndex, 1); // Red starts in Red+Yellow pair
    expect(find.text('Tap dice to roll'), findsNothing);
    expect(find.byKey(const Key('dice_roll_button')), findsOneWidget);
    expect(find.byKey(const Key('undo_button')), findsOneWidget);
    expect(find.byKey(const Key('undo_badge')), findsOneWidget);

    // Open bottom-left glossy Menu sheet and verify all requested controls.
    await tester.tap(find.byKey(const Key('bottom_left_menu_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('GAME MENU'), findsWidgets);
    expect(find.text('Sound: On'), findsOneWidget);
    expect(find.text('Haptics: On'), findsOneWidget);
    expect(find.text('1 per match'), findsOneWidget);
    expect(find.text('1 per turn'), findsOneWidget);
    expect(find.text('3-Consecutive-6s Forfeit'), findsOneWidget);
    expect(find.text('Rotate Yard Labels'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('undo_limit_turn')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('undo_limit_turn')));
    await tester.pump();
    expect(controller.settings.undoLimitMode, UndoLimitMode.perTurn);

    controller.dispose();
  });
}
