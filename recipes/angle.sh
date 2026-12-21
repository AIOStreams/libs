build=$PWD/$build_dir
cd Source/ThirdParty/ANGLE
# Metal's math options need tvOS 18 too, which their check leaves out.
grep -qF 'iOS 18.0, tvOS 18.0, *' src/libANGLE/renderer/metal/mtl_utils.mm ||
	${SED:-sed} -i 's/@available(macOS 15.0, iOS 18.0, \*)/@available(macOS 15.0, iOS 18.0, tvOS 18.0, *)/' \
		src/libANGLE/renderer/metal/mtl_utils.mm
grep -qF 'iOS 18.0, tvOS 18.0, *' src/libANGLE/renderer/metal/mtl_utils.mm
xcrun metal --version >/dev/null 2>&1 || xcodebuild -downloadComponent MetalToolchain
# xcodebuild reads it as its compiler.
env -u CC xcodebuild -quiet -project ANGLE.xcodeproj -target 'ANGLE (static)' -configuration Release \
	-xcconfig "$xcconfig" -jobs $cores SYMROOT="$build" CONFIGURATION_BUILD_DIR="$build/out" \
	GCC_GENERATE_DEBUGGING_SYMBOLS=NO MTL_ENABLE_DEBUG_INFO=NO build
# The static target leaves out the egl* and gl* entry points.
for file in libEGL/libEGL_autogen libGLESv2/libGLESv2_autogen; do
	$CXX -std=c++2b -Os -Iinclude -Isrc -Isrc/common/base -c src/$file.cpp -o "$build/${file#*/}.o"
done
mkdir -p "$dest/lib"
libtool -static -o "$dest/lib/libANGLE.a" "$build/out/libANGLE.a" "$build"/lib*_autogen.o
for dir in EGL GLES2 GLES3 KHR; do
	mkdir -p "$dest/include/$dir"
	cp include/$dir/*.h "$dest/include/$dir/"
done
