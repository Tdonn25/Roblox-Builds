-- Crouch/slide poses and gun-holding arms, drawn on every player's character by each client (fix-list items 9, 11).
-- Your own pose comes from Movement (ctx.State); other players' from the "Pose" attribute the server sets.
-- Other players also tilt their body and gun to where they're looking ("AimPitch", which you send via the Aim remote).
-- R15 joints are AnimationConstraints now, so poses are layered onto joint.Transform before physics runs.
-- Lowering your own HipHeight is what makes the real (server-side) hitbox smaller.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Poses = {}
local ID = CFrame.new()

local function compile(t)
	local out = {}
	for name, a in t do out[name] = CFrame.Angles(math.rad(a[1]), math.rad(a[2]), math.rad(a[3])) end
	return out
end

function Poses.Init(ctx)
	local Config, St = ctx.Config, ctx.State
	local player = Players.LocalPlayer
	local CROUCH, SLIDE = compile(Config.CrouchPose), compile(Config.SlidePose)
	local THROW_BACK, THROW_REL = compile(Config.ThrowPose.Back), compile(Config.ThrowPose.Release)
	-- grenade throw (item 13): wind back, swing forward until the grenade leaves (Config.Grenade.ReleaseDelay), then back
	local function throwPose(name, base, t)
		local b, r = THROW_BACK[name], THROW_REL[name]
		if not b then return base end
		base = base or ID
		local R = Config.Grenade.ReleaseDelay / Config.Grenade.ThrowAnimTime -- fraction of the throw where it leaves the hand
		if t < 0.6 * R then return base:Lerp(b, t / (0.6 * R)) end
		if t < R then return b:Lerp(r, (t - 0.6 * R) / (0.4 * R)) end
		return r:Lerp(base, (t - R) / (1 - R))
	end
	local armsSrc, ARMS -- recompiled whenever Config.GunArmPose is replaced, so it can be tuned while playing
	local rigs = {} -- character -> {j = joints by name, crouch, slide, pitch, baseHip, animator}
	local lastSent, lastPitch, lastPitchAt = nil, nil, 0

	local function rigFor(char, hum)
		local r = rigs[char]
		if r and next(r.j) then return r end
		r = {j = {}, crouch = 0, slide = 0, pitch = 0, baseHip = hum.HipHeight, animator = hum:FindFirstChildOfClass("Animator")}
		for _, d in char:GetDescendants() do
			if d:IsA("AnimationConstraint") then r.j[d.Name] = d end
		end
		rigs[char] = r
		if char == player.Character then lastSent = nil; lastPitch = nil end
		return r
	end

	RunService.PreSimulation:Connect(function(dt)
		local k = math.min(dt * Config.PoseBlendSpeed, 1)
		if Config.GunArmPose ~= armsSrc then armsSrc = Config.GunArmPose; ARMS = compile(armsSrc) end
		local split = Config.AimPitchSplit
		for char in rigs do
			if not char.Parent then rigs[char] = nil end
		end
		for _, plr in Players:GetPlayers() do
			local char = plr.Character
			local hum = char and char.Parent and char:FindFirstChildOfClass("Humanoid")
			if hum and hum.Health > 0 then
				local r = rigFor(char, hum)
				local mine = plr == player
				local pose
				if mine then
					pose = St.Sliding and "Slide" or (St.Crouching and "Crouch" or "Stand")
				else
					pose = char:GetAttribute("Pose")
				end
				r.crouch += ((pose == "Crouch" and 1 or 0) - r.crouch) * k
				r.slide += ((pose == "Slide" and 1 or 0) - r.slide) * k
				local armed = char:FindFirstChild("WorldGun") ~= nil
				-- your own body is hidden in first person, so only other players get tilted
				local target = (armed and not mine) and (char:GetAttribute("AimPitch") or 0) or 0
				r.pitch += (target - r.pitch) * k
				local p = math.rad(r.pitch)
				local tilt = math.abs(r.pitch) > 0.1 and {
					Waist = CFrame.Angles(-p * split.Waist, 0, 0), Neck = CFrame.Angles(-p * split.Neck, 0, 0),
					RightShoulder = CFrame.Angles(p * split.Shoulders, 0, 0), LeftShoulder = CFrame.Angles(p * split.Shoulders, 0, 0),
				} or nil

				-- while the engine skips animating a far-away rig, Transform isn't reset, so layering would pile up
				if not (r.animator and r.animator.EvaluationThrottled) then
					local throwT = (workspace:GetServerTimeNow() - (char:GetAttribute("ThrowAt") or -99)) / Config.Grenade.ThrowAnimTime
					local throwing = not mine and throwT >= 0 and throwT < 1
					for name, j in r.j do
						local c, s, a, t = CROUCH[name], SLIDE[name], armed and ARMS[name], tilt and tilt[name]
						if throwing and THROW_BACK[name] then a = throwPose(name, a or nil, throwT) end
						if c or s or a or t then
							local off = t or CFrame.identity -- tilt first, in the body's frame, so the arm pose rides on it
							if c and r.crouch > 0.001 then off *= ID:Lerp(c, r.crouch) end
							if s and r.slide > 0.001 then off *= ID:Lerp(s, r.slide) end
							if a then off *= a end
							j.Transform = off * j.Transform
						end
					end
				end

				if mine then
					local drop = Config.CrouchDrop * r.crouch + Config.SlideDrop * r.slide
					hum.HipHeight = r.baseHip - drop
					St.PoseDrop = drop
					if pose ~= lastSent then
						lastSent = pose
						ctx.Remotes.Pose:FireServer(pose)
					end
					local look = workspace.CurrentCamera.CFrame.LookVector.Y
					local pitch = math.deg(math.asin(math.clamp(look, -1, 1)))
					local now = os.clock()
					if (not lastPitch or math.abs(pitch - lastPitch) >= Config.AimSendStep) and now - lastPitchAt >= 0.1 then
						lastPitch, lastPitchAt = pitch, now
						ctx.Remotes.Aim:FireServer(pitch)
					end
				end
			end
		end
	end)
end

return Poses
