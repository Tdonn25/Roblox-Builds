-- Shared configuration: EVERYTHING you'd want to tweak lives here.
local V, C = Vector3.new, Color3.fromRGB
local Config = {}

-- Match flow ---------------------------------------------------------------
Config.GameName = "ARENA STRIKE"
Config.MinPlayers = 1          -- players needed to start a match (set 2+ for release)
Config.IntermissionTime = 10
Config.VoteTime = 20
Config.VotePreviewMinPartSize = 3 -- vote card mini maps leave out parts smaller than this (studs) to stay light
Config.VotePreviewSpin = 0.15     -- how fast the vote card mini maps turn (0 = still)
Config.VoteMapCount = 6           -- how many maps are offered in each vote (fix-list item 17; there are 7 maps). Old 3
Config.SprintFireRaise = 0.35     -- seconds the gun comes up from the sprint pose after a shot while sprinting (pistol)
Config.PreMatchTime = 4
Config.RoundTime = 480         -- seconds per match (8 minutes; was 300). Owner picked 8 minutes for first to 50
Config.ScoreLimit = 50         -- first to this many kills wins (was 30)
Config.RespawnTime = 3          -- respawn time outside matches (lobby, obby). In matches see Config.Death (item 33)
Config.SpawnProtection = 2.5
Config.ResultsTime = 15      -- seconds on the results screen (was 12; 15 leaves time to read the award cards, item 31)
Config.LobbyCenter = V(0, 600, 0)
Config.MapOrigin = V(0, 0, 3000)

-- Economy ------------------------------------------------------------------
Config.StartCoins = 750
Config.KillCoins = 50         -- coins per kill (was 20; HeadshotBonus is added on top, VIP doubles both)
Config.KillHeal = 25          -- health the killer gets back per kill, never above max health

