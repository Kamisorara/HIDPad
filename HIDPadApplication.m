#import "HIDPadApplication.h"
#import "RootViewController.h"

@implementation HIDPadApplication

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
	self.window = [[UIWindow alloc] initWithFrame:[UIScreen mainScreen].bounds];
	self.window.rootViewController = [[RootViewController alloc] init];
	[self.window makeKeyAndVisible];
	return YES;
}

@end
