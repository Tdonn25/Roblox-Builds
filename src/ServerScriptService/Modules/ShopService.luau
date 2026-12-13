-- Purchases, equipping, gamepasses and developer products.
local MarketplaceService = game:GetService("MarketplaceService")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)

local ShopService = {}
local Remotes, DataService

local function res(player, ok, msg)
	return {ok = ok, msg = msg, profile = DataService.Public(player)}
end

local function push(player)
	local pub = DataService.Public(player)
	if pub then Remotes.ProfileUpdate:FireClient(player, pub) end
end

local function grantPass(player, key)
	local p = DataService.Get(player)
	if not p then return end
	p._Passes[key] = true
	if key == "VIP" then player:SetAttribute("VIP", true) end
	push(player)
end

function ShopService.LoadPasses(player)
	for key, def in Config.Gamepasses do
		if def.Id ~= 0 then
			local ok, owns = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, def.Id)
			if ok and owns then grantPass(player, key) end
		end
	end
end

local function handle(player, action, a, b, c)
	local p = DataService.Get(player)
	if not p then return {ok = false, msg = "Loading profile..."} end

	if action == "Profile" then
		return res(player, true, "")

	elseif action == "BuyWeapon" then
		local w = Config.Weapons[a]
		if not w then return res(player, false, "Invalid weapon") end
		if p.OwnedWeapons[a] then return res(player, false, "Already owned") end
		if p.Coins < w.Price then return res(player, false, "Not enough coins") end
		p.Coins -= w.Price; p.OwnedWeapons[a] = true
		return res(player, true, "Purchased " .. w.Name)

	elseif action == "BuyAttach" then
		local at = Config.Attachments[a]
		if not at then return res(player, false, "Invalid attachment") end
		if p.OwnedAttach[a] then return res(player, false, "Already owned") end
		if p.Coins < at.Price then return res(player, false, "Not enough coins") end
		p.Coins -= at.Price; p.OwnedAttach[a] = true
		return res(player, true, "Purchased " .. at.Name)

	elseif action == "BuySkin" then
		local s = Config.Skins[a]
		if not s or s.Premium or s.VIP then return res(player, false, "Not purchasable with coins") end
		if Config.OwnsSkin(p, a) then return res(player, false, "Already owned") end
		if p.Coins < s.Price then return res(player, false, "Not enough coins") end
		p.Coins -= s.Price; p.OwnedSkins[a] = true
		return res(player, true, "Purchased " .. s.Name)

	elseif action == "SetSlot" then
		if type(a) ~= "number" then return res(player, false, "Invalid") end
		a = math.floor(a)
		if a < 1 or a > DataService.MaxSlots(p) then return res(player, false, "Slot locked") end
		p.Selected = a
		return res(player, true, "")

	elseif action == "SetWeapon" then
		local w = Config.Weapons[a]
		if not w or not p.OwnedWeapons[a] then return res(player, false, "You don't own that weapon") end
		p.Loadouts[p.Selected][w.Slot] = a
		return res(player, true, w.Name .. " equipped")

	elseif action == "SetAttach" then -- a = weaponId, b = category, c = attachmentId or "None"
		local w = Config.Weapons[a]
		if not w or not table.find(w.Categories, b) then return res(player, false, "Invalid") end
		p.Attach[a] = p.Attach[a] or {}
		if c == "None" then
			p.Attach[a][b] = nil
		else
			local at = Config.Attachments[c]
			if not at or at.Cat ~= b or not p.OwnedAttach[c] then return res(player, false, "Not owned") end
			p.Attach[a][b] = c
		end
		return res(player, true, "")

	elseif action == "SetSkin" then
		if not Config.Weapons[a] or not Config.OwnsSkin(p, b) then return res(player, false, "Skin locked") end
		p.Skins[a] = b
		return res(player, true, "")

	elseif action == "PromptPass" then
		local def = Config.Gamepasses[a]
		if not def then return res(player, false, "Invalid pass") end
		if p._Passes[a] then return res(player, false, "Already owned") end
		if def.Id ~= 0 then
			MarketplaceService:PromptGamePassPurchase(player, def.Id)
			return res(player, true, "")
		elseif RunService:IsStudio() and Config.StudioTestPurchases then
			grantPass(player, a)
			return res(player, true, "Studio test: " .. def.Name .. " granted")
		end
		return res(player, false, "Set this gamepass Id in Config.lua")

	elseif action == "PromptProduct" then
		local prod = Config.Products[a]
		if not prod then return res(player, false, "Invalid product") end
		if prod.Id ~= 0 then
			MarketplaceService:PromptProductPurchase(player, prod.Id)
			return res(player, true, "")
		elseif RunService:IsStudio() and Config.StudioTestPurchases then
			p.Coins += prod.Coins
			return res(player, true, "Studio test: +" .. prod.Coins .. " coins")
		end
		return res(player, false, "Set this product Id in Config.lua")
	end
	return {ok = false, msg = "Unknown action"}
end

function ShopService.Init(remotes, dataService)
	Remotes, DataService = remotes, dataService
	Remotes.Shop.OnServerInvoke = handle

	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
		if not purchased then return end
		for key, def in Config.Gamepasses do
			if def.Id == passId then grantPass(player, key) end
		end
	end)

	MarketplaceService.ProcessReceipt = function(info)
		local player = Players:GetPlayerByUserId(info.PlayerId)
		local p = player and DataService.Get(player)
		if not p then return Enum.ProductPurchaseDecision.NotProcessedYet end
		local rid = tostring(info.PurchaseId)
		if p.Receipts[rid] then return Enum.ProductPurchaseDecision.PurchaseGranted end
		for _, prod in Config.Products do
			if prod.Id == info.ProductId then
				p.Coins += prod.Coins
				p.Receipts[rid] = true
				push(player)
				DataService.Save(player)
				return Enum.ProductPurchaseDecision.PurchaseGranted
			end
		end
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
end

ShopService.Push = push
return ShopService
