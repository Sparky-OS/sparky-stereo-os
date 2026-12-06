# A development package imports a library its dependencies did not install

A core limit of exactly 1 suppresses the piped core helper; a zero limit does not, as the [crash trap](../../stereo-proof-rig/SKILL.md#traps-that-fooled-us) explains.

Symptom: installing a development package succeeds, then `find_package(... REQUIRED)` fails because an imported target references a missing library, or generating a consumer fails because an exported include directory is absent.
The package's own build can still pass: its build dependencies and staging tree contain files a clean consumer never receives.

## Working recipe

1. Compare the signed published package and its source with the newest authored recipe before editing.
   Read the real installed Config.cmake, Targets.cmake and configuration-specific target files.
   Map every imported library, header directory and linker symlink to its binary package.
   A runtime dependency generated from ELF linkage does not supply a sibling's development headers or unversioned linker symlink.
2. Start a clean Debian testing container, pinned by amd64 digest, with the edition's signed repository, deb-multimedia and the edition's pins as [the repository reference](repository.md) describes.
   Mount the HTTPS-only apt helper and CA bundle as required by the build tools, run the helper first, and set `--ulimit core=1`.
   Install build tools and only the development package under investigation as the explicit stereo root:

   ```sh
   sh /run/https-only-apt.sh
   export DEBIAN_FRONTEND=noninteractive
   apt-get -y -o APT::Update::Error-Mode=any update
   apt-cache policy libstereo-layer-dev libstereo-av-dev libstereo-dibr-dev libstereo-policy-dev
   apt-get -y --no-install-recommends install cmake g++ make libstereo-layer-dev
   dpkg-query -W 'libstereo-*'
   ```

   Keep the candidate origins and installed package list.
   Do not preinstall the sibling development packages: that masks the defect.
3. As an unprivileged container user, configure and build a consumer using the installed package, outside its library's build tree.
   These are three functional CMake lines plus the minimum version and project declarations:

   ```cmake
   cmake_minimum_required(VERSION 3.25)
   project(consumer LANGUAGES CXX)
   find_package(StereoLayer REQUIRED)
   add_executable(consumer main.cpp)
   target_link_libraries(consumer PRIVATE Stereo::Layer)
   ```

   A small main must call an installed library symbol; an empty main does not prove linking.
   For example, this headless consumer checks the dimensions and contents of both native eye images:

   ```cpp
   #include <picture.h>

   int main()
   {
       QImage packed(4, 1, QImage::Format_RGB32);
       packed.setPixelColor(0, 0, Qt::red);
       packed.setPixelColor(1, 0, Qt::red);
       packed.setPixelColor(2, 0, Qt::blue);
       packed.setPixelColor(3, 0, Qt::blue);
       auto p = Stereo::Picture::fromPackedImage(packed, Stereo::Picture::Layout::SideBySide, Stereo::Picture::EyeOrder::LeftFirst);
       if (p.left.size() != QSize(2, 1) || p.right.size() != QSize(2, 1))
           return 1;
       return p.left.pixelColor(0, 0) != QColor(Qt::red) || p.right.pixelColor(0, 0) != QColor(Qt::blue);
   }
   ```

   ```sh
   cmake -S consumer -B consumer-build
   cmake --build consumer-build --parallel 4
   ./consumer-build/consumer
   ```

   Retain the original failure and its exit code before changing packaging.
   Also link consumers through the sibling targets if they are part of the same installed export, so missing header directories cannot escape the check.
4. Add the required sibling development packages to the owning development package's **Depends**.
   Use the matching binary version for a cohort built together whose export names exact versioned libraries.
   Locate the authoritative control file: a source generator may copy debian/ from the library repository while an older recipe remains in the build repository.
   Bump the Debian revision for a packaging-only change and build the whole cohort from one source descriptor.
5. Expose the rebuilt packages through a disposable local apt repository with the edition Origin, then simulate **only the development root**, for example `apt-get -s --no-install-recommends install libstereo-layer-dev=VERSION`.
   Read every Inst line and confirm the new development root, sibling development packages and matching runtimes are selected at the candidate version; require no Remv lines.
   Install that same request into the original failing container and rerun the unchanged consumer in a new build directory.
   Keep configure, build and execution exit codes.
   Ordinary local test packages still need the edition's Lean Code preparation and release qualification before publication.
6. Keep a package test whose Depends names the development root and build tools explicitly.
   Using `Depends: @` installs every binary from the source and can hide missing sibling dependencies.

## The stereo-layer case

Found by comparing the published 1.17.1-1+lc1 binaries and generated exports with the 1.17.3-1 authored packaging.
The export imports Stereo::Layer, Stereo::Av, Stereo::Dibr and Stereo::Policy together.
Their development payloads belong to libstereo-layer-dev, libstereo-av-dev, libstereo-dibr-dev and libstereo-policy-dev respectively.
Policy-dev was already required; av-dev and dibr-dev were missing.
The clean configure failed because Stereo::Av referenced the absent libstereo-av.so.1.17.1.
The Dibr runtime arrived through layer1, but its development headers and linker symlink did not.

The fix adds exact-version av-dev and dibr-dev Depends and advances the Debian revision to 1.17.3-2.
The installed consumer then configures, links and runs with the existing config template.
All eight runtime and development packages are selected automatically by the single layer-dev request.

These siblings share one CMake export and provide pkg-config files, not standalone CMake package configs.
Do not invent find_dependency calls for them or make their targets optional.
For an actual external CMake package dependency, [CMakeFindDependencyMacro](https://cmake.org/cmake/help/latest/module/CMakeFindDependencyMacro.html) provides dependency discovery and propagates failure to the caller.
The [CMake importing and exporting guide](https://cmake.org/cmake/help/latest/guide/importing-exporting/index.html) describes the exported locations and usage requirements a consumer needs.

## The kwin-dev case

Found on 2026-12-05 when a KWin effect package was built against the installed kwin-dev of KWin 6.7.4 (the edition's +stereo3d71; Debian's 4:6.7.4-2 has the same Depends).
KWinConfig.cmake runs `find_dependency` for ECM, Qt6Core, Qt6Gui, Qt6Quick, KF6Config, KF6CoreAddons, KF6WindowSystem, Wayland (Server), epoxy, Libdrm and Vulkan.
Its targets link Qt6::DBus, Qt6::Quick, Qt6::Widgets, Wayland::Server, KF6::ConfigCore, KF6::CoreAddons, KF6::WindowSystem, epoxy::epoxy, Libdrm::Libdrm and Vulkan::Vulkan.
The consumer that finds only KWin (`find_package(KWin REQUIRED)`, `target_link_libraries(... KWin::kwin)`), with kwin-dev, cmake, g++ and make installed:

1. Fails at `find_dependency(ECM)`: kwin-dev does not depend on extra-cmake-modules.
2. With extra-cmake-modules and libdrm-dev added: "The link interface of target "KWin::kwin" contains: Qt6::Widgets but the target was not found".
   The template never finds Qt6Widgets or Qt6DBus, which qt6-base-dev installs.
3. With both packages, and `find_dependency(Qt6Widgets ...)` and `find_dependency(Qt6DBus ...)` added to the installed config, it configures, builds and runs.

So the fix has two owners: kwin-dev's Depends (extra-cmake-modules, libdrm-dev), and upstream's KWinConfig.cmake.in (the two Qt components).
Unlike the stereo-layer siblings, these are external CMake packages with their own configs, so `find_dependency` is the right call.
Upstream added the same kind of line for Wayland::Server, epoxy, Libdrm and Vulkan, one at a time, by Vlad Zahorodnii, Joshua Goins, Devin Lin and Antonio Rojas (the history of KWinConfig.cmake.in, read on 2026-12-05; none for the two Qt components, and no merge request).
Two things hide the gaps: a consumer that finds Qt6 Widgets and DBus itself, as most KDE programs do, and a build image that already has libdrm-dev for another reason.
Only the consumer that finds nothing but KWin shows them.

Fixed in KWin 4:6.7.4-2+stereo3d72+lc1 (row 1097): kwin-dev Depends `extra-cmake-modules (>= 6.26.0~)` and `libdrm-dev (>= 2.4.118~)` (both were already Build-Depends, so the floors are the build's own), and the patch `r1097-0001` adds the two `find_dependency` lines to KWinConfig.cmake.in.
Proved with the same consumer in a fresh debian:testing container with the published round pinned and only cmake, g++, make and KWin's four binaries named: +71 exits 1 at `find_dependency(ECM)`, +72 configures (exit 0).
What remains, not a failure: ECM's FindWayland warns "Could not find wayland.xml" because pkg-config is not installed, so a consumer that generates Wayland protocol code needs pkgconf of its own.

- **Symptom:** the consumer configures and builds, then exits 139.
  **Cause:** the libkwin function it called reads KWin's global options, which exist only inside a KWin process.
  **Fix:** take the function's address instead of calling it; the loader still resolves the symbol from the installed library.
- **Symptom:** the owning package cannot change, because its source is staged by hash.
  **Fix:** the consumer names the missing package in its own Build-Depends, with the reason in its changelog, and the owning package's fix goes into its next successor.
