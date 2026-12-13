-- Player profiles (coins, owned items, loadouts, stats) with DataStore saving.
local DataStoreService = game:GetService("DataStoreService")
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)

local okStore, store = pcall(function() return DataStoreService:GetDataStore("ArenaStrike_v1") end)
if not okStore then
	warn("[Data] DataStore unavailable (publish the place + enable API access to save progress). Running without saving.")
	store = nil
end
local profiles = {}
local DataService = {}

local function deepCopy(t)
	if type(t) ~= "table" then return t end
	local c = {}
	for k, v in t do c[k] = deepCopy(v) end
	return c
end

local function template()
	local lo = {}
	for i = 1, 5 do lo[i] = {Primary = "AR", Secondary = "Pistol"} end
	return {
		Coins = Config.StartCoins, XP = 0, Kills = 0, Deaths = 0, Wins = 0, Selected = 1,
		OwnedWeapons = {AR = true, Pistol = true}, OwnedSkins = {Default = true}, OwnedAttach = {},
		Loadouts = lo, Attach = {}, Skins = {}, Receipts = {},
		-- added 2026-12-13 (items 23 and 24, owner OK): new fields only, old saves get these defaults on load
		Rating = Config.Ranked.StartRating, RankedGames = 0, PeakRating = Config.Ranked.StartRating,
		Abilities = {}, Ability = "", LastFreeSpin = 0,
	}
end

function DataService.Load(player)
	local data
	local ok, res = false, "no datastore"
	if store then ok, res = pcall(function() return store:GetAsync("P_" .. player.UserId) end) end
	if ok then data = res else warn("[Data] load failed for " .. player.Name .. ": " .. tostring(res)) end
	data = data or template()
	for k, v in template() do
		if data[k] == nil then data[k] = deepCopy(v) end
	end
	data._failed = not ok -- never overwrite saved data if the load failed
	data._Passes = {}
	profiles[player] = data
	return data
end

function DataService.Get(player) return profiles[player] end
function DataService.Unload(player) profiles[player] = nil end

function DataService.Save(player)
	local p = profiles[player]
	if not store or not p or p._failed then return end
	local out = {}
	for k, v in p do
		if string.sub(k, 1, 1) ~= "_" then out[k] = v end
	end
	local ok, err = pcall(function() store:SetAsync("P_" .. player.UserId, out) end)
	if not ok then warn("[Data] save failed for " .. player.Name .. ": " .. tostring(err)) end
end

function DataService.MaxSlots(p)
	return (p._Passes and p._Passes.ExtraSlots) and Config.MaxSlotsExtra or Config.MaxSlotsBase
end

-- What the client is allowed to see
function DataService.Public(player)
	local p = profiles[player]
	if not p then return nil end
	local c = {}
	for k, v in p do
		if string.sub(k, 1, 1) ~= "_" and k ~= "Receipts" then c[k] = deepCopy(v) end
	end
	c.Passes = deepCopy(p._Passes)
	c.MaxSlots = DataService.MaxSlots(p)
	c.LuckyBlocked = p._LuckyBlocked ~= false -- paid lucky spin hidden for this player (PolicyService, item 24)
	c.Level = Config.Level(p.XP)
	return c
end

-- Resolved loadout for the selected slot (validated against what the player owns)
function DataService.GetLoadout(player)
	local p = profiles[player]
	local slot = math.clamp(p.Selected, 1, DataService.MaxSlots(p))
	local lo = p.Loadouts[slot]
	local out = {}
	for i, key in {"Primary", "Secondary"} do
		local id = lo[key]
		local w = Config.Weapons[id]
		if not w or w.Slot ~= key or not p.OwnedWeapons[id] then id = (key == "Primary") and "AR" or "Pistol" end
		local skin = p.Skins[id]
		if not skin or not Config.OwnsSkin(p, skin) then skin = "Default" end
		local attach = {}
		for cat, aid in p.Attach[id] or {} do
			if p.OwnedAttach[aid] then attach[cat] = aid end
		end
		out[i] = {Id = id, Skin = skin, Attach = attach}
	end
	return out
end

return DataService
