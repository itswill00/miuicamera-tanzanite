# 1080p60 — the challenge (clues only)

This is a **puzzle document**, not a fix. The public `v1.1` build keeps video at
**1080p30** and only *lists* a `FHD 1080p, 60fps` entry. Making the in-app **30/60
toggle actually change what the sensor/encoder record** is a multi-layer problem on
this port.

If you want to solve it yourself, read the symptoms, then chase the log tags and the
components listed below. There is **no patch and no constant in this document** on
purpose — the point is that you work it out.

> The MTK HAL does support it: `com.mediatek.streamingfeature.availableHfpsMaxResolutions`
> advertises `1920x1080 @ 60`. So the ceiling is the app, not the hardware.

## Symptom matrix

People hit all of these while experimenting:

- Toggle animates, text flips to **60FPS**, but the saved file stays **30fps**.
- Toggle looks like it works, then the app snaps back to **30FPS** on its own.
- Text reads **30FPS** while the file is **60fps** (UI and reality disagree).
- The frame-rate button does **nothing** at all (no text change, no file change).
- The camera gets stuck on 60 and refuses to return to 30.
- After a bad attempt, resolution gets stuck too (can't drop 1080p → 720p).

## Ground truth: always check the file

Never trust the UI text. Record a clip and probe it:

```sh
ffprobe -v error -select_streams v:0 \
  -show_entries stream=width,height,r_frame_rate,avg_frame_rate \
  -of default=nw=1 /sdcard/DCIM/Camera/VID_*.mp4
```

`width/height/r_frame_rate` is the only thing that counts.

## Useful log tags

Grep these while toggling. They tell you how far the click got:

| Tag | What it reveals |
| --- | --- |
| `FragmentMainTopBar` → `onVideoFpsClick: current fps:…,next fps:…` | what the button *thinks* the next value is |
| `ConfigChangeImpl` → `configVideoSubFps:` / `configVideoQuality:` | the config value actually pushed |
| `ComponentConfigVideoSubFPS` | the sub-fps component's items, and any `invalid value` reset |
| `ComponentConfigVideoQuality` | the quality items, `default`, and validation resets |
| `CameraConfigManager` → `setVideoFpsRange:` | the **AE target FPS range** handed to the HAL |
| `RecorderController` → `getVideoFrameRate:` / `setupRecorder: videoFrameRate` | the **encoder** frame rate |

If `setVideoFpsRange` / `videoFrameRate` stay at 30, the click never reached the
recording path, no matter what the top bar shows.

## The layers you must untangle

Work in this order. Each layer can silently undo the one below it.

1. **The button's "next value" logic.**
   The frame-rate button doesn't cycle arbitrary strings — it asks the *video sub-fps
   component* for the next item. Look at how that component builds and exposes its
   items, and note what the "30fps" entry actually stores internally (it is **not** the
   literal `"30"`). If the current value and the item values don't line up, the button
   no-ops or jumps wrong.

2. **The quality component's value model.**
   A `MODE, "resolution,fps"` string is the real currency of video config. Study
   `ComponentConfigVideoQuality`: how it decomposes the value, how it *validates* a
   value, and what it falls back to when validation fails. Every failure mode above
   (snap-back, text/reality mismatch) is this component normalizing you back to its
   default.

3. **Display list vs supported list.**
   Consequence of layer 2: making `FHD 1080p, 60fps` *appear* in the quality list is
   easy. Making the value *valid* is a different data structure. Look for where the
   component records "which resolution/fps codes are actually supported" versus where
   it records "which items to show". If you only touch the display side, the value is
   rejected and rewritten.

4. **The recording path itself.**
   This is the one that surprises people. Both the **AE target FPS range**
   (`CameraConfigManager`) and the **encoder** frame rate (`RecorderController`) are
   derived from a single helper that decides the *camera's* frame rate — and that helper
   prefers a separate **high-speed-recording preference** over the quality string. On a
   live toggle that preference is not refreshed, so everything below keeps computing
   30fps even after the quality string says 60. Find that helper, see what it reads, and
   figure out why it ignores the quality value during a toggle (and what you'd make it
   read instead).

5. **Live toggle vs restart.**
   Changing quality during a running session reconfigures the module but does **not**
   always re-run the full video-preference read. Decide whether your fix belongs in the
   live recompute path, the preference reader, or both. A fix that only works after a
   camera restart is half a fix.

## Hints, deliberately vague

- The sub-fps component and the quality component are tightly coupled: one is derived
  from the other. Changing one without the other gives text/reality mismatches.
- A value can be "present in the list" and still be "invalid". Those are two different
  arrays.
- The recording helper reads a preference whose name has nothing to do with the
  quality string, which is why the obvious fix (patch the quality value) doesn't make
  the file 60fps by itself.
- The safest verification loop: clear the app, set the quality explicitly, restart the
  camera, toggle, record, `ffprobe`. Only after that works end-to-end should you chase
  the live-toggle-only case.
- Beware of patching a validator to "always return true". It may fix one value while
  quietly breaking default resolution for every other value.

## If you get there

A solution must satisfy all of:

- toggle 30 → 60 → 30 repeatedly, with the top-bar text and the saved file agreeing;
- 720p / 1080p still selectable, and 60fps does not lock the resolution;
- normal (non-slow-motion) recording, front and rear;
- no `invalid value` reset loops in `ComponentConfigVideoSubFPS` /
  `ComponentConfigVideoQuality`.

A minimal, well-explained patch is welcome as a PR. Good luck — this one is earned,
not copy-pasted.
