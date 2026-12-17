# Arena Strike: master plan

**Owner:** Todd (runs the project). **Judge:** his son (approves every look-and-feel change).
**Purpose of this file:** the guideline every session follows: where the game is, what comes next, in what order,
and what "done" means. Rules for *how* Claude works live in `CLAUDE.md`; the detailed session log lives in
`docs/PROGRESS.md`. The coordinator keeps this file current.

---

## 1. What we're building

Arena Strike: a Roblox arena shooter the son designed. Lobby, mode and map vote, match, results, back to lobby.
Everything is built by code at runtime (maps, lobby, guns, UI), and every tuning number lives in `Config.luau`
so the son can change it himself (see `docs/GAME_GUIDE.md`).

### Version 1 goal
**"Friends can join a published, private copy of the game, play a full evening of matches, and their progress saves."**

v1 is done when:
1. The son has approved every fix-list item (status board below shows no "awaiting the son").
2. The two-player test batch (phase 2) has passed.
3. The known bugs in phase 3 are fixed or consciously accepted.
4. The owner has published a private copy (phase 4), saving works there, and a test evening with friends went well.

### Non-goals for v1
- No new big systems (new modes, new economies) until v1 is done; ideas go to the parking lot (phase 5).
- No uploaded meshes or animations unless the owner asks (procedural parts and code poses are the house style).

---

## 2. How the sessions are organised (coordinator and threads)

- **Coordinator:** the pinned session "Arena Strike — Coordinator" on the main screen. It reads this plan, talks with
  the owner, decides the next step, starts threads, reviews what they report, merges finished work into `master`,
  keeps this plan and `CLAUDE.md` current, and pushes to GitHub when the owner says so.
- **Threads:** one session per fix-list item (or a small batch of related items), started by the coordinator,
  shown in the right-hand pane, nested under the coordinator in the sidebar. A thread does the item end to end
  (before evidence, change, playtest, after evidence, its own PROGRESS.md section, commit on its own branch) and
  reports back. The son's verdict comes to the coordinator, which merges and closes the thread.
- **Cloud sessions:** for code-only work away from this PC. They can't reach Roblox Studio, so their work comes
  back as a branch or pull request and is playtested here before it is merged.
- Details and limits are in `CLAUDE.md` ("Rules for Claude").

---

## 3. Status board (as of 2026-12-13)

