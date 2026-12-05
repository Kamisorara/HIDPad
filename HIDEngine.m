#import "HIDEngine.h"

/* ------------------------------------------------------------------ */
/* UUIDs — full 128-bit canonical forms for GATT, short form on air    */

static NSString * const kHIDServiceUUID      = @"00001812-0000-1000-8000-00805F9B34FB";
static NSString * const kWarmupServiceUUID   = @"0000FFA0-0000-1000-8000-00805F9B34FB";
static NSString * const kHIDInformationUUID  = @"00002A4A-0000-1000-8000-00805F9B34FB";
static NSString * const kReportMapUUID       = @"00002A4B-0000-1000-8000-00805F9B34FB";
static NSString * const kControlPointUUID    = @"00002A4C-0000-1000-8000-00805F9B34FB";
static NSString * const kReportUUID          = @"00002A4D-0000-1000-8000-00805F9B34FB";
static NSString * const kProtocolModeUUID    = @"00002A4E-0000-1000-8000-00805F9B34FB";
static NSString * const kReportReferenceUUID = @"00002908-0000-1000-8000-00805F9B34FB";

#define RID_MOUSE    1
#define RID_AC       2
#define RID_CONSUMER 3
#define RID_KEYBOARD 4
#define RID_TYPE_INPUT  1
#define RID_TYPE_OUTPUT 2

/* ------------------------------------------------------------------ */
/* Report map — mouse(ID1) + AC home/back(ID2) + consumer(ID3) +       */
/* keyboard(ID4, with LED output). Proven layout, see README credits.  */

static const uint8_t kReportMap[] = {
    /* Mouse (Report ID 1) */
    0x05, 0x01,             /* Usage Page (Generic Desktop)      */
    0x09, 0x02,             /* Usage (Mouse)                     */
    0xA1, 0x01,             /* Collection (Application)          */
    0x85, 0x01,             /*   Report ID (1)                   */
    0x09, 0x01,             /*   Usage (Pointer)                 */
    0xA1, 0x00,             /*   Collection (Physical)           */
    0x05, 0x09,             /*     Usage Page (Buttons)          */
    0x19, 0x01, 0x29, 0x03, /*     Usage Min 1, Max 3            */
    0x15, 0x00, 0x25, 0x01, /*     Logical 0..1                  */
    0x95, 0x03, 0x75, 0x01, /*     Count 3, Size 1               */
    0x81, 0x02,             /*     Input (Data,Var,Abs) buttons  */
    0x95, 0x01, 0x75, 0x05, /*     Count 1, Size 5               */
    0x81, 0x01,             /*     Input (Const) padding         */
    0x05, 0x01,             /*     Usage Page (Generic Desktop)  */
    0x09, 0x30, 0x09, 0x31, 0x09, 0x38, /* X, Y, Wheel           */
    0x15, 0x81, 0x25, 0x7F, /*     Logical -127..127             */
    0x75, 0x08, 0x95, 0x03, /*     Size 8, Count 3               */
    0x81, 0x06,             /*     Input (Data,Var,Rel)          */
    0xC0,                   /*   End Collection                  */
    0xC0,                   /* End Collection                    */

    /* AC Home + Back (Report ID 2) */
    0x05, 0x0C,             /* Usage Page (Consumer)             */
    0x09, 0x01,             /* Usage (Consumer Control)          */
    0xA1, 0x01,             /* Collection (Application)          */
    0x85, 0x02,             /*   Report ID (2)                   */
    0x15, 0x00, 0x25, 0x01, /*   Logical 0..1                    */
    0x75, 0x01, 0x95, 0x02, /*   Size 1, Count 2                 */
    0x0A, 0x23, 0x02,       /*   AC Home                         */
    0x0A, 0x24, 0x02,       /*   AC Back                         */
    0x81, 0x02,             /*   Input (Data,Var,Abs)            */
    0x75, 0x06, 0x95, 0x01, /*   Size 6, Count 1                 */
    0x81, 0x01,             /*   Input (Const) padding           */
    0xC0,                   /* End Collection                    */

    /* Consumer usage array (Report ID 3) */
    0x05, 0x0C,             /* Usage Page (Consumer)             */
    0x09, 0x01,             /* Usage (Consumer Control)          */
    0xA1, 0x01,             /* Collection (Application)          */
    0x85, 0x03,             /*   Report ID (3)                   */
    0x15, 0x00,             /*   Logical Min 0                   */
    0x26, 0xFF, 0x03,       /*   Logical Max 0x3FF               */
    0x19, 0x00,             /*   Usage Min 0                     */
    0x2A, 0xFF, 0x03,       /*   Usage Max 0x3FF                 */
    0x75, 0x10, 0x95, 0x01, /*   Size 16, Count 1                */
    0x81, 0x00,             /*   Input (Data, Array)             */
    0xC0,                   /* End Collection                    */

    /* Keyboard (Report ID 4) */
    0x05, 0x01,             /* Usage Page (Generic Desktop)      */
    0x09, 0x06,             /* Usage (Keyboard)                  */
    0xA1, 0x01,             /* Collection (Application)          */
    0x85, 0x04,             /*   Report ID (4)                   */
    0x05, 0x07,             /*   Usage Page (Key Codes)          */
    0x19, 0xE0, 0x29, 0xE7, /*   Modifiers                       */
    0x15, 0x00, 0x25, 0x01, /*   Logical 0..1                    */
    0x75, 0x01, 0x95, 0x08, /*   Size 1, Count 8                 */
    0x81, 0x02,             /*   Input (Data,Var,Abs) modifiers  */
    0x95, 0x01, 0x75, 0x08, /*   Size 8, Count 1                 */
    0x81, 0x01,             /*   Input (Const) reserved byte     */
    0x95, 0x05, 0x75, 0x01, /*   LEDs: Size 1, Count 5           */
    0x05, 0x08,             /*   Usage Page (LEDs)               */
    0x19, 0x01, 0x29, 0x05, /*   Num/Caps/Scroll/Compose/Kana    */
    0x91, 0x02,             /*   Output (Data,Var,Abs)           */
    0x95, 0x01, 0x75, 0x03, /*   LED padding                     */
    0x91, 0x01,             /*   Output (Const)                  */
    0x95, 0x06, 0x75, 0x08, /*   Key array: Size 8, Count 6      */
    0x15, 0x00, 0x25, 0xA4, /*   Logical 0..0xA4                 */
    0x05, 0x07,             /*   Usage Page (Key Codes)          */
    0x19, 0x00, 0x29, 0xA4, /*   Usage 0..0xA4                   */
    0x81, 0x00,             /*   Input (Data, Array)             */
    0xC0                    /* End Collection                    */
};
static const size_t kReportMapLen = sizeof(kReportMap);

