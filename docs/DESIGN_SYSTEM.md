# RUDI visual system

RUDI adapts the supplied "Frosted glass cathedral at midnight" reference to a functional interval timer.

## Core tokens

- Canvas: `#05060f`
- Glass surface: `rgba(186, 214, 247, 0.06)`
- Glass edge: `rgba(186, 215, 247, 0.12)`
- Headline: `#d8ecf8`
- Body: `#d1e4fa`
- Muted text: `#c7d3ea`
- Helper text: `#9da7ba`
- Cards and dialogs: 16px radius
- Inputs and tags: 6px radius
- Buttons: pill radius
- Maximum page width: 1200px

## RUDI-specific interpretation

- Primary and secondary app actions use monochrome frosted treatments.
- Activity and activity-type colors remain available because they communicate timer state and sequence boundaries.
- Timer backgrounds remain activity-aware for visibility during a workout.
- The supplied violet auth-submit treatment is not reused as a decorative app accent because RUDI has no authentication form.
- System fonts are used so Korean text renders consistently on Android, Web, and Windows without adding a font package.

## Ambient surface

The app shell uses the midnight canvas, an 88px low-opacity blueprint grid, and a cool radial spotlight. Cards, menus, dialogs, fields, and navigation surfaces sit above it with translucent blue-white edges and cool dark shadows.
