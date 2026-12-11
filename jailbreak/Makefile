# ViPER Player system-wide tweak (mediaserverd + SpringBoard relay).
# roothide Dopamine: make package THEOS_PACKAGE_SCHEME=roothide (roothide/theos)
# rootless:          make package THEOS_PACKAGE_SCHEME=rootless

TARGET := iphone:clang:latest:15.0
ARCHS ?= arm64 arm64e
THEOS_PACKAGE_SCHEME ?= roothide
INSTALL_TARGET_PROCESSES = mediaserverd SpringBoard

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = ViPERPlayerSystem

ROOTDIR := $(abspath ..)
DSP_SOURCES := $(addprefix ../ViPERDSP/,$(shell sed -n '/set(VIPERDSP_SOURCES/,/)/p' $(ROOTDIR)/ViPERDSP/CMakeLists.txt | sed 's/\#.*//' | tr ' ' '\n' | grep -E '\.(c|cpp)$$'))

ViPERPlayerSystem_FILES = Tweak.mm ../Engine/ViperBridge.cpp $(DSP_SOURCES)
ViPERPlayerSystem_CFLAGS = -O3 -I$(ROOTDIR)/Engine -I$(ROOTDIR)/ViPERDSP -I$(ROOTDIR)/ViPERDSP/include -I$(ROOTDIR)/Shared -Wno-unused-function -Wno-unused-variable -Wno-error
ViPERPlayerSystem_CCFLAGS = -std=c++17 -include cstdint -include cstring -include cstddef -include cmath -include cstdlib
ViPERPlayerSystem_FRAMEWORKS = AudioToolbox Foundation

include $(THEOS_MAKE_PATH)/tweak.mk
