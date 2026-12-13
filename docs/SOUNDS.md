# Sounds needed for Arena Strike

**Done 2026-12-12:** every sound was picked from the Creator Store (docs/sound-picker) and the ids are in
Config.Sounds, Config.Weapons, Config.Maps and Config.LobbyAmbient. The table below is the original request list.

Roblox only plays audio that has been uploaded to Roblox. Pick a file for each line from your library, upload them
(Creator Hub > Creations > Development Items > Audio > Upload, or Studio: Window > Asset Manager > Bulk Import),
then paste each asset id next to its name below. Anything you can't supply, leave blank and I'll look in the
Creator Store. Short, punchy files with no silence at the start work best; shots should be under about 1.5 s.

Where they go (I'll paste them in, but your son can too): gun shots and reloads go in each gun's `ShotSound` /
`ReloadSound` line in `Config.Weapons`; everything else goes in `Config.Sounds` and `Config.Music`. Write each as
`"rbxassetid://1234567890"`. A gun with no sound of its own uses `Config.Sounds.Shot` / `Reload`, so one generic shot
and one generic reload are enough to hear the game while the rest come in.

## Gun shots (one per gun so they sound different)
| Name | What it should sound like | Asset id |
|---|---|---|
| AR shot | Rifle crack, medium weight, short tail. Fires 11 times a second, so it must be short | |
| SMG shot | Light, snappy, higher-pitched pop. Fires 15 times a second, very short | |
| Shotgun shot | Big deep boom with a roomy tail | |
| Sniper shot | One heavy crack with a long echoing tail | |
| Pistol shot | Light sharp pop, short | |
| Revolver shot | Heavy hand-cannon bang, more bass than the pistol | |
| Silenced shot | Suppressed "thup" (one generic file is fine for every gun) | |

## Reloads
| Name | What it should sound like | Asset id |
|---|---|---|
| Rifle reload (AR, SMG) | Mag out, mag in, bolt/charging handle. About 1.7-2 s | |
| Shotgun reload | Shells loading (a single shell-insert sound is fine) | |
| Sniper reload | Bolt action: bolt up, back, forward, down. About 3 s | |
| Pistol reload | Quick mag swap and slide release. About 1.5 s | |
| Revolver reload | Cylinder open, shells drop, cylinder close. About 2.4 s | |

## Hits and feedback
| Name | What it should sound like | Asset id |
|---|---|---|
| Hit | Small soft "tick" when your bullet hits someone | |
| Headshot | Sharper, higher "ding" than the hit | |
| Kill | Satisfying confirm sound, a bit bigger than headshot | |

## Handling and movement
| Name | What it should sound like | Asset id |
|---|---|---|
| Switch weapon | Quick cloth/metal draw | |
| Empty | Dry trigger click when the mag is empty | |
| Slide | Short scrape/whoosh when sliding | |

## Menus
| Name | What it should sound like | Asset id |
|---|---|---|
| Click | Soft UI button click | |
| Purchase | Cash register / coin "cha-ching" | |

## Ambient loops (added 2026-12-12)
Quiet background loops, 20 s to 2 min, that loop without a click. They play under everything, so keep them soft.
| Name | What it should sound like | Asset id |
|---|---|---|
| Lobby ambience | Light crowd murmur or soft electronic hum, cheerful | |
| Dustyard | Dry desert wind, occasional distant gust | |
| Neon Complex | Electrical hum and buzz, faint city at night | |
| Frost Outpost | Cold howling wind, creaking metal | |
| Jungle Temple | Birds, insects, rustling leaves | |
| Skyline | High-altitude wind, distant traffic below | |
| Foundry | Low lava rumble, machinery clanks, hissing steam | |
| Indoor map (new) | Air-conditioning hum, distant footsteps or vents | |

## Lobby minigame (added 2026-12-12)
| Name | What it should sound like | Asset id |
|---|---|---|
| Checkpoint | Bright short chime | |
| Fall / reset | Soft "whoosh" or cartoon boing | |
| Finish | Short celebratory jingle | |

## Music (optional)
| Name | What it should sound like | Asset id |
|---|---|---|
| Lobby music | Relaxed looping track | |
| Match music | Upbeat looping track, not too loud | |
