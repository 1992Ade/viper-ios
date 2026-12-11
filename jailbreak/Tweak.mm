// ViPER Player — system-wide tweak.
//
// mediaserverd: hooks AudioUnitRender. After the original call the buffer of
// the system mixer holds the mixed output of every app, before it reaches the
// output device where the system volume is applied (to be confirmed on each
// device with the input-peak test in the app). ViPER processes it in place,
// exactly like the in-app tap processes VLC's buffers.
//
// SpringBoard: relays the command files the sandboxed app writes in its
// container to the jailbreak root, where mediaserverd can read them, and
// copies the probe report back. See Shared/ViperLinkProtocol.h.

#import <Foundation/Foundation.h>
#import <AudioToolbox/AudioToolbox.h>
#import <AVFoundation/AVFoundation.h>
#include <dispatch/dispatch.h>
#include <notify.h>
#include <substrate.h>

#include <atomic>
#include <exception>
#include <dlfcn.h>
#include <unistd.h>
#include <cmath>
#include <cstring>
#include <string>
#include <vector>

#include "ViperBridge.h"
#include "ViperLinkProtocol.h"

#if __has_include(<roothide.h>)
#include <roothide.h>
static NSString *JBPath(const char *path) { return [NSString stringWithUTF8String:jbroot(path)]; }
#else
static NSString *JBPath(const char *path) { return [@"/var/jb" stringByAppendingString:@(path)]; }
#endif

#define VLOG(fmt, ...) NSLog(@"[ViPERPlayerSystem] " fmt, ##__VA_ARGS__)

static NSString *LinkDir(void) {
    NSString *dir = JBPath(VIPER_JB_LINK_DIR);
    [[NSFileManager defaultManager] createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:nil];
    return dir;
}

// MARK: - Command files

struct Command {
    int32_t param;
    std::vector<uint8_t> payload;
};

static bool ParseCommands(NSData *data, uint32_t *generation, std::vector<Command> *out) {
    const uint8_t *p = static_cast<const uint8_t *>(data.bytes);
    size_t n = data.length, off = 8;
    if (n < 8) return false;
    uint32_t magic;
    std::memcpy(&magic, p, 4);
    if (magic != VIPER_CMD_MAGIC) return false;
    std::memcpy(generation, p + 4, 4);
    out->clear();
    while (off + 8 <= n) {
        Command c;
        uint32_t size;
        std::memcpy(&c.param, p + off, 4);
        std::memcpy(&size, p + off + 4, 4);
        off += 8;
        if (off + size > n) return false;
        c.payload.assign(p + off, p + off + size);
        off += size;
        out->push_back(std::move(c));
    }
    return true;
}

// MARK: - mediaserverd