| # | Item | Status | Build to test | Next step |
|---|------|--------|---------------|-----------|
| 1 | Recoil | Done | | |
| 2 | Brightness | Done | | |
| 3 | Gun sounds, ambience | Done | | |
| 4 | Maps (7 maps) | Done | | Gaps at the foot of walls and buildings: item 35 |
| 5 | Gun models, iron sights | Done | | |
| 6 | Lobby (signs, detail, obby) | Done | | Obby never walked end to end (phase 3) |
| 7 | Map vote (mini views, close/reopen) | Done | | Close/reopen never hand-tested (phase 3) |
| 8 | Match length (first to 50, 8 min), smoother HUD | Done | | |
| 9 | Crouch and slide poses | Done | | |
| 10 | Loadout category tabs | Done | | |
| 11 | Other players' guns | Done | | |
| 12 | 50 coins per kill, coin counter, +25 heal | Done | | |
| 13 | Grenades | Done | | |
| 14 | Graphics quality (steps 1, 2, 4) | Done | | |
| 15 | Smooth bodies | Done | | |
| 16 | Grenade double explosion; arc and roll | Done | | |
| 17 | Quick wins (no Shift Lock, pistol sprint-fire, 6 maps in vote) | Done | | |
| 18 | Muzzle flash | Done | | Two-player look still open (phase 2) |
| 19 | Character poses (two-handed hold, aim, sprint) | Done | | Two-player look still open (phase 2) |
| 20 | Lean (Q/E) | Done | | Two-player look still open (phase 2) |
| 21 | AFK mode | Done | | Two-player look still open (phase 2) |
| 22 | Game modes (8) and mode vote | Done | | |
| 23 | Ranked | Done | | |
| 24 | Ability spins | Done | | Owner creates the Lucky Spin product when publishing |
| 25 | Two-handed grip for other players (pistol stance too) | Done | | |
| 26 | AR 4x scope you look through (sniper unchanged) | Done | | |
| 27 | Iron sights stay on centre while firing, shorter post | Done | | |
| 28 | Gun textures (materials, detail parts; uploaded textures off until images load) | Done | | Paste the two image ids once Studio can load images |
| 29 | Reflex red dot, 4 reticle shapes | Done | | Two-player look at red dot and 4x |
| 30 | Damage numbers on hits, red hurt glow, no overhead health bars | Done | | |
| 31 | End-of-match achievement awards (daily goals later, needs saved-data OK) | Done | | Daily goals: later, needs saved-data OK |
| 32 | No hiding in or shooting out of trees | Done | | Frost Outpost pines still climbable (see item 35) |
| 33 | Death: body falls, death screen with menus, respawn or spectate | Done | | |
| 34 | Bug: after a respawn, no guns or a second reset shortly after | Done | | |
| 35 | Map glitches, especially at the edges along the bottom of the walls | Built | test43 | Merged; son reviews. Small flicker spots left on Neon, Jungle, Skyline, Foundry |
| 36 | Unlimited reloads in Free for All | Built, two-player checked | test43 | Son reviews |
| 37 | Kill list at the top of the screen (who is winning) | Built, two-player checked | test43 | Son reviews |
| 38 | Gun and scope accuracy: look deeper, improve | Open | | On hold (owner, 2026-12-16): another session; findings and plan first |
| 39 | Lean as a toggle instead of holding the button | Built, two-player checked | test43 | Son reviews |

The newest build, `builds/ArenaStrike-test43.rbxlx`, contains items 1-37 and 39.

---

## 4. Phases

Work in order. Each phase ends with the owner (and the son, for look-and-feel) saying it is done.

### Phase 1: Son's review backlog (no new features)
**Closed 2026-12-16:** the owner reported the son's OK on every item built so far (1-34).
- One sitting with the newest build: the son plays and gives a verdict on every "Built" row above.
- The coordinator turns the verdicts into a list: approved (mark Done), small tweaks (one thread can batch them),
  bigger rework (one thread each).
- **Done when:** every row on the status board is Done or has an agreed rework thread.

### Phase 2: Two-player test batch
One local two-player session (Studio: Test tab > Clients: 2 Players > Start) covering everything that can't be
checked alone:
- Muzzle flash on the other player's gun (18), their pose while aiming, running and shooting (19), their lean
  and hitting a leaning player (20), the AFK tag (21).
- Enemy shot sounds and the one-bang shotgun rule (3), purchase sound.
- Crouch/slide seen from outside (9).
- **Done when:** each check is passed or turned into a bug in phase 3.

### Phase 3: Known bugs and loose ends
From `docs/PROGRESS.md` "Known issues", to confirm in Studio first (some may already be fixed):
- Client fire rate drops at low frame rates (AR ~7.5 shots/s at 15 fps instead of ~10.8).
- Map PointLights may wash out a few seconds into a match (seen in the lobby and the Dustyard fort; check the rest).
- One Jungle Temple spawn put a player on a high block next to a neon part.
- The obby has never been walked end to end; vote close/reopen never hand-tested.
- Noticed during item 34: going AFK while alive leaves the gun in your hands in the lobby; someone joining just as a
  round starts might count as in the match while standing in the lobby (only seen when forced); death totals saved on
  builds with item 33 may be too high (deaths were counted twice).
- **Done when:** each is fixed and checked, or the owner accepts it.

### Phase 4: Publish a private copy (owner's steps; Claude never publishes)
- Owner: File > Save to Roblox, keep it private; Game Settings > Security > enable Studio access to API services
  (so DataStores save).
- Owner: create the Lucky Spin developer product and give Claude its id; set the server size.
- Claude: Config.MinPlayers to 2 for release, final full build, check the publish checklist in PROGRESS.md.
- A test evening with friends; collect feedback.
- **Done when:** progress saves across rejoining, and the friends' evening produced no blocking bugs.

