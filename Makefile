TARGET := iphone:clang:latest:13.0
ARCHS = arm64 arm64e
include $(THEOS)/makefiles/common.mk
TWEAK_NAME = DoubleSwipe
DoubleSwipe_FILES = Tweak.x
DoubleSwipePrefs_CFLAGS = -fobjc-arc -Wno-arc-performSelector-leaks
SUBPROJECTS += doubleswipeprefs
include $(THEOS_MAKE_PATH)/tweak.mk
include $(THEOS_MAKE_PATH)/aggregate.mk