namespace {

enum Role : uint8_t { kRoleOther = 0, kRoleMixer = 1, kRoleOutput = 2 };

struct Slot {
    std::atomic<AudioUnit> unit{nullptr};
    UInt32 bus = 0;
    Role role = kRoleOther;
    OSType type = 0, subtype = 0;
    bool formatKnown = false;
    bool supported = false;
    bool isFloat = false;
    bool interleaved = true;
    UInt32 bits = 0;
    UInt32 channels = 0;
    double sampleRate = 0;
    std::atomic<ViperBridge *> bridge{nullptr};
    std::atomic<bool> bridgePending{false};
    // Diagnostics for the audio report: 0 none, 1 queued, 2 created,
    // 3 configured, 4 ready, 5 failed.
    std::atomic<int> bridgeStage{0};
    std::atomic<uint64_t> processedCalls{0};
    std::atomic<uint64_t> calls{0};
    std::atomic<uint32_t> lastFrames{0};
    std::atomic<float> peakIn{0}, peakOut{0};       // since last status tick
    std::atomic<float> reportPeak{0};               // since last probe
    std::atomic<bool> processed{false};
};

constexpr int kMaxSlots = 32;
Slot gSlots[kMaxSlots];

dispatch_queue_t gQueue;
std::atomic<int> gTargetMode{VIPER_TARGET_AUTO};
std::atomic<bool> gEnabled{false};
std::atomic<bool> gHooked{false};

// Last loaded commands, replayed on bridges created later. Queue-only.
std::vector<Command> gStateCmds, gKernelCmds;
uint32_t gStateGen = 0, gKernelGen = 0;

int gAliveToken = -1, gStatusToken = -1;
dispatch_source_t gStatusTimer;
NSTimeInterval gStartUptime;
bool gUninstalled = false;
std::string gDylibPath;
uint8_t gCounter = 0;

OSStatus (*orig_AudioUnitRender)(AudioUnit, AudioUnitRenderActionFlags *, const AudioTimeStamp *, UInt32, UInt32,
                                 AudioBufferList *);
OSStatus (*orig_AudioComponentInstanceDispose)(AudioComponentInstance);

void Replay(ViperBridge *b, const std::vector<Command> &cmds) {
    for (const auto &c : cmds) {
        if (c.param == VIPER_LINK_TARGET_MODE || c.param == VIPER_LINK_KERNEL) continue;
        viper_bridge_set_param(b, c.param, c.payload.data(), c.payload.size());
    }
}

void PublishAlive() {
    if (gUninstalled) return;
    if (gAliveToken < 0) notify_register_check(VIPER_KEY_ALIVE, &gAliveToken);
    uint64_t v = (uint64_t(VIPER_TWEAK_VERSION) << 48) | (uint64_t(gStateGen & 0xFFFFFF) << 24) |
                 uint64_t(gKernelGen & 0xFFFFFF);
    notify_set_state(gAliveToken, v);
}

// Queue only.
void LoadFiles() {
    if (gUninstalled) return;
    NSString *dir = LinkDir();
    uint32_t gen = 0;
    std::vector<Command> cmds;
    NSData *kernel = [NSData dataWithContentsOfFile:[dir stringByAppendingPathComponent:@VIPER_KERNEL_FILE]];
    if (kernel && ParseCommands(kernel, &gen, &cmds) && gen != gKernelGen) {
        gKernelCmds.swap(cmds);
        gKernelGen = gen;
        for (auto &s : gSlots) {
            if (ViperBridge *b = s.bridge.load()) Replay(b, gKernelCmds);
        }
    }
    NSData *state = [NSData dataWithContentsOfFile:[dir stringByAppendingPathComponent:@VIPER_STATE_FILE]];
    if (state && ParseCommands(state, &gen, &cmds)) {
        gStateCmds.swap(cmds);
        gStateGen = gen;
        bool enabled = false;
        for (const auto &c : gStateCmds) {
            if (c.payload.size() < 13) continue;
            if (c.param == VIPER_PARAM_ENABLE) enabled = c.payload[12] != 0;
            if (c.param == VIPER_LINK_TARGET_MODE) {
                int32_t v;
                std::memcpy(&v, c.payload.data() + 12, 4);
                gTargetMode.store(v);
            }
        }
        for (auto &s : gSlots) {
            if (ViperBridge *b = s.bridge.load()) Replay(b, gStateCmds);
        }
        gEnabled.store(enabled);
    }
    PublishAlive();
    VLOG(@"loaded state gen %u (enabled %d, target %d), kernel gen %u", gStateGen, gEnabled.load(),
         gTargetMode.load(), gKernelGen);
}

void Classify(Slot &s, AudioUnit unit, UInt32 bus) {
    s.bus = bus;
    AudioComponentDescription desc = {};
    AudioComponent comp = AudioComponentInstanceGetComponent(unit);
    if (comp && AudioComponentGetDescription(comp, &desc) == noErr) {
        s.type = desc.componentType;
        s.subtype = desc.componentSubType;
        s.role = desc.componentType == kAudioUnitType_Mixer ? kRoleMixer
               : desc.componentType == kAudioUnitType_Output ? kRoleOutput : kRoleOther;
    }
    AudioStreamBasicDescription asbd = {};
    UInt32 size = sizeof(asbd);
    if (AudioUnitGetProperty(unit, kAudioUnitProperty_StreamFormat, kAudioUnitScope_Output, bus, &asbd, &size) ==
        noErr) {
        s.formatKnown = true;
        s.isFloat = asbd.mFormatFlags & kAudioFormatFlagIsFloat;
        s.interleaved = !(asbd.mFormatFlags & kAudioFormatFlagIsNonInterleaved);
        s.bits = asbd.mBitsPerChannel;
        s.channels = asbd.mChannelsPerFrame;
        s.sampleRate = asbd.mSampleRate;
        s.supported = asbd.mFormatID == kAudioFormatLinearPCM && s.channels == 2 && asbd.mSampleRate > 0 &&
                      ((s.isFloat && s.bits == 32) || (!s.isFloat && (s.bits == 16 || s.bits == 32)));
    }
}

Slot *FindSlot(AudioUnit unit, UInt32 bus) {
    for (auto &s : gSlots) {
        if (s.unit.load(std::memory_order_acquire) == unit && s.bus == bus) return &s;
    }
    for (auto &s : gSlots) {
        AudioUnit expected = nullptr;
        if (s.unit.load() == nullptr) {
            Classify(s, unit, bus);
            if (s.unit.compare_exchange_strong(expected, unit)) {
                gHooked.store(true);
                return &s;
            }
        }
    }
    return nullptr;
}

bool WantsProcessing(const Slot &s) {
    if (!gEnabled.load(std::memory_order_relaxed) || s.bus != 0) return false;
    switch (gTargetMode.load(std::memory_order_relaxed)) {
        case VIPER_TARGET_AUTO: return s.role == kRoleMixer;
        case VIPER_TARGET_OUTPUT: return s.role == kRoleOutput;
        case VIPER_TARGET_BOTH: return s.role == kRoleMixer || s.role == kRoleOutput;
        default: return false;
    }
}

void EnsureBridge(Slot &s) {
    bool expected = false;
    if (!s.bridgePending.compare_exchange_strong(expected, true)) return;
    const double sr = s.sampleRate;
    Slot *slot = &s;
    slot->bridgeStage.store(1);
    VLOG(@"creating ViPER for unit (%.0f Hz)", sr);
    dispatch_async(gQueue, ^{
        try {
            ViperBridge *b = viper_bridge_create();
            if (!b) { slot->bridgeStage.store(5); VLOG(@"viper_bridge_create failed"); return; }
            slot->bridgeStage.store(2);
            viper_bridge_configure(b, static_cast<uint32_t>(sr), 2);
            slot->bridgeStage.store(3);
            Replay(b, gKernelCmds);
            Replay(b, gStateCmds);
            slot->bridge.store(b, std::memory_order_release);
            slot->bridgeStage.store(4);
            VLOG(@"ViPER ready");
        } catch (const std::exception &e) {
            slot->bridgeStage.store(5);
            VLOG(@"ViPER creation failed: %s", e.what());
        } catch (...) {
            slot->bridgeStage.store(5);
            VLOG(@"ViPER creation failed");
        }
    });
}

template <typename T>
float Peak(const T *p, size_t n, float scale) {
    float m = 0;
    for (size_t i = 0; i < n; i++) m = std::fmax(m, std::fabs(static_cast<float>(p[i]) * scale));
    return m;
}

float BufferPeak(const Slot &s, const AudioBufferList *io, UInt32 frames) {
    float m = 0;
    for (UInt32 i = 0; i < io->mNumberBuffers; i++) {
        const AudioBuffer &b = io->mBuffers[i];
        if (!b.mData) continue;
        if (s.isFloat) m = std::fmax(m, Peak(static_cast<const float *>(b.mData), b.mDataByteSize / 4, 1.0f));
        else if (s.bits == 16) m = std::fmax(m, Peak(static_cast<const int16_t *>(b.mData), b.mDataByteSize / 2, 1.0f / 32768.0f));
        else m = std::fmax(m, Peak(static_cast<const int32_t *>(b.mData), b.mDataByteSize / 4, 1.0f / 2147483648.0f));
    }
    return m;
}

void AtomicMax(std::atomic<float> &a, float v) {
    float cur = a.load(std::memory_order_relaxed);
    while (v > cur && !a.compare_exchange_weak(cur, v, std::memory_order_relaxed)) {}
}

bool Process(Slot &s, ViperBridge *b, AudioBufferList *io, UInt32 frames) {
    if (!s.supported) return false;
    if (s.interleaved) {
        if (io->mNumberBuffers != 1 || !io->mBuffers[0].mData) return false;
        void *d = io->mBuffers[0].mData;
        const UInt32 max = io->mBuffers[0].mDataByteSize / (s.bits / 8 * 2);
        if (frames > max) frames = max;
        if (s.isFloat) return viper_bridge_process_f32_interleaved(b, static_cast<float *>(d), frames) == 0;
        if (s.bits == 16) return viper_bridge_process_s16_interleaved(b, static_cast<int16_t *>(d), frames) == 0;
        return viper_bridge_process_s32_interleaved(b, static_cast<int32_t *>(d), frames) == 0;
    }
    if (!s.isFloat || io->mNumberBuffers != 2 || !io->mBuffers[0].mData || !io->mBuffers[1].mData) return false;
    return viper_bridge_process_f32_planar(b, static_cast<float *>(io->mBuffers[0].mData),
                                           static_cast<float *>(io->mBuffers[1].mData), frames) == 0;
}

OSStatus hook_AudioUnitRender(AudioUnit unit, AudioUnitRenderActionFlags *flags, const AudioTimeStamp *ts, UInt32 bus,
                              UInt32 frames, AudioBufferList *io) {
    OSStatus rc = orig_AudioUnitRender(unit, flags, ts, bus, frames, io);
    if (rc != noErr || io == nullptr || frames == 0) return rc;
    if (flags && (*flags & kAudioUnitRenderAction_OutputIsSilence)) return rc;
    Slot *s = FindSlot(unit, bus);
    if (!s) return rc;
    s->calls.fetch_add(1, std::memory_order_relaxed);
    s->lastFrames.store(frames, std::memory_order_relaxed);
    if (!s->formatKnown) return rc;
    const float in = BufferPeak(*s, io, frames);
    AtomicMax(s->reportPeak, in);
    if (!WantsProcessing(*s)) {
        s->processed.store(false, std::memory_order_relaxed);
        return rc;
    }
    AtomicMax(s->peakIn, in);
    ViperBridge *b = s->bridge.load(std::memory_order_acquire);
    if (!b) {
        EnsureBridge(*s);
        return rc;
    }
    const bool ok = Process(*s, b, io, frames);
    s->processed.store(ok, std::memory_order_relaxed);
    if (ok) s->processedCalls.fetch_add(1, std::memory_order_relaxed);
    if (ok) AtomicMax(s->peakOut, BufferPeak(*s, io, frames));
    return rc;
}

OSStatus hook_AudioComponentInstanceDispose(AudioComponentInstance unit) {
    for (auto &s : gSlots) {
        if (s.unit.load() != unit) continue;
        ViperBridge *b = s.bridge.exchange(nullptr);
        s.bridgePending.store(false);
        s.bridgeStage.store(0);
        s.processedCalls.store(0);
        s.formatKnown = s.supported = false;
        s.calls.store(0);
        s.unit.store(nullptr, std::memory_order_release);
        if (b) {
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, NSEC_PER_SEC), gQueue, ^{ viper_bridge_destroy(b); });
        }
    }
    return orig_AudioComponentInstanceDispose(unit);
}