### Phase 5: After v1 (parking lot, not scheduled)
Ideas that came up but were held back: spectating for players who are out in Last Stand, evening light for Neon
Complex and Foundry, more maps, more modes, mobile and controller polish. The owner picks from here after v1.

---

## 5. Inputs the owner provides
- The son's verdicts (phase 1), ideally after one playthrough of each build.
- A second person or second device for the two-player batch, when Claude asks.
- Publishing steps, product ids and game settings (phase 4).
- Any new ideas: tell the coordinator, which adds them to phase 5 or the fix list.

---

## 6. Instructions for Claude at the start of every session
1. Read `CLAUDE.md`, then this plan, then the newest sections of `docs/PROGRESS.md`.
2. Coordinator: say where the project stands on the status board and propose the next step from the current phase.
   Thread: do only the item you were started for.
3. Keep the status board current when an item changes state (coordinator only).

---

## Appendix: the full fix list
Moved here from `CLAUDE.md` on 2026-12-13, word for word (the owner's diagnoses and the closing notes).
The status board above is the up-to-date summary; add new items at the end with the next number.

These diagnoses come from reading the code, not from running it. Confirm each one in Studio before acting on it.

### 1. Recoil is out of control (the AR for sure, probably every gun) — DONE 2026-12-12
Closed: fixed as a true camera offset, confirmed in Studio, approved at Config.RecoilScale 1.2 (see docs/PROGRESS.md).

Likely cause, in ClientModules/Weapons `step`: every frame it runs
`cam.CFrame = cam.CFrame * CFrame.Angles(math.rad(recoilP), math.rad(recoilY), 0)`.
The comment calls this a visual offset. But Roblox's default camera builds each new frame from the camera's current look direction, so the rotation gets baked in and then applied again on top of itself the next frame. The decaying value ends up acting like a speed, not an offset. By my arithmetic one AR shot (Recoil 1.0, which adds 1.4) totals about 16 degrees of climb at 60 fps, never recovers, and is worse at higher frame rates. Sideways recoil random-walks the same way. All six guns share this code, so expect all of them to be affected in proportion to their Recoil stat.

Confirm it: log camera pitch before a single shot and one second after. If the view has not returned, this is the bug.

Fix direction: make it a true offset. Track what was applied last frame and apply only the difference, so the kick rises and then recovers, and the result no longer depends on frame rate. Then tune. Starting target: a full AR magazine fired from the hip with no compensation climbs roughly 4 to 6 degrees and stays controllable, less when aiming; the shotgun, revolver and sniper kick hard once and settle. Add a global recoil scale and recovery speed to Config.

### 2. Too bright — DONE 2026-12-12
Closed: moderate per-map pass approved as is; before/after shots in docs/screenshots/brightness (see docs/PROGRESS.md).
What I found:
- Config.Maps[*].Lighting and Config.LobbyLighting set Ambient and OutdoorAmbient between about 110 and 230 per channel. That much ambient light flattens shadows and washes everything out.
- Brightness is 3 to 3.5 everywhere, and the lobby, Neon Complex and Foundry add ExposureCompensation of 0.3 to 0.5.
- Every Atmosphere uses Haze = 1 and Glare = 0.2 with a pale Color, at Density up to 0.3.
- MatchService adds Bloom with Threshold 1.1, and the lobby and maps are full of Neon parts and PointLights at Brightness up to 4 with Range up to 75 (Neon Complex has around twenty).
- LobbyBuilder's comments say it was made bright on purpose, so the target is a balanced look, not a dark one.
- The place file sets no Lighting properties at all, so check which lighting technology is active.

Tune the lobby and each of the six maps separately and keep each one's mood. Neon Complex and Foundry may read better darker, so the neon and lava carry the scene. That is a suggestion for my son to accept or reject.

### 3. No gun sounds — DONE 2026-12-12
Closed: Creator Store sounds picked by the owner and son, per-gun shots and reloads, map and lobby ambience, levels balanced in Config.SoundLevels; no match music by choice (see docs/PROGRESS.md).
The audio code is wired up and called (Shot, ShotSilenced, Reload, Hit, Headshot, Kill, Switch, Empty, Click, Slide; Purchase is defined but never played). Every id in Config.Sounds and Config.Music is an empty string, and Audio.Play returns early on an empty id. The fix is asset ids, not new plumbing.

- I have a library of gun sound files. Roblox only plays audio that has been uploaded to Roblox, so I have to upload them and give you the asset ids. Early on, send me one list of every sound you need with a short description of each (for example "sniper shot: one heavy crack with a long tail") so I can pick and upload them in one go. Anything I can't supply, look for in the Creator Store through the MCP asset search.
- Add per-weapon shot and reload sounds in Config.Weapons, falling back to the generic ones, so the sniper does not sound like the SMG.
- Preload the sounds so the first shot is not silent or late, and vary pitch slightly from shot to shot so automatic fire does not sound mechanical.
- The game uses Sound instances. Check the current Roblox audio docs before building on that, in case a newer API is now preferred.

### 4. Maps are too small and too empty — seven maps built; Skyline, Foundry and the indoor Backrooms await the son (test25)
Status 2026-12-13: Dustyard, Neon Complex, Frost Outpost, Jungle Temple approved; Skyline, Foundry and the new all-indoor "The Backrooms" built, pending review (see docs/PROGRESS.md).
What I found in MapBuilder:
- Arenas are 200 to 260 studs square (Skyline is a 3 by 3 grid of 56-stud rooftops). At the 23 studs per second sprint, that is about ten seconds wall to wall.
- Size is not one number. Walls, towers, ramps and spawn rings are hard-coded offsets, so enlarging a map means laying it out again, not changing the `arena()` argument.
- Cover is mostly single crates from random scatter loops, and those loops reject many placements, so the real count is well under the loop count. Nothing can be entered, and there is little height outside the towers.

Direction (a starting point; confirm the numbers with us):
- About double each map's width, to roughly 450 to 500 studs.
- Design the layout instead of scattering it: a central landmark, four to six distinct areas, clear routes between them, buildings you can enter with doors and windows, upper floors and catwalks, and a mix of low and full-height cover. Avoid long open sightlines except where a sniper lane is intended. Add themed props so each map has things in it beyond cover.
- Spread at least twenty spawn points through the map instead of one ring, and keep the existing farthest-from-enemies pick.
- Check what moves with size: weapon ranges in Config (shotgun 70, SMG and pistol 200, AR 350, sniper 800), the 400-stud tracer cap in the client, damage falloff, RoundTime and ScoreLimit pacing, deathY, and the server's player limit.
- Maps are rebuilt from Parts every round. Report part and light counts before and after, and watch build time and frame rate.

Rebuild Dustyard first and get our approval on size and density before touching the other five.

### 5. Gun models are not good enough
GunBuilder.Build assembles each gun from the three to six boxes listed in Config.Weapons[id].Parts, plus a few small boxes for attachments. That is why they look like stacked bricks.

Several systems hang off that geometry and have to keep working: skins recolor parts by role (main, accent, dark), attachments are placed from Rail, Muzzle, GripPos and MagPos, first-person hands use HandR and HandL, and aiming lines up using Sight.

- Route A, try first: keep the guns procedural but far more detailed. Extend the Parts format with shapes and rotation (cylinders for barrels and scopes, wedges for stocks and grips) and build each gun from several dozen parts with a recognisable silhouette: receiver, handguard, barrel, stock, grip, trigger guard, magazine, sights, rail.
- Route B, only if we ask for it: real meshes, from the Creator Store or Studio's mesh generation. It looks best, but a textured mesh does not recolor by role, so the skin system and every anchor point would need rework. If you insert anything from the Creator Store, inspect it and remove any script you did not write.

Show each gun in the loadout preview, in first person from the hip, and aimed. The sights must still line up with the centre of the screen.

### Added 2026-12-12 (owner and son's wish list, after the items above)
These extend items 3 to 5 and add two new ones. Same rules: before/after evidence, moderate steps, son approves each.

- Item 3 (sounds), extra: ambient sound per map and for the lobby (requested in docs/SOUNDS.md), lobby music,
  the slide sound. All need uploaded ids from the owner.
- Item 4 (maps), changed direction: "slightly larger" with more detail and some indoor areas, rather than doubling.
  Confirm the size with us on Dustyard first. Add one new map that is entirely indoors.
- Item 5 (guns), extra: proper iron sights you look through when aiming (rear notch or ring lined up with the
  front post on the screen centre), and the crosshair centre dot disappears while aiming.

### 6. Lobby
- The two billboards sit behind the pillars; mount signs on the pillars instead.
- Better detail overall, keeping the bright cheerful look and the 0.7 light brightness that was approved.
- An obby or another small minigame to play while waiting.
- The "LOADOUT - SHOP - VOTE" sign is visible in the sky over match maps; fix it here.

### 7. Map vote screen
- A picture of each map on its vote card. Maps are built by code, so either a live mini view (ViewportFrame) or
  screenshots that the owner uploads as images. Suggest which before building.
- Let players close the vote screen after voting (and reopen it while the vote is running).

### 8. Match length and UI feel (added 2026-12-12)
- First to 50 kills (Config.ScoreLimit is 30). RoundTime is 300 s, so with few players most matches would end on
  the timer instead; suggest a matching RoundTime and confirm with us.
- In-game UI smoother: ask what feels rough first (menus popping instead of sliding or fading, the HUD, kill feed,
  hit markers, frame drops when menus open) and confirm before changing anything.

### 9. Crouch and slide animations (added 2026-12-12) — DONE 2026-12-12
Closed: code-driven poses for crouch, slide and gun-holding arms, smaller hitbox while crouching/sliding, third-person gun fixed; approved by the son (see docs/PROGRESS.md).
Crouch and slide only lower the camera; the body stays standing, so other players see someone gliding upright.
R15 characters now use AnimationConstraint joints (Avatar Joint Upgrade), so poses are set through joint.Transform,
not C0. The same change breaks GunBuilder.AttachToCharacter (shoulder.C0 is read-only): other players never see a
gun in your hand ("[Weapon] world gun failed" in the log). Fix both together.

### 10. Loadout menu categories (added 2026-12-12)
Items should show up in their proper categories in the loadout menus. Which items are wrong is not yet confirmed.
What the code does now (UI.luau renderLoadout): all six weapons sit in one list with only a small PRIMARY/SECONDARY
tag per row; attachments are already grouped by Optic/Barrel/Grip/Mag per Config.Weapons[id].Categories; skins are
one list.
Owner confirmed 2026-12-12: weapons, attachments, skins etc. all feel like one general list; everything should be in
its own category. Plan: category tabs (Primary, Secondary in the weapon panel; Optic, Barrel, Grip, Mag, Skins in the
right panel) so only one category shows at a time. Show the son a before/after of the menu.

### 11. Other players can't be seen holding guns (added 2026-12-12, regression on item 9) — DONE 2026-12-13
Closed: gun was visible; the pose did not look like aiming. New arm pose plus aim pitch shared with other players (see docs/PROGRESS.md).
Reported by the owner from test11. Item 9's fix showed the gun in single-player screenshots, but another player
still doesn't see it. Needs a real two-player test. Do this one first (owner's choice), before Skyline.

