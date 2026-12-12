# KDE games through libkdegames

## Find the board

1. Read `apt-cache show kdegames` on Debian testing, including Recommends.
   Record the selected versions with `apt-cache policy` and the sources with `dpkg-query -W`.
   For each edition build check the published Sources index, the source package's patch series and changelog before comparing the recipe.
2. Follow the main window's central widget to the scene and the routine which identifies a piece under the pointer.
   Look for `QGraphicsView`, `QQuickWidget`, a widget's `paintEvent` and `QOpenGLWidget` separately.
   [KGameRenderer](https://invent.kde.org/games/libkdegames/-/tree/v26.08.3/src) provides artwork to several of these routes.
   Its presence says nothing about which item owns a layer.
3. Start each game in a fresh [proof rig](../../stereo-proof-rig/SKILL.md) on a virtual stereo output.
   Check the selected mode, KWin's active window, both ScreenShot2 views and the Wayland objects carrying `set_content`.
   Compare a patch on an identifiable piece separately from the title, toolbar, message and ground.
   Mark welcome pages and dialogs as such.
   Repeat the measurement with the published packages and on a 2D output.

## One layer of pieces

Follow [the stacked board](stacked-game-board.md) for the original complete stack and for a game which already supplies several levels.
For one layer, call `KGameGraphicsViewRenderer::attachBoard` once after putting the view in its main window.
Its Board argument supplies two callbacks.

* `isPiece` tests the game's actual item or state.
  The renderer walks the parents too, so one answer covers the face, highlight and decorations.
  In [KMines](https://invent.kde.org/games/kmines/-/tree/v26.08.2/src) a covered CellItem is a piece and a revealed cell belongs to the ground.
  In [KDiamond](https://invent.kde.org/games/kdiamond/-/tree/v26.08.2/src) Diamond includes the selection marker.
  In [Klickety](https://invent.kde.org/games/klickety/-/tree/v26.08.3/src) Piece owns its highlighter and its boundary lines.
* `paintGround` calls the current scene's background painter.
  Leave this callback empty for a scene with a background brush like KMines.
  Use a live scene lookup for games which replace the scene on a new game.

The board occupies one declared child surface.
The ground uses the sunk limit and the single piece layer uses the popped limit.
The last piece disappearing leaves only the ground.
For a real 3D scene use [two cameras](../../stereo-two-cameras/SKILL.md).
For Qt Quick use the item's own depth route.
Controls retain their normal drawing and the three board options appear only on a stereo output.

## A preview or a score inside the scene

Use the three-argument overload of `attachBoard` when the scene also contains information which belongs at the screen.
The third argument is a predicate on a const graphics item.
A match takes the message layer, as a KGamePopupItem does.
The renderer checks each item and then its parents.
Keep the original two-argument symbol and Board layout for programs already using the library.

| Game | Ground | Pieces | Screen |
| --- | --- | --- | --- |
| [KAtomic](https://invent.kde.org/games/katomic/-/tree/v26.08.3/src) | Background brush and maze walls | FieldItem | MoleculePreviewItem |
| [KLines](https://invent.kde.org/games/klines/-/tree/v26.08.3/src) | The scene's tray painter | BallItem | PreviewItem |
| [Killbots](https://invent.kde.org/games/killbots/-/tree/v26.08.3/src) | Grid and room | Sprite | NumericDisplayItem |
| [Kapman](https://invent.kde.org/games/kapman/-/tree/v26.08.3/src) | MazeItem and the black view brush | ElementItem, including characters, pills and bonuses | QGraphicsTextItem |
| [Bovo](https://invent.kde.org/games/bovo/-/tree/v26.08.3/src) | Theme background and grid | Marks, hints and move markers | Window controls |
| [Skladnik](https://invent.kde.org/games/skladnik/-/tree/v26.08.3/src) | Walls, floor, targets and background | Player and boxes | SimpleTextItem |
| [KGoldrunner](https://invent.kde.org/games/kgoldrunner/-/tree/v26.08.2/src) | Set, bricks including dug bricks, ladders and frame | Hero, enemies and gold | Title, lives, score, hint and replay labels |
| [Granatier](https://invent.kde.org/games/granatier/-/tree/v26.08.2/src) | Arena, fixed walls and background | Players, destructible blocks, bonuses, bombs and explosions | Timer, arena name, sidebar and overlay |
| [KBlocks](https://invent.kde.org/games/kblocks/-/tree/v26.08.3/src) | SVG background and playfield frame | Field cells | Next piece, messages and status bar |
| [KSquares](https://invent.kde.org/games/ksquares/-/tree/v26.08.3/src) | Background brush, dots and dotted guides | Played lines, line indicators, highlights and claimed squares | Player status and controls |

**A dug brick lifts with the runner while a nugget stays behind.**
Check the arguments of KGrRenderer::getTileItem and getSpriteItem.
A nugget is a tile, and the game animates a brick with the same sprite class as the actors.
Mark HERO, ENEMY and NUGGET at both creation sites and read the mark from the board callback.
One check on the runner and another on a nugget cover both factories.

**A player's portrait moves inside the scoreboard.**
Look at the icons as well as the text in Granatier's ready screen.
InfoSidebar reuses the artwork of players and bonuses through ordinary KGameRenderedItem instances.
The timer, sidebar background and arena name begin the game's information levels in scene order.
Use that boundary to include every icon, dimming rectangle and score star in the screen layer.
The scene order selects a role. Display Settings supplies the actual shifts.

**An empty field passes a whole-window difference test.**
In KBlocks the style already draws the difficulty selector differently in each eye.
Start a single game with a known deal, pause before the first drop and let the notification fade.
Check the published field between the toolbar and the score strip. Compare each strip separately against the published eyes.
Read the area stored in each KBlocksSvgItem to distinguish the live field from the preview.
Test both and a fixed edge of the well.
The enclosing graphics group contains all three.

**The guides follow the played lines.**
KSquares draws both as QGraphicsLineItem.
Check the pen style when classifying them.
The dotted guides belong with the fixed dots and the solid indicator belongs with the player's line.
Use Quick Start to obtain actual played edges, then enlarge the board to isolate a vertical edge from the adjoining dots.

**The measured shifts pass but a pale strip appears at the edge.**
Look at the full left and right pictures, including the margins.
The scene rectangle may cover only a fitted board or stop at the window edge before the ground moves.
KGoldrunner and KSquares use the live scene brush over the painter's clip bounds.
For KBlocks the original SVG painter needs one rectangle covering the viewport and the additional width exposed by the shift.
Map the viewport into scene coordinates, then pad both sides by the horizontal distance between the viewport centre and the centre of the shifted clip.
This gives both eyes identical SVG geometry.
Using the shifted clip itself as the SVG bounds would cancel the background disparity.
Check the texture near both margins after aligning the two eyes by the predicted ground shift.

**A floor arrow moves too little in one eye.**
Compare Granatier's arrows with the movable blocks beside them at the larger depth limits.
A nearby block can hide part of the arrow, moving the best match to the block edge.
Measure a fixed wall with a clear margin on both sides and keep the original result for comparison.

**The move marker stays behind or disappears.**
Follow the calls to Bovo's scene foreground painter.
It paints the proposed move, the last move and the winning line outside the list of marks.
Make those decorations one non-interactive scene item above the marks and pass them through the same piece test.
Restore it when the game clears the scene for a new board or a replay.
For a repeatable measurement, restore a short legal game and match a circle and an outer grid corner.
A saved game fixes the moves, but Mark picks one of five drawings for each move.
When comparing 2D frames, seed that choice in the rig and verify that the fixture ran on both packages.
An empty board provides no evidence about the moves.

**The warehouse moves as a single sheet.**
Follow Skladnik's GroundItem from its exposed rectangle down to paintSquare.
One item paints walls, floor, goals, player and boxes.
Split its traversal by the map's occupancy test and give the occupied cells a child item with the same bounds.
Keep the original square painter and map coordinates.
Fill the floor exposed by a displaced tile in the stereo ground callback.
Compare the entire 2D picture against a control with the same stone pattern.

**Dotted boxes appear around the level and instructions.**
Maximize Kapman and compare the ordinary and stereo views at the same level.
The board painter initializes its style option from the viewport.
That transfers keyboard focus to every text item when the view has focus.
Set QStyle::State_HasFocus on each item's option from the item's own hasFocus().
Check both label edges and the signed shift of the actor separately.

**The maze disappears when the board is separated.**
KAtomic paints its walls in PlayField::drawForeground.
Following the flat scene's painting order revealed that they are fixed, even though they are drawn last.
Call the same painter over the background brush in the ground callback.
Keep the flat scene's paint order.

**The grid appears to move by a pixel too little.**
Look at the whole measurement patch in both views.
At twice the limits the left border of the Killbots grid passed behind the score panel.
The left-eye match had a mean absolute error of 32 and the right-eye match had zero error.
On the unobstructed opposite edge both had zero error and the signed shifts were −10 and +10.
Retain the failed measurement and check the new point against both settings and the original flat control.

## Traps

**The window differs but the pieces coincide.**
Stereo Union can already give controls depth.
Read the window rectangle from KWin and locate the view's subsurface and its declaration in the Wayland trace.
A registry bind alone proves nothing.
Keep the published control and measure signed shifts relative to a feature in the same window.

**The style reports a default platform plugin.**
The game lacks the KDE session name or platform integration.
Read its standard error, install the edition's plasma-integration in the rig, and start the client with the KDE session name and Union style.
Check for depth events before comparing the pictures.

**An empty desktop passes a pixel comparison.**
The game has not mapped a window yet.
Check the active client and caption before accepting the capture.
Palapeli needed a longer startup interval than a small board.

**The renderer refuses a board with child items.**
The original layer painter rejected every parented item.
Trace the parent links in the game and use the item's device transform and effective opacity in scene stacking order.
Refuse graphics effects and child clipping which that traversal cannot draw correctly.

**KScreen's mode comparison fails to compile.**
The output header uses a defaulted equality operator and a three-way comparison.
The compiler points to the header while building the board source.
Apply the same private C++20 requirement as KMahjongg to the library target.

**A new deal differs on a 2D display.**
Check the game's random draw before attributing any changed pixels to stereo.
Hold the deal fixed in the test process and keep the fixture out of the packages.
Compare the entire window at the same clock value.

**A cover matches in the left eye but the edge of the same cover disappears in the right.**
Inspect a piece beside the border in both eyes, not only an interior piece.
In KMines, `MineFieldItem` adds the borders after the cells.
Their original rectangles do not overlap.
Moving the border with the ground puts it over a nearer cell in one eye if the renderer simply preserves insertion order.
Paint ground, pieces and messages in that order, keep scene order within each group and hit test the same list backwards.
The existing layered API keeps the order supplied by its own scene.

**The clock spoils a whole-screen comparison.**
Locate the bounding box of the changed pixels.
Klickety can advance the final seconds digit between captures even at the same delay after launch.
Take a short sequence in each process and compare whole frames at the same displayed second.
Keep every frame and report the matching indices.

**The board stays flat when the display query fails.**
An empty KScreen configuration, an absent output and a valid flat mode need distinct handling.
Trace the result of `GetConfigOperation`, the screen name and the current mode.
When enabled, surface a failed query through the same notice as a failed declaration.
A confirmed flat output keeps the original game view.

**The launcher or its panel is absent.**
Inspect the actual file owners with `dpkg-query -S /usr/bin/kcmshell6 '*kcm_kscreen.so'`.
On Debian each participating game needs both `libkf6kcmutils-bin` and `kscreen`.
The library's link dependencies alone do not bring the launcher and panel.

## Check the shared path

Run `apt-cache policy libkdegames6-6 kmines kdiamond klickety katomic klines killbots kapman bovo skladnik` in the rig.
Use the same published session for the control and the staged packages.
For each game, retain a 2D capture, then a stereo capture and a second stereo capture after changing both limits in the rig.
Capture each run with the proof rig's `capture.py pair.png` and log the game with `WAYLAND_DEBUG=client`.
Follow `get_subsurface` to its child surface and the child's own `kde_stereo_content_v1` object.
Require exactly one `set_content(3)` on that object.
Use the active client rectangle to compare a textured patch in the control against both eyes, searching horizontal displacements on either side of zero.
Require a unique match.
At unit scale, a popped limit of four desktop pixels predicts two pixels right in the left eye and two left in the right.
A sunk limit of ten predicts five left and five right for the ground.
Doubling those limits in the test must double both offsets without resizing the board.
A uniform background gives no measurable ground reference.