// The package can be removed while mediaserverd keeps the dylib loaded:
// stand down (no processing, not reported alive) once the file is gone.
void CheckStillInstalled() {
    if (gUninstalled || gDylibPath.empty()) return;
    if (access(gDylibPath.c_str(), F_OK) == 0) return;
    gUninstalled = true;
    gEnabled.store(false);
    if (gAliveToken < 0) notify_register_check(VIPER_KEY_ALIVE, &gAliveToken);
    notify_set_state(gAliveToken, 0);
    VLOG(@"tweak removed, standing down");
}

void PublishStatus() {
    static unsigned tick = 0;
    if (++tick % 8 == 0) CheckStillInstalled();
    if (gUninstalled) return;
    if (gStatusToken < 0) notify_register_check(VIPER_KEY_STATUS, &gStatusToken);
    uint32_t flags = gHooked.load() ? VIPER_STATUS_HOOKED : 0;
    uint32_t sr = 0;
    float in = 0, out = 0;
    for (auto &s : gSlots) {
        if (!s.unit.load() || !WantsProcessing(s)) continue;
        if (!s.supported) flags |= VIPER_STATUS_UNSUPPORTED;
        if (s.processed.load()) {
            flags |= VIPER_STATUS_PROCESSING;
            sr = static_cast<uint32_t>(s.sampleRate);
        }
        in = std::fmax(in, s.peakIn.exchange(0));
        out = std::fmax(out, s.peakOut.exchange(0));
    }
    gCounter++;
    uint64_t v = (uint64_t(sr) << 32) | (uint64_t(flags & 0xFF) << 24) | (uint64_t(gCounter) << 16) |
                 (uint64_t(viper_link_peak_code(in)) << 8) | viper_link_peak_code(out);
    notify_set_state(gStatusToken, v);
}

