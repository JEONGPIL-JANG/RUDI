import 'package:flutter_test/flutter_test.dart';
import 'package:rudi/app_store.dart';
import 'package:rudi/models.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'activity colors remain independent for matching activity names',
    () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final store = AppStore();
      final now = DateTime(2026, 8, 5);
      await store.upsertBlock(
        WorkoutBlock(
          id: 'block',
          name: '하체',
          items: const <ActivityItem>[
            ActivityItem(
              id: 'block_squat',
              kind: ActivityKind.work,
              name: '스쿼트',
              seconds: 30,
            ),
          ],
          updatedAt: now,
        ),
      );
      await store.upsertRoutine(
        WorkoutRoutine(
          id: 'routine',
          name: '하체 루틴',
          items: const <ActivityItem>[
            ActivityItem(
              id: 'routine_squat',
              kind: ActivityKind.work,
              name: '스쿼트',
              seconds: 30,
              colorValue: 0xFFFF849C,
            ),
          ],
          createdAt: now,
          updatedAt: now,
        ),
      );

      final block = store.blocks.firstWhere((item) => item.id == 'block');
      final routine = store.routines.firstWhere((item) => item.id == 'routine');
      expect(block.items.single.colorValue, isNull);
      expect(routine.items.single.colorValue, 0xFFFF849C);
    },
  );
}
