#import <UIKit/UIKit.h>
#import "HIDEngine.h"
#import "HIDPadApplication.h"

__attribute__((constructor))
static void hidpad_constructor(void) {
	[HIDEngine fileLog:@"dyld constructor ran"];
}

int main(int argc, char *argv[], char *envp[]) {
	[HIDEngine fileLog:@"main entered, calling UIApplicationMain"];
	@autoreleasepool {
		int ret = UIApplicationMain(argc, argv, nil, NSStringFromClass([HIDPadApplication class]));
		[HIDEngine fileLog:@"UIApplicationMain returned (unexpected)"];
		return ret;
	}
}