/* bcdHID 1.11, country 0, flags: normally connectable */
static const uint8_t kHIDInformation[4] = { 0x11, 0x01, 0x00, 0x02 };

static NSString * const kAdvertisedName = @"HIDPad";

/* ------------------------------------------------------------------ */

@interface HIDEngine () <CBPeripheralManagerDelegate>
@property (nonatomic, strong) CBPeripheralManager *manager;
@property (nonatomic, strong) CBMutableService *warmupService;
@property (nonatomic, strong) CBMutableService *hidService;
@property (nonatomic, strong) CBMutableCharacteristic *protocolModeChar;
@property (nonatomic, strong) CBMutableCharacteristic *hidInfoChar;
@property (nonatomic, strong) CBMutableCharacteristic *reportMapChar;
@property (nonatomic, strong) CBMutableCharacteristic *controlPointChar;
@property (nonatomic, strong) NSMutableDictionary<NSNumber *, CBMutableCharacteristic *> *inputChars;
@property (nonatomic, strong) NSMutableDictionary<NSNumber *, CBMutableCharacteristic *> *outputChars;
@property (nonatomic, strong) NSMutableDictionary<NSUUID *, CBCentral *> *centrals;
@property (nonatomic, strong) NSMutableDictionary<NSUUID *, NSMutableSet<CBUUID *> *> *subscriptions;
@property (nonatomic, strong) NSMutableDictionary<NSNumber *, NSData *> *cachedReports;
@property (nonatomic, assign) BOOL readyToSend;
@property (nonatomic, strong) NSArray *pendingUpdate; /* @[NSData, CBMutableCharacteristic] */
@property (nonatomic, assign) BOOL advertising;
@property (nonatomic, copy) NSString *lastError;
@property (nonatomic, strong) dispatch_queue_t cbQueue; /* all CB work happens here */
/* iOS version difference: on iOS 13 the HID service must be added with the
 * SHORT form "1812" (the system check rejects the long form); on iOS 14+ it
 * is the other way round. We try long first, then fall back to short. */
