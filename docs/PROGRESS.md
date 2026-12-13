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
- [ ] Owner: Rojo Connect, Studio "Enable Studio as MCP server" on, start a new session and approve the .mcp.json server.
- [ ] Sync into Studio and baseline playtest.

## Lint baseline (untouched code)
Selene: 0 errors. 5 `unused_variable` warnings in the original code (ClientMain `Players`, Movement `char`,
MatchService `mapOrigin`, UI `gp`, UI `nameL`). Two pure style rules are turned off in selene.toml.

## Fix list status
1. Recoil: **fix written, waiting for the son's playtest verdict** (not run in Studio by Claude: no Studio on this PC).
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
2. Brightness: **moderate first pass written, waiting for the son's verdict** (not seen in Studio by Claude).
   All values in Config with the old values in comments. Ambient/OutdoorAmbient cut ~30-45%, Brightness 3-3.5 -> 2.6-2.8,
   ExposureCompensation 0 (lobby 0.2), Atmosphere Haze 1 -> 0.6 and Glare 0.2 -> 0.1, Frost/Jungle density 0.3 -> 0.25/0.27.
   Neon Complex (2.2) and Foundry (2.0) are darker on purpose (suggestion for the son; brighter alternative in a comment).
   Bloom/ColorCorrection/SunRays moved from MatchService to Config.PostEffects: bloom 0.35 -> 0.25, threshold 1.1 -> 1.3.
   Bug fixed: maps that didn't list ExposureCompensation kept the previous map's value; every entry now lists it.
   Lighting technology: not forced (Roblox moved to Unified Lighting / LightingStyle). MatchService prints
   "[Lighting] LightingStyle: ... Technology: ..." to Output at server start: ask the son what it says.
   Not touched yet: PointLight/Neon counts and brightness in LobbyBuilder/MapBuilder.
3. Gun sounds: sound request list sent to owner (docs/SOUNDS.md); waiting on uploaded asset ids.
4. Map size: not started
5. Gun models: not started

## Decisions
- Script files: `Main.server.luau`, `ClientMain.client.luau`, everything else `.luau` ModuleScripts.
- StyLua has not been run on the project (see CLAUDE.md ground rules).

## Known issues / blockers
- 2026-12-12: No Roblox Studio install found on this PC, and the Studio MCP server is not connected to the
  Claude session, so playtests, screenshots and the output log are not available yet.
  Waiting on: install Studio, open the place, enable Studio MCP + Claude Code quick connect, then start a new
  Claude session (MCP tools load at session start). Then: `rojo plugin install`, `rojo serve`, click Connect.
- FIXED (test2): first-person gun never hid while scoped (`x and nil or cam` always gives cam in Luau).
- REMOVED (test2, owner's request): third-person view (V key, ThirdPerson state, HUD hint). The lobby keeps its normal
  Classic camera. GunBuilder's WorldGun stays: it is the gun other players see in your hands.
- Type-checker noise from original code: WeaponService.OnKill "key not found" (assigned at runtime), harmless.
- Git commits so far use a placeholder author (tdonn). Set your own with `git config user.name/user.email` if wanted.
