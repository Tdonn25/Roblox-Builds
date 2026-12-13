local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")

local Remotes = RS:WaitForChild("Remotes")
local Config = require(RS:WaitForChild("Shared"):WaitForChild("Config"))
local Mods = script.Parent:WaitForChild("ClientModules")

for _, t in {Enum.CoreGuiType.Backpack, Enum.CoreGuiType.Health, Enum.CoreGuiType.PlayerList} do
	pcall(StarterGui.SetCoreGuiEnabled, StarterGui, t, false)
end

local ctx = {
	Remotes = Remotes, Config = Config, Profile = nil,
	Settings = {Music = 0.5, SFX = 0.8, Sens = 1, FOV = 80},
	State = {ADS = 0, Sprinting = false, Sliding = false, Crouching = false, Firing = false, Reloading = false, CrossSpread = 2, SpeedMod = 0, PoseDrop = 0},
	Events = {Profile = Instance.new("BindableEvent")},
}
function ctx.SetProfile(p)
	ctx.Profile = p
	ctx.Events.Profile:Fire(p)
end
Remotes.ProfileUpdate.OnClientEvent:Connect(ctx.SetProfile)

require(Mods.Audio).Init(ctx)
require(Mods.UI).Init(ctx)
require(Mods.Movement).Init(ctx)
require(Mods.Poses).Init(ctx)
require(Mods.Weapons).Init(ctx)
require(Mods.Obby).Init(ctx)
require(Mods.Afk).Init(ctx)
require(Mods.Abilities).Init(ctx)

task.spawn(function() -- profile loads server-side after join; retry until it's ready
	while not ctx.Profile do
		local ok, r = pcall(function() return Remotes.Shop:InvokeServer("Profile") end)
		if ok and r and r.ok and r.profile then ctx.SetProfile(r.profile) break end
		task.wait(1)
	end
end)