### 12. Coins: 50 per kill and a coin counter in matches (added 2026-12-12)
Config.KillCoins is 20 now (plus HeadshotBonus, doubled for VIP, in MatchService). Show the player's coin total
on screen during matches. Use the existing Coins field; the saved-data shape stays as it is.
Also heal the killer +25 health per kill, capped at max health (owner OK 2026-12-12), as a Config value with a
comment, applied on the server where the kill is credited.

### 13. Grenades (added 2026-12-12)
Owner decided: G throws; 2 per life, refilled on respawn; a direct hit or the blast centre kills instantly and damage
falls off with distance; pick a Roblox-licensed explosion sound from the Creator Store and balance it in
Config.SoundLevels. Blast radius, fuse time and throw strength are ours to choose, in Config with comments. Free (no
coin cost) unless the owner says otherwise. Server validates throws and explosions. After the maps.

### 14. Graphics quality (added 2026-12-13, owner) — steps 1, 2, 4 built (step 3 skipped), awaiting the son (test27)
Raise the graphics quality of every map. Suggest options before building, for example: lighting technology (check
what is active), shadows, richer materials / MaterialVariants, decals and textures, terrain instead of flat parts,
atmosphere and post-processing. Keep the approved brightness, and report part counts and frame rate before and after.

### 15. Smooth bodies (added 2026-12-13, owner) — built, awaiting the son (test28)
Players spawn as their own Roblox avatar, and blocky ones look like stacked boxes. Owner chose option A: swap blocky
bodies for a free smooth Roblox body (Config.SmoothBodies, default ROBLOX Boy), keeping each player's head, face,
clothes and colours. The rig stays R15 so poses, hitboxes and the held gun keep working.

