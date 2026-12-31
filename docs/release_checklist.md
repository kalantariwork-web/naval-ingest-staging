# Release Checklist

## Ready
- Android compatibility: back button sequence, pause/resume, safe area, landscape, FPS cap, touch targets.
- Debug overlay hidden by default and toggleable.
- Settings: quality auto/manual (5 levels), stats toggle, music/effects volume, language, return-to-auto.
- UI: parchment mission card, resource/ship/shield icons, no travel-time text in UI.
- Mesh batching and compatibility renderer.
- Tests: 7044 checks, 0 failures; smoke scene DONE.

## What Danial should see on device
- Port and HUD readable on narrow phone screens.
- Resource icons stay small and sharp.
- Mission card uses parchment background.
- Back button closes panels, leaves voyage, then shows quit dialog.
- Pause/resume saves state, pauses tree, mutes Master bus.

## How to build APK
1. Open project in Godot.
2. Install Android export templates.
3. Export using the Android preset.
4. Test the APK on a real device.

## Export settings
- Enable ETC2/ASTC compression.
- Keep texture compression lossless for small icons.
- Disable mipmaps for small UI icons.
- Check draw calls: port under 150, sea with ships under 120.

## Known issues
- Small GIF icons are about 40 px and may look soft on device; report if blurry.
- Harbor textures are missing and use fallback materials with clear logs.
- Android APK was not built in this environment.
- Some generated icons are placeholders, not final art.

## Warning
- Transfer of assets to EGHLIM stays disabled until the online mission is authorized and the server confirms it. Do not enable it before that.