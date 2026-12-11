// ViPER Player — C bridge between the iOS app and ViPERDSP.
//
// Mirrors the ViPERFX_RE Android glue (ViperContext): the app sends
// (param id, encoded ParamValue payload) pairs exactly like the
// ViPER4Android app does through AudioEffect.setParameter, and the
// audio tap calls the process functions from the render thread.

#pragma once

#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

typedef struct ViperBridge ViperBridge;

// Same ids as the Android driver's GET params (ViperContext.cpp).
enum {
    VIPER_GET_ENABLED = 1,
    VIPER_GET_CONFIGURE = 2,
    VIPER_GET_PROCESSED_FRAMES = 3,
    VIPER_GET_SAMPLING_RATE = 4,
    VIPER_GET_CONVOLUTION_KERNEL_ID = 5,
    VIPER_GET_DRIVER_VERSION_CODE = 6,
    VIPER_GET_DRIVER_VERSION_NAME = 7,
    VIPER_GET_ARCHITECTURE = 8,
};

// Bridge-private SET params (outside ViPERDSP's id space). They travel
// through viper_bridge_set_param like any other command, so a recorded
// command stream (system-wide mode) carries them too.
enum {
    // ParamValue float: input gain in dB applied before ViPER (headroom).
    VIPER_PARAM_PREGAIN_DB = 0x56500001,
    // ParamValue bool/int: same as viper_bridge_set_enabled.
    VIPER_PARAM_ENABLE = 0x56500002,
};

// Process-wide instance used by the app and the audio tap.
ViperBridge *viper_bridge_shared(void);

ViperBridge *viper_bridge_create(void);
void viper_bridge_destroy(ViperBridge *bridge);

// Equivalent of EFFECT_CMD_SET_CONFIG for a stereo stream.
// Returns false (and leaves the effect unconfigured) when channels != 2.
bool viper_bridge_configure(ViperBridge *bridge, uint32_t sampling_rate, uint32_t channels);

// Equivalent of EFFECT_CMD_ENABLE / EFFECT_CMD_DISABLE.
void viper_bridge_set_enabled(ViperBridge *bridge, bool enabled);
bool viper_bridge_is_enabled(ViperBridge *bridge);

// Equivalent of EFFECT_CMD_RESET.
void viper_bridge_reset(ViperBridge *bridge);

// Equivalent of EFFECT_CMD_SET_PARAM. `payload` uses the ViperParamPayload
// encoding (u32 type, i32 index, u32 count/size, data). Returns 0 or -EINVAL.
int32_t viper_bridge_set_param(
    ViperBridge *bridge, int32_t param, const uint8_t *payload, size_t payload_size
);

// Equivalent of EFFECT_CMD_GET_PARAM. Writes at most `out_capacity` bytes
// and returns the number of bytes written, or -EINVAL.
int32_t viper_bridge_get_param(
    ViperBridge *bridge, int32_t param, void *out, size_t out_capacity
);

// In-place processing. When the effect is disabled or unconfigured the
// buffers are left untouched. Return 0 on success, negative on error.
int32_t viper_bridge_process_f32_interleaved(ViperBridge *bridge, float *samples, uint32_t frames);
int32_t viper_bridge_process_f32_planar(ViperBridge *bridge, float *left, float *right, uint32_t frames);
int32_t viper_bridge_process_s16_interleaved(ViperBridge *bridge, int16_t *samples, uint32_t frames);
int32_t viper_bridge_process_s32_interleaved(ViperBridge *bridge, int32_t *samples, uint32_t frames);

#ifdef __cplusplus
}
#endif
