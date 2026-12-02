TARGET := iphone:clang:latest:13.0
ARCHS = arm64 arm64e
include $(THEOS)/makefiles/common.mk
TWEAK_NAME = DoubleSwipe
DoubleSwipe_FILES = Tweak.x
DoubleSwipe_CFLAGS = -fobjc-arc
SUBPROJECTS += doubleswipeprefs
include $(THEOS_MAKE_PATH)/tweak.mk
include $(THEOS_MAKE_PATH)/aggregate.mk
