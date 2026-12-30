#!/bin/sh
# shellcheck disable=SC2086
set -evx

# argument is linux|darwin|raspberry|android|openbsd|freebsd|wasm [x64|x86|arm64|armv6l|wasm32|wasm64] Qtver
# wasm is experimental
# Qt version, e.g. "5.15.2"

echo "pwd $(pwd)"
echo "parameters $1 $2 $3"
echo "uname -m  $(uname -m)"
echo "RUNNER_ARCH  ${RUNNER_ARCH:-}"

export QTLIBVER="$3"
WORKDIR="${GITHUB_WORKSPACE:-$(pwd)}"

if [ "$1" = "wasm" ]; then
 if [ "$2" = "wasm64" ]; then
  arch=wasm64
 else
  arch=wasm32
 fi
elif [ "$2" = "x64" ]; then
 arch=x86_64
elif [ "$2" = "x86" ]; then
 arch=x86
elif [ "$2" = "arm64" ]; then
 arch=aarch64
elif [ "$2" = "armv6l" ]; then
 arch=armv6l
else
 arch="$(uname -m)"
fi

if [ -d "$WORKDIR/Qt/$3" ]; then
 echo "$(ls -l "$WORKDIR/Qt/$3")"
fi
B="$WORKDIR/Qt/$3/gcc_64/bin"
if [ "$1" != "wasm" ] && [ -d "$B" ]; then
 export PATH="$B:$PATH"
fi

case $3 in
 6*) Qtver1="6" ;;
 5*) Qtver1="5" ;;
 *) Qtver1="4" ;;
esac

echo "MAKEFLAGS=${MAKEFLAGS:-}"
if [ "x${MAKEFLAGS:-}" = x'' ]; then
 if [ "$1" = "wasm" ]; then
  par=2
 elif [ "$1" = "linux" ] || [ "$1" = "raspberry" ]; then
  par=$(nproc)
 elif [ "$1" = "darwin" ] || [ "$1" = "openbsd" ] || [ "$1" = "freebsd" ] || [ "$1" = "android" ]; then
  par=$(sysctl -n hw.ncpu)
 else
  par=2
 fi
 export MAKEFLAGS=-j$par
fi
echo "MAKEFLAGS=$MAKEFLAGS"

# following required on github actions, not needed on desktop:
cp -r lib/images .

if [ "$1" = "wasm" ]; then
 WASM_QT_DIR=""
 for d in \
  "$WORKDIR/Qt/$3/wasm_multithread" \
  "$WORKDIR/Qt/$3/wasm_singlethread"
 do
  if [ -x "$d/bin/qmake" ]; then
   WASM_QT_DIR="$d"
   break
  fi
 done
 if [ -z "$WASM_QT_DIR" ]; then
  echo "ERROR: Qt WebAssembly qmake not found under $WORKDIR/Qt/$3" >&2
  exit 1
 fi
 QM="$WASM_QT_DIR/bin/qmake"
 export QMAKESPEC=wasm-emscripten
elif [ "$1" = "openbsd" ]; then
 if [ $Qtver1 = "6" ]; then
  QM=/usr/local/lib/qt6/bin/qmake
 elif [ $Qtver1 = "5" ]; then
  QM=/usr/local/lib/qt5/bin/qmake
 else
  QM=/usr/local/lib/qt4/bin/qmake
 fi
elif [ "$1" = "freebsd" ]; then
 if [ $Qtver1 = "6" ]; then
  QM=/usr/local/lib/qt6/bin/qmake
 elif [ $Qtver1 = "5" ]; then
  QM=/usr/local/lib/qt5/bin/qmake
 else
  QM=/usr/local/lib/qt4/bin/qmake
 fi
elif [ "$1" = "raspberry" ]; then
 if [ "$2" = "armv6l" ]; then
  SUF=-arm32
  if [ -n "${QMAKESPEC:-}" ]; then
   :
  elif [ -x /usr/bin/arm-linux-gnueabi-g++ ] && [ "$(uname -m)" != "armv7l" ] && [ "$(uname -m)" != "armv6l" ]; then
   export QMAKESPEC=linux-arm-gnueabi-g++
  else
   export QMAKESPEC=linux-g++
  fi
  if [ -z "${QM:-}" ]; then
   if [ -x /usr/lib/qt6/bin/qmake ]; then
    QM=/usr/lib/qt6/bin/qmake
   elif command -v qmake6 >/dev/null 2>&1; then
    QM="$(command -v qmake6)"
   fi
  fi
 else
  export JQTRPATH=JQTRPATH
 fi
