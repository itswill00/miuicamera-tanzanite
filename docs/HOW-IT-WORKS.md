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

## 5. ArcSoft MFNR aborts the camera HAL on capture

Pressing the shutter aborted `camerahalserver` (`SIGABRT`) inside
`libanc_mfnr.so` (`AncMfnrProviderImpl::process`), leaving a "can't connect to the camera"
state.

**Fix:** `vendor.debug.camera.ancmfnr.bypass=1` (and `...enable=0`). Trade-off: multi-frame
noise reduction is off, so low-light photos are a little noisier.

## 6. Post-capture UI lock (open)

After a photo is saved the app stays in `snapshotInProgress` and disables the UI. The
camera binds `com.miui.gallery` (`com.miui.gallery.action.BIND_SERVICE`), which is not
installed, and its offline reprocessing pipeline (MiAlgo) does not signal completion.

Tracked in the README status table. Bundling MIUI Gallery is the next step.

## Notes

- KernelSU's default per-app profile unmounts module files for the camera process, so the
  module sets `umount_modules=false` for `com.android.camera` on every boot.
- The MTK HAL is stock (`/vendor`), so its vendor algorithm libraries and
  `vendor/etc/camera/**` are used directly.
