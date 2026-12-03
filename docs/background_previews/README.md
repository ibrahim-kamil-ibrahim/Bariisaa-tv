# Background previews

These PNGs are rendered directly from the Flutter `LiveBackgroundPainter` by the
golden tests in `mobile/test/live_background_test.dart`.

| File | Used by |
|---|---|
| `standard_light.png` | Home, Library, Downloads, Profile, search, detail pages |
| `standard_dark.png` | The same screens in system dark mode |
| `calm_light.png` | Parent Zone, Parent PIN, Verify identity, plans, paywall, checkout |
| `immersive_dark.png` | Audio player and PDF reader |

Regenerate after changing the painter:

```bash
cd mobile
flutter test test/live_background_test.dart --update-goldens
```

Device screenshots from the emulator are black because the Flutter surface is
rendered in a `SurfaceView`; these golden renders are the reliable reference.
