-- Abilities and ability spins (fix-list item 24). Tuning in Config.Abilities and Config.Spins.
-- The server decides everything: what you own, cooldowns, spin results. The client only shows them
-- (and moves its own character for Dash, like it already does for sprint and slide).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local PolicyService = game:GetService("PolicyService")
local Config = require(RS.Shared.Config)

local AbilityService = {}
local Remotes, DataService, push
local cooldown = {}  -- player -> server time when the ability can be used again
local lastHurt = {}  -- player -> os.clock() of the last damage taken (Second Wind)
local restricted = {} -- player -> true when paid random items are restricted for them (or unknown)

-- may abilities be used right now? (in a match, and not one that counts for rating)
local function allowed(player)
	return player:GetAttribute("InMatch") == true and not RS:GetAttribute("RankedMatch")
end

-- set on every spawn: the "Ability" attribute is what the game reads (WeaponService reads Quick Hands from it)
function AbilityService.Spawned(player, inMatch)
	local p = DataService and DataService.Get(player)
	local id = p and p.Ability or ""
	if not (inMatch and allowed(player) and Config.Abilities[id] and p.Abilities[id]) then id = "" end
	player:SetAttribute("Ability", id)
	player:SetAttribute("AbilityReadyAt", 0)
	cooldown[player] = nil
	lastHurt[player] = os.clock()
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum then
		local last = hum.Health
		hum.HealthChanged:Connect(function(h)
			if h < last then lastHurt[player] = os.clock() end
			last = h
		end)
	end
end

-- Paid random items (Roblox policy): look up once per player; if the lookup fails, treat it as restricted.
function AbilityService.LoadPolicy(player)
	local ok, info = pcall(PolicyService.GetPolicyInfoForPlayerAsync, PolicyService, player)
	restricted[player] = not (ok and info and info.ArePaidRandomItemsRestricted == false)
	if not ok then warn("[Spin] policy lookup failed for " .. player.Name .. ": " .. tostring(info)) end
	local p = DataService.Get(player)
	if p then p._LuckyBlocked = restricted[player]; push(player) end
end
function AbilityService.LuckyBlocked(player) return restricted[player] ~= false end

local function use(player)
	local id = player:GetAttribute("Ability")
	local a = id and Config.Abilities[id]
	if not a or a.Passive or not allowed(player) then return end
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return end
	local now = workspace:GetServerTimeNow()
	if cooldown[player] and now < cooldown[player] then return end
	cooldown[player] = now + a.Cooldown
	player:SetAttribute("AbilityReadyAt", cooldown[player])
	if id == "Dash" or id == "RadarPing" then
		Remotes.Ability:FireClient(player, id) -- the client moves itself / highlights enemies for itself
	elseif id == "Adrenaline" then
		char:SetAttribute("SpeedBoost", a.Bonus)
		task.delay(a.Time, function() if char.Parent then char:SetAttribute("SpeedBoost", nil) end end)
	elseif id == "Overshield" then
		hum.MaxHealth += a.Amount
		hum.Health += a.Amount
		char:SetAttribute("Shield", true)
		task.delay(a.Time, function()
			if not hum.Parent then return end
			hum.MaxHealth -= a.Amount
			hum.Health = math.min(hum.Health, hum.MaxHealth)
			char:SetAttribute("Shield", nil)
		end)
	end
end

-- Spins -------------------------------------------------------------------------
-- returns {Ability, Rarity, Duplicate, Coins}
local function roll(player, odds)
	local p = DataService.Get(player)
	local S = Config.Spins
	local x, rarity = math.random() * 100, S.RarityOrder[#S.RarityOrder]
	for _, r in S.RarityOrder do
		if x < odds[r] then rarity = r break end
		x -= odds[r]
	end
	local pool = {}
	for _, id in Config.AbilityOrder do if Config.Abilities[id].Rarity == rarity then table.insert(pool, id) end end
	local id = pool[math.random(#pool)]
	local out = {Ability = id, Rarity = rarity, Duplicate = p.Abilities[id] == true, Coins = 0}
	if out.Duplicate then
		out.Coins = S.DuplicateCoins[rarity]
		p.Coins += out.Coins
	else
		p.Abilities[id] = true
		if p.Ability == "" then p.Ability = id end -- first ability is equipped for you
	end
	Remotes.SpinResult:FireClient(player, out)
	push(player)
	return out
end

-- free spin: returns ok, message
function AbilityService.FreeSpin(player)
	local p = DataService.Get(player)
	local wait = p.LastFreeSpin + Config.Spins.FreeCooldown - os.time()
	if wait > 0 then return false, string.format("Free spin ready in %dh %02dm", wait // 3600, wait % 3600 // 60) end
	p.LastFreeSpin = os.time()
	roll(player, Config.Spins.FreeOdds)
	return true, ""
end

-- lucky spin, after the purchase went through (ShopService: receipt, or Studio test)
function AbilityService.LuckySpin(player)
	roll(player, Config.Spins.LuckyOdds)
end

function AbilityService.Equip(player, id)
	local p = DataService.Get(player)
	if id ~= "" and not (Config.Abilities[id] and p.Abilities[id]) then return false end
	p.Ability = id
	return true
end

function AbilityService.Init(remotes, dataService, pushFn)
	Remotes, DataService, push = remotes, dataService, pushFn
	Remotes.Ability.OnServerEvent:Connect(use) -- takes no arguments: always uses the equipped ability
	Players.PlayerRemoving:Connect(function(pl) cooldown[pl] = nil; lastHurt[pl] = nil; restricted[pl] = nil end)
	-- Second Wind: heal after a few seconds without damage
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.25 then return end
		local step = acc
		acc = 0
		local a = Config.Abilities.SecondWind
		for _, pl in Players:GetPlayers() do
			if pl:GetAttribute("Ability") == "SecondWind" and allowed(pl) and os.clock() - (lastHurt[pl] or 0) >= a.Delay then
				local hum = pl.Character and pl.Character:FindFirstChildOfClass("Humanoid")
				if hum and hum.Health > 0 and hum.Health < hum.MaxHealth then
					hum.Health = math.min(hum.MaxHealth, hum.Health + a.Rate * step)
				end
			end
		end
	end)
end

return AbilityService
