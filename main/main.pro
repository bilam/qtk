# version info
include(../common.pri)
message(QMAKESPEC $$QMAKESPEC)

!lessThan(QT_MAJOR_VERSION, 5) {
 DEFINES += QT50
 !lessThan(QT_MINOR_VERSION,7): DEFINES += QT57
 !lessThan(QT_MINOR_VERSION,12): DEFINES += QT512
 !lessThan(QT_MINOR_VERSION,15): DEFINES += QT515
}

!lessThan(QT_MAJOR_VERSION, 6) {
 DEFINES += QT60
 !lessThan(QT_MINOR_VERSION,2): DEFINES += QT62
 !lessThan(QT_MINOR_VERSION,5): DEFINES += QT65
 !lessThan(QT_MINOR_VERSION,8): DEFINES += QT68
 !lessThan(QT_MINOR_VERSION,10): DEFINES += QT610
 DEFINES += QT57
 DEFINES += QT512
 DEFINES += QT515
}

android {
  CONFIG += mobility
  MOBILITY +=
  TEMPLATE = lib
  TARGET = qtide
  !contains(DEFINES,QT62): error(requires Qt6.2)
} else {
  TEMPLATE = app
  TARGET = jqt
}

# export JQTRPATH=JQTRPATH to enable runpath on linux
JQTRPATH = $$(JQTRPATH)

message(original arch $$QMAKE_HOST.arch) wasm\vert{}emscripten { contains(QMAKE_TARGET.arch, wasm64) { QMAKE_TARGET.arch = wasm64 } else { QMAKE_TARGET.arch = wasm32 } } else { QMAKE_TARGET.arch = $$QMAKE_HOST.arch
}
linux-g++-32: QMAKE_TARGET.arch = x86
linux-g++-64: QMAKE_TARGET.arch = x86_64
win32-clang*: QMAKE_TARGET.arch = x86_64
win32-arm64*: QMAKE_TARGET.arch = arm64
linux-raspi: QMAKE_TARGET.arch = armv6l
linux-arm: !linux-arm64: QMAKE_TARGET.arch = armv6l
linux-arm-gnueabi-g++: QMAKE_TARGET.arch = armv6l
linux-arm64: QMAKE_TARGET.arch = aarch64
linux-aarch64: QMAKE_TARGET.arch = aarch64

# Handle 32-bit armhf chroots running on aarch64 hosts (e.g., Raspberry Pi OS Trixie chroot)
JQT_ARCH = $$(JQT_ARCH) !isEmpty(JQT_ARCH): QMAKE_TARGET.arch = $$JQT_ARCH
!android {
  contains(QMAKESPEC, "arm-linux-gnueabihf")|contains(QMAKE_CXX, "arm-linux-gnueabihf")|contains(QMAKE_CC, "arm-linux-gnueabihf"): QMAKE_TARGET.arch = armv6l
  equals(QMAKE_TARGET.arch, "armhf")|contains(QMAKE_TARGET.arch, "armv6")|contains(QMAKE_TARGET.arch, "armv7"): QMAKE_TARGET.arch = armv6l

  # In armhf chroots on aarch64 hosts, QMAKE_HOST.arch can report aarch64
  contains(QMAKESPEC, "arm-linux-gnueabihf")|contains(QMAKE_CXX, "arm-linux-gnueabihf")|contains(QMAKE_TARGET.arch, "armv6")|contains(QMAKE_TARGET.arch, "armhf") {
    QMAKE_TARGET.arch = armv6l
  }
}

# normalization rules
equals(QMAKE_TARGET.arch , i686): QMAKE_TARGET.arch = x86
equals(QMAKE_TARGET.arch , amd64): QMAKE_TARGET.arch = x86_64
equals(QMAKE_TARGET.arch , arm64): QMAKE_TARGET.arch = aarch64
!android {
  equals(QMAKE_TARGET.arch , armv7l): QMAKE_TARGET.arch = armv6l
}

android {
  android_abi = $$(ABI)
  isEmpty(android_abi): android_abi = $$ANDROID_ABIS isEmpty(android_abi): android_abi = $$ANDROID_TARGET_ARCH
  isEmpty(android_abi): android_abi = $$QT_ARCH !isEmpty(android_abi): QMAKE_TARGET.arch = $$android_abi

  contains(QMAKE_TARGET.arch, .*armeabi.*)|contains(QMAKE_TARGET.arch, .*armv7.*) {
    QMAKE_TARGET.arch = armv7l
  } else: contains(QMAKE_TARGET.arch, .*arm64.*)|contains(QMAKE_TARGET.arch, .*aarch64.*) {
    QMAKE_TARGET.arch = aarch64
  } else: contains(QMAKE_TARGET.arch, .*x86_64.*)|contains(QMAKE_TARGET.arch, .*amd64.*) {
    QMAKE_TARGET.arch = x86_64
  } else: contains(QMAKE_TARGET.arch, .*x86.*)|contains(QMAKE_TARGET.arch, .*i686.*) {
    QMAKE_TARGET.arch = x86
  } else {
    qt_libs = $$[QT_INSTALL_LIBS] contains(qt_libs, .*arm64_v8a.*) { QMAKE_TARGET.arch = aarch64 } else: contains(qt_libs, .*armv7.*) { QMAKE_TARGET.arch = armv7l } else { QMAKE_TARGET.arch = aarch64 } } } message(adjusted arch $$QMAKE_TARGET.arch)