-- AFK (fix-list item 21). AFK players wait in the lobby, skip matches and the map vote, and get an AFK tag.
-- The AFK button in the lobby turns it on; pressing any key or clicking turns it off again.
Config.Afk = {
	Enabled = true,
	IdleTime = 90,    -- seconds with no input during a match before you're made AFK automatically
	WarnTime = 10,    -- a "going AFK in ..." countdown shows for this many seconds before that
	ReturnGrace = 1,  -- seconds after going AFK when input is ignored (so the click on the AFK button doesn't end it)
}

-- Lean / peek around corners (fix-list items 20 and 39): Q leans left, E leans right (in matches).
-- The server tilts your upper body, so other players see it and your hitbox moves with it; your view moves
-- exactly as far as your head does, so you can't see more than you show.
Config.Lean = {
	Enabled = true,
	Toggle = true,    -- true = press once to lean and stay leaned, the same key again to stand up, the other key to switch
	                  -- sides (sprinting, sliding, dying or leaving the match stands you up). false = lean only while the key is held
	Angle = 25,       -- degrees the upper body tilts at the waist (25 = the head moves about 0.9 stud sideways)
	CameraRoll = 8,   -- degrees your view tilts while leaning (looks only)
	Speed = 10,       -- how fast you lean in and out (higher = snappier)
	MoveSpeed = 0.8,  -- walk speed multiplier while leaning (1 = no slow-down)
}
Config.HeadshotBonus = 10
Config.WinBonus = 150
Config.KillXP = 25
Config.MaxSlotsBase = 3
Config.MaxSlotsExtra = 5
Config.StudioTestPurchases = true -- in Studio, Id=0 passes/products are granted for free so you can test
function Config.Level(xp) return math.floor(math.sqrt(xp / 100)) + 1 end

-- Ranked rating (fix-list item 23). Elo: every match of the modes below counts, no separate Ranked mode.
-- Free-for-all modes: the final results list counts as one-on-one results (you beat everyone below you),
-- with K split over the other players so one match moves you about as much as one duel.
-- Team modes: rated on your team's average rating against the other team's.
Config.Ranked = {
	Enabled = true,
	Modes = {FFA = true, TDM = true, LMS = true, CP = true, CTF = true}, -- mode Ids that count (not GOLD, KEEP, HORDE)
	StartRating = 1000,  -- new players start here
	K = 32,              -- how far one match moves you (higher = faster climbing and falling)
	MinPlayers = 2,      -- real (not AFK) players needed for the match to count
	MinPresence = 0.5,   -- you must have been in the match for this share of its length to be rated
	LeaverIsLast = true, -- leaving a counted match early rates you as last place
	Tiers = {            -- highest first; you get the first tier whose Min you reach
		{Name = "Diamond", Min = 1500, Color = C(120, 220, 255)},
		{Name = "Platinum", Min = 1300, Color = C(90, 230, 190)},
		{Name = "Gold", Min = 1100, Color = C(255, 200, 60)},
		{Name = "Silver", Min = 900, Color = C(200, 205, 215)},
		{Name = "Bronze", Min = -math.huge, Color = C(205, 127, 60)},
	},
	BadgeDistance = 60,  -- the rank badge over heads shows within this many studs
}
function Config.Tier(rating)
	for _, t in Config.Ranked.Tiers do if (rating or 0) >= t.Min then return t end end
	return Config.Ranked.Tiers[#Config.Ranked.Tiers]
end

-- Abilities (fix-list item 24). One equipped at a time (menu > ABILITIES tab), used with the key below.
-- Kept mild on purpose, so a paid spin is not pay-to-win. Off in matches that count for rating.
Config.AbilityKey = Enum.KeyCode.F
Config.Abilities = {
	QuickHands = {Name = "Quick Hands", Rarity = "Common", Passive = true, ReloadMult = 0.8, -- reload takes 80% of the time
		Desc = "Passive: reload 20% faster."},
	SecondWind = {Name = "Second Wind", Rarity = "Common", Passive = true, Delay = 3, Rate = 4, -- after 3 s without damage, heal 4 HP a second
		Desc = "Passive: after 3 s without taking damage, heal 4 health a second."},
	Dash = {Name = "Dash", Rarity = "Rare", Cooldown = 8, Speed = 90, Time = 0.22, -- 90 studs/s for 0.22 s = about 20 studs
		Desc = "Short burst forward (about 20 studs)."},
	Adrenaline = {Name = "Adrenaline", Rarity = "Rare", Cooldown = 20, Bonus = 0.25, Time = 4, -- +25% move speed for 4 s
		Desc = "+25% move speed for 4 seconds."},
	Overshield = {Name = "Overshield", Rarity = "Epic", Cooldown = 30, Amount = 40, Time = 6, -- +40 extra health for 6 s
		Desc = "+40 extra health for 6 seconds."},
	RadarPing = {Name = "Radar Ping", Rarity = "Legendary", Cooldown = 35, Time = 2, -- enemies glow through walls (for you only)
		Desc = "Shows enemies to you through walls for 2 seconds."},
}
Config.AbilityOrder = {"QuickHands", "SecondWind", "Dash", "Adrenaline", "Overshield", "RadarPing"}

-- Ability spins (fix-list item 24). Odds per rarity (each must add up to 100); inside a rarity every ability is
-- equally likely. The spin screen lists every outcome with its % before you spin (Roblox rule for paid spins).
-- The free spin can't be bought with coins: coins can be bought with Robux, which would make it a paid random item.
Config.Spins = {
	FreeCooldown = 24 * 60 * 60, -- seconds between free spins (24 hours)
	FreeOdds = {Common = 60, Rare = 30, Epic = 8, Legendary = 2},
	LuckyOdds = {Common = 25, Rare = 45, Epic = 22, Legendary = 8},
	LuckyRobux = 25,       -- price shown on the button; the real price is set on the developer product
	LuckyProductId = 0,    -- PASTE the "Lucky Spin" developer product id here once the game is published
	DuplicateCoins = {Common = 100, Rare = 200, Epic = 400, Legendary = 800}, -- a duplicate ability turns into coins
	RarityOrder = {"Common", "Rare", "Epic", "Legendary"},
}

-- Gamepasses / Developer products: PASTE YOUR REAL IDs HERE --------------------
Config.Gamepasses = {
	VIP = {Id = 0, Name = "VIP", Robux = 399, Desc = "2x coins, 1.5x XP, VIP tag and the exclusive Gold Rush skin."},
	ExtraSlots = {Id = 0, Name = "+2 Loadout Slots", Robux = 149, Desc = "Unlocks loadout slots 4 and 5."},
	PremiumSkins = {Id = 0, Name = "Premium Skin Pack", Robux = 499, Desc = "Unlocks every Premium skin (Nebula, Inferno)."},
}
Config.PassOrder = {"VIP", "ExtraSlots", "PremiumSkins"}
Config.Products = {
	{Id = 0, Name = "1,000 Coins", Coins = 1000, Robux = 49},
	{Id = 0, Name = "3,500 Coins", Coins = 3500, Robux = 149},
	{Id = 0, Name = "12,000 Coins", Coins = 12000, Robux = 449},
}

-- Audio: paste "rbxassetid://123" ids (Creator Store > Audio). Empty = silent. ---
-- All sounds below are free Creator Store audio picked 2026-12-12 (see docs/SOUNDS.md for what each one is).
Config.Music = {
	Lobby = {"rbxassetid://1837768143"},   -- Big League (APM). One id loops; several ids = playlist
	Match = {""},                          -- none on purpose (owner, 2026-12-12): matches have only the map ambience
}
Config.Sounds = {
	Shot = "rbxassetid://113450029049580",          -- fallback shot (each gun has its own in Config.Weapons)
	ShotSilenced = "rbxassetid://5707240744",       -- M4A1 suppressed, used by every gun with a suppressor
	Reload = "rbxassetid://140069224599018",        -- fallback reload
	Hit = "rbxassetid://125235091454234",
	Headshot = "rbxassetid://88164444698409",      -- HH-Headshot3
	Kill = "rbxassetid://75881627871349",
	Switch = "rbxassetid://136748385357155",
	Empty = "rbxassetid://109546490845433",
	Click = "rbxassetid://80635250724766",
	Purchase = "rbxassetid://131737037329240",
	Slide = "rbxassetid://105544173943722",         -- Slide SFX
	ObbyCheckpoint = "rbxassetid://113797062703876", -- for the lobby obby (fix-list item 6)
	Award = "rbxassetid://113797062703876",          -- an award card of yours slides in (item 31): the obby checkpoint chime
	ObbyFall = "rbxassetid://9116421827",
	ObbyFinish = "rbxassetid://9040193225",
	Explosion = "rbxassetid://115615756582347",     -- grenade: "Explosion_Clean_1", the owner's own clip (uploaded 2026-12-13). Old: 9114361763
	                                                -- (Creator Store), which had two bangs in the file, so it sounded like two explosions
}
-- Each gun can also have its own ShotSound and ReloadSound (see Config.Weapons). Left "", it uses Shot / Reload above.
-- Ids look like "rbxassetid://1234567890".
Config.ShotPitchVariation = 0.06   -- each shot plays up to 6% higher or lower so full-auto doesn't sound robotic (0 = off)

-- Volumes (0 to 1). The settings menu's sliders multiply these, so they set the mix, not the overall loudness.
Config.MusicVolume = 0.2      -- music sits low, under the action
Config.AmbientVolume = 0.4    -- map and lobby background loops (wind, jungle...); quiet recordings, so a bit higher
Config.SFXVolume = 0.5        -- every sound effect (Roblox's normal level)
Config.AmbientFadeTime = 2    -- seconds to fade between lobby and map ambience
-- Per-sound loudness fixes (1 = as recorded). The downloaded files are recorded at very different loudness, so
-- these were measured in Studio on 2026-12-12 to even them out. Raise a number to make that sound louder.
-- Gun sounds use the gun id + Shot or Reload; map ambience uses Ambient_ + the map's Id.
Config.SoundLevels = {
	SniperShot = 4, RevolverShot = 1.2, PistolShot = 0.65,   -- sniper file is quiet; pistol shouldn't beat the AR
	PistolReload = 2, SMGReload = 1.3, ShotSilenced = 0.6, Switch = 5, Click = 1.5,
	Headshot = 0.75, Slide = 2.4,   -- headshot sits between hit and kill; slide file is quiet
	Explosion = 2.25,               -- grenade blast (was 1.5; owner wanted it louder)
	Ambient_Lobby = 7.4, Ambient_Dustyard = 1.2, Ambient_NeonComplex = 0.6, Ambient_FrostOutpost = 0.47,
	Ambient_JungleTemple = 12, Ambient_Skyline = 2.5, Ambient_Foundry = 0.28,
	Ambient_Backrooms = 14,          -- the hum file is quiet
}
Config.LobbyAmbient = "rbxassetid://9112787259"  -- shopping mall, families in the distance (each map's is in Config.Maps)
Config.BackroomsOpenness = 0.3 -- Backrooms map: share of maze walls knocked through (0 = maze with dead ends, 1 = no walls)

-- Recoil (camera kick per shot; each gun's Recoil stat multiplies these) ----------
-- With these values a full AR mag from the hip climbs about 5 degrees, then the view settles back.
Config.RecoilScale = 1.2           -- global multiplier for every gun: 0.5 = half the kick, 2 = double (was 1.0; raised after first playtest)
Config.RecoilKick = 0.42           -- degrees of upward kick per shot, per point of a gun's Recoil stat
Config.RecoilSideKick = 0.3        -- max sideways kick (degrees, either direction) per point of Recoil
Config.RecoilADSReduction = 0.4    -- aiming down sights removes this fraction of the kick (0.4 = 40% less)
Config.RecoilRecoverySpeed = 6     -- how fast the view settles back after you stop shooting (higher = faster)
Config.RecoilRecoveryFiring = 0.8  -- how fast it settles while you are still shooting (low = recoil builds up)
Config.RecoilRecoveryDelay = 0.12  -- seconds after a shot before the fast settle starts
-- How the first-person gun model jumps on each shot while you aim down the sights (item 27). The view's own
-- recoil climb above is separate and unchanged. Each shot used to lift and tip the gun, so the front post jumped
-- 20-33 px above the screen centre and shots seemed to land halfway down the post.
-- 1 = the old hip-fire jump, 0 = none (the post top stays on the centre).
Config.ADSKick = {
	Lift = 0,     -- upward jump of the gun while aiming
	Tilt = 0,     -- muzzle tipping up while aiming
	Back = 1,     -- push straight back toward your eye (keeps the sights lined up; 0 = no push)
	Sway = 0.25,  -- how much the gun lags behind mouse movement while aiming (1 = same as from the hip)
}

-- Muzzle flash (fix-list item 18): a quick burst of flame and light at the barrel on every shot, on your own gun
-- and on other players' guns. Old: a tiny yellow square on your own gun only, for about 2 frames.
Config.MuzzleFlash = {
	Enabled = true,
	Time = 0.05,          -- seconds it shows (0.05 = about 3 frames at 60 fps)
	Size = 1,             -- overall size of every flash
	ViewScale = 0.6,      -- your own first-person gun is right in front of your eye, so its flash is drawn smaller
	Silenced = 0,         -- size with a suppressor (0 = no flash, a small number like 0.3 = a faint one)
	Color = Color3.fromRGB(255, 190, 80),     -- the flame
	TipColor = Color3.fromRGB(255, 240, 180), -- the star points around it
	LightBrightness = 3,  -- glow it throws on the gun, hands and nearby walls (0 = no glow)
	LightRange = 10,      -- how far that glow reaches, in studs
	PerGun = {Pistol = 0.8, SMG = 0.8, AR = 1, Revolver = 1.1, Sniper = 1.3, Shotgun = 1.4}, -- size per gun
}

-- Smooth bodies (fix-list item 15). Players spawn as their own Roblox avatar; this swaps blocky body parts for a
-- rounder free Roblox body. Each player keeps their own head, face, hair, clothes, accessories and skin colour.
-- The skeleton stays standard R15, so poses, hitboxes and the held gun work the same.
Config.SmoothBodies = {
	Enabled = true,      -- false = everyone spawns exactly as their own avatar (the old behaviour)
	Body = "RobloxBoy",  -- which body from Config.BodyPresets below
	OnlyBlocky = true,   -- true = only replace blocky bodies (Config.BlockyBodies); a player who picked another body
	                     -- keeps it. false = everyone gets the body above.
}
-- Free Roblox bodies (asset ids of the five body parts). Add more from any body bundle the same way.
Config.BodyPresets = {
	RobloxBoy = {Torso = 376532000, LeftArm = 376530220, RightArm = 376531012, LeftLeg = 376531300, RightLeg = 376531703},
	RobloxGirl = {Torso = 376547767, LeftArm = 376547633, RightArm = 376547341, LeftLeg = 376546668, RightLeg = 376547092},
	Man = {Torso = 86500008, LeftArm = 86500054, RightArm = 86500036, LeftLeg = 86500064, RightLeg = 86500078},
	Woman = {Torso = 86499666, LeftArm = 86499716, RightArm = 86499698, LeftLeg = 86499753, RightLeg = 86499793},
}
-- Bodies that count as blocky: no body (the classic blocks) plus Roblox's plain Man and Woman bodies.
Config.BlockyBodies = {"Man", "Woman"}

-- Crouch and slide poses (fix-list item 9). The body really lowers, so crouching or sliding makes you a smaller
-- target: the server checks hits against the lowered body. A standing player's hitbox is about 4.9 studs tall.
Config.CrouchDrop = 1.2       -- studs the body lowers when crouching
Config.SlideDrop = 1.6        -- studs the body lowers while sliding
Config.PoseBlendSpeed = 10    -- how fast the body moves into and out of a pose (higher = snappier)
-- Grenade throw seen by other players: the LEFT arm (the gun stays in the right hand) winds back, then swings forward
-- to release (degrees, like GunArmPose; the left arm uses the opposite sideways sign)
Config.ThrowPose = {
	Back = {LeftShoulder = {150, 0, 15}, LeftElbow = {95, 0, 0}},
	Release = {LeftShoulder = {105, 0, 10}, LeftElbow = {10, 0, 0}},
}
-- Joint bends in degrees: {forward/back, twist, sideways}. Positive first number bends that joint forwards.
-- Sideways: a positive third number swings a LEFT arm in across the body; a RIGHT arm needs a negative one.
Config.CrouchPose = {
	LeftHip = {70, 0, 0}, RightHip = {70, 0, 0}, LeftKnee = {-110, 0, 0}, RightKnee = {-110, 0, 0},
	LeftAnkle = {40, 0, 0}, RightAnkle = {40, 0, 0}, Waist = {15, 0, 0},
}
Config.SlidePose = {
	Root = {-30, 0, 0}, Waist = {-10, 0, 0},                 -- lean back
	RightHip = {115, 0, 0}, RightKnee = {-5, 0, 0},         -- front leg out straight
	LeftHip = {30, 0, 0}, LeftKnee = {-110, 0, 0},          -- back leg tucked under
	RightShoulder = {-35, 0, 0}, LeftShoulder = {-35, 0, 0}, -- keeps the gun level while leaning back
}
Config.GunArmPose = { -- how other players see you hold your gun: rifle up at the shoulder, ready to fire
	-- old (arms straight out, no bend): RightShoulder {85, 0, 0}, LeftShoulder {75, 0, -30}, LeftElbow {20, 0, 0}
	RightShoulder = {65, 0, -12}, RightElbow = {25, 0, 0},  -- right forearm points forward (the gun follows it)
	LeftShoulder = {72, 0, 48}, LeftElbow = {15, 0, 0},    -- left hand reaches across to the front of the gun
}
-- Other players see you aim up and down. The look angle is shared out between joints:
-- Waist + Shoulders should add up to 1 so the gun points where you look; Neck + Waist = 1 does the same for the head.
Config.AimPitchSplit = {Waist = 0.4, Shoulders = 0.6, Neck = 0.6}
Config.AimPitchMax = 80       -- degrees up or down other players can see you aim
Config.AimSendStep = 3        -- only tell the server when your aim has moved this many degrees (less network)
-- Holding a gun (fix-list item 19). Other players see your gun held in both hands, pointing where you look. Each
-- frame the arms are worked out from the gun (IK): the right hand on the grip, the left hand on the front. The
-- running animation still moves the legs, but no longer swings the arms (that used to throw the gun into the sky).
-- Positions are in studs from the Pivot, seen from behind the player: x = right, y = up, z = back (forward is -z).
-- Rot is the gun's turn in degrees {down/up, left/right, roll}.
Config.GunHold = {
	Enabled = true,          -- false = the old arm pose (GunArmPose) layered on the default animations
	Pivot = V(0.45, 0.4, 0), -- point near the right shoulder (from the chest centre) the gun swings around when you look up/down
	-- Item 25 (2026-12-13, tuned with the owner): the left hand couldn't reach the front of the gun and slid back next to
	-- the right one, so the hold looked one-handed; pulling the gun in close then pushed the stock out through the back.
	-- Now the right hand holds the pistol grip from the side and the left hand cups the handguard from underneath.
	-- Ready angles the gun 20 degrees across the body (muzzle toward the left hand, stock out past the right side) and
	-- Aim puts it at the right shoulder; both checked so the stock stays out of the chest and both hands reach.
	-- Old values: Ready Pos (-0.25, -0.35, -1.0) Twist -25; Aim Pos (-0.4, 0.6, -0.9) Twist -30;
	-- Sprint Pos (-0.45, -0.75, -0.7) Twist -10; ElbowR (1, -1, 0.5); ElbowL (-0.7, -1, 0.3); LeftHandRot {0, 0, 0}.
	Ready = {Pos = V(0.05, -0.3, -0.9), Rot = {0, 20, 0}, PitchFollow = 1, Twist = -30},       -- normal: chest height, angled across the body
	Aim = {Pos = V(0.3, 0.6, -0.8), Rot = {0, 0, 0}, PitchFollow = 1, Twist = -40,           -- aiming down sights: at the right shoulder, sights near the eye
		HeadTilt = {-10, 0, -15}},  -- head tipped onto the gun to look down the sights (degrees: down, turn, lean right). {0, 0, 0} = upright
	Sprint = {Pos = V(0, -0.55, -0.8), Rot = {-35, 35, 0}, PitchFollow = 0.3, Twist = -30}, -- sprinting: angled down across the body
	-- Pistol and revolver (item 25): both arms reach forward to the middle, hands together, shoulders square
	Pistol = {
		Ready = {Pos = V(-0.45, -0.35, -1.3), Rot = {-20, 0, 0}, PitchFollow = 1, Twist = 0},   -- lowered, pointing a bit down
		Aim = {Pos = V(-0.5, 0.7, -1.4), Rot = {0, 0, 0}, PitchFollow = 1, Twist = 0,          -- arms out, sights at the eye
			HeadTilt = {-5, 0, 0}},
		LeftHandRot = {135, 0, 0},     -- left hand: palm on the side of the grip, wrist low and back, fingers forward and up
		LeftOffset = V(-0.2, 0.15, -0.05), -- moves the left hand from the gun's HandL spot (x right, y up, z back)
		Sprint = {Pos = V(-0.5, -0.45, -0.9), Rot = {-60, 0, 0}, PitchFollow = 0.3, Twist = 0}, -- pulled in to the chest, pointing down
	},
	WorldScale = 0.8,        -- size of the gun other players see in your hands (1 = same as your own view). Roblox arms are
	                         -- short: on a bigger gun the hands can't reach both grips without the stock going into the body
	RightGripOffset = V(0.08, -0.1, 0.05), -- where the right hand sits on the gun, added to each gun's HandR spot (x right, y up, z back)
	LeftUnder = 0.12,        -- how far below the handguard the left hand sits, so it holds the gun from underneath (0 = on the side)
	-- Twist: degrees the shoulders turn toward the gun (negative = left shoulder forward, like a real rifle stance);
	-- the head turns back so it still faces ahead
	ElbowR = V(1, -0.3, 0.2), -- which way the right elbow points (x right, y up, z back): out to the side
	ElbowL = V(-0.3, -1, 0), -- which way the left elbow points: down, under the gun
	LeftHandRot = {0, 0, 90}, -- turn of the left hand on the gun (degrees): 90 = palm up, fingers across under the gun
	LeftSlide = true,        -- if the left hand can't reach the front of a long gun, it slides back along the gun until it can
	LeftSlideMax = 0.4,      -- furthest it slides (0 = stays at the front, 1 = all the way to the right hand). Past that it
	                         -- just reaches toward the front instead of crossing the chest (item 25; it used to be 0.8)
	Blend = 12,              -- how fast the gun moves between stances (higher = snappier)
}


-- HUD feel (fix-list item 8)
Config.UIAnimSpeed = 1     -- length of HUD animations (health bar, hit marker, kill feed, death fade). 0.5 = twice as fast, 2 = slower
Config.KillFeedTime = 5    -- seconds a kill feed line stays before fading out
Config.KillFeedMax = 6     -- most kill feed lines shown at once (oldest goes first)
-- Kill list under the match timer (fix-list item 37): who is winning by kills. Shown only in modes with
-- KillList = true in Config.Modes: the ones where your own kills decide the winner.
Config.KillList = {
	Enabled = true,   -- false = no kill list in any mode
	Top = 3,          -- how many leaders to show; you are added at the end when you're not one of them
}

-- Damage numbers (fix-list item 30): when your hit lands, a number pops up over that enemy. Only you see it,
-- and only after the server has confirmed the hit. It shows the health your hit really took off.
Config.DamageNumbers = {
	Enabled = true,          -- false = no damage numbers
	TextSize = 26,           -- size of the number (pixels; stays the same size at any distance)
	HeadshotScale = 1.3,     -- headshot numbers are this much bigger
	TagSize = 14,            -- size of the small "HEADSHOT" / "KILL" tag above the number
	Colors = {
		Body = Color3.fromRGB(255, 255, 255),     -- normal hit
		Headshot = Color3.fromRGB(255, 196, 40),  -- a headshot anywhere in the stack
		Kill = Color3.fromRGB(255, 70, 70),       -- the hit that finished them
		Grenade = Color3.fromRGB(255, 140, 40),   -- grenade blast
	},
	Lifetime = 0.9,          -- seconds a number stays after the last hit, then it's gone
	Rise = 1.5,              -- how far it floats up while it fades (studs)
	StackWindow = 0.6,       -- hits on the same enemy closer together than this add to one number (0 = every hit its own number)
	PopScale = 1.35,         -- how big it "pops" on each hit before settling (1 = no pop)
	MaxDistance = 300,       -- no numbers on enemies further away than this (studs)
	ShowOnZombies = true,    -- Zombie Horde: numbers on zombies too
}

-- Getting hit (item 30, owner's request): a mild red glow at the edges of your screen, sent by the server when
-- you really lose health. Kept soft on purpose (no blood).
Config.HurtFeedback = {
	Enabled = true,          -- false = no glow
	Intensity = 0.35,        -- how strong the glow gets (0 = none, 1 = strong). A big hit uses all of it
	FullAt = 50,             -- damage that gives the full Intensity (smaller hits glow less)
	Color = Color3.fromRGB(200, 20, 20),
	FadeTime = 0.5,          -- seconds for the glow to fade away
	ShowDirection = true,    -- also a red arc on the side the hit came from
	DirectionTime = 0.8,     -- seconds the arc stays
}
Config.ShowOverheadHealth = false -- Roblox's health bar over hurt players' heads (names still show). Item 30

-- Dying in a match (fix-list item 33): the body goes limp and stays a while, and a death screen lets you respawn,
-- spectate, or open the loadout and shop. The server decides when you may come back.
Config.Death = {
	Ragdoll = true,          -- true = the body goes limp and falls; false = it breaks apart like before
	BodyTime = 6,            -- seconds a body stays after death before it fades away (it never blocks shots or players)
	MinRespawnTime = 2,      -- seconds before the RESPAWN button (or Space) works
	AutoRespawnTime = 5,     -- seconds until you respawn on your own if you don't click (was 3 before item 33)
	DeathCamTime = 2,        -- seconds the camera looks at your body before spectating can start on its own
	SpectateEnabled = true,  -- false = no spectate button (players who are out just see their body / the map)
	OverlayDarkness = 0.35,  -- how dark the death screen is (0 = clear, 1 = black). Before item 33 it was 0.4
}

-- End-of-match awards (fix-list item 31). Cards slide in next to the results, one at a time, in this order.
-- Players who tie share an award. An award nobody reaches the minimum for is skipped that match.
-- Per award: Name (on the card), Text (%d = the number), TextOne / TextZero (wording for 1 / 0), Color, Symbol
-- (drawn in the badge), Min (smallest number that wins it), MinKills / MinShots (needed to qualify at all),
-- Lower = true (fewest wins), On = false (turn that award off).
Config.Awards = {
	Enabled = true,     -- false = no awards
	CardDelay = 0.5,    -- seconds between cards sliding in
	Coins = 0,          -- coins for each award you win (0 = off; 25 is a moderate start). VIP doubles it
	List = {
		{Id = "FirstBlood", Name = "FIRST BLOOD", Text = "first kill of the match", Color = Color3.fromRGB(230, 60, 60), Symbol = "1"},
		{Id = "FinalBlow", Name = "FINAL BLOW", Text = "last kill of the match", Color = Color3.fromRGB(170, 90, 255), Symbol = "!"},
		{Id = "Sharpshooter", Name = "SHARPSHOOTER", Text = "%d headshot kills", Color = Color3.fromRGB(255, 196, 40), Symbol = "+", Min = 2},
		{Id = "OnFire", Name = "ON FIRE", Text = "%d kills in a row", Color = Color3.fromRGB(255, 120, 30), Symbol = "x", Min = 3},
		{Id = "HeavyHitter", Name = "HEAVY HITTER", Text = "%d damage dealt", Color = Color3.fromRGB(240, 80, 130), Symbol = "#", Min = 300},
		{Id = "Boom", Name = "BOOM!", Text = "%d grenade kills", TextOne = "1 grenade kill", Color = Color3.fromRGB(255, 150, 50), Symbol = "*", Min = 1},
		{Id = "Survivor", Name = "SURVIVOR", Text = "only %d deaths", TextOne = "only 1 death", TextZero = "never died", Color = Color3.fromRGB(80, 220, 120), Symbol = "S", Lower = true, MinKills = 3},
		{Id = "DeadEye", Name = "DEAD EYE", Text = "%d%% of shots hit", Color = Color3.fromRGB(80, 190, 255), Symbol = "o", MinShots = 20},
	},
}

-- Grenades (fix-list item 13). Press G to throw. Free; refilled every time you respawn.
Config.Grenade = {
	PerLife = 2,        -- grenades you get each life
	Fuse = 2.5,         -- seconds from throw to explosion (a direct hit on a player explodes at once)
	ThrowSpeed = 65,    -- how hard it's thrown (studs per second). Old 60
	ThrowLift = 0.6,    -- extra upward angle so it arcs (0 = straight where you look). Old 0.2 (almost flat)
	-- Arc and roll (fix-list item 16, 2026-12-13). With the old values a grenade thrown straight ahead rose 0.3 studs,
	-- landed 17 studs out, then rolled another 83 studs like a marble. Now it lobs about 6 studs high, lands about
	-- 45 studs out and rolls about 5 studs before stopping.
	Gravity = 0.5,      -- how strongly gravity pulls the grenade (1 = like everything else; lower = higher, floatier arc)
	Bounce = 0.2,       -- how bouncy it is when it hits something (0 = dead stop, 1 = super ball). Old 0.3
	RollDrag = 6,       -- how fast it stops rolling once on the ground (higher = stops sooner; 0 = rolls like a marble)
	Cooldown = 0.8,     -- seconds between throws
	Radius = 18,        -- blast radius in studs; damage fades to 0 at the edge
	KillRadius = 4,     -- this close to the centre (or a direct hit) kills instantly
	MaxDamage = 90,     -- damage just outside the kill radius
	SelfDamage = 0.5,   -- your own grenade hurts you this much (0.5 = half); never counts as a kill
	ReleaseDelay = 0.2, -- seconds from pressing G to the grenade leaving the hand (matches the throw motion)
	ThrowAnimTime = 0.5, -- length of the throw motion, first and third person
}
-- Weapons ------------------------------------------------------------------
-- Gun shapes are in Shared/GunModels. Guns point toward -Z. Rail, Muzzle, GripPos, MagPos: where attachments go.
-- Sight: eye height when aiming with iron sights (studs above the gun centre).
-- Iron: iron sights, {Rear = z, Front = z, Style = "Ring" or "Notch"} (z positions along the gun; front is negative).
--   Ring sights can also set their sizes (studs): Hole (half the opening), Thick (ring), Stem, Post (front post), Guard.
--   Smaller = slimmer sights that block less of the view. Leave them out for the default sizes.
--   PostHeight: height of the bright tip of the front post (its top is where shots go); the rest is dark.
Config.IronPostHeight = 0.06 -- default bright front-post tip, studs (item 27; it used to run all the way down, 0.15 on the AR)
Config.WeaponOrder = {"AR", "SMG", "Shotgun", "Sniper", "Pistol", "Revolver"}
Config.Weapons = {
	AR = {
		Name = "VX-12 Rifle", Slot = "Primary", Price = 0, Desc = "Balanced full-auto rifle.",
		Damage = 22, Head = 1.7, RPM = 650, Mag = 30, Reserve = 150, Reload = 2.1, Spread = 1.6, ADSSpread = 0.3,
		Recoil = 1.0, Range = 350, Pellets = 1, Auto = true, ADSFov = 55, SpeedMod = 0,
		Rail = V(0, 0.19, -0.1), Sight = 0.34, Iron = {Rear = 0.5, Front = -1.5, Style = "Ring", Hole = 0.042, Thick = 0.015, Stem = 0.045, Post = 0.015, Guard = 0.012}, Muzzle = V(0, 0.06, -1.98), GripPos = V(0, -0.3, -0.85), MagPos = V(0, -0.8, -0.05),
		Categories = {"Optic", "Barrel", "Grip", "Mag"},
		ShotSound = "rbxassetid://113450029049580", ReloadSound = "rbxassetid://140069224599018", -- semi auto rifle shot / assault rifle reload
	},
	SMG = {
		Name = "Hornet SMG", Slot = "Primary", Price = 1200, Desc = "Fast fire, low recoil, fast on your feet.",
		Damage = 16, Head = 1.5, RPM = 900, Mag = 35, Reserve = 175, Reload = 1.7, Spread = 2.4, ADSSpread = 0.7,
		Recoil = 0.7, Range = 200, Pellets = 1, Auto = true, ADSFov = 62, SpeedMod = 2,
		Rail = V(0, 0.17, -0.1), Sight = 0.32, Iron = {Rear = 0.4, Front = -0.9, Style = "Ring"}, Muzzle = V(0, 0.04, -1.2), GripPos = V(0, -0.25, -0.55), MagPos = V(0, -0.8, -0.1),
		Categories = {"Optic", "Barrel", "Grip", "Mag"},
		ShotSound = "rbxassetid://110566678057336", ReloadSound = "rbxassetid://107027907490465", -- MP5 shot / sharp SMG reload
	},
	Shotgun = {
		Name = "Breacher Shotgun", Slot = "Primary", Price = 1500, Desc = "Devastating up close.",
		Damage = 13, Head = 1.3, RPM = 70, Mag = 6, Reserve = 36, Reload = 2.8, Spread = 5.5, ADSSpread = 4,
		Recoil = 3.5, Range = 70, Pellets = 9, Auto = false, ADSFov = 65, SpeedMod = 0,
		Rail = V(0, 0.17, -0.2), Sight = 0.32, Iron = {Rear = 0.3, Front = -2.05, Style = "Notch"}, Muzzle = V(0, 0.1, -2.15), GripPos = V(0, -0.3, -1.0),
		Categories = {"Optic", "Barrel", "Grip"},
		ShotSound = "rbxassetid://113543931016554", ReloadSound = "rbxassetid://110912571549014", -- shotgun shot / shell in
	},
	Sniper = {
		Name = "Longshot Sniper", Slot = "Primary", Price = 2500, Desc = "One-shot headshots at any range.",
		Damage = 95, Head = 2.0, RPM = 48, Mag = 5, Reserve = 30, Reload = 3.2, Spread = 4, ADSSpread = 0,
		Recoil = 5, Range = 800, Pellets = 1, Auto = false, ADSFov = 18, SpeedMod = -3,
		Rail = V(0, 0.18, -0.1), Sight = 0.36, Muzzle = V(0, 0.05, -2.95), GripPos = V(0, -0.3, -0.8), MagPos = V(0, -0.55, 0.1),
		Categories = {"Barrel", "Grip", "Mag"},
		ShotSound = "rbxassetid://98063753863205", ReloadSound = "rbxassetid://5652944509", -- sniper single shot / AX-50 reload
	},
	Pistol = {
		Name = "P9 Pistol", Slot = "Secondary", Price = 0, Desc = "Reliable sidearm.",
		Damage = 24, Head = 1.6, RPM = 420, Mag = 12, Reserve = 60, Reload = 1.5, Spread = 1.5, ADSSpread = 0.4,
		Recoil = 1.2, Range = 200, Pellets = 1, Auto = false, ADSFov = 65, SpeedMod = 0,
		SprintFire = true, -- can hip-fire while sprinting without stopping the sprint (fix-list item 17); other guns stop sprinting to shoot
		Rail = V(0, 0.31, -0.05), Sight = 0.34, Iron = {Rear = 0.4, Front = -0.42, Style = "Notch"}, Muzzle = V(0, 0.2, -0.5), MagPos = V(0, -0.6, 0.3),
		Categories = {"Optic", "Barrel", "Mag"},
		ShotSound = "rbxassetid://90432171903658", ReloadSound = "rbxassetid://127374386997069", -- pistol shot / pistol reload
	},
	Revolver = {
		Name = "Marshal Revolver", Slot = "Secondary", Price = 1000, Desc = "Slow, heavy, deadly.",
		Damage = 58, Head = 2.0, RPM = 130, Mag = 6, Reserve = 36, Reload = 2.4, Spread = 1.2, ADSSpread = 0.2,
		Recoil = 3.0, Range = 300, Pellets = 1, Auto = false, ADSFov = 60, SpeedMod = 0,
		Rail = V(0, 0.15, -0.1), Sight = 0.28, Iron = {Rear = 0.08, Front = -1.22, Style = "Notch"}, Muzzle = V(0, 0.1, -1.3),
		Categories = {"Optic", "Barrel"},
		ShotSound = "rbxassetid://18267120562", ReloadSound = "rbxassetid://2041035308", -- revolver shot / revolver reload
	},
}

-- Where the viewmodel hands sit on each gun (gun-local space)
local HANDS = {
	AR = {V(0, -0.2, 0.5), V(0, -0.12, -0.9)}, SMG = {V(0, -0.15, 0.3), V(0, -0.1, -0.65)},
	Shotgun = {V(0, -0.12, 0.55), V(0, -0.2, -0.85)}, Sniper = {V(0, -0.2, 0.55), V(0, -0.15, -0.8)},
	Pistol = {V(0, -0.25, 0.3), V(0.05, -0.45, 0.35)}, Revolver = {V(0, -0.25, 0.4), V(0.08, -0.45, 0.45)},
}
for id, h in HANDS do Config.Weapons[id].HandR = h[1]; Config.Weapons[id].HandL = h[2] end

-- Attachments ---------------------------------------------------------------
Config.AttachCategories = {"Optic", "Barrel", "Grip", "Mag"}
Config.Attachments = {
	RedDot = {Name = "Red Dot", Cat = "Optic", Price = 300, Mods = {ADSSpread = 0.8}},
	Scope4x = {Name = "4x Scope", Cat = "Optic", Price = 700, Mods = {ADSFov = 0.55}},
	Suppressor = {Name = "Suppressor", Cat = "Barrel", Price = 500, Mods = {Damage = 0.93, Recoil = 0.9}, Silent = true},
	Compensator = {Name = "Compensator", Cat = "Barrel", Price = 400, Mods = {Recoil = 0.7}},
	VertGrip = {Name = "Vertical Grip", Cat = "Grip", Price = 350, Mods = {Recoil = 0.85}},
	AngledGrip = {Name = "Angled Grip", Cat = "Grip", Price = 350, Mods = {Spread = 0.8}},
	ExtMag = {Name = "Extended Mag", Cat = "Mag", Price = 450, Mods = {Mag = 1.5}},
	FastMag = {Name = "Fast Mags", Cat = "Mag", Price = 450, Mods = {Reload = 0.7}},
}
-- Gun look (item 28). Materials per kind of part; colours still come from the skin. "Skin" = use the skin's
-- material for that kind. Details = small extra parts (grip panels and ridges, screws, magazine ribs).
Config.GunLook = {
	Materials = {
		barrel = "Metal",   -- barrels, muzzles, shotgun magazine tube
		metal = "Metal",    -- screws, pins, sniper scope
		grip = "Rubber",    -- grips and grip panels
		pad = "Rubber",     -- butt pads
	},
	Details = true,
	-- Uploaded texture images laid over gun parts of one material, tinted by the skin colour.
	-- "" = off for that material. Paste the asset id as "rbxassetid://123456".
	-- Uploaded 2026-12-13 but Studio couldn't load them yet ("not authorized"), so they're off. To try them:
	--   Metal = "rbxassetid://100597640203001", SmoothPlastic = "rbxassetid://82810818640806"
	Textures = {
		Metal = "",          -- brushed metal (gun_brushed_metal.png): barrels, screws, metal skins
		SmoothPlastic = "",  -- light wear and scuffs (gun_grunge_24.png): bodies of plain skins
	},
	TextureStuds = 1,        -- how many studs one copy of a texture covers: bigger = larger pattern
}

-- Red dot look (item 29). Reticle: "Dot", "CircleDot" (dot in a ring), "Chevron" (^ whose tip is the aim
-- point) or "Cross" (four short bars round a dot). Sizes are in studs on the glass; the old dot was 0.012.
Config.Optics = {
	RedDot = {
		Reticle = "CircleDot",
		ReticleColor = C(255, 45, 45),
		ReticleSize = 0.01,         -- the centre dot (the ring is 6 times this)
		GlassTint = C(170, 215, 235), -- light blue-green, like coated glass
		GlassTransparency = 0.82,   -- 1 = clear glass, lower = more tint
		WindowWidth = 0.2, WindowHeight = 0.15, -- the see-through window (the old one was 0.12 x 0.12)
		FrameThickness = 0.012,     -- the dark frame round the window (the old one was 0.03, too beefy)
	},
	-- 4x scope (item 26): looked through with the gun still on screen (the sniper keeps its full-screen scope).
	-- Reticle: "Cross", "Chevron" or "Dot", all on thin lines with thicker posts toward the edges.
	Scope4x = {
		Fov = 25,                   -- zoom while aiming, degrees (hip view is 70; 20 is a true 4x; the old 4x was 30)
		EyeRelief = 0.8,            -- studs from the eye to the back of the eyepiece ring (bigger = smaller circle)
		RingThickness = 0.01,       -- the dark eyepiece ring round the view (was 0.022, too thick)
		Reticle = "Cross",
		ReticleColor = C(15, 15, 15),
		LineWidth = 0.0008,         -- reticle line thickness on the lens, studs
		LensTint = C(190, 215, 235),
		LensTransparency = 0.9,     -- 1 = clear lens
	},
}
Config.AttachOrder = {"RedDot", "Scope4x", "Suppressor", "Compensator", "VertGrip", "AngledGrip", "ExtMag", "FastMag"}

-- Skins ----------------------------------------------------------------------
Config.RarityColors = {Common = C(180, 184, 196), Rare = C(70, 140, 255), Epic = C(176, 90, 255), Legendary = C(255, 170, 30)}
Config.SkinOrder = {"Default", "Carbon", "Desert", "Arctic", "Crimson", "Toxic", "Void", "GoldRush", "Nebula", "Inferno"}
Config.Skins = {
	Default = {Name = "Factory", Rarity = "Common", Price = 0, Main = C(74, 78, 88), Accent = C(110, 116, 128), Dark = C(32, 34, 40), Material = "SmoothPlastic"},
	Carbon = {Name = "Carbon Fiber", Rarity = "Common", Price = 400, Main = C(28, 28, 30), Accent = C(52, 52, 58), Dark = C(14, 14, 16), Material = "Metal"},
	Desert = {Name = "Desert Tan", Rarity = "Common", Price = 500, Main = C(196, 170, 120), Accent = C(150, 125, 85), Dark = C(70, 58, 40), Material = "SmoothPlastic"},
	Arctic = {Name = "Arctic", Rarity = "Rare", Price = 900, Main = C(225, 235, 245), Accent = C(120, 180, 235), Dark = C(60, 80, 110), Material = "SmoothPlastic", AccentMaterial = "Ice"},
	Crimson = {Name = "Crimson", Rarity = "Rare", Price = 900, Main = C(170, 25, 35), Accent = C(230, 60, 60), Dark = C(30, 10, 12), Material = "Metal"},
	Toxic = {Name = "Toxic", Rarity = "Epic", Price = 1800, Main = C(30, 34, 30), Accent = C(80, 255, 80), Dark = C(15, 20, 15), Material = "Metal", AccentMaterial = "Neon"},
	Void = {Name = "Void", Rarity = "Epic", Price = 1800, Main = C(35, 20, 60), Accent = C(170, 90, 255), Dark = C(10, 5, 20), Material = "Metal", AccentMaterial = "Neon"},
	GoldRush = {Name = "Gold Rush (VIP)", Rarity = "Legendary", Price = 0, VIP = true, Main = C(255, 200, 60), Accent = C(255, 235, 150), Dark = C(120, 80, 10), Material = "Metal"},
	Nebula = {Name = "Nebula (Premium)", Rarity = "Legendary", Price = 0, Premium = true, Main = C(40, 20, 90), Accent = C(255, 90, 200), Dark = C(10, 10, 40), Material = "Foil", AccentMaterial = "Neon"},
	Inferno = {Name = "Inferno (Premium)", Rarity = "Legendary", Price = 0, Premium = true, Main = C(30, 10, 5), Accent = C(255, 110, 20), Dark = C(10, 5, 0), Material = "CorrodedMetal", AccentMaterial = "Neon"},
}

function Config.OwnsSkin(profile, id)
	local s = Config.Skins[id]
	if not s then return false end
	local passes = profile.Passes or profile._Passes or {}
	if s.VIP then return passes.VIP == true end
	if s.Premium then return passes.PremiumSkins == true end
	return s.Price == 0 or profile.OwnedSkins[id] == true
end

-- Stats with attachment modifiers applied -----------------------------------------
local STAT_KEYS = {"Damage", "Head", "RPM", "Mag", "Reserve", "Reload", "Spread", "ADSSpread", "Recoil", "Range", "Pellets", "ADSFov", "SpeedMod"}
function Config.GetStats(weaponId, attach)
	local w = Config.Weapons[weaponId]
	local s = {Auto = w.Auto, SprintFire = w.SprintFire}
	for _, k in STAT_KEYS do s[k] = w[k] end
	for cat, id in attach or {} do
		local a = Config.Attachments[id]
		if a and a.Cat == cat and table.find(w.Categories, cat) then
			for k, m in a.Mods do s[k] = s[k] * m end
			if a.Silent then s.Silent = true end
		end
	end
	s.Mag = math.floor(s.Mag + 0.5)
	return s
end

-- Trees (item 32). Leaves used to be walk-through but still stopped bullets: a player with their head in the leaves
-- could see and shoot out while shots coming in hit the leaves. Solid leaves keep heads out, so they're cover both ways.
Config.Trees = {
	SolidLeaves = true,    -- true = you can't walk or jump into tree leaves (false = the old walk-through leaves)
	TreehouseLeafLift = 6, -- studs the Jungle Temple tree-house leaves sit higher, so you can stand on the floor under them (old: 0)
	TopPushSpeed = 16,     -- studs/s you slide off if you land on top of a tree's leaves (0 = you can stand on tree tops)
}

-- Map edges and buildings (item 35)
Config.MapEdges = {
	WallDepth = 8,      -- studs the border walls reach below the ground, so no sky shows under them (old: 0). Same height above ground
	SlabInset = 0.05,   -- studs a building's floors sit in from its outer walls, so the two don't flicker (old: 0)
}

-- Maps -------------------------------------------------------------------------
-- Lighting guide: Ambient/OutdoorAmbient light the shadows (higher = flatter, washed out), Brightness is the sun,
-- ExposureCompensation brightens the whole picture. Every map lists every value, because a value a map leaves out
-- would carry over from the previous map. Old values (before the 2026-12 brightness pass) are in each comment.
local function atmo(color, decay, density, haze) -- Haze/Glare were 1 and 0.2 everywhere (pale, foggy look)
	return {Color = color, Decay = decay, Density = density or 0.25, Haze = haze or 0.6, Glare = 0.1, Offset = 0.2}
end
Config.Maps = {
	{Id = "Dustyard", Name = "Dustyard", Desc = "Open desert arena. Fight for the central tower.",
		PostEffects = {ColorCorrectionEffect = {TintColor = C(255, 244, 228), Saturation = 0.2}}, -- item 14 step 2: warm desert tint
		Ambient = "rbxassetid://9125742262", -- background loop: airy wind
		-- old: Brightness 3, Ambient 140,130,115, OutdoorAmbient 170,160,140
		Lighting = {ClockTime = 14, Brightness = 2.8, ExposureCompensation = 0, Ambient = C(95, 88, 78), OutdoorAmbient = C(125, 118, 103), FogEnd = 4000, Atmosphere = atmo(C(230, 205, 160), C(200, 160, 110))}},
	{Id = "NeonComplex", Name = "Neon Complex", Desc = "Neon-lit arena with balconies and tight cover.",
		PostEffects = {BloomEffect = {Intensity = 0.5, Threshold = 1.1}, ColorCorrectionEffect = {Saturation = 0.25}}, -- item 14 step 2: more neon glow
		Ambient = "rbxassetid://9112777364", -- background loop: electrical rumble
		-- darker on purpose so the neon carries the scene. Old: Brightness 3.5, Exposure 0.5, Ambient 170,165,215, OutdoorAmbient 185,180,230
		-- prefer it brighter? try Brightness 2.8, Ambient 115,112,145, OutdoorAmbient 130,127,160
		Lighting = {ClockTime = 15, Brightness = 2.2, ExposureCompensation = 0, Ambient = C(95, 92, 120), OutdoorAmbient = C(110, 107, 137), FogEnd = 4000, Atmosphere = atmo(C(175, 165, 240), C(130, 110, 200), 0.12)}},
	{Id = "FrostOutpost", Name = "Frost Outpost", Desc = "Snowy container yard with sniper towers.",
		PostEffects = {ColorCorrectionEffect = {TintColor = C(236, 244, 255), Saturation = 0.1}}, -- item 14 step 2: cool tint, calmer colours
		Ambient = "rbxassetid://4175285709", -- background loop: blizzard
		-- snow reflects a lot, so it gets a little less sun. Old: Brightness 3, Ambient 150,170,200, OutdoorAmbient 180,200,230, Density 0.3
		-- item 14: Brightness 2.6 -> 2.2 and lamps at 0.4 strength so the snow is not blown out under the new lighting
		LightScale = 0.4, -- multiplies every lamp on this map (1 = as built)
		Lighting = {ClockTime = 11, Brightness = 2.2, ExposureCompensation = 0, Ambient = C(100, 113, 133), OutdoorAmbient = C(125, 139, 160), FogEnd = 4000, Atmosphere = atmo(C(220, 235, 250), C(180, 200, 230), 0.25)}},
	{Id = "JungleTemple", Name = "Jungle Temple", Desc = "Overgrown ruins around a stepped temple.",
		PostEffects = {ColorCorrectionEffect = {TintColor = C(245, 255, 240), Saturation = 0.28}}, -- item 14 step 2: lush green tint
		Ambient = "rbxassetid://9113048424", -- background loop: jungle by day
		-- old: Brightness 3, Ambient 120,150,110, OutdoorAmbient 150,180,130, Density 0.3
		Lighting = {ClockTime = 15, Brightness = 2.6, ExposureCompensation = 0, Ambient = C(80, 100, 73), OutdoorAmbient = C(105, 126, 91), FogEnd = 4000, Atmosphere = atmo(C(180, 220, 170), C(120, 170, 110), 0.27)}},
	{Id = "Skyline", Name = "Skyline", Desc = "Rooftop fights. Mind the gap and don't fall.",
		PostEffects = {BloomEffect = {Intensity = 0.45, Threshold = 1.15}, ColorCorrectionEffect = {TintColor = C(255, 247, 238)}}, -- item 14 step 2: neon glow back, slightly warm
		Ambient = "rbxassetid://9112758500", -- background loop: city afternoon
		-- old: Brightness 3, Ambient 150,125,120, OutdoorAmbient 200,155,125
		-- item 14 (shadows on): early-afternoon sun so the roofs are not in skyscraper shadow (16.3 still was). Old: ClockTime 17, Ambient 100,83,80, OutdoorAmbient 140,108,88
		Lighting = {ClockTime = 14, Brightness = 2.6, ExposureCompensation = 0, Ambient = C(112, 94, 90), OutdoorAmbient = C(155, 122, 100), FogEnd = 4000, Atmosphere = atmo(C(255, 190, 145), C(220, 130, 90), 0.2)}},
	{Id = "Foundry", Name = "Foundry", Desc = "Molten lava river, bridges and catwalks.",
		PostEffects = {BloomEffect = {Intensity = 0.4, Threshold = 1.15}, ColorCorrectionEffect = {TintColor = C(255, 238, 222)}}, -- item 14 step 2: hot tint, lava glows more
		Ambient = "rbxassetid://9112822943", -- background loop: lava rumble
		-- darker on purpose so the lava glows. Old: Brightness 3, Exposure 0.3, Ambient 155,125,110, OutdoorAmbient 180,140,115
		-- prefer it brighter? try Brightness 2.6, Ambient 105,85,75, OutdoorAmbient 125,98,80
		-- item 14 (shadows on): shorter shadows and a little more fill light. Old: ClockTime 17, Ambient 85,68,60, OutdoorAmbient 100,78,64
		Lighting = {ClockTime = 15.5, Brightness = 2.0, ExposureCompensation = 0, Ambient = C(105, 84, 74), OutdoorAmbient = C(135, 106, 87), FogEnd = 4000, Atmosphere = atmo(C(220, 140, 95), C(160, 80, 50), 0.2)}},
	{Id = "Backrooms", Name = "The Backrooms", Desc = "Endless yellow rooms and humming lights. All indoors.",
		PostEffects = {BloomEffect = {Intensity = 0.35, Threshold = 1.2}, ColorCorrectionEffect = {TintColor = C(255, 249, 228), Saturation = 0.05}}, -- item 14 step 2: fluorescent glow, faded colours
		Ambient = "rbxassetid://9112825337", -- background loop: machine room hum (picked earlier for the indoor map)
		-- indoors under a ceiling, so the sun barely matters: Ambient does most of the lighting (warm yellow), and a
		-- thicker Atmosphere gives the damp, hazy look down long rooms. Darker, creepier: Ambient 130,118,82. Less haze: lower Density.
		-- item 14: the ceiling now blocks the sky for real, so exposure 0 -> 0.7 keeps the approved brightness (lower = creepier)
		Lighting = {ClockTime = 14, Brightness = 1, ExposureCompensation = 0.7, Ambient = C(150, 136, 94), OutdoorAmbient = C(150, 136, 94), FogEnd = 4000, Atmosphere = atmo(C(240, 225, 170), C(200, 180, 120), 0.3, 0.4)}},
}
-- lobby stays cheerful, just less washed out. Old: Brightness 3.5, Exposure 0.5, Ambient 165,165,210, OutdoorAmbient 185,185,230
Config.LobbyLighting = {ClockTime = 15, Brightness = 2.8, ExposureCompensation = 0.2, Ambient = C(110, 110, 140), OutdoorAmbient = C(130, 130, 162), FogEnd = 4000, Atmosphere = atmo(C(190, 185, 240), C(140, 130, 220), 0.12)}
-- Lobby glow lights (the 19 PointLights on the neon bars, pillar tops, podium, core and lamp posts).
-- They used to be 2.5-3 bright with ranges up to 70 and overlapped so much the lobby turned white a few seconds in.
Config.LobbyLightBrightness = 0.7   -- brightness of every lobby light (was 2.5 on neon, 3 on lamp posts)
Config.LobbyLightRangeScale = 0.65  -- multiplies each light's reach (1 = old ranges of 40-70 studs)
Config.ObbyStepHeight = 2        -- lobby obby: how much higher each pad is than the last (bigger = harder)

-- Lighting quality (fix-list item 14, step 1) ------------------------------------------
-- Two settings only Studio can change (game scripts aren't allowed), so they live in default.project.json under
-- "Lighting" and go into every build: LightingStyle "Realistic" (old "Soft") and PrioritizeLightingQuality true
-- (default.project.json also marks Lighting as already migrated: without that, Studio re-runs its lighting
-- migration when it opens a built file and silently switches back to Soft with quality off. Fixed 2026-12-13.)
-- (old false). Realistic = proper sun shadows and lamps that light nearby walls; Soft = the old flat look.
-- This one scripts can set; it's applied when the server starts:
Config.LightingQuality = {
	GlobalShadows = true, -- sun shadows from buildings, trees and props (old false: no shadows anywhere)
}
-- Terrain (fix-list item 14 step 4): Dustyard, Frost Outpost and Jungle Temple now stand on Roblox terrain (sand,
-- snow, grass) with low banks along the walls, instead of one flat floor part. Terrain is cleared when the map ends.
Config.TerrainGrassBlades = true -- animated grass blades on terrain grass (only Jungle Temple has grass); false = flat grass

-- Screen effects used in lobby and matches (were hard-coded in MatchService) ----------
-- Bloom makes bright things glow. Threshold = how bright something must be to glow (old 1.1); Intensity old 0.35.
-- Each map can override any of these with its own PostEffects table in Config.Maps (only the values it lists change).
-- TintColor tints the whole screen (white = no tint). Back in the lobby everything returns to the values below.
Config.PostEffects = {
	BloomEffect = {Intensity = 0.25, Size = 24, Threshold = 1.3},
	ColorCorrectionEffect = {Saturation = 0.18, Contrast = 0.1, Brightness = 0, TintColor = C(255, 255, 255)}, -- old Contrast 0.08, Brightness 0.02
	SunRaysEffect = {Intensity = 0.08, Spread = 0.6},
}

-- Game modes (fix-list item 22) ----------------------------------------------
-- Players vote a mode next to the map. Modes needing more players than are in the server are not offered.
Config.ModeVoteCount = 0        -- how many modes are offered in each vote (0 = every mode; owner asked for all)
Config.FriendlyFire = false     -- team modes: can bullets and grenades hurt teammates?
Config.TeamNames = {"Red", "Blue"}
Config.TeamColors = {Red = C(220, 70, 70), Blue = C(70, 130, 230)}
-- Optional objective spot per map (offset from the map's origin, like MapBuilder positions) for the capture point,
-- golden gun and flag. Maps not listed use the spawn point nearest the middle. Example: Dustyard = V(0, 3, 0),
Config.ObjectiveSpots = {}
-- Optional flag bases per map for Capture the Flag, e.g. Dustyard = {Red = V(-150, 3, 0), Blue = V(150, 3, 0)}.
-- Maps not listed use the two spawn points farthest apart.
Config.FlagBases = {}
Config.Modes = {
	{Id = "FFA", Name = "Free for All", Vote = "Everyone for themselves. First to 50 kills wins.", -- one line on the vote screen
		Desc = "Everyone for themselves. First to the kill limit wins.",
		Teams = false, MinPlayers = 1, -- uses Config.ScoreLimit and Config.RoundTime
		KillList = true, -- show the kill list under the timer (Config.KillList, item 37)
		UnlimitedAmmo = true}, -- spare ammo never runs out, but you still reload each magazine (item 36). Add this line to any other mode to turn it on there
	{Id = "TDM", Name = "Team Deathmatch", Vote = "Red vs Blue. Every kill scores for your team. First team to 35 kills wins.", -- one line on the vote screen
		Desc = "Red vs Blue. Every kill scores for your team.",
		Teams = true, MinPlayers = 2, RoundTime = 480,
		ScoreLimit = 35, -- team kills to win, any team size (owner 2026-12-13)
		-- ScoreLimitByTeamSize = {15, 25, 35}, -- optional: a different target per players per team (1v1, 2v2, 3v3)
		},
	{Id = "LMS", Name = "Last Stand", Vote = "2 lives each. Lose both and you watch. Last player still alive wins.", -- one line on the vote screen
		Desc = "Everyone gets 2 lives. Lose them all and you're out. Last one standing wins.",
		Teams = false, MinPlayers = 2, RoundTime = 480,
		Lives = 2}, -- lives per player (owner OK). If time runs out: most lives left wins, then most kills (owner left it to us)
	{Id = "GOLD", Name = "Golden Shot", Vote = "Grab the golden pistol: one-hit kills. First to 25 kills wins.", -- one line on the vote screen
		Desc = "One golden pistol waits in the middle. It kills in one hit, but everyone can see who has it.",
		Teams = false, MinPlayers = 2, RoundTime = 480,
		ScoreLimit = 25,            -- kills to win (owner OK)
		KillList = true,            -- show the kill list under the timer (Config.KillList, item 37)
		Carry = {                   -- the golden gun
			Label = "GOLDEN GUN", Color = C(255, 200, 60), -- name over the holder and on the pickup, and its colour
			Weapon = "Pistol",      -- base gun (handling, ammo, sound); its damage is replaced
			Skin = "GoldRush",      -- look of the golden gun
			Damage = 1000,          -- any hit kills
			PickupDelay = 5,        -- seconds after the match starts before the gun appears
			DropDelay = 1.5,        -- seconds a dropped gun waits before it can be picked up again
		}},
	{Id = "KEEP", Name = "Keep Away", Vote = "Hold the flag 60 s in total to win. The carrier is slower, pistol only.", -- one line on the vote screen
		Desc = "Grab the flag and hold on. The carrier is slower and has only a pistol. First to 60 seconds wins.",
		Teams = false, MinPlayers = 2, RoundTime = 480,
		Carry = {                   -- the flag
			Label = "FLAG", Color = C(80, 200, 255),
			Weapon = "Pistol",      -- the carrier can only use a pistol (owner OK)
			Skin = "Default",
			Damage = nil,           -- nil = the pistol's normal damage
			SpeedMul = 0.8,         -- carrier moves at 80% speed (owner OK)
			HoldToWin = 60,         -- seconds of holding to win (owner OK); if time runs out, the longest hold wins
			PickupDelay = 5,        -- seconds after the match starts before the flag appears
			DropDelay = 1.5,        -- seconds a dropped flag waits before it can be picked up again
		}},
	{Id = "CP", Name = "Capture Point", Vote = "Red vs Blue. Stand in the circle with no enemies in it. First to 100 wins.", -- one line on the vote screen
		Desc = "Red vs Blue. Stand in the circle with no enemies in it to score. First to 100 wins.",
		Teams = true, MinPlayers = 2, RoundTime = 480,
		ScoreLimit = 100,           -- points to win (suggestion, owner to confirm); kills do not score in this mode
		Point = {
			Radius = 14,            -- size of the circle (studs)
			Height = 8,             -- how far above/below the circle still counts (studs)
			PointsPerSecond = 1,    -- points per second while only your team is inside
			NeutralColor = C(230, 230, 230), ContestedColor = C(255, 170, 40), -- circle colour when empty / both teams inside
		}},
	{Id = "CTF", Name = "Capture the Flag", Vote = "Red vs Blue. Bring the enemy flag to your base. First to 3 captures wins.", -- one line on the vote screen
		Desc = "Red vs Blue. Grab the enemy flag and bring it to your base while your own flag is home. First to 3.",
		Teams = true, MinPlayers = 2, RoundTime = 480,
		ScoreLimit = 3,             -- captures to win (suggestion, owner to confirm); kills do not score in this mode
		Flags = {
			TouchRadius = 5,        -- how close you must get to a flag or base to grab, return or capture (studs)
			ReturnTime = 20,        -- a dropped flag goes home by itself after this many seconds
			OwnSideShare = 0.5,     -- you respawn in this share of the spawn points nearest your own base
			LabelDistance = 400,    -- how far away the "RED FLAG" / "BLUE FLAG" labels show (studs)
		}},
	{Id = "HORDE", Name = "Zombie Horde", Vote = "Team up against zombies. Down until the next wave. Survive 10 waves.", -- one line on the vote screen
		Desc = "Everyone against waves of zombies. Fall and you're out until the next wave. Survive 10 waves to win.",
		Teams = false, MinPlayers = 1, RoundTime = 900, -- 15 minutes; if time runs out the horde wins
		NoPvP = true,               -- players can't hurt each other
		Horde = {                   -- all suggestions, for the son to tune
			Waves = 10,             -- survive this many waves to win
			FirstWaveDelay = 5,     -- seconds after the match starts before wave 1
			WaveBreak = 8,          -- seconds between waves
			BaseCount = 6,          -- zombies in wave 1
			CountPerWave = 3,       -- extra zombies each wave
			CountPerExtraPlayer = 0.5, -- each player beyond the first adds this share more zombies
			MaxAlive = 24,          -- most zombies alive at once (keeps the server smooth)
			SpawnInterval = 0.6,    -- seconds between zombies appearing
			BaseHealth = 80,        -- zombie health in wave 1
			HealthPerWave = 0.15,   -- +15% health each wave
			BaseSpeed = 10,         -- zombie walk speed in wave 1 (players walk 15, sprint 23)
			SpeedPerWave = 0.6,     -- faster each wave
			MaxSpeed = 16,
			HitDamage = 15,         -- damage per zombie hit
			HitCooldown = 1,        -- seconds between hits from one zombie
			HitRange = 4,           -- how close a zombie must be to hit (studs)
			DirectRange = 30,       -- closer than this they walk straight at you; farther they find a path
			ZombieCoins = 10,       -- coins per zombie kill (VIP doubles)
		}},
}

return Config