NSString *FourCC(OSType t) {
    char c[5] = {char(t >> 24), char(t >> 16), char(t >> 8), char(t), 0};
    for (int i = 0; i < 4; i++) if (c[i] < 32 || c[i] > 126) c[i] = '?';
    return [NSString stringWithUTF8String:c];
}

void WriteProbe() {
    NSMutableString *r = [NSMutableString string];
    [r appendFormat:@"ViPER Player System %d — %@\n", VIPER_TWEAK_VERSION, [NSDate date]];
    [r appendFormat:@"enabled %d, target %d, state gen %u, kernel gen %u\n", gEnabled.load(), gTargetMode.load(),
                    gStateGen, gKernelGen];
    [r appendFormat:@"mediaserverd pid %d, up %.0f s\n", getpid(), [[NSProcessInfo processInfo] systemUptime] - gStartUptime];
    [r appendString:@"type/sub  bus  format              calls   frames  peak    proc  viper  done\n"];
    for (auto &s : gSlots) {
        if (!s.unit.load()) continue;
        NSString *fmt = s.formatKnown
            ? [NSString stringWithFormat:@"%@%u %uch %.0fHz %@", s.isFloat ? @"f" : @"i", s.bits, s.channels,
                                         s.sampleRate, s.interleaved ? @"int" : @"pla"]
            : @"?";
        const float pk = s.reportPeak.exchange(0);
        static NSString *const stages[] = { @"none", @"queued", @"created", @"configured", @"ready", @"FAILED" };
        const int st = s.bridgeStage.load();
        [r appendFormat:@"%@/%@ %3u  %-19@ %7llu %6u  %5.1fdB %@  %@  %llu\n", FourCC(s.type), FourCC(s.subtype),
                        s.bus, fmt, s.calls.load(), s.lastFrames.load(), pk > 0 ? 20 * log10f(pk) : -999.0f,
                        WantsProcessing(s) ? (s.processed.load() ? @"yes" : @"pending") : @"-",
                        stages[st >= 0 && st <= 5 ? st : 0], s.processedCalls.load()];
    }
    [r writeToFile:[LinkDir() stringByAppendingPathComponent:@VIPER_PROBE_FILE] atomically:YES
          encoding:NSUTF8StringEncoding error:nil];
    notify_post(VIPER_NOTE_PROBE_READY);
}