equals(QMAKE_TARGET.arch , armv6l):linux:!android: {
  message(building raspberry pi jqt)
  DEFINES += RASPI
  QMAKE_CXXFLAGS += -marm -march=armv6 -mfpu=vfp -mfloat-abi=hard
}

equals(QMAKE_TARGET.arch , armv7l):linux:!android: {
  message(building raspberry pi jqt)
  DEFINES += RASPI
  QMAKE_CXXFLAGS += -marm -march=armv7-a -mfpu=vfpv3-d16 -mfloat-abi=hard
}

android:equals(QMAKE_TARGET.arch , armeabi-v7a)|android:equals(QMAKE_TARGET.arch , armv7a)|android:equals(QMAKE_TARGET.arch , armv7l) {
  message(building android armv7 jqt)
  QMAKE_CXXFLAGS += -marm -march=armv7-a -mfpu=vfpv3-d16 -mfloat-abi=softfp
}

win32: arch = win-$$QMAKE_TARGET.arch android: arch = android-$$QMAKE_TARGET.arch
macx: arch = mac-$$QMAKE_TARGET.arch !android:linux: arch = linux-$$QMAKE_TARGET.arch
freebsd: arch = freebsd-$$QMAKE_TARGET.arch openbsd: arch = openbsd-$$QMAKE_TARGET.arch
macx-ios: arch = ios-$$QMAKE_TARGET.arch wasm\vert{}emscripten: arch = wasm-$$QMAKE_TARGET.arch

# uncomment the next to open windows console to display qDebug() messages
# win32:CONFIG += console

CONFIG+= release
# CONFIG+= debug
CONFIG(debug, debug|release) {
  rel = debug
} else {
  rel = release
}

BUILDROOT = build/$$arch/$$rel TARGETROOT = ../bin/$$arch/$$rel DESTDIR = $$TARGETROOT
DLLDESTDIR = $$TARGETROOT  OBJECTS_DIR = $$BUILDROOT/obj
MOC_DIR = $$BUILDROOT/moc RCC_DIR = $$BUILDROOT/rcc
UI_DIR = $$BUILDROOT/ui  macx:CONFIG += c++11 win32:TARGET = ../bin/jqt DEPENDPATH += . INCLUDEPATH += .  DEFINES += JDLLVER=\\\"$$JDLLVER\\\"
DEFINES += APP_VERSION=\\\"$$VERSION\\\" DEFINES += BUILD_VERSION=\\\"$$BUILDVERSION\\\"

# Input
SOURCES += main.cpp jepath.cpp
win32:SOURCES += dllsrc/jdllcomx.cpp
win32:HEADERS += dllsrc/jexe.h dllsrc/jdllcom.h dllsrc/jdlltype.h

# macOS-specific sources (Objective-C).
macx:OBJECTIVE_SOURCES += disableWindowTabbing.mm
macx:LIBS += -framework AppKit

win32-msvc*:DEFINES += _CRT_SECURE_NO_WARNINGS
win32-arm64*:DEFINES += _CRT_SECURE_NO_WARNINGS
win32-clang-msvc:DEFINES += _CRT_SECURE_NO_WARNINGS
win32-g++:QMAKE_LFLAGS += -static-libgcc
win32-clang-g++:QMAKE_LFLAGS += -static-libgcc
win32-msvc*:QMAKE_CXXFLAGS += -WX
win32-arm64*:QMAKE_CXXFLAGS += -WX
win32-clang-msvc:QMAKE_CXXFLAGS += -WX
macx:QMAKE_APPLE_DEVICE_ARCHS = x86_64 arm64
macx:QMAKE_CXXFLAGS += -Wno-implicit-function-declaration
macx:QMAKE_CXXFLAGS_WARN_ON += -Wno-unused-private-field
macx:QMAKE_RPATHDIR += @executable_path/../Qt/Frameworks
linux:!isEmpty(JQTRPATH) {
QMAKE_RPATHDIR += $ORIGIN/../Qt/lib } !isEmpty(QMAKE_RPATHDIR): message(RPATHDIR = $$QMAKE_RPATHDIR)

# executable
win32:LIBS += -lole32 -loleaut32 -luuid -ladvapi32
win32:RC_FILE = jqt.rc
win32-msvc*:QMAKE_LFLAGS += /STACK:0xc00000
win32-arm64*:QMAKE_LFLAGS += /STACK:0xc00000
win32-clang-msvc:QMAKE_LFLAGS += /STACK:0xc00000

