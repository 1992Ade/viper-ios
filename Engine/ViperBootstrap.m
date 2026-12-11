// ViPER Player — early bootstrap, no changes to VLC's AppDelegate needed.
//
// +load runs before main(), so the AudioUnitSetProperty rebinding is in place
// before VLC can create its first audio output. The Swift side (logger,
// repository, view model, device monitor) starts once the app has launched.

#import <UIKit/UIKit.h>

#import "ViperAudioTap.h"

@interface ViperBootstrap : NSObject
@end

@implementation ViperBootstrap

+ (void)load {
    [ViperAudioTap install];
    [[NSNotificationCenter defaultCenter]
        addObserverForName:UIApplicationDidFinishLaunchingNotification
                    object:nil
                     queue:[NSOperationQueue mainQueue]
                usingBlock:^(NSNotification *note) {
                    Class boot = NSClassFromString(@"ViperBoot");
                    SEL start = NSSelectorFromString(@"start");
                    if ([boot respondsToSelector:start]) {
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Warc-performSelector-leaks"
                        [boot performSelector:start];
#pragma clang diagnostic pop
                    }
                }];
}

@end
