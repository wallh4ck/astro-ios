#import "HUDSystemSampler.h"

#import <QuartzCore/QuartzCore.h>
#import <mach/mach.h>
#import <mach/processor_info.h>
#import <dlfcn.h>

typedef void *HUDIOHIDEventSystemClientRef;
typedef void *HUDIOHIDServiceClientRef;
typedef void *HUDIOHIDEventRef;

typedef HUDIOHIDEventSystemClientRef (*HIDCreateWithTypeFn)(CFAllocatorRef, uint32_t, CFDictionaryRef);
typedef HUDIOHIDEventSystemClientRef (*HIDCreateFn)(CFAllocatorRef);
typedef CFArrayRef (*HIDCopyServicesFn)(HUDIOHIDEventSystemClientRef);
typedef HUDIOHIDEventRef (*HIDServiceCopyEventFn)(HUDIOHIDServiceClientRef, int64_t, int32_t, int64_t);
typedef double (*HIDEventGetFloatValueFn)(HUDIOHIDEventRef, int32_t);
typedef int32_t (*HIDEventFieldBaseFn)(int32_t);

static HIDCreateWithTypeFn gHIDCreateWithType;
static HIDCreateFn gHIDCreate;
static HIDCopyServicesFn gHIDCopyServices;
static HIDServiceCopyEventFn gHIDServiceCopyEvent;
static HIDEventGetFloatValueFn gHIDEventGetFloatValue;
static HIDEventFieldBaseFn gHIDEventFieldBase;

static BOOL HUDLoadIOHIDSymbols(void) {
    static BOOL loaded;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        void *handle = dlopen("/System/Library/Frameworks/IOKit.framework/IOKit", RTLD_LAZY);
        if (!handle) handle = RTLD_DEFAULT;
        gHIDCreateWithType = (HIDCreateWithTypeFn)dlsym(handle, "IOHIDEventSystemClientCreateWithType");
        gHIDCreate = (HIDCreateFn)dlsym(handle, "IOHIDEventSystemClientCreate");
        gHIDCopyServices = (HIDCopyServicesFn)dlsym(handle, "IOHIDEventSystemClientCopyServices");
        gHIDServiceCopyEvent = (HIDServiceCopyEventFn)dlsym(handle, "IOHIDServiceClientCopyEvent");
        gHIDEventGetFloatValue = (HIDEventGetFloatValueFn)dlsym(handle, "IOHIDEventGetFloatValue");
        gHIDEventFieldBase = (HIDEventFieldBaseFn)dlsym(handle, "IOHIDEventFieldBase");
        loaded = (gHIDCopyServices && gHIDServiceCopyEvent &&
                  gHIDEventGetFloatValue && (gHIDCreateWithType || gHIDCreate));
    });
    return loaded;
}

@implementation HUDSystemSampler {
    uint64_t _previousBusyTicks;
    uint64_t _previousTotalTicks;

    double _previousProcessCPUTime;
    CFTimeInterval _previousProcessCPUSample;

    HUDIOHIDEventSystemClientRef _hidClient;
    CFTimeInterval _lastHIDAttempt;
    double _cachedTemperature;
}

+ (instancetype)sharedSampler {
    static HUDSystemSampler *sampler;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        sampler = [[HUDSystemSampler alloc] init];
    });
    return sampler;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _cachedTemperature = NAN;
    }
    return self;
}

- (double)systemCPUPercent {
    natural_t cpuCount = 0;
    processor_info_array_t info = NULL;
    mach_msg_type_number_t infoCount = 0;

    kern_return_t result = host_processor_info(mach_host_self(),
                                               PROCESSOR_CPU_LOAD_INFO,
                                               &cpuCount,
                                               &info,
                                               &infoCount);
    if (result != KERN_SUCCESS || info == NULL) return NAN;

    uint64_t busy = 0;
    uint64_t total = 0;
    processor_cpu_load_info_t loads = (processor_cpu_load_info_t)info;

    for (natural_t i = 0; i < cpuCount; i++) {
        uint64_t user = loads[i].cpu_ticks[CPU_STATE_USER];
        uint64_t system = loads[i].cpu_ticks[CPU_STATE_SYSTEM];
        uint64_t nice = loads[i].cpu_ticks[CPU_STATE_NICE];
        uint64_t idle = loads[i].cpu_ticks[CPU_STATE_IDLE];

        busy += user + system + nice;
        total += user + system + nice + idle;
    }

    vm_deallocate(mach_task_self(),
                  (vm_address_t)info,
                  infoCount * sizeof(integer_t));

    double percent = 0.0;
    if (_previousTotalTicks > 0 && total > _previousTotalTicks) {
        percent = 100.0 * (double)(busy - _previousBusyTicks) /
                  (double)(total - _previousTotalTicks);
    }

    _previousBusyTicks = busy;
    _previousTotalTicks = total;

    if (percent < 0.0) percent = 0.0;
    if (percent > 100.0) percent = 100.0;
    return percent;
}

