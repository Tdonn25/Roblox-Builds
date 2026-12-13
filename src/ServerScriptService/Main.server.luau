local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local Players = game:GetService("Players")

Players.CharacterAutoLoads = false -- MatchService decides where/when players spawn

local Remotes = Instance.new("Folder")
Remotes.Name = "Remotes"
for _, n in {"Fire", "Reload", "Switch", "Vote", "Equip", "Ammo", "ReloadStart", "Hit", "Tracer", "KillFeed", "Results", "Notify", "ProfileUpdate", "Pose"} do
	local e = Instance.new("RemoteEvent"); e.Name = n; e.Parent = Remotes
end
local shop = Instance.new("RemoteFunction"); shop.Name = "Shop"; shop.Parent = Remotes
Remotes.Parent = RS

local Modules = SSS:WaitForChild("Modules")
local DataService = require(Modules.DataService)
local ShopService = require(Modules.ShopService)
local WeaponService = require(Modules.WeaponService)
local MapBuilder = require(Modules.MapBuilder)
local Lobby = require(Modules.LobbyBuilder)
local MatchService = require(Modules.MatchService)

ShopService.Init(Remotes, DataService)
WeaponService.Init(Remotes, DataService)
MatchService.Init(Remotes, DataService, ShopService, WeaponService, MapBuilder, Lobby)

Players.PlayerRemoving:Connect(function(player)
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
Remotes.Pose.OnServerEvent:Connect(function(player, pose)
	if type(pose) ~= "string" or not POSES[pose] then return end
	local char = player.Character
	if char and char:GetAttribute("Pose") ~= pose then char:SetAttribute("Pose", pose) end
end)