void InitMediaserverd() {
    gStartUptime = [[NSProcessInfo processInfo] systemUptime];
    Dl_info info;
    if (dladdr(reinterpret_cast<void *>(&InitMediaserverd), &info) && info.dli_fname) gDylibPath = info.dli_fname;
    gQueue = dispatch_queue_create("com.1992ade.viperplayer.system", DISPATCH_QUEUE_SERIAL);
    MSHookFunction(reinterpret_cast<void *>(&AudioUnitRender), reinterpret_cast<void *>(&hook_AudioUnitRender),
                   reinterpret_cast<void **>(&orig_AudioUnitRender));
    MSHookFunction(reinterpret_cast<void *>(&AudioComponentInstanceDispose),
                   reinterpret_cast<void *>(&hook_AudioComponentInstanceDispose),
                   reinterpret_cast<void **>(&orig_AudioComponentInstanceDispose));
    dispatch_async(gQueue, ^{ LoadFiles(); });
    int token;
    notify_register_dispatch(VIPER_NOTE_RELOAD, &token, gQueue, ^(int) { LoadFiles(); });
    notify_register_dispatch(VIPER_NOTE_PROBE, &token, gQueue, ^(int) { WriteProbe(); });
    dispatch_source_t timer = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, gQueue);
    dispatch_source_set_timer(timer, DISPATCH_TIME_NOW, 250 * NSEC_PER_MSEC, 50 * NSEC_PER_MSEC);
    dispatch_source_set_event_handler(timer, ^{ PublishStatus(); });
    dispatch_resume(timer);
    gStatusTimer = timer;
    VLOG(@"mediaserverd hooks installed");
}

} // namespace

// MARK: - SpringBoard relay

