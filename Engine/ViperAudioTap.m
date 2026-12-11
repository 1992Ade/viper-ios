// ViPER Player — inserts ViPERDSP into VLC's audio output. See ViperAudioTap.h.

#import "ViperAudioTap.h"

#import <AudioToolbox/AudioToolbox.h>
#import <stdatomic.h>

#import "ViperBridge.h"
#import "fishhook.h"

typedef struct {
    AURenderCallback original;
    void *original_refcon;
    AudioUnit unit;
    AudioStreamBasicDescription format;
} ViperTapContext;

static OSStatus (*orig_AudioUnitSetProperty)(AudioUnit, AudioUnitPropertyID, AudioUnitScope,
                                             AudioUnitElement, const void *, UInt32);

static _Atomic(NSInteger) g_status = ViperTapStatusIdle;
static _Atomic(double) g_sample_rate = 0;
static _Atomic(NSInteger) g_channels = 0;
static _Atomic(UInt32) g_format_flags = 0;
static _Atomic(UInt32) g_bits = 0;

static BOOL IsRemoteIO(AudioUnit unit) {
    AudioComponent component = AudioComponentInstanceGetComponent(unit);
    if (component == NULL) return NO;
    AudioComponentDescription desc = {0};
    if (AudioComponentGetDescription(component, &desc) != noErr) return NO;
    return desc.componentType == kAudioUnitType_Output &&
           desc.componentSubType == kAudioUnitSubType_RemoteIO;
}

static BOOL IsSupported(const AudioStreamBasicDescription *f) {
    if (f->mFormatID != kAudioFormatLinearPCM || f->mChannelsPerFrame != 2) return NO;
    const BOOL is_float = (f->mFormatFlags & kAudioFormatFlagIsFloat) != 0;
    if (is_float) return f->mBitsPerChannel == 32;
    return (f->mFormatFlags & kAudioFormatFlagIsSignedInteger) != 0 &&
           (f->mBitsPerChannel == 16 || f->mBitsPerChannel == 32);
}

static void PublishFormat(const AudioStreamBasicDescription *f, ViperTapStatus status) {
    atomic_store(&g_sample_rate, f->mSampleRate);
    atomic_store(&g_channels, (NSInteger)f->mChannelsPerFrame);
    atomic_store(&g_format_flags, f->mFormatFlags);
    atomic_store(&g_bits, f->mBitsPerChannel);
    atomic_store(&g_status, status);
}

static void ProcessBuffers(const AudioStreamBasicDescription *f, AudioBufferList *io,
                           UInt32 frames) {
    ViperBridge *bridge = viper_bridge_shared();
    const BOOL is_float = (f->mFormatFlags & kAudioFormatFlagIsFloat) != 0;
    const BOOL planar = (f->mFormatFlags & kAudioFormatFlagIsNonInterleaved) != 0;

    if (planar) {
        if (!is_float || io->mNumberBuffers < 2) return;
        viper_bridge_process_f32_planar(bridge, (float *)io->mBuffers[0].mData,
                                        (float *)io->mBuffers[1].mData, frames);
        return;
    }
    if (io->mNumberBuffers < 1 || io->mBuffers[0].mData == NULL) return;
    void *data = io->mBuffers[0].mData;
    if (is_float) {
        viper_bridge_process_f32_interleaved(bridge, (float *)data, frames);
    } else if (f->mBitsPerChannel == 16) {
        viper_bridge_process_s16_interleaved(bridge, (int16_t *)data, frames);
    } else {
        viper_bridge_process_s32_interleaved(bridge, (int32_t *)data, frames);
    }
}

static OSStatus ViperRenderCallback(void *refcon, AudioUnitRenderActionFlags *flags,
                                    const AudioTimeStamp *ts, UInt32 bus, UInt32 frames,
                                    AudioBufferList *io) {
    ViperTapContext *ctx = (ViperTapContext *)refcon;
    OSStatus err = ctx->original(ctx->original_refcon, flags, ts, bus, frames, io);
    if (err != noErr || io == NULL) return err;
    if (flags != NULL && (*flags & kAudioUnitRenderAction_OutputIsSilence)) return err;
    if (IsSupported(&ctx->format)) ProcessBuffers(&ctx->format, io, frames);
    return err;
}

static void RefreshFormat(ViperTapContext *ctx) {
    AudioStreamBasicDescription f = {0};
    UInt32 size = sizeof(f);
    if (AudioUnitGetProperty(ctx->unit, kAudioUnitProperty_StreamFormat, kAudioUnitScope_Input,
                             0, &f, &size) != noErr) {
        return;
    }
    ctx->format = f;
    if (IsSupported(&f) &&
        viper_bridge_configure(viper_bridge_shared(), (uint32_t)f.mSampleRate,
                               f.mChannelsPerFrame)) {
        PublishFormat(&f, ViperTapStatusActive);
    } else {
        PublishFormat(&f, ViperTapStatusUnsupported);
    }
}

static OSStatus hooked_AudioUnitSetProperty(AudioUnit unit, AudioUnitPropertyID prop,
                                            AudioUnitScope scope, AudioUnitElement element,
                                            const void *data, UInt32 size) {
    if (prop == kAudioUnitProperty_SetRenderCallback && scope == kAudioUnitScope_Input &&
        element == 0 && data != NULL && size >= sizeof(AURenderCallbackStruct) &&
        IsRemoteIO(unit)) {
        const AURenderCallbackStruct *cb = (const AURenderCallbackStruct *)data;
        if (cb->inputProc != NULL && cb->inputProc != ViperRenderCallback) {
            // VLC creates one unit per playback and tears it down with it; the
            // context is intentionally leaked (a few dozen bytes per stream) so
            // a late render call can never touch freed memory.
            ViperTapContext *ctx = calloc(1, sizeof(ViperTapContext));
            ctx->original = cb->inputProc;
            ctx->original_refcon = cb->inputProcRefCon;
            ctx->unit = unit;
            RefreshFormat(ctx);
            const AURenderCallbackStruct wrapped = {
                .inputProc = ViperRenderCallback,
                .inputProcRefCon = ctx,
            };
            return orig_AudioUnitSetProperty(unit, prop, scope, element, &wrapped,
                                             sizeof(wrapped));
        }
    }
    return orig_AudioUnitSetProperty(unit, prop, scope, element, data, size);
}

@implementation ViperAudioTap

+ (void)install {
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        struct rebinding rb = {
            "AudioUnitSetProperty",
            (void *)hooked_AudioUnitSetProperty,
            (void **)&orig_AudioUnitSetProperty,
        };
        rebind_symbols(&rb, 1);
        if (orig_AudioUnitSetProperty == NULL) {
            orig_AudioUnitSetProperty = AudioUnitSetProperty;
        }
    });
}

+ (ViperTapStatus)status {
    return (ViperTapStatus)atomic_load(&g_status);
}

+ (double)sampleRate {
    return atomic_load(&g_sample_rate);
}

+ (NSInteger)channelCount {
    return atomic_load(&g_channels);
}

+ (NSString *)formatDescription {
    if (atomic_load(&g_status) == ViperTapStatusIdle) return @"—";
    const UInt32 flags = atomic_load(&g_format_flags);
    NSString *type = (flags & kAudioFormatFlagIsFloat) ? @"float" : @"int";
    return [NSString stringWithFormat:@"%.0f Hz · %ld ch · %u-bit %@",
                                      atomic_load(&g_sample_rate),
                                      (long)atomic_load(&g_channels),
                                      (unsigned)atomic_load(&g_bits), type];
}

@end
