TARGET := iphone:clang:latest:13.0
ARCHS = arm64 arm64e
include $(THEOS)/makefiles/common.mk
BUNDLE_NAME = DoubleSwipePrefs
DoubleSwipePrefs_FILES = DSRootListController.m
DoubleSwipePrefs_FRAMEWORKS = UIKit
DoubleSwipePrefs_INSTALL_PATH = /Library/PreferenceBundles
DoubleSwipePrefs_CFLAGS = -fobjc-arc
DoubleSwipePrefs_LDFLAGS = -Wl,-undefined,dynamic_lookup
include $(THEOS_MAKE_PATH)/bundle.mk
