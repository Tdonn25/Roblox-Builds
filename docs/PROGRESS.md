# Arena Strike: progress log

Read this at the start of every session. Fix list and rules live in CLAUDE.md.

## Setup
- [x] Rokit 1.2.0 installed (`~/.rokit/bin`). Pinned in rokit.toml: Rojo 7.7.1, StyLua 2.6.0, Selene 0.33.0, luau-lsp 1.70.1 (latest stable releases on GitHub, 2026-12-12).
- [x] Place file split into a Rojo project (`default.project.json`, `src/`). Original kept at `original/ArenaStrike.rbxlx`.
      Verified: `rojo build` of `src/` reproduces all 14 script sources byte-for-byte.
- [x] Baseline committed before any code change.
- [ ] Sync into Studio and baseline playtest. **Blocked:** see Known issues.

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
   Test build: builds/ArenaStrike-recoil-fix.rbxlx (2026-12-12).
2. Brightness: not started
3. Gun sounds: not started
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
- Pre-existing bug (not fixed yet): Weapons.luau `local wantParent = (scoped or third) and nil or cam` always gives
  `cam` (Luau `and nil or` trap), so the first-person gun model is never hidden while scoped or in third person.
- Git commits so far use a placeholder author (tdonn). Set your own with `git config user.name/user.email` if wanted.
