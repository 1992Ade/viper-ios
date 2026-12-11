// ViPER Player — C bridge between the iOS app and ViPERDSP.
// Logic ported from ViPERFX_RE src/ViperContext.cpp (likelikeslike fork).

#include "ViperBridge.h"

#include <algorithm>
#include <cerrno>
#include <cmath>
#include <cstdint>
#include <cstring>
#include <limits>
#include <mutex>
#include <vector>

#include "log.h"
#include "viper/ViPER.h"
#include "viper/constants.h"

namespace {

constexpr size_t kParamPayloadHeaderSize =
    sizeof(uint32_t) + sizeof(int32_t) + sizeof(uint32_t);

// Identical to DecodeParamValue in ViperContext.cpp.
bool DecodeParamValue(const uint8_t *bytes, size_t byte_count, viper::ParamValue *out) {
    if (bytes == nullptr || out == nullptr || byte_count < kParamPayloadHeaderSize) {
        return false;
    }

    uint32_t type;
    uint32_t count_or_size;
    std::memcpy(&type, bytes, sizeof(type));
    std::memcpy(&out->index, bytes + sizeof(type), sizeof(out->index));
    std::memcpy(
        &count_or_size, bytes + sizeof(type) + sizeof(out->index), sizeof(count_or_size)
    );

    out->type = static_cast<viper::ParamValueType>(type);
    const uint8_t *payload = bytes + kParamPayloadHeaderSize;
    const size_t payload_size = byte_count - kParamPayloadHeaderSize;

    switch (out->type) {
        case viper::ParamValueType::kBool:
            if (count_or_size != 1 || payload_size != 1) return false;
            out->bool_value = payload[0] != 0;
            return true;
        case viper::ParamValueType::kInt:
            if (count_or_size != 1 || payload_size != sizeof(int32_t)) return false;
            std::memcpy(&out->int_value, payload, sizeof(out->int_value));
            return true;
        case viper::ParamValueType::kFloat:
            if (count_or_size != 1 || payload_size != sizeof(float)) return false;
            std::memcpy(&out->float_value, payload, sizeof(out->float_value));
            return true;
        case viper::ParamValueType::kFloatArray:
            if (payload_size != count_or_size * sizeof(float)) return false;
            out->float_array = reinterpret_cast<const float *>(payload);
            out->float_count = count_or_size;
            return true;
        case viper::ParamValueType::kBytes:
            if (payload_size != count_or_size) return false;
            out->bytes = payload;
            out->byte_count = count_or_size;
            return true;
        case viper::ParamValueType::kIntArray:
            if (payload_size != count_or_size * sizeof(int32_t)) return false;
            out->int_array = reinterpret_cast<const int32_t *>(payload);
            out->int_count = count_or_size;
            return true;
        default:
            return false;
    }
}

// Flush denormals to zero for the duration of a render call, like the
// Android glue does around ViPER::Process.
struct ScopedFlushToZero {
#if defined(__aarch64__)
    uint64_t orig;
    ScopedFlushToZero() {
        asm volatile("mrs %0, fpcr" : "=r"(orig));
        asm volatile("msr fpcr, %0" ::"r"(orig | (1 << 24)));
    }
    ~ScopedFlushToZero() { asm volatile("msr fpcr, %0" ::"r"(orig)); }
#else
    ScopedFlushToZero() = default;
#endif
};

template <typename T>
inline T ClampToPcm(float v) {
    constexpr float max_val = static_cast<float>(std::numeric_limits<T>::max());
    const float scaled = v * max_val;
    if (scaled >= max_val) return std::numeric_limits<T>::max();
    if (scaled <= -max_val - 1.0f) return std::numeric_limits<T>::min();
    return static_cast<T>(scaled);
}

} // namespace

struct ViperBridge {
    std::mutex lock;
    ViPER viper;
    std::vector<float> buffer;
    bool enabled = false;
    bool configured = false;
    uint32_t sampling_rate = 0;
    float pregain = 1.0f;

