#import <Foundation/Foundation.h>
#import "HIDEngine.h"

/*
 * hidtoold — headless HID advertising daemon (no UIApplication).
 * Runs as root over SSH / launchd; CoreBluetooth peripheral on the main
 * dispatch queue. PID file + heartbeat make remote debugging easier.
 */
int main(int argc, char *argv[], char *envp[]) {
	@autoreleasepool {
		FILE *pid = fopen("/tmp/hidpad_daemon.pid", "w");
		if (pid) {
			fprintf(pid, "%d\n", getpid());
			fclose(pid);
		}
		[HIDEngine fileLog:@"hidtoold starting"];
		[[HIDEngine shared] start];
		/* keep alive forever, servicing the main queue (CB callbacks land here) */
		dispatch_main();
	}
	return 0;
}
