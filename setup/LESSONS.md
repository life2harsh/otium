# Lessons from earlier setups
- 2026-12-29: Direct3D 8 games (Vice City): set PROTON_DXVK_D3D8=1.
- 2026-12-29: Replacement dinput8.dll files from DLL sites load fine but can make the mouse unplayable. Use Wine's own with WINEDLLOVERRIDES=dinput8=b.
- 2026-12-29: Some fullscreen games never show a window directly under niri. gamescope fixes it, and config always uses it.
- 2026-12-29: Very high FPS can break physics in old games. Cap with DXVK_FRAME_RATE=60 if things misbehave.
