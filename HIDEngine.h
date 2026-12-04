#import <Foundation/Foundation.h>
#import <CoreBluetooth/CoreBluetooth.h>

NS_ASSUME_NONNULL_BEGIN

/*
 * HIDEngine — exposes this device as a standard BLE HID device (HOGP):
 *   Report ID 1: mouse (buttons | dx | dy | wheel)
 *   Report ID 2: AC Home/Back bits
 *   Report ID 3: consumer usage array (media keys, 16-bit usage LE)
 *   Report ID 4: keyboard (8-byte boot-style report) + LED output
 *
 * Implementation notes (learned from field-tested open implementations —
 * see README for references):
 *  - The short-form service UUID "1812" is rejected by CoreBluetooth for
 *    GATT publishing; the full 128-bit form of the SAME UUID is accepted.
 *  - Advertising uses the short form to save advertising packet space.
 *  - Report Reference descriptor 0x2908 works even though the docs say
 *    CoreBluetooth only supports 0x2901/0x2904.
 *  - Encryption-required flags on reports/report map are what trigger
 *    LE bonding; without them hosts connect but never finish HID setup.
 *  - A fresh subscription must be answered with an initial report or some
 *    hosts stall.
 */
@interface HIDEngine : NSObject

@property (nonatomic, copy, nullable) void (^statusChanged)(NSDictionary *info);

+ (instancetype)shared;

/// append a line to /tmp/hidpad_status.log (headless debug visibility)
+ (void)fileLog:(NSString *)msg;

/// Bring up CoreBluetooth, publish the HID service and start advertising.
- (void)start;

/* input helpers */
- (void)sendMouseButtons:(uint8_t)buttons dx:(int8_t)dx dy:(int8_t)dy wheel:(int8_t)wheel;
- (void)tapMouseButton:(uint8_t)button;              /* press + release */
- (void)sendACBits:(uint8_t)bits;                    /* home 0x01 / back 0x02 */
- (void)sendConsumerUsage:(uint16_t)usage;           /* e.g. 0xE9 volume up */
- (void)pressKeycode:(uint8_t)keycode;               /* press + release */
- (void)typeString:(NSString *)string;               /* best-effort sequential typing */

@end

NS_ASSUME_NONNULL_END
