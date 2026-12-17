# Arena Strike: how to tune the game, and what every mode is

## Part 1: Changing settings yourself

Almost every number in the game (how many kills to win, how hard guns kick, how many grenades you get, what the
game modes do) lives in **one file**:

    src/ReplicatedStorage/Shared/Config.luau

Every setting has a comment after `--` that says what it does. Change the number, save, test.

### The steps

1. **Open the file** in a text editor (VS Code is best; Notepad works). It is in the `Roblox Game` folder on the Desktop.
2. **Find the setting.** Press Ctrl+F and search for its name, for example `ScoreLimit`.
3. **Change only the number** (or `true` / `false`). Leave the name, the `=`, the commas and the `--` comment alone.
4. **Save** (Ctrl+S).
5. **Get it into Studio.** Either:
   - *Live:* if Rojo is running and the Rojo plugin in Studio says **Connected**, your change is already in Studio.
   - *New file:* in a terminal in the `Roblox Game` folder run `rojo build default.project.json -o builds/MyTest.rbxl`,
     then open `builds/MyTest.rbxl` in Studio.
6. **Press Play** and see how it feels. Don't like it? Put the old number back.

### Rules so you don't break anything

- Always change things **in the file**, not inside Studio. Rojo copies the file into Studio and will wipe changes
  made in Studio.
- Change **one or two things at a time**, then test. If something breaks, you know what did it.
- Keep the punctuation: every line inside `{ }` ends with a comma, text is in "quotes", and `true`/`false` have no quotes.
- If the game won't start after a change, look at the **Output** window in Studio (View > Output). The red line
  names the file and line number. Usually it's a missing comma or quote. Undo with Ctrl+Z.
- Before a big round of changes, ask Dad to save a copy (or commit in git), so you can always go back.

### Settings you'll probably want to play with

