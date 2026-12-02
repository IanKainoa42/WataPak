# WataPak

An early Roblox water park builder. The first playable loop is about shaping a custom slide, laying out a park that guests can navigate, and watching them use what you built.

## Ready-built showcase: Lagoon Cove

Open **WataPak-Showcase.rbxlx** in Roblox Studio and press **Play**. It starts with a slow camera tour of a complete island park:

- Three editable, rideable slides with connected entrance paths and queues; guests arrive automatically and complete rides.
- A **playable lazy river** on the west side of the plot (guests float the loop). Decorative scenery still includes the large drift-river island with moving rafts.
- Snack stops, palms, sun loungers, pool terraces, and a fountain plaza.
- **Ride a Slide** starts a guided ride and returns to the tour. **Walk Around** explores on foot. **Edit Park** opens the existing slide editor. **Park Tour** returns to the overview.

The lagoon pool and fountain plaza are animated scenery (not rideable). Showcase edits last for the current Play session. The showcase does not load or overwrite saved parks, and restarting Play restores the designed park. The regular **WataPak.rbxlx** remains the blank-park builder.

To share the demo, send **WataPak-Showcase.rbxlx** to your buddy; they need Roblox Studio to open it and press Play. This file has not been published as a Roblox experience.

## Play the prototype

1. Sign in to **Roblox Studio** and open [`WataPak.rbxlx`](WataPak.rbxlx).
2. Press **Play**. Roblox Studio creates your sandy park plot and shows the blueprint camera.
3. Click **Place Entrance** at the bottom of the game to add a free gate by the boardwalk. To choose its position yourself, select **Entrance** and click anywhere on the sand; the gate snaps to that spot along the boardwalk. Click or drag to paint **Path** tiles inward, then **Queue** tiles next to the future slide tower.
4. Select **Custom slide** and shape **3–24 points** (more unlock with park level). Point 1 is the tower; drag points on the ground, **INSERT/DELETE** mid-track, **UNDO**, fine **±1 stud** or **±4 stud** height, and **BANK** tilts. Pick a profile — **Flume** (open half-pipe walls), **Tube** (Lv5+), or **Glass tube** (Lv8+) — plus a color, then **Build Slide**. The Slide Lab shows **length, drop, thrill**, and whether the path is valid.
5. Press **Test Ride** as soon as a slide is built. The camera follows its turns automatically. To change a finished slide, select **Edit existing slide**, click it, drag its points, and press **Save Slide**. Test Ride follows the slide you most recently built or edited.
6. Press **Open Gates** once the entrance, path, and queue connect; guests then arrive, ride, and earn park cash.
7. Watch **Park Level** and **Appeal** rise as you earn cash and complete rides. The **NEXT** goal strip tells you what to do. Open **UPGRADES** to buy ticket price, guest arrivals, capacity, and queue speed (the server validates every purchase). **FUTURE** lists mega attractions and the level required to preview them.

The build UI also supports snack bars (Park Level 2), palms (Level 3), **lazy river** (Level 6 — closed loop of 4–10 points, like the slide tool but on the ground), recoloring a slide, and erasing tiles or attractions for a partial refund. Connect a **queue** tile beside the gold **load** point, same as a slide tower. Guests pick slides or the river at random when both are reachable.

Each player gets a separate plot. Slide slots unlock at levels 1 / 4 / 6 / 9 (up to four slides). **Wave pool** and **water show** remain catalogue previews; wave pool unlocks at Level 8 for future work.

### Splash and game feel

`GameFeel.client.lua` adds client-only juice: splash particles at slide exits and river loads, idle ripples on splash pools, **+$ cash** popups and sounds when guests pay, test-ride **FOV kick** and whoosh, level-up banner, purchase/unlock sounds, and light ambient water audio. Effect and sound IDs live in `src/ReplicatedStorage/Shared/GameAssets.lua` (swap IDs in one place). Particle bursts are rate-limited for performance with many guests.

### Tycoon loop (first ~15 minutes)

| Minute (approx.) | What you feel |
| --- | --- |
| 0–2 | Place entrance, path, queue, first slide, open gates. First guests pay **admission + ride** cash and grant XP. |
| 2–4 | **Park Level 2** — snack bars unlock. Buy **Ticket price** when you can afford it. |
| 4–6 | **Level 3** — palms and **Park capacity**. Appeal starts pulling guests a bit faster. |
| 6–9 | **Level 4** — second slide slot and **Queue speed**. |
| 6–8 | **Park Level 6** — **Lazy river** unlocks (first major new ride). Shape a loop, queue the gold load tile, watch tubers pay out. |
| 9–12 | **Guest arrivals** upgrades and a third slide slot (also Level 6). |
| 12–15 | Push toward **Level 8** for the wave pool preview in **FUTURE**. Offline earnings accrue after publish (see below). |

**Economy rules (server-side):** Cash and XP only change on the server. Clients request builds and upgrades; the server checks cost, unlock level, and slide caps. Published experiences save **`version = 3`** data (layout, slides, lazy rivers, progression). Older saves migrate forward. Unpublished Studio play shows **SESSION ONLY · not saved** when DataStore is unavailable; progression still runs for the session.

**Offline earnings:** When DataStore loads your park, if you were open with at least one slide **or lazy river**, you earn a fraction of live guest income for time away (capped at 8 hours). Tune `OfflineEfficiency`, `OfflineGuestsPerMinute`, and `OfflineCapHours` in config.