### Added 2026-12-13 (owner, son and friends' feedback batch; order confirmed by the owner)
Do these in this order, before the older open items (5, 6, 7, 8, 10, 12, 13). Same rules: before/after evidence,
moderate steps, son approves each. Details in docs/PROGRESS.md ("Feedback batch 2026-12-13").

### 16. One grenade makes two explosions — FIXED 2026-12-13; arc and roll retuned (son to confirm in test30)
Cause: the explosion sound file itself had two bangs (small one at 0 s, main boom at 1.4 s); the game made one blast,
one sound and one damage pass. Replaced with the owner's own clip Explosion_Clean_1 (see docs/PROGRESS.md).
Find the duplicate (client and server both exploding, or an event firing twice?) and fix it. Grenades also "feel
off": ask what feels wrong once the double explosion is gone.

### 17. Quick wins — built 2026-12-13, awaiting the son (test31)
- Turn off Shift Lock (probably StarterPlayer.EnableMouseLockOption = false; Shift is also the sprint key).
- Allow hip-fire while sprinting with the pistol.
- Map vote shows 6 of the 7 maps, with the count as a Config value.

### 18. Muzzle flash — built 2026-12-13, awaiting the son (test32)
On shots, on your own first-person gun and on other players' guns.

### 19. Character poses (aiming, running with a gun) — built 2026-12-13, awaiting the son (test33)
Aiming at someone doesn't look like aiming; running looks like the gun is stuck to the hand. Want a two-handed grip
and a gun that follows the body. Propose options first: real animations (Studio animation generation, Animation
Editor, an Animation Graph driven by parameters) versus better joint.Transform poses. Needs the two-player test.

