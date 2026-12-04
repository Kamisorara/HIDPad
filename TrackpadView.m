#import "TrackpadView.h"
#import <math.h>

#define HIDEngineShared [HIDEngine shared]

static const CGFloat kSensitivity     = 1.7;
static const CGFloat kWheelSensitivity = 0.55;
static const NSTimeInterval kTapMaxDuration = 0.30;
static const CGFloat kTapMaxDistance  = 12.0;

static NSValue *KeyForTouch(UITouch *touch) {
	return [NSValue valueWithPointer:(__bridge const void *)(touch)];
}

static CGFloat Distance(CGPoint a, CGPoint b) {
	CGFloat dx = a.x - b.x, dy = a.y - b.y;
	return sqrtf((float)(dx * dx + dy * dy));
}

static int8_t ClampInt8(CGFloat v) {
	int i = (int)lround((double)v);
	if (i > 127) i = 127;
	if (i < -127) i = -127;
	return (int8_t)i;
}

@interface TrackpadView ()
@property (nonatomic, strong) NSMutableDictionary<NSValue *, NSValue *> *startPoints;
@property (nonatomic, strong) NSMutableDictionary<NSValue *, NSValue *> *lastPoints;
@property (nonatomic, strong) NSMutableDictionary<NSValue *, NSDate *> *startTimes;
@property (nonatomic, strong) UILabel *hintLabel;
@property (nonatomic, assign) NSUInteger maxTouchesInGesture;
@property (nonatomic, strong) NSDate *gestureStart;
@property (nonatomic, assign) BOOL gestureConsumed;
@property (nonatomic, assign) CGFloat gestureTravel;
@property (nonatomic, assign) double wheelAccum;
@end

@implementation TrackpadView

- (instancetype)initWithFrame:(CGRect)frame {
	if ((self = [super initWithFrame:frame])) {
		self.backgroundColor = [UIColor colorWithWhite:0.94 alpha:1.0];
		self.layer.cornerRadius = 12;
		self.layer.borderColor = [UIColor colorWithWhite:0.75 alpha:1].CGColor;
		self.layer.borderWidth = 1;
		self.multipleTouchEnabled = YES;

		_startPoints = [NSMutableDictionary dictionary];
		_lastPoints = [NSMutableDictionary dictionary];
		_startTimes = [NSMutableDictionary dictionary];

		_hintLabel = [[UILabel alloc] init];
		_hintLabel.text = @"单指滑动 = 移动\n轻点 = 左键\n双指点按 = 右键\n双指上下 = 滚动";
		_hintLabel.numberOfLines = 0;
		_hintLabel.textAlignment = NSTextAlignmentCenter;
		_hintLabel.textColor = [UIColor colorWithWhite:0.55 alpha:1];
		_hintLabel.font = [UIFont systemFontOfSize:13];
		_hintLabel.userInteractionEnabled = NO;
		[self addSubview:_hintLabel];
	}
	return self;
}

- (void)layoutSubviews {
	[super layoutSubviews];
	CGFloat w = 180, h = 110;
	self.hintLabel.frame = CGRectMake((self.bounds.size.width - w) / 2, (self.bounds.size.height - h) / 2, w, h);
}

- (void)beginGestureIfNeededWithEvent:(UIEvent *)event {
	if (self.gestureStart == nil) {
		self.gestureStart = [NSDate date];
		self.maxTouchesInGesture = event.allTouches.count;
		self.gestureTravel = 0;
		self.gestureConsumed = NO;
		self.wheelAccum = 0;
	}
	if (event.allTouches.count > self.maxTouchesInGesture) {
		self.maxTouchesInGesture = event.allTouches.count;
	}
}

- (void)touchesBegan:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
	[self beginGestureIfNeededWithEvent:event];
	for (UITouch *touch in touches) {
		NSValue *key = KeyForTouch(touch);
		CGPoint p = [touch locationInView:self];
		self.startPoints[key] = [NSValue valueWithCGPoint:p];
		self.lastPoints[key] = [NSValue valueWithCGPoint:p];
		self.startTimes[key] = [NSDate date];
	}
}

- (void)touchesMoved:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
	NSUInteger active = event.allTouches.count;
	NSInteger handled = 0;
	CGFloat sumDx = 0, sumDy = 0;

	for (UITouch *touch in touches) {
		NSValue *key = KeyForTouch(touch);
		NSValue *lastV = self.lastPoints[key];
		if (lastV == nil) continue;
		CGPoint last = [lastV CGPointValue];
		CGPoint now = [touch locationInView:self];
		CGFloat dx = now.x - last.x;
		CGFloat dy = now.y - last.y;
		sumDx += dx;
		sumDy += dy;
		handled++;
		self.lastPoints[key] = [NSValue valueWithCGPoint:now];

		NSValue *startV = self.startPoints[key];
		if (startV != nil) {
			CGFloat travel = Distance(now, [startV CGPointValue]);
			if (travel > self.gestureTravel) self.gestureTravel = travel;
		}
	}

	if (handled == 0) return;

	if (active == 1) {
		/* single finger: relative cursor movement */
		[HIDEngineShared sendMouseButtons:0 dx:ClampInt8(sumDx * kSensitivity) dy:ClampInt8(sumDy * kSensitivity) wheel:0];
	} else if (active >= 2) {
		/* two fingers: vertical scroll */
		CGFloat avgDy = sumDy / (CGFloat)handled;
		self.wheelAccum += -avgDy * kWheelSensitivity;
		int8_t wheel = ClampInt8(self.wheelAccum);
		if (wheel != 0) {
			[HIDEngineShared sendMouseButtons:0 dx:0 dy:0 wheel:wheel];
			self.wheelAccum -= wheel; /* keep the fractional remainder */
		}
		if (active > 2) return; /* more fingers: ignore movement */
	}
}

- (void)touchesEnded:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
	for (UITouch *touch in touches) {
		NSValue *key = KeyForTouch(touch);
		[self.startTimes removeObjectForKey:key];
		[self.lastPoints removeObjectForKey:key];
		[self.startPoints removeObjectForKey:key];
	}
	if (event.allTouches.count == 0 && self.gestureStart != nil) {
		NSTimeInterval duration = -[self.gestureStart timeIntervalSinceNow];
		if (!self.gestureConsumed && duration < kTapMaxDuration && self.gestureTravel < kTapMaxDistance) {
			self.gestureConsumed = YES;
			if (self.maxTouchesInGesture == 1) {
				[HIDEngineShared tapMouseButton:1]; /* left click */
			} else if (self.maxTouchesInGesture == 2) {
				[HIDEngineShared tapMouseButton:2]; /* right click */
			}
		}
		self.gestureStart = nil;
		self.wheelAccum = 0;
	}
}

- (void)touchesCancelled:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
	for (UITouch *touch in touches) {
		NSValue *key = KeyForTouch(touch);
		[self.startTimes removeObjectForKey:key];
		[self.lastPoints removeObjectForKey:key];
		[self.startPoints removeObjectForKey:key];
	}
	if (event.allTouches.count == 0) {
		self.gestureStart = nil;
		self.wheelAccum = 0;
	}
}

@end
