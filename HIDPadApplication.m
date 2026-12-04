#import "HIDPadApplication.h"
#import "HIDEngine.h"
#import "RootViewController.h"

@implementation HIDPadApplication

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
	[HIDEngine fileLog:@"application didFinishLaunching"];
	self.window = [[UIWindow alloc] initWithFrame:[UIScreen mainScreen].bounds];
	self.window.rootViewController = [[RootViewController alloc] init];
	[self.window makeKeyAndVisible];
	return YES;
}

@end
