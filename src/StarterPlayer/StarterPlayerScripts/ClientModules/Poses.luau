-- Crouch/slide poses and gun-holding arms, drawn on every player's character by each client (fix-list item 9).
-- Your own pose comes from Movement (ctx.State); other players' from the "Pose" attribute the server sets.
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
	local CROUCH, SLIDE, ARMS = compile(Config.CrouchPose), compile(Config.SlidePose), compile(Config.GunArmPose)
	local rigs = {} -- character -> {j = joints by name, crouch, slide, baseHip, animator}
	local lastSent

	local function rigFor(char, hum)
		local r = rigs[char]
		if r and next(r.j) then return r end
		r = {j = {}, crouch = 0, slide = 0, baseHip = hum.HipHeight, animator = hum:FindFirstChildOfClass("Animator")}
		for _, d in char:GetDescendants() do
			if d:IsA("AnimationConstraint") then r.j[d.Name] = d end
		end
		rigs[char] = r
		if char == player.Character then lastSent = nil end
		return r
	end

	RunService.PreSimulation:Connect(function(dt)
		local k = math.min(dt * Config.PoseBlendSpeed, 1)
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

				-- while the engine skips animating a far-away rig, Transform isn't reset, so layering would pile up
				if not (r.animator and r.animator.EvaluationThrottled) then
					for name, j in r.j do
						local c, s, a = CROUCH[name], SLIDE[name], armed and ARMS[name]
						if c or s or a then
							local off = CFrame.identity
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
				end
			end
		end
	end)
end

return Poses
