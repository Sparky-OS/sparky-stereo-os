# An independent Plasma add-on packaged unchanged from its release tag

## Identify what already ships

Read the author's latest stable release, tag and distribution terms.
Compare the commit behind the tag with the checkout and record the tree too.
An annotated tag has its own object ID.
Use the commit it points to when comparing it with the release record.

```sh
git rev-parse "$tag^{commit}" "$tag^{tree}"
git status --porcelain --untracked-files=all
jq '{id:.KPlugin.Id, version:.KPlugin.Version, license:.KPlugin.License,
     type:.KPackageStructure, minimum:."X-Plasma-API-Minimum-Version"}' "$metadata"
```

Set `metadata` to the release's `metadata.json` or `package/metadata.json`.
In the testing guest, record the signed index date, run `apt-cache policy "$name"` and search descriptions with `apt-cache search "$pattern"`.
Check the exact plugin ID across the distribution's Contents indexes, including architecture-independent files.
Search both the source tree and the unpacked candidate packages, including the app center's page scripts.
Read a submodule at the commit recorded by the parent tree.

| KPackageStructure | System location under /usr/share/plasma | Session check |
| --- | --- | --- |
| Plasma/Applet | `plasmoids/<KPlugin.Id>/` | Add to the intended containment. For a panel, capture the same panel before and after applying a preset. For a desktop widget, open it and verify its content, such as a fixed city's forecast or the drawn globe. |
| Plasma/Wallpaper | `wallpapers/<KPlugin.Id>/` | Choose it on the desktop and verify that its engine renders the selected scene. |

**A search for the name finds a package, but the original is still absent.**
The renamed Advanced Weather Widget and the original use different IDs.
Compare the installed metadata with the tag using `dpkg-deb -x "$deb" "$empty_dir"` and the query above.
Also search compiled plugins under `qt6/plugins/plasma/applets/`.
A search limited to metadata files misses KDE's Weather Report, which provides a useful positive control as `org.kde.plasma.weather.so`.

**The project declares a free licence but the payload includes other terms.**
Check the files the install rule takes, including artwork, shader headers, data and prebuilt modules.
At [Shader Wallpaper v4.2.4](https://github.com/y4my4my4m/kde-shader-wallpaper/blob/v4.2.4/package/contents/ui/Shaders/Warping_Procedural1.frag#L4-L13), a bundled shader expressly forbids distribution.
Stop an unchanged package there and record the path and restriction.
For bundled binaries, locate the corresponding source and build instructions before distribution.

## Preserve and check the release

1. Pin the commit and tree in the recipe, refuse a mismatch and build from a clean export.
   Keep the release intact and run the author's translation build in a separate work tree.
   Inspect CMake options for components disabled by default.
   For example, [Panel Colorizer](https://github.com/luisbocanegra/plasma-panel-colorizer/blob/v8.3.0/CMakeLists.txt) needs both `INSTALL_PLASMOID` and `BUILD_PLUGIN` enabled to install the widget with its native blur plugin.
2. List static imports with `git grep -hE '^[[:space:]]*import[[:space:]]+' -- '*.qml'`.
   Inspect loaders, inline QML, helpers and command invocations too.
   Separate test imports and local modules from runtime requirements.
   Map each external URI to its installed `qmldir` with the Contents index, check ownership with `dpkg-query -S` and confirm the candidate with `apt-cache policy`.
   Check the tools called for a feature even when the main view loads without them.
3. Compare the staged file list with the author's install tree, including catalogues and native modules.
   Test in a clean Plasma session in English and a second language.
   Capture a 2D control and both eyes on a 3D output, check the log for import failures and record what each view actually shows.
   Verify upgrade, package integrity and removal in the disposable guest.

## Diagnose the picture

* A visible globe can still be a flat image. On a virtual stereo output, record the active mode and both eyes with ScreenShot2. Compare several textured regions after horizontal alignment. If one displacement makes every region identical, report the plane shift. The [RadioGlobe globe](https://github.com/rcspam/radioglobe/tree/v0.3.1) drew its boundaries without a station connection. Its two views matched exactly after one translation.
* A new panel colour does not exercise a native extension. Check the QML install path, the session log for a missing plugin and a feature that imports it. Keep the release test separate from any patched diagnostic run.
* An undefined symbol in kscreen-doctor can come from mixing releases. Compare the installed libkf6screen SONAME and package version with libkscreen-bin and kscreen in the same archive. Use the matching library before reading the active mode.

## Prove the payload in an installed guest

Keep the tag checkout clean. Generate the source package from a verified archive in a separate directory and use `dpkg-source -x` on the resulting descriptor for the binary build. For the first upload, `dpkg-buildpackage -S -sa -us -uc` includes the original tarball in the source changes file. For Panel Colorizer v8.3.0, run `python3 ./kpac i18n --no-merge` in that extracted tree. Compare all tracked files under the applet root with the installed bytes or their exact readable copies in the matching Lean Code companion. Check the generated MO files separately.

A pin can select the right candidate while the image retains an older or differently versioned installed package. Compare `apt-cache policy base-files` with `dpkg-query -W base-files` and check all overlapping package names against the signed edition index. Explicitly install the pinned candidate when preparing that disposable guest. Keep the signed indexes and the pool files they identify for the offline build.

A clean-looking verification after `dpkg --unpack` can cover zero manifests. Require the configured state, the expected version and the manifest count as well as zero problems. For two installed runtime packages, run

```sh
dpkg-query -W -f='${Package} ${Status} ${Version}\n' plasma-widget-panel-colorizer plasma-widget-radioglobe
dpkg-stereo --verify plasma-widget-panel-colorizer plasma-widget-radioglobe
```

Expect `install ok installed` for each and two checked manifests. Test the upgrade from a lower Debian revision in a separate disposable guest. Save the package file lists before purge and check every regular file and link for leftovers. Compare the package set and unrelated files against the guest before the test.
