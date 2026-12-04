#import <Foundation/Foundation.h>
#import <CoreBluetooth/CoreBluetooth.h>
#import "HIDEngine.h"

static CBPeripheralManager *probeManager = nil;
static NSMutableArray<CBMutableService *> *probeQueue = nil;
static NSMutableArray<NSString *> *probeNames = nil;

static void addNextProbe(void) {
	if (probeQueue.count == 0) {
		[HIDEngine fileLog:@"probe: queue exhausted"];
		return;
	}
	CBMutableService *svc = probeQueue.firstObject;
	[probeQueue removeObjectAtIndex:0];
	[probeManager addService:svc];
}

static void probeDidAdd(CBPeripheralManager *pm, CBService *service, NSError *error) {
	NSString *verdict = error ? [NSString stringWithFormat:@"REJECTED (%@)", error.localizedDescription] : @"ACCEPTED";
	[HIDEngine fileLog:[NSString stringWithFormat:@"probe [%@] -> %@", probeNames.firstObject, verdict]];
	if (probeNames.count > 0) [probeNames removeObjectAtIndex:0];
	addNextProbe();
}

/*
 * hidtoold — headless HID advertising daemon (no UIApplication).
 * HIDPAD_PROBE=1 switches it into UUID blocklist probing mode.
 */
int main(int argc, char *argv[], char *envp[]) {
	@autoreleasepool {
		FILE *pid = fopen("/tmp/hidpad_daemon.pid", "w");
		if (pid) {
			fprintf(pid, "%d\n", getpid());
			fclose(pid);
		}
		[HIDEngine fileLog:@"hidtoold starting"];

		if (getenv("HIDPAD_PROBE") != NULL) {
			probeQueue = [NSMutableArray array];
			probeNames = [NSMutableArray array];
			probeManager = [[CBPeripheralManager alloc] initWithDelegate:nil queue:nil];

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

			/* wait for poweredOn, then drain the queue */
			dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
				addNextProbe();
			});

			/* drive didAdd via a tiny observer: CB delegate needs an object —
			   reuse a lightweight delegate shim through HIDEngine? simpler: poll
			   the manager state and add serially on timer since we cannot receive
			   callbacks without a delegate object; so use a delegate class below. */
			dispatch_main();
		}

		[HIDEngine fileLog:@"daemon mode: starting HID engine"];
		[[HIDEngine shared] start];
		dispatch_main();
	}
	return 0;
}
