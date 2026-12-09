# Dependency analysis (MiuiCamera 6.1.000590.1, tanzanite)

Source: stock HyperOS `2.0.214.0.VOGEUXM` dump.

## Where the camera lives on stock

| Path | Item |
| --- | --- |
| `product/priv-app/MiuiCamera/MiuiCamera.apk` | `com.android.camera` |
| `system_ext/framework/miui-framework.jar` | MIUI framework classes (boot classpath) |
| `system_ext/lib64/libcamera_*jni.xiaomi.so` | JNI: algoup, ispinterface, mianode |
| `system_ext/lib64/libcameraimpl.so`, `libcameramind.so`, `libcameraopt*.so` | camera internals |
| `system_ext/etc/camera*.json`, `camera_perfetto.cfg` | config |
| `vendor/lib64/libmialgo*`, `libmpbase*`, `libcamalgo*`, `com.xiaomi.plugin.*` | vendor algos (already on device) |
| `vendor/etc/camera/**` | vendor tuning (already on device) |

## External framework classes the APK needs

Defined outside the APK (must be provided): `miui.os.Build`, `miui.security.SecurityManager`,
`miui.hardware.display.DisplayFeatureManager`, `miui.securityspace.CrossUserUtils`,
`miui.util.HapticFeedbackUtil`.

Defined inside the APK (leave alone): `miui.process.*`, `miui.internal.apireflect.ViewReflect`,
and every `com.miui.camerainfra.*` / `com.miui.extravideo.*` class.

## Native library notes

- `libcamera_algoup_jni.xiaomi.so` provides
  `Java_com_xiaomi_engine_MiCamAlgoInterfaceJNI_init`; it needs `libbinder.so` and (on MIUI)
  a `libgui.so` that exports `BnProducerListener::onBufferDetached(int)`.
- `libcamera_ispinterface_jni.xiaomi.so` needs `libmtkisp_metadata_sys.so` (missing on the
  AOSP ROM; present in the dump at `system_ext/lib64/`).
- Vendor libs already on the device (stock `/vendor`): `libmpbase.so`, `libmialgoengine.so`,
  `libmialgoengine2.so`, `com.xiaomi.plugin.*`, `libcamalgo.*`.

## MIUI Gallery (needed for the post-capture flow)

| Item | Value |
| --- | --- |
| Package | `com.miui.gallery` (`MIUIGalleryGlobal.apk`) |
| Version | `4.2.3.1-global` |
| `uses-library` | `com.miui.rom`, `com.miui.system`, `micloud-sdk`, `miui-cameraopt` |
| External `miui.*` classes | 31 (incl. `miui/cloud/*`, `miui/app/backup/*`, `miui/accounts/*`) |

`miui/app/backup/*`, `miui/accounts/*`, `miui/util/FeatureParser` are found in
`miui-framework.jar`/`miui-services.jar`; some `miui/cloud/*` classes are not in those jars
and would need the MiCloud SDK jar. Bundling Gallery is still work in progress.