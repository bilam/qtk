#!/bin/sh
# set -evx

# argument is linux|darwin|raspberry|android|openbsd|freebsd|wasm [x64|x86|arm64|armv6l]
# wasm is experimental

echo "pwd $(pwd)"
echo "parameters $1 $2"
echo "uname -m  $(uname -m)"
echo "RUNNER_ARCH  $RUNNER_ARCH"

case "$1" in
 linux)     OS=Linux ;;
 darwin)    OS=Darwin ;;
 raspberry) OS=Raspberry ;;
 android)   OS=Android ;;
 openbsd)   OS=OpenBSD ;;
 freebsd)   OS=FreeBSD ;;
 wasm)      OS=Wasm ;;
 *)         OS="$1" ;;
esac

if [ "$2" = "x64" ]; then
 arch=x86_64
elif [ "$2" = "x86" ]; then
 arch=x86
elif [ "$2" = "arm64" ]; then
 arch=aarch64
elif [ "$2" = "armv6l" ]; then
 arch=armv6l
elif [ "$1" = "wasm" ]; then
 arch=wasm32
else
 arch="$(uname -m)"
fi

OS=$OS ARCH=$arch script/jinstall.sh -p qt1 -q slim --no-addons
# find qt1
if [ "$1" != "raspberry" ]; then
OS=$OS ARCH=$arch script/jinstall.sh -p qt2 -q full --no-addons
# find qt2
fi
if [ "$1" = "darwin" ]; then
 if [ "$arch" = "x86_64" ]; then
  ./qt1/j9.8/bin/jqtx.command -js "exit 0[stderr JVERSION"
  ./qt2/j9.8/bin/jqtx.command -js "exit 0[stderr JVERSION"
 else
  ./qt1/j9.8/bin/jqt.command -js "exit 0[stderr JVERSION"
  ./qt2/j9.8/bin/jqt.command -js "exit 0[stderr JVERSION"
 fi
elif [ "$1" = "raspberry" ]; then
 ./qt1/j9.8/jqt.sh -js "exit 0[stderr JVERSION"
else
 ldconfig -p | grep libpulse.so.0
 ./qt1/j9.8/jqt.sh -js "exit 0[stderr JVERSION"
 ./qt2/j9.8/jqt.sh -js "exit 0[stderr JVERSION"
fi
