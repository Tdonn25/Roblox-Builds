-- Game loop: lobby -> map vote -> match (free-for-all) -> results -> lobby.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local HttpService = game:GetService("HttpService")
local Debris = game:GetService("Debris")
local Config = require(RS.Shared.Config)

local MatchService = {}

function MatchService.Init(Remotes, DataService, ShopService, WeaponService, MapBuilder, Lobby)
	local state = "Waiting"
	local currentMap, mapOrigin, mapSpawns, deathY
	local options, votes = {}, {}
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
		for _ = 1, 6 do
			local s = mapSpawns[math.random(#mapSpawns)]
			local minD = 1e9
			for _, other in Players:GetPlayers() do
				local r = other ~= player and other:GetAttribute("InMatch") and other.Character and other.Character:FindFirstChild("HumanoidRootPart")
				if r then minD = math.min(minD, (r.Position - s).Magnitude) end
			end
			if not bestScore or minD > bestScore then best, bestScore = s, minD end
		end
		return best
	end

	local spawnPlayer
	local function onDied(player, char)
		WeaponService.Clear(player)
		if player:GetAttribute("InMatch") and (state == "Match" or state == "Starting") then
			local ls = player:FindFirstChild("leaderstats")
			if ls then ls.Deaths.Value += 1 end
			local p = DataService.Get(player)
			if p then p.Deaths += 1 end
		end
		task.delay(player:GetAttribute("InMatch") and Config.RespawnTime or 3, function()
			if not player.Parent or player.Character ~= char then return end
			local live = state == "Match" or state == "Starting"
			if live and not player:GetAttribute("AFK") then spawnPlayer(player, true)
			elseif live or state == "Waiting" or state == "Intermission" or state == "Voting" then spawnPlayer(player, false) end -- AFK players go back to the lobby (item 21)
		end)
	end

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
		player:SetAttribute("InMatch", inMatch)
		loadCharacter(player)
		local char = player.Character
		if not char then return end
		local hum = char:WaitForChild("Humanoid", 5)
		local root = char:WaitForChild("HumanoidRootPart", 5)
		if not hum or not root then return end
		local pos = inMatch and pickSpawn(player) or lobbySpawns[math.random(#lobbySpawns)]
		char:PivotTo(CFrame.new(pos) * CFrame.Angles(0, inMatch and math.rad(math.random(0, 359)) or 0, 0))
		hum.WalkSpeed = 16
		hum.UseJumpPower = true
		hum.JumpPower = 50
		hum.Died:Connect(function() onDied(player, char) end)
		setAfkTag(player)
		if inMatch then
			local ff = Instance.new("ForceField")
			ff.Visible = false; ff.Parent = char
			Debris:AddItem(ff, Config.SpawnProtection)
			local ok, err = pcall(WeaponService.Equip, player)
			if not ok then warn("[Match] equip failed: " .. tostring(err)) end
		end
	end

	WeaponService.OnKill = function(killer, victim, weaponId, head)
		if state ~= "Match" then return end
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
		if ls and ls.Kills.Value >= Config.ScoreLimit then matchOver = true end
	end

	Remotes.Vote.OnServerEvent:Connect(function(player, id)
		if state == "Voting" and table.find(options, id) and not player:GetAttribute("AFK") then votes[player] = id end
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
			if player:GetAttribute("InMatch") then task.spawn(spawnPlayer, player, false) end
		elseif (state == "Match" or state == "Starting") and not player:GetAttribute("InMatch") then
			task.spawn(spawnPlayer, player, true) -- back: join the match that is running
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
		end
		local counts = {}
		for _, id in votes do counts[id] = (counts[id] or 0) + 1 end
		local best, bestN = {}, 0
		for _, id in options do
			local n = counts[id] or 0
			if n > bestN then best, bestN = {id}, n elseif n == bestN then table.insert(best, id) end
		end
		local mapId = best[math.random(#best)]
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
		for _, pl in Players:GetPlayers() do
			local ls = pl:FindFirstChild("leaderstats")
			if ls then ls.Kills.Value = 0; ls.Deaths.Value = 0 end
			if not pl:GetAttribute("AFK") then task.spawn(spawnPlayer, pl, true) end -- AFK players stay in the lobby
		end
		setState("Starting", Config.PreMatchTime)
		task.wait(Config.PreMatchTime)

		-- match
		setState("Match", Config.RoundTime)
		WeaponService.Enabled = true
		local endT = os.clock() + Config.RoundTime
		while os.clock() < endT and not matchOver do
			task.wait(0.5)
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
		for i, r in rows do
			local pl = Players:GetPlayerByUserId(r.UserId)
			local p = pl and DataService.Get(pl)
			if p then
				local vip = p._Passes and p._Passes.VIP
				p.Coins += (50 + (i == 1 and r.Kills > 0 and Config.WinBonus or 0)) * (vip and 2 or 1)
				if i == 1 and r.Kills > 0 then p.Wins += 1 end
				ShopService.Push(pl)
			end
		end
		setState("Results", Config.ResultsTime)
		Remotes.Results:FireAllClients(rows)
		task.wait(Config.ResultsTime)

		-- back to lobby
		for _, pl in Players:GetPlayers() do WeaponService.Clear(pl) end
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
		DataService.Load(player)
		ShopService.LoadPasses(player)
		local ls = Instance.new("Folder")
		ls.Name = "leaderstats"; ls.Parent = player
		for _, n in {"Kills", "Deaths"} do
			local v = Instance.new("IntValue"); v.Name = n; v.Parent = ls
		end
		spawnPlayer(player, (state == "Match" or state == "Starting") and mapSpawns ~= nil)
	end
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, pl in Players:GetPlayers() do task.spawn(onPlayerAdded, pl) end
	Players.PlayerRemoving:Connect(function(pl) votes[pl] = nil; lastAfk[pl] = nil end)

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
