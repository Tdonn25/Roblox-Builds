# Arena Strike: progress log

Read this at the start of every session. Fix list and rules live in CLAUDE.md.

## Setup
- [x] Rokit 1.2.0 installed (`~/.rokit/bin`). Pinned in rokit.toml: Rojo 7.7.1, StyLua 2.6.0, Selene 0.33.0, luau-lsp 1.70.1 (latest stable releases on GitHub, 2026-12-12).
- [x] Place file split into a Rojo project (`default.project.json`, `src/`). Original kept at `original/ArenaStrike.rbxlx`.
      Verified: `rojo build` of `src/` reproduces all 14 script sources byte-for-byte.
- [x] Baseline committed before any code change.
- [x] Roblox Studio installed (2026-12-12). Rojo plugin 7.7.1 copied to %LOCALAPPDATA%\Roblox\Plugins\Rojo.rbxm
      (`rojo plugin install` failed: Studio registry keys missing until Studio has been run once).
- [x] `rojo serve default.project.json` listens on localhost:34872 (run it in a terminal tab; restart if closed).
- [x] Studio MCP registered for Claude Code in project .mcp.json (server "Roblox_Studio", runs %LOCALAPPDATA%\Roblox\mcp.bat; no claude CLI on this PC).
- [x] Studio MCP connected to Claude (2026-12-12).
- [ ] Owner: Rojo Connect (open the place, `rojo serve`, click Connect in the Rojo plugin).
- [ ] Sync into Studio and baseline playtest.

## Lint baseline (untouched code)
Selene: 0 errors. 5 `unused_variable` warnings in the original code (ClientMain `Players`, Movement `char`,
MatchService `mapOrigin`, UI `gp`, UI `nameL`). Two pure style rules are turned off in selene.toml.