@property (nonatomic, assign) BOOL useShortHIDServiceUUID;
@end

@implementation HIDEngine

+ (instancetype)shared {
	static HIDEngine *instance;
	static dispatch_once_t once;
	dispatch_once(&once, ^{ instance = [[HIDEngine alloc] init]; });
	return instance;
}

+ (void)fileLog:(NSString *)msg {
	static FILE *fp;
	static dispatch_once_t once;
	dispatch_once(&once, ^{ fp = fopen("/tmp/hidpad_status.log", "a"); });
	if (fp != NULL) {
		time_t t = time(NULL);
		struct tm tmv;
		localtime_r(&t, &tmv);
		fprintf(fp, "[%02d:%02d:%02d] %s\n", tmv.tm_hour, tmv.tm_min, tmv.tm_sec, msg.UTF8String ? msg.UTF8String : "");
		fflush(fp);
	}
}

- (instancetype)init {
	if ((self = [super init])) {
		_inputChars = [NSMutableDictionary dictionary];
		_outputChars = [NSMutableDictionary dictionary];
		_centrals = [NSMutableDictionary dictionary];
		_subscriptions = [NSMutableDictionary dictionary];
		_cachedReports = [NSMutableDictionary dictionary];
		_readyToSend = YES;
		_cbQueue = dispatch_queue_create("com.kamisorara.hidpad.cb", DISPATCH_QUEUE_SERIAL);
	}
	return self;
}

#pragma mark - Lifecycle

- (void)start {
	[HIDEngine fileLog:@"start called"];
	if (self.manager != nil) {
		[self pushStatus];
		return;
	}
	self.lastError = nil;
	/* Run the manager on a dedicated background queue so a pending Bluetooth
	 * permission prompt can never block the UI main thread (iOS 13 mobile apps
	 * would otherwise deadlock at init -> black screen). */
	dispatch_async(self.cbQueue, ^{
		HIDEngine *engine = self;
		if (engine == nil || engine.manager != nil) return;
		engine.manager = [[CBPeripheralManager alloc] initWithDelegate:engine queue:engine.cbQueue
			options:@{ CBPeripheralManagerOptionShowPowerAlertKey: @YES }];
	});
}

- (void)installServices {
	/* A throwaway secondary service goes first — the very first add() is
	 * the flakiest one, better to land an exception on a dummy service. */
	self.warmupService = [[CBMutableService alloc] initWithType:[CBUUID UUIDWithString:kWarmupServiceUUID] primary:NO];
	self.warmupService.characteristics = @[];
	[self.manager addService:self.warmupService];
}