**Monetization:** Pass ids live in `src/ReplicatedStorage/Shared/MonetizationConfig.lua` (placeholders `0` until you create passes). `Monetization.server.lua` validates ownership; `Shop.client.lua` prompts purchase. **2× cash**, **auto-collect**, and **VIP slide profiles** apply on the server only.

## Controls

These are the controls **inside WataPak after pressing Play**, not Roblox Studio's editing tools.

- **X and Z move across the ground:** drag a numbered slide point to move it left/right or forward/back. The selected point glows gold.
- **Y moves up/down:** use **Raise +1 Block / Lower −1 Block** in the Slide Lab. One block is 4 Roblox studs. The height readout and gold vertical guide show the result. Heights are limited to 2–48 studs; the final point stays at the ground-level splash pool. Paths, shops, and entrances currently stay on the ground.
- **First slide:** click three ground spots, each 2–8 grid squares apart. Point 1 is the tower, point 2 is the turn, and point 3 is the pool. Use the point arrows to select point 1 or 2, adjust its height, then **Build Slide → Test Ride**.

- **Build view:** left-click sand to place the selected item; drag to paint paths or queues. Drag a numbered slide point to reshape its curve. The preview uses the same cursor position as placement. Right-drag or use the on-screen arrows to move across the plot. Scroll or use **+ / −** to zoom. **Center** resets the view.
- **Panels:** **Tools** hides or shows the build list. **Upgrades** buys park boosts. **Future** opens the locked-attractions list. **Help** shows the control guide. The Slide Lab also appears for **Lazy river** (ground loop, no height controls).
- **Explore view:** click **Explore** to walk with **WASD** and look with the mouse. Click **Test Ride** or use the slide's ride prompt for an automatic follow camera. Click **Build** to return to the overhead view after riding.

## Source workflow

Roblox Studio uses [Rojo](https://rojo.space/docs/v7/getting-started/new-game/) to build the place file from this repository:

```sh
rojo build default.project.json -o WataPak.rbxlx
rojo build showcase.project.json -o WataPak-Showcase.rbxlx
luau tests/grid.luau
luau tests/build_camera.luau
luau tests/slide_track.luau
luau tests/showcase.luau
luau tests/progression.luau
luau tests/lazy_river.luau
luau tests/showcase_river.luau
luau tests/slide_geometry.luau
```

### Balance tuning

All progression numbers live in `src/ReplicatedStorage/Shared/Config.lua` under `Config.Progression`:

| Knob | Purpose |
| --- | --- |
| `LevelThresholds` | XP required for each park level (controls unlock pacing). |
| `BuildUnlocks` / `SlideSlotsByLevel` | Which tools and slide counts unlock when. |
| `AdmissionBase`, `RideBase`, `TicketBonusPerLevel`, `SnackBonus` | Guest payouts. |
| `XpPerCash`, `XpPerRide`, `Milestones` | How fast level rises; one-time XP bumps. |
| `Upgrades.*.costs` / `levelGates` | Cash prices and park level required per upgrade tier. |
| `BaseMaxGuests`, `GuestsPerCapacityLevel`, spawn interval fields | Crowd size and arrival rate. |
| `Appeal*` + `AppealSpawnFactor` | Variety → appeal → slightly faster spawns. |
| `Catalog` | Future attraction preview levels and copy. |
| `Config.LazyRiver` | River point limits, build price, ride payout base, float speed. |
| `BuildUnlocks.LazyRiver` | Park level to place a lazy river (default **6**). |
| `AppealPerLazyRiver` | Appeal per completed river loop on the plot. |
| `Config.Slide` | Curve density, segment overlap, max height (96 studs), profile unlock levels, thrill weights and payout multiplier. |
| `Config.maxSlidePoints(level)` | Control point cap (12 → 18 → 24). |

Pure logic: `tests/progression.luau`, `tests/lazy_river.luau`, `tests/slide_geometry.luau`. Audio/VFX IDs: `GameAssets.lua`.

### Slide builder (standout feature)

- **Visuals:** Dense sampled track with overlapping segments, auto **banking** on turns, raised **flume** walls or **enclosed/glass tubes**, start **tower + stairs**, and a rimmed **splash pool**. Recolor still tints track surfaces.
- **Design depth:** Up to **24 control points**, insert/delete, undo stack, thrill rating from length/drop/speed/turns (boosts **guest payout** and **appeal**).
- **Server:** `SlideRenderer.lua` builds geometry; saves include `profile` per slide (`version = 3`).

### Sound asset IDs (default placeholders)

| Key | Asset ID |
| --- | --- |
| CashCollect | rbxassetid://12221967 |
| WaterSplash | rbxassetid://286797252 |
| RideWhoosh | rbxassetid://911393093 |
| LevelUp | rbxassetid://1847538614 |
| Unlock | rbxassetid://5852470918 |
| AmbientWater | rbxassetid://9125400855 |
| CrowdLoop | rbxassetid://9125633817 |

Edit the Luau files under `src/`, rebuild, and reopen the place file. The `.rbxlx` file is included for a simple first run. The project does not require the Rojo Studio plugin unless you want live syncing.

## Current boundaries

- This is a prototype of the **slide design and guest path** loop, not feature parity with Theme Park Tycoon 2.
- Slides follow sampled curves; lazy rivers follow closed ground loops. Curved tube geometry, slide physics, building architecture tools, co-building permissions, wave pool, and water show gameplay are future work.
- Park saving uses Roblox DataStore after publishing. An unpublished Studio test may show **SESSION ONLY · not saved** when DataStore is unavailable.
- No Robux products or passes are wired in. Test the building experience with players before choosing monetization.
