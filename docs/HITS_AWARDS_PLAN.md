# Items 30 and 31: damage numbers and end-of-match awards (plan, waiting for the owner's yes)

Thread branch `claude/hits-and-awards-d6785b`. Own Studio place in the worktree, Rojo port 34875.
The example pictures (docs/screenshots/feedback/) are for the idea only; everything below is our own design,
built from GUI frames and text (no uploaded images: Studio can't load them on this account right now).

## How it works today (from the code)
- The server already decides every hit: `WeaponService` sums all pellets of one shot per victim, applies the damage,
  then sends the shooter `Remotes.Hit(head, killed)`. The client only uses that for the hit marker and hit sound.
- Grenades send the same `Hit(false, killed)` to the thrower for every player (and zombie) the blast hurts.
- The results screen is one 520 x 380 panel (rank, name, kills, deaths, rating change) shown for 12 s
  (`Config.ResultsTime`). No per-match stats are kept besides kills and deaths in leaderstats.

## Item 30: damage numbers
**What you see:** when your shot lands, a number pops up just above the enemy's head, rises a little and fades.
- Body hit: white number. Headshot: bigger, gold number with a small "HEADSHOT" tag above it.
- Killing hit: the number turns red with a small "KILL" tag (the hit marker already turns red too).
- Grenade damage: orange number.
- Zombies in Zombie Horde get numbers too (same rules).

**Stacking (so automatic fire stays clean):** each enemy has one number. Hits on the same enemy within
`StackWindow` (0.6 s) add to it, so an AR burst shows one number counting up (24, 48, 72...) with a small "pop"
each time, instead of a pile of numbers. After the window passes, the next hit starts a fresh number. A headshot
anywhere in the stack makes the stack gold.

**Only the shooter, only server-confirmed:** the server adds two values to the existing `Hit` event it already
sends only to the shooter: the damage dealt and the victim's character. The client draws the number only when
that event arrives; it never guesses damage. Nothing new for the client to send, so nothing new to cheat with.

**Which number:** the health actually taken off (so a body is always 100 in total, and a shot that finishes
someone on 10 health shows 10). The other choice is the gun's full damage (a sniper headshot would show 200 on a
100-health player). Recommended: health taken off.

**Config (new `Config.DamageNumbers`, each with a comment):** Enabled, TextSize, HeadshotScale, Colors (Body,
Headshot, Kill, Grenade), Lifetime, Rise (studs), StackWindow, MaxDistance, ShowOnZombies.

## Item 30, added 2026-12-13 (owner, via the coordinator): hurt feedback and no overhead health bars
Kept inside item 30 (all of it is "hit feedback"), committed as its own step so it can be judged on its own.

**When you get hit:** a mild red glow fades in at the edges of your screen and fades out within about half a
second. Stronger hits glow a little more (capped, never covers the middle of the screen). A soft red arc on the
side the hit came from (left, right, front, behind) points toward the shooter. No blood, no splatter: just colour.
- Driven by the server: WeaponService (bullets and grenades) and ZombieService (zombie swipes) send the player who
  was hurt a new `Hurt` event with the damage and where it came from. The client never guesses.
- Config `Config.HurtFeedback`: Enabled, Style ("Glow" = soft edge glow, the default; "Off"), Intensity (0 to 1,
  default 0.35), Color, FadeTime, ShowDirection (on/off), DirectionTime.
- Picked over a blood-style effect because the son is young; the glow can be turned up or off by him in Config.

**Overhead health bar:** it is Roblox's built-in Humanoid display (there is no custom health BillboardGui in our
code), which appears over a player once they've been hurt. Fix: every character spawns with its health bar turned
off (`HealthDisplayType = AlwaysOff`), new `Config.ShowOverheadHealth = false`.
What stays: player names over heads (Roblox's default, up to 100 studs), team colours in team modes (the Teams
and flag-carrier highlight are untouched), the AFK tag and the lobby rank badge (both our own BillboardGuis,
separate from the Humanoid display). Zombies already hide their name and health.

## Item 31: awards at the end of a match
**What you see:** on the results screen, a column of award cards slides in next to the scoreboard, one at a time
(about 0.5 s apart). Each card: a coloured badge with a symbol, the award name, who won it and the number behind
it ("SHARPSHOOTER - Sam - 7 headshots"). Your own awards glow gold and play a short sound. Big readable text.

**Proposed awards (8):**
| Award | Goes to | Needs at least |
|---|---|---|
| First Blood | the first kill of the match | 1 kill |
| Final Blow | the last kill of the match | 1 kill |
| Sharpshooter | most headshot kills | 2 |
| On Fire | longest kill streak without dying | 3 |
| Heavy Hitter | most damage dealt | 300 |
| Boom! | most grenade kills | 1 |
| Survivor | fewest deaths | must have 3+ kills |
| Dead Eye | best accuracy (shots that hit / shots fired) | 20 shots fired |

**Ties:** everyone tied shares the award (the card lists both names). If nobody reaches the minimum, the award
is skipped for that match, so short or quiet matches show fewer cards. Team modes: same awards, per player.
Zombie Horde: zombie kills count for the kill awards.

