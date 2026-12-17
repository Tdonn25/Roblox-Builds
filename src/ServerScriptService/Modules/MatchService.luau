-- Game loop: lobby -> map vote -> match (free-for-all) -> results -> lobby.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local HttpService = game:GetService("HttpService")
local Debris = game:GetService("Debris")
local PhysicsService = game:GetService("PhysicsService") -- collision group for dead bodies (item 33)
local TweenService = game:GetService("TweenService")
local Config = require(RS.Shared.Config)
local ModeService = require(script.Parent.ModeService) -- game modes (fix-list item 22)
local RankedService = require(script.Parent.RankedService) -- ranked rating (fix-list item 23)
local AbilityService = require(script.Parent.AbilityService) -- abilities (fix-list item 24)
local AwardService = require(script.Parent.AwardService) -- end-of-match awards (fix-list item 31)

local MatchService = {}

function MatchService.Init(Remotes, DataService, ShopService, WeaponService, MapBuilder, Lobby)
	local state = "Waiting"
	local currentMap, mapOrigin, mapSpawns, deathY
	local options, votes = {}, {}
	local modeOptions, modeVotes = {}, {}
	WeaponService.CanDamage = ModeService.CanDamage
	WeaponService.UnlimitedAmmo = ModeService.UnlimitedAmmo -- item 36
	ModeService.Init(Remotes, WeaponService)
	local matchOver = false
	local _, lobbySpawns = Lobby.Build()

	local function setState(s, duration)
		state = s
		RS:SetAttribute("State", s)
		RS:SetAttribute("EndTime", workspace:GetServerTimeNow() + (duration or 0))
	end
	local atmo = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
	atmo.Parent = Lighting
	local function fx(cls, props)
		local e = Lighting:FindFirstChildOfClass(cls) or Instance.new(cls)
		for k, v in props do e[k] = v end
		e.Parent = Lighting
	end
	-- screen effects: the shared values, then the map's own overrides (nil in the lobby)
	local function applyEffects(overrides)
		for cls, props in Config.PostEffects do fx(cls, props) end
		for cls, props in overrides or {} do fx(cls, props) end
	end
	applyEffects(nil)
	for k, v in Config.LightingQuality do
		local ok, err = pcall(function() Lighting[k] = v end)
		if not ok then warn("[Lighting] could not set " .. k .. ": " .. tostring(err)) end
	end
	-- report which lighting mode is active (Technology is deprecated and unreadable; LightingStyle replaced it)
	local okStyle, style = pcall(function() return Lighting.LightingStyle end)
	print("[Lighting] LightingStyle:", okStyle and tostring(style) or "n/a", " PrioritizeLightingQuality:", Lighting.PrioritizeLightingQuality, " GlobalShadows:", Lighting.GlobalShadows)
	local function applyLighting(cfg)
		for k, v in cfg do
			if k == "Atmosphere" then for ak, av in v do atmo[ak] = av end
			else Lighting[k] = v end
		end
	end
	applyLighting(Config.LobbyLighting)

	local function pickSpawn(player)
		local best, bestScore
		local pool = ModeService.SpawnPool(player) or mapSpawns -- Capture the Flag: spawns on your own side
		for _ = 1, 6 do
			local s = pool[math.random(#pool)]
			local minD = 1e9
			for _, other in Players:GetPlayers() do
				local r = other ~= player and other:GetAttribute("InMatch") and not ModeService.SameTeam(player, other) and other.Character and other.Character:FindFirstChild("HumanoidRootPart")
				if r then minD = math.min(minD, (r.Position - s).Magnitude) end
			end
			if not bestScore or minD > bestScore then best, bestScore = s, minD end
		end
		return best
	end

	local spawnPlayer

	-- Bodies (fix-list item 33). A dead body goes limp, can't be shot (raycasts pass through), doesn't block
	-- players (its own collision group) and fades away after Config.Death.BodyTime.
	pcall(function()
		PhysicsService:RegisterCollisionGroup("Characters")
		PhysicsService:RegisterCollisionGroup("Corpses")
		PhysicsService:CollisionGroupSetCollidable("Corpses", "Characters", false)
		PhysicsService:CollisionGroupSetCollidable("Corpses", "Corpses", false)
	end)
	local corpses = Instance.new("Folder")
	corpses.Name = "Corpses"; corpses.Parent = workspace
	-- player -> the character they are playing now (item 34). Roblox fires Died a second time when a dead body is moved
	-- to the Corpses folder, so a death only counts for this character, and only once.
	local playing = {}
	local dying = {} -- player -> {Char, Can (may respawn), At (os.clock of death)}: who is on the death screen

	local function ragdoll(char)
		local D = Config.Death
		local hum = char:FindFirstChildOfClass("Humanoid")
		if hum then hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None end
		-- Roblox lets go of the root joint on death; without this the invisible root part falls through the floor
		local hrp, lt = char:FindFirstChild("HumanoidRootPart"), char:FindFirstChild("LowerTorso")
		if hrp and lt then
			local w = Instance.new("WeldConstraint")
			w.Part0, w.Part1 = hrp, lt
			w.Parent = hrp
		end
		for _, d in char:GetDescendants() do
			if d:IsA("BasePart") then
				d.CanQuery = false; d.CanTouch = false -- shots go through, nothing can touch it
				d.CollisionGroup = "Corpses"
				if d.Name == "HumanoidRootPart" then d.CanCollide = false
				elseif D.Ragdoll and not d:FindFirstAncestorOfClass("Accessory") and not d:FindFirstAncestor("WorldGun") then d.CanCollide = true end
			elseif D.Ragdoll and (d:IsA("AnimationConstraint") or d:IsA("Motor6D")) and d.Name ~= "Root" then -- Root holds the (non-colliding) root part to the body
				d.Enabled = false -- the ball-socket joints the body already has take over: limbs go loose
			end
		end
	end
	local function fadeBody(body)
		for _, d in body:GetDescendants() do
			if (d:IsA("BasePart") and d.Transparency < 1) or d:IsA("Decal") then TweenService:Create(d, TweenInfo.new(0.6), {Transparency = 1}):Play() end
		end
		Debris:AddItem(body, 0.7)
	end
	-- turn a dead character into a body that is no one's: GetPlayerFromCharacter no longer finds it, so it can't be
	-- hit, scored or killed again. It stays until BodyTime after the death.
	local function keepBody(player, char, diedAt)
		if player.Character == char then player.Character = nil end
		for _, d in char:GetDescendants() do
			if d:IsA("BaseScript") then d:Destroy()
			elseif d:IsA("BasePart") then pcall(d.SetNetworkOwner, d, nil) end
		end
		char.Parent = corpses
		task.delay(math.max(0, Config.Death.BodyTime - (os.clock() - diedAt)), function()
			if char.Parent == corpses then fadeBody(char) end
		end)
	end

	local function onDied(player, char)
		if playing[player] ~= char then return end -- an old body, or a death already handled (item 34)
		playing[player] = nil
		WeaponService.Clear(player)
		ModeService.HolderDied(player, char) -- Golden Shot: the gun drops here
		ModeService.FlagCarrierDied(player, char) -- Capture the Flag: the flag drops here
		local canRespawn = ModeService.CanPlay(player) -- out players who die in the lobby stay out
		local inMatch = player:GetAttribute("InMatch") and (state == "Match" or state == "Starting")
		if inMatch then
			canRespawn = ModeService.OnDeath(player) -- Last Stand: false once out of lives
			local ls = player:FindFirstChild("leaderstats")
			if ls then ls.Deaths.Value += 1 end
			local p = DataService.Get(player)
			if p then p.Deaths += 1 end
			AwardService.Death(player) -- ends the kill streak (item 31)
		end
		pcall(ragdoll, char)
		if not inMatch then -- lobby (obby falls) and between rounds: as before item 33
			task.delay(Config.RespawnTime, function()
				if not player.Parent or player.Character ~= char then return end
				local live = state == "Match" or state == "Starting"
				if live and not player:GetAttribute("AFK") then spawnPlayer(player, canRespawn)
				elseif live or state == "Waiting" or state == "Intermission" or state == "Voting" then spawnPlayer(player, false) end
			end)
			return
		end
		-- the death screen (item 33): the client reads these; the server keeps the real timers
		local D = Config.Death
		local rec = {Char = char, Can = canRespawn, At = os.clock()}
		dying[player] = rec
		local now = workspace:GetServerTimeNow()
		player:SetAttribute("RespawnAt", now + D.MinRespawnTime)
		player:SetAttribute("AutoRespawnAt", canRespawn and now + D.AutoRespawnTime or 0)
		player:SetAttribute("DeadMode", canRespawn and "Respawn" or (player:GetAttribute("Down") and "Down" or "Out"))
		task.delay(canRespawn and D.AutoRespawnTime or D.BodyTime, function()
			if dying[player] ~= rec or not player.Parent then return end
			local live = state == "Match" or state == "Starting"
			if not live then return end -- the round ended: everyone goes back to the lobby anyway
			if player:GetAttribute("AFK") then spawnPlayer(player, false) -- AFK players go back to the lobby (item 21)
			elseif canRespawn then spawnPlayer(player, true)
			elseif player.Character == char then keepBody(player, char, rec.At) end -- out / down: keep spectating, tidy the body away
		end)
	end

	-- the death screen's buttons. Only asks: the server checks the player really is dead in this match, may come
	-- back, and has waited MinRespawnTime.
	Remotes.DeathAction.OnServerEvent:Connect(function(player, action)
		local rec = dying[player]
		if not rec or (action ~= "Respawn" and action ~= "Lobby") then return end
		if not (state == "Match" or state == "Starting") or player:GetAttribute("AFK") then return end
		if action == "Respawn" then
			if not rec.Can or os.clock() - rec.At < Config.Death.MinRespawnTime - 0.1 then return end
			task.spawn(spawnPlayer, player, true)
		elseif not rec.Can then -- out of lives / down: wait in the lobby instead of spectating
			task.spawn(spawnPlayer, player, false)
		end
	end)

	-- Smooth bodies (fix-list item 15): spawn with a rounder body in place of a blocky one (Config.SmoothBodies).
	-- The player's own avatar is read once per visit; head, face, clothes, accessories and colours are kept.
	local avatarCache = {}
	Players.PlayerRemoving:Connect(function(pl) avatarCache[pl] = nil end)
	local function isBlocky(desc)
		if desc.Torso == 0 then return true end
		for _, name in Config.BlockyBodies or {} do
			local b = Config.BodyPresets[name]
			if b and b.Torso == desc.Torso then return true end
		end
		return false
	end
	local function loadCharacter(player)
		local sb = Config.SmoothBodies
		local body = sb and sb.Enabled and Config.BodyPresets and Config.BodyPresets[sb.Body]
		if body then
			local base = avatarCache[player]
			if base == nil then
				local ok, d = false, nil
				if player.UserId > 0 then ok, d = pcall(Players.GetHumanoidDescriptionFromUserIdAsync, Players, player.UserId) end
				base = ok and d or false -- false: no avatar to read (local test players), use a plain one
				avatarCache[player] = base
			end
			local desc = base and base:Clone() or Instance.new("HumanoidDescription")
			if not sb.OnlyBlocky or isBlocky(desc) then
				for k, v in body do desc[k] = v end
				local ok, err = pcall(player.LoadCharacterWithHumanoidDescriptionAsync, player, desc)
				if ok and player.Character then return end
				warn("[Avatar] smooth body failed, using the normal avatar: " .. tostring(err))
			end
		end
		player:LoadCharacter()
	end

	-- rank badge over the head in the lobby (item 23): tier name in the tier's colour
	local function setRankTag(player)
		local head = player.Character and player.Character:FindFirstChild("Head")
		if not head or player:GetAttribute("InMatch") then return end
		local p = DataService.Get(player)
		local tier = Config.Tier(p and p.Rating)
		local tag = Instance.new("BillboardGui")
		tag.Name = "RankTag"; tag.Size = UDim2.fromOffset(84, 20); tag.StudsOffset = Vector3.new(0, 3.4, 0)
		tag.MaxDistance = Config.Ranked.BadgeDistance
		local l = Instance.new("TextLabel")
		l.Size = UDim2.fromScale(1, 1); l.BackgroundColor3 = Color3.fromRGB(12, 14, 22); l.BackgroundTransparency = 0.35
		l.Text = string.upper(tier.Name); l.TextColor3 = tier.Color; l.Font = Enum.Font.GothamBold; l.TextSize = 14
		Instance.new("UICorner").Parent = l
		l.Parent = tag
		tag.Parent = head
	end

	-- AFK tag over the head (item 21), so everyone in the lobby can see who is away
	local function setAfkTag(player)
		local head = player.Character and player.Character:FindFirstChild("Head")
		if not head then return end
		local tag = head:FindFirstChild("AfkTag")
		if not player:GetAttribute("AFK") then
			if tag then tag:Destroy() end
			return
		end
		if tag then return end
		tag = Instance.new("BillboardGui")
		tag.Name = "AfkTag"; tag.Size = UDim2.fromOffset(70, 26); tag.StudsOffset = Vector3.new(0, 2.4, 0); tag.MaxDistance = 150
		local l = Instance.new("TextLabel")
		l.Size = UDim2.fromScale(1, 1); l.BackgroundColor3 = Color3.fromRGB(12, 14, 22); l.BackgroundTransparency = 0.25
		l.Text = "AFK"; l.TextColor3 = Color3.fromRGB(255, 166, 0); l.Font = Enum.Font.GothamBold; l.TextSize = 18
		Instance.new("UICorner").Parent = l
		l.Parent = tag
		tag.Parent = head
	end

	spawnPlayer = function(player, inMatch)
		if not player.Parent or not DataService.Get(player) then return end
		if inMatch and not mapSpawns then inMatch = false end
		-- leaving the death screen (item 33): during a match the old body stays behind for a few seconds
		local rec = dying[player]
		dying[player] = nil
		playing[player] = nil -- the old character is on its way out: its death no longer counts (item 34)
		player:SetAttribute("DeadMode", nil)
		local old = player.Character
		local oldHum = old and old:FindFirstChildOfClass("Humanoid")
		if rec and old == rec.Char and oldHum and oldHum.Health <= 0 and (state == "Match" or state == "Starting") then
			pcall(keepBody, player, old, rec.At)
		end
		player:SetAttribute("InMatch", inMatch)
		loadCharacter(player)
		local char = player.Character
		if not char then return end
		local hum = char:WaitForChild("Humanoid", 5)
		local root = char:WaitForChild("HumanoidRootPart", 5)
		if not hum or not root then
			warn("[Match] spawn failed, the character did not finish loading: " .. player.Name) -- they would have no guns (item 34)
			return
		end
		local pos = inMatch and pickSpawn(player) or lobbySpawns[math.random(#lobbySpawns)]
		char:PivotTo(CFrame.new(pos) * CFrame.Angles(0, inMatch and math.rad(math.random(0, 359)) or 0, 0))
		hum.WalkSpeed = 16
		hum.UseJumpPower = true
		hum.JumpPower = 50
		playing[player] = char
		hum.Died:Connect(function() onDied(player, char) end)
		-- item 33: keep the joints on death so the body can go limp; living bodies don't collide with dead ones
		if Config.Death.Ragdoll then hum.BreakJointsOnDeath = false end
		for _, d in char:GetDescendants() do if d:IsA("BasePart") then d.CollisionGroup = "Characters" end end
		-- no Roblox health bar over hurt players' heads (item 30); the name above the head stays
		if not Config.ShowOverheadHealth then hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff end
		setAfkTag(player)
		setRankTag(player)
		AbilityService.Spawned(player, inMatch)
		if inMatch then
			local ff = Instance.new("ForceField")
			ff.Visible = false; ff.Parent = char
			Debris:AddItem(ff, Config.SpawnProtection)
			RankedService.Join(player) -- late joiners and players back from AFK count from now
			local ok, err = pcall(WeaponService.Equip, player)
			if not ok then warn("[Match] equip failed: " .. tostring(err)) end
		end
	end

	ModeService.Spawner = spawnPlayer -- Zombie Horde brings players who were down back in at each wave
	WeaponService.IsTarget = ModeService.IsTarget
	WeaponService.GetTargets = ModeService.GetTargets
	-- Zombie Horde: a zombie was killed
	-- per-match numbers for the end-of-match awards (item 31)
	WeaponService.OnShot = AwardService.Shot
	WeaponService.OnDamage = AwardService.Damage
	WeaponService.OnTargetKill = function(killer, _model, head)
		if state ~= "Match" then return end
		AwardService.Kill(killer, false, head)
		local ls = killer:FindFirstChild("leaderstats")
		if ls then ls.Kills.Value += 1 end
		local m = ModeService.Get(RS:GetAttribute("ModeId") or "")
		local coins = m and m.Horde and m.Horde.ZombieCoins or 0
		local p = DataService.Get(killer)
		if p and coins > 0 then
			local vip = p._Passes and p._Passes.VIP
			p.Coins += coins * (vip and 2 or 1)
			ShopService.Push(killer)
		end
		Remotes.KillFeed:FireAllClients(killer.Name, "Zombie", "", head)
	end

	WeaponService.OnKill = function(killer, victim, weaponId, head)
		if state ~= "Match" then return end
		AwardService.Kill(killer, weaponId == "Grenade", head)
		local ls = killer:FindFirstChild("leaderstats")
		if ls then ls.Kills.Value += 1 end
		local p = DataService.Get(killer)
		if p then
			local vip = p._Passes and p._Passes.VIP
			p.Coins += (Config.KillCoins + (head and Config.HeadshotBonus or 0)) * (vip and 2 or 1)
			p.XP += math.floor(Config.KillXP * (vip and 1.5 or 1))
			p.Kills += 1
			ShopService.Push(killer)
		end
		local kHum = killer.Character and killer.Character:FindFirstChildOfClass("Humanoid")
		if kHum and kHum.Health > 0 then kHum.Health = math.min(kHum.MaxHealth, kHum.Health + Config.KillHeal) end
		Remotes.KillFeed:FireAllClients(killer.Name, victim.Name, Config.Weapons[weaponId] and Config.Weapons[weaponId].Name or weaponId, head) -- weaponId can be "Grenade"
		if ModeService.OnKill(killer, ls and ls.Kills.Value or 0) then matchOver = true end
	end

	Remotes.Vote.OnServerEvent:Connect(function(player, id)
		if state ~= "Voting" or type(id) ~= "string" or player:GetAttribute("AFK") then return end -- AFK players don't vote (item 21)
		if table.find(options, id) then votes[player] = id
		elseif table.find(modeOptions, id) then modeVotes[player] = id end
	end)

	-- AFK on/off (item 21). The client asks; the server moves the player and keeps them out of matches and the vote.
	local lastAfk = {}
	Remotes.AFK.OnServerEvent:Connect(function(player, on)
		if type(on) ~= "boolean" or not (Config.Afk and Config.Afk.Enabled) then return end
		if (player:GetAttribute("AFK") == true) == on then return end
		local now = os.clock()
		if lastAfk[player] and now - lastAfk[player] < 1 then return end -- at most one change a second
		lastAfk[player] = now
		player:SetAttribute("AFK", on)
		setAfkTag(player)
		if on then
			votes[player] = nil
			modeVotes[player] = nil
			if player:GetAttribute("InMatch") then task.spawn(spawnPlayer, player, false) end
		elseif (state == "Match" or state == "Starting") and not player:GetAttribute("InMatch") then
			ModeService.JoinLate(player) -- team modes: the smaller team; Last Stand: wait for the next match
			task.spawn(spawnPlayer, player, ModeService.CanPlay(player)) -- back: join the match that is running
		end
	end)
	local function activePlayers() -- players who count toward starting a match (not AFK)
		local n = 0
		for _, pl in Players:GetPlayers() do if not pl:GetAttribute("AFK") then n += 1 end end
		return n
	end

	local function runRound()
		-- map vote
		local pool = {}
		for _, m in Config.Maps do table.insert(pool, m.Id) end
		for i = #pool, 2, -1 do local j = math.random(i); pool[i], pool[j] = pool[j], pool[i] end
		options = {table.unpack(pool, 1, math.min(Config.VoteMapCount or 3, #pool))}
		votes = {}
		modeOptions = ModeService.Offer(activePlayers()) -- AFK players don't count toward a mode's player minimum
		modeVotes = {}
		RS:SetAttribute("ModeOptions", HttpService:JSONEncode(modeOptions))
		RS:SetAttribute("ModeVotes", "{}")
		local previews = Instance.new("Folder"); previews.Name = "MapPreviews" -- mini views for the vote cards
		for _, id in options do pcall(MapBuilder.BuildPreview, id, previews) end
		previews.Parent = RS
		RS:SetAttribute("VoteOptions", HttpService:JSONEncode(options))
		RS:SetAttribute("Votes", "{}")
		setState("Voting", Config.VoteTime)
		for _ = 1, Config.VoteTime * 4 do
			task.wait(0.25)
			local tally = {}
			for _, id in votes do tally[id] = (tally[id] or 0) + 1 end
			RS:SetAttribute("Votes", HttpService:JSONEncode(tally))
			local mt = {}
			for _, id in modeVotes do mt[id] = (mt[id] or 0) + 1 end
			RS:SetAttribute("ModeVotes", HttpService:JSONEncode(mt))
		end
		local counts = {}
		for _, id in votes do counts[id] = (counts[id] or 0) + 1 end
		local best, bestN = {}, 0
		for _, id in options do
			local n = counts[id] or 0
			if n > bestN then best, bestN = {id}, n elseif n == bestN then table.insert(best, id) end
		end
		local mapId = best[math.random(#best)]
		local function winner(list, ballots)
			local c, top, topN = {}, {}, 0
			for _, id in ballots do c[id] = (c[id] or 0) + 1 end
			for _, id in list do
				local n = c[id] or 0
				if n > topN then top, topN = {id}, n elseif n == topN then table.insert(top, id) end
			end
			return top[math.random(#top)]
		end
		local modeId = #modeOptions > 0 and winner(modeOptions, modeVotes) or "FFA"
		previews:Destroy()
		local mapCfg
		for _, m in Config.Maps do if m.Id == mapId then mapCfg = m end end

		-- load + spawn
		setState("Loading", 2)
		currentMap, mapSpawns, mapOrigin, deathY = MapBuilder.Build(mapId)
		applyLighting(mapCfg.Lighting)
		applyEffects(mapCfg.PostEffects)
		RS:SetAttribute("MapName", mapCfg.Name)
		matchOver = false
		local roundTime = ModeService.Start(modeId)
		local starters = {}
		for _, pl in Players:GetPlayers() do if not pl:GetAttribute("AFK") then table.insert(starters, pl) end end
		RankedService.Start(modeId, starters) -- does this match count for rating? (Config.Ranked)
		ModeService.MatchReady(mapSpawns, mapOrigin, deathY, mapId)
		for _, pl in Players:GetPlayers() do
			local ls = pl:FindFirstChild("leaderstats")
			if ls then ls.Kills.Value = 0; ls.Deaths.Value = 0 end
			if not pl:GetAttribute("AFK") then task.spawn(spawnPlayer, pl, true) end -- AFK players stay in the lobby
		end
		setState("Starting", Config.PreMatchTime)
		task.wait(Config.PreMatchTime)

		-- match
		AwardService.Start() -- award numbers count from here (item 31)
		setState("Match", roundTime)
		WeaponService.Enabled = true
		local endT = os.clock() + roundTime
		while os.clock() < endT and not matchOver do
			task.wait(0.5)
			if ModeService.Tick() then matchOver = true end
			for _, pl in Players:GetPlayers() do
				local char = pl.Character
				local r = char and char:FindFirstChild("HumanoidRootPart")
				local h = char and char:FindFirstChildOfClass("Humanoid")
				if r and h and pl:GetAttribute("InMatch") and r.Position.Y < deathY then h.Health = 0 end
			end
		end
		WeaponService.Enabled = false

		-- results
		local rows = {}
		for _, pl in Players:GetPlayers() do
			local ls = pl:FindFirstChild("leaderstats")
			-- AFK players who never played this match get no row (and no end-of-match coins)
			if ls and not (pl:GetAttribute("AFK") and ls.Kills.Value + ls.Deaths.Value == 0) then table.insert(rows, {Name = pl.Name, UserId = pl.UserId, Kills = ls.Kills.Value, Deaths = ls.Deaths.Value}) end
		end
		table.sort(rows, function(a, b) return a.Kills > b.Kills end)
		local title, winners = ModeService.Results(rows)
		RankedService.Finish(rows, winners) -- adds RatingDelta to rated rows
		for _, r in rows do
			local pl = Players:GetPlayerByUserId(r.UserId)
			local p = pl and DataService.Get(pl)
			if p then
				local vip = p._Passes and p._Passes.VIP
				local won = winners[r.UserId] == true
				p.Coins += (50 + (won and Config.WinBonus or 0)) * (vip and 2 or 1)
				if won then p.Wins += 1 end
				ShopService.Push(pl)
			end
		end
		-- end-of-match awards (item 31), for players on the results screen; optional coins per award
		local onScreen = {}
		for _, r in rows do onScreen[r.UserId] = true end
		local awards = AwardService.Results(onScreen)
		local awardCoins = Config.Awards and Config.Awards.Coins or 0
		if awardCoins > 0 then
			for _, a in awards do
				for _, w in a.Winners do
					local pl = Players:GetPlayerByUserId(w.UserId)
					local p = pl and DataService.Get(pl)
					if p then
						p.Coins += awardCoins * ((p._Passes and p._Passes.VIP) and 2 or 1)
						ShopService.Push(pl)
					end
				end
			end
		end
		setState("Results", Config.ResultsTime)
		Remotes.Results:FireAllClients(rows, title, awards)
		task.wait(Config.ResultsTime)

		-- back to lobby
		for _, pl in Players:GetPlayers() do WeaponService.Clear(pl) end
		corpses:ClearAllChildren() -- bodies left from the match (item 33)
		ModeService.Stop()
		RankedService.Stop()
		if currentMap then currentMap:Destroy() end
		currentMap, mapSpawns, mapOrigin = nil, nil, nil
		applyLighting(Config.LobbyLighting)
		applyEffects(nil)
		for _, pl in Players:GetPlayers() do
			task.spawn(spawnPlayer, pl, false)
			task.spawn(DataService.Save, pl)
		end
	end

	-- players
	local function onPlayerAdded(player)
		player.DevEnableMouseLock = false -- no Shift Lock (Shift is sprint); also set in default.project.json (item 17)
		local prof = DataService.Load(player)
		player:SetAttribute("Rating", prof.Rating)
		ShopService.LoadPasses(player)
		task.spawn(AbilityService.LoadPolicy, player) -- may the lucky spin be offered? (PolicyService)
		local ls = Instance.new("Folder")
		ls.Name = "leaderstats"; ls.Parent = player
		for _, n in {"Kills", "Deaths"} do
			local v = Instance.new("IntValue"); v.Name = n; v.Parent = ls
		end
		if state == "Match" or state == "Starting" then ModeService.JoinLate(player) end
		spawnPlayer(player, (state == "Match" or state == "Starting") and mapSpawns ~= nil and ModeService.CanPlay(player))
	end
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, pl in Players:GetPlayers() do task.spawn(onPlayerAdded, pl) end
	Players.PlayerRemoving:Connect(function(pl) votes[pl] = nil; modeVotes[pl] = nil; lastAfk[pl] = nil; dying[pl] = nil; playing[pl] = nil end)

	task.spawn(function()
		while true do
			setState("Waiting")
			while activePlayers() < Config.MinPlayers do task.wait(1) end
			setState("Intermission", Config.IntermissionTime)
			local t = Config.IntermissionTime
			while t > 0 do
				task.wait(1)
				if activePlayers() < Config.MinPlayers then break end
				t -= 1
			end
			if t <= 0 then runRound() end
		end
	end)
end

return MatchService
