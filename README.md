# AIOStreams libraries

[![Build Status](https://github.com/AIOStreams/libs/actions/workflows/build.yml/badge.svg?branch=library)](https://github.com/AIOStreams/libs/actions/workflows/build.yml)

The native libraries [AIOStreams](https://github.com/Viren070/AIOStreams)' apps play video with: libmpv, with FFmpeg, libass, libplacebo and the libraries they use, for Android, Windows, macOS and Linux, libass alone for the TV apps' renderer, and ANGLE with libass for the iOS and tvOS apps' renderer. Every source is pinned, and each push to `library` publishes all of it as one release. Our changes to mpv, FFmpeg and libass live in AIOStreams' forks of them, and those to other libraries in `patches` ([below](#our-changes)).

## Releases

Each release is tagged `<yyyymmdd>-<commit>` and holds:

| File | What it is | Used by |
| --- | --- | --- |
| `libs-android.aar` | libmpv, FFmpeg, libass and libdovi for arm64-v8a, armeabi-v7a and x86_64, with a Kotlin API ([below](#the-android-library)), and each library's licence in `assets/licenses` | The Android app |
| `libs-windows-<arch>.zip` | `libmpv-2.dll` and FFmpeg's DLLs for x86_64 and aarch64, and each library's licence in `licenses`. It imports `vulkan-1.dll`, which GPU drivers install | The desktop app on Windows |
| `libs-macos-<arch>.zip` | `libmpv.2.dylib` with FFmpeg's and MoltenVK's dylibs for arm64 and x86_64, for macOS 11 and later, each finding the others beside it through `@rpath`, and each library's licence in `licenses` | The desktop app on macOS |
| `libs-linux-<arch>.zip` | `libmpv.so.2` and FFmpeg's libraries for x86_64 and aarch64, for glibc 2.39 and later, each finding the others beside it, and each library's licence in `licenses`. They load libva, libdrm, EGL, PulseAudio, ALSA and fontconfig from the system | The desktop app on Linux |
| `libs-linux-softfp-armv7l.zip` | libass and the libraries it needs, FreeType, FriBidi, HarfBuzz, libunibreak and zlib, as static libraries for 32-bit ARM Linux with glibc 2.17 and later and the soft-float calling convention, with libass's headers in `include` and each library's licence in `licenses` | The renderer the TV apps draw with |
| `libs-ios.zip`, `libs-tvos.zip` | ANGLE, WebKit's copy with its Metal backend alone, and libass with FreeType, FriBidi, HarfBuzz and libunibreak, as static xcframeworks for iOS and tvOS 17.4 and later, each for arm64 devices and arm64 and x86_64 simulators, and each library's licence in `licenses`. `ANGLE.xcframework` holds the EGL and OpenGL ES functions with their headers, and `libass.xcframework` libass's headers. Linking them needs the Metal, QuartzCore, IOSurface, CoreGraphics, Foundation, CoreText and CoreFoundation frameworks, libc++, libz, libbz2, libiconv and libhvf | The renderer the iOS and tvOS apps draw with |
| `SHA256SUMS` | Every file's SHA-256 | |

The release notes list the pinned version of each source. Each package's `licenses/index.json` lists its libraries with their pins and licence files, for the apps' licence pages.

On Linux, libmpv has no X11 or Wayland code: it decodes with VA-API through the GPU's render node, which an app passes to the render API as `MPV_RENDER_PARAM_DRM_DISPLAY_V2` with `render_fd` set. Its TLS is Mbed TLS, which needs `tls-ca-file` pointed at the system's certificates.

On iOS and tvOS, ANGLE's own Metal shaders are compiled into its library, so nothing ships beside it. It offers OpenGL ES 3.0 on Apple GPUs from the A11 on and in the simulators, and only 2.0 on the A8 and A10X of the Apple TV HD and the first Apple TV 4K. libass finds the system's fonts through CoreText.

## Layout

| Path | What it holds |
| --- | --- |
| `sources.sh` | Every pin: a release version where the project publishes archives, otherwise a commit |
| `recipes/<library>.sh` | How each library builds, with its options per platform |
| `patches/<library>/*.patch` | Our changes to a library we don't fork, applied to its source in name order |
| `scripts/<platform>.sh` | A platform's toolchain, architectures, which library needs which, and how its release file is packaged |
| `build.sh` | Builds a platform for one architecture |
| `android/` | The Gradle project the AAR is built with |
| `docker/` | A container with the tools for the Android, Windows and Linux builds |

## Building

```sh
./build.sh <platform> <arch> [library]
```

For example `./build.sh windows x86_64` writes `out/libs-windows-x86_64.zip`. With a library, it builds only that library and what it needs, without packaging. Sources go in `deps/`, fetched again when their pins or patches change, toolchains in `sdk/` and each build in `prefix/<platform>-<arch>/`. A library is rebuilt only when its recipe, pin, patches, toolchain or one of the libraries it needs has changed, so a second run after a small change is quick; `--clean` starts its build folders over.

- **Android and Windows** build on Linux, which needs autotools, pkg-config, meson, ninja, nasm, CMake and Python 3. The build downloads the Android SDK and NDK or [llvm-mingw](https://github.com/mstorsjo/llvm-mingw) itself. Android also needs Java 21 and Rust. `docker/build.sh android arm64` runs a build in a container that has everything.
- **Linux** builds on Ubuntu 24.04 for its own architecture, with those tools, GCC, patchelf, hwdata and the development packages of libva, libdrm, EGL, PulseAudio, ALSA and fontconfig. CI builds in a bare `ubuntu:24.04` container, so nothing else on the machine gets linked in.
- **linux-softfp** builds on Linux with those tools, CMake and binutils for `arm-linux-gnueabihf`. The build downloads [Zig](https://ziglang.org) itself, whose Clang links against glibc 2.17.
- **macOS** builds on a Mac with Xcode, Rust, CMake, Python 3, [cargo-c](https://github.com/lu-zero/cargo-c) and Homebrew's autoconf, automake, libtool, pkg-config, meson, ninja, nasm, gnu-sed and coreutils.
- **iOS and tvOS** build on a Mac with Xcode, Python 3 and those Homebrew tools. The build downloads Xcode's Metal toolchain itself when it's missing. Their architectures are slices, `arm64` for devices and `arm64-simulator` and `x86_64-simulator` for the simulators, and the package holds every slice built so far.

CI builds each platform and architecture in its own job, iOS's and tvOS's slices together, and keeps each build's prefix in the cache, so a release rebuilds only what changed.

## Our changes

[AIOStreams/mpv](https://github.com/AIOStreams/mpv), [AIOStreams/FFmpeg](https://github.com/AIOStreams/FFmpeg) and [AIOStreams/libass](https://github.com/AIOStreams/libass) each have an `aiostreams` branch: the upstream commit we build on, with our changes as commits. `sources.sh` pins the branch's commit, which a tag (`aiostreams-<date>`) keeps whatever happens to the branch later. Moving to a newer upstream means rebasing the branch, tagging it and changing the pin.

| Fork | Changes |
| --- | --- |
| mpv | [edde746](https://github.com/edde746)'s MPVKit patches: a MoltenVK context for `gpu-next` on macOS, an AVFoundation video output that hands frames to the system's compositor, with HDR, Dolby Vision and picture in picture, passthrough through AVFoundation's audio output, and hardware decoding that waits out a burst of decode errors before falling back to software; options that change the OSD or subtitles, such as `sub-pos` set every display frame to slide subtitles above an app's controls, show at once while playing rather than with the next video frame; and subtitles over PQ video drawn in its colour space, text at `sub-hdr-peak` and pictures capped at `image-subs-hdr-peak`, so they are tone mapped with the video and sit at its levels on SDR and HDR screens alike |
| FFmpeg | NEON 10-bit HEVC intra prediction on aarch64; decoding that starts at an open-GOP keyframe no longer fills a frame for each reference only skipped pictures use; `skip_loop_filter` for dav1d; and edde746's VideoToolbox patches for Dolby Vision on macOS: profile 7 converted to 8.1 with libdovi, its RPUs and HDR tags kept, and a plain HEVC session when the Dolby Vision one fails |
| libass | Faster parsing and shaping: integers without `strtoll`, short decimals with one division, FriBidi skipped for left-to-right paragraphs and HarfBuzz's results cached; a default bitmap cache that shrinks with the frame and grows back while evicted bitmaps keep returning; shadows shifted a row at a time; and rendering on helper threads, with caches and fonts shared between them. Frames predicted to take more than 16 ms use as few helpers as bring them under it, and `ass_set_threads()` sets the most, by default one per processor up to 8; and caches kept when only the line position moves or the same override style is set again. Events are rendered once and reused for as long as they look the same, frames skip blocks of events they fall outside, and events reshaping under a vector clip only rasterise the part the clip shows; override tags are parsed once per distinct block; characters no font has are remembered, and each image carries the id of its cached bitmap (`cache_id`) for a player to key its own copies on; `ass_set_font_fallback()` lets the app name a font for characters neither the known fonts nor the font provider have. NEON for 32-bit ARM, and SIMD outline fixing and shifting on x86 and aarch64. Curves are flattened to 3/8 of a pixel instead of 1/4, which draws differently only by a level or two on some edge pixels; nothing else changes what libass draws |

edde746's commits are from [MPVKit](https://github.com/edde746/MPVKit) at `b9e88e8`, rebased onto our pins, and keep their author. They are licensed under the GPL-3.0-only, © edde746, as `LICENSE.MPVKit` in each fork says. Two of the FFmpeg patches are left out: one only builds for Mac Catalyst, and FFmpeg has the other already.

Libraries we don't fork take our changes from `patches`:

| Patch | Change |
| --- | --- |
| `freetype2/hvf-tvos-availability.patch` | FreeType's HVF driver, which draws Apple's PingFang, checks the tvOS version before calling Apple's HVF library, as it does on macOS and iOS |

## The Android library

The AAR is a library version of [mpv-android](https://github.com/mpv-android/mpv-android), from [abdallahmehiz](https://github.com/abdallahmehiz)'s, made for [mpvKt](https://github.com/abdallahmehiz/mpvKt). Beside libmpv it has:

- **Several mpv instances** at once, each independent
- **`mpv_node`** values for properties and commands
- **DASH** playback
- **FFmpeg's audio decoders and encoders**, through `AudioDecoder` and `AudioEncoder`, for a player that handles sound itself

It needs `androidx.core` and `kotlinx-coroutines-android` beside it.

### Using BaseMPVView

`BaseMPVView` attaches its surface to the `MPV` you give it:

```kotlin
val playerView = BaseMPVView(context, null)
playerView.mpv = MPV(context) { it.setOptionString("hwdec", "auto") }
playerView.mpv?.command("loadfile", "/path/to/video.mp4")
```

### Using MPV directly

```kotlin
// preInit runs before mpv initializes, which is when it reads options such as its config
val mpv = MPV(context) {
    it.setOptionString("config", "yes")
    it.setOptionString("config-dir", configDir)
}

mpv.attachSurface(surface)
mpv.command("loadfile", "/path/to/video.mp4")

// properties
val paused: Boolean? = mpv.prop["pause"]
mpv.prop["pause"] = false

// nodes
val node: MPVNode? = mpv.getPropertyNode("track-list")
mpv.setPropertyNode("chapter-list", myCustomChaptersList)

// properties as Kotlin flows
val pauseState: StateFlow<Boolean?> = mpv.propFlow["pause"]

mpv.detachSurface()
mpv.close()
```

### FFmpeg's audio decoders and encoders

`AudioDecoder` decodes packets with one of FFmpeg's decoders into interleaved 16-bit or float samples, and `AudioEncoder` encodes interleaved float samples, for example to AC-3 for a receiver that decodes it. Both take direct `ByteBuffer`s:

```kotlin
// DTS, which the device can't decode, into float samples
AudioDecoder("dca", extraData = null, sampleRate = 48000, channels = 6, float = true).use { decoder ->
    // The packet's buffer needs AudioDecoder.inputPadding spare bytes past its end
    val size = decoder.decode(packet, packetSize)
    if (size > 0) decoder.read(samples)
}

// 5.1 sound to AC-3, encoder.frameSize frames at a time
AudioEncoder("ac3", "5.1", sampleRate = 48000, bitRate = 640_000).use { encoder ->
    val packetSize = encoder.encode(frame, packet)
}
```

`AudioDecoder.has(codec)` and `AudioEncoder.has(codec)` say whether this build of FFmpeg has one.

## Licence

The build scripts and the Android library's own code are under the MIT licence in `LICENSE`, from mpv-android. Each library keeps its own: mpv is GPL-2.0-or-later and FFmpeg is built with its GPL-3.0 parts, so a release's libmpv as a whole is under the GPL-3.0.
