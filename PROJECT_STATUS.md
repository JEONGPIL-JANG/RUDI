# RUDI Project Status — v0.3.0

## Implemented
- Responsive application shell with Home, Routines, Blocks, Records, Settings.
- Midnight frosted-glass visual system with blueprint grid backdrop, cool luminous typography, glass surfaces, pill actions, and shared 1200px content bounds.
- Routine list cards use a vertical information flow with primary actions below the details and secondary actions in an overflow menu.
- Routine CRUD, duplication, arbitrary work/rest item order.
- Prep/cooldown, routine memo, per-routine alert override.
- Per-item note, metronome enable, BPM 1–240 slider/direct input, 1–4 beats, and live timer preview.
- Multiple non-overlapping repeat ranges and expanded sequence calculation.
- Inline repeat boxes with endpoint selection and repeat-box-safe drag reordering.
- Per-activity drag reordering within repeat boxes and across repeat boundaries.
- Compact expandable activity cards with per-activity colors and drag handles.
- User-managed activity types and type colors, plus independent per-instance activity colors.
- Checkbox-based alert combinations and a single activity add action.
- Global settings keep only alert/metronome and voice volume controls; alert combinations are configured per routine.
- Independently configurable countdown, transition, and voice cues with per-activity memo reading.
- Reusable workout blocks and block-to-routine flow.
- Timer start, pause, resume, skip, stop, finish.
- Previous-step navigation, configurable runtime time adjustment, first-beat metronome accent, vivid activity-aware backgrounds, elapsed/total time display, and per-round repeat boxes with per-activity separators.
- Timer controls stay on one non-scrolling screen using height-aware spacing and scale-down behavior for Samsung display zoom and enlarged text.
- Countdown/transition/finish audio assets.
- Activity metronome using BPM × beats click cadence with first-beat accents, Korean TTS, optional note reading, haptic feedback, wake lock.
- Non-blocking activity and memo speech so countdown rendering continues during TTS.
- Android foreground workout runtime with a partial CPU wake lock and ongoing notification.
- Android notification permission is requested when the app opens instead of when a workout starts.
- Transient audio-focus ducking for countdown, transition, finish, activity-name, and memo cues while metronome clicks remain non-ducking.
- Actual total/work/rest duration records with routine snapshots.
- Calendar cells show total actual time, completion status, and counts only for multiple records, with per-day detail sheets.
- Phone calendar cells use a dedicated weekday header and overflow-safe summaries.
- Galaxy S26 Ultra-sized layouts and enlarged One UI text are covered by responsive overflow tests; the home summary and block cards adapt to phone width and content height.
- Record reset is isolated in Settings data management behind confirmation.
- Record memo, deletion, and routine recreation.
- Local JSON persistence through SharedPreferences.
- Clipboard JSON backup and restore.
- Unit tests for repeat expansion, overlap validation, timer elapsed-time distribution, record generation, schema compatibility, and JSON round trip.
- Android debug APK build, Android 11 TTS query, device auto-selection script, optional release signing configuration, and an Android 16 Galaxy S26 Ultra AVD profile (1440×3120, 480dpi, 120Hz).

## Recommended next tasks
1. Validate audio, Korean TTS, haptics, and wake lock on a physical Android device.
2. Add optional direct repeat-count editing on existing repeat boxes.
3. Add record editing UI and richer calendar statistics.
4. Add block references plus snapshot behavior for optional 'update original block' editing.
5. Add independent metronome/alert/TTS sliders.
6. Add notification actions and active-session restoration after an OS process restart.
7. Add Android integration tests for timer completion and persisted record generation.
8. Add app icon, splash screen, permanent package name confirmation, upload keystore creation, and Play Store configuration.

## Known limitations
- Platform folders are generated locally with `flutter create .` so they match the installed Flutter SDK.
- JSON import/export currently uses the clipboard instead of native file pickers.
- TTS voice availability differs by device.
- Browser audio requires a user gesture before playback.
