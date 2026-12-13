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
1. Recoil: diagnosis confirmed by reading the code, **not yet confirmed in Studio**.
   Weapons.luau `step` (line 247-248) is bound at RenderPriority.Camera+1, i.e. after the default camera, and
   multiplies cam.CFrame by the decaying recoil angle every frame. The default camera reads cam.CFrame's look
   direction next frame, so each frame's rotation is kept. Per AR shot: 1.4 deg * (60 fps / 5 decay rate) ~= 17 deg
   of climb at 60 fps, ~34 deg at 120 fps, and none of it recovers. doFire (line 116-117) adds the kick.
   Next: in Studio, log camera pitch before one AR shot and 1 s after (before evidence), then fix.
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
- Git commits so far use a placeholder author (tdonn). Set your own with `git config user.name/user.email` if wanted.