### 20. Lean / peek around corners — built 2026-12-13, awaiting the son (test35)
For example Q/E, so players can shoot around cover. Keep hits server-checked.

### 21. AFK mode — built 2026-12-13, awaiting the son (test34)
Ask what it should do (sit out of matches, kick after a time, a toggle) before building.

### 22. Game modes and a mode vote — DONE 2026-12-13
Closed: 8 modes (FFA, Team Deathmatch, Last Stand, Golden Shot, Keep Away, Capture Point, Capture the Flag, Zombie
Horde) with a mode vote showing every mode and its rule; all approved by the son (see docs/PROGRESS.md).
1v1, 2v2, 3v3, Capture Point, Capture the Flag, Zombie Horde. Needs teams and per-mode rules; start with the simpler
modes and confirm each one's rules with us.

### 23. Ranked — DONE 2026-12-13
Closed: Elo rating in FFA/TDM/LMS/CP/CTF (2+ real players), tiers, results +/- rating; two-player test passed; approved by the son (see docs/PROGRESS.md).
Needs a saved rating, which changes the saved-data shape in DataService (ground rule: owner must OK it first).

### 24. Ability spins (regular and paid "lucky" spin) — DONE 2026-12-13
Closed: six abilities (F), daily free spin, 25 Robux lucky spin with odds shown and PolicyService check; approved by the son. Owner creates the Lucky Spin product when publishing (see docs/PROGRESS.md).
Touches the Robux code (ground rule: owner OK first). Paid random items need PolicyService checks and visible % odds
for every prize (Roblox policy).

