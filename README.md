<p align="center">
  <img src=".github/assets/icon.png" width="128" alt="ViPER icon">
</p>

# ViPER Player & ViPER4iOS

> **On iOS 12+ (jailbroken + AppSync)?** This repository covers the
> iOS 14+ version only. The iOS 12+ version, with its install tutorial
> and limitations, is in
> **[Versions for iOS 12+ (Jailbreak + AppSync)](https://github.com/1992Ade/Versions_for_iOS12_Jailbreak_and_AppSync)**.

ViPER4Android's audio engine and full settings interface, on iOS. Two apps, same ViPER:

| | **ViPER Player** | **ViPER4iOS** |
|---|---|---|
| What it is | A music/video player (based on VLC for iOS) with three tabs: Video, Audio and **ViPER** (playlists, browse and settings in the top bar) | A standalone ViPER manager app, no player |
| For whom | Everyone — no jailbreak needed | Jailbroken devices (rootless or roothide, iOS 15+) |
| What ViPER processes | Audio played in ViPER Player; with the optional tweak, **every app** | **Every app**, system-wide |
| How to get it | `ViPER-Player-v<version>.ipa`, sideloaded (iOS 14+) | `ViPER4iOS-v<version>-roothide.deb` or `-rootless.deb`, from a package manager |
| Contains the tweak | Optional, installed from the app (system-audio button) | Yes, included |

- **ViPER Player without jailbreak**: ViPER processes what you play in ViPER Player. Use the **Pre-amp** (see below) to give the effects their full strength.
- **ViPER Player with the tweak**: the same app also drives the system-wide tweak, so ViPER applies to every app.
- **ViPER4iOS**: for jailbreak users who only want system-wide ViPER: the package installs the tweak and the ViPER4iOS app on the home screen.
- **Both**: they share one tweak and the same settings — change something in one app and the other picks it up when you open it.

Built on:

- **Audio engine**: [ViPERDSP](https://github.com/likelikeslike/ViPERDSP) (submodule), the engine of ViPER4Android FX.
- **Interface**: Swift/SwiftUI port of [ViPER4Android](https://github.com/likelikeslike/ViPER4Android) with all of its options.
- **Player** (ViPER Player only): [VLC for iOS](https://code.videolan.org/videolan/vlc-ios) 3.7.4 (submodule `vlc-ios`), unmodified MobileVLCKit.
- **Languages**: English, French, German, Spanish, Italian, Portuguese, Dutch, Polish, Ukrainian, Turkish, Russian, Japanese, Korean, Chinese (Simplified and Traditional).

## Install

**ViPER Player**

- Download `ViPER-Player-v<version>.ipa` from the [releases](../../releases) and sideload it (AltStore, SideStore, Sideloadly). Requires iOS 14 or later.
- Media: put your files in the *ViPER Player* folder — Finder (Mac), iTunes file sharing (Windows) or the Files app (On My iPhone → ViPER Player).
- Optional, jailbreak: **ViPER → system-audio button** (iPhone with waves) → *roothide* or *rootless* → open the package in Sileo, Zebra or Filza, then turn on **Process system audio**. If ViPER4iOS is already installed, nothing to install: ViPER Player uses its tweak.

**ViPER4iOS**

- Download `ViPER4iOS-v<version>-roothide.deb` (roothide Dopamine) or `-rootless.deb` (Dopamine, palera1n) from the [releases](../../releases) and open it in Sileo, Zebra or Filza. The ViPER4iOS app appears on the home screen; ViPER applies to every app right away.

**Both apps**: DDC profiles (`.vdc`), convolver kernels (`.wav`/`.irs`) and presets (`.json`) are imported from **Settings → Files** in the ViPER screen.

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

With the tweak enabled, your ViPER settings are applied directly to the system: the effect works in **every app** (Music, Spotify, YouTube, games…), not only in ViPER Player.

Two packages, one tweak (only one is installed at a time):

- **ViPER Player System** — the tweak alone, installed from ViPER Player and driven by it.
- **ViPER4iOS** — the tweak plus the ViPER4iOS app.

If both apps are installed they share the same settings: the tweak plays the settings changed last, and each app picks up the other's changes when you open it. The system-audio dialog shows which package installed the tweak. Removing the package unloads the tweak right away, and ViPER Player then goes back to its own engine.

How it works:

- The tweak runs inside `mediaserverd`, the system audio server, and processes the mix of every app on its way to the output, before the volume — so no pre-amp is needed.
- Settings without the app open: one settings file is kept per output device (speaker, wired headphones, each Bluetooth/USB device) plus a default. The tweak watches the audio route and loads the matching one, so per-device settings keep switching and survive reboots and resprings, even when no app is running.
- No double processing: with the tweak enabled, ViPER Player's own engine is bypassed.
- Status (system-audio dialog): tweak detected, settings received, sample rate, input and output peaks. If the **input peak** does not move when you change the volume, ViPER runs before the volume.
- **Audio report**: lists every audio unit the tweak sees and lets you choose which ones are processed (Auto/mixer, output unit, both, observe only), in case a device's audio graph differs.

## How it works

| Part | Where |
|---|---|
| C bridge to ViPERDSP (port of ViPERFX_RE `ViperContext.cpp`), pre-amp | `Engine/ViperBridge.*` |
| Audio tap: wraps the render callback VLC installs on its RemoteIO unit | `Engine/ViperAudioTap.*`, `Engine/ViperBootstrap.m` |
| ViPER4Android port (params, presets, prefs, view model, UI) | `App/` |
| Strings (converted from ViPER4Android, plus translations) | `Resources/Localization`, `scripts/convert_strings.py` |
| Xcode integration into vlc-ios (tabs, top bars, About page, name, icon, ViPER colours, no VLC branding or donation screens) | `scripts/integrate.rb`, `Resources/Branding`, `Resources/Icon` |
| App ↔ tweak contract | `Shared/ViperLinkProtocol.h`, `Engine/ViperSystemLink.*` |
| Jailbreak tweak (mediaserverd hook + SpringBoard relay, Theos) | `jailbreak/` |
| ViPER4iOS app (same `App/` sources, built with `VIPER_STANDALONE`) and its package | `Standalone/`, `scripts/make_standalone.rb`, `scripts/package_standalone.sh` |

## Build

```sh
git clone --recursive https://github.com/1992Ade/viper-ios
cd viper-ios/vlc-ios && pod install && cd ..
ruby scripts/integrate.rb
open vlc-ios/VLC.xcworkspace   # scheme VLC-iOS
```

Tweak: install [roothide/theos](https://github.com/roothide/theos), then `cd jailbreak && make package THEOS_PACKAGE_SCHEME=roothide` (or `rootless`).

ViPER4iOS: `ruby scripts/make_standalone.rb`, build `Standalone/ViPER4iOS.xcodeproj` (scheme ViPER4iOS), sign it with `ldid -SStandalone/entitlements.plist`, then `scripts/package_standalone.sh roothide jailbreak/.theos/_ ViPER4iOS.app ViPER4iOS-roothide.deb` after building the tweak.

CI (`.github/workflows/build.yml`) builds the `.ipa`, the tweak packages and the ViPER4iOS packages on every push to `main` and publishes them on the release named after `VERSION` (e.g. `v1.2`).

## Credits and licenses

- ViPER4Android app — likelikeslike and contributors, GPL-3.0. The Swift port in `App/` is a derivative work and is distributed under **GPL-3.0** (see `LICENSE`).
- ViPERDSP / ViPERFX_RE — reverse-engineered ViPER4Android FX. Original ViPER DSP © Zhuhang and ViPER520. No license is granted by its authors: **non-commercial use only**. It is referenced as a submodule, not copied.
- VLC for iOS — VideoLAN, MPL-2.0 / GPL-2.0-or-later. VLC and the cone are trademarks of VideoLAN; this project is not affiliated with or endorsed by VideoLAN.
- fishhook — Facebook, BSD (`Engine/fishhook.LICENSE`).
- ViPER icon and "V" glyph — from ViPER4Android resources, GPL-3.0.

This project is free and non-commercial.