@interface LSApplicationProxy : NSObject
+ (instancetype)applicationProxyForIdentifier:(NSString *)identifier;
@property (nonatomic, readonly) NSURL *dataContainerURL;
@end

static NSString *AppLinkDir(void) {
    Class cls = NSClassFromString(@"LSApplicationProxy");
    LSApplicationProxy *proxy = [cls applicationProxyForIdentifier:@VIPER_APP_BUNDLE_ID];
    NSString *container = proxy.dataContainerURL.path;
    return container.length ? [container stringByAppendingPathComponent:@VIPER_APP_LINK_DIR] : nil;
}

static void CopyReplacing(NSString *from, NSString *to) {
    NSFileManager *fm = [NSFileManager defaultManager];
    if (![fm fileExistsAtPath:from]) return;
    NSString *tmp = [to stringByAppendingString:@".tmp"];
    [fm removeItemAtPath:tmp error:nil];
    NSError *err = nil;
    if (![fm copyItemAtPath:from toPath:tmp error:&err]) {
        VLOG(@"copy %@ failed: %@", from, err);
        return;
    }
    rename(tmp.fileSystemRepresentation, to.fileSystemRepresentation);
}

// Same device ids as App/Audio/AudioOutputDetector.swift, so the relay can
// follow headphone/speaker/Bluetooth changes while the app is closed.
static NSString *CurrentDeviceId(void) {
    NSArray<AVAudioSessionPortDescription *> *outputs = [AVAudioSession sharedInstance].currentRoute.outputs;
    for (AVAudioSessionPortDescription *o in outputs) {
        if ([o.portType isEqualToString:AVAudioSessionPortCarAudio]) return @"carplay";
    }
    NSArray *bt = @[ AVAudioSessionPortBluetoothA2DP, AVAudioSessionPortBluetoothHFP, AVAudioSessionPortBluetoothLE ];
    for (AVAudioSessionPortDescription *o in outputs) {
        NSString *t = o.portType;
        if ([bt containsObject:t]) return o.UID.length ? o.UID : [@"bt_" stringByAppendingString:o.portName ?: @""];
        if ([t isEqualToString:AVAudioSessionPortUSBAudio])
            return o.UID.length ? o.UID : [@"usb_" stringByAppendingString:o.portName ?: @""];
        if ([t isEqualToString:AVAudioSessionPortHeadphones]) return @"wired_headphone";
    }
    return @"speaker";
}

static NSString *HexName(NSString *s) {
    NSData *d = [s dataUsingEncoding:NSUTF8StringEncoding];
    const uint8_t *b = static_cast<const uint8_t *>(d.bytes);
    NSMutableString *out = [NSMutableString stringWithCapacity:d.length * 2];
    for (NSUInteger i = 0; i < d.length; i++) [out appendFormat:@"%02x", b[i]];
    return out;
}

static NSString *gLastDevice;
static NSString *gLastKernel;

static NSDate *SyncDate(NSString *dir) {
    if (!dir) return nil;
    NSDictionary *a = [[NSFileManager defaultManager]
        attributesOfItemAtPath:[dir stringByAppendingPathComponent:@"sync.json"] error:nil];
    return a.fileModificationDate;
}

// ViPER Player (sandboxed, container) and ViPER4iOS (jbroot) can both drive
// the tweak: share each one's settings snapshot with the other, and use the
// command files of whichever changed its settings last.
static NSString *NewestSource(void) {
    NSString *player = AppLinkDir();
    NSString *standalone = [LinkDir() stringByAppendingPathComponent:@"standalone"];
    NSFileManager *fm = [NSFileManager defaultManager];
    if (player && [fm fileExistsAtPath:player] && [fm fileExistsAtPath:standalone]) {
        CopyReplacing([player stringByAppendingPathComponent:@"sync.json"],
                      [standalone stringByAppendingPathComponent:@"peer.json"]);
        CopyReplacing([standalone stringByAppendingPathComponent:@"sync.json"],
                      [player stringByAppendingPathComponent:@"peer.json"]);
    }
    NSDate *p = SyncDate(player), *s = SyncDate(standalone);
    if (p && (!s || [p compare:s] != NSOrderedAscending)) return player;
    if (s) return standalone;
    return player;
}

