# iOS's and tvOS's build, 17.4 and later on a Mac, packaged with every slice built so far: static xcframeworks of
# ANGLE and of libass and what it needs, for the apps' renderer to link in. ios.sh and tvos.sh give the device SDK
# and the deployment target's setting.

archs="arm64 arm64-simulator x86_64-simulator"
ships=(angle libass)

dep_libass=(freetype2 fribidi harfbuzz unibreak)

toolchain () {
	local cpu=${arch%-simulator} version=17.4 sdk=$sdk
	[ $arch = $cpu ] || sdk=${sdk%os}simulator
	host=${cpu/arm64/aarch64}-apple-darwin
	local flags="-target $cpu-apple-$platform$version${arch#$cpu} -isysroot $(xcrun --sdk $sdk --show-sdk-path)"
	export CC="clang $flags" CXX="clang++ $flags" AR=ar NM=nm RANLIB=ranlib STRIP=strip LIBTOOLIZE=glibtoolize
	crossfile darwin ${cpu/arm64/aarch64} $cpu $'[properties]\nneeds_exe_wrapper = true'
	export xcconfig="$prefix_dir/toolchain.xcconfig"
	printf '%s\n' "SDKROOT = $sdk" "ARCHS = $cpu" "$deployment = $version" 'ONLY_ACTIVE_ARCH = NO' >"$xcconfig"
}

# <library> <name> [header folder...]
xcframework () {
	local lib=lib$1.a name=$2 a args=() simulators=() headers=()
	shift 2
	if [ $# -gt 0 ]; then
		mkdir "$work/$name-headers"
		(cd "$prefix_dir/include" && cp -R "$@" "$work/$name-headers/")
		headers=(-headers "$work/$name-headers")
	fi
	for a in $archs; do
		[ -f "$root/prefix/$platform-$a/lib/$lib" ] || continue
		case $a in
			*-simulator) simulators+=("$root/prefix/$platform-$a/lib/$lib") ;;
			*) args+=(-library "$root/prefix/$platform-$a/lib/$lib" "${headers[@]}") ;;
		esac
	done
	if [ ${#simulators[@]} -gt 0 ]; then
		mkdir "$work/$name"
		lipo -create "${simulators[@]}" -output "$work/$name/$lib"
		args+=(-library "$work/$name/$lib" "${headers[@]}")
	fi
	xcodebuild -create-xcframework "${args[@]}" -output "$files/$name.xcframework"
}

package () (
	local files=$(mktemp -d) work=$(mktemp -d)
	trap 'rm -rf "$files" "$work"' EXIT
	xcframework ANGLE ANGLE EGL GLES2 GLES3 KHR
	xcframework ass libass ass
	xcframework freetype FreeType
	xcframework fribidi FriBidi
	xcframework harfbuzz HarfBuzz
	xcframework unibreak libunibreak
	cp -r "$prefix_dir/licenses" "$files/licenses"
	license_index "$files"
	zipdir "$root/out/libs-$platform.zip" "$files"
)
