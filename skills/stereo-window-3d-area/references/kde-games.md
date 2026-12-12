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
| [KBounce](https://invent.kde.org/games/kbounce/-/tree/v26.08.3/src) | Field and finished walls | KBounceBall and growing KBounceWall | Overlay and status bar |
| [Kollision](https://invent.kde.org/games/kollision/-/tree/v26.08.3/src) | Vertical gradient | Player and other Ball items | Message items and status bar |
| [KSpaceDuel](https://invent.kde.org/games/kspaceduel/-/tree/v26.08.3/src) | Star field | SimpleSprite family including ships and sun | Round messages and player panels |
| [Picmi](https://invent.kde.org/games/picmi/-/tree/v26.08.2/src) | Background, cell frames, dividers and row and column highlights | GameCellItem marks | Clues with their backing strips, overview, pause banner and status bar |
| [Bomber](https://invent.kde.org/games/bomber/-/tree/v26.08.3/src) | Sky brush | KGameRenderedItem sprites including buildings | Tagged overlay and status bar |
| [KTuberling](https://invent.kde.org/games/ktuberling/-/tree/v26.08.3) | Playground SVG including the printed palette | Movable ToDraw stamps | Toolbar and playground chooser |
| [Kigo](https://invent.kde.org/games/kigo/-/tree/v26.08.2/src) | GameScene background, grid and coordinate markings | Stone and placement pixmaps | Popup, turn and move list |
| [Konquest](https://invent.kde.org/games/konquest/-/tree/v26.08.3/src) | MapScene background and grid | PlanetItem including its painted markings | PlanetInfoItem and player controls |
| [KFourInLine](https://invent.kde.org/games/kfourinline/-/tree/v26.08.2/src) | Grid, decoration and reflection | PieceSprite and IntroSprite | ScoreSprite and children, launch buttons, hints, arrows and winning indicators |
| [Kolf](https://invent.kde.org/games/kolf/-/tree/v26.08.3/src) | Grass, walls, cup and slope markings | Ball, putter and its guide | Player label, stroke indicator, editing handles and window controls |

**An idle board stays flat after a slow start.**
Trace the lifetime of the child and its limits listener.
A timer used to call fail() after 1500 ms, destroying the surface that would receive the answer.
Check the compositor's registry for the required manager version, then let the declaration library bind on Qt's queue.
On `-ENODATA` leave the original view visible and keep the listener on the unbuffered child.
Its callback schedules the first pair even without input or another scene repaint.
Version 6 sends the output width just before each limits event.
Keep a visible notice for missing support.
To reproduce, delay delivery to the board alone, including reads of the cached value.
Capture both eyes before releasing the real callback and compare them with the published field.
Then compare the entire field with an ordinary stereo run.
Check the status bar separately since Stereo Union can already shift a difficulty selector.

**A measurement passes while a coordinate disappears.**
Look at both outside columns at the larger limits.
In Kigo the grid and stones matched their predictions, but the row numbers began closer to the edge than the shift of the board.
Compare the scene centre with the visible clip centre in scene coordinates.
Move both columns inward by that absolute difference in both eyes, retaining the grid disparity.
Use zero inset on the ordinary view. Check the ink of every digit in both columns.

**The opposite edge appears at the side of the board.**
KFourInLine uses a scene-sized texture brush. Filling beyond the scene tiles it.
The abrupt change in the pale background lines identifies the repeat.
Reflect the current brush around the exposed edge, as for Picmi's background item.
Compare the newly exposed strip with the adjacent pixels in reverse order.

**The course hides the turn message.**
In Kolf start a Classic game at the original window size.
Compare the entire status bar with the published view in each eye.
The minimum size of the course can put the bottom of the viewport below the central widget.
A Wayland subsurface positioned with the full viewport size then paints over the message.
Use the bounding rectangle of the viewport's visible region for a rectangular board.
Place the child at that rectangle's origin in the window and translate the painter back by the local origin after clipping each eye.
Leave the original input coordinates and 2D widget alone.
This handles a rectangular crop only.
Check both sides of the turf too.
The grass at the left can reappear on the right when a scene brush repeats.
Reflect that edge as in KFourInLine.
Classic has a sand trap starting at scene x = −49.
Compare the reflected grass above the trap and the overlapping sand strip at the two limit settings separately.
Hold only the main window at its opening client size in the fixture.
Kolf can request several heights as the score table loads.
An application-wide size rule can also resize the New Game dialog and move its buttons.
Keep the slope grade and arrows with the terrain so that the cup still covers the grade at its centre.

**A second play area opens in a tool window.**
In [Palapeli](https://invent.kde.org/games/palapeli/-/tree/v26.08.2/src) start a puzzle and press C to create a piece holder.
Check the window list alongside `window/pieceholder.cpp` and `engine/gameplay.cpp`.
A holder has its own view and scene where the player can move and join pieces.
The board's menu and notices require a QMainWindow, while a holder is itself a top-level view.
A complete integration would share the main window's controls with each holder and give each view its own child and output limits.
Test moving and joining pieces in both directions.
The preview is a separate reference picture.

**A stamp moves by more than its predicted shift.**
In KTuberling the palette and the target are part of the same SVG.
Replaying absolute pointer coordinates can pick a different stamp or hit a different point in the shifted playground.
Compare the placed object with the original in each eye.
Load the same saved playground in each process to fix the stamp's scene position.
The file stores the theme name and each stamp's position, element ID and stacking order.

**Check what sits above the viewport.**
In KBlackBox the Done button and score are child widgets of KBBScalableGraphicWidget.
Inspect their parents before attaching a board.
An opaque child over the viewport can cover controls which never enter the scene item list.

**A ball changes course with the same deal and tick count.**
Compare both ball centres at the opening and after several ticks.
In KBounce a ball travelled the same distance in opposite directions across runs.
KBounceBall::goForward can reverse the velocity on the first tick and the constructor leaves the two reflection flags unset.
For a repeatable deal, hold the board before that tick and hold the status timer separately.
Leave the original collision code in both packages. This check covers the opening positions.

**The background has no horizontal landmark.**
Read the brush construction. Kollision uses a linear gradient from top to bottom.
Every horizontal offset can match the same pixels.
In the fixture, observe the painter's horizontal translation when it fills the pair with that brush, subtracting one eye width for the right half.
Leave the fill unchanged. Report this as a transform check and use the actual captured red and blue balls for the pixel measurements.
Check a stationary label as well.

**Every landmark passes but one eye has a grey edge.**
Inspect Picmi at twice the depth limits.
The background is a pixmap item starting at x = 0. Shifting the ground right leaves ten blank columns along the left side.
Use the live item so a custom image stays current. Paint the reflected edge in the ground callback before drawing the original item.
Compare the exposed columns against the reversed columns of the original background at both settings.
Keep the overview and clues at the screen even though the miniature uses the same cell base class as the board.

**The overlay test fails to compile.**
Check the signature in KGameGraphicsViewRenderer.
OverlayTest is a function pointer. A lambda capturing the view cannot convert to it.
In KBounce the growing walls use QGraphicsPixmapItem too, so a pixmap type check alone would select the wrong objects.
Mark the overlay at creation and use a captureless predicate to read that mark.
Completed walls become part of the field texture in KBounceBoard::applyWallsOn.

**An idle game changes between two flat captures.**
Locate every differing pixel before comparing the applications.
One 40 by 40 tile in Granatier contained all 478 changed pixels.
PlayerItem::resurrect starts an independent 13-frame timeline on each player while the ready message is visible.
Hold both timelines at their initial pose in the capture fixture and check that both holds ran.
In Kapman, GameScene::updateSvgIds calls KapmanItem::update, which can restart its 32-frame timeline even before the first move.
A fixed deal alone cannot control either animation.

**The first block disappears from the search patch in one eye pair.**
Inspect the whole well in both pictures.
In KBlocks the piece had dropped one row by the time the pause key took effect.
KBlocksSingleGame checks elapsed wall time through Utils::getMillisecOfNow.
Hold the game's time in the fixture, leaving the compositor and toolkit clocks running.
Check the hold in the control and staged runs, then repeat the full measurement.
Keep these fixtures out of the packages. Compare the whole flat frame, including the affected area.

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
