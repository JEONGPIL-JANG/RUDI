# RUDI Codex Instructions

## Product goal
RUDI is a cross-platform interval timer for Android, Web, and Windows. Preserve the user's ability to build arbitrary work/rest sequences, define non-overlapping repeat ranges, attach notes, and enable per-activity metronome settings.

## Required workflow
1. Read `README.md` and `PROJECT_STATUS.md` before changing code.
2. Keep UI, state, storage, and timer behavior separated.
3. Do not place new business logic directly inside large widget build methods when it belongs in models, store, services, or timer engine.
4. Preserve JSON backward compatibility for schema v1. When changing stored fields, add safe defaults in `fromJson`.
5. After changes, run:
   - `flutter format lib test`
   - `flutter analyze`
   - `flutter test`
6. Report any command that could not be run and why.

## Architecture
- `models.dart`: immutable domain models, JSON, validation, repeat expansion.
- `app_store.dart`: persistence and top-level data mutations.
- `timer_engine.dart`: countdown state, actual elapsed time, metronome cadence, record generation.
- `cue_service.dart`: audio, TTS, haptics, wake lock.
- `editors.dart`: routine/block editing.
- `app.dart`: navigation and presentation.

## Product rules
- Repeat ranges may not overlap or nest.
- A routine can contain work-work-rest or any other activity order.
- Metronome starts and stops with its activity, not the whole routine.
- Metronome is the primary sound; countdown/transition/TTS should remain secondary through their asset levels and user volume controls.
- Records use workout start date, including workouts that cross midnight.
- Record snapshots must allow recreating the original routine version.
- Editing a block must not silently change previously created routines.

## Style
- Korean user-facing copy.
- Material 3 dark UI.
- Responsive layouts for phone and desktop/web.
- Avoid adding packages unless they provide clear value and support Android, Web, and Windows.
- Add tests for repeat logic, timer calculations, and storage migrations.