- (CBMutableService *)buildHIDService {
	NSString *svcUUID = self.useShortHIDServiceUUID ? @"1812" : kHIDServiceUUID;
	CBMutableService *service = [[CBMutableService alloc] initWithType:[CBUUID UUIDWithString:svcUUID] primary:YES];

	self.controlPointChar = [[CBMutableCharacteristic alloc] initWithType:[CBUUID UUIDWithString:kControlPointUUID]
		properties:CBCharacteristicPropertyRead
		value:nil
		permissions:CBAttributePermissionsReadEncryptionRequired];

	self.protocolModeChar = [[CBMutableCharacteristic alloc] initWithType:[CBUUID UUIDWithString:kProtocolModeUUID]
		properties:CBCharacteristicPropertyRead | CBCharacteristicPropertyWriteWithoutResponse
		value:nil
		permissions:CBAttributePermissionsReadEncryptionRequired | CBAttributePermissionsWriteEncryptionRequired];

	self.hidInfoChar = [[CBMutableCharacteristic alloc] initWithType:[CBUUID UUIDWithString:kHIDInformationUUID]
		properties:CBCharacteristicPropertyRead
		value:[NSData dataWithBytes:kHIDInformation length:sizeof(kHIDInformation)]
		permissions:CBAttributePermissionsReadEncryptionRequired];

	self.reportMapChar = [[CBMutableCharacteristic alloc] initWithType:[CBUUID UUIDWithString:kReportMapUUID]
		properties:CBCharacteristicPropertyRead
		value:[NSData dataWithBytes:kReportMap length:kReportMapLen]
		permissions:CBAttributePermissionsReadEncryptionRequired];

	NSMutableArray<CBMutableCharacteristic *> *reportChars = [NSMutableArray array];
	/* GATT order: inputs 1..4, then the keyboard LED output */
	uint8_t inputs[4] = { RID_MOUSE, RID_AC, RID_CONSUMER, RID_KEYBOARD };
	for (NSUInteger i = 0; i < sizeof(inputs); i++) {
		CBMutableCharacteristic *c = [self makeReportChar:inputs[i] type:RID_TYPE_INPUT];
		self.inputChars[@(inputs[i])] = c;
		[reportChars addObject:c];
	}
	CBMutableCharacteristic *ledOut = [self makeReportChar:RID_KEYBOARD type:RID_TYPE_OUTPUT];
	self.outputChars[@(RID_KEYBOARD)] = ledOut;
	[reportChars addObject:ledOut];

	NSMutableArray *all = [NSMutableArray arrayWithArray:@[ self.controlPointChar, self.protocolModeChar,
		self.hidInfoChar, self.reportMapChar ]];
	[all addObjectsFromArray:reportChars];
	service.characteristics = all;
	return service;
}

- (CBMutableCharacteristic *)makeReportChar:(uint8_t)rid type:(uint8_t)type {
	CBCharacteristicProperties props;
	CBAttributePermissions perms;
	if (type == RID_TYPE_INPUT) {
		props = CBCharacteristicPropertyRead | CBCharacteristicPropertyNotify | CBCharacteristicPropertyNotifyEncryptionRequired;
		perms = CBAttributePermissionsReadEncryptionRequired;
	} else {
		props = CBCharacteristicPropertyRead | CBCharacteristicPropertyWrite | CBCharacteristicPropertyWriteWithoutResponse;
		perms = CBAttributePermissionsReadEncryptionRequired | CBAttributePermissionsWriteEncryptionRequired;
	}
	CBMutableCharacteristic *c = [[CBMutableCharacteristic alloc] initWithType:[CBUUID UUIDWithString:kReportUUID]
		properties:props value:nil permissions:perms];
	/* Report Reference: 2 bytes = [report id, report type]. Officially only
	 * 0x2901/0x2904 are documented, 0x2908 works in practice. */
	CBMutableDescriptor *ref = [[CBMutableDescriptor alloc] initWithType:[CBUUID UUIDWithString:kReportReferenceUUID]
		value:[NSData dataWithBytes:(uint8_t[]){ rid, type } length:2]];
	c.descriptors = @[ ref ];
	return c;
}

- (void)startAdvertisingNow {
	if (self.manager == nil || self.advertising) return;
	[self.manager startAdvertising:@{
		CBAdvertisementDataLocalNameKey: kAdvertisedName,
		/* short form here: 128-bit would blow the 31-byte legacy packet */
		CBAdvertisementDataServiceUUIDsKey: @[ [CBUUID UUIDWithString:@"1812"] ]
	}];
}

#pragma mark - Input API

- (void)sendMouseButtons:(uint8_t)buttons dx:(int8_t)dx dy:(int8_t)dy wheel:(int8_t)wheel {
	uint8_t rep[4] = { buttons, (uint8_t)dx, (uint8_t)dy, (uint8_t)wheel };
	[self sendInputReportID:RID_MOUSE bytes:rep length:4];
}

- (void)tapMouseButton:(uint8_t)button {
	__weak typeof(self) weakSelf = self;
	[self sendMouseButtons:button dx:0 dy:0 wheel:0];
	dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.04 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
		[weakSelf sendMouseButtons:0 dx:0 dy:0 wheel:0];
	});
}

