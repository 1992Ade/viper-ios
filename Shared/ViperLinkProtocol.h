// ViPER Player — contract between the app and the jailbreak tweak.
//
// The app (sandboxed) records the commands it would send to its own
// ViperBridge into command files inside its container and posts
// VIPER_NOTE_APP_CHANGED. The SpringBoard part of the tweak copies them
// into the jailbreak root and posts VIPER_NOTE_RELOAD; the mediaserverd
// part replays them on its own ViperBridge. Status flows back through
// notify_set_state on the VIPER_KEY_* names, which sandboxed apps can read.

#pragma once

#include <math.h>
#include <stdint.h>

#define VIPER_APP_BUNDLE_ID   "com.1992ade.viperplayer"

#define VIPER_NOTE_APP_CHANGED "com.1992ade.viperplayer.app-changed"
#define VIPER_NOTE_RELOAD      "com.1992ade.viperplayer.reload"
#define VIPER_NOTE_PROBE       "com.1992ade.viperplayer.probe"
#define VIPER_NOTE_PROBE_READY "com.1992ade.viperplayer.probe-ready"

// State: (version << 48) | (state generation & 0xFFFFFF) << 24 | (kernel generation & 0xFFFFFF)
#define VIPER_KEY_ALIVE  "com.1992ade.viperplayer.tweak.alive"
// State: sampleRate << 32 | flags << 24 | counter << 16 | peakIn << 8 | peakOut
//   peaks are -dBFS in 0.5 dB steps (0 = full scale, 255 = silence)
#define VIPER_KEY_STATUS "com.1992ade.viperplayer.tweak.status"
// State: which package installed the tweak (set by the SpringBoard part).
#define VIPER_KEY_PROVIDER "com.1992ade.viperplayer.tweak.provider"
enum { VIPER_PROVIDER_UNKNOWN = 0, VIPER_PROVIDER_PLAYER = 1, VIPER_PROVIDER_STANDALONE = 2 };

#define VIPER_TWEAK_VERSION 1

enum {
    VIPER_STATUS_PROCESSING   = 1 << 0, // ViPER ran on the last buffers
    VIPER_STATUS_HOOKED       = 1 << 1, // at least one audio unit seen
    VIPER_STATUS_UNSUPPORTED  = 1 << 2, // target unit format not processable
};

// Command files: "VPC1", u32 generation, then records
// { i32 param, u32 size, u8 payload[size] } (little endian).
#define VIPER_CMD_MAGIC 0x31435056u /* "VPC1" */
#define VIPER_STATE_FILE  "state.cmd"
#define VIPER_KERNEL_FILE "kernel.cmd"
#define VIPER_PROBE_FILE  "probe.txt"

// Folder inside the app's data container.
#define VIPER_APP_LINK_DIR "Library/Application Support/ViPER/System"
// Folder inside the jailbreak root (resolved with jbroot()).
#define VIPER_JB_LINK_DIR  "/var/mobile/Library/ViPERPlayer"

// Tweak-only record (ignored by ViperBridge): ParamValue int, which audio
// units the mediaserverd hook processes.
#define VIPER_LINK_TARGET_MODE 0x56500010
// Tweak-only record: ParamValue bytes = name of the kernel command file
// (k_<hex>.cmd) this device's settings use, empty when none.
#define VIPER_LINK_KERNEL 0x56500011

// Per-device command files written by the app: d_<hex of device id>.cmd,
// d_.cmd for devices it has never seen. Device ids follow
// App/Audio/AudioOutputDetector.swift (the relay recomputes them).
#define VIPER_DEVICE_FILE_PREFIX "d_"

enum {
    VIPER_TARGET_AUTO = 0,    // mixer units, bus 0
    VIPER_TARGET_OUTPUT = 1,  // output units, bus 0
    VIPER_TARGET_BOTH = 2,
    VIPER_TARGET_PROBE = 3,   // observe only, never modify audio
};

static inline uint8_t viper_link_peak_code(float peak) {
    if (!(peak > 0.0f)) return 255;
    float db = -20.0f * log10f(peak);
    if (db < 0.0f) db = 0.0f;
    float code = db * 2.0f;
    return code > 254.0f ? 254 : (uint8_t)code;
}