### 25-29. Weapons overhaul (added 2026-12-13, owner and son) — DONE 2026-12-13
Grip looked one-handed to others, AR scope behaved like the sniper's, shots landed mid-post on iron sights, guns
needed better textures, red dot in a Rainbow Six Siege-inspired (original) style. Plan: docs/GUNS_OVERHAUL_PLAN.md.

### 30. Damage numbers (added 2026-12-13, owner and son)
Numbers pop up over an opponent when your shots land (headshots stand out), shown only to the shooter after the
server confirms the hit.

### 31. Achievement bulletins at the end of a match (added 2026-12-13, owner and son)
Per-match awards on the results screen. Daily goals with claimable rewards would change the saved-data shape:
only with the owner's OK, as a later step.

### 32. Trees used as hiding spots (added 2026-12-13, owner and son)
Players get into or onto trees and shoot out while staying out of sight. Trees must not work as hiding spots.

### 33. Death: body falls, death screen (added 2026-12-13, owner and son)
On death the body falls to the ground instead of vanishing at once. While dead you can open the menus, choose to
respawn, or watch the ongoing match. Item 30 also gained (same date): a subtle red flash when you are hit, and no
health bar over opponents' heads.

### 34. Respawn bug: no guns, or reset again shortly after (added 2026-12-16, owner and son)
After dying and respawning you sometimes have no guns, or you can play for a moment and are then reset again.

### 35. Map glitches (added 2026-12-16, owner)
Look for glitches on the maps, especially around the map edges at the bottom of the walls. Owner: on most of the
maps you can see the sky at the bottom of the border wall around the map, and the same at the bottom of a lot of the
buildings. Do that one first. Lead (from reading the code, not checked in Studio): border walls and buildings stop
exactly at ground level (`k.arena`, `k.box`), while the terrain floor on Dustyard, Frost Outpost and Jungle Temple
(`k.ground`, item 14) ends at the inner face of the wall, and smooth terrain can sit lower or slope away at its edge.
Owner, 2026-12-16: leave these in on purpose, as quirks for players to discover: the way out of the map (roof jump
plus Dash on Dustyard, maybe Jungle Temple and Frost Outpost) and standing on top of the border wall.

### 36. Unlimited reloads in Free for All (added 2026-12-16, owner and son)
Read as: the spare ammo never runs out, but you still reload each magazine. Server side (`WeaponService`, `Reserve`),
a setting per mode so other modes keep limited ammo; the ammo display shows an infinity sign.

### 37. Kill list at the top (added 2026-12-16, owner and son)
A small always-visible list at the top of the match screen showing who is winning by kills (the full scoreboard is
on TAB). Should also show your own place. Must not cover the timer, score or kill feed, and team modes keep their
team scores.

### 38. Gun and scope accuracy (added 2026-12-16, owner and son)
Look deeper into gun and scope accuracy and make it better if possible. Measure first, then show a plan; it changes
how every gun feels, so the son judges. Lead (from reading the code, not measured): `WeaponService` adds spread for
moving (0.04 degrees per stud/s) equally whether aiming or not, so a scoped sniper, perfect when still, can miss by
roughly 0.6 degrees at walking speed. Also check each sight and scope against the real impact point, and the server's
view of "aiming" against what the player sees.

### 39. Lean toggle (added 2026-12-16, owner and son; extends item 20)
Now you hold Q or E to lean. They want it more like a toggle ("lean lock"): press once to lean and stay leaned, press
the same key again to stand up, press the other key to switch sides. Sprinting, sliding, dying and leaving the match
still end the lean. A Config.Lean setting picks toggle or hold, with toggle as the default.