- (void)sendACBits:(uint8_t)bits {
	[self sendInputReportID:RID_AC bytes:&bits length:1];
	__weak typeof(self) weakSelf = self;
	dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.08 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
		uint8_t zero = 0;
		[weakSelf sendInputReportID:RID_AC bytes:&zero length:1];
	});
}

- (void)sendConsumerUsage:(uint16_t)usage {
	uint8_t rep[2] = { (uint8_t)(usage & 0xFF), (uint8_t)(usage >> 8) };
	[self sendInputReportID:RID_CONSUMER bytes:rep length:2];
	__weak typeof(self) weakSelf = self;
	dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.09 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
		uint8_t zero[2] = { 0, 0 };
		[weakSelf sendInputReportID:RID_CONSUMER bytes:zero length:2];
	});
}

- (void)pressKeycode:(uint8_t)keycode {
	uint8_t rep[8] = { 0 };
	rep[2] = keycode;
	[self sendInputReportID:RID_KEYBOARD bytes:rep length:8];
	__weak typeof(self) weakSelf = self;
	dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.03 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
		uint8_t zero[8] = { 0 };
		[weakSelf sendInputReportID:RID_KEYBOARD bytes:zero length:8];
	});
}

- (void)typeString:(NSString *)string {
	[self typeNextInString:string index:0];
}

- (void)typeNextInString:(NSString *)string index:(NSUInteger)idx {
	if (idx >= string.length) return;
	uint8_t kc = [HIDEngine keycodeForCharacter:[string characterAtIndex:idx]];
	if (kc != 0) [self pressKeycode:kc];
	__weak typeof(self) weakSelf = self;
	dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.09 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
		[weakSelf typeNextInString:string index:idx + 1];
	});
}

+ (uint8_t)keycodeForCharacter:(unichar)c {
	if (c >= 'a' && c <= 'z') return (uint8_t)(0x04 + (c - 'a'));
	if (c >= 'A' && c <= 'Z') return (uint8_t)(0x04 + (c - 'A')); /* shift ignored in PoC */
	if (c >= '1' && c <= '9') return (uint8_t)(0x1E + (c - '1'));
	if (c == '0') return 0x27;
	if (c == ' ') return 0x2C;
	if (c == '\n' || c == '\r') return 0x28;
	return 0;
}

- (void)sendInputReportID:(uint8_t)rid bytes:(const uint8_t *)bytes length:(NSUInteger)length {
	NSData *data = [NSData dataWithBytes:bytes length:length];
	dispatch_async(self.cbQueue, ^{
		if (self.manager == nil || self.manager.state != CBManagerStatePoweredOn) return;
		self.cachedReports[@(rid)] = data;
		CBMutableCharacteristic *ch = self.inputChars[@(rid)];
		if (ch == nil) return;
		[self notifyValue:data forChar:ch];
	});
}

#pragma mark - Notification plumbing

- (NSArray<CBCentral *> *)recipientsForChar:(CBMutableCharacteristic *)charOfInterest {
	NSMutableArray<CBCentral *> *recips = [NSMutableArray array];
	for (NSUUID *uuid in self.subscriptions) {
		NSMutableSet<CBUUID *> *chars = self.subscriptions[uuid];
		if ([chars containsObject:charOfInterest.UUID]) {
			CBCentral *central = self.centrals[uuid];
			if (central != nil) [recips addObject:central];
		}
	}
	return recips;
}

- (void)notifyValue:(NSData *)value forChar:(CBMutableCharacteristic *)ch {
	NSArray<CBCentral *> *recips = [self recipientsForChar:ch];
	if (recips.count == 0) return;
	if (!self.readyToSend) {
		self.pendingUpdate = @[ value, ch ];
		return;
	}
	BOOL ok = [self.manager updateValue:value forCharacteristic:ch onSubscribedCentrals:recips];
	if (!ok) {
		self.readyToSend = NO;
		self.pendingUpdate = @[ value, ch ];
	}
}

#pragma mark - CBPeripheralManagerDelegate

- (void)peripheralManagerDidUpdateState:(CBPeripheralManager *)peripheral {
	[HIDEngine fileLog:[NSString stringWithFormat:@"CB state -> %ld", (long)peripheral.state]];
	if (peripheral.state == CBManagerStatePoweredOn) {
		[self installServices];
	} else {
		self.advertising = NO;
		if (peripheral.state == CBManagerStatePoweredOff || peripheral.state == CBManagerStateUnsupported) {
			self.lastError = [NSString stringWithFormat:@"蓝牙状态异常: %ld", (long)peripheral.state];
		}
	}
	[self pushStatus];
}

