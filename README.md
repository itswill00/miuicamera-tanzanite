# MiuiCamera for tanzanite (AOSP port)

Port of the stock **HyperOS 2.0.214.0** MiuiCamera (`com.android.camera`, v6.1.000590.1)
to AOSP-based custom ROMs on the **Redmi Note 14 4G** (codename `tanzanite`, MediaTek
Helio G99 Ultra / MT6789), shipped as a **KernelSU / Magisk module**.

The device's `vendor` partition is stock HyperOS, so the MediaTek camera HAL
(`camerahalserver`) and the vendor algorithm libraries are already present and are used
as-is. The module supplies the missing **system / system_ext** pieces (the camera APK,
the MIUI framework classes it needs, the system_ext JNI libraries, configs and props).

> Legal: Xiaomi's camera APK, libraries and configs are **not** distributed here. The
> scripts fetch them from a public dump that matches the device's vendor build. This
> repository contains only this project's own code, scripts and documentation.

## Status

| Feature | State |
| --- | --- |
| App installs and launches | ✅ working |
| Preview | ✅ working |
| Video recording | ✅ working |
| **Photo capture (saved to Gallery)** | ✅ working |
| Post-capture UI (shutter unlock) | ⚠️ locks in `snapshotInProgress` (see docs) |
| MFNR / offline reprocessing | ⚠️ bypassed (ArcSoft MFNR aborts on AOSP) |

## How it works (short version)

See [`docs/HOW-IT-WORKS.md`](docs/HOW-IT-WORKS.md) for the full story. Highlights:

1. The stock APK is **patched**: the MIUI framework classes it needs are injected as extra
   `classesN.dex` inside the APK (so the app's own classes always win), then the APK is
   **re-signed with APK Signature Scheme v2** because PMS refuses a modified system app
   without it.
2. The app is installed to **`/system/priv-app`** (not `/product`): this AOSP ROM's linker
   gives `/product` apps a namespace that cannot see `/system/lib64`.
3. MIUI's `libgui.so` / `libui.so` and the camera JNI libraries are placed in the **app's
   own lib dir**, and a tiny **shim** (`libguifix.so`) provides
   `android::BnProducerListener::onBufferDetached(int)`, a symbol removed in newer AOSP.
4. `vendor.debug.camera.ancmfnr.bypass=1` avoids an ArcSoft MFNR abort in the MTK HAL
   during capture.

## Requirements

- Redmi Note 14 4G (`tanzanite`), stock HyperOS vendor (`OS2.0.214.0.VOGEUXM` or matching).
- KernelSU (with the Magic Mount metamodule) or Magisk.
- LSPosed is **not** required for the current feature set.

## Build

```sh
scripts/fetch-stock.sh      # download the matching stock dump files (APK, libs, jars, configs)
scripts/build-shim.sh       # compile libguifix.so (needs clang)
scripts/patch-algoup.sh     # add libguifix.so as DT_NEEDED to libcamera_algoup_jni (needs patchelf)
scripts/build-apk.sh        # inject MIUI framework dex into the APK and re-sign (needs java, apksigner, a keystore)
scripts/build-module.sh     # assemble dist/miuicamera-tanzanite.zip
```

Install the zip with the KernelSU manager, reboot, then open Camera.

## Layout

```
module/                     Magisk/KernelSU module tree (scripts + configs + permissions)
shim/shim.c                 native shim providing a symbol removed from AOSP libgui
scripts/                    reproducible build/fetch scripts
docs/                       porting notes and dependency analysis
```

## Credits

- Port author: **itswill00**
- Co-author: **deepseek-ai**
- Reference ports studied: `spundone/houji-miuicamera-port`, `Gtajisan/packages_apps_MiuiCamera`
- Stock dump source: `naifi1954/redmi_tanzanite_dump` (branch matches `OS2.0.214.0.VOGEUXM`)

Not affiliated with Xiaomi. Xiaomi, Redmi, MIUI and HyperOS are trademarks of their owners.
