export ARCHS = arm64 arm64e
export TARGET = iphone:clang:latest:15.0
export THEOS_PACKAGE_SCHEME = rootless

include $(THEOS)/makefiles/common.mk

BUNDLE_NAME = iPadOS15LockClockPrefs
iPadOS15LockClockPrefs_FILES = I15ClockRootListController.m
iPadOS15LockClockPrefs_FRAMEWORKS = UIKit Preferences
iPadOS15LockClockPrefs_INSTALL_PATH = /Library/PreferenceBundles

include $(THEOS_MAKE_PATH)/bundle.mk
