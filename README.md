# ViPER Player

ViPER4Android's audio engine and interface on iOS, inside a VLC-based player.

- **Player**: [VLC for iOS](https://code.videolan.org/videolan/vlc-ios) 3.7.4 (submodule `vlc-ios`), unmodified MobileVLCKit.
- **Audio engine**: [ViPERDSP](https://github.com/likelikeslike/ViPERDSP) (submodule), the engine of ViPER4Android FX.
- **Interface**: Swift/SwiftUI port of [ViPER4Android](https://github.com/likelikeslike/ViPER4Android) with all of its options, in a **ViPER** tab.
- **Languages**: English, French, German, Spanish, Italian, Portuguese, Dutch, Polish, Ukrainian, Turkish, Russian, Japanese, Korean, Chinese (Simplified and Traditional).

Two ways to use it:

| | Without jailbreak (`.ipa` / `.tipa`) | With a jailbreak (optional tweak, experimental) |
|---|---|---|
| What is processed | Audio played by ViPER Player | The whole system mix (every app) |
| Where ViPER runs | Inside ViPER Player; iOS applies the volume after it | Inside `mediaserverd`, the system audio server, aiming to run before the volume |
| Pre-amp | Needed (see below) | Not used |

## Install

- **Sideload**: download `ViPER-Player-v<version>.ipa` from the [releases](../../releases) (AltStore, SideStore, Sideloadly). Requires iOS 14 or later.
- **TrollStore**: install `ViPER-Player-v<version>.tipa`.
- **Media**: put your files in the *ViPER Player* folder — Finder (Mac), iTunes file sharing (Windows) or the Files app (On My iPhone → ViPER Player).
- **ViPER files**: DDC profiles (`.vdc`), convolver kernels (`.wav`/`.irs`) and presets (`.json`) are imported from **ViPER → Settings → Files**.
- **Jailbreak tweak** (rootless or roothide, iOS 15+): the tweak is bundled in the app. Open **ViPER → system-audio button** (iPhone with waves), choose *roothide* or *rootless*, open the package in Sileo, Zebra or Filza, respring, then turn on **Process system audio**. The same `.deb` files are on the release page.

## ViPER settings

Everything ViPER4Android offers, with the same controls and ranges. Each section has a ⓘ button with a detailed explanation in the app.

**Top bar**: power switch (whole ViPER on/off), output devices and their presets, system-wide processing (jailbreak), presets, settings.

| Section | What it does |
|---|---|
| Master limiter | Output gain, left/right balance, limiter ceiling. On iOS, also the **Pre-amp** (below). |
| Playback gain control | Automatic volume levelling between quiet and loud tracks (strength, max gain, output threshold). |
| LUFS targeting | Normalises perceived loudness to a target (e.g. −14 LUFS), with max gain and speed. |
| FET compressor | Classic FET-style compressor: threshold, ratio, knee, gain, attack/release (manual or automatic), crest, adaptation, no-clip. |
| Multiband compressor | Same compressor on 3 or 5 independent frequency bands. |
| ViPER-DDC | Headphone correction from a `.vdc` profile matching your model. |
| Spectrum extension | Restores air and treble detail lost to MP3/AAC by synthesising harmonics (strength, exciter). |
| FIR equalizer | 10 to 31 bands, built-in and custom presets, with a response graph. |
| Dynamic EQ | Bands that only cut (or boost) when a frequency gets too loud: frequency, Q, filter type, target gain, threshold, attack, release. |
| Convolver | Applies an impulse response (room, speaker, headphone) from a kernel file, with cross-channel mix. |
| Field surround | Wider, deeper stereo stage without HRTF (surround strength, mid image, depth). |
| Differential surround | Small inter-channel delay for space; delay, reverse, wet/dry, low-pass. |
| Stereo imager | Separate stereo width for lows, mids and highs, with adjustable crossovers. |
| Headphone surround+ | HRTF virtual speakers in front of you (quality 0–4). |
| Reverb | Room size, width, damping, wet and dry levels. |
| Dynamic system | Physical bass punch for headphones, tuned per headphone type (X/Y bands, side gain, device presets). |
| Tube simulator | 12AX7 / 12AU7 / 6N1P tube stage: drive and wet/dry mix. |
| Psychoacoustic bass | Makes small earphones sound deeper using the "missing fundamental" effect (cutoff, intensity, harmonics, original bass level). |
| ViPER Bass / ViPER Bass Mono | Bass boost in Natural, Pure Bass+ or Subwoofer mode (frequency, gain, anti-pop); the Mono version sums the bass to mono first. |
| ViPER Clarity | Treble detail and presence in Natural, OZone+ or XHiFi mode. |
| Auditory protection | Crossfeed to reduce "in the head" listening fatigue (mild / medium / strong). |
| AnalogX | Analogue warmth (mild / medium / strong). |
| Speaker optimization | Correction filter for the built-in speaker. |

**Presets**: save, load, rename, update and delete your own presets; import `.json` presets from ViPER4Android.
**Per-device settings**: speaker, wired headphones and each Bluetooth/USB device keep their own settings, switched automatically when the output changes.

## Pre-amp (without jailbreak)

ViPER is the same engine on every platform, but *where* it sits in the audio chain changes how strong its effects sound.

- **Android**: ViPER4Android is attached to the output mix by the system, and the stream volume is applied **before** it. At medium volume ViPER receives a quieter signal and has headroom to add bass, clarity or EQ boosts.
- **iOS without jailbreak**: iOS does not let an app process other apps' audio, so ViPER runs inside ViPER Player: it wraps the render callback VLC installs on its RemoteIO unit, and every buffer VLC produces goes through ViPER before going to iOS. The system volume is applied **after** ViPER, so ViPER always receives full-scale audio. Boosts then hit ViPER's soft clipper and the master limiter: measured on the engine, ViPER Bass (gain 5) adds +11 dB on a −12 dBFS signal but only +6 dB at −1 dBFS, and the limiter "pumps" the whole mix down on every bass hit, which also costs clarity.

The **Pre-amp** slider (Master limiter section, −12…0 dB, default −6 dB) lowers the signal right before ViPER to give back that headroom: with −6 dB, ViPER Bass is back to +10.8 dB on a loud signal. Raise the phone volume to compensate. It is an iOS addition, not stored in presets, and greyed out in system-wide mode.

## System-wide processing (jailbreak tweak)

The tweak (`jailbreak/`, experimental) has two parts:

- **mediaserverd**: hooks `AudioUnitRender` and processes the output of the system mixer — the mix of every app — before it reaches the output device. The aim is to run **before the volume**, as on Android, so no pre-amp is needed.
- **SpringBoard**: relays the settings. The app is sandboxed, so it writes the commands it would send to its own engine into files in its container and posts a notification; SpringBoard copies the right file into the jailbreak root and `mediaserverd` replays it on its own ViPER instance.

What this gives:

- **Settings without the app**: the app writes one settings file per known output device plus a default. SpringBoard watches the audio route and hands `mediaserverd` the matching one, so per-device settings keep switching (speaker ↔ headphones ↔ Bluetooth) and survive reboots and resprings, even when the app is closed. Open the app once with system processing on to create the files.
- **No double processing**: in system mode the player's own engine is bypassed.
- **Status in the app** (system-audio dialog): tweak detected, settings received, sample rate, input and output peaks. To check that ViPER runs before the volume, play something and change the volume: if the **input peak** does not move, it does.
- **Audio report**: lists every audio unit the hook sees, and lets you change which ones are processed (Auto/mixer, output unit, both, observe only) if a device's audio graph differs.

## How it works

| Part | Where |
|---|---|
| C bridge to ViPERDSP (port of ViPERFX_RE `ViperContext.cpp`), pre-amp | `Engine/ViperBridge.*` |
| Audio tap: wraps the render callback VLC installs on its RemoteIO unit | `Engine/ViperAudioTap.*`, `Engine/ViperBootstrap.m` |
| ViPER4Android port (params, presets, prefs, view model, UI) | `App/` |
| Strings (converted from ViPER4Android, plus translations) | `Resources/Localization`, `scripts/convert_strings.py` |
| Xcode integration into vlc-ios (tab, name, icon, ViPER colours, no VLC branding or donation screens) | `scripts/integrate.rb`, `Resources/Branding`, `Resources/Icon` |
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

CI (`.github/workflows/build.yml`) builds the `.ipa`, `.tipa` and both `.deb` packages on every push to `main` and publishes them on the release named after `VERSION` (e.g. `v1.2`).

## Credits and licenses

- ViPER4Android app — likelikeslike and contributors, GPL-3.0. The Swift port in `App/` is a derivative work and is distributed under **GPL-3.0** (see `LICENSE`).
- ViPERDSP / ViPERFX_RE — reverse-engineered ViPER4Android FX. Original ViPER DSP © Zhuhang and ViPER520. No license is granted by its authors: **non-commercial use only**. It is referenced as a submodule, not copied.
- VLC for iOS — VideoLAN, MPL-2.0 / GPL-2.0-or-later. VLC and the cone are trademarks of VideoLAN; this project is not affiliated with or endorsed by VideoLAN.
- fishhook — Facebook, BSD (`Engine/fishhook.LICENSE`).
- ViPER icon and "V" glyph — from ViPER4Android resources, GPL-3.0.

This project is free and non-commercial.
