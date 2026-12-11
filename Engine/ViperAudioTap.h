// ViPER Player — inserts ViPERDSP into VLC's audio output.
//
// MobileVLCKit (unmodified, LGPL binary) renders through a RemoteIO
// AudioUnit (modules/audio_output/audiounit_ios.m + coreaudio_common.c).
// We rebind AudioUnitSetProperty in-process and wrap the render callback
// VLC installs, so every buffer VLC produces goes through ViPER before
// reaching the hardware. Nothing outside this app is touched.

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, ViperTapStatus) {
    ViperTapStatusIdle = 0,        // no VLC audio unit seen yet
    ViperTapStatusActive = 1,      // processing a supported stream
    ViperTapStatusUnsupported = 2, // stream format ViPER cannot process (passthrough)
};

@interface ViperAudioTap : NSObject

// Install the hook. Must run before VLC creates its first audio output
// (call it from application:willFinishLaunchingWithOptions:).
+ (void)install;

+ (ViperTapStatus)status;
+ (double)sampleRate;
+ (NSInteger)channelCount;
// Human readable description of the current stream format.
+ (NSString *)formatDescription;

@end

NS_ASSUME_NONNULL_END
