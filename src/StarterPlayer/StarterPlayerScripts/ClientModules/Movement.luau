-- Sprint (Shift), crouch (C / Ctrl), slide (C / Ctrl while sprinting), slide-jump.
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local Movement = {}

function Movement.Init(ctx)
	local player = Players.LocalPlayer
	local St = ctx.State
	local char, hum, root, att, lv
	local sprintHeld, crouchHeld = false, false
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

	UIS.InputBegan:Connect(function(i, gp)
		if gp then return end
		if i.KeyCode == Enum.KeyCode.LeftShift then sprintHeld = true
		elseif isCrouchKey(i) then
			crouchHeld = true
			if St.Sprinting then startSlide() end
		end
	end)
	UIS.InputEnded:Connect(function(i)
		if i.KeyCode == Enum.KeyCode.LeftShift then sprintHeld = false
		elseif isCrouchKey(i) then crouchHeld = false end
	end)

	UIS.JumpRequest:Connect(function() -- slide-jump keeps your momentum
		if sliding and root then
			local s = slideSpeed * 0.75
			stopSlide()
			root.AssemblyLinearVelocity = Vector3.new(slideDir.X * s, root.AssemblyLinearVelocity.Y, slideDir.Z * s)
		end
	end)

	RunService.RenderStepped:Connect(function(dt)
		if not hum or hum.Parent == nil or hum.Health <= 0 then return end
		local cam = workspace.CurrentCamera
		local look = cam.CFrame.LookVector
		local flat = Vector3.new(look.X, 0, look.Z)
		local move = hum.MoveDirection
		local forward = move.Magnitude > 0.1 and flat.Magnitude > 0.01 and move:Dot(flat.Unit) > 0.3

		local crouching = crouchHeld and not sliding
		St.Crouching = crouching
		local sprinting = sprintHeld and forward and not sliding and not crouching and St.ADS < 0.3 and not (St.Firing and not St.SprintFire)
		St.Sprinting = sprinting

		local speed = 15
		if sprinting then speed = 23 elseif crouching then speed = 8 end
		speed += St.SpeedMod
		if St.ADS > 0.5 then speed *= 0.7 end
		speed *= player:GetAttribute("SpeedMul") or 1 -- Keep Away: the flag carrier is slower (set by the server)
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
		hum.CameraOffset = Vector3.new(0, camY + St.PoseDrop, 0) -- the body itself drops (Poses), so offset only the rest
	end)
end

return Movement
