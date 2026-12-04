TARGET := iphone:clang:latest:13.0
ARCHS := arm64

include $(THEOS)/makefiles/common.mk

APPLICATION_NAME = HIDPad
HIDPad_FILES = main.m HIDPadApplication.m HIDEngine.m TrackpadView.m RootViewController.m
HIDPad_FRAMEWORKS = CoreBluetooth UIKit
HIDPad_CFLAGS = -fobjc-arc -Wno-deprecated-declarations
HIDPad_INSTALL_PATH = /Applications

include $(THEOS_MAKE_PATH)/application.mk

TOOL_NAME = hidtoold
hidtoold_FILES = hidtool.m HIDEngine.m
hidtoold_FRAMEWORKS = CoreBluetooth
hidtoold_CFLAGS = -fobjc-arc -Wno-deprecated-declarations
hidtoold_INSTALL_PATH = /usr/bin

include $(THEOS_MAKE_PATH)/tool.mk
