# ViPER Player

ViPER4Android's audio engine and interface, running on iOS inside a VLC-based player.

- **Player**: [VLC for iOS](https://code.videolan.org/videolan/vlc-ios) 3.7.4 (submodule `vlc-ios`), unmodified MobileVLCKit.
- **Audio engine**: [ViPERDSP](https://github.com/likelikeslike/ViPERDSP) (submodule), fed with every buffer VLC renders.
- **Interface**: Swift/SwiftUI port of [ViPER4Android](https://github.com/likelikeslike/ViPER4Android) (all effects, presets, per-device profiles, DDC, convolver), in a **ViPER** tab.

- **Languages**: English, French, German, Spanish, Italian, Portuguese, Dutch, Polish, Ukrainian, Turkish, Russian, Japanese, Korean, Chinese (Simplified and Traditional).

Two ways to run it:

- **Without jailbreak** (the `.ipa`): only the audio played by ViPER Player is processed.
- **With a jailbreak** (optional `.deb`, experimental): the whole system mix is processed, like on Android.

## Install

Download `ViPER-Player.ipa` from the [latest release](../../releases/tag/latest) and sideload it (AltStore, SideStore, Sideloadly, TrollStore). Requires iOS 14 or later.

DDC (`.vdc`) files, convolver kernels (`.wav`/`.irs`) and presets (`.json`) are imported from **ViPER → Settings → Files**.

Jailbreak (rootless or roothide, iOS 15+): install `ViPER-Player-System` from the same release (`*_iphoneos-arm64e.deb` for roothide, `*_iphoneos-arm64.deb` for rootless), respring, then turn on **ViPER → globe button → Process system audio**.

## Where ViPER is inserted, and why it matters

ViPER is the same engine on every platform, but *where* it sits in the audio chain changes how strong its effects sound.

**Android.** ViPER4Android is an audio effect attached to the output mix by the system. The stream volume is applied **before** it: at medium volume ViPER receives an already quieter signal and has headroom to add bass, clarity or EQ boosts.

**iOS, no jailbreak (ViPER Player).** iOS does not let apps process other apps' audio. ViPER Player hooks `AudioUnitSetProperty` inside its own process and wraps the render callback VLC installs on its RemoteIO unit, so every buffer VLC produces goes through ViPER, then to iOS. The system volume is applied **after** ViPER, so ViPER always receives full-scale audio. Boost effects then hit ViPER's internal soft clipper and the master limiter: measured on the engine, ViPER Bass (gain 5) gives +11 dB on a −12 dBFS signal but only +6 dB at −1 dBFS, and the limiter "pumps" the whole mix down on every bass hit.

**Pre-amp.** This is why the Master Limiter section has an extra **Pre-amp** slider (−12…0 dB, default −6 dB), applied right before ViPER. It gives the effects the headroom Android gets at medium volume (with −6 dB, ViPER Bass is back to +10.8 dB on a loud signal); raise the phone volume to compensate. It is an iOS addition and is not stored in presets.

**iOS, jailbreak (tweak).** The tweak loads into `mediaserverd`, the system audio server, and processes the mixed output of every app after `AudioUnitRender` of the system mixer, before it reaches the output device. The goal is to sit before the volume, as on Android; the pre-amp is then disabled. Because the audio graph differs between devices and iOS versions this has to be confirmed per device: the globe dialog shows the input peak the tweak sees. Play something and change the volume — if the input peak does not move, ViPER runs before the volume. The **Audio report** button lists every audio unit the hook sees, and the processed units can be changed (Auto/mixer, output unit, both, observe only).

How the settings reach the tweak: the app is sandboxed, so it records the commands it would send to its own engine into files in its container and posts a Darwin notification; the SpringBoard part of the tweak copies them into the jailbreak root, where `mediaserverd` reads and replays them on its own ViPER instance. Status (version, settings received, sample rate, peaks) comes back through `notify_set_state`. In system mode the app's own engine is bypassed, so nothing is processed twice.

## How it works

| Part | Where |
|---|---|
| C bridge to ViPERDSP (port of ViPERFX_RE `ViperContext.cpp`) | `Engine/ViperBridge.*` |
| Audio tap: wraps the render callback VLC installs on its RemoteIO unit | `Engine/ViperAudioTap.*`, `Engine/ViperBootstrap.m` |
| ViPER4Android port (params, presets, prefs, view model, UI) | `App/` |
| Strings converted from ViPER4Android resources | `Resources/Localization`, `scripts/convert_strings.py` |
| Xcode integration into vlc-ios (tab, name, icon, ViPER colours instead of VLC branding) | `scripts/integrate.rb`, `Resources/Branding` |
| App ↔ tweak contract | `Shared/ViperLinkProtocol.h`, `Engine/ViperSystemLink.*` |
| Jailbreak tweak (mediaserverd hook + SpringBoard relay, Theos) | `jailbreak/` |

## Build

```sh
git clone --recursive https://github.com/1992Ade/viper-ios
cd viper-ios/vlc-ios && pod install && cd ..
ruby scripts/integrate.rb
open vlc-ios/VLC.xcworkspace   # scheme VLC-iOS
```

Tweak: install [roothide/theos](https://github.com/roothide/theos), then `cd jailbreak && make package THEOS_PACKAGE_SCHEME=roothide` (or `rootless`).

CI (`.github/workflows/build.yml`) builds the unsigned `.ipa` and both `.deb` packages on every push to `main` and publishes them on the rolling `latest` release.

## Credits and licenses

- ViPER4Android app — likelikeslike and contributors, GPL-3.0. The Swift port in `App/` is a derivative work and is distributed under **GPL-3.0** (see `LICENSE`).
- ViPERDSP / ViPERFX_RE — reverse-engineered ViPER4Android FX. Original ViPER DSP © Zhuhang and ViPER520. No license is granted by its authors: **non-commercial use only**. It is referenced as a submodule, not copied.
- VLC for iOS — VideoLAN, MPL-2.0 / GPL-2.0-or-later. VLC and the cone are trademarks of VideoLAN; this project is not affiliated with or endorsed by VideoLAN.
- fishhook — Facebook, BSD (`Engine/fishhook.LICENSE`).
- ViPER icon and "V" glyph (app icon, launch screen, empty-state images) — from ViPER4Android resources, GPL-3.0.

This project is free and non-commercial.
