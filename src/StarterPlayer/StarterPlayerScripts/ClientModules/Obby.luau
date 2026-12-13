-- Lobby obby (fix-list item 6). Just for fun while waiting: no rewards, so it runs on the client.
-- Green pads save your progress, the start pad takes you back to your last checkpoint, gold pad = finished.
local Players = game:GetService("Players")

local Obby = {}

function Obby.Init(ctx)
	local player = Players.LocalPlayer
	local checkpoint, onCourse, best = nil, false, 0

	local function hint(text)
		if ctx.UI and ctx.UI.Toast then ctx.UI.Toast(text, true) end
	end

	local function onTouch(hit, root)
		local kind = hit:GetAttribute("Obby")
		if not kind or player:GetAttribute("InMatch") then return end
		if kind == "Step" then
			onCourse = true
		elseif kind == "Checkpoint" then
			onCourse = true
			local i = hit:GetAttribute("Index")
			if i > best then
				best = i
				checkpoint = hit
				ctx.Audio.Play("ObbyCheckpoint")
				hint("Checkpoint " .. i .. "!")
			end
		elseif kind == "Start" then
			if checkpoint and checkpoint.Parent and not onCourse then
				root.CFrame = CFrame.new(checkpoint.Position + Vector3.new(0, 4, 0))
				onCourse = true
			end
		elseif kind == "Finish" and onCourse then
			onCourse, checkpoint, best = false, nil, 0
			ctx.Audio.Play("ObbyFinish")
			hint("You finished the obby!")
			local start
			for _, p in hit.Parent:GetChildren() do if p:GetAttribute("Obby") == "Start" then start = p end end
			task.wait(1.5)
			if start and root.Parent and not player:GetAttribute("InMatch") then root.CFrame = CFrame.new(start.Position + Vector3.new(0, 4, -8)) end
		end
	end

	local function hook(char)
		local hum = char:WaitForChild("Humanoid")
		local root = char:WaitForChild("HumanoidRootPart")
		checkpoint, onCourse, best = nil, false, 0
		hum.Touched:Connect(function(hit) onTouch(hit, root) end)
		-- fell off: landed on the lobby floor (anything that isn't part of the course)
		hum:GetPropertyChangedSignal("FloorMaterial"):Connect(function()
			if not onCourse or hum.FloorMaterial == Enum.Material.Air then return end
			local ray = workspace:Raycast(root.Position, Vector3.new(0, -6, 0), (function()
				local rp = RaycastParams.new(); rp.FilterType = Enum.RaycastFilterType.Exclude; rp.FilterDescendantsInstances = {char}; return rp
			end)())
			if ray and not ray.Instance:GetAttribute("Obby") then
				onCourse = false
				ctx.Audio.Play("ObbyFall")
				if checkpoint then hint("Step on the start pad to go back to checkpoint " .. best) end
			end
		end)
	end
	if player.Character then task.spawn(hook, player.Character) end
	player.CharacterAdded:Connect(hook)
end

return Obby
