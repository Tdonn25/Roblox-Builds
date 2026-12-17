# Arena Strike: progress log

Read this at the start of every session. Rules live in CLAUDE.md; the fix list, status board and phases in docs/MASTER_PLAN.md.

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
   **Groundwork done 2026-12-12 (not audible until ids are in Config):**
   - Audio API check: Roblox now recommends AudioPlayer/AudioEmitter for new audio, but says Sound is not deprecated
     and working Sound code should be kept. Decision: keep Sound (matches the existing code).
   - Per-gun sounds: each Config.Weapons entry has ShotSound and ReloadSound; "" falls back to Config.Sounds.Shot/Reload.
     Audio.Play(name, pos, weaponId) looks up <name>Sound on the gun first. Silenced shots stay generic.
   - Enemy shots: WeaponService now sends the gun id with each Tracer (server-to-client, nothing to validate), so other
     players' guns use their own shot sound. Shotgun sent up to 3 tracers per blast: client now plays one bang per shot.
   - Preload: every id is preloaded at client start into silent template Sounds under SoundService/SoundTemplates;
     plays clone them. (Unparented Sounds never finish loading, found while testing.)
   - Pitch: Config.ShotPitchVariation 0.06 (shots play 6% higher/lower at random).
   - Purchase sound now plays on BuyWeapon/BuyAttach/BuySkin (was defined but never used).
   Tested on builds/ArenaStrike-test6.rbxlx with two free Creator Store gunshots as throwaway ids (not in Config):
   AR used its own id, SMG and no-gun fell back to generic, empty reload played nothing, pitch 0.95-1.06, first shot
   loaded instantly. Real match: shoot, reload, switch gave no new Output messages.
   Not tested yet (needs 2 players or real ids): enemy shot sounds and the one-bang shotgun rule, Purchase.
   Committed with the real ids once the son approved them (2026-12-12).
   The uncommitted files are Config, Audio, Weapons, UI, WeaponService, docs/SOUNDS.md and this file.
4. Map size: all six maps rebuilt. Dustyard, Neon Complex, Frost Outpost, Jungle Temple approved; Skyline and Foundry
   built 2026-12-13 (test24), waiting for the son. New all-indoor map "The Backrooms" built 2026-12-13 (test25), waiting for the son. Direction 2026-12-12: "slightly larger", more detail, indoor areas, plus one new
   all-indoor map (see CLAUDE.md "Added 2026-12-12").
5. Gun models: **BUILT 2026-12-13, waiting for the son's verdict in the combined test build.** Route A (procedural).
   Shapes moved to Shared/GunModels.luau: cylinders, wedges, balls and rotated parts (25-50 parts per gun, was 3-6).
   Iron sights from Config.Weapons[id].Iron (Ring for AR/SMG, Notch for shotgun/pistol/revolver), orange front post
   top at the eye height; Sight raised a little (AR 0.34, SMG 0.32, shotgun 0.32) so rings clear the rails. GunBuilder
   sets SightY on the model (iron, red dot or 4x scope) and Weapons aims with it. Red dot redone with a see-through lens
   and a dot; the 4x scope now uses the scope screen like the sniper (its solid tube blocked the view). Suppressor,
   compensator, grips use the new shapes. Centre dot hides while aiming. Checked: 500 builds (every gun, skin and
   attachment) without errors; AR and pistol aimed: front post at the screen centre. Shots: docs/screenshots/guns.
   Not looked at yet: loadout preview, SMG/shotgun/revolver aimed. Note: when aiming, the stock fills the bottom of
   the screen (eye sits just above it); tune Sight or the ADS distance in Weapons if the son finds it too big.
6. Lobby (new 2026-12-12): signs mounted on the pillars, more detail, obby/minigame, lobby sign seen in match sky.
7. Map vote screen (new 2026-12-12): map pictures on the cards, close the screen after voting.
8. Match length and UI feel (new 2026-12-12): first to 50 kills (RoundTime to revisit), smoother in-game UI (needs specifics).
9. Crouch/slide animations: **DONE, approved by the son 2026-12-12.** Two-player check still to do.
10. Loadout menu categories (new 2026-12-12, relayed from the owner via a side chat): items should show in their proper
    categories. Not yet specified which. Likely: the weapon list mixes primaries and secondaries in one list (only a
    small "PRIMARY"/"SECONDARY" tag per row). Attachments already group by Optic/Barrel/Grip/Mag. Confirm with owner.
    Added to the CLAUDE.md fix list as item 10 (owner OK 2026-12-12).
    Owner: "weapons, attachments, etc all in a general list, everything should be in its own category".
