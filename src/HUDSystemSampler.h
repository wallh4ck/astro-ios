#import <Foundation/Foundation.h>

@interface HUDSystemSampler : NSObject

+ (instancetype)sharedSampler;

- (double)systemCPUPercent;
- (double)processCPUPercent;
- (double)processMemoryMB;
- (double)systemTemperature;

@end