## Fix list status
1. Recoil: **DONE, approved by the son 2026-12-12 (RecoilScale 1.2, test3 build).** Playtested by Claude in Studio.
   Cause (from code): Weapons `step` re-applied the whole decaying recoil to the camera every frame after the default
   camera, which keeps it, so climb accumulated and never recovered, and grew with frame rate.
   Fix: recoil is now a true offset (only the change since last frame is applied), recovers after firing stops.
   New Config values: RecoilScale, RecoilKick, RecoilSideKick, RecoilADSReduction, RecoilRecoverySpeed,
   RecoilRecoveryFiring, RecoilRecoveryDelay.
   Simulated (scratch script, same maths): full AR mag hip ~4.9 deg peak at 60 and 144 fps, ~2.9 deg aimed; SMG ~4.1-4.6;
   single shots: sniper ~2.1, shotgun ~1.5, revolver ~1.2. All settle back to 0 within about a second.
   Old code by the same simulation grew without limit (the camera's pitch limit is what actually stopped it).
   Tuning note: if shotgun/revolver/sniper feel too soft, raise their Recoil stat or RecoilKick.
   Test builds: builds/ArenaStrike-recoil-fix.rbxlx, then builds/ArenaStrike-test2.rbxlx (2026-12-12).
   **Playtested by Claude through Studio MCP (2026-12-12, test2 build, Studio script identical to disk, Foundry, AR, hip):**
   camera pitch logged every frame after the camera update.
   - One shot: +0.44 deg kick, back within 0.001 deg of the start after ~1.1 s. Recovers, so the fix works.
   - Full 30-round mag: climbed to 1.0-1.2 deg, sideways spread 0.5 deg, back to exactly the start ~1 s after release.
   - Caveat: Studio was in the background and ran at ~15 fps, so the magnitude is not representative (sim says
     ~4.9 deg at 60 fps). At 15 fps the AR also fired only ~7.5 rounds/s instead of 10.8 (see known issues), so
     gaps between shots passed RecoilRecoveryDelay and it settled between shots. Re-measure with Studio in front.
   - No errors or warnings from the recoil code in Output.
   **Son's verdict on test2: wants slightly more recoil, so that grips/compensator have something to reduce.**
   Change: Config.RecoilScale 1.0 -> 1.2. Attachments multiply the Recoil stat, so they scale with it automatically
   (AR: stock 1.2, Vertical Grip 1.02 ~ old feel, Compensator 0.84, both 0.71).
   **Measured on builds/ArenaStrike-test3.rbxlx at 60 fps (Neon Complex, AR, hip, full mag):** climbs 5.96 deg over
   ~3 s, sideways spread 1.6 deg, drops back to within 0.1 deg ~0.8 s after release. No new Output messages.
   Son approved test3 (2026-12-12).
2. Brightness: **DONE, approved by the son 2026-12-12 as is (first pass kept).** Seen in Studio by Claude.
   All values in Config with the old values in comments. Ambient/OutdoorAmbient cut ~30-45%, Brightness 3-3.5 -> 2.6-2.8,
   ExposureCompensation 0 (lobby 0.2), Atmosphere Haze 1 -> 0.6 and Glare 0.2 -> 0.1, Frost/Jungle density 0.3 -> 0.25/0.27.
   Neon Complex (2.2) and Foundry (2.0) are darker on purpose (suggestion for the son; brighter alternative in a comment).
   Bloom/ColorCorrection/SunRays moved from MatchService to Config.PostEffects: bloom 0.35 -> 0.25, threshold 1.1 -> 1.3.
   Bug fixed: maps that didn't list ExposureCompensation kept the previous map's value; every entry now lists it.
   Lighting technology: not forced (Roblox moved to Unified Lighting / LightingStyle). MatchService prints
   "[Lighting] LightingStyle: ... Technology: ..." to Output at server start: ask the son what it says.
   Not touched yet: PointLight/Neon counts and brightness in LobbyBuilder/MapBuilder.
   LightingStyle in Output: Enum.LightingStyle.Soft (Technology can't be read by scripts any more).
   Before/after screenshots captured 2026-12-12 (docs/screenshots/brightness, page index.html, also published as a
   private artifact). Method: one Studio session, each scene built once, old vs new lighting values applied in turn
   and shot from the same two cameras (overview + eye level). Lobby neon animation frozen for the shots.
   Observations: biggest change Neon Complex and Frost Outpost (snow no longer blown out); Dustyard, Jungle, Skyline
   subtle. Skies stay daytime blue everywhere (ClockTime 15-17), so "darker" Neon Complex/Foundry still have a bright
   sky; an evening ClockTime is an idea for the son, not done. Son approved: keep it (2026-12-12).
   **Follow-up: lobby turned white a few seconds after joining (reported by owner 2026-12-12).**
   Cause: the 19 lobby PointLights (Brightness 2.5-3, Range 40-70) overlap heavily. In play they fade in a few seconds
   after you arrive, which is why it started fine and then blew out. Lighting values never changed (logged every second).
   Confirmed by switching the lights off on the client mid-washout: the view went back to normal at once.
   Fix: Config.LobbyLightBrightness 0.7 and Config.LobbyLightRangeScale 0.65, used by LobbyBuilder.
   Tested on builds/ArenaStrike-test4.rbxlx: no washout at 12 s at spawn or at the worst spot by the lamp posts.
   Screenshots: docs/screenshots/lobby-lights. Son approved 0.7 (2026-12-12).
3. Gun sounds: sound request list sent to owner (docs/SOUNDS.md); waiting on uploaded asset ids.
4. Map size: not started
5. Gun models: not started

## Decisions
- Script files: `Main.server.luau`, `ClientMain.client.luau`, everything else `.luau` ModuleScripts.
- StyLua has not been run on the project (see CLAUDE.md ground rules).

## Known issues / blockers
- RESOLVED 2026-12-12: Studio MCP now connects to Claude (studio "ArenaStrike", file ArenaStrike-test2.rbxlx).
  Rojo is NOT connected yet: Studio has the test2 build open, not a Rojo-synced place, so disk edits do not reach
  Studio until the owner opens the place and clicks Connect in the Rojo plugin (with `rojo serve` running).
- BUG (original code, found in Output 2026-12-12): "[Weapon] world gun failed: Unable to assign property C0.
  Property is read only". GunBuilder.AttachToCharacter line 111 edits RightShoulder.C0; Roblox's Avatar Joint
  Upgrade made that read-only, so it errors before the weld and other players likely see no gun in your hands.
  Needs a two-player check. Not fixed yet (outside the current fix-list item).
- BUG (original code): client fire rate is frame-limited. `nextFire = os.clock() + 60/RPM` drops the leftover
  time each frame, so at 15 fps the AR fires ~7.5/s instead of 10.8/s (at 60 fps ~10/s). Not fixed yet.
- TO CHECK: the maps use PointLights at Brightness up to 3-4 and Range up to 75 too (Neon Complex has ~29), so they
  may wash out the same way a few seconds into a match. Not seen yet; check during item 4 or sooner if reported.
- BUG (original code): the lobby's "LOADOUT - SHOP - VOTE" BillboardGui shows in the sky over every match map
  (no MaxDistance on the BillboardGui in LobbyBuilder). Not fixed yet.
- Output also shows "ContentId: rbxassetid://203785492 failed due to: Asset type does not match requested type".
  That id is not in our scripts (likely an avatar or default Roblox asset). Harmless so far.
- FIXED (test2): first-person gun never hid while scoped (`x and nil or cam` always gives cam in Luau).
- REMOVED (test2, owner's request): third-person view (V key, ThirdPerson state, HUD hint). The lobby keeps its normal
  Classic camera. GunBuilder's WorldGun stays: it is the gun other players see in your hands.
- Type-checker noise from original code: WeaponService.OnKill "key not found" (assigned at runtime), harmless.
- Git commits so far use a placeholder author (tdonn). Set your own with `git config user.name/user.email` if wanted.
