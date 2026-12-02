#import <Foundation/Foundation.h>
#import <math.h>

#import "HUDCommon.h"
#import "HUDSystemSampler.h"

static NSTimer *gRuntimeTimer;

static void HUDStartRuntimeSampler(void) {
    if (gRuntimeTimer) return;

    gRuntimeTimer = [NSTimer scheduledTimerWithTimeInterval:1.0
                                                   repeats:YES
                                                     block:^(NSTimer *timer) {
        HUDSystemSampler *sampler = [HUDSystemSampler sharedSampler];
        double cpu = [sampler systemCPUPercent];
        double temperature = [sampler systemTemperature];

        NSDictionary *sample = @{
            @"cpu": @(isnan(cpu) ? -1.0 : cpu),
            @"temp": @(isnan(temperature) ? -1.0 : temperature),
            @"ts": @(CFAbsoluteTimeGetCurrent()),
        };

        HUDSetPreferenceInDomain(HUD_RUNTIME_DOMAIN, @"sample", sample);
        HUDPostNotification(HUD_NOTIFY_STATS);
    }];
    gRuntimeTimer.tolerance = 0.15;
}

void HUDSpringBoardInitialize(void) {
    if (!HUDIsSpringBoard()) return;

    static BOOL initialized;
    if (initialized) return;
    initialized = YES;

    dispatch_async(dispatch_get_main_queue(), ^{
        HUDStartRuntimeSampler();
    });
}