static void RelayToMediaserverd(void) {
    NSString *src = NewestSource();
    if (!src) {
        VLOG(@"no ViPER app settings found");
        return;
    }
    NSFileManager *fm = [NSFileManager defaultManager];
    NSString *device = CurrentDeviceId();
    NSString *file = [src stringByAppendingPathComponent:
                              [NSString stringWithFormat:@VIPER_DEVICE_FILE_PREFIX "%@.cmd", HexName(device)]];
    if (![fm fileExistsAtPath:file]) file = [src stringByAppendingPathComponent:@VIPER_DEVICE_FILE_PREFIX ".cmd"];
    NSData *data = [NSData dataWithContentsOfFile:file];
    uint32_t gen = 0;
    std::vector<Command> cmds;
    if (!data || !ParseCommands(data, &gen, &cmds)) {
        VLOG(@"no settings for device %@", device);
        return;
    }
    NSString *kernel = @"";
    for (const auto &c : cmds) {
        if (c.param == VIPER_LINK_KERNEL && c.payload.size() > 12) {
            kernel = [[NSString alloc] initWithBytes:c.payload.data() + 12 length:c.payload.size() - 12
                                            encoding:NSUTF8StringEncoding] ?: @"";
        }
    }
    NSString *dst = LinkDir();
    if (kernel.length && ![kernel isEqualToString:gLastKernel]) {
        CopyReplacing([src stringByAppendingPathComponent:kernel], [dst stringByAppendingPathComponent:@VIPER_KERNEL_FILE]);
    }
    gLastKernel = kernel;
    CopyReplacing(file, [dst stringByAppendingPathComponent:@VIPER_STATE_FILE]);
    gLastDevice = device;
    VLOG(@"relayed settings for %@ (gen %u)", device, gen);
    notify_post(VIPER_NOTE_RELOAD);
}

static void RelayProbeToApp(void) {
    NSString *dst = AppLinkDir();
    if (!dst) return;
    CopyReplacing([LinkDir() stringByAppendingPathComponent:@VIPER_PROBE_FILE],
                  [dst stringByAppendingPathComponent:@VIPER_PROBE_FILE]);
}

static void PublishProvider(void) {
    static int token = -1;
    if (token < 0) notify_register_check(VIPER_KEY_PROVIDER, &token);
    BOOL standalone = [[NSFileManager defaultManager] fileExistsAtPath:JBPath("/Applications/ViPER4iOS.app")];
    notify_set_state(token, standalone ? VIPER_PROVIDER_STANDALONE : VIPER_PROVIDER_PLAYER);
}

static void InitSpringBoard(void) {
    PublishProvider();
    dispatch_queue_t q = dispatch_queue_create("com.1992ade.viperplayer.relay", DISPATCH_QUEUE_SERIAL);
    int token;
    notify_register_dispatch(VIPER_NOTE_APP_CHANGED, &token, q, ^(int) { RelayToMediaserverd(); });
    notify_register_dispatch(VIPER_NOTE_PROBE_READY, &token, q, ^(int) { RelayProbeToApp(); });
    dispatch_async(q, ^{ RelayToMediaserverd(); });
    [[NSNotificationCenter defaultCenter] addObserverForName:AVAudioSessionRouteChangeNotification object:nil
                                                       queue:nil usingBlock:^(NSNotification *) {
        dispatch_async(q, ^{ RelayToMediaserverd(); });
    }];
    // Route notifications are not guaranteed outside the active audio app:
    // also compare the output every 2 s (cheap) and relay on change.
    static dispatch_source_t poll;
    poll = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, q);
    dispatch_source_set_timer(poll, DISPATCH_TIME_NOW, 2 * NSEC_PER_SEC, NSEC_PER_SEC / 2);
    dispatch_source_set_event_handler(poll, ^{
        NSString *device = CurrentDeviceId();
        if (![device isEqualToString:gLastDevice]) RelayToMediaserverd();
    });
    dispatch_resume(poll);
    VLOG(@"SpringBoard relay ready");
}

// MARK: - Entry

__attribute__((constructor)) static void ViperSystemInit(void) {
    @autoreleasepool {
        NSString *process = [[NSProcessInfo processInfo] processName];
        if ([process isEqualToString:@"mediaserverd"]) InitMediaserverd();
        else if ([process isEqualToString:@"SpringBoard"]) InitSpringBoard();
    }
}
