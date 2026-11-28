# A 2D game's stacked board at depth

Checked against KMahjongg 26.08.3 and Stereo KWin 6.7.4 +stereo3d68 on 2026-11-28.
This is a source audit and geometry check from ORDER 444.

## Trace the board before adding stereo

1. Find the widget that owns the viewport, the object that knows the level of a piece and the code that decides what a click hits.
   In KMahjongg, search `src/gameview.cpp` for `updateItemsPosition`, `src/gameitem.cpp` for `GameItem::paint` and `src/gamescene.cpp` for `GameScene::mousePressEvent`. [KMahjongg v26.08.3](https://invent.kde.org/games/kmahjongg/-/tree/v26.08.3/src)
2. Find out what the next game can reuse.
   Libkmahjongg gives KMahjongg and KShisen the tile images and the theme's offsets.
   KMahjongg uses a graphics scene and KShisen paints directly in a widget.
   Libkdegames supplies the clock to KMahjongg and has other games that draw with its renderer.
   Its renderer never sees KMahjongg's board layers. [Libkmahjongg v26.04.0](https://invent.kde.org/games/libkmahjongg/-/tree/v26.04.0/src), [Libkdegames v26.08.3](https://invent.kde.org/games/libkdegames/-/tree/v26.08.3/src)
3. Trace the compositor's transform from `WorkspaceScene::paintWindow` through the item renderer's root transform and child items.
   Read the protocol events that reach the board, then trace the cursor separately via `StereoDepth::pointerDepth`, `WorkspaceScene::paintOverlay` and `Window::inputTransformation`.
   Do this before treating a nominal shift in the board buffer as a measured shift on the output.

## Rendering design to verify

- Make the board one declared full side-by-side area using [the window recipe](../SKILL.md#the-pattern-that-works-on-wayland).
  Window controls continue through their normal widget path.
- Use one game state and the pieces' existing 2D drawing and occlusion order.
  Shift each piece horizontally per eye as a unit, with its face, shadow and selection together.
  The ground takes the wallpaper's sunk depth and the original complete stack fixes the steps to the popped limit.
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

## Traps found in the source audit

**The board slips behind the wallpaper when another window takes focus.**
The declared child's geometry inherits the parent window's per-eye translation.
Its declaration selects the source half, and the published protocol's `set_place` applies to popups.
Following a subsurface's depth reports the selected output's limits, width and awake state, with no current parent translation.
Found by tracing the root transform into both branches of the item renderer's child walk and evaluating the two shifts.
With a 1920-wide reference output and limits of 10 sunk and 4 popped, a board buffer placed at −10 and +4 becomes −12 and +2 in the first inactive window.
The correction requires either a compositor route for an absolute board plane or a design decision to change how the board follows the window.
Verify any correction with the same board while active, inactive and kept above.

**The same hotspot points at empty space in one eye and a tile in the other.**
Stereo KWin paints its pointer in both eyes at the depth of the window beneath it.
The tile shifts within that window, independently of the pointer, and Wayland input carries one logical position.
Found by applying the published shift split to two adjacent opaque rectangles at different depths.
Before implementing an input correction, establish which eye or cursor geometry owns selection.
Verify the decision at the ambiguous edge against both captures and the selected tile.