**Stats:** a small new server module (`AwardService`) keeps per-match numbers for each player (kills, headshot
kills, streak, damage, grenade kills, deaths, shots fired and landed), reset at match start, fed by WeaponService
and MatchService. Nothing is saved, so the saved-data shape doesn't change. The awards ride along on the existing
`Results` event.

**Coin bonus (ask):** `Config.AwardCoins` = coins per award won. Default 0 (off). If you want it on, 25 per award
is a moderate start. This only adds to the existing coin balance (no new saved fields).

**Results time:** 12 s is tight to read 8 cards plus the scoreboard. Proposed 15 s (`Config.ResultsTime`).

**Config (new `Config.Awards`):** Enabled, the list (name, colour, minimum for each, so any award can be turned off
or retuned), CardDelay, coin bonus.

## Later (not in this thread): daily goals like the third example picture
Goals such as "get 20 kills today", "5 headshots", "win 2 matches", with a reward you claim. It needs a new saved
field in the profile (today's date, progress per goal, what's claimed), so it changes the saved-data shape and
needs the owner's OK. The per-match stats from item 31 would feed it directly.

## Testing
- Before/after pictures in docs/screenshots/hits-awards/ (hit with today's marker only; today's results screen).
- Two-player local test (Studio Test tab > Clients: 2 Players > Start): body, head and kill numbers, AR stacking,
  shotgun, sniper, grenade; check the other player never sees your numbers.
- A short match to the results screen to see the cards animate in. Output log clean; `selene src` at baseline.
- Build `builds/ArenaStrike-test37-hits.rbxlx`.

## Item 33: death, body fall and the death screen (added 2026-12-13, owner via the coordinator; built after 30-31)
Committed as its own step after items 30-31 are approved (same files: MatchService, UI, respawn).

### How it works today (from the code)
- You die -> the screen darkens with "ELIMINATED BY <name>" -> after `Config.RespawnTime` (3 s) the server spawns
  you again. Nothing to click, no menus, no spectating, no kill cam.
- The body breaks apart (Roblox's default "break joints on death") and vanishes the moment you respawn, because
  spawning a new character deletes the old one.
- Last Stand (out of lives) and Zombie Horde (down until the next wave): after 3 s you're sent to the lobby.
- AFK: going AFK in a match sends you to the lobby; AFK players aren't respawned into matches.

### What changes
**1. The body falls and stays.** On death the body goes limp and drops (a ragdoll: the joints go loose instead of
breaking apart) and stays where it fell for `BodyTime` seconds, then fades out. When you respawn, the old body is
left behind as a "corpse" that:
- doesn't block shots (raycasts pass through it) and can't be hit or killed again (it belongs to no player and has
  no health), so no free kills;
- doesn't block players walking (it only collides with the map, not with characters);
- is cleaned up after `BodyTime` (default 6 s), and all bodies are removed when the match ends.
This uses Roblox's current joint system (the "Avatar Joint Upgrade"): turn off break-joints-on-death and let the
limbs swing on the ball-socket joints they already have.

**2. The death screen** (replaces today's dark overlay; lighter so you can see):
- Top: "ELIMINATED BY <name>" (and the weapon), your K/D this match.
- Buttons: **RESPAWN** (becomes clickable after `MinRespawnTime`, 2 s, with a countdown), **SPECTATE**,
  **LOADOUT** and **SHOP** (the same menus as in the lobby; a new loadout counts from your next spawn).
- If you don't click, you respawn on your own after `AutoRespawnTime` (default 5 s; it's 3 s today).
- The server decides: clicking RESPAWN only asks; the server checks you're dead, in this match, allowed to come
  back (lives, waves) and that `MinRespawnTime` has passed. The timer for the automatic respawn runs on the server.
- Camera: for the first 2 s it looks at your body (and turns toward your killer if they're in sight).

**3. Spectating:** the camera follows another player who is still alive, from behind their shoulder. Arrows on the
screen (and the A/D keys) cycle between players; it starts on the player who killed you. In team modes it shows
teammates first. You can still respawn from spectate whenever RESPAWN is ready.

**4. Mode rules kept:**
- Free-for-all, team modes, Golden Shot, Keep Away, Capture the Flag: respawn as above.
- Last Stand, out of lives: no RESPAWN button. You stay in the match spectating until it ends (instead of being
  sent to the lobby), with a **BACK TO LOBBY** button if you'd rather wait there.
- Zombie Horde, down: spectate until the next wave brings you back (as today, just watching instead of the lobby).
- AFK: unchanged (going AFK still sends you to the lobby; AFK players are never respawned into the match).

### Config (new `Config.Death`, each with a comment)
BodyTime 6, Ragdoll true (false = old break-apart), MinRespawnTime 2, AutoRespawnTime 5 (replaces RespawnTime),
DeathCamTime 2, SpectateEnabled true, OverlayDarkness 0.35.

### Testing
- Before pictures: today's death overlay and body breaking apart.
- Solo: die (fall off the map, grenade on yourself), death screen, respawn click and timer, menus, corpse cleanup.
- Two-player (Studio Test tab > Clients: 2 Players > Start): see the other player's body fall, shoot through it,
  spectate each other, Last Stand out-of-lives spectating to the end of the round.
