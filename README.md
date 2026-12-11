# ViPER Player

ViPER4Android's audio engine and interface, running on iOS inside a VLC-based player.

- **Player**: [VLC for iOS](https://code.videolan.org/videolan/vlc-ios) 3.7.4 (submodule `vlc-ios`), unmodified MobileVLCKit.
- **Audio engine**: [ViPERDSP](https://github.com/likelikeslike/ViPERDSP) (submodule), fed with every buffer VLC renders.
- **Interface**: Swift/SwiftUI port of [ViPER4Android](https://github.com/likelikeslike/ViPER4Android) (all effects, presets, per-device profiles, DDC, convolver), in a **ViPER** tab.

No jailbreak needed: only the audio played by ViPER Player is processed. A system-wide version (jailbreak tweak, `.deb`) is planned.

## Install

Download `ViPER-Player.ipa` from the [latest release](../../releases/tag/latest) and sideload it (AltStore, SideStore, Sideloadly, TrollStore). Requires iOS 15 or later.

DDC (`.vdc`) files, convolver kernels (`.wav`/`.irs`) and presets (`.json`) are imported from **ViPER → Settings → Files**.

## How it works

| Part | Where |
|---|---|
| C bridge to ViPERDSP (port of ViPERFX_RE `ViperContext.cpp`) | `Engine/ViperBridge.*` |
| Audio tap: wraps the render callback VLC installs on its RemoteIO unit | `Engine/ViperAudioTap.*`, `Engine/ViperBootstrap.m` |
| ViPER4Android port (params, presets, prefs, view model, UI) | `App/` |
| Strings converted from ViPER4Android resources | `Resources/Localization`, `scripts/convert_strings.py` |
| Xcode integration into vlc-ios | `scripts/integrate.rb` |

## Build

```sh
git clone --recursive https://github.com/1992Ade/viper-ios
cd viper-ios/vlc-ios && pod install && cd ..
ruby scripts/integrate.rb
open vlc-ios/VLC.xcworkspace   # scheme VLC-iOS
```

CI (`.github/workflows/build.yml`) builds an unsigned `.ipa` on every push to `main` and publishes it on the rolling `latest` release.

## Credits and licenses

- ViPER4Android app — likelikeslike and contributors, GPL-3.0. The Swift port in `App/` is a derivative work and is distributed under **GPL-3.0** (see `LICENSE`).
- ViPERDSP / ViPERFX_RE — reverse-engineered ViPER4Android FX. Original ViPER DSP © Zhuhang and ViPER520. No license is granted by its authors: **non-commercial use only**. It is referenced as a submodule, not copied.
- VLC for iOS — VideoLAN, MPL-2.0 / GPL-2.0-or-later. VLC and the cone are trademarks of VideoLAN; this project is not affiliated with or endorsed by VideoLAN.
- fishhook — Facebook, BSD (`Engine/fishhook.LICENSE`).

This project is free and non-commercial.