    float *Reserve(uint32_t frames) {
        if (buffer.size() < static_cast<size_t>(frames) * 2) {
            buffer.resize(static_cast<size_t>(frames) * 2);
        }
        return buffer.data();
    }

    // Called with `lock` held and buffer filled with `frames` interleaved
    // stereo samples. Returns false when nothing should be written back.
    bool Run(uint32_t frames) {
        if (!enabled || !configured || frames == 0) return false;
        ScopedFlushToZero ftz;
        if (pregain != 1.0f) {
            float *p = buffer.data();
            for (size_t i = 0, n = static_cast<size_t>(frames) * 2; i < n; i++) p[i] *= pregain;
        }
        viper.Process(buffer, frames);
        return true;
    }
};

extern "C" {

ViperBridge *viper_bridge_shared(void) {
    static ViperBridge *shared = new ViperBridge();
    return shared;
}

ViperBridge *viper_bridge_create(void) { return new ViperBridge(); }

void viper_bridge_destroy(ViperBridge *bridge) { delete bridge; }

bool viper_bridge_configure(ViperBridge *bridge, uint32_t sampling_rate, uint32_t channels) {
    if (bridge == nullptr) return false;
    std::lock_guard<std::mutex> guard(bridge->lock);
    if (channels != 2 || sampling_rate == 0) {
        VIPER_LOGE("ViPER disabled, reason [CH = %u, SR = %u]", channels, sampling_rate);
        bridge->configured = false;
        return false;
    }
    if (bridge->configured && bridge->sampling_rate == sampling_rate) return true;
    bridge->sampling_rate = sampling_rate;
    bridge->viper.SetSamplingRate(sampling_rate);
    bridge->viper.ResetAllEffects();
    bridge->Reserve(8192); // avoid allocating on the render thread
    bridge->configured = true;
    return true;
}

static void SetEnabledLocked(ViperBridge *bridge, bool enabled) {
    if (enabled && !bridge->enabled) {
        bridge->viper.ResetAllEffects();
        std::fill(bridge->buffer.begin(), bridge->buffer.end(), 0.0f);
    }
    bridge->enabled = enabled;
}

void viper_bridge_set_enabled(ViperBridge *bridge, bool enabled) {
    if (bridge == nullptr) return;
    std::lock_guard<std::mutex> guard(bridge->lock);
    SetEnabledLocked(bridge, enabled);
}

bool viper_bridge_is_enabled(ViperBridge *bridge) {
    if (bridge == nullptr) return false;
    std::lock_guard<std::mutex> guard(bridge->lock);
    return bridge->enabled;
}

void viper_bridge_reset(ViperBridge *bridge) {
    if (bridge == nullptr) return;
    std::lock_guard<std::mutex> guard(bridge->lock);
    bridge->viper.ResetAllEffects();
}

int32_t viper_bridge_set_param(
    ViperBridge *bridge, int32_t param, const uint8_t *payload, size_t payload_size
) {
    if (bridge == nullptr) return -EINVAL;
    viper::ParamValue value;
    if (!DecodeParamValue(payload, payload_size, &value)) return -EINVAL;
    std::lock_guard<std::mutex> guard(bridge->lock);
    switch (param) {
        case VIPER_PARAM_PREGAIN_DB: {
            const float db = std::clamp(value.float_value, -24.0f, 12.0f);
            bridge->pregain = std::pow(10.0f, db / 20.0f);
            return 0;
        }
        case VIPER_PARAM_ENABLE:
            SetEnabledLocked(bridge, value.bool_value || value.int_value != 0);
            return 0;
        default:
            return bridge->viper.DispatchParamValue(param, value) ? 0 : -EINVAL;
    }
}

int32_t viper_bridge_get_param(ViperBridge *bridge, int32_t param, void *out, size_t out_capacity) {
    if (bridge == nullptr || out == nullptr) return -EINVAL;
    std::lock_guard<std::mutex> guard(bridge->lock);

    auto write = [&](const void *src, size_t size) -> int32_t {
        if (size > out_capacity) return -EINVAL;
        std::memcpy(out, src, size);
        return static_cast<int32_t>(size);
    };

    switch (param) {
        case VIPER_GET_ENABLED: {
            const int32_t v = bridge->enabled;
            return write(&v, sizeof(v));
        }
        case VIPER_GET_CONFIGURE: {
            const int32_t v = bridge->configured;
            return write(&v, sizeof(v));
        }
        case VIPER_GET_PROCESSED_FRAMES: {
            const uint64_t v = bridge->viper.GetProcessedFrames();
            return write(&v, sizeof(v));
        }
        case VIPER_GET_SAMPLING_RATE: {
            const uint32_t v = bridge->viper.GetSamplingRate();
            return write(&v, sizeof(v));
        }
        case VIPER_GET_CONVOLUTION_KERNEL_ID: {
            const uint32_t v = bridge->viper.GetConvolverKernelID();
            return write(&v, sizeof(v));
        }
        case VIPER_GET_DRIVER_VERSION_CODE: {
            const int32_t v = VERSION_CODE;
            return write(&v, sizeof(v));
        }
        case VIPER_GET_DRIVER_VERSION_NAME:
            return write(VERSION_NAME, std::strlen(VERSION_NAME));
        case VIPER_GET_ARCHITECTURE:
            return write(VIPER_ARCHITECTURE, sizeof(VIPER_ARCHITECTURE) - 1);
        default:
            return -EINVAL;
    }
}

int32_t viper_bridge_process_f32_interleaved(ViperBridge *bridge, float *samples, uint32_t frames) {
    if (bridge == nullptr || samples == nullptr) return -EINVAL;
    std::lock_guard<std::mutex> guard(bridge->lock);
    float *buf = bridge->Reserve(frames);
    std::memcpy(buf, samples, static_cast<size_t>(frames) * 2 * sizeof(float));
    if (!bridge->Run(frames)) return 0;
    std::memcpy(samples, bridge->buffer.data(), static_cast<size_t>(frames) * 2 * sizeof(float));
    return 0;
}

int32_t viper_bridge_process_f32_planar(
    ViperBridge *bridge, float *left, float *right, uint32_t frames
) {
    if (bridge == nullptr || left == nullptr || right == nullptr) return -EINVAL;
    std::lock_guard<std::mutex> guard(bridge->lock);
    float *buf = bridge->Reserve(frames);
    for (uint32_t i = 0; i < frames; i++) {
        buf[2 * i] = left[i];
        buf[2 * i + 1] = right[i];
    }
    if (!bridge->Run(frames)) return 0;
    buf = bridge->buffer.data();
    for (uint32_t i = 0; i < frames; i++) {
        left[i] = buf[2 * i];
        right[i] = buf[2 * i + 1];
    }
    return 0;
}

} // extern "C"

template <typename T>
static int32_t ProcessPcm(ViperBridge *bridge, T *samples, uint32_t frames) {
    if (bridge == nullptr || samples == nullptr) return -EINVAL;
    std::lock_guard<std::mutex> guard(bridge->lock);
    constexpr float max_val = static_cast<float>(std::numeric_limits<T>::max());
    float *buf = bridge->Reserve(frames);
    for (size_t i = 0; i < static_cast<size_t>(frames) * 2; i++) {
        buf[i] = static_cast<float>(samples[i]) / max_val;
    }
    if (!bridge->Run(frames)) return 0;
    buf = bridge->buffer.data();
    for (size_t i = 0; i < static_cast<size_t>(frames) * 2; i++) {
        samples[i] = ClampToPcm<T>(buf[i]);
    }
    return 0;
}

extern "C" {

int32_t viper_bridge_process_s16_interleaved(ViperBridge *bridge, int16_t *samples, uint32_t frames) {
    return ProcessPcm<int16_t>(bridge, samples, frames);
}

int32_t viper_bridge_process_s32_interleaved(ViperBridge *bridge, int32_t *samples, uint32_t frames) {
    return ProcessPcm<int32_t>(bridge, samples, frames);
}

} // extern "C"