- (void)peripheralManager:(CBPeripheralManager *)peripheral didAddService:(CBService *)service error:(NSError *)error {
	NSString *uuidString = service.UUID.UUIDString;
	if ([uuidString isEqualToString:kWarmupServiceUUID]) {
		if (error != nil) {
			[HIDEngine fileLog:[NSString stringWithFormat:@"warmup add failed: %@", error.localizedDescription]];
			self.lastError = error.localizedDescription;
			[self pushStatus];
			return;
		}
		[HIDEngine fileLog:@"warmup service added"];
		self.hidService = [self buildHIDService];
		[self.manager addService:self.hidService];
		return;
	}
	BOOL isHID = [uuidString isEqualToString:kHIDServiceUUID] || [uuidString isEqualToString:@"1812"];
	if (isHID) {
		if (error != nil && error.code == 8 /* uuidNotAllowed */ && !self.useShortHIDServiceUUID) {
			[HIDEngine fileLog:@"HID add rejected (long form), retrying with short form"];
			self.useShortHIDServiceUUID = YES;
			self.hidService = [self buildHIDService];
			[self.manager addService:self.hidService];
			return;
		}
		if (error != nil) {
			[HIDEngine fileLog:[NSString stringWithFormat:@"HID add failed again: %@", error.localizedDescription]];
			self.lastError = [NSString stringWithFormat:@"发布 HID 服务失败: %@", error.localizedDescription];
			[self pushStatus];
			return;
		}
		[HIDEngine fileLog:[NSString stringWithFormat:@"HID service added (uuid=%@), advertising", uuidString]];
		[self startAdvertisingNow];
		[self pushStatus];
	}
}

- (void)peripheralManagerDidStartAdvertising:(CBPeripheralManager *)peripheral error:(NSError *)error {
	if (error != nil) {
		self.advertising = NO;
		self.lastError = [NSString stringWithFormat:@"广播失败: %@", error.localizedDescription];
		NSLog(@"HIDEngine startAdvertising error: %@", error);
	} else {
		self.advertising = YES;
		[HIDEngine fileLog:@"advertising started"];
	}
	[self pushStatus];
}

- (void)peripheralManager:(CBPeripheralManager *)peripheral central:(CBCentral *)central
 didSubscribeToCharacteristic:(CBCharacteristic *)characteristic {
	self.centrals[central.identifier] = central;
	NSMutableSet<CBUUID *> *set = self.subscriptions[central.identifier];
	if (set == nil) {
		set = [NSMutableSet set];
		self.subscriptions[central.identifier] = set;
	}
	[set addObject:characteristic.UUID];
	NSLog(@"HIDEngine subscribe %@ -> %@", central.identifier, characteristic.UUID);

	/* Answer a fresh subscription immediately with the cached baseline,
	 * otherwise some hosts stall waiting for the first input report. */
	NSNumber *rid = [self reportIDForCharacteristic:(CBMutableCharacteristic *)characteristic];
	if (rid != nil) {
		NSData *cached = self.cachedReports[rid];
		CBMutableCharacteristic *mc = self.inputChars[rid];
		if (cached != nil && mc != nil) [self notifyValue:cached forChar:mc];
	}
	[self pushStatus];
}

- (void)peripheralManager:(CBPeripheralManager *)peripheral central:(CBCentral *)central
didUnsubscribeFromCharacteristic:(CBCharacteristic *)characteristic {
	NSMutableSet<CBUUID *> *set = self.subscriptions[central.identifier];
	if (set != nil) {
		[set removeObject:characteristic.UUID];
		if (set.count == 0) {
			[self.subscriptions removeObjectForKey:central.identifier];
			[self.centrals removeObjectForKey:central.identifier];
		}
	}
	NSLog(@"HIDEngine unsubscribe %@ <- %@", central.identifier, characteristic.UUID);
	[self pushStatus];
}