| What | Setting to search for | Now |
|---|---|---|
| Kills to win (Free for All) | `Config.ScoreLimit` | 50 |
| Match length (seconds) | `Config.RoundTime` | 480 (8 min) |
| Seconds to wait before respawning | `Config.RespawnTime` | 3 |
| Coins per kill | `Config.KillCoins` | 50 |
| Health back per kill | `Config.KillHeal` | 25 |
| Maps shown in the vote | `Config.VoteMapCount` | 6 |
| Recoil for every gun | `Config.RecoilScale` (0.5 = half, 2 = double) | 1.2 |
| One gun's damage, fire rate, mag, range | inside `Config.Weapons`, e.g. `AR = {` then `Damage`, `RPM`, `Mag`, `Range` | per gun |
| Grenades per life, blast size, fuse | `Config.Grenade`: `PerLife`, `Radius`, `Fuse` | 2, 18, 2.5 |
| How far you can lean around corners | `Config.Lean`: `Angle` | 25 |
| Lean: press once (true) or hold the key (false) | `Config.Lean`: `Toggle` | true |
| Kill list under the timer: on/off, how many leaders | `Config.KillList`: `Enabled`, `Top` | true, 3 |
| Unlimited spare ammo in a mode | `UnlimitedAmmo = true` in that mode in `Config.Modes` | Free for All |
| How low you crouch / slide | `Config.CrouchDrop`, `Config.SlideDrop` | 1.2, 1.6 |
| Sound volumes (one sound) | `Config.SoundLevels` (bigger = louder) | per sound |
| Muzzle flash size and brightness | `Config.MuzzleFlash` | |
| Lobby obby difficulty | `Config.ObbyStepHeight` (bigger = harder) | 2 |
| AFK timer | `Config.Afk`: `IdleTime` (seconds) | 90 |
| Ability strength and cooldowns | `Config.Abilities` | per ability |
| Spin odds | `Config.Spins`: `FreeOdds`, `LuckyOdds` (each must add up to 100) | |
| Ranked tiers | `Config.Ranked`: `Tiers` | |
| Team names and colours | `Config.TeamNames`, `Config.TeamColors` | Red, Blue |
| Friendly fire in team modes | `Config.FriendlyFire` | false |
| Anything about a game mode | `Config.Modes` (see Part 2 for each mode's settings) | |

**Careful with:** the Robux settings (`Config.Gamepasses`, `Config.Products`, `LuckyProductId`). Leave those to Dad.

## Part 2: The game modes

Players vote for a **map and a mode** before each match. A mode that needs more players than are in the server shows
greyed out with "NEEDS 2+ PLAYERS". Every mode's settings are in `Config.Modes`. The `Vote = "..."` line is the
text shown on the vote screen, so you can reword it.

### Free for All
- **Teams:** none, everyone for themselves. 1+ players.
- **Objective:** get kills. **First to 50 kills wins.** If time runs out (8 min), most kills wins.
- **Counts for Ranked:** yes.
- **Tune:** `Config.ScoreLimit`, `Config.RoundTime`.

### Team Deathmatch
- **Teams:** Red vs Blue, balanced automatically (1v1, 2v2 or 3v3 depending on who's in). 2+ players.
- **Objective:** every kill scores a point for your team. **First team to 35 kills wins.** Friendly fire is off.
- **Counts for Ranked:** yes.
- **Tune:** `ScoreLimit = 35` in the TDM entry. Remove the `--` in front of `ScoreLimitByTeamSize = {15, 25, 35}` to
  use a different target for 1v1, 2v2 and 3v3.

### Last Stand
- **Teams:** none. 2+ players.
- **Objective:** everyone has **2 lives**. Lose both and you're out and watch. **Last player alive wins.** If time
  runs out, most lives left wins, then most kills.
- **Counts for Ranked:** yes.
- **Tune:** `Lives`.

### Golden Shot
- **Teams:** none. 2+ players.
- **Objective:** a **golden pistol** appears in the middle of the map. Whoever holds it **kills in one hit**, but
  can't switch guns, and everyone sees a "GOLDEN GUN" label over their head. Drop it by dying.
  **First to 25 kills wins.**
- **Counts for Ranked:** no (too much luck).
- **Tune:** `ScoreLimit`, and inside `Carry`: `Damage`, `PickupDelay`, `Skin`.

### Keep Away
- **Teams:** none. 2+ players.
- **Objective:** grab the **flag** and hold on. While carrying it you move at 80% speed and only have a pistol.
  **First to hold it for 60 seconds in total wins.** Kill the carrier to make them drop it.
- **Counts for Ranked:** no.
- **Tune:** inside `Carry`: `HoldToWin`, `SpeedMul`.

### Capture Point
- **Teams:** Red vs Blue. 2+ players.
- **Objective:** a **circle** sits on the map. Your team scores **1 point a second** while your team is inside it and
  no enemies are. If both teams are inside, nobody scores (the circle turns orange). **First to 100 points wins.**
  Kills don't score here; they just clear the circle.
- **Counts for Ranked:** yes.
- **Tune:** `ScoreLimit`, and inside `Point`: `Radius`, `PointsPerSecond`.

### Capture the Flag
- **Teams:** Red vs Blue, each with a flag at its base. 2+ players.
- **Objective:** run to the **enemy base**, grab their flag, and carry it back to **your base while your own flag is
  home**. That's a capture. **First to 3 captures wins.**
  - Kill the carrier and the flag drops. Touch your own dropped flag to send it home; if nobody does, it goes home
    by itself after 20 seconds.
  - The carrier keeps their normal guns.
- **Counts for Ranked:** yes.
- **Tune:** `ScoreLimit`, and inside `Flags`: `ReturnTime`, `TouchRadius`.

### Zombie Horde
- **Teams:** everyone together against zombies. 1+ players. Players can't hurt each other.
- **Objective:** survive **10 waves**. Each wave has more zombies, and they get tougher and faster. If you go down,
  you're out until the next wave starts. **Clear wave 10 to win.** If time runs out (15 min), the horde wins.
  Zombies give 10 coins each.
- **Counts for Ranked:** no.
- **Tune:** everything inside `Horde`: `Waves`, `BaseCount`, `CountPerWave`, `BaseHealth`, `BaseSpeed`, `HitDamage`,
  `ZombieCoins`.

## Part 3: Other things to know

- **Ranked:** matches of Free for All, Team Deathmatch, Last Stand, Capture Point and Capture the Flag change your
  rating when at least 2 real players are in. Tiers: Bronze, Silver (900), Gold (1100), Platinum (1300),
  Diamond (1500). Leaving a match early counts as last place. Abilities are off in these matches.
- **Abilities:** equip one in the menu's ABILITIES tab, then press **F** in a match (Golden Shot, Keep Away, Zombie
  Horde). Get them from a free spin every 24 hours, or a Lucky spin that costs Robux and has better odds.
- **Keys:** Shift sprint, C crouch (C while sprinting = slide), Q/E lean (press again to stand up), G grenade, F ability, R reload,
  1/2 switch gun, right mouse aim, Tab scoreboard.

## Part 4: Name ideas

The name shown in the game is `Config.GameName = "ARENA STRIKE"` in Config.luau. Change the text in quotes to rename
it. The name on the Roblox website is set when the game is published. Search Roblox for a name first, to make sure
no popular game already uses it, and avoid names that copy big games (Arsenal, Rivals and so on).

**Short and punchy**
- Blitzpoint: fast action, plus a nod to Capture Point.
- Frag Zone: "frag" means a kill, and a grenade.
- Slide Strike: shows off the slide and keeps "Strike".
- Kill Cam Chaos
- Overdrive Arena: speed, plus the Adrenaline and Dash abilities.

**Sounds like a big game**
- Arena Strike: Overtime: keeps the original name, with a version 2 feel.
- Strike Rush
- Lockdown Legends: goes with the ranks and Diamond tier.
- Gunrise
- Rift Rivals

**Fun and a little silly**
- Boom Town Brawl: grenades and the Dustyard desert town.
- Pew Pew Party
- Zombies, Flags & Frags: the game modes in one name.

**Built around ranks and spins**
- Ranked Rumble
- Spin & Strike

Favourites: Blitzpoint, Frag Zone and Arena Strike: Overtime.