- (double)processCPUPercent {
    task_thread_times_info_data_t info;
    mach_msg_type_number_t count = TASK_THREAD_TIMES_INFO_COUNT;

    kern_return_t result = task_info(mach_task_self(),
                                     TASK_THREAD_TIMES_INFO,
                                     (task_info_t)&info,
                                     &count);
    if (result != KERN_SUCCESS) return NAN;

    double now = CACurrentMediaTime();
    double cpuTime = (double)info.user_time.seconds +
                     (double)info.user_time.microseconds / 1000000.0 +
                     (double)info.system_time.seconds +
                     (double)info.system_time.microseconds / 1000000.0;

    double percent = 0.0;
    if (_previousProcessCPUSample > 0.0 && now > _previousProcessCPUSample) {
        double elapsed = now - _previousProcessCPUSample;
        double cores = (double)[NSProcessInfo processInfo].activeProcessorCount;
        percent = 100.0 * (cpuTime - _previousProcessCPUTime) / elapsed / cores;
    }

    _previousProcessCPUTime = cpuTime;
    _previousProcessCPUSample = now;

    if (percent < 0.0) percent = 0.0;
    if (percent > 100.0) percent = 100.0;
    return percent;
}

- (double)processMemoryMB {
    task_vm_info_data_t info;
    mach_msg_type_number_t count = TASK_VM_INFO_COUNT;

    kern_return_t result = task_info(mach_task_self(),
                                     TASK_VM_INFO,
                                     (task_info_t)&info,
                                     &count);
    if (result != KERN_SUCCESS) return NAN;

    return (double)info.phys_footprint / 1048576.0;
}

- (double)systemTemperature {
    if (!HUDLoadIOHIDSymbols()) return NAN;

    if (!_hidClient) {
        CFTimeInterval now = CACurrentMediaTime();
        if (_lastHIDAttempt > 0.0 && now - _lastHIDAttempt < 15.0) {
            return _cachedTemperature;
        }
        _lastHIDAttempt = now;

        if (gHIDCreateWithType) {
            _hidClient = gHIDCreateWithType(kCFAllocatorDefault, 1, NULL);
        }
        if (!_hidClient && gHIDCreate) {
            _hidClient = gHIDCreate(kCFAllocatorDefault);
        }
        if (!_hidClient) return NAN;
    }

    CFArrayRef services = gHIDCopyServices(_hidClient);
    if (!services) return _cachedTemperature;

    int32_t field = gHIDEventFieldBase ? gHIDEventFieldBase(15) : (15 << 16);
    double hottest = NAN;
    CFIndex count = CFArrayGetCount(services);

    for (CFIndex i = 0; i < count; i++) {
        HUDIOHIDServiceClientRef service =
            (HUDIOHIDServiceClientRef)CFArrayGetValueAtIndex(services, i);
        if (!service) continue;

        HUDIOHIDEventRef event = gHIDServiceCopyEvent(service, 15, 0, 0);
        if (!event) continue;

        double value = gHIDEventGetFloatValue(event, field);
        CFRelease(event);

        if (value > 200.0 && value < 2000.0) value /= 10.0;
        if (value < 4.0 || value > 125.0) continue;

        if (isnan(hottest) || value > hottest) hottest = value;
    }

    CFRelease(services);

    if (!isnan(hottest)) _cachedTemperature = hottest;
    return _cachedTemperature;
}

@end
