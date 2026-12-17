-- Game modes (fix-list item 22): which mode is running, teams and team scores. Rules live in Config.Modes.
-- MatchService asks this module at a few points in a match; free for all behaves exactly as before.
local Players = game:GetService("Players")
local Teams = game:GetService("Teams")
local RS = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local Config = require(RS.Shared.Config)
local ZombieService = require(script.Parent.ZombieService) -- Zombie Horde

local ModeService = {}
local mode = nil      -- Config.Modes entry of the running match (nil between matches)
local scores = {}     -- team name -> kills
local scoreLimit = Config.ScoreLimit
local lastTick = os.clock() -- for Keep Away hold time

local teamObjs = {}
for _, name in Config.TeamNames do
	local t = Teams:FindFirstChild(name) or Instance.new("Team")
	t.Name = name
	t.TeamColor = BrickColor.new(Config.TeamColors[name])
	t.AutoAssignable = false
	t.Parent = Teams
	teamObjs[name] = t
end

function ModeService.Get(id)
	for _, m in Config.Modes do if m.Id == id then return m end end
	return nil
end

-- the modes offered in a vote: only those with enough players. ModeVoteCount 0 = all of them in Config order,
-- otherwise a random pick of that many
function ModeService.Offer(playerCount)
	local pool = {}
	for _, m in Config.Modes do
		if playerCount >= (m.MinPlayers or 1) then table.insert(pool, m.Id) end
	end
	if (Config.ModeVoteCount or 0) <= 0 or Config.ModeVoteCount >= #pool then return pool end
	for i = #pool, 2, -1 do local j = math.random(i); pool[i], pool[j] = pool[j], pool[i] end
	return {table.unpack(pool, 1, math.min(Config.ModeVoteCount, #pool))}
end

local function publish()
	RS:SetAttribute("TeamScores", HttpService:JSONEncode(scores))
end

local function teamCounts()
	local n = {}
	for _, name in Config.TeamNames do n[name] = 0 end
	for _, pl in Players:GetPlayers() do
		local t = pl:GetAttribute("Team")
		if t and n[t] then n[t] += 1 end
	end
	return n
end

local function setTeam(pl, name)
	pl:SetAttribute("Team", name)
	pl.Neutral = name == nil
	pl.Team = name and teamObjs[name] or nil
end

-- start a match in mode `id`; returns the round time
function ModeService.Start(id)
	mode = ModeService.Get(id) or Config.Modes[1]
	scores = {}
	local list = {}
	for _, pl in Players:GetPlayers() do -- AFK players sit the match out (item 21): no team, no lives
		if pl:GetAttribute("AFK") then setTeam(pl, nil); pl:SetAttribute("Lives", nil) else table.insert(list, pl) end
	end
	if mode.Teams then
		for i = #list, 2, -1 do local j = math.random(i); list[i], list[j] = list[j], list[i] end
		for i, pl in list do setTeam(pl, Config.TeamNames[(i - 1) % #Config.TeamNames + 1]) end
		for _, name in Config.TeamNames do scores[name] = 0 end
		local perTeam = math.max(1, math.ceil(#list / #Config.TeamNames))
		local byTeam = mode.ScoreLimitByTeamSize
		scoreLimit = byTeam and byTeam[math.min(perTeam, #byTeam)] or mode.ScoreLimit or Config.ScoreLimit
	else
		for _, pl in list do setTeam(pl, nil) end
		scoreLimit = mode.ScoreLimit or Config.ScoreLimit
	end
	for _, pl in list do pl:SetAttribute("Lives", mode.Lives) end -- nil unless the mode has lives (Last Stand)
	for _, pl in list do pl:SetAttribute("HoldTime", mode.Carry and mode.Carry.HoldToWin and 0 or nil) end -- Keep Away
	lastTick = os.clock()
	RS:SetAttribute("ModeId", mode.Id)
	RS:SetAttribute("ModeName", mode.Name)
	RS:SetAttribute("ScoreLimit", scoreLimit)
	publish()
	return mode.RoundTime or Config.RoundTime
end

function ModeService.Stop()
	ZombieService.Stop()
	mode = nil
	scores = {}
	for _, pl in Players:GetPlayers() do setTeam(pl, nil); pl:SetAttribute("Lives", nil); pl:SetAttribute("HoldTime", nil); pl:SetAttribute("Down", nil) end
	RS:SetAttribute("ModeId", nil)
	RS:SetAttribute("PlayersLeft", nil)
	ModeService.ClearCarry()
	ModeService.ClearPoint()
	ModeService.ClearFlags()
	RS:SetAttribute("TeamScores", nil)
end

-- someone joins mid-match: put them on the smaller team
function ModeService.JoinLate(pl)
	if mode and mode.Lives then pl:SetAttribute("Lives", 0) end -- Last Stand: late joiners wait for the next match
	if not (mode and mode.Teams) or pl:GetAttribute("Team") then return end
	local n, best = teamCounts(), nil
	for _, name in Config.TeamNames do if not best or n[name] < n[best] then best = name end end
	setTeam(pl, best)
end

function ModeService.SameTeam(a, b)
	if not (mode and mode.Teams) or a == b then return false end
	local ta = a:GetAttribute("Team")
	return ta ~= nil and ta == b:GetAttribute("Team")
end

-- may `attacker` hurt `victim`? (self-damage from grenades stays as it was)
function ModeService.CanDamage(attacker, victim)
	if mode and mode.NoPvP then return false end -- Zombie Horde: players never hurt each other
	return Config.FriendlyFire or not ModeService.SameTeam(attacker, victim)
end

-- does spare ammo never run out in this mode? (Config.Modes UnlimitedAmmo, item 36)
function ModeService.UnlimitedAmmo()
	return mode ~= nil and mode.UnlimitedAmmo == true
end

-- a kill was credited; returns true when the match is won
function ModeService.OnKill(killer, personalKills)
	if mode and mode.Teams then
		local t = killer:GetAttribute("Team")
		if not t or scores[t] == nil then return false end
		if mode.Point or mode.Flags then return false end -- objective team modes: kills do not score
		scores[t] += 1
		publish()
		return scores[t] >= scoreLimit
	end
	if mode and mode.Lives then return false end -- Last Stand ends on lives, not kills
	if mode and mode.Carry and mode.Carry.HoldToWin then return false end -- Keep Away ends on hold time
	return personalKills >= scoreLimit
end

-- results: the title line, and which players count as winners (WinBonus, Wins)
-- rows are sorted by kills already; each row gets its Team
function ModeService.Results(rows)
	if mode and mode.Horde then -- everyone wins together, or loses together
		local won = ZombieService.Won
		local winners = {}
		if won then for _, r in rows do winners[r.UserId] = true end end
		return won and ("YOU SURVIVED ALL " .. mode.Horde.Waves .. " WAVES!") or ("THE HORDE WON ON WAVE " .. ZombieService.Wave()), winners
	end
	if mode and mode.Teams then
		local best, bestN, tie = nil, -1, false
		for _, name in Config.TeamNames do
			local n = math.floor(scores[name] or 0)
			if n > bestN then best, bestN, tie = name, n, false elseif n == bestN then tie = true end
		end
		local parts = {}
		for _, name in Config.TeamNames do table.insert(parts, name .. " " .. math.floor(scores[name] or 0)) end
		local winners = {}
		for _, r in rows do
			local pl = Players:GetPlayerByUserId(r.UserId)
			r.Team = pl and pl:GetAttribute("Team")
			if not tie and r.Team == best then winners[r.UserId] = true end
		end
		local title = tie and ("DRAW  " .. table.concat(parts, " - ")) or (string.upper(best) .. " TEAM WINS  " .. table.concat(parts, " - "))
		return title, winners
	end
	if mode and mode.Carry and mode.Carry.HoldToWin then -- Keep Away: longest hold wins
		for _, r in rows do
			local pl = Players:GetPlayerByUserId(r.UserId)
			r.Hold = math.floor(pl and pl:GetAttribute("HoldTime") or 0)
		end
		table.sort(rows, function(a, b) if a.Hold ~= b.Hold then return a.Hold > b.Hold end return a.Kills > b.Kills end)
		local winners = {}
		if rows[1] and rows[1].Hold > 0 then winners[rows[1].UserId] = true end
		return rows[1] and ("KEPT IT LONGEST: " .. rows[1].Name .. " (" .. rows[1].Hold .. " s)") or "MATCH OVER", winners
	end
	if mode and mode.Lives then -- most lives left first, then kills; the order is also the results list
		for _, r in rows do
			local pl = Players:GetPlayerByUserId(r.UserId)
			r.Lives = pl and pl:GetAttribute("Lives") or 0
		end
		table.sort(rows, function(a, b) if a.Lives ~= b.Lives then return a.Lives > b.Lives end return a.Kills > b.Kills end)
		local winners = {}
		if rows[1] and rows[1].Lives > 0 then winners[rows[1].UserId] = true end
		return rows[1] and ("LAST ONE STANDING: " .. rows[1].Name) or "MATCH OVER", winners
	end
	local winners = {}
	if rows[1] and rows[1].Kills > 0 then winners[rows[1].UserId] = true end
	return rows[1] and ("WINNER: " .. rows[1].Name) or "MATCH OVER", winners
end

-- Lives (Last Stand) -----------------------------------------------------------
local function alive()
	local list = {}
	for _, pl in Players:GetPlayers() do
		if (pl:GetAttribute("Lives") or 0) > 0 and not pl:GetAttribute("AFK") then table.insert(list, pl) end -- going AFK counts as out
	end
	return list
end

-- may this player (re)spawn in the match? Spends a life when the mode has lives.
function ModeService.OnDeath(pl)
	if mode and mode.Horde then -- down until the next wave starts (back at once if no wave is running yet)
		if ZombieService.Wave() == 0 then return true end
		pl:SetAttribute("Down", true)
		return false
	end
	if not (mode and mode.Lives) then return true end
	local left = math.max(0, (pl:GetAttribute("Lives") or 0) - 1)
	pl:SetAttribute("Lives", left)
	return left > 0
end

function ModeService.CanPlay(pl)
	if mode and mode.Horde then return not pl:GetAttribute("Down") end
	return not (mode and mode.Lives) or (pl:GetAttribute("Lives") or 0) > 0
end

-- checked every half second by the match loop; true ends the match
function ModeService.Tick()
	if mode and mode.Horde then
		if ZombieService.Won then return true end
		if ZombieService.Wave() == 0 then return false end
		for _, pl in Players:GetPlayers() do -- lost when nobody is left standing
			local h = pl.Character and pl.Character:FindFirstChildOfClass("Humanoid")
			if pl:GetAttribute("InMatch") and h and h.Health > 0 then return false end
		end
		for _, pl in Players:GetPlayers() do if pl:GetAttribute("InMatch") and not pl:GetAttribute("Down") then return false end end -- a respawn in progress (players who are down stay in the match spectating, item 33)
		return true
	end
	if ModeService.CarryTick() then return true end
	if ModeService.FlagTick() then return true end
	if ModeService.PointTick() then return true end
	if not (mode and mode.Lives) then return false end
	local n = #alive()
	RS:SetAttribute("PlayersLeft", n)
	return n <= 1
end

-- Carried objects: Golden Shot's gun and Keep Away's flag (Config.Modes[].Carry) -------------------
-- One pickup. Touch it to swap your loadout for its gun (no switching); it drops where the holder dies.
local Remotes, WeaponService
local pickup, holder, holderMark
local centre, killY = nil, -1e9

function ModeService.Init(remotes, weaponService)
	Remotes, WeaponService = remotes, weaponService
end

local function setHolder(pl)
	if holderMark then holderMark:Destroy(); holderMark = nil end
	if holder and holder.Parent then holder:SetAttribute("Carrying", nil); holder:SetAttribute("SpeedMul", nil) end
	holder = pl
	RS:SetAttribute("CarryHolder", pl and pl.Name or nil)
	if not pl then return end
	local cfg = mode.Carry
	pl:SetAttribute("Carrying", true)
	pl:SetAttribute("SpeedMul", cfg.SpeedMul) -- Keep Away: carrier is slower (Movement reads this)
	-- mark the holder so everyone can see them: gold outline through walls and a label overhead
	local char = pl.Character
	local mark = Instance.new("Folder")
	mark.Name = "CarryMark"
	local hl = Instance.new("Highlight")
	hl.FillColor = cfg.Color; hl.OutlineColor = cfg.Color:Lerp(Color3.new(1, 1, 1), 0.5)
	hl.FillTransparency = 0.6; hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	hl.Adornee = char; hl.Parent = mark
	local head = char and char:FindFirstChild("Head")
	if head then
		local bb = Instance.new("BillboardGui")
		bb.Size = UDim2.fromOffset(160, 30); bb.StudsOffset = Vector3.new(0, 3, 0); bb.AlwaysOnTop = true
		bb.Adornee = head; bb.Parent = mark
		local t = Instance.new("TextLabel")
		t.Size = UDim2.fromScale(1, 1); t.BackgroundTransparency = 1; t.Text = cfg.Label
		t.Font = Enum.Font.GothamBlack; t.TextScaled = true; t.TextColor3 = cfg.Color
		t.TextStrokeTransparency = 0.3; t.Parent = bb
	end
	mark.Parent = char
	holderMark = mark
end

local function placePickup(pos, delay)
	if pickup then pickup:Destroy() end
	local g = mode and mode.Carry
	if not g then return end
	local p = Instance.new("Part")
	p.Name = "CarryPickup"
	p.Size = Vector3.new(2.5, 1.2, 4); p.Anchored = true; p.CanCollide = false
	p.Material = Enum.Material.Neon; p.Color = g.Color
	p.CFrame = CFrame.new(pos + Vector3.new(0, 1.5, 0))
	if g.HoldToWin then -- Keep Away: a pole with a cloth instead of a gun-sized block
		p.Size = Vector3.new(0.5, 7, 0.5)
		p.Material = Enum.Material.Metal; p.Color = Color3.fromRGB(200, 200, 205)
		p.CFrame = CFrame.new(pos + Vector3.new(0, 3.5, 0))
		local cloth = Instance.new("Part")
		cloth.Size = Vector3.new(0.2, 2.2, 3.2); cloth.Anchored = true; cloth.CanCollide = false; cloth.CanTouch = false
		cloth.Material = Enum.Material.Neon; cloth.Color = g.Color
		cloth.CFrame = p.CFrame * CFrame.new(0, 2.3, 1.7); cloth.Parent = p
	end
	local light = Instance.new("PointLight")
	light.Color = g.Color; light.Brightness = 1.5; light.Range = 14; light.Parent = p
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(150, 28); bb.StudsOffset = Vector3.new(0, 2.5, 0); bb.AlwaysOnTop = true; bb.Parent = p
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1); t.BackgroundTransparency = 1; t.Text = g.Label
	t.Font = Enum.Font.GothamBlack; t.TextScaled = true; t.TextColor3 = g.Color; t.TextStrokeTransparency = 0.3; t.Parent = bb
	local readyAt = os.clock() + (delay or 0)
	p.Touched:Connect(function(hit)
		if pickup ~= p or holder or os.clock() < readyAt then return end
		local char = hit:FindFirstAncestorOfClass("Model")
		local pl = char and Players:GetPlayerFromCharacter(char)
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not pl or not hum or hum.Health <= 0 or not pl:GetAttribute("InMatch") then return end
		if not WeaponService.GiveSpecial(pl, g.Weapon, g.Skin, g.Damage) then return end
		pickup = nil
		p:Destroy()
		setHolder(pl)
		Remotes.Notify:FireAllClients(pl.Name .. " has the " .. g.Label:lower() .. "!", false)
	end)
	p.Parent = workspace:FindFirstChild("ActiveMap") or workspace
	pickup = p
	RS:SetAttribute("CarryHolder", nil)
end

-- called by MatchService once the map is built
function ModeService.MatchReady(spawns, mapOrigin, deathY, mapId)
	if mode and mode.Horde then
		ZombieService.Start(mode.Horde, spawns, function()
			-- a new wave: everyone who was down comes back
			for _, pl in Players:GetPlayers() do
				if pl:GetAttribute("Down") then
					pl:SetAttribute("Down", nil)
					if ModeService.Spawner then task.spawn(ModeService.Spawner, pl, true) end
				end
			end
		end)
		return
	end
	if mode and mode.Flags then ModeService.PlaceFlags(spawns, mapOrigin, deathY, mapId) return end
	if not (mode and (mode.Carry or mode.Point)) then return end
	-- objective spot: the map's own one if it has one (Config.ObjectiveSpots), else the spawn point nearest the
	-- map's middle, which is always somewhere a player can reach
	local spot = Config.ObjectiveSpots and Config.ObjectiveSpots[mapId]
	local best = spot and (mapOrigin + spot)
	if not best then
		for _, s in spawns do
			if not best or (s - mapOrigin).Magnitude < (best - mapOrigin).Magnitude then best = s end
		end
	end
	centre, killY = best - Vector3.new(0, 3, 0), deathY
	if mode.Point then ModeService.PlacePoint(centre) return end
	local delay = mode.Carry.PickupDelay
	task.delay(delay, function()
		if mode and mode.Carry and not pickup and not holder then placePickup(centre, 0) end
	end)
end

-- the holder died or left: the gun drops where they were (back to the middle if they fell off the map)
local function drop(pos)
	setHolder(nil)
	if not pos or pos.Y < killY + 5 then pos = centre end
	placePickup(pos, mode.Carry.DropDelay)
end

function ModeService.HolderDied(pl, char)
	if not (mode and mode.Carry) or pl ~= holder then return end
	local root = char and char:FindFirstChild("HumanoidRootPart")
	drop(root and (root.Position - Vector3.new(0, 2.5, 0)))
	Remotes.Notify:FireAllClients("The " .. mode.Carry.Label:lower() .. " dropped!", true)
end

-- every half second from the match loop: drop a gun whose holder left, and count Keep Away hold time.
-- Returns true when someone has held the flag long enough to win.
function ModeService.CarryTick()
	local now = os.clock()
	local dt = math.min(now - lastTick, 1)
	lastTick = now
	if not (mode and mode.Carry) or not holder then return false end
	if not holder.Parent or not holder:GetAttribute("InMatch") then drop(nil) return false end
	local need = mode.Carry.HoldToWin
	if not need then return false end
	local t = (holder:GetAttribute("HoldTime") or 0) + dt
	holder:SetAttribute("HoldTime", t)
	return t >= need
end

function ModeService.ClearCarry()
	setHolder(nil)
	if pickup then pickup:Destroy(); pickup = nil end
end

-- Capture Point -------------------------------------------------------------------
-- One circle. While only one team has living players inside it, that team scores (Config.Modes CP .Point).
local point, pointTick = nil, os.clock()

function ModeService.PlacePoint(pos)
	ModeService.ClearPoint()
	local cfg = mode.Point
	local zone = Instance.new("Part")
	zone.Name = "CapturePoint"
	zone.Shape = Enum.PartType.Cylinder
	zone.Size = Vector3.new(0.3, cfg.Radius * 2, cfg.Radius * 2)
	zone.CFrame = CFrame.new(pos + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, 0, math.rad(90))
	zone.Anchored = true; zone.CanCollide = false; zone.CanTouch = false; zone.CanQuery = false
	zone.Material = Enum.Material.Neon; zone.Transparency = 0.55
	zone.Color = cfg.NeutralColor
	local light = Instance.new("PointLight")
	light.Range = cfg.Radius * 1.5; light.Brightness = 1; light.Color = zone.Color; light.Parent = zone
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(170, 30); bb.StudsOffset = Vector3.new(0, 8, 0); bb.AlwaysOnTop = true; bb.Parent = zone
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1); t.BackgroundTransparency = 1; t.Text = "CAPTURE POINT"
	t.Font = Enum.Font.GothamBlack; t.TextScaled = true; t.TextColor3 = Color3.new(1, 1, 1); t.TextStrokeTransparency = 0.3
	t.Parent = bb
	zone.Parent = workspace:FindFirstChild("ActiveMap") or workspace
	point = zone
	pointTick = os.clock()
	RS:SetAttribute("PointState", "empty")
end

function ModeService.ClearPoint()
	if point then point:Destroy(); point = nil end
	RS:SetAttribute("PointState", nil)
end

-- every half second from the match loop; true when a team reaches the target
function ModeService.PointTick()
	local now = os.clock()
	local dt = math.min(now - pointTick, 1)
	pointTick = now
	if not (mode and mode.Point and point) then return false end
	local cfg = mode.Point
	local c = point.Position
	local inside = {}
	for _, pl in Players:GetPlayers() do
		local char = pl.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local t = pl:GetAttribute("Team")
		if root and hum and hum.Health > 0 and t and pl:GetAttribute("InMatch") then
			local d = root.Position - c
			if Vector3.new(d.X, 0, d.Z).Magnitude <= cfg.Radius and math.abs(d.Y) <= cfg.Height then inside[t] = true end
		end
	end
	local holderTeam, n = nil, 0
	for t in inside do holderTeam = t; n += 1 end
	local state = n == 0 and "empty" or n > 1 and "contested" or holderTeam
	RS:SetAttribute("PointState", state)
	local col = n == 1 and Config.TeamColors[holderTeam] or n > 1 and cfg.ContestedColor or cfg.NeutralColor
	point.Color = col
	point.PointLight.Color = col
	if n ~= 1 or scores[holderTeam] == nil then return false end
	scores[holderTeam] += cfg.PointsPerSecond * dt
	-- show whole points only
	local shown = {}
	for k, v in scores do shown[k] = math.floor(v) end
	RS:SetAttribute("TeamScores", HttpService:JSONEncode(shown))
	return scores[holderTeam] >= scoreLimit
end

-- Capture the Flag ----------------------------------------------------------------
-- Each team has a flag at its base. Take the enemy flag to your own base while yours is at home to score.
-- A dropped flag goes home when a teammate touches it, or by itself after a while (Config.Modes CTF .Flags).
local flags = {}      -- team name -> {Home, Model, Carrier, DroppedAt, Mark}
local bases = {}      -- team name -> base position
local flagKillY = -1e9

local function makeFlag(team)
	local cfg = mode.Flags
	local col = Config.TeamColors[team]
	local model = Instance.new("Model")
	model.Name = team .. "Flag"
	local pole = Instance.new("Part")
	pole.Name = "Pole"
	pole.Size = Vector3.new(0.4, 7, 0.4); pole.Material = Enum.Material.Metal; pole.Color = Color3.fromRGB(200, 200, 205)
	local cloth = Instance.new("Part")
	cloth.Name = "Cloth"
	cloth.Size = Vector3.new(0.2, 2.2, 3.2); cloth.Material = Enum.Material.Neon; cloth.Color = col
	cloth.CFrame = pole.CFrame * CFrame.new(0, 2.3, 1.7)
	for _, p in {pole, cloth} do
		p.Anchored = true; p.CanCollide = false; p.CanTouch = false; p.CanQuery = false; p.Massless = true
		p.Parent = model
	end
	local w = Instance.new("WeldConstraint"); w.Part0 = pole; w.Part1 = cloth; w.Parent = pole
	local light = Instance.new("PointLight"); light.Color = col; light.Range = 14; light.Brightness = 1.2; light.Parent = cloth
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(150, 28); bb.StudsOffset = Vector3.new(0, 5, 0); bb.AlwaysOnTop = true
	bb.MaxDistance = cfg.LabelDistance; bb.Parent = pole
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1); t.BackgroundTransparency = 1; t.Text = string.upper(team) .. " FLAG"
	t.Font = Enum.Font.GothamBlack; t.TextScaled = true; t.TextColor3 = col; t.TextStrokeTransparency = 0.3; t.Parent = bb
	model.PrimaryPart = pole
	model.Parent = workspace:FindFirstChild("ActiveMap") or workspace
	return model
end

local function setFlagAt(team, pos)
	local f = flags[team]
	local pole = f.Model.PrimaryPart
	for _, c in pole:GetChildren() do if c.Name == "CarryWeld" then c:Destroy() end end
	for _, p in f.Model:GetChildren() do if p:IsA("BasePart") then p.Anchored = true end end
	f.Model:PivotTo(CFrame.new(pos + Vector3.new(0, 3.5, 0)))
end

local function publishFlags()
	local st = {}
	for team, f in flags do
		st[team] = f.Carrier and ("taken by " .. f.Carrier.Name) or f.DroppedAt and "dropped" or "home"
	end
	RS:SetAttribute("FlagState", HttpService:JSONEncode(st))
end

local function clearMark(f)
	if f.Mark then f.Mark:Destroy(); f.Mark = nil end
end

local function returnHome(team, why)
	local f = flags[team]
	clearMark(f)
	f.Carrier, f.DroppedAt = nil, nil
	setFlagAt(team, f.Home)
	publishFlags()
	if why then Remotes.Notify:FireAllClients(why, true) end
end

local function pickUp(team, pl)
	local f = flags[team]
	f.Carrier, f.DroppedAt = pl, nil
	local root = pl.Character.HumanoidRootPart
	-- carry it on the back
	for _, p in f.Model:GetChildren() do if p:IsA("BasePart") then p.Anchored = false end end
	f.Model:PivotTo(root.CFrame * CFrame.new(0, 1.5, 1.2))
	local w = Instance.new("WeldConstraint"); w.Name = "CarryWeld"; w.Part0 = f.Model.PrimaryPart; w.Part1 = root; w.Parent = f.Model.PrimaryPart
	local hl = Instance.new("Highlight")
	hl.FillColor = Config.TeamColors[team]; hl.FillTransparency = 0.7; hl.OutlineColor = Config.TeamColors[team]
	hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop; hl.Adornee = pl.Character; hl.Parent = pl.Character
	f.Mark = hl
	publishFlags()
	Remotes.Notify:FireAllClients(pl.Name .. " took the " .. team .. " flag!", false)
end

-- the carrier died or left: the flag lies where they were (or goes home if that was off the map)
local function dropFlag(team, pos)
	local f = flags[team]
	clearMark(f)
	f.Carrier = nil
	if not pos or pos.Y < flagKillY + 5 then returnHome(team, "The " .. team .. " flag went home.") return end
	f.DroppedAt = os.clock()
	setFlagAt(team, pos - Vector3.new(0, 3, 0))
	publishFlags()
	Remotes.Notify:FireAllClients("The " .. team .. " flag was dropped!", true)
end

function ModeService.PlaceFlags(spawns, mapOrigin, deathY, mapId)
	ModeService.ClearFlags()
	flagKillY = deathY
	ModeService._spawns = spawns
	-- bases: the map's own (Config.FlagBases[mapId]) or the two spawn points farthest apart
	local fixed = Config.FlagBases and Config.FlagBases[mapId]
	local a, b
	if fixed then
		a, b = mapOrigin + fixed[Config.TeamNames[1]], mapOrigin + fixed[Config.TeamNames[2]]
	else
		local far = -1
		for i = 1, #spawns do
			for j = i + 1, #spawns do
				local d = (spawns[i] - spawns[j]).Magnitude
				if d > far then far, a, b = d, spawns[i], spawns[j] end
			end
		end
	end
	bases[Config.TeamNames[1]], bases[Config.TeamNames[2]] = a - Vector3.new(0, 3, 0), b - Vector3.new(0, 3, 0)
	for _, team in Config.TeamNames do
		flags[team] = {Home = bases[team], Model = makeFlag(team)}
		setFlagAt(team, bases[team])
	end
	publishFlags()
end

-- Capture the Flag: spawn in the half of the spawn points nearest your own base
function ModeService.SpawnPool(pl)
	if not (mode and mode.Flags) then return nil end
	local base = bases[pl:GetAttribute("Team") or ""]
	if not base or not ModeService._spawns then return nil end
	local list = table.clone(ModeService._spawns)
	table.sort(list, function(x, y) return (x - base).Magnitude < (y - base).Magnitude end)
	return {table.unpack(list, 1, math.max(1, math.ceil(#list * mode.Flags.OwnSideShare)))}
end

-- every half second from the match loop; true when a team reaches the capture target
function ModeService.FlagTick()
	if not (mode and mode.Flags) or not next(flags) then return false end
	local cfg = mode.Flags
	for team, f in flags do
		if f.Carrier and (not f.Carrier.Parent or not f.Carrier:GetAttribute("InMatch")) then dropFlag(team, nil) end
		if f.DroppedAt and os.clock() - f.DroppedAt >= cfg.ReturnTime then returnHome(team, "The " .. team .. " flag went home.") end
	end
	for _, pl in Players:GetPlayers() do
		local char = pl.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local mine = pl:GetAttribute("Team")
		if root and hum and hum.Health > 0 and mine and pl:GetAttribute("InMatch") then
			for team, f in flags do
				local near = not f.Carrier and (f.Model.PrimaryPart.Position - Vector3.new(0, 3.5, 0) - root.Position).Magnitude <= cfg.TouchRadius
				if near and team ~= mine then
					local carrying = false
					for _, g in flags do if g.Carrier == pl then carrying = true end end
					if not carrying then pickUp(team, pl) end
				elseif near and team == mine and f.DroppedAt then
					returnHome(team, pl.Name .. " returned the " .. team .. " flag!")
				end
			end
			-- capture: carrying the enemy flag, at your own base, with your own flag at home
			for team, f in flags do
				local own = flags[mine]
				if f.Carrier == pl and own and not own.Carrier and not own.DroppedAt
					and (root.Position - own.Home).Magnitude <= cfg.TouchRadius + 3 then
					scores[mine] += 1
					publish()
					returnHome(team, pl.Name .. " captured the " .. team .. " flag for " .. mine .. "!")
					if scores[mine] >= scoreLimit then return true end
				end
			end
		end
	end
	return false
end

function ModeService.FlagCarrierDied(pl, char)
	for team, f in flags do
		if f.Carrier == pl then
			local root = char and char:FindFirstChild("HumanoidRootPart")
			dropFlag(team, root and root.Position)
		end
	end
end

function ModeService.ClearFlags()
	for _, f in flags do clearMark(f); if f.Model then f.Model:Destroy() end end
	flags, bases = {}, {}
	RS:SetAttribute("FlagState", nil)
end

ModeService.IsTarget = ZombieService.IsZombie
ModeService.GetTargets = ZombieService.GetTargets

return ModeService
