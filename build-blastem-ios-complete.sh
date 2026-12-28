#!/bin/bash
# Complete BlastEm iOS build script
# Run this on macOS with Xcode installed

set -e

echo "BlastEm iOS Build Script"
echo "========================="
echo ""

# Check for macOS
if [[ "$OSTYPE" != "darwin"* ]]; then
    echo "ERROR: This script must be run on macOS"
    echo "iOS builds require macOS with Xcode"
    exit 1
fi

# Check for Xcode
if ! command -v xcodebuild &> /dev/null; then
    echo "ERROR: Xcode not found"
    echo "Install Xcode from the App Store"
    exit 1
fi

# Check for CMake
if ! command -v cmake &> /dev/null; then
    echo "ERROR: CMake not found"
    echo "Install CMake: brew install cmake"
    exit 1
fi

# Navigate to blastem directory
cd "$(dirname "$0")/blastem"

echo "Applying Emerald Garden patches..."
# Copy additional files if not present
if [ ! -f "wide.c" ]; then
    cp ../emerald-garden/genesis/wide.c .
fi
if [ ! -f "wide.h" ]; then
    cp ../emerald-garden/genesis/wide.h .
fi
if [ ! -f "smooth.c" ]; then
    cp ../emerald-garden/genesis/smooth.c .
fi
if [ ! -f "smooth.h" ]; then
    cp ../emerald-garden/genesis/smooth.h .
fi

echo "Patches applied (manual edits already done to vdp.c, genesis.c, config.c)"
echo ""

# Create build directory
BUILD_DIR="build-ios"
rm -rf "$BUILD_DIR"
mkdir -p "$BUILD_DIR"

echo "Configuring for iOS ARM64..."
cmake -B "$BUILD_DIR" \
    -DCMAKE_SYSTEM_NAME=iOS \
    -DCMAKE_OSX_ARCHITECTURES=arm64 \
    -DCMAKE_OSX_DEPLOYMENT_TARGET=13.0 \
    -DCMAKE_OSX_SYSROOT=iphoneos \
    -DCMAKE_BUILD_TYPE=Release \
    -DIS_LIB=ON

echo ""
echo "Building BlastEm..."
cmake --build "$BUILD_DIR" --config Release

echo ""
echo "Build complete!"
echo "Static library: $BUILD_DIR/libblastem.a"
echo ""
echo "Next steps:"
echo "1. Copy libblastem.a to EmeraldGarden/Emulator/"
echo "2. Update EmulatorBridge.cpp to call actual BlastEm functions"
echo "3. Link with the iOS app in Xcode"
