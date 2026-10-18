# WataPak

An early Roblox water park builder. The first playable loop is about shaping a custom slide, laying out a park that guests can navigate, and watching them use what you built.

## Play the prototype

1. Sign in to **Roblox Studio** and open [`WataPak.rbxlx`](WataPak.rbxlx).
2. Press **Play**. Roblox Studio creates your sandy park plot and shows the blueprint camera.
3. Click **Place Entrance** at the bottom of the game to add a free gate by the boardwalk. To choose its position yourself, select **Entrance** and click anywhere on the sand; the gate snaps to that spot along the boardwalk. Click or drag to paint **Path** tiles inward, then **Queue** tiles next to the future slide tower.
4. Select **Custom slide** and tap 3–7 points. The first point is the tower; each following point shapes the curve. Drag a numbered point to adjust it, choose a color, and press **Build Slide**.
5. Press **Test Ride** as soon as a slide is built. The camera follows its turns automatically. To change a finished slide, select **Edit existing slide**, click it, drag its points, and press **Save Slide**. Test Ride follows the slide you most recently built or edited.
6. Press **Open Gates** once the entrance, path, and queue connect; guests then arrive, ride, and earn park cash.

The build UI also supports snack bars, palms, recoloring a slide, and erasing tiles or slides for a partial refund. Each player gets a separate plot. The catalogue shows the planned wave pool, lazy river, and water show, but these are not playable yet.

## Controls

- **Build view:** left-click sand to place the selected item; drag to paint paths or queues. Drag a numbered slide point to reshape its curve. The preview uses the same cursor position as placement. Right-drag or use the on-screen arrows to move across the plot. Scroll or use **+ / −** to zoom. **Center** resets the view.
- **Panels:** **Tools** hides or shows the build list. **Future** opens the locked-attractions list. **Help** shows the control guide. The Slide Lab appears when a slide tool needs it.
- **Explore view:** click **Explore** to walk with **WASD** and look with the mouse. Click **Test Ride** or use the slide's ride prompt for an automatic follow camera. Click **Build** to return to the overhead view after riding.

## Source workflow

Roblox Studio uses [Rojo](https://rojo.space/docs/v7/getting-started/new-game/) to build the place file from this repository:

```sh
rojo build default.project.json -o WataPak.rbxlx
luau tests/grid.luau
luau tests/build_camera.luau
luau tests/slide_track.luau
```

Edit the Luau files under `src/`, rebuild, and reopen the place file. The `.rbxlx` file is included for a simple first run. The project does not require the Rojo Studio plugin unless you want live syncing.

## Current boundaries

- This is a prototype of the **slide design and guest path** loop, not feature parity with Theme Park Tycoon 2.
- Slides now follow sampled curves between chosen points and offer a guided ride. Curved tube geometry, slide physics, building architecture tools, co-building permissions, and the large attractions are future work.
- Park saving uses Roblox DataStore after publishing. An unpublished Studio test may show **SESSION ONLY · not saved** when DataStore is unavailable.
- No Robux products or passes are wired in. Test the building experience with players before choosing monetization.
