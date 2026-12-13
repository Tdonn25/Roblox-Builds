-- Abilities on the client (fix-list item 24): F to use, the cooldown display, and the two effects the server
-- asks the client to draw (Dash moves your own character; Radar Ping highlights enemies for you only).
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local Abilities = {}

function Abilities.Init(ctx)
	local player = Players.LocalPlayer
	local Config, Remotes = ctx.Config, ctx.Remotes

	local gui = Instance.new("ScreenGui")
	gui.Name = "AbilityHud"; gui.ResetOnSpawn = false; gui.DisplayOrder = 4
	gui.Parent = player:WaitForChild("PlayerGui")
	local box = Instance.new("TextLabel")
	box.Size = UDim2.fromOffset(200, 30); box.AnchorPoint = Vector2.new(1, 1); box.Position = UDim2.new(1, -24, 1, -120)
	box.BackgroundColor3 = Color3.fromRGB(12, 14, 22); box.BackgroundTransparency = 0.3
	box.Font = Enum.Font.GothamBold; box.TextSize = 15; box.TextColor3 = Color3.new(1, 1, 1); box.Visible = false
	Instance.new("UICorner").Parent = box
	box.Parent = gui

	local function keyName() return Config.AbilityKey.Name end
	RunService.RenderStepped:Connect(function()
		local id = player:GetAttribute("Ability")
		local a = id and Config.Abilities[id]
		box.Visible = a ~= nil and player:GetAttribute("InMatch") == true
		if not box.Visible then return end
		box.TextColor3 = Config.RarityColors[a.Rarity] or Color3.new(1, 1, 1)
		if a.Passive then
			box.Text = string.upper(a.Name) .. "  (passive)"
		else
			local left = (player:GetAttribute("AbilityReadyAt") or 0) - workspace:GetServerTimeNow()
			box.Text = left > 0 and string.format("%s  %ds", string.upper(a.Name), math.ceil(left))
				or string.format("[%s]  %s", keyName(), string.upper(a.Name))
		end
	end)

	UIS.InputBegan:Connect(function(i, gp)
		if gp or i.KeyCode ~= Config.AbilityKey or player:GetAttribute("InMatch") ~= true then return end
		local a = Config.Abilities[player:GetAttribute("Ability") or ""]
		if a and not a.Passive then Remotes.Ability:FireServer() end
	end)

	Remotes.Ability.OnClientEvent:Connect(function(id)
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not root or not hum then return end
		if id == "Dash" then
			local a = Config.Abilities.Dash
			local dir = hum.MoveDirection.Magnitude > 0.1 and hum.MoveDirection or workspace.CurrentCamera.CFrame.LookVector
			dir = Vector3.new(dir.X, 0, dir.Z)
			if dir.Magnitude < 0.01 then return end
			dir = dir.Unit
			local t0 = os.clock()
			local conn
			conn = RunService.Heartbeat:Connect(function()
				if os.clock() - t0 > a.Time or not root.Parent then conn:Disconnect() return end
				root.AssemblyLinearVelocity = dir * a.Speed + Vector3.new(0, math.min(root.AssemblyLinearVelocity.Y, 0), 0)
			end)
		elseif id == "RadarPing" then
			local a = Config.Abilities.RadarPing
			local myTeam = player:GetAttribute("Team")
			for _, pl in Players:GetPlayers() do
				local c = pl.Character
				if pl ~= player and c and pl:GetAttribute("InMatch") and (myTeam == nil or pl:GetAttribute("Team") ~= myTeam) then
					local h = Instance.new("Highlight")
					h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
					h.FillColor = Color3.fromRGB(255, 70, 70); h.FillTransparency = 0.6
					h.OutlineColor = Color3.fromRGB(255, 200, 200)
					h.Parent = c
					task.delay(a.Time, function() h:Destroy() end)
				end
			end
		end
	end)
end

return Abilities
