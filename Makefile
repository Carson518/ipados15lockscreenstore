export THEOS_DEVICE_IP = 127.0.0.1
export ARCHS = arm64 arm64e
export TARGET = iphone:clang:latest:15.0
export THEOS_PACKAGE_SCHEME = rootless

INSTALL_TARGET_PROCESSES = SpringBoard

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = iPadOS15LockClock
iPadOS15LockClock_FILES = Tweak.xm
iPadOS15LockClock_CFLAGS = -fobjc-arc
iPadOS15LockClock_FRAMEWORKS = UIKit Foundation CoreText

SUBPROJECTS += prefs

include $(THEOS_MAKE_PATH)/tweak.mk
include $(THEOS_MAKE_PATH)/aggregate.mk
