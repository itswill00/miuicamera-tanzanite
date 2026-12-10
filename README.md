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
| Video recording | ✅ 1080p30 default (1080p60 entry; 30/60 toggle unsolved — see clues) |
| **Photo capture (saved to Gallery)** | ✅ working |
| Post-capture UI (shutter unlock) | ✅ shutter stays usable; no `snapshotInProgress` lock |
| Auto night mode | ✅ disabled by default (ASD night bit cleared) |
| Camera icon | ✅ round (circular icon PNGs) |
| Rapid burst | ✅ capped at 3 in-flight shots to avoid the HAL timeout |
| MFNR / Super Night | ⚠️ slow if you manually select Night mode |

> **Video note:** the build defaults to **1080p30** and also lists a **1080p60** entry.
> The in-app 30/60 frame-rate toggle is **not solved** on this port. It is a deliberate
> challenge: everything known about the problem — symptoms, log tags, the layers to
> untangle — is written down in
> [`docs/60FPS-CLUES.md`](docs/60FPS-CLUES.md), with no ready-made patch.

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
4. `vendor.debug.camera.ancmfnr.*=0` keeps ArcSoft MFNR off, and the stock
   `device_features` ASD night bit is cleared (`camera_supported_asd` 11→3,
   `camera_supported_front_asd` 10→2) so the camera does not auto-enter Super Night.
5. The APK patches the `snapshotInProgress` / `onSnapClick` gate so the shutter remains
   usable while a photo is being post-processed.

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
scripts/disable-auto-night.sh src/system/product/etc/device_features/tanzanite.xml  # clear ASD night bit
scripts/make-round-icons.py in.apk out.apk  # optional: circular launcher icon (re-sign afterwards)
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
- Co-author: **Claude**
- Reference ports studied: `spundone/houji-miuicamera-port`, `Gtajisan/packages_apps_MiuiCamera`
- Stock dump source: `naifi1954/redmi_tanzanite_dump` (branch matches `OS2.0.214.0.VOGEUXM`)

Not affiliated with Xiaomi. Xiaomi, Redmi, MIUI and HyperOS are trademarks of their owners.
