# A 2D game's stacked board at depth

Checked against KMahjongg 26.08.3 and Stereo KWin 6.7.4 +stereo3d68 on 2026-11-28.
ORDER 444 verified the KMahjongg board against ScreenShot2 captures on llvmpipe and NVIDIA zink.

## Trace the board before adding stereo

1. Find the widget that owns the viewport, the object that knows the level of a piece and the code that decides what a click hits.
   In KMahjongg, search `src/gameview.cpp` for `updateItemsPosition`, `src/gameitem.cpp` for `GameItem::paint` and `src/gamescene.cpp` for `GameScene::mousePressEvent`. [KMahjongg v26.08.3](https://invent.kde.org/games/kmahjongg/-/tree/v26.08.3/src)
2. Find out what the next game can reuse.
   Libkmahjongg gives KMahjongg and KShisen the tile images and the theme's offsets.
   KMahjongg uses a graphics scene and KShisen paints directly in a widget.
   Libkdegames supplies the clock to KMahjongg and has other games that draw with its renderer.
   Its opt-in graphics-view renderer now paints or hits the items at each caller's layer offsets. [Libkmahjongg v26.04.0](https://invent.kde.org/games/libkmahjongg/-/tree/v26.04.0/src), [Libkdegames v26.08.3](https://invent.kde.org/games/libkdegames/-/tree/v26.08.3/src)
3. Trace the compositor's transform from `WorkspaceScene::paintWindow` through the item renderer's root transform and child items.
   Read the protocol events that reach the board, then trace the cursor separately via `StereoDepth::pointerDepth`, `WorkspaceScene::paintOverlay` and `Window::inputTransformation`.
   Do this before treating a nominal shift in the board buffer as a measured shift on the output.

## Render one board surface

- Make the board one declared full side-by-side area using [the window recipe](../SKILL.md#the-pattern-that-works-on-wayland).
  Window controls continue through their normal widget path.
- Use one game state and the pieces' existing 2D drawing and occlusion order.
  Shift each piece horizontally per eye as a unit, with its face, shadow and selection together.
  In the active window the ground takes the wallpaper's sunk depth and the original complete stack fixes the steps to the popped limit.
  As a layer empties, the lower layers keep their steps and the visible top moves down.
  Use the display's limits via [the shared conversion](../../native-linux/references/one-separation-one-place.md).
- A shared, opt-in graphics-view renderer can consume ordered items and their depth.
  The game supplies the board's levels and its rules for transparent shadows and selectable tiles.
  The normal view, hit-test path and theme size are the 2D controls.
- Use the same transformed piece shapes and paint order to hit-test the reference eye.
  Check the compositor cursor hotspot at a piece edge and a boundary between layers as well as at the middle of a tile.
  Match the result to a real selection.
- Capture both eyes at the shipped limits and at a second pair of limits.
  Check the complete pile, each layer's shift, a lowered pile, the empty board and the 2D control.
  Also capture the board as its parent window changes depth.

## Traps found while implementing and measuring

**The background window changes the board's absolute disparity.**
The declared child's geometry inherits the parent window's per-eye translation.
Following the child's depth reports the selected output's limits, width and awake state.
The app defines each board layer against its own window's plane and leaves the window translation to Stereo KWin.
The board keeps its stereo content while the window sleeps. The ordinary controls follow the desktop's existing stacking rule.
Found by tracing the root transform into both branches of the child walk and measuring both eyes with KMines focused.
At 1920 logical pixels for each eye, the ground and the full pile's top measure −10 and +4 while active.
Subtract the first inactive window's measured −2 px disparity to recover those same relative values.

**The hotspot has one logical position and the tiles have two painted positions.**
Stereo KWin paints its pointer at the depth of the window beneath it.
In the game, take the left eye as the input reference and transform the viewport point through the same item offsets and stacking order as the left-eye painter.
Resolve the game's transparent tile shadows and apply its normal selection rules.
Found by tracing the cursor and the Qt Graphics View lookup separately. Verify with a real click on an exposed face and compare the selected area in both eyes.

**A Wayland board covers part of the title bar or leaves a strip of the flat view.**
The game viewport's coordinates start in the Qt window's content rectangle while the subsurface position starts at its native surface origin.
Add `QWaylandWindow::clientSideMargins().topLeft()` to the viewport's position in the window.
Found by comparing the output with the same window's ordinary 2D route and inspecting Wayland's `set_position` request.

**A stereo-capable session starts in 2D despite advertising the needed protocol.**
`stereo_depth_limits_supported_wayland()` returns a readiness boolean, and libstereo-declare receives its registry event asynchronously on the main queue.
Read the protocol version from the registry separately and give the declaration library a bounded wait to become ready before showing the fallback.
Found by comparing the application's flat state with the registry event and the library's return value.

**A plain 2D screen sees a new status message or extra menu items.**
The first brief treated a 2D display as a failed stereo request, and the review caught the added notice in the status bar.
Read the output mode before testing for the declaration interface.
The normal 2D path uses the published game's view, status bar and menus.
Hide the stereo actions while the window is on a plain 2D output.
Compare the whole window at the same game-clock value and open View to compare its popup.

**A stereo output loses the declaration interface.**
The output mode still requests 3D, and the game can no longer deliver the pair.
Show the translated failure sentence once for that failure while the ordinary board stays usable.
In the rig, remove the declaration global from the compositor's registry and leave the stereo output mode selected.
Record the global's absence, compare both eyes to the flat board, and record the status-bar call and the displayed sentence.

**A boolean output-mode signal fails to compile in the generated Qt metaobject.**
Qt emits `QMetaType::Bool` for the signal argument.
The X11 headers reached through libstereo-declare define `Bool` as a macro.
Undefine it after the include, beside the other X11 macro guards.
Found in the package build's diagnostic pointing to the generated `moc_stereoboard.cpp`.
