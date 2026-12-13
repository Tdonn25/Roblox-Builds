-- AFK (fix-list item 21). You go AFK from the AFK button in the lobby, or by yourself after Config.Afk.IdleTime
-- seconds with no input during a match. Any key, click or tap brings you back. The server decides what AFK does
-- (lobby, no matches, no vote, tag over the head); this only asks for it and shows it.
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local Afk = {}

local RETURN_INPUTS = {
	[Enum.UserInputType.Keyboard] = true, [Enum.UserInputType.MouseButton1] = true, [Enum.UserInputType.MouseButton2] = true,
	[Enum.UserInputType.MouseButton3] = true, [Enum.UserInputType.Touch] = true, [Enum.UserInputType.Gamepad1] = true,
}

function Afk.Init(ctx)
	local player = Players.LocalPlayer
	local Config, Remotes = ctx.Config, ctx.Remotes
	local A = Config.Afk
	local lastInput, wentAt, lastSend, want, tries = os.clock(), -99, -99, nil, 0

	local function isAfk() return player:GetAttribute("AFK") == true end
	local function ask(on)
		if want ~= on then want, tries = on, 0 end
	end
	function ctx.GoAfk()
		if A and A.Enabled then ask(true) end
	end

	-- screen: a panel while AFK, and a countdown just before the automatic switch
	local gui = Instance.new("ScreenGui")
	gui.Name = "AfkUI"; gui.ResetOnSpawn = false; gui.IgnoreGuiInset = true; gui.DisplayOrder = 8
	local panel = Instance.new("Frame")
	panel.Size = UDim2.fromOffset(620, 104); panel.Position = UDim2.new(0.5, -310, 0.5, -52)
	panel.BackgroundColor3 = Color3.fromRGB(12, 14, 22); panel.BackgroundTransparency = 0.1; panel.Visible = false; panel.Parent = gui
	local corner = Instance.new("UICorner"); corner.CornerRadius = UDim.new(0, 12); corner.Parent = panel
	local stroke = Instance.new("UIStroke"); stroke.Color = Color3.fromRGB(255, 166, 0); stroke.Thickness = 2; stroke.Parent = panel
	local function label(parent, text, y, h, size, color)
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1; l.Size = UDim2.new(1, 0, 0, h); l.Position = UDim2.fromOffset(0, y)
		l.Text = text; l.TextSize = size; l.Font = Enum.Font.GothamBold; l.TextColor3 = color; l.Parent = parent
		return l
	end
	label(panel, "YOU ARE AFK", 14, 40, 32, Color3.fromRGB(255, 166, 0))
	label(panel, "You'll sit out matches and the map vote. Press any key or click to come back.", 60, 26, 15, Color3.fromRGB(240, 242, 250))
	local warnL = label(gui, "", 0, 40, 26, Color3.fromRGB(255, 166, 0))
	warnL.Position = UDim2.fromScale(0, 0.3); warnL.TextStrokeTransparency = 0.3; warnL.Visible = false
	gui.Parent = player:WaitForChild("PlayerGui")

	player:GetAttributeChangedSignal("AFK"):Connect(function()
		if isAfk() then wentAt = os.clock() end
		lastInput = os.clock()
	end)

	UIS.InputBegan:Connect(function(i)
		lastInput = os.clock()
		if isAfk() and os.clock() - wentAt > A.ReturnGrace and RETURN_INPUTS[i.UserInputType] then ask(false) end
	end)
	UIS.InputChanged:Connect(function(i)
		local t = i.UserInputType
		if t == Enum.UserInputType.MouseMovement or t == Enum.UserInputType.MouseWheel or t == Enum.UserInputType.Gamepad1 then
			lastInput = os.clock()
		end
	end)

	local accum = 0
	RunService.Heartbeat:Connect(function(dt)
		accum += dt
		if accum < 0.2 then return end
		accum = 0
		local now, afk = os.clock(), isAfk()
		panel.Visible = afk
		local left = A.IdleTime - (now - lastInput)
		local counting = A.Enabled and not afk and want ~= true and player:GetAttribute("InMatch") == true
		if counting and left <= 0 then ask(true) end
		warnL.Visible = counting and left > 0 and left <= A.WarnTime
		if warnL.Visible then warnL.Text = "No input - going AFK in " .. math.ceil(left) end
		-- send what we want until the server agrees (it accepts at most one change a second)
		if want ~= nil then
			if want == afk then want = nil
			elseif now - lastSend > 1.1 then
				tries += 1
				if tries > 3 then want = nil else lastSend = now; Remotes.AFK:FireServer(want) end
			end
		end
	end)
end

return Afk