elif [ "$1" = "linux" ]; then
 QM=$B/qmake
 export QMAKESPEC=linux-g++-64
 export JQTRPATH=JQTRPATH
 # linux Qt 6.8.3 needs icu v73:
 if [ $Qtver1 = "6" ]; then
  cd icu
  tar -xvf icu4c-73_2-Ubuntu22.04-x64.tgz
  sudo cp -r icu/usr/local/lib/* /usr/lib/x86_64-linux-gnu
  cd -
 fi
fi

maketar() {
 cd "$1"
 tar -czvf ../"$1".tar.gz *
 cd -
}

makezip() {
 P="$1"
 if [ -d "bin/wasm-$arch/release" ]; then
  rm -rf "$P"
  mv "bin/wasm-$arch/release" "$P"
 fi
 if [ -d "$P" ]; then
  if command -v zip >/dev/null 2>&1; then
   (cd "$P" && zip -r ../"$P".zip .)
  else
   maketar "$P"
  fi
  rm -rf "$P"
 fi
}

run() {
 P=jqt-"$1""$SUF"
 if [ "${JQTSLIM:-}" = "1" ]; then
  P="$P"-slim
 fi

 ./clean.l64
 rm -rf "$P"
 cd lib
 rm -f .qmake.stash Makefile
 if [ "$1" = "wasm" ]; then
  "$QM" -spec wasm-emscripten "QMAKE_TARGET.arch=$arch" && emmake make
 elif [ "$1" = "raspberry" ] && [ "$2" = "armv6l" ] && [ "${QMAKESPEC:-}" = "linux-g++" ]; then
  "$QM" -spec linux-g++ QMAKE_CC="${QMAKE_CC:-gcc}" QMAKE_CXX="${QMAKE_CXX:-g++}" QMAKE_LINK="${QMAKE_LINK:-g++}" && make
 else
  "$QM" && make
 fi
 cd -
 cd main
 rm -f .qmake.stash Makefile
 if [ "$1" = "wasm" ]; then
  "$QM" -spec wasm-emscripten "QMAKE_TARGET.arch=$arch" && emmake make
 elif [ "$1" = "raspberry" ] && [ "$2" = "armv6l" ] && [ "${QMAKESPEC:-}" = "linux-g++" ]; then
  "$QM" -spec linux-g++ QMAKE_CC="${QMAKE_CC:-gcc}" QMAKE_CXX="${QMAKE_CXX:-g++}" QMAKE_LINK="${QMAKE_LINK:-g++}" && make
 else
  "$QM" && make
 fi
 cd -
 if [ "$1" = "wasm" ]; then
  makezip "$P"
 elif [ "$1" = "linux" ] || [ "$1" = "raspberry" ]; then
  mv bin/linux-$arch/release "$P"
  maketar "$P"
  if [ "$(uname -m)" = "aarch64" -a "${RUNNER_ARCH:-}" != "ARM64" ] || [ "$(uname -m)" = "x86_64" -a "${RUNNER_ARCH:-}" != "X64" ] || [ "$(uname -m)" != "armv6l" -a "$1" = "raspberry" -a "$2" = "armv6l" ]; then
   mkdir -p output
   mv "$P".tar.gz output/.
  fi
 elif [ "$1" = "openbsd" ]; then
  if [ "$2" = "arm64" ]; then
   P="$P"-arm64
  fi
  mv bin/openbsd-$arch/release "$P"
  maketar "$P"
 elif [ "$1" = "freebsd" ]; then
  if [ "$2" = "arm64" ]; then
   P="$P"-arm64
  fi
  mv bin/freebsd-$arch/release "$P"
  maketar "$P"
 fi
 ls -l "$P" || true
 rm -rf "$P"
}

if [ "$1" = "wasm" ]; then
 :
elif [ $Qtver1 = "6" ]; then
 QM="${QM:-qmake6}"
elif [ $Qtver1 = "5" ]; then
 QM="${QM:-qmake}"
 if ! command -v "$QM" >/dev/null 2>&1; then
  echo 'use qmake-qt5' >&2
  QM=qmake-qt5
 fi
else
 QM="${QM:-qmake}"
fi

# export NO_OPENGL=1
unset JQTSLIM
if [ "$2" != "armv6l" ] ; then
 run "$1" "$2"
fi

export JQTSLIM=1
run "$1" "$2"

if [ "$1" = "linux" ]; then
 cat common.pri | grep "^VERSION" > version.txt
 cat common.pri | grep "^JDLLVER" >> version.txt
fi

./clean.l64 || true

