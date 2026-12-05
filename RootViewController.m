#import "RootViewController.h"
#import "HIDEngine.h"
#import "TrackpadView.h"

@interface RootViewController ()
@property (nonatomic, strong) UILabel *statusLabel;
@property (nonatomic, strong) UIButton *startButton;
@property (nonatomic, strong) TrackpadView *trackpad;
@property (nonatomic, strong) NSArray<UIButton *> *buttons;
@end

@implementation RootViewController

- (void)viewDidLoad {
	[super viewDidLoad];
	[HIDEngine fileLog:@"viewDidLoad"];
	self.view.backgroundColor = [UIColor systemBackgroundColor];

	self.statusLabel = [[UILabel alloc] init];
	self.statusLabel.numberOfLines = 0;
	self.statusLabel.font = [UIFont systemFontOfSize:12];
	self.statusLabel.text = @"状态：未启动";
	[self.view addSubview:self.statusLabel];

	self.startButton = [self buttonWithTitle:@"启动" action:@selector(startTapped)];
	[self.view addSubview:self.startButton];

	self.trackpad = [[TrackpadView alloc] init];
	[self.view addSubview:self.trackpad];

	NSString *titles[] = { @"←", @"↑", @"↓", @"→", @"空格", @"回车",
		@"hello", @"主屏", @"返回", @"音量+", @"音量-", @"播放",
		@"左键", @"右键" };
	NSMutableArray<UIButton *> *buttons = [NSMutableArray array];
	for (NSUInteger i = 0; i < sizeof(titles) / sizeof(titles[0]); i++) {
		UIButton *b = [self buttonWithTitle:titles[i] action:@selector(buttonTapped:)];
		[buttons addObject:b];
		[self.view addSubview:b];
	}
	self.buttons = buttons;

	__weak typeof(self) weakSelf = self;
	[HIDEngine shared].statusChanged = ^(NSDictionary *info) {
		NSLog(@"HIDPad status: %@", info);
		dispatch_async(dispatch_get_main_queue(), ^{
			[weakSelf applyStatus:info];
		});
	};

	/* auto-start: dedicated tool — begin advertising right after first frame.
	 * Deferred so the UI draws before CoreBluetooth initializes. */
	dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.8 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
		[[HIDEngine shared] start];
	});
}

- (void)viewDidLayoutSubviews {
	[super viewDidLayoutSubviews];
	CGRect b = self.view.bounds;
	CGFloat margin = 12;
	BOOL wide = b.size.width > b.size.height;

	self.statusLabel.frame = CGRectMake(margin, margin + 34, b.size.width - margin * 2 - 70, 46);
	self.startButton.frame = CGRectMake(b.size.width - margin - 62, margin + 2, 62, 30);

	if (wide) {
		/* landscape: trackpad left, buttons right */
		CGFloat trackW = b.size.width * 0.45;
		self.trackpad.frame = CGRectMake(margin, 96, trackW, b.size.height - 96 - margin);
		[self layoutButtonGrid:CGRectMake(trackW + margin + 8, 96,
			b.size.width - trackW - margin * 2 - 8, b.size.height - 96 - margin)];
	} else {
		[self layoutButtonGrid:CGRectMake(margin, 96, b.size.width - margin * 2, 150)];
		self.trackpad.frame = CGRectMake(margin, 256, b.size.width - margin * 2,
			b.size.height - 256 - margin);
	}
}

- (void)layoutButtonGrid:(CGRect)area {
	NSUInteger count = self.buttons.count;
	NSUInteger cols = 6;
	NSUInteger rows = (count + cols - 1) / cols;
	CGFloat pad = 6;
	CGFloat bw = (area.size.width - pad * (cols - 1)) / cols;
	CGFloat bh = (area.size.height - pad * (rows - 1)) / rows;
	if (bh > 44) bh = 44;
	for (NSUInteger i = 0; i < count; i++) {
		NSUInteger r = i / cols, c = i % cols;
		CGFloat y = area.origin.y + r * (bh + pad) + (area.size.height - rows * bh - (rows - 1) * pad) / 2;
		UIButton *btn = self.buttons[i];
		btn.frame = CGRectMake(area.origin.x + c * (bw + pad), y, bw, bh);
	}
}

#pragma mark - Actions

- (void)startTapped {
	[[HIDEngine shared] start];
}

- (void)buttonTapped:(UIButton *)sender {
	NSString *title = [sender titleForState:UIControlStateNormal];
	HIDEngine *engine = [HIDEngine shared];
	if ([title isEqualToString:@"←"]) [engine pressKeycode:0x50];
	else if ([title isEqualToString:@"↑"]) [engine pressKeycode:0x52];
	else if ([title isEqualToString:@"↓"]) [engine pressKeycode:0x51];
	else if ([title isEqualToString:@"→"]) [engine pressKeycode:0x4F];
	else if ([title isEqualToString:@"空格"]) [engine pressKeycode:0x2C];
	else if ([title isEqualToString:@"回车"]) [engine pressKeycode:0x28];
	else if ([title isEqualToString:@"hello"]) [engine typeString:@"hello"];
	else if ([title isEqualToString:@"主屏"]) [engine sendACBits:0x01];
	else if ([title isEqualToString:@"返回"]) [engine sendACBits:0x02];
	else if ([title isEqualToString:@"音量+"]) [engine sendConsumerUsage:0xE9];
	else if ([title isEqualToString:@"音量-"]) [engine sendConsumerUsage:0xEA];
	else if ([title isEqualToString:@"播放"]) [engine sendConsumerUsage:0xCD];
	else if ([title isEqualToString:@"左键"]) [engine tapMouseButton:1];
	else if ([title isEqualToString:@"右键"]) [engine tapMouseButton:2];
}

#pragma mark - Status

- (void)applyStatus:(NSDictionary *)info {
	NSString *state = info[@"state"] ?: @"";
	BOOL advertising = [info[@"advertising"] boolValue];
	NSUInteger hosts = [info[@"hosts"] unsignedIntegerValue];
	NSString *text = [NSString stringWithFormat:@"蓝牙: %@  广播: %@  已连接主机: %@",
		state, advertising ? @"进行中" : @"否", @(hosts)];
	NSString *err = info[@"error"];
	if ([err length] > 0) text = [text stringByAppendingFormat:@"\n⚠ %@", err];
	self.statusLabel.text = text;
}

#pragma mark - Button factory

- (UIButton *)buttonWithTitle:(NSString *)title action:(SEL)action {
	UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
	[b setTitle:title forState:UIControlStateNormal];
	b.titleLabel.font = [UIFont systemFontOfSize:14];
	b.backgroundColor = [UIColor secondarySystemBackgroundColor];
	b.layer.cornerRadius = 8;
	b.layer.borderColor = [UIColor separatorColor].CGColor;
	b.layer.borderWidth = 0.5;
	[b addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];
	return b;
}

@end
