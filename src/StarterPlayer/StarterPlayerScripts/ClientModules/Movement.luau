-- Sprint (Shift), crouch (C / Ctrl), slide (C / Ctrl while sprinting), slide-jump.
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")

local Movement = {}

function Movement.Init(ctx)
	local player = Players.LocalPlayer
	local St = ctx.State
	local char, hum, root, att, lv
	local sprintHeld, crouchHeld = false, false
	local leanL, leanR = false, false -- Q / E held (item 20)
	local leanLock = 0 -- Config.Lean.Toggle: the side you stay leaned to, -1 left, 1 right, 0 upright (item 39)
	St.Lean, St.LeanTarget = 0, 0
	local sliding, slideStart, slideDir, slideSpeed, slideCd, airTime = false, 0, Vector3.zero, 0, 0, 0
	local SLIDE_TIME = 0.9
	local camY = 0

	local function stopSlide()
		if not sliding then return end
		sliding = false
		St.Sliding = false
		if lv then lv:Destroy(); lv = nil end
		slideCd = os.clock() + 0.7
	end

	local function startSlide()
		if sliding or os.clock() < slideCd or not hum or hum.Health <= 0 then return end
		if hum.FloorMaterial == Enum.Material.Air then return end
		local v = root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)
		if v.Magnitude < 14 then return end
		sliding = true
		St.Sliding = true
		slideStart = os.clock()
		slideDir = v.Unit
		slideSpeed = math.max(v.Magnitude * 1.35, 36)
		airTime = 0
		lv = Instance.new("LinearVelocity")
		lv.Attachment0 = att
		lv.RelativeTo = Enum.ActuatorRelativeTo.World
		lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
		lv.PrimaryTangentAxis = Vector3.xAxis
		lv.SecondaryTangentAxis = Vector3.zAxis
		lv.PlaneVelocity = Vector2.new(slideDir.X * slideSpeed, slideDir.Z * slideSpeed)
		lv.MaxForce = 1e6
		lv.Parent = root
		ctx.Audio.Play("Slide")
	end

	local function setup(c)
		char = c
		hum = c:WaitForChild("Humanoid")
		root = c:WaitForChild("HumanoidRootPart")
		att = root:WaitForChild("RootAttachment")
		lv, sliding = nil, false
		St.Sliding = false
		hum.Died:Connect(stopSlide)
	end
	if player.Character then task.spawn(setup, player.Character) end
	player.CharacterAdded:Connect(setup)

	local function isCrouchKey(i) return i.KeyCode == Enum.KeyCode.C or i.KeyCode == Enum.KeyCode.LeftControl end

	local function pressLean(side) -- toggle: the same key again stands up, the other key switches sides
		if UIS:GetFocusedTextBox() or GuiService.MenuIsOpen or ctx.UI.MenuOpen() then return end
		leanLock = leanLock == side and 0 or side
	end

	UIS.InputBegan:Connect(function(i, gp)
		if gp then return end
		if i.KeyCode == Enum.KeyCode.LeftShift then
			sprintHeld = true
			leanLock = 0 -- Shift stands you up, so you can sprint straight away
		elseif isCrouchKey(i) then
			crouchHeld = true
			if St.Sprinting then startSlide() end
		elseif i.KeyCode == Enum.KeyCode.Q then leanL = true; pressLean(-1)
		elseif i.KeyCode == Enum.KeyCode.E then leanR = true; pressLean(1)
		end
	end)
	UIS.InputEnded:Connect(function(i)
		if i.KeyCode == Enum.KeyCode.LeftShift then sprintHeld = false
		elseif isCrouchKey(i) then crouchHeld = false
		elseif i.KeyCode == Enum.KeyCode.Q then leanL = false
		elseif i.KeyCode == Enum.KeyCode.E then leanR = false end
	end)

	UIS.JumpRequest:Connect(function() -- slide-jump keeps your momentum
		if sliding and root then
			local s = slideSpeed * 0.75
			stopSlide()
			root.AssemblyLinearVelocity = Vector3.new(slideDir.X * s, root.AssemblyLinearVelocity.Y, slideDir.Z * s)
		end
	end)

	-- tree tops (item 32): if you land on top of a tree's leaves you slide off sideways, no damage
	local leafParams = RaycastParams.new()
	leafParams.FilterType = Enum.RaycastFilterType.Exclude
	RunService.Heartbeat:Connect(function()
		local push = ctx.Config.Trees and ctx.Config.Trees.TopPushSpeed or 0
		if push <= 0 or not hum or hum.Parent == nil or hum.Health <= 0 or not root then return end
		leafParams.FilterDescendantsInstances = {char}
		-- a sphere, not a thin ray: on a round top your feet can rest on the leaves while your middle is past the edge
		local hit = workspace:Spherecast(root.Position, 1.2, Vector3.new(0, -(hum.HipHeight + root.Size.Y / 2), 0), leafParams)
		if not (hit and hit.Instance:GetAttribute("Leaves")) then return end
		local away = (root.Position - hit.Instance.Position) * Vector3.new(1, 0, 1)
		if away.Magnitude < 0.2 then away = root.CFrame.LookVector * Vector3.new(1, 0, 1) end
		away = away.Unit * push
		root.AssemblyLinearVelocity = Vector3.new(away.X, math.min(root.AssemblyLinearVelocity.Y, 0), away.Z)
	end)

	RunService.RenderStepped:Connect(function(dt)
		if not hum or hum.Parent == nil or hum.Health <= 0 then leanLock, St.Lean, St.LeanTarget = 0, 0, 0 return end
		local cam = workspace.CurrentCamera
		local look = cam.CFrame.LookVector
		local flat = Vector3.new(look.X, 0, look.Z)
		local move = hum.MoveDirection
		local forward = move.Magnitude > 0.1 and flat.Magnitude > 0.01 and move:Dot(flat.Unit) > 0.3

		local crouching = crouchHeld and not sliding
		St.Crouching = crouching
		local L = ctx.Config.Lean
		local leanOk = L.Enabled and player:GetAttribute("InMatch") == true and not sliding
		if not leanOk then leanLock = 0 end -- cleared, not paused: the lean never comes back by itself
		local leanKeys = L.Toggle and leanLock or (leanR and 1 or 0) - (leanL and 1 or 0)
		local sprinting = sprintHeld and forward and not sliding and not crouching and St.ADS < 0.3 and not (St.Firing and not St.SprintFire)
			and leanKeys == 0 -- leaning stops a sprint
		St.Sprinting = sprinting

		-- lean (item 20): -1 left, 1 right; the server tilts the body to match (Poses sends St.LeanTarget)
		St.LeanTarget = leanOk and leanKeys or 0
		St.Lean += (St.LeanTarget - St.Lean) * math.min(dt * L.Speed, 1)
		if math.abs(St.Lean) < 0.001 then St.Lean = 0 end

		local speed = 15
		if sprinting then speed = 23 elseif crouching then speed = 8 end
		speed += St.SpeedMod
		if St.ADS > 0.5 then speed *= 0.7 end
		speed *= player:GetAttribute("SpeedMul") or 1 -- Keep Away: the flag carrier is slower (set by the server)
		speed *= 1 + (hum.Parent:GetAttribute("SpeedBoost") or 0) -- Adrenaline ability (item 24, set by the server)
		speed *= 1 - (1 - L.MoveSpeed) * math.abs(St.Lean)
		hum.WalkSpeed = sliding and 0 or speed

		if sliding then
			local t = (os.clock() - slideStart) / SLIDE_TIME
			airTime = (hum.FloorMaterial == Enum.Material.Air) and airTime + dt or 0
			if t >= 1 or airTime > 0.3 then
				stopSlide()
			elseif lv then
				local s = slideSpeed * (1 - t) ^ 1.2 + 9 * t
				lv.PlaneVelocity = Vector2.new(slideDir.X * s, slideDir.Z * s)
			end
		end

		local target = sliding and -2.2 or (crouching and -1.2 or 0)
		camY += (target - camY) * math.min(dt * 12, 1)
		-- leaning: the eye swings around the waist exactly as far as the server tilts the head, no further
		local leanX, leanY = 0, 0
		if St.Lean ~= 0 then
			local head, lower = char:FindFirstChild("Head"), char:FindFirstChild("LowerTorso")
			local wa = lower and lower:FindFirstChild("WaistRigAttachment")
			local h = (head and wa) and (head.Position - wa.WorldPosition).Magnitude or 1.6
			local a = math.rad(L.Angle) * St.Lean
			leanX, leanY = math.sin(a) * h, -(1 - math.cos(a)) * h
		end
		hum.CameraOffset = Vector3.new(leanX, camY + St.PoseDrop + leanY, 0) -- the body itself drops (Poses), so offset only the rest
	end)
end

return Movement
