SDK ?= /opt/sdks/iPhoneOS16.5.sdk
CLANG ?= clang
LDID ?= /opt/tools/ldid
DPKG_DEB ?= dpkg-deb

TARGET := -target arm64-apple-ios16.0
CFLAGS := $(TARGET) -isysroot $(SDK) -fobjc-arc -fblocks -O2 -Wall -Wextra \
          -Wno-unused-parameter -I src
LDFLAGS := -fuse-ld=lld -Wl,-undefined,dynamic_lookup
FRAMEWORKS := -framework Foundation -framework UIKit
PRIVATE_FRAMEWORKS := -F$(SDK)/System/Library/PrivateFrameworks
INSTALL_NAME := -Wl,-install_name,/var/jb/Library/MobileSubstrate/DynamicLibraries/Pulse.dylib

PACKAGE := com.astro.pulse
VERSION := 1.1.0
ARCH := iphoneos-arm64
DEB := dist/$(PACKAGE)_$(VERSION)_$(ARCH).deb

TWEAK_SOURCES := src/HUDCommon.m src/HUDSystemSampler.m src/HUDOverlay.m \
                 src/HUDSpringBoard.m
CC_SOURCES := src/PulseCC.m src/HUDCommon.m
WIDGET_SOURCES := src/PulseWidget.m src/HUDCommon.m src/HUDSystemSampler.m
PREFS_SOURCES := src/PulsePrefs.m src/HUDCommon.m

.PHONY: all build layout deb clean

all: deb

build: build/Pulse.dylib build/cc/PulseCC build/widget/PulseWidget build/prefs/PulsePrefs

build/Pulse.dylib: $(TWEAK_SOURCES) src/HUDCommon.h src/HUDSystemSampler.h
	@mkdir -p build
	$(CLANG) $(CFLAGS) -dynamiclib $(LDFLAGS) $(INSTALL_NAME) \
		$(FRAMEWORKS) -framework QuartzCore -lobjc -o $@ $(TWEAK_SOURCES)

build/cc/PulseCC: $(CC_SOURCES)
	@mkdir -p build/cc
	$(CLANG) $(CFLAGS) -bundle $(LDFLAGS) $(FRAMEWORKS) $(PRIVATE_FRAMEWORKS) \
		-framework ControlCenterUIKit -o $@ $(CC_SOURCES)

build/widget/PulseWidget: $(WIDGET_SOURCES)
	@mkdir -p build/widget
	$(CLANG) $(CFLAGS) -bundle $(LDFLAGS) $(FRAMEWORKS) -framework QuartzCore \
		-o $@ $(WIDGET_SOURCES)

build/prefs/PulsePrefs: $(PREFS_SOURCES)
	@mkdir -p build/prefs
	$(CLANG) $(CFLAGS) -bundle $(LDFLAGS) $(FRAMEWORKS) $(PRIVATE_FRAMEWORKS) \
		-framework Preferences -o $@ $(PREFS_SOURCES)

layout: build
	@rm -rf build/package
	@mkdir -p build/package/DEBIAN
	@mkdir -p build/package/var/jb/Library/MobileSubstrate/DynamicLibraries
	@mkdir -p build/package/var/jb/Library/PreferenceBundles/PulsePrefs.bundle
	@mkdir -p build/package/var/jb/Library/PreferenceLoader/Preferences
	@mkdir -p build/package/var/jb/Library/ControlCenter/Bundles/PulseCC.bundle
	@mkdir -p build/package/var/jb/Library/ControlCenter/Bundles/PulseWidget.bundle

	@cp build/Pulse.dylib \
		build/package/var/jb/Library/MobileSubstrate/DynamicLibraries/Pulse.dylib
	@cp resources/Pulse.plist \
		build/package/var/jb/Library/MobileSubstrate/DynamicLibraries/Pulse.plist

	@cp build/prefs/PulsePrefs \
		build/package/var/jb/Library/PreferenceBundles/PulsePrefs.bundle/PulsePrefs
	@cp resources/prefs/Info.plist \
		build/package/var/jb/Library/PreferenceBundles/PulsePrefs.bundle/Info.plist
	@cp resources/prefs/Root.plist \
		build/package/var/jb/Library/PreferenceBundles/PulsePrefs.bundle/Root.plist
	@cp resources/prefs/icon.png resources/prefs/icon@2x.png \
		resources/prefs/icon@3x.png \
		build/package/var/jb/Library/PreferenceBundles/PulsePrefs.bundle/
	@cp resources/loader/Pulse.plist \
		build/package/var/jb/Library/PreferenceLoader/Preferences/Pulse.plist

	@cp build/cc/PulseCC \
		build/package/var/jb/Library/ControlCenter/Bundles/PulseCC.bundle/PulseCC
	@cp resources/cc/Info.plist \
		build/package/var/jb/Library/ControlCenter/Bundles/PulseCC.bundle/Info.plist
	@cp resources/prefs/icon.png \
		build/package/var/jb/Library/ControlCenter/Bundles/PulseCC.bundle/SettingsIcon.png
	@cp resources/prefs/icon@2x.png \
		build/package/var/jb/Library/ControlCenter/Bundles/PulseCC.bundle/SettingsIcon@2x.png
	@cp resources/prefs/icon@3x.png \
		build/package/var/jb/Library/ControlCenter/Bundles/PulseCC.bundle/SettingsIcon@3x.png

	@cp build/widget/PulseWidget \
		build/package/var/jb/Library/ControlCenter/Bundles/PulseWidget.bundle/PulseWidget
	@cp resources/widget/Info.plist \
		build/package/var/jb/Library/ControlCenter/Bundles/PulseWidget.bundle/Info.plist
	@cp resources/prefs/icon.png \
		build/package/var/jb/Library/ControlCenter/Bundles/PulseWidget.bundle/SettingsIcon.png
	@cp resources/prefs/icon@2x.png \
		build/package/var/jb/Library/ControlCenter/Bundles/PulseWidget.bundle/SettingsIcon@2x.png
	@cp resources/prefs/icon@3x.png \
		build/package/var/jb/Library/ControlCenter/Bundles/PulseWidget.bundle/SettingsIcon@3x.png

	@cp DEBIAN/control build/package/DEBIAN/control
	@cp DEBIAN/postinst build/package/DEBIAN/postinst
	@chmod 0755 build/package/DEBIAN/postinst
	@chmod 0755 build/package/var/jb/Library/PreferenceBundles/PulsePrefs.bundle/PulsePrefs
	@chmod 0755 build/package/var/jb/Library/ControlCenter/Bundles/PulseCC.bundle/PulseCC
	@chmod 0755 build/package/var/jb/Library/ControlCenter/Bundles/PulseWidget.bundle/PulseWidget
	@chmod 0644 build/package/var/jb/Library/MobileSubstrate/DynamicLibraries/Pulse.dylib

	$(LDID) -S build/package/var/jb/Library/MobileSubstrate/DynamicLibraries/Pulse.dylib
	$(LDID) -S build/package/var/jb/Library/PreferenceBundles/PulsePrefs.bundle/PulsePrefs
	$(LDID) -S build/package/var/jb/Library/ControlCenter/Bundles/PulseCC.bundle/PulseCC
	$(LDID) -S build/package/var/jb/Library/ControlCenter/Bundles/PulseWidget.bundle/PulseWidget

deb: layout
	@mkdir -p dist
	$(DPKG_DEB) --build --root-owner-group build/package $(DEB)

clean:
	@rm -rf build dist
