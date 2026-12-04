TARGET := iphone:clang:latest:13.0
ARCHS := arm64

include $(THEOS)/makefiles/common.mk

APPLICATION_NAME = HIDPad

HIDPad_FILES = main.m HIDPadApplication.m HIDEngine.m TrackpadView.m RootViewController.m
HIDPad_FRAMEWORKS = CoreBluetooth UIKit
HIDPad_CFLAGS = -fobjc-arc -Wno-deprecated-declarations
HIDPad_INSTALL_PATH = /Applications

include $(THEOS_MAKE_PATH)/application.mk
