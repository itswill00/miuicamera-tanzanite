# How it works

Each section is a problem hit while porting the stock HyperOS camera to AOSP on
`tanzanite`, and the fix.

## 1. MIUI framework classes are missing

The APK references a handful of `miui.*` classes that live in the MIUI boot classpath
(`miui-framework.jar`) on stock, which this AOSP ROM does not have.

Analysis of the 6 original dex files shows the app only needs **5 external classes**
(`miui/os/Build`, `miui/security/SecurityManager`,
`miui/hardware/display/DisplayFeatureManager`, `miui/securityspace/CrossUserUtils`,
`miui/util/HapticFeedbackUtil`); the rest of the `miui.*`/`com.miui.*` references are
either defined inside the APK or are the app's own packages.

**Fix:** inject the MIUI framework dex files as additional `classesN.dex` **inside the
APK**. In a single `PathClassLoader` the app's own dex is searched first, so its classes
always win; the injected dex only fills the gaps. This is preferable to a `<uses-library>`
shared library, which on this ROM is searched *before* the app dex and shadows the app's
own classes (that caused a Kotlin `NoSuchMethodError`).

## 2. "System package no longer exists" (PMS rejects the patched APK)

After the APK is modified it has no valid signature, and PMS logs:

```
Failed to scan /product/priv-app/MiuiCamera: No APK Signature Scheme v2 signature
```

**Fix:** re-sign the patched APK with **APK Signature Scheme v2** using `apksigner` and a
stable keystore. (v3-only was not accepted; v2 was required.)

## 3. The `/product` linker namespace cannot see `/system/lib64`

The app is a `/product` app on stock. On this AOSP ROM the classloader namespace for a
product app is isolated:

```
[name="product-clns-9", default_library_paths="...:/product/lib64", permitted_paths="/data:...:/product/lib64"]
dlopen failed: library "libbinder.so" not found ... in namespace product-clns-9
```

**Fix:** install the camera to **`/system/priv-app`**, whose classloader namespace includes
`/system/lib64` and `/system_ext/lib64`.

## 4. MIUI system libraries missing / ABI drift (libgui)

The camera's JNI libraries are compiled against MIUI's `libgui.so`, which exports
`android::BnProducerListener::onBufferDetached(int)` — a symbol removed in newer AOSP:

```
dlopen failed: cannot locate symbol "_ZN7android18BnProducerListener16onBufferDetachedEi"
```

MIUI's own `libgui.so`/`libui.so` cannot simply replace the system ones (they depend on
MTK/MIUI vendor libs). MACD: provide only the missing symbol.

**Fix:** ship the JNI libraries plus MIUI `libgui.so`/`libui.so` in the **app's lib dir**
(searchable first by the app's classloader), and ship a tiny shim `libguifix.so`
(`shim/shim.c`) that defines the missing symbol. `patchelf --add-needed libguifix.so` is
applied to `libcamera_algoup_jni.xiaomi.so` so the shim is loaded before it.

## 5. Super Night / MFNR makes capture slow

On a dim scene the camera auto-enters Super Night, which captures several frames and runs
them through the MTK ArcSoft/Morpho pipeline. On this AOSP port that takes 15–20 seconds
and keeps `snapshotInProgress` set. The ANCMFNR props alone do not stop it because the
feature is selected by the ASD night bit, not only by the request metadata.

**Fix:** clear the night bit in the stock `device_features` XML:
`camera_supported_asd` 11 → 3 (`b0:flash b1:hdr b2:motion b3:night`) and
`camera_supported_front_asd` 10 → 2. `vendor.debug.camera.ancmfnr.*=0` is kept as a
belt-and-braces default. Manual Night mode is still available (and still slow).

## 6. Post-capture UI lock

After a photo is saved the app stays in `snapshotInProgress` and disables the shutter/UI
for the duration of post-processing. MIUI Gallery is bundled now, so its scanner provider
is present, but the offline reprocessing callback can still take seconds.

**Fix:** patch three small places in the app dex:

- `Camera2Module.isSnapshotInProgress()` → always `false`.
- `FragmentBottomAction.onSnapClick()` → skip the `block snap` early return.
- `PhotoBase.isDoingAction()` → return `false` while the camera state is snapshot (3).

The spinner may still be visible, but the shutter accepts the next shot and the UI is not
locked.

The `MiCamera2ShotQueue` is unbounded, so very fast tapping can queue more frames than the
MTK HAL can drain, producing `capture timeout` and a 10 s `resetShotQueue` freeze. The port
caps the queue at **3 in-flight shots**: further taps are dropped instead of queued, so the
UI never has to wait for the full timeout.

## 7. Square launcher icon

The stock APK only ships legacy launcher PNGs (`mipmap/f9l`: `res/O9k.png`,
`res/fB5.png`, `res/HAL.png`), so the launcher renders a plain square. The build replaces
those three PNGs with alpha-masked circular versions; the APK is then re-signed as usual.
An RRO overlay was prototyped too, but the ROM's `idmap2d` refused a user overlay for a
system package (`STATE_NO_IDMAP`), so the icon is baked into the APK instead.

## 8. 1080p60 video

The device supports 1080p60 (`com.mediatek.streamingfeature.availableHfpsMaxResolutions`
reports 1920x1080@60), but the stock app only listed 720p30/1080p30 because the vendor
"video quality" capability tag is missing on AOSP.

The port:

- injects the `0x63c` quality code (1080p60) into the video-quality list,
- keeps video at 1080p30 by default so the camera is not locked.

Forced 1080p60 has been verified (`1920x1080, r_frame_rate=60/1`), but the in-app 30/60
frame-rate toggle is **not solved** on this port. The stable release keeps 1080p30
default with a 1080p60 entry present.

Making the toggle actually change what is recorded is left as a guided challenge: see
[`60FPS-CLUES.md`](60FPS-CLUES.md) for the symptoms, log tags and the layers to
untangle. No ready-made patch is provided.

## Notes

- KernelSU's default per-app profile unmounts module files for the camera process, so the
  module sets `umount_modules=false` for `com.android.camera` on every boot.
- The MTK HAL is stock (`/vendor`), so its vendor algorithm libraries and
  `vendor/etc/camera/**` are used directly.
