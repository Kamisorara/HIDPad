#import <Foundation/Foundation.h>
#import <CoreBluetooth/CoreBluetooth.h>
#import "HIDEngine.h"

@class ProbeDelegate;

static CBPeripheralManager *probeManager = nil;
static NSMutableArray<CBMutableService *> *probeQueue = nil;
static NSMutableArray<NSString *> *probeNames = nil;
/* CBPeripheralManager holds its delegate weakly — keep it alive here */
static ProbeDelegate *probeDelegate = nil;

static void addNextProbe(void) {
	if (probeQueue.count == 0) {
		[HIDEngine fileLog:@"probe: queue exhausted, all services tested"];
		return;
	}
	CBMutableService *svc = probeQueue.firstObject;
	NSString *name = probeNames.firstObject;
	[HIDEngine fileLog:[NSString stringWithFormat:@"probe: adding [%@]", name]];
	@try {
		[probeManager addService:svc];
	} @catch (NSException *e) {
		[HIDEngine fileLog:[NSString stringWithFormat:@"probe [%@] -> THREW (%@)", name, e.reason]];
		if (probeQueue.count > 0) [probeQueue removeObjectAtIndex:0];
		if (probeNames.count > 0) [probeNames removeObjectAtIndex:0];
		addNextProbe();
	}
}

@interface ProbeDelegate : NSObject <CBPeripheralManagerDelegate>
@end

@implementation ProbeDelegate
- (void)peripheralManagerDidUpdateState:(CBPeripheralManager *)peripheral {
	[HIDEngine fileLog:[NSString stringWithFormat:@"probe: CB state -> %ld", (long)peripheral.state]];
	if (peripheral.state == CBManagerStatePoweredOn) {
		addNextProbe();
	}
}

- (void)peripheralManager:(CBPeripheralManager *)peripheral didAddService:(CBService *)service error:(NSError *)error {
	NSString *verdict = error
		? [NSString stringWithFormat:@"REJECTED (code=%ld %@)", (long)error.code, error.localizedDescription]
		: @"ACCEPTED";
	NSString *name = probeNames.firstObject ?: @"?";
	NSString *uuid = service.UUID.UUIDString;
	[HIDEngine fileLog:[NSString stringWithFormat:@"probe [%@] uuid=%@ -> %@", name, uuid, verdict]];
	if (probeNames.count > 0) [probeNames removeObjectAtIndex:0];
	if (probeQueue.count > 0) [probeQueue removeObjectAtIndex:0];
	addNextProbe();
}
@end

/*
 * hidtoold — headless HID advertising daemon (no UIApplication).
 * HIDPAD_PROBE=1 (or argv "probe") switches it into UUID blocklist probing mode.
 */
int main(int argc, char *argv[], char *envp[]) {
	@autoreleasepool {
		FILE *pid = fopen("/tmp/hidpad_daemon.pid", "w");
		if (pid) {
			fprintf(pid, "%d\n", getpid());
			fclose(pid);
		}
		[HIDEngine fileLog:@"hidtoold starting"];

		BOOL probe = (getenv("HIDPAD_PROBE") != NULL) || (argc > 1 && strcmp(argv[1], "probe") == 0);
		if (probe) {
			probeQueue = [NSMutableArray array];
			probeNames = [NSMutableArray array];
			probeDelegate = [[ProbeDelegate alloc] init];
			probeManager = [[CBPeripheralManager alloc] initWithDelegate:probeDelegate
				queue:nil
				options:@{ CBPeripheralManagerOptionShowPowerAlertKey: @NO }];

			NSString *shortServices[] = { @"FFA1", @"180D", @"180F", @"180A", @"1812", @"1801", @"1805" };
			NSString *longServices[] = { @"0000FFA2-0000-1000-8000-00805F9B34FB",
				@"00001812-0000-1000-8000-00805F9B34FB" };
			for (NSUInteger i = 0; i < sizeof(shortServices) / sizeof(shortServices[0]); i++) {
				CBMutableService *s = [[CBMutableService alloc] initWithType:[CBUUID UUIDWithString:shortServices[i]] primary:YES];
				CBMutableCharacteristic *c = [[CBMutableCharacteristic alloc] initWithType:[CBUUID UUIDWithString:@"FFB1"]
					properties:CBCharacteristicPropertyRead value:[NSData data] permissions:CBAttributePermissionsReadable];
				s.characteristics = @[ c ];
				[probeQueue addObject:s];
				[probeNames addObject:[NSString stringWithFormat:@"%@(short)", shortServices[i]]];
			}
			for (NSUInteger i = 0; i < sizeof(longServices) / sizeof(longServices[0]); i++) {
				CBMutableService *s = [[CBMutableService alloc] initWithType:[CBUUID UUIDWithString:longServices[i]] primary:YES];
				CBMutableCharacteristic *c = [[CBMutableCharacteristic alloc] initWithType:[CBUUID UUIDWithString:@"FFB2"]
					properties:CBCharacteristicPropertyRead value:[NSData data] permissions:CBAttributePermissionsReadable];
				s.characteristics = @[ c ];
				[probeQueue addObject:s];
				[probeNames addObject:[NSString stringWithFormat:@"%@(long)", longServices[i]]];
			}

			[HIDEngine fileLog:@"probe mode armed, waiting for CB poweredOn"];
			dispatch_main();
		}

		[HIDEngine fileLog:@"daemon mode: starting HID engine"];
		[[HIDEngine shared] start];
		/* test mode: the moment a host subscribes, fire an input demo so the
		 * end-to-end path can be verified without touching the phone UI */
		if (argc > 1 && strcmp(argv[1], "test") == 0) {
			HIDEngine *engine = [HIDEngine shared];
			__block BOOL fired = NO;
			__weak HIDEngine *weakEngine = engine;
			engine.statusChanged = ^(NSDictionary *info) {
				[HIDEngine fileLog:[NSString stringWithFormat:@"status: %@", info]];
				HIDEngine *strongEngine = weakEngine;
				if (strongEngine == nil) return;
				if (!fired && [info[@"hosts"] integerValue] >= 1) {
					fired = YES;
					dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(3 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
						[HIDEngine fileLog:@"TEST: sending input demo (mouse move + hello + volume up)"];
						for (int i = 0; i < 25; i++) {
							[strongEngine sendMouseButtons:0 dx:(i % 2 ? 12 : 8) dy:(i < 13 ? -6 : 6) wheel:0];
							[NSThread sleepForTimeInterval:0.03];
						}
						[strongEngine tapMouseButton:1];
						[strongEngine typeString:@"hello"];
						[strongEngine sendConsumerUsage:0xE9]; /* volume up */
						[HIDEngine fileLog:@"TEST: demo finished"];
					});
				}
			};
		}
		dispatch_main();
	}
	return 0;
}