Sound request extended 2026-12-12: ambient loops per map/lobby and obby sounds added to docs/SOUNDS.md.
Sound source changed 2026-12-12: owner chose Creator Store sounds instead of uploading their own, each gun type with
its own sound. 90 free candidates (2-4 per slot) were all loaded and confirmed playable in Studio. Owner and son pick in
docs/sound-picker/index.html (private artifact https://claude.ai/artifact/DYd5vuzN1i5iR393Ehiavn) and send back the
copied list. Preference: Roblox-licensed Pro Sound Effects / APM where they fit (no takedown risk); a few candidates are
labelled "taken from another game" and could be removed by Roblox later. Weak slots: Slide, Dustyard wind, Frost
(one option only).

## Item 22 game modes (branch claude/game-modes-60d6e5, own session)
Step 1 built: ModeService.luau + Config.Modes (Free for All, Team Deathmatch), mode vote row under the map cards,
Red/Blue teams (Teams service + player attribute "Team"), friendly fire off (Config.FriendlyFire), team scores in
the top bar, team results. TDM kills to win by players per team: 15/25/35 (defaults, owner to confirm).
Owner's rules: Last Stand 2 lives; Golden Shot holder can't switch weapons; Keep Away carrier pistol only, 80% speed,
first to 60 s. Still open: Last Stand time-out rule, the three names.
Solo test (2026-12-13, second Studio on Rojo port 34873): vote row shows and fits (screenshots/modes), FFA unchanged,
log clean apart from known noise.
Two-player local test (2026-12-13, Local Server + 2 players): vote offered TDM and FFA, both voted TDM, teams
Red/Blue, limit 15. Shots at a teammate (Player2 set to Red for the check): no damage. Shots at the enemy: kill,
Red 1, top bar "Team Deathmatch - RED 1 : BLUE 0 - FIRST TO 15 - YOU ARE BLUE". Played to 15: match ended,
results "RED TEAM WINS Red 15 - Blue 0", back in the lobby teams cleared. Server and client logs: known noise only.
Son approved step 1 (2026-12-13).
Step 2 Last Stand built (Config.Modes LMS, Lives = 2). Out players go to the lobby until the next match (no
spectating yet); time-out: most lives, then kills (default, owner to confirm). Two-player test: vote offered
LMS/TDM/FFA, 2 lives each, after one death Player2 bar "Last Stand - LIVES: 1 - PLAYERS LEFT: 2", second death
ended the match at once, results "LAST ONE STANDING: Player1" (screenshots/modes/last_stand_results.jpg). Logs: known
noise only. Waiting for the son.
Son approved Last Stand (2026-12-13).
Vote now shows every mode (owner asked; Config.ModeVoteCount 0 = all), buttons shrink to fit one row
(screenshots/modes/vote_all_modes.jpg).
Step 3 Golden Shot built (Config.Modes GOLD): gold pistol (Pistol + GoldRush skin, Damage 1000) appears 5 s in at the
spawn nearest the map middle; holder gets only that gun (switch refused on the server), gold outline through walls,
"GOLDEN GUN" label, toast to all; drops where the holder dies (1.5 s before it can be taken), back to the middle if
they fall off or leave. Kills to win 25 (suggestion). Two-player test on Skyline: vote showed all 4 modes, pickup
gave Player1 the gun, one body shot killed Player2, Player1 died and the gun dropped 1 stud away, Player2 picked it
up and was marked, Player1 respawned with his normal rifle (screenshots/modes/golden_shot_holder.jpg). Logs: known
noise only. Note: the MCP screen_capture does not draw BillboardGui labels; the real window does. Waiting for the son.
Owner answered (2026-12-13): TDM 35 kills at any team size; Last Stand time-out left to us (most lives, then
kills, kept); Golden Shot 25 kills OK; names Last Stand / Golden Shot / Keep Away OK. Son approved Golden Shot.
Step 4 Keep Away built (Config.Modes KEEP, Carry table shared with Golden Shot): flag (pole + blue cloth) at the
spawn nearest the middle; carrier gets only a pistol (normal damage), 80% speed (player attribute SpeedMul, read by
Movement), blue outline + "FLAG" label; drops on death; first to 60 s held wins, time-out = longest hold. Two-player
test: vote showed all 5 modes; carrier walk speed 12 (15 x 0.8), P9 Pistol only, HUD "YOUR HOLD: 9 / 60 s - FLAG:
YOU!"; hold clock 10.2 s per 10.0 s real; killed carrier dropped it and lost the slowdown, Player2 took it and won
at 60 s ("KEPT IT LONGEST: Player2 (60 s)"). Golden Shot rechecked on Foundry after the shared-code change: works.
Screenshots: screenshots/modes/keep_away_*.jpg. Logs: known noise only. Waiting for the son.
Note for the son: on Foundry the pickup spot is the casting island beside the lava (spawn nearest the middle).
Test pitfall: teleporting a character into a floor can drop it into whatever is underneath (Foundry lava).
Son approved Keep Away (2026-12-13).
Step 5 Capture Point built (Config.Modes CP): team mode, circle radius 14 at the spawn nearest the middle (or
Config.ObjectiveSpots[mapId] if set; empty for now), 1 point/s while only one team is inside, contested = nobody
scores, kills do not score, first to 100 (100 and no kill points are suggestions, owner to confirm). Two-player test on
Dustyard: start empty 0-0 (white); Player1 alone 5 s -> Blue 5 (blue); both inside 4 s -> contested, still 5
(orange); Blue held to 100 -> "BLUE TEAM WINS Red 0 - Blue 100". Logs: known noise only.
Observation: the flat circle is hard to see from outside over low walls (screenshots/modes/capture_point.jpg); ask
the son whether it needs a taller marker. Waiting for the son.
Son approved Capture Point (2026-12-13).
Step 6 Capture the Flag built (Config.Modes CTF): bases = the two spawns farthest apart (or Config.FlagBases[mapId];
empty for now), flag carried on the back with an outline, keeps own guns, drops on death, teammate touch or 20 s sends
it home, capture needs your own flag home, first to 3, kills do not score, respawn in the half of spawns nearest your
base (3 captures and guns-while-carrying are suggestions, owner to confirm). Two-player test on Frost Outpost: bases
375 studs apart, both spawned on their own side; take -> flag on back; capture -> Blue 1; carrier died -> dropped,
Red touched it -> home; captures 2 and 3 -> "BLUE TEAM WINS Red 0 - Blue 3". Dustyard round: dropped flag went home
by itself after 20 s (screenshots/modes/ctf_carrier.jpg). Logs: known noise only. The CTF top bar line ran past the
panel; shortened afterwards (not yet seen in game). Waiting for the son.
Son approved Capture the Flag (2026-12-13).
Step 7 Zombie Horde built (Config.Modes HORDE, new ZombieService.luau): co-op, no PvP, 10 waves of code-built zombies
(welded blocky body, green skin, red eyes, Humanoid + PathfindingService, server-owned), more/tougher/faster each wave,
capped at 24 alive; die during a wave and you are down (in the lobby) until the next wave; everyone down = loss;
10 coins per zombie (all numbers are suggestions for the son). Bullets and grenades hurt zombies via new
WeaponService hooks (IsTarget/GetTargets/OnTargetKill), all server-side. Playable solo (MinPlayers 1).
Solo test: Backrooms - 6 zombies found their way through the maze to a held-still player (distances 19-127 -> 1-37
in 10 s), killed him, "THE HORDE WON ON WAVE 1". Jungle Temple - shot by script: wave 1 cleared (6 kills, +60
coins), wave 2 started, HUD "WAVE 2 / 10 - ZOMBIES LEFT: 9 - KILLS: 6" (screenshots/modes/horde_zombie.jpg).
Logs: known noise only. Not tested yet: coming back at the next wave after being down (needs two players), a full
10-wave win. Waiting for the son.
Note: a newly opened Studio's Rojo plugin auto-connects to the last port (34872 = master); repoint it to 34873.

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

### Sounds: DONE, approved by the son 2026-12-12
- 31 of 34 picks are in Config: per-gun shots and reloads, hits, handling, menus, lobby + six map ambient loops,
  obby sounds (stored for item 6), lobby music (Big League). Indoor-map ambience id noted in Config for later.
- Round 2 in: Headshot = HH-Headshot3 (level 0.75 so it sits between hit and kill), Slide = Slide SFX (level 2.4). Slide sound confirmed playing on sprint + C in test9.
- Decided 2026-12-12: no match music, only the map ambience during matches (Config.Music.Match stays empty).
- New: ambient loop per map and lobby (Audio.luau), fades over Config.AmbientFadeTime, follows the Music slider
  (relabelled "Music & ambience"). Map is found from the server's existing MapName attribute; no server change.
- Volume: owner asked for music/ambience as low background. Measured file loudness in Studio (PlaybackLoudness is
  the file's own level, not affected by Volume). Files differ up to 50x (jungle 4 vs lava 176), so
  Config.SoundLevels evens them out per sound. Result in play: lobby music effective ~19, every ambience ~10,
  gunshot peaks ~250-270. Config.MusicVolume 0.2, AmbientVolume 0.4, SFXVolume 0.5.
- Sound cleanup now waits for the sound's length (sniper shot 4.3 s was being cut at 4 s).
- Tested on builds/ArenaStrike-test8.rbxlx: lobby music + ambience playing, Jungle Temple ambience faded in at match
  start and lobby music stopped, pistol shot and reload played at their levels. Output log: only known old messages.
- Approved by ear by the son. Two-player test of enemy shot sounds still not done (known gap).

### 9. Crouch/slide poses: DONE, approved by the son 2026-12-12
- Cause confirmed: crouch/slide only moved the camera; body stayed upright and the server hitbox stayed 4.9 studs.
  R15 joints are AnimationConstraints now (Avatar Joint Upgrade), and the world-gun code wrote shoulder.C0, which
  errors, so other players never saw a gun in your hand.
- New ClientModules/Poses.luau: each client layers crouch/slide/gun-arm poses on every character's joint.Transform
  (PreSimulation). Own pose from Movement; others' from a "Pose" character attribute the server sets from a new
  validated "Pose" remote (Stand/Crouch/Slide only). Own HipHeight lowers by Config.CrouchDrop / SlideDrop, which is
  what shrinks the real hitbox (the owning client already controls its character's position).
- Server-measured head height above ground: standing 4.95, crouching 3.75, sliding 3.13 (lowest).
- GunBuilder.AttachToCharacter no longer writes C0; gun now appears in hand; arms raised by Config.GunArmPose.
- Tuning in Config: CrouchDrop, SlideDrop, PoseBlendSpeed, CrouchPose, SlidePose, GunArmPose.
- Screenshots: docs/screenshots/poses (before_*, after_*). Tested in test10/test11, log clean.
- Not checked with two real players yet (others' clients drawing the pose).

### 4. Dustyard rebuilt: APPROVED by the owner and son 2026-12-12 ("apply similar to other maps")
- Size 240 -> 300 studs square (+25% width, +56% area). Designed layout replaces random scatter:
  fort in the centre (2 floors + roof, enterable), market street with 9 enterable houses (north), train depot with
  3 walk-through boxcars, platform and station (south), oil yard with tanks, pipes and a derrick sniper perch
  looking down the main road (west), mesa with a ramp (east), corral + two watchtowers (south corners).
- New kit helpers in MapBuilder (reusable for the other maps): spawn, wall (with door/window holes), slab (with
  stairwell), house, boxcar, tank, pipe, rock, fence, cactus, stall, crates.
- Counts: parts 211 -> 1077, lights 8 -> 13, spawns 12 (one ring) -> 23 spread out (0 blocked), build 2.8 -> ~13 ms.
- Walked in play (test12): fort ground -> floor 1 -> roof, 1- and 2-storey houses to the roof, derrick platform,
  mesa top, watchtower, through a boxcar. Fixed on the way: stairwell too narrow, trim band blocking stairs,
  gap at top of ramps, derrick ramp off the platform, spawn on the corral trough.
- Size checks: diagonal ~424 studs; weapon ranges (70-800) and the 400-stud tracer cap still fit; deathY default
  fine; RoundTime/ScoreLimit is item 8. FPS could not be measured (Studio caps an unfocused window at 15 fps,
  the lobby read the same). Not yet played through a real vote onto Dustyard (tested by swapping the map in a match).
- Screenshots: docs/screenshots/dustyard (before_*, after_*).

### 4. Neon Complex rebuilt: APPROVED by the owner 2026-12-12
- Size 200 -> 250 studs (same +25% step as Dustyard). Designed layout replaces 30 random crates:
  reactor centre ringed by low panels; balconies N and S with four enterable rooms underneath each (doors and
  windows, joined inside); two railed catwalks joining the balconies (x = +-62, height 14); two-storey server
  building west (racks downstairs, stairs to floor 1 and roof); two kiosks with roof access, planters with trees and
  a glowing fountain east; neon-topped cover panels and glass screens in the middle.
- k.house got trimMat / floorMat / stairColor / stairMat options (Dustyard unchanged by default).
- Counts: parts 130 -> 438, lights 29 -> 22 (fewer, the neon carries it), spawns 24 -> 24 spread out (0 blocked),
  build 2 -> ~6 ms.
- Walked in play (test15; the vote landed on Neon Complex): N ramp -> balcony -> catwalk across -> S balcony,
  room under the balcony through a door, server building to the roof, both kiosks to the roof.
  Fixed on the way: balcony spawns 1.5 studs too low (inside the floor), kiosk doors blocked by their stairs.
- Ground "after" shot taken 15 studs east of the before viewpoint (that spot is now inside the server building).
- Screenshots: docs/screenshots/neon.

### 4. Frost Outpost rebuilt: APPROVED by the owner 2026-12-12
- Size 260 -> 320 studs (+25%). Designed layout replaces 22 random containers and scatter:
  frozen pond in the middle under the sniper bridge (kept); towers now have a low wall, a snow-covered canopy and
  bridge rails; research station north (two-storey main building, two huts, radio mast, generators); container yard
  south in three rows (walk-through containers, four with ramps to the top) under a yellow gantry crane; log cabin,
  pines and a campfire with log benches west; hangar with fuel tanks and pipes east; snow walls, rocks, ice spikes
  and a snowman in between.
- New kit helpers: container (solid or walk-through), snowman.
- Counts: parts 109 -> 620, lights 18 -> 16, spawns 12 (one ring) -> 26 spread out (0 blocked), build 1.7 -> ~8 ms.
- Walked in play (test16): W ramp -> tower -> bridge -> E tower; station ground -> floor 1 -> roof; hut, cabin and
  container tops; through an open container; into the hangar. No fixes needed beyond my own route mistakes.
- Screenshots: docs/screenshots/frost.

### 4. Jungle Temple rebuilt: APPROVED by the owner 2026-12-12
- Size 250 -> 310 studs (+25%). Designed layout replaces random walls and trees:
  bigger stepped temple whose bottom tier is a hollow chamber (doors on all four sides, pillars, glowing relic),
  stairs N and S to a roofed shrine with the crystal on top, ring of broken pillars kept; stone village north
  (three huts, a well, a two-storey watch house); river with a waterfall, two railed bridges and two tree houses
  east; walled courtyard with a statue south; dig camp (tents, fenced pit, crates) and a two-storey archive west;
  ruined walls between areas, 38 hand-placed trees, bushes.
- Counts: parts 182 -> 674, lights 5 -> 11, spawns 12 (one ring) -> 26 spread out (0 blocked), build 2.3 -> ~9 ms.
- Walked in play (test18): temple stairs over the top and down the other side, through the chamber W->E and via
  the N door, across a bridge and up both tree houses, watch house and archive to the roof.
- Ground "after" shot from 13 studs south of the before spot (a crate stack now sits in front of the old one).
- Screenshots: docs/screenshots/jungle.

### 4. Skyline rebuilt: BUILT 2026-12-13, waiting for the son's verdict (owner said "finish them without me")
- Size: 3 x 3 roofs of 72 studs on a 100-stud grid (was 56 on 80, about +25% across). Roofs sit at three heights
  (30/36/42); every bridge is a railed ramp (6 up over 28). Fall below the rooftops (deathY 10) and you're out, as before.
- Each roof has its own theme: helipad control building (two storeys) in the middle; rooftop garden with fountain,
  hedges and gazebo; construction site with a climbable steel deck and a tower crane; utility roof with a wooden water
  tower, air-con units, solar panels and a shed; two-storey office penthouse with desks and a terrace; giant billboard
  with a sniper catwalk and a small rooftop bar; pool deck with a cabana and hot tub; radio mast with dishes and a
  two-storey equipment building; brick warehouse with a walk-through container and a forklift. City streets far below.
- Counts: parts 534 -> 1180, lights 17 -> 12, spawns 20 -> 34 (0 blocked), build 6.8 -> 13 ms.
- Walked in play: centre -> bridge -> billboard roof -> catwalk ramp onto the catwalk; west ramp onto the construction
  deck; off an edge (eliminated). Fixed after the first look: two low walls on the centre roof stood in front of the
  east and west bridges, and the construction ramp crossed the east bridge path (moved to the west edge).
- Before shots are the approved brightness-pass shots (same layout). Screenshots: docs/screenshots/skyline.

### 4. Foundry rebuilt: BUILT 2026-12-13, waiting for the son's verdict
- Size 240 -> 300 studs (+25%). Designed layout replaces 30 random crates: lava river across the middle (kept, still
  kills) with a casting island under a yellow gantry and a ladle pouring into a glowing crucible; side bridges; high
  catwalks along the east and west walls (top at 14) crossing the river, ramps at both ends. North: two-storey casting
  hall with glowing moulds, conveyor belts with hot ingots, a press you walk under, ore yard with piles, a hopper and
  mine carts on rails. South: storage racks (full-height cover), forklift, one-storey pattern shop, control room on
  stilts with windows over the river (ramp at the back), tank farm with pipes and a pump house. Roof trusses on the
  walls, steel coil stacks, girder piles, chimneys in the corners. Kept darker so the lava carries the scene.
- Counts: parts 102 -> 461, lights 13 -> 12, spawns 14 -> 28 (0 blocked, none on lava), build 1.5 -> 6 ms.
- Walked in play: ramp -> control room through its door; east catwalk south ramp -> over the river -> north ramp;
  across the island; casting hall door -> stairs -> upper floor; into the lava (killed). Fixed after the first look:
  the console screen blocked the control-room windows, and the ladle's pour stream did not line up with its lip.
- Screenshots: docs/screenshots/foundry.
- Seen in shots, not new: the lobby platform (600 up, 3000 studs away) is a small white shape on the horizon when
  you look north from a map. Same on every map; could be hidden by moving the lobby further away or with fog.

### 4. New all-indoor map "The Backrooms": BUILT 2026-12-13, waiting for the son's verdict
- Owner's direction: "make it look like 'the backrooms'". An original take on that liminal-office look: mustard
  carpet, yellow wallpaper, a low 12-stud tiled ceiling with fluorescent panels, and an endless maze of rooms.
- 252 x 252 studs on a 14 x 14 grid of 18-stud cells. A seeded maze generator (same layout every round) carves the
  walls, then knocks extra holes so routes loop instead of dead-ending: Config.BackroomsOpenness (0.3; higher = more
  open). Half the openings are doorways, half fully open. Rooms in the maze: a central pillar hall, an
  abandoned office (desks, chairs, a computer, filing cabinets, a water cooler), a storage room with cardboard boxes on
  pallets, a flooded room (ankle-deep murky water; bullets pass through it), a cubicle farm with mostly dead lights,
  and a green exit sign on one wall. Damp stains on the carpet. About 4% of the lights flicker.
- Lighting (Config.Maps Backrooms): warm Ambient 150,136,94 does most of the work under the ceiling, plus a thicker
  hazy Atmosphere. First try was Ambient 120 -> 130, too olive in unlit corners; the comment gives the darker option.
  Ambience: the machine-room hum already picked for this map (SoundLevels.Ambient_Backrooms 14).
- The vote-card mini view skips the ceiling (new NoPreview part attribute, checked in BuildPreview), so the card
  shows the maze from above.
- Counts: about 920 parts, 23 PointLights, 25 spawns (0 blocked), build 7-12 ms. A flood-fill check found all
  196 cells reachable; walked a diagonal route corner to corner in play (16 s at walking speed). Log clean.
- Fixed after the first look: desks looked like wooden crates (now laminate tops on side panels), cubicle walls were
  dark grey (now beige fabric), the flood water was glassy blue and mirrored the sky (now murky, not Glass), and the
  carpet stains looked like rugs (now darker round blotches).
- Screenshots: docs/screenshots/backrooms.

### Owner feedback from playing test11 (relayed via a side chat, 2026-12-12): now fix-list items 11-13 in CLAUDE.md
1. Coins: 50 per kill (now Config.KillCoins = 20, plus HeadshotBonus, doubled for VIP, in MatchService) and an
   on-screen coin total during matches. Uses the existing Coins field, so the saved-data shape is unchanged.
2. Grenades: new feature. Owner decided (relayed 2026-12-12): G throws; 2 per life, refilled on respawn; a direct
   hit or the blast centre kills instantly, damage falls off with distance; I pick a Roblox-licensed explosion
   sound from the Creator Store and balance it in Config.SoundLevels. Mine to choose, in Config with comments:
   blast radius, fuse time, throw strength. Was going to ask: key, how many per life, damage and radius, fuse time, cook/throw arc,
   whether they cost coins. Server decides throws and explosions (validated remote), same as guns.
3. BUG (regression on item 9): other players still can't be seen holding guns. Code reading so far: the server
   builds WorldGun in WeaponService.attachWorld and welds it to RightHand (GunBuilder.AttachToCharacter); the only
   client code that hides it is Weapons.luau for your own character (LocalTransparencyModifier, local only).
   So the cause is not visible from reading; it needs a real two-player test (Studio Test > Clients and Servers,
   2 players) to see whether the gun replicates, is welded somewhere wrong, or is hidden on the other client.
4. Health on kill (relayed 2026-12-12): heal the killer a little for each kill. Suggest +25, capped at max health,
   Config value with a comment, applied on the server where the kill is credited. Number to confirm with the owner.
   Owner confirmed +25; added to CLAUDE.md item 12.

### 11. Other players' guns not aimed: DONE, approved by the owner 2026-12-13 ("good for now")
- Two-player test (test18) showed the gun does replicate and sits in the hand; the owner clarified the real problem:
  other players don't look like they're aiming. Cause: GunArmPose held both arms straight out with no elbow bend,
  and nothing sent where a player looks, so remote guns never tilted up or down.
- Fix (uncommitted, in test19): new Config.GunArmPose (rifle at the shoulder, elbows bent, old values in a comment);
  new Aim remote (client sends camera pitch when it moves 3+ degrees, at most 10/s; server rejects non-numbers/NaN,
  rate-limits to 20/s, clamps to Config.AimPitchMax and sets the character attribute AimPitch); Poses tilts other
  players' Waist/Neck/Shoulders by Config.AimPitchSplit. Poses now recompiles GunArmPose when the table is replaced,
  so it can be tuned live. One-player check: pitch reaches the server (30 -> 30, -20 -> -20), bad inputs rejected or
  clamped, no script errors.
- BLOCKED: since 2026-12-13 Roblox refuses almost every asset to the Studio account ("User is moderated", HTTP 403):
  most sounds, all avatar body meshes, animations. Bodies render invisible, so the pose can't be judged. Restarting
  Studio didn't help. Owner is checking the account on roblox.com. Next: two-player test, screenshots from Player1
  of Player2 standing/aiming up/down, tune GunArmPose, son approves, commit.
- Test note: edit-mode map builds (ActiveMap left in the Edit workspace) get copied into play tests. Clear them
  before starting a test.
- Verified 2026-12-13 in a two-player test (Foundry): first pose was wrong (gun sideways, left hand up). The gun
  points along the forearm (weld in GunBuilder.AttachToCharacter), and the sideways sign is opposite per arm.
  Tuned live from Player1's view: RightShoulder {65,0,-12}, RightElbow {25,0,0}, LeftShoulder {72,0,48},
  LeftElbow {15,0,0}. Aim pitch seen correctly on the other client (35 -> 35, -30 -> -30), body/gun tilt up and down.
  Screenshots: docs/screenshots/aim. No new Output messages. Build: builds/ArenaStrike-test20.rbxlx.
  Note: tuning was applied with the idle animation overridden on the arms; in normal play the idle animation sits
  under the pose, so it may differ by a few degrees. Tune Config.GunArmPose if it looks off.
- 2026-12-13 owner: hold off on Skyline, Foundry and the indoor map; next is item 5 (gun models, iron sights) and
  the other open items, for a test build for the son.

### Combined test build for the son (owner, 2026-12-13)
Owner: hold the last two maps and the indoor map; build items 5, 12, 10, 13, 6, 7, 8 into one test build.
Decisions: RoundTime 8 minutes for first to 50; vote cards use a live mini view (ViewportFrame); UI feel: smooth the
HUD and kill feed, the rest is Claude's call. Each item is committed on its own so it can be rolled back.

Built: builds/ArenaStrike-test22.rbxlx (2026-12-13). Everything below is waiting for the son's verdict.
- Item 5 (1a1f84f): GunModels.luau, 23-50 parts per gun, iron sights (ring or notch, orange front post), the
  centre dot hides while aiming. Checked: AR and pistol sights line up on screen centre. Not yet looked at: SMG,
  shotgun and revolver aimed, and the red dot and 4x scope in play.
- Items 12 and 10, plus match length (b3646ca): 50 coins per kill, +25 heal per kill, coin counter on the HUD;
  loadout tabs (Primary/Secondary; Optic/Barrel/Grip/Mag/Skins); RoundTime 480, ScoreLimit 50.
  Kill coins and heal are NOT verified yet: they need a two-player test.
- Item 13 grenades (5a994d7): G throws, 2 per life. Server checks the count and cooldown, throws from the head and
  runs the physics. A direct hit or within 4 studs kills; damage falls off to 18 studs; walls block it; your own
  grenade does half damage. Sound: "Explosion Oxyacetylene Gas 1" (9114361763) by ProSoundEffects, the
  Roblox-licensed library. Solo check: count 2 -> 0, explosion seen, self-damage 28 at a few studs, no errors.
  Grenade kills on another player (kill feed "[Grenade]", coins) need the two-player test.
- Item 6 lobby (206b9d9): signs moved onto pillars (title, how-to, two "OBBY this way"), banners on four pillars,
  BillboardGui MaxDistance 160 so "LOADOUT - SHOP - VOTE" no longer shows over match maps, a 15-pad obby with
  2 checkpoints and a gold finish along the back corner (client-side, no rewards; Config.ObbyStepHeight).
  Checked: checkpoint toast fires. Not walked end to end.
- Item 7 vote (8470c15): each card shows a turning mini 3D view of the map (the server builds a light copy of the
  three options in ReplicatedStorage.MapPreviews for the vote and deletes it after; 590-1032 parts each).
  Close (X) after voting and "SHOW MAP VOTE" to reopen. Mini views checked; the close/reopen clicks could not be
  driven reliably through the MCP mouse, so they need a hand test.
- Item 8 HUD (1a5c6b6): health bar slides with a pale "damage taken" trail, hit marker pops and fades, kill feed
  lines slide in and fade out (max 6), death overlay fades in. Config.UIAnimSpeed, KillFeedTime, KillFeedMax.
- Seen in passing: one Jungle Temple spawn put the player on a high green block next to a big cyan neon part.
  Not investigated.
- 2026-12-13 two-player test (owner started it): gun kill gave +50 coins (750 -> 800) and the +25 heal (Roblox's
  own slow regen adds a little on top); grenade direct hit killed Player2, kill feed "Player1 [Grenade] Player2",
  kill counted, 1 grenade left. No errors on server or either client.
- Owner (via side chat): AR sights too beefy. Ring sights now take optional sizes in Config.Weapons[id].Iron (Hole,
  Thick, Stem, Post, Guard); AR set slimmer (ring 0.03 -> 0.015, opening 0.035 -> 0.042, post 0.022 -> 0.015,
  stem 0.1 -> 0.045, guards 0.02 -> 0.012). Still centred. docs/screenshots/guns/ar_slim_before/after.jpg.
  The dark gun body under the sight (charging handle, top rail, stock) is unchanged; next step if still too bulky.
- Owner (via side chat): grenade louder and a visible throw. Config.SoundLevels.Explosion 1.5 -> 2.25. Pressing G
  now plays a throw: first person, the gun dips and a forearm winds back and throws (grenade in hand until release);
  other players see the right arm wind back and swing (Config.ThrowPose, via the "ThrowAt" character attribute).
  The server lets go after Config.Grenade.ReleaseDelay (0.2 s) from the right hand (head if a wall is in the way).
  First person checked solo, no errors. Third person needs the two-player test restarted.
- Two-player check of the throw (Player1 watching Player2): with the right arm the welded rifle swung over the head
  (docs/screenshots/grenades/tp_v1_windup_right_arm.jpg). Switched the throw to the LEFT arm (gun stays in the right
  hand; first-person toss mirrored to the left, grenade leaves the left hand) and fixed the timing so the grenade
  leaves at the end of the forward swing, not at the top of the wind-up. Needs one more two-player look.
- Left-arm throw verified in a two-player test (Skyline, Player1 watching Player2): wind-up (hand behind the head)
  and release (arm forward) read clearly and the rifle stays in the right hand
  (docs/screenshots/grenades/tp_left_windup.jpg, tp_left_release.jpg). Real throw: grenade appeared 2.2 studs from
  the left hand (one frame of travel), count 2 -> 1. No errors on server or either client. Waiting for the son.
- Built builds/ArenaStrike-test23.rbxlx (2026-12-13): test22 plus the slimmer AR sights, louder explosion and left-arm grenade throw.
- Built builds/ArenaStrike-test24.rbxlx (2026-12-13): test23 plus the rebuilt Skyline and Foundry.
- Built builds/ArenaStrike-test25.rbxlx (2026-12-13): test24 plus the new all-indoor map, The Backrooms.
- Built builds/ArenaStrike-test26.rbxlx (2026-12-13): test25 plus item 14 step 1 (Realistic lighting, shadows, snow fix).
- Built builds/ArenaStrike-test27.rbxlx (2026-12-13): test26 plus item 14 step 2 (per-map screen effects) and step 4 (terrain).
- Built builds/ArenaStrike-test28.rbxlx (2026-12-13): test27 plus item 15 (smooth bodies). Note: the test27 file had
  been saved over from Studio with the old Soft lighting; test28 is fresh and has Realistic lighting. Don't save
  over files in builds/ (use File > Save As to another name).
- Built builds/ArenaStrike-test29.rbxlx (2026-12-13): test28 plus item 16 (grenade sound: one explosion).
- Built builds/ArenaStrike-test30.rbxlx (2026-12-13): test29 plus item 16 grenade arc and roll.
- Built builds/ArenaStrike-test31.rbxlx (2026-12-13): test30 plus item 17 quick wins.
- Built builds/ArenaStrike-test32.rbxlx (2026-12-13): test31 plus item 18 muzzle flash.

### Item 14: graphics quality pass (owner request 2026-12-13): steps 1, 2 and 4 built, waiting for the son (test27)
- After all map rebuilds (including the indoor map): raise the graphics quality of every map. Suggest options before
  building: lighting technology (check what is active), shadows, richer materials / MaterialVariants, decals and
  textures, terrain instead of flat parts, atmosphere and post-processing. Keep the approved brightness; watch part
  counts and frame rate.
- Added to the CLAUDE.md fix list as item 14 (owner confirmed 2026-12-13).
- Measured 2026-12-13 (before anything changes):
  - Place lighting: LightingStyle Soft, PrioritizeLightingQuality off, GlobalShadows OFF (no sun shadows anywhere),
    EnvironmentDiffuseScale and EnvironmentSpecularScale 0. Lighting.Technology is deprecated (replaced by the two
    settings above) and scripts can't read it. No terrain, no MaterialVariants. Post effects: Bloom, ColorCorrection,
    SunRays (Config.PostEffects) plus a ColorGrading effect in the place file.
  - Parts / lights per map: Dustyard 1077/13, Neon Complex 438/22, Frost Outpost 620/16, Jungle Temple 674/11,
    Skyline 1180/12, Foundry 461/12, Backrooms ~920/23. Build 6-14 ms each.
  - Frame rate in Studio play (this PC, overview camera): 60 fps (capped) on every map, worst frame about 18 ms. The
    same with the lighting preview below, so no visible cost on this PC. Not measured on a phone or weak PC.
- Previewed on the test client only (not saved): LightingStyle Realistic + PrioritizeLightingQuality on + GlobalShadows
  on. Real sun shadows from every building, tree and prop; neon and lamps light nearby walls; overall brightness
  about the same. Foundry and Skyline's garden roof get noticeably darker (low evening sun, long shadows), and the
  Backrooms gets dimmer and moodier, so those would need their Ambient raised. GlobalShadows alone (Soft style) barely
  shows. Before/preview pairs in docs/screenshots/graphics.
- Options proposed 2026-12-13: (1) lighting upgrade, (2) per-map screen effects, (3) materials and surface detail,
  (4) terrain on outdoor maps. Owner chose step 1 first.
- Step 1 BUILT 2026-12-13, waiting for the son's verdict:
  - LightingStyle Realistic + PrioritizeLightingQuality true. Game scripts are not allowed to set these two (only
    Studio/plugins), so they are in default.project.json under "Lighting" and go into every build. Config comment
    points there. GlobalShadows is scriptable: Config.LightingQuality.GlobalShadows = true, applied in MatchService.
  - Per-map retunes so each keeps its approved brightness (old values in Config comments): Foundry ClockTime 17 ->
    15.5 and more fill light; Skyline ClockTime 17 -> 14 (at 16.3 and 15.5 a skyscraper still shadowed the garden
    roof) and more fill light; Backrooms ExposureCompensation 0 -> 0.7 (the ceiling now blocks the sky).
  - Owner reported mid-step that the snow was too bright: Frost snow colour 235,242,250 -> 205,214,226, Brightness
    2.6 -> 2.2, and a new optional Config.Maps[].LightScale (Frost 0.4) because its lamps made white pools on the snow.
  - Lobby: no change needed, keeps its bright look. Dustyard, Neon Complex, Jungle Temple: no retune.
  - Frame rate unchanged: 60 fps, worst frame about 18 ms on every map (Studio, this PC). Part and light counts unchanged.
  - Neon glows a little less under Realistic lighting (bloom unchanged); candidate for step 2.
  - Lesson: shadows take a few seconds to settle after the map or time of day changes; screenshots taken sooner look
    brighter than the real result.
  - Note for the live Rojo session: the project-file change needs a Rojo reconnect to sync; I set the two values in
    the open Studio place by hand for this test. Builds (test26 on) include them.
  - Screenshots: docs/screenshots/graphics/*_before / *_after (lobby too).
- Owner 2026-12-13: "go ahead with step 2, skip 3 and do 4 as well". Step 3 (materials and surface detail) skipped.
- Step 2 BUILT 2026-12-13 (per-map screen effects), waiting for the son:
  - New optional Config.Maps[].PostEffects: per-map overrides on top of Config.PostEffects (bloom, colour tint,
    saturation). MatchService applies base + map overrides at match start and resets to the base for the lobby
    (checked in play: lobby bloom 0.25 and white tint come back after Results).
  - Neon Complex, Skyline, Foundry: stronger bloom so neon and lava glow again under Realistic lighting. Dustyard warm
    tint, Frost cool tint, Jungle a bit more saturated, Backrooms faint yellow tint with soft bloom. All moderate;
    values with comments in Config.
- Step 4 BUILT 2026-12-13 (terrain on the outdoor maps), waiting for the son:
  - Dustyard (sand, dirt roads painted in, dunes and sandstone along the walls), Frost Outpost (snow, drifts and rocks),
    Jungle Temple (grass, leafy patches, earth banks with slate) now stand on Roblox terrain instead of one flat floor
    part. The play area stays flat; banks only along the walls and kept clear of spawns. The river, waterfall and
    ice pond stay parts (terrain water would make players swim).
  - New kit helpers in MapBuilder: k.ground, k.paint, k.banks. Terrain is written only during MapBuilder.Build; the
    vote-card preview gets plain floor parts instead and never touches terrain. Terrain is cleared at the start of
    each build and when the map is destroyed (lobby return).
  - Config.TerrainGrassBlades = true: animated grass blades on terrain grass (only Jungle Temple). False = flat grass.
  - Smooth terrain shows its surface about 2 studs above the filled block, so fills sit 2 studs lower (floor measured
    at y 0.02).
  - Checks in play: every spawn on all three maps finds ground and is not blocked; build 5-8 ms; terrain cells
    14.9k / 17.6k / 16.7k; parts per map down by one (the floor). 60 fps, worst frame about 18 ms on every map,
    grass blades included (Studio, this PC). Log clean apart from the known DataStore and 203785492 noise.
  - Screenshots: docs/screenshots/graphics/*_terrain*, *_step2 (compare with *_after from step 1).

### Item 15: smooth bodies (owner request 2026-12-13): built, waiting for the son (test28)
- Owner asked for smoother, less blocky characters; offered (A) swap blocky bodies for a free smooth Roblox body,
  (B) a custom Blender character, (C) leave avatars alone. Owner chose A.
- Found: the game spawns each player as their own Roblox avatar (plain LoadCharacter). The owner's avatar uses
  Roblox's free "Man" body, which is the blocky look.
- Built: MatchService spawns through a new loadCharacter helper. It reads the player's avatar once per visit; if the
  body is blocky (no body parts, or the Man/Woman bodies in Config.BlockyBodies) it swaps the five body parts for
  Config.SmoothBodies.Body (default ROBLOX Boy) and spawns with LoadCharacterWithHumanoidDescriptionAsync. Head,
  face, hair, clothes, accessories and skin colour are kept. Any failure falls back to the plain avatar with a
  "[Avatar]" warning. Config.SmoothBodies (Enabled, Body, OnlyBlocky) and Config.BodyPresets (RobloxBoy,
  RobloxGirl, Man, Woman; part ids read from Roblox bundles 109, 108, 238, 239).
- Checked in play: lobby and match characters get the ROBLOX Boy body; still R15 with 15 AnimationConstraint joints
  (no Motor6D), so item 9/11 poses work: gun held, crouch kneels and keeps aiming. Shirt, pants and hair kept.
  Log clean. Character box about 3.6 x 5.3 x 2.0 studs (the Boy body is a little slimmer than Man).
- Not checked: the slide pose (same joints as crouch), and how other players see it (needs the two-player test).
- Idea for later, if the son wants: a rounder head (players currently keep their own head; the owner's is the
  classic square one).
- Screenshots: docs/screenshots/bodies (lineup_* = Man / ROBLOX Boy / ROBLOX Girl on the owner's avatar;
  before_after_foundry = left new Boy body, right old Man body; after_* = in a match).

### Feedback batch 2026-12-13 (owner, son and friends, relayed from a side chat): added to the fix list as items 16-24
Owner confirmed 2026-12-13: added to CLAUDE.md as items 16-24 in this order: grenade double explosion (16), quick wins
(17: Shift Lock off, pistol sprint-fire, 6 of 7 maps in the vote), muzzle flash (18), poses (19), lean (20), AFK (21),
game modes (22); Ranked (23) and ability spins (24) on hold until the owner decides. They come before the older open
items.
Bugs / polish:
1. Character poses still unconvincing: aiming at someone doesn't look like aiming; running with a gun looks stuck to
   the hand instead of held (want a two-handed grip, gun follows the body). Consider real animations (Studio's
   animation generation, the Animation Editor, or an Animation Graph driven by parameters) instead of only
   joint.Transform offsets. Propose options first.
2. Grenades feel off, and one grenade makes TWO explosions. Find the duplicate (client and server both exploding,
   or an event firing twice?).
3. Muzzle flash on shots (own first-person gun and other players' guns).
4. Allow hip-fire while sprinting with the pistol (sprinting probably blocks firing now).
Features:
5. AFK mode.
6. Turn off Shift Lock (probably StarterPlayer.EnableMouseLockOption = false; Shift is also the sprint key).
7. Lean/peek around corners to shoot (e.g. Q/E).
8. Map vote shows 6 of the 7 maps (count as a Config value).
9. Game modes with a mode vote: 1v1, 2v2, 3v3, Ranked, Capture Point, Capture the Flag, Zombie Horde. Needs teams
   and per-mode rules. Ranked needs a saved rating = a saved-data change (owner must OK, ground rule).
10. Ability spins, regular and "lucky" (better odds, costs Robux). Touches Robux code (owner OK needed, ground rule);
    paid random items need PolicyService checks and visible % odds (Roblox policy).

### Item 16: one grenade, two explosions: FIXED 2026-12-13 (owner OK on volume; son to confirm, test29)
- Counted in Studio: per grenade the server made one Explosion, fired one Grenade event, and ran the damage once
  (guarded by a done flag); each client played one sound. So the code was not doubling anything.
- Listening test (owner): the built-in Explosion effect is silent; the sound file "Explosion Oxyacetylene Gas 1"
  (9114361763) played on its own sounds like two explosions. Measured: a small bang at 0 s, the main boom at 1.4 s
  (so the big boom also came 1.4 s after the visual blast).
- First fix tried: start the file at 1.35 s (worked). Owner preferred his own clip instead: uploaded several explosion
  clips to his account (30+ in inventory: Explosion_Clean_1/2, Huge_Explosion_*, Dirt_Explosion_*, Concrete_*, ...).
  Config.Sounds.Explosion is now Explosion_Clean_1 (115615756582347): one bang about 0.1 s in, a rumble to about
  1.5 s, fades by 4.5 s, so no trim needed (the trim code was removed again). Volume kept at SoundLevels 2.25; owner
  says it's right next to the guns.
- Checked with a real thrown grenade in a match: one Explosion, one event, one sound (the new id), same frame. Log
  clean. Next: ask what else about grenades "feels off" (item 16 note), then item 17.
- Upload note: Studio's MCP upload needs the folder approved in Assistant Settings > MCP Permissions; the owner
  uploaded these himself on create.roblox.com instead.
- Grenade arc and roll (owner: "the arc, and the way the grenade rolls around feels off"), built 2026-12-13, test30:
  - Before (measured on a flat test pad, thrown looking straight ahead): rose 0.3 studs above the hand, landed
    17 studs out after 0.28 s, then rolled another 83 studs and was still rolling at 37 studs/s when it exploded
    about 100 studs away. Cause: Roblox gravity is strong (196) and the throw was nearly flat; a ball never stops
    rolling on its own.
  - Change (Config.Grenade, comments there): ThrowSpeed 60 -> 65, ThrowLift 0.2 -> 0.6, new Gravity 0.5 (the
    grenade feels half gravity via a VectorForce), Bounce 0.3 -> 0.2, new RollDrag 6 (rolling dies out once on the
    ground; WeaponService checks the ground each frame and slows it).
  - After, with the real game code: straight ahead lobs 5.6 studs high, lands about 40 studs out, rolls 5-8 studs
    and stops (flat part and terrain grass both checked). Looking up 20 deg: 10.6 high, lands 44 out. Looking down
    15 deg: lands 30 out. One throw on Jungle Temple's real map rolled ~30 studs (likely a slope or tree).
  - Screenshot: docs/screenshots/grenades/arc_before_after.jpg (throws go right to left; red = old flat skim and
    long roll, green = new lob, blue = a higher throw).

### Item 17: quick wins: built 2026-12-13, awaiting the son (test31)
- Shift Lock off. Before: StarterPlayer.EnableMouseLockOption and Player.DevEnableMouseLock were both true, so
  players could toggle Shift Lock (Shift is also sprint). Now false in default.project.json, and MatchService sets
  player.DevEnableMouseLock = false on join as a fallback in case a saved place file loses the project setting.
- Pistol hip-fire while sprinting. Before: every shot while sprinting dropped WalkSpeed 23 -> 15 and the gun
  jerked out of the sprint pose. Now Config.Weapons.Pistol.SprintFire = true (copied into stats by GetStats):
  sprint holds at 23 through shots, the gun comes up to the hip to fire for Config.SprintFireRaise (0.35 s), then
  drops back into the sprint pose. Other guns still stop sprinting to shoot. Server shot checks unchanged.
- Map vote offers Config.VoteMapCount = 6 maps (was hard-coded 3); cards lay out three per row and get shorter
  with two rows. Voting checked (click registers the right card).
- Screenshots: docs/screenshots/quickwins (vote_before/after, pistol_sprint_shot/after).

### Item 22 (game modes): extra mode ideas, relayed 2026-12-13 from a side session (not yet confirmed by the owner)
Inspired by classic N64 arena-shooter party modes: mechanics only, original names, no names, branding or assets
from that game. Per-mode values would go in Config with comments.
- Limited lives: each player gets e.g. 2 lives; last one standing wins.
- Hold the flag: one flag on the map; holding it scores over time; the holder can't shoot (or is slowed); killing
  the holder drops it.
- One special pistol: a single special pistol spawns, kills in one shot, its holder is marked, drops on death.
- One-hit kills: dropped (owner update relayed 2026-12-13).
These would join 1v1/2v2/3v3, Capture Point, CTF and Zombie Horde in the mode vote. Owner to pick the build order
when item 22 starts.
- Update 2026-12-13 (relayed from a side session): item 22 is being handled in its own session, "Game modes and
  mode voting", on its own branch (game-modes worktree). It covers mode voting, teams, 1v1/2v2/3v3, Capture Point,
  CTF, Zombie Horde and the three modes above. Not built in this session. Merge note: item 17 here already changed
  MatchService (VoteMapCount, DevEnableMouseLock on join) and the vote card layout in UI.luau (rows of three).
  Ranked (23) and ability spins (24) stay on hold, pending owner decisions.

### Item 18: muzzle flash: built 2026-12-13, awaiting the son (test32)
- Before: your own gun showed a 0.35-stud yellow square for 0.04 s (about 2 frames); other players' guns showed
  nothing (their tracer started near their head, not the gun).
- Now GunBuilder.MuzzleFlash (values in Config.MuzzleFlash): a neon flame, four star points turned randomly each
  shot, and a short warm PointLight (Brightness 3, Range 10) that lights the gun and nearby walls. Shows 0.05 s
  (measured 0.066 s = 4 frames). Own gun: drawn at ViewScale 0.6 inside the gun model so it moves with it. Other
  players: drawn at their held gun's Muzzle attachment, and their tracer now starts at that barrel. One flash per
  shotgun blast. Size per gun in Config.MuzzleFlash.PerGun (pistol/SMG 0.8, revolver 1.1, sniper 1.3, shotgun 1.4);
  suppressed guns show none (Config.MuzzleFlash.Silenced = 0).
- Checked in Studio: 2 real AR shots made 2 flashes in the viewmodel; the other-player flash appears at the held
  gun's barrel, pointing where the player faces. No leftover flash parts. Log clean.
- Screenshots (docs/screenshots/muzzleflash) hold the flash for the picture; in play it is a 4-frame flicker. The
  other_* pair used a copy of my character standing in front of me (no arm pose, so it is not the item 19 look).
- Still to check with two players: the flash on a real other player while they shoot.
- Note: a second Studio window (the game-modes session's) can stop this window from rendering; screenshots came
  back white until it was back in front.

### Item 19: character poses: built 2026-12-13, awaiting the son (test33)
- Owner chose "A: code poses" (joint.Transform, no uploaded animations).
- Before (item19_before_*): standing, the gun hung low and sideways at the hip with the left hand in the air;
  running, the arm swing pointed the rifle at the sky ("stuck to the hand").
- Now (Poses.luau, values in Config.GunHold): the gun is placed first, in front of the chest, facing where the
  player looks, and both arms are solved onto it (two-bone IK; Roblox's IKControl had no effect on these rigs).
  Right hand on the grip, left hand on the front of the gun, sliding back along it if the arm can't reach
  (LeftSlide). Shoulders turn a little toward the gun (Twist) and the head turns back to face ahead.
  Three stances, blended (GunHold.Blend):
  - Ready: gun at chest height, pointing ahead, follows looking up and down.
  - Aim (right mouse): raised to the eye; sights measured 0.1 stud below and in line with the eye.
  - Sprint: gun angled down across the body; the legs keep running, the gun no longer swings with the arms.
  Your stance is sent to the server with the existing Pose remote (validated against Ready/Aim/Sprint) so other
  players see it. Crouch and slide keep working on top; the grenade throw still uses the left arm.
- Checked in Studio on a test pad: AR ready, aim, sprint, walk, crouch; pistol held two-handed. Log clean (the
  rbxassetid 203785492 type message was already there). Frame rate not measurable here (Studio unfocused = 15 fps
  cap); the cost is two small arm solves per player per frame.
- Still to check with two players: how another player's pose looks while they aim, run and shoot.

### Item 21: AFK mode: built 2026-12-13, awaiting the son (test34)
- Owner went with the suggestion: a toggle plus automatic AFK; AFK players wait in the lobby, skip matches and the
  map vote, and get an AFK tag; any key or click brings them back; no kick of our own (Roblox's own 20-minute idle
  disconnect still applies).
- How: AFK button in the lobby bar, or no input for Config.Afk.IdleTime (90 s) while in a match, with a
  "going AFK in ..." countdown for the last Config.Afk.WarnTime (10 s). Mouse movement counts as input; to come
  back it takes a key, click or tap (after a 1 s grace, so the AFK button's own click doesn't end it).
- Server (MatchService, new AFK remote, boolean only, at most one change a second): sets the player's AFK
  attribute and the tag over the head; an AFK player in a match goes to the lobby; AFK players aren't spawned
  into new matches, their votes are dropped, they don't count toward MinPlayers (a lobby of only AFK players
  waits), and they get no results row or end-of-match coins unless they played that match. Coming back during a
  match spawns you into it. Scoreboard shows [AFK].
- Checked in Studio (IdleTime set to 15 s for the test, then back to 90): button -> AFK, tag and panel shown,
  intermission went back to Waiting; Space -> back, intermission restarted; idle in a match -> countdown, then
  moved to the lobby as AFK; key -> rejoined the running match. Log clean. Not checked: the results-screen rule
  (needs a full match) and how another player sees the tag (two players).

### Item 20: lean / peek: built 2026-12-13, awaiting the son (test35)
- Controls: hold Q to lean left, E to lean right (matches only). Q no longer switches weapons; 1 / 2 and the mouse
  wheel still do. Leaning stops a sprint, isn't possible while sliding, and slows walking (Config.Lean.MoveSpeed 0.8).
- How (values in Config.Lean): the server tilts the upper body 25 degrees at the waist (it turns the waist joint's
  attachment, which replicates), so other players see the lean and the server's own copy of the body, the one
  shots are checked against, leans too. Your camera swings around the waist by exactly as much as your head
  moves (about 0.9 stud), so you can't see more than you show. The view tilts 8 degrees (looks only).
- Server check added in WeaponService: a shot only starts from the claimed camera position if nothing solid is
  between the shooter's body and it; otherwise it starts from the shooter's head. This also closes the old
  10-stud allowance for shooting from behind a wall.
- Checked in Studio (test corner, red target hidden behind a wall edge): before, the target can't be seen; holding
  E shows it. Camera moved 0.87 stud, server head 0.91; roll 8; walk speed 12. A shot from the leaned camera
  reached the target; a faked origin behind the wall was moved back to the head. Q leans left; letting go returns
  the body exactly upright. Log clean.
- Still to check with two players: how the lean looks on another player and hitting a leaning player.

### Item 22: vote screen shows every mode (owner request 2026-12-13)
Owner approved Capture the Flag with 3 captures and the carrier keeping their guns. Master (items 16-21) merged in
(088b8d5); AFK players sit modes out.
Vote screen before: one row of mode buttons under the maps, only the modes playable with the current player count
(solo: 2 of 8, no reason given), and at 1280x600 the whole mode row was off the bottom of the screen
(screenshots/modes/vote_before_1080.jpg, vote_before_600.jpg).
After: panel 1000 wide, maps on the left, all 8 modes as tiles on the right with a one-line rule each
(Config.Modes[*].Vote), modes that can't run greyed with "NEEDS 2+ PLAYERS" (or "NOT THIS ROUND" if
Config.ModeVoteCount picks a subset), and a UIScale that shrinks the panel to fit short or narrow screens
(vote_after_1080.jpg, vote_after_600.jpg). Server still only accepts votes for offered modes. Waiting for the son.
Still to do: two-player smoke test of FFA, TDM and an objective mode on the merged build, plus Horde comeback.
Two-player smoke test on the merged build (2026-12-13): vote showed all 8 modes open with 2 players.
FFA (Frost Outpost): kill counted, "WINNER: Player1" at 50. TDM: Red/Blue assigned, kill scored for Red, match ended
at 35 well before the timer. CTF (Dustyard): grab, capture, 3 captures -> "BLUE TEAM WINS Red 0 - Blue 3".
Zombie Horde: Player2 died in wave 1 -> Down, in the lobby; came back into the map when wave 2 started.
Logs: known noise only (client also shows Roblox CoreGui player-list errors from the local test, not game code).
Note: master's auto-AFK (Config.Afk.IdleTime 90 s) flags scripted test players as AFK mid-match; came back with
their teams kept. Not a bug, but a match where everyone goes AFK keeps running empty until the timer (also true
before game modes).
Son approved Zombie Horde and the new vote screen (2026-12-13). Item 22 is done: all 8 modes approved.
Final master merge: master had nothing new after 088b8d5. Branch claude/game-modes-60d6e5 is ready to merge into master.

### Items 23 (Ranked) and 24 (ability spins): DONE 2026-12-13, approved by the son
- Owner said "yes to all" to docs/RANKED_SPINS_PROPOSAL.md (Q1-Q10), including the six new saved fields:
  Rating, RankedGames, PeakRating, Abilities, Ability, LastFreeSpin (new fields only; old saves get the defaults).
- New: RankedService (Elo, Config.Ranked), AbilityService (abilities, spins, PolicyService check),
  ClientModules/Abilities (F key, cooldown box, Dash, Radar Ping). Changes: MatchService (start/join/finish,
  lobby rank badge), ShopService (EquipAbility, FreeSpin, LuckySpin actions, Lucky Spin receipt), WeaponService
  (Quick Hands reload), Movement (Adrenaline), UI (ABILITIES tab with odds table, rating on lobby card and results),
  Main (Ability and SpinResult remotes; a leaver is rated before saving).
- Decision: "abilities off in rated matches" = off only when a match actually counts (2+ real players in
  FFA/TDM/LMS/CP/CTF). Solo matches, Golden Shot, Keep Away and Zombie Horde keep abilities.
- Second Wind changed slightly from the proposal: the game has no regen delay to shorten, so it heals 4 health a
  second after 3 s without damage (on top of normal regen).
- Checked in Studio (builds/ArenaStrike-ranked1.rbxlx, solo): free spin works once and then shows "ready in 23h 59m";
  lucky spin is granted free in Studio; a duplicate paid 200 coins; an invalid equip is refused. In a match: Radar Ping
  echo and 35 s cooldown, Overshield 100 -> 140 -> 100, Second Wind heals after 3 s, Quick Hands reload 2.1 -> 1.68 s,
  Dash moved 19.6 studs, Adrenaline walk 15 -> 18.8 -> 15. Lobby card shows "SILVER 1000". No errors in the log.
- Two-player test (builds/ArenaStrike-ranked2.rbxlx, local server, 2 players) 2026-12-13: Keep Away correctly did not
  count (RankedMatch false). FFA did (RankedMatch true); Player2 won 1-0: Output "[Ranked] Player1 1000 -> 984 (-16)",
  "Player2 1000 -> 1016 (+16)"; results screen shows +16 / -16 rating (docs/screenshots/ranked/results_after.jpg).
- Not checked yet: the leaver penalty, the ABILITIES tab and spin popup on screen (owner to check by eye)
  (screenshot pending), the restricted-region path (Test > Player Emulator).
- Owner, when publishing: create developer product "Lucky Spin" (25 Robux), put its id in Config.Spins.LuckyProductId,
  answer yes to paid random items in the experience questionnaire.

### Dustyard fixes (owner feedback 2026-12-13, branch claude/game-modes-60d6e5 after fast-forward to master c52b34f)
- Central fort "way too bright": the four roof-corner lamps (PointLight range 40, brightness 2) overlapped and lit
  the whole fort; the lighting engine updates them a few seconds late, so the first lamps-off test looked unchanged.
  Lamps now range 14, brightness 1 (bulbs still glow, light stays on the roof). Map brightness left at the approved
  2.8. Tested live (screenshots/dustyard_fix/fort_before.jpg vs fort_after.jpg).
- "Floating steps": the oil derrick's top was four metal plates at heights 22-34 with nothing holding them.
  Replaced by four legs leaning in from the platform to a crown block, with two cross braces (derrick_before.jpg vs
  derrick_after.jpg, seen in a test place built from this branch).
Son approved both (2026-12-13).

### Built place files opened with Soft lighting (found 2026-12-13, owner OK'd the fix)
Every place built with `rojo build` (including builds/ArenaStrike-final.rbxlx) opened in Studio as LightingStyle Soft
with PrioritizeLightingQuality off, so the item 14 Realistic lighting never showed in them (it only showed when Rojo
synced live). Game scripts can't set these ("lacking capability PluginOrOpenCloud"). Cause: on opening a file Studio
runs a one-time lighting migration unless Lighting carries its "already migrated" attributes. default.project.json now
sets RBX_LightingCompatibilityMigrated and RBX_LightingTechnologyUnifiedMigration on Lighting. A fresh build opens as
Realistic with quality on; the match log confirms it (screenshots/dustyard_fix/fort_after_realistic.jpg).

### Guns overhaul (items 25-29, numbers to confirm with the coordinator), branch claude/weapons-overhaul-20fd78
Plan approved by the owner 2026-12-13 ("Yes, build it"): docs/GUNS_OVERHAUL_PLAN.md. Pictures in
docs/screenshots/guns/overhaul/. Own Studio place: builds/guns-work.rbxlx in the worktree (reloaded from `rojo build`,
the Rojo plugin isn't used; master's port 34872 untouched).
- Investigation (two-player local test): the item 19 two-handed hold does run on other players' characters (weld and
  15 joints found, not throttled out to 250 studs). It looks one-handed because the left hand can't reach the
  handguard and slides back next to the right hand. Avatar assets don't load in this Studio (401 "Authentication
  required"), so test bodies were black and smooth bodies were not tested.
- Item 27, iron sights: APPROVED by the owner 2026-12-13 ("Looks good"). Cause: at rest the post top was exactly on the centre, but each
  shot lifted and tipped the gun model (post top 20-33 px above centre at 1080p; centre landed 39-73% down the post).
  New Config.ADSKick (Lift 0, Tilt 0, Back 1, Sway 0.25): while aiming the kick goes straight back and mouse sway is
  quartered, so the post top stays on centre (measured 0.0 px after a shot on all five iron-sight guns, and in play on
  the AR through single shots and a burst). Front post: a short bright tip (Config.IronPostHeight 0.06, per gun
  Iron.PostHeight) on a thin dark stalk; the bright part was the full 0.15 on the AR. Pictures
  sights_<gun>_before_shot / after_shot (staged just after a shot, red line = screen centre), after_ar_aimed.jpg (play).
- Item 25, grip: APPROVED by the owner 2026-12-13 ("Approved, next"), reworked live with the owner. A first try (gun pulled in close, 80% size)
  made the right elbow fold out behind the back and pushed the AR's stock out through it; the owner said so.
  Now: the right hand holds the pistol grip from the side (the world-gun weld put it on top of the receiver; new
  spot = each gun's HandR + GunHold.RightGripOffset), the left hand cups the handguard from underneath
  (LeftHandRot {0,0,90}, LeftUnder 0.12, elbow pole down), Ready angles the gun 20 degrees across the body, Aim
  puts it at the right shoulder with the head tipped onto it (Aim.HeadTilt), the gun tips up/down around its own
  middle instead of the shoulder (so looking down no longer pulls the front out of the left hand's reach), the
  left hand slides back at most 40% (LeftSlideMax), and other players' guns are 80% size (WorldScale).
  Positions found by a search over the real R15 arm lengths (stock clear of the chest, both hands reach).
  Two-player test (Dustyard FFA): left hand on the AR's front grip in Ready, Aim and Sprint at look angles -40 to
  +40 degrees; stock passes beside the body; SMG, shotgun (hand 0.14 back on the pump), sniper and pistol checked
  from the front. Blocky test bodies only (avatars don't load here). Pictures after_grip_*.jpg, before_grip_*.
  Pistol and revolver (owner: "pistol pose looked bad, rifles looked good"): their own stances in
  GunHold.Pistol, a right-handed two-hand grip like the owner's reference photo, mirrored. Both arms reach
  forward to the middle, shoulders square, sights at the eye when aiming; the left hand sits on the left side of
  the grip with the wrist low and fingers forward and up (Pistol.LeftHandRot {135,0,0}, Pistol.LeftOffset).
  Pictures after_pistol_*.jpg, after_revolver_aim_right.jpg, before_pistol_ready_front.jpg.
- Item 29, red dot: APPROVED by the owner 2026-12-13 ("Approved, next"). The old sight was a boxy dark hood (0.03-stud walls) round a
  small 0.12 window with a tiny ball for the dot. Now an open reflex sight of our own design: low housing with an
  emitter and side buttons, a thin metal frame (0.012, the owner asked twice for thinner) round a wider 0.2 x 0.15
  window of lightly tinted glass, and the reticle drawn on the glass with GUI frames, centred on the sight line.
  Reticle shapes Dot, CircleDot (default), Chevron, Cross; colour, size, tint, window and frame size all in
  Config.Optics.RedDot. Only your own gun draws the reticle; other players see the housing. Tested solo: AR and
  pistol aimed, AR firing (reticle stays on the screen centre), all four shapes. Pictures before_reddot_*.jpg,
  after_reddot_*.jpg.
- Item 26, 4x scope: APPROVED by the owner 2026-12-13 ("Approved, next"). It used to act like the sniper scope (gun gone, black mask) and
  zoomed only to 30 degrees. Now you look through it with the gun on screen: the tube, front bell, turret and
  mounts fade out on your own gun while aiming, a thin eight-sided eyepiece ring frames the view, and a reticle
  (thin cross with thicker outer posts) is drawn on a lens inside the ring. Zoom 25 degrees. The scope is shorter
  (tube 0.45, was 0.75) so it doesn't look like a sniper scope; ring and outer rim thinned twice at the owner's
  request; the turret no longer hangs into the view. Sniper unchanged. Config.Optics.Scope4x: Fov, EyeRelief,
  RingThickness, Reticle (Cross/Chevron/Dot), ReticleColor, LineWidth, LensTint, LensTransparency. Tested solo:
  AR aimed and firing, SMG aimed, hip view; log clean. Pictures before_4x_*.jpg, after_4x_*.jpg.
- Item 28, gun textures (option A): APPROVED by the owner 2026-12-13 ("Approved, finish up"). Materials now go by kind of part: barrels and
  muzzles Metal, grips and butt pads Rubber, sniper scope Metal; the rest still use the skin's material, and all
  colours still come from the skin (checked Default, Desert, Toxic, Gold Rush, Inferno). New detail parts: grip
  panels with ridges, screw and pin heads, ribs on the magazines, checkering on the shotgun wrist. Config.GunLook:
  Materials (barrel, metal, grip, pad; "Skin" = use the skin's) and Details (on/off). No uploads. Parts are tagged
  "@grip" etc. in GunModels; the details list is GunModels.Details. Tested: lineup of all six guns, first person
  in a match; log clean. Pictures before_textures_*.jpg, after_textures_*.jpg. Uploaded textures (option C) are wired but off: Config.GunLook.Textures
  takes an image id per material (Metal, SmoothPlastic) and GunBuilder lays it on as a MaterialVariant tinted by the
  skin. The owner uploaded gun_brushed_metal (100597640203001) and gun_grunge_24 (82810818640806), made from
  D:\Film Assets textures (512px, tileable), but this Studio can't load any online image ("User is not authorized
  to access Asset", also for public images, even signed in and after a restart), so they're not tested and left
  empty. Known bug for the coordinator: asset downloads fail in Studio on this account.

### Items 30, 31, 33: hits, awards, death screen, branch claude/hits-and-awards-d6785b: APPROVED by the son 2026-12-13 (test37-hits)
- Plan: docs/HITS_AWARDS_PLAN.md. Screenshots: docs/screenshots/hits-awards/. Build: builds/ArenaStrike-test37-hits.rbxlx.
- Item 30 (commit 66fc099): damage numbers over whoever you hit, shooter only, from the server's real damage
  (white body, gold HEADSHOT, red KILL, orange grenade; quick hits stack). Config.DamageNumbers. Red screen-edge
  glow when you're hurt, with a brighter arc on the side the hit came from (Config.HurtFeedback, mild by default).
  Roblox's health bar over players' heads is off (Config.ShowOverheadHealth); names, team colours, AFK tag and rank
  badge stay.
- Item 31 (commit 66fc099): 8 award cards on the results screen, one at a time (First Blood, Final Blow,
  Sharpshooter, On Fire, Heavy Hitter, Boom, Survivor, Dead Eye); ties share; minimums so weak rounds don't award.
  Config.Awards (Coins = 0 by default, no coins given). ResultsTime 12 -> 15. No saved-data change.
- Item 33 (commit 3a762f4): body goes limp and stays 6 s, can't be shot/scored/bumped; death screen with RESPAWN
  (after 2 s, Space works too), auto respawn at 5 s (was 3), SPECTATE (arrows / A-D, starts on your killer), LOADOUT,
  SHOP. New remote DeathAction checked on the server. Last Stand out / Horde down now stay and spectate with BACK TO
  LOBBY instead of being sent to the lobby. Config.Death.
- Tested solo in Studio (Zombie Horde and FFA): numbers, headshots, kills, stacking, hurt glow, award cards, body
  falls and stays then fades, respawn timing and the server refusing early respawns, loadout menu while dead,
  spectate bar. Log clean apart from the old DataStore / sound-id messages.
- Two-player local test run by the owner 2026-12-13, "all looked right", logs clean (server and both clients): only
  the shooter sees numbers, player-vs-player hurt glow, no health bar over
  the other player, grenade numbers on a player, seeing the other player's body fall and shooting through it,
  spectating a real player, Last Stand out-of-lives spectating. Approved by the son 2026-12-13.
- Notes for later: Studio screen_capture doesn't draw BillboardGuis (damage numbers); use a desktop screenshot. The
  execute_luau tool resets a Scriptable camera, so the death cam can look off right after a test script runs.
  Daily goals for awards only sketched (would change saved data; needs the owner's OK).
### Item 32: hiding in trees: built 2026-12-13, pending the son's review (branch claude/trees-item32, test38-trees)
Owner and son: players got into trees and shot out unseen. Plan approved by the owner ("Yes, build it").
Own Studio place builds/trees-work3.rbxlx in the worktree (reloaded from `rojo build`; Rojo plugin and port 34876 not used).
- Cause: tree leaves (MapBuilder `k.tree` and the Jungle tree houses) were balls you could walk through
  (CanCollide off) that still stopped bullets. With your head in the leaves you see out (Roblox doesn't draw the
  inside of a part) and your shots start inside the ball so they pass out, while shots coming in hit the leaves.
  Measured over 144 directions: Neon planter tree edge 110 shots out free / 104 in stopped; Jungle tree-house wall
  top 116 / 124; tree-house floor 144 out free.
- Where: Jungle Temple tree houses (standing on the floor puts your head in the canopy; the worst spot), Neon
  Complex 4 planter trees and Skyline 6 rooftop planter trees (stand on the planter by the trunk), some Jungle
  trunk tops. Dustyard, Foundry, Backrooms have no leaves; Frost pines are solid boxes; lobby trees already solid.
- Fix (Config.Trees): `SolidLeaves` true, so no head can go into leaves and they're cover both ways (new kit helper
  `k.leaves`, tags each leaf ball "Leaves"); `TreehouseLeafLift` 6, tree-house leaves sit 6 studs higher so you
  stand on the floor under them; `TopPushSpeed` 16, Movement slides you off if you land on top of a tree's leaves
  (no damage; solid balls could otherwise be stood on). Bushes stay walk-through (below head height).
- Tested solo in Play (log clean apart from the usual DataStore/asset notes): Neon, jumping at 2 planter trees from
  4 sides and a walk round a planter: camera never inside leaves (1734 frames). Jungle: both tree-house ramps and
  every floor corner reached, jumping on the floor, camera never inside the tree-house leaves; jumping right beside
  8 trees the head bumps the lowest leaves and the camera dips 0.3-0.7 studs in for an instant (not a place you can
  stay, body visible). Skyline: jumping at 6 planter trees, max 0.3 studs at a jump. Dropped on top of 5 Neon and 6
  Skyline trees: slid off every time, health 100. Tree-house floor after the fix: 0/144 shots in stopped by leaves.
- Two-player test (local server, 2 players, Jungle Temple FFA, owner started it) 2026-12-13: Player1 on the
  tree-house floor (head not inside any leaves), Player2 on the ground below at (112,33). Each could see the
  other's head (line of sight clear) and five aimed shots through the real Fire remote killed the other, both
  ways. No errors on server or either client. Bushes and the other maps weren't checked with two players.
- Frost pines can still be climbed like stairs and stood on top (in the open, not hidden): left alone.
- Pictures docs/screenshots/trees/ (red block figure = stand-in player): jungle_treehouse_outside/inside,
  neon_outside, skyline_outside, _before and _after; neon_inside_before (no "inside" after: you can't get there).

### Item 34: respawn bug: fixed 2026-12-16, pending the son's review (branch claude/respawn-fix-4a1712, test40-respawn)
Report: "you sometimes respawn with no guns. Or it lets you play after respawning but resets you again shortly after."
- Cause (came in with item 33): on respawn the dead body is moved to the Corpses folder, and Roblox then fires the
  body's `Died` event a second time. `onDied` treated it as a new death of the living player and started another
  5 s automatic respawn. Before the fix it happened on nearly every in-match respawn: second reset about 5 s after
  coming back and Deaths +2 (leaderboard and saved total). By the same code path it
  could cost a second Last Stand life or put a Zombie Horde player "down" again (read from code, not run before the fix).
- Fix (MatchService): `playing[player]` is the character the player is on now. `onDied` only counts for that character,
  once; it is cleared when a respawn starts. New log line "[Match] spawn failed, the character did not finish
  loading" where a spawn used to give up silently (that player would have no guns).
- "No guns" is the same bug (reproduced with two players, 2026-12-16). Normally the repeat `Died` lands before the new
  guns are handed out (character load ~240 ms). When the other player has spawned within about the last second, the
  load can take ~17 ms; the repeat `Died` then lands just after the guns and takes them away. You stay unarmed for 5 s
  until the false reset. Solo it never showed (about 45 deaths). If it's ever seen again, check Output for "equip
  failed" or "spawn failed".
- Two-player test with bots (local server, 2 clients, kills through the real Fire and Grenade remotes, shots kept
  coming at the body, some deaths at the same time and some 0.9 s apart to force the fast load):
  old code, 22 rounds: 35 real deaths counted as 70, 23 resets while alive, 3 unarmed respawns;
  fixed code, 51 rounds: 81 real deaths counted as 81, 0 resets, 0 unarmed, with the fast-load case hit 5 times.
  Mixed RESPAWN (asked for repeatedly, like hammering Space) and automatic. No server warnings in the part of the log
  kept; the two clients' own logs were not read.
- Starting a two-player test without the owner: in Edit mode through execute_luau, inside task.spawn,
  `game:GetService("StudioTestService"):ExecuteMultiplayerTestAsync(2, {})` (the second argument is required). It
  returns what the server passes to `game:GetService("StudioTestService"):EndTest(value)`, which also closes the
  server and client windows.
- Tested solo in throwaway copies (same code + logging, short lobby timers): 24 FFA deaths in a row, 12 RESPAWN and 12
  automatic, 3 of them falling off the map: guns every time, Deaths +1, no second reset. Also AFK while alive and while
  dead and back, lobby death, dying as the round ends, Zombie Horde (before wave 1; down and back next wave, twice),
  Last Stand (one life per death), Golden Shot (gun drops, normal guns after). Log clean apart from the old messages.
  Last Stand / Golden Shot / Horde "down" were run solo by lowering player minimums in the copy.
- Not tested: a real Roblox server, the team modes, the obby's own hazards (the lobby death was forced).
- Noticed, not changed: (1) going AFK while alive leaves your guns in your hands in the lobby. (2) if two spawns for one
  player overlap with a slow first load (forced; could happen joining just as a round starts), you can be "in the match"
  but standing in the lobby. (3) Deaths already saved with item 33 builds may be counted twice; left alone.

### Item 35: map glitches: 2 and 3 fixed 2026-12-16, pending the son's review (branch claude/map-glitches-469d66)
Build: ArenaStrike-test41-maps.rbxlx. Pictures: docs/screenshots/map-glitches/*_before.jpg and *_after.jpg.
DECISIONS (owner, 2026-12-16): fix 2 and 3 below, NOT 1. The way out of Dustyard with Dash stays, as something to find by
accident, so no invisible walls above the border walls. Getting onto the top of a border wall with that jump is fine too:
a quirk for someone to discover. DON'T "FIX" EITHER LATER. Whether a player can stay up there was not tested.
The owner also said to skip the rest of the tests outside the walls.
What changed (MapBuilder, values in Config.MapEdges):
- Border walls reach 8 studs below the ground (WallDepth), so no sky shows under them. Same height above ground.
- Building floors sit 0.05 in from the outer wall faces (SlabInset), so they no longer flicker. Also Frost's open containers,
  and one ruined wall on Dustyard moved by 0.1 for the same reason.
- NEW FINDING, a likely cause of "sky at the bottom of buildings": just after a respawn on Dustyard a thin line of sky ran
  through the sand beside a building, gone 9 seconds later (dustyard_ground_crack_before.jpg). Probably Roblox's terrain
  still loading its detail. Two ground-coloured sheets now lie just under the surface so a crack shows ground, not sky.
  Seen once and never reproduced on purpose, so this fix is NOT proven.
- Terrain sticks out a little past the walls, so on Dustyard, Frost and Jungle an invisible strip along the outside kills
  anyone who lands there (the owner asked that nobody can stand outside).
Checked: sky lines 0 on all six walled maps; flicker 0 on Dustyard, Frost and Backrooms, tiny leftovers on Neon, Jungle,
Skyline and Foundry (not from houses). All seven maps started in Play with a gun in hand, log clean. Dustyard: 24 pushes at
the wall foot, 0 got out. Drops outside Dustyard's walls: 6 of 8 gave one clean death; the other 2 were not valid tests (the
player was still being placed). Then stopped, as the owner asked.
Not checked: drops outside and wall pushes on Frost and Jungle with the new code, standing on a wall top, two players, a phone.

What was found first (before the fixes):
Owner: on most maps you can see the sky at the bottom of the border wall, and at the bottom of a lot of the buildings.
Own Studio place builds/map-glitches.rbxlx in the worktree (a `rojo build`, no live sync, port 34878 not used).
Pictures: docs/screenshots/map-glitches/*_before.jpg.
1. ESCAPE, Dustyard (done in Play): sprint-jump off the parapet of a two-storey house by the north wall, then Dash, and
   you clear the 28-stud border wall and fall outside. The test fired the Dash event for the player instead of equipping
   Dash. By calculation only, two-storey roofs on Jungle Temple and Frost Outpost (station) are also in range; none on
   Neon Complex or Foundry, and none anywhere without Dash. Nothing stands above the walls below the invisible ceiling.
   Proposed: invisible walls from the top of the border walls up to that ceiling (k.arena).
2. SKY UNDER THE BORDER WALL: Dustyard, Frost Outpost, Jungle Temple. Walls stop at y 0; terrain ends at the wall's inner
   face and slopes down there: about -0.6 / -2.4 (corners -3.5) / -1.0 at the wall foot. Jungle's is mostly hidden by grass.
   Foundry has it only at the two ends of the lava river (lava top is at -0.5). Neon Complex and The Backrooms: none.
   Skyline has no border wall. Not an exit: pushed a player at 26 (Jungle) and 30 (Frost) of the lowest spots, 0 got out.
   Proposed: run terrain under the walls and extend the walls below ground (k.ground, k.arena).
3. FLICKERING STRIP ON BUILDINGS, every k.house on six maps (not Backrooms): the ground-floor slab's edges are in the same plane as
   the outer walls, so a 0.4-stud strip at the base flickers; same for each upper floor slab, just under the trim band.
   Frost's open containers have the same at their base. Proposed: pull the slabs in a hair from the wall face.
- Sky directly under a building: NOT reproduced. No building base is more than 0.1 above the ground, also looked at from
  far, zoomed, and at graphics levels 1 and 3. What does show is the strip in 3, and the wall gap behind or through buildings.
- Ruled out: the Jungle "high green block" spawn is the temple top, on purpose, clear. All spawns on all maps are clear.
  Leaning (Q, crouched) against the Frost border wall and station wall: camera stays outside the wall.
- Already known (item 32): climbable Frost pines; jumping by a Jungle trunk bumps the camera into the leaves.
- Seen in passing: from high up, the lobby shows as a tiny shape in the sky. Jungle's two bridges sit 0.2 above the grass.
- Not checked: two players, a phone, the lobby beyond reading its code; Skyline was covered by the face and spawn checks only.
### Items 36, 37, 39: ammo, kill list, lean toggle: built 2026-12-16, pending the son's review (branch claude/ammo-killlist-lean-86eeee, test42-ammo-list-lean)
- Item 36: `UnlimitedAmmo = true` on a mode in Config.Modes (Free for All only). The server gives each gun endless spare
  ammo (`math.huge`) when guns are handed out, so reloading works as before and never runs out; the display shows
  "30 / ∞" (the font draws the sign). All other modes keep their limits. Grenades untouched (2 per life).
- Item 37: a thin strip under the timer: top 3 by kills, plus you (orange, "YOU") when you're not one of them. Equal kills
  share a place (1, 1, 3); "-" until someone has a kill. Config.KillList (Enabled, Top) and `KillList = true` per mode:
  Free for All and Golden Shot, the two modes where your own kills decide the winner. Reads leaderstats, no new remote.
  On windows narrower than 1220 pixels the kill feed starts lower (below the list); before, it ran into the timer panel
  there. On very short screens (phones) the list hides while you're dead, because the death text needs that space.
- Item 39: Config.Lean.Toggle (true). Q/E once = stay leaned, same key = stand up, other key = switch sides. Shift stands
  you up and sprints. Sliding, dying, going AFK and leaving the match clear it for good. Pressing Q/E while running with
  Shift held leans and stops the sprint, as before; press Shift again to run. false = hold, as before. Server unchanged.
  Key hint now says "Q/E Lean on/off".
- Tested solo with real key presses (throwaway copies: same code, short lobby timers): emptying a magazine, automatic and R
  reload, switching guns cancels a reload, respawn, Free for All then Team Deathmatch (30 / 150 again), also limited in
  Golden Shot, Last Stand, Keep Away. Lean: on, off, switch, Shift, slide, Q during a slide, typing in a text box, death,
  respawn, AFK and back, hold mode. Kill list with 5 made-up players (test copy only) on a large window and a phone size.
- Two-player test (StudioTestService, Free for All, Jungle Temple): the other player is seen staying leaned (torso 24
  degrees) and was shot while leaned; list updates on both screens, 1-0 then a 1-1 tie; ammo still unlimited after a kill.
  Logs of server and both clients: only the old DataStore and sound-id messages.
- Not tested: real chat box (a text box was used; simulated keys don't open chat), the Roblox Esc menu, a real Roblox
  server, more than two real players, the list in Capture Point / Capture the Flag / Zombie Horde (off by setting).
- Pictures: docs/screenshots/ffa-list-lean/ (files with "testnames" use the made-up players).