- (void)peripheralManagerIsReadyToUpdateSubscribers:(CBPeripheralManager *)peripheral {
	self.readyToSend = YES;
	if (self.pendingUpdate != nil) {
		NSData *value = self.pendingUpdate[0];
		CBMutableCharacteristic *ch = self.pendingUpdate[1];
		self.pendingUpdate = nil;
		[self notifyValue:value forChar:ch];
	}
}

- (void)peripheralManager:(CBPeripheralManager *)peripheral didReceiveReadRequest:(CBATTRequest *)request {
	NSData *value = [self readValueForRequest:request];
	if (value == nil) {
		[peripheral respondToRequest:request withResult:CBATTErrorInvalidAttributeValueLength];
		return;
	}
	if (request.offset > value.length) {
		[peripheral respondToRequest:request withResult:CBATTErrorInvalidOffset];
		return;
	}
	request.value = [value subdataWithRange:NSMakeRange(request.offset, value.length - request.offset)];
	[peripheral respondToRequest:request withResult:CBATTErrorSuccess];
}

- (NSData *)readValueForRequest:(CBATTRequest *)request {
	CBUUID *uuid = request.characteristic.UUID;
	if ([uuid.UUIDString isEqualToString:kReportUUID]) {
		NSNumber *rid = [self reportIDForCharacteristic:(CBMutableCharacteristic *)request.characteristic];
		NSData *cached = self.cachedReports[rid];
		return cached ?: [NSData data];
	}
	if ([uuid.UUIDString isEqualToString:kProtocolModeUUID]) {
		return [NSData dataWithBytes:(uint8_t[]){ 0x01 } length:1]; /* report protocol */
	}
	/* static-value characteristics (HID Info, Report Map) are answered by
	 * CoreBluetooth itself; anything else gets an empty success */
	return [NSData data];
}

- (void)peripheralManager:(CBPeripheralManager *)peripheral didReceiveWriteRequests:(NSArray<CBATTRequest *> *)requests {
	for (CBATTRequest *request in requests) {
		/* LED output reports are accepted and ignored (PoC) */
		NSLog(@"HIDEngine write %@ len=%lu", request.characteristic.UUID, (unsigned long)request.value.length);
	}
	if (requests.count > 0) {
		[peripheral respondToRequest:requests[0] withResult:CBATTErrorSuccess];
	}
}

#pragma mark - Helpers

- (NSNumber *)reportIDForCharacteristic:(CBMutableCharacteristic *)ch {
	for (CBMutableDescriptor *d in ch.descriptors) {
		if ([d.UUID.UUIDString isEqualToString:kReportReferenceUUID] && [d.value isKindOfClass:[NSData class]]) {
			NSData *v = (NSData *)d.value;
			if (v.length >= 2) return @(((const uint8_t *)v.bytes)[0]);
		}
	}
	return nil;
}

- (void)pushStatus {
	[HIDEngine fileLog:[NSString stringWithFormat:@"pushStatus adv=%d hosts=%lu manager=%ld", (int)self.advertising,
		(unsigned long)self.subscriptions.count, (long)self.manager.state]];
	NSString *state;
	switch (self.manager.state) {
		case CBManagerStateUnknown: state = @"未知"; break;
		case CBManagerStateResetting: state = @"重置中"; break;
		case CBManagerStateUnsupported: state = @"不支持"; break;
		case CBManagerStateUnauthorized: state = @"未授权"; break;
		case CBManagerStatePoweredOff: state = @"蓝牙已关闭"; break;
		case CBManagerStatePoweredOn: state = @"蓝牙正常"; break;
		default: state = @"其他"; break;
	}
	NSMutableSet<NSUUID *> *hosts = [NSMutableSet set];
	[hosts unionSet:[NSSet setWithArray:self.centrals.allKeys]];
	/* a host counts as connected only while still subscribed */
	[hosts intersectSet:[NSSet setWithArray:self.subscriptions.allKeys]];
	NSMutableDictionary *info = [@{
		@"state": state ?: @"",
		@"advertising": @(self.advertising),
		@"hosts": @(hosts.count)
	} mutableCopy];
	if (self.lastError != nil) info[@"error"] = self.lastError;
	if (self.statusChanged != nil) self.statusChanged(info);
}

@end
