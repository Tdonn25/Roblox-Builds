-- Game modes (fix-list item 22): which mode is running, teams and team scores. Rules live in Config.Modes.
-- MatchService asks this module at a few points in a match; free for all behaves exactly as before.
local Players = game:GetService("Players")
local Teams = game:GetService("Teams")
local RS = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local Config = require(RS.Shared.Config)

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
	local list = Players:GetPlayers()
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
	mode = nil
	scores = {}
	for _, pl in Players:GetPlayers() do setTeam(pl, nil); pl:SetAttribute("Lives", nil); pl:SetAttribute("HoldTime", nil) end
	RS:SetAttribute("ModeId", nil)
	RS:SetAttribute("PlayersLeft", nil)
	ModeService.ClearCarry()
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
	return Config.FriendlyFire or not ModeService.SameTeam(attacker, victim)
end

-- a kill was credited; returns true when the match is won
function ModeService.OnKill(killer, personalKills)
	if mode and mode.Teams then
		local t = killer:GetAttribute("Team")
		if not t or scores[t] == nil then return false end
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
	if mode and mode.Teams then
		local best, bestN, tie = nil, -1, false
		for _, name in Config.TeamNames do
			local n = scores[name] or 0
			if n > bestN then best, bestN, tie = name, n, false elseif n == bestN then tie = true end
		end
		local parts = {}
		for _, name in Config.TeamNames do table.insert(parts, name .. " " .. (scores[name] or 0)) end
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
		if (pl:GetAttribute("Lives") or 0) > 0 then table.insert(list, pl) end
	end
	return list
end

-- may this player (re)spawn in the match? Spends a life when the mode has lives.
function ModeService.OnDeath(pl)
	if not (mode and mode.Lives) then return true end
	local left = math.max(0, (pl:GetAttribute("Lives") or 0) - 1)
	pl:SetAttribute("Lives", left)
	return left > 0
end

function ModeService.CanPlay(pl)
	return not (mode and mode.Lives) or (pl:GetAttribute("Lives") or 0) > 0
end

-- checked every half second by the match loop; true ends the match
function ModeService.Tick()
	if ModeService.CarryTick() then return true end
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
function ModeService.MatchReady(spawns, mapOrigin, deathY)
	if not (mode and mode.Carry) then return end
	-- the spawn point nearest the map's middle: always somewhere a player can reach
	local best
	for _, s in spawns do
		if not best or (s - mapOrigin).Magnitude < (best - mapOrigin).Magnitude then best = s end
	end
	centre, killY = best - Vector3.new(0, 3, 0), deathY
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

return ModeService
