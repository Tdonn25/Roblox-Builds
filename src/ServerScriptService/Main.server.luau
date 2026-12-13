local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

Players.CharacterAutoLoads = false -- MatchService decides where/when players spawn

local Remotes = Instance.new("Folder")
Remotes.Name = "Remotes"
for _, n in {"Fire", "Reload", "Switch", "Vote", "Equip", "Ammo", "ReloadStart", "Hit", "Tracer", "KillFeed", "Results", "Notify", "ProfileUpdate", "Pose", "Aim", "Grenade", "AFK", "Ability", "SpinResult", "Hurt", "DeathAction"} do
	local e = Instance.new("RemoteEvent"); e.Name = n; e.Parent = Remotes
end
local shop = Instance.new("RemoteFunction"); shop.Name = "Shop"; shop.Parent = Remotes
Remotes.Parent = RS
local Config = require(RS.Shared.Config)

local Modules = SSS:WaitForChild("Modules")
local DataService = require(Modules.DataService)
local ShopService = require(Modules.ShopService)
local WeaponService = require(Modules.WeaponService)
local MapBuilder = require(Modules.MapBuilder)
local Lobby = require(Modules.LobbyBuilder)
local MatchService = require(Modules.MatchService)
local RankedService = require(Modules.RankedService)

ShopService.Init(Remotes, DataService)
RankedService.Init(DataService)
WeaponService.Init(Remotes, DataService)
MatchService.Init(Remotes, DataService, ShopService, WeaponService, MapBuilder, Lobby)

Players.PlayerRemoving:Connect(function(player)
	RankedService.Leave(player) -- quitting a counted match rates you as last (item 23)
	DataService.Save(player)
	DataService.Unload(player)
end)

task.spawn(function() -- autosave
	while true do
		task.wait(90)
		for _, pl in Players:GetPlayers() do task.spawn(DataService.Save, pl) end
	end
end)

game:BindToClose(function()
	for _, pl in Players:GetPlayers() do task.spawn(DataService.Save, pl) end
	task.wait(3)
end)

-- crouch/slide pose, so other players' clients can draw it. Looks only: the hitbox shrinks because the owning
-- client lowers its own character, which it already controls.
local POSES = {Stand = true, Crouch = true, Slide = true}
local STANCES = {Ready = true, Aim = true, Sprint = true} -- how the gun is held (item 19); looks only
Remotes.Pose.OnServerEvent:Connect(function(player, pose, stance, lean)
	if type(pose) ~= "string" or not POSES[pose] then return end
	local char = player.Character
	if char and char:GetAttribute("Pose") ~= pose then char:SetAttribute("Pose", pose) end
	if type(stance) == "string" and STANCES[stance] and char and char:GetAttribute("Stance") ~= stance then char:SetAttribute("Stance", stance) end
	-- lean (item 20): only -1, 0 or 1, only while alive in a match
	if char and (lean == -1 or lean == 0 or lean == 1) then
		if not (Config.Lean.Enabled and player:GetAttribute("InMatch")) then lean = 0 end
		if char:GetAttribute("Lean") ~= lean then char:SetAttribute("Lean", lean) end
	end
end)

-- Lean (item 20): the server tilts the upper body at the waist joint. That replicates to every client, so
-- everyone sees it, and the server's own copy of the body (what shots are checked against) leans too.
local leanNow = {} -- character -> {v = current lean, base = the waist attachment's normal CFrame}
RunService.Heartbeat:Connect(function(dt)
	local L = Config.Lean
	for _, pl in Players:GetPlayers() do
		local char = pl.Character
		local a0 = char and char:FindFirstChild("LowerTorso") and char.LowerTorso:FindFirstChild("WaistRigAttachment")
		if a0 then
			local s = leanNow[char]
			local target = char:GetAttribute("Lean") or 0
			if not s and target ~= 0 then s = {v = 0, base = a0.CFrame}; leanNow[char] = s end
			if s then
				s.v += (target - s.v) * math.min(dt * L.Speed, 1)
				if target == 0 and math.abs(s.v) < 0.01 then
					a0.CFrame = s.base
					leanNow[char] = nil
				else
					a0.CFrame = s.base * CFrame.Angles(0, 0, -math.rad(L.Angle) * s.v)
				end
			end
		end
	end
	for char in leanNow do if not char.Parent then leanNow[char] = nil end end
end)

-- where a player is looking up/down, so other clients can tilt their gun and body. Looks only, never used for hits.
local lastAim = {}
Players.PlayerRemoving:Connect(function(player) lastAim[player] = nil end)
Remotes.Aim.OnServerEvent:Connect(function(player, pitch)
	if type(pitch) ~= "number" or pitch ~= pitch then return end -- reject non-numbers and NaN
	local now = os.clock()
	if lastAim[player] and now - lastAim[player] < 0.05 then return end -- at most 20 a second
	lastAim[player] = now
	local char = player.Character
	if char then char:SetAttribute("AimPitch", math.round(math.clamp(pitch, -Config.AimPitchMax, Config.AimPitchMax))) end
end)
