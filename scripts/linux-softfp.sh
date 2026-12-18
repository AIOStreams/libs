# 32-bit ARM Linux with glibc 2.17 and later and the soft-float calling convention, packaged as
# out/libs-linux-softfp-<arch>.zip: static libass and what it needs, for the TV apps' renderer to link in.

archs="armv7l"
ships=(libass)

dep_freetype2=(zlib)
dep_libass=(freetype2 fribidi harfbuzz unibreak)

fetch_zig () (
	mkdir -p "$root/sdk" && cd "$root/sdk"
	[ -x zig-$v_zig/zig ] && exit
	msg "Fetching zig..."
	download zig.tar.xz https://ziglang.org/download/$v_zig/zig-x86_64-linux-$v_zig.tar.xz $v_zig_sha256
	mkdir zig-$v_zig.part
	tar -xJf zig.tar.xz -C zig-$v_zig.part --strip-components=1
	rm zig.tar.xz
	mv zig-$v_zig.part zig-$v_zig
)

toolchain () {
	fetch_zig
	host=arm-linux-gnueabi
	local zig="$root/sdk/zig-$v_zig/zig" bin="$prefix_dir/bin" tool binutils
	mkdir -p "$bin"
	# The renderer's loader has no thread-local storage, and it calls with the soft-float convention: from the
	# hard-float triple, as LLVM fails on NEON code under the soft-float one. zig reads standard input, as meson
	# asks for the predefined macros, only with a language.
	for tool in cc:c c++:c++; do
		cat >"$bin/${tool%:*}" <<-EOF
			#!/bin/sh
			case " \$* " in *" - "*) case " \$* " in *" -x "*) ;; *) set -- -x ${tool#*:} "\$@" ;; esac ;; esac
			exec "$zig" ${tool%:*} -target arm-linux-gnueabihf.2.17 -mcpu=cortex_a7 -mfloat-abi=softfp -femulated-tls -fno-sanitize=all -fPIC "\$@"
		EOF
	done
	for tool in ar ranlib; do printf '#!/bin/sh\nexec "%s" %s "$@"\n' "$zig" $tool >"$bin/$tool"; done
	chmod +x "$bin"/*
	for binutils in arm-linux-gnueabi arm-linux-gnueabihf; do command -v $binutils-nm >/dev/null && break; done
	command -v $binutils-nm >/dev/null || die "No binutils for 32-bit ARM: install binutils-arm-linux-gnueabihf"
	export CC="$bin/cc" CXX="$bin/c++" AR="$bin/ar" RANLIB="$bin/ranlib" NM=$binutils-nm STRIP=$binutils-strip
	crossfile linux arm armv7
	cmake_toolchain_file Linux armv7
}

package () (
	local files=$(mktemp -d) lib
	trap 'rm -rf "$files"' EXIT
	mkdir -p "$files/lib" "$files/include"
	for lib in ass freetype fribidi harfbuzz unibreak z; do cp "$prefix_dir/lib/lib$lib.a" "$files/lib/"; done
	cp -r "$prefix_dir/include/ass" "$files/include/"
	cp -r "$prefix_dir/licenses" "$files/licenses"
	license_index "$files"
	zipdir "$root/out/libs-linux-softfp-$arch.zip" "$files"
)
