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
local function angles(a) return CFrame.Angles(math.rad(a[1]), math.rad(a[2]), math.rad(a[3])) end

-- Two-handed gun hold (item 19): the arms are solved from the gun each frame instead of animated.
local IK_JOINTS = {RightShoulder = "R", RightElbow = "R", RightWrist = "R", LeftShoulder = "L", LeftElbow = "L", LeftWrist = "L"}

local function shortestArc(a, b) -- the rotation that turns direction a onto direction b
	local d = math.clamp(a:Dot(b), -1, 1)
	if d > 0.99999 then return CFrame.identity end
	if d < -0.99999 then
		local axis = math.abs(a.X) < 0.9 and a:Cross(Vector3.xAxis) or a:Cross(Vector3.yAxis)
		return CFrame.fromAxisAngle(axis.Unit, math.pi)
	end
	return CFrame.fromAxisAngle(a:Cross(b).Unit, math.acos(d))
end

-- Shoulder, elbow and wrist turns that put the hand at handCF. torsoCF: where the upper torso is this frame.
-- pole: world direction the elbow should point. Joints are AnimationConstraints: child = parent * A0 * Transform * A1^-1.
local function solveArm(js, torsoCF, handCF, pole)
	local S, E, W = js[1], js[2], js[3]
	local sBase = torsoCF * S.Attachment0.CFrame
	local sp = sBase.Position
	local vU = S.Attachment1.CFrame:VectorToObjectSpace(E.Attachment0.Position - S.Attachment1.Position) -- upper arm bone
	local vL = E.Attachment1.CFrame:VectorToObjectSpace(W.Attachment0.Position - E.Attachment1.Position) -- forearm bone
	local L1, L2 = vU.Magnitude, vL.Magnitude
	local toT = (handCF * W.Attachment1.CFrame).Position - sp -- where the wrist has to go
	local d = math.clamp(toT.Magnitude, math.abs(L1 - L2) + 0.01, L1 + L2 - 0.01) -- out of reach: arm straight towards it
	local dir = toT.Unit
	local a = (L1 * L1 + d * d - L2 * L2) / (2 * d)
	local h = math.sqrt(math.max(L1 * L1 - a * a, 0))
	local pd = pole - dir * pole:Dot(dir)
	pd = pd.Magnitude > 1e-4 and pd.Unit or Vector3.yAxis
	local elbow = sp + dir * a + pd * h
	local rS = shortestArc(vU.Unit, sBase:VectorToObjectSpace((elbow - sp).Unit))
	local eBase = sBase * rS * S.Attachment1.CFrame:Inverse() * E.Attachment0.CFrame
	local rE = shortestArc(vL.Unit, eBase:VectorToObjectSpace((sp + dir * d - eBase.Position).Unit))
	local wBase = eBase * rE * E.Attachment1.CFrame:Inverse() * W.Attachment0.CFrame
	local rW = (wBase:Inverse() * handCF * W.Attachment1.CFrame).Rotation
	S.Transform, E.Transform, W.Transform = rS, rE, rW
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
	local lastSent, lastStance, lastPitch, lastPitchAt, lastLean = nil, nil, nil, 0, nil
	local HOLD = setmetatable({}, {__mode = "k"}) -- stance settings -> gun offset from the pivot
	-- set: Config.GunHold, or Config.GunHold.Pistol for one-handed guns (item 25)
	local function holdFor(stance, set)
		local h = set[stance] or set.Ready
		local cf = HOLD[h]
		if not cf then cf = CFrame.new(h.Pos) * angles(h.Rot); HOLD[h] = cf end
		return cf, h.PitchFollow, h.Twist or 0, h.HeadTilt
	end

	local function rigFor(char, hum)
		local r = rigs[char]
		if r and next(r.j) and not r.dirty then return r end
		if not r then
			r = {j = {}, crouch = 0, slide = 0, pitch = 0, baseHip = hum.HipHeight, animator = hum:FindFirstChildOfClass("Animator"), hold = nil, follow = 1}
			rigs[char] = r
			if char == player.Character then lastSent = nil; lastStance = nil; lastPitch = nil; lastLean = nil end
			-- body parts can be swapped after spawning (smooth bodies, item 15), which replaces joints: find them again
			local function mark(d) if d:IsA("AnimationConstraint") then r.dirty = true end end
			char.DescendantAdded:Connect(mark)
			char.DescendantRemoving:Connect(mark)
		end
		r.dirty = false
		r.j = {}
		for _, d in char:GetDescendants() do
			if d:IsA("AnimationConstraint") then r.j[d.Name] = d end
		end
		r.animator = hum:FindFirstChildOfClass("Animator")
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
				local gun = char:FindFirstChild("WorldGun")
				local armed = gun ~= nil
				local H = Config.GunHold
				local weld = armed and gun.PrimaryPart and gun.PrimaryPart:FindFirstChildOfClass("Weld")
				local hold = armed and H.Enabled and weld and r.j.RightShoulder and r.j.LeftWrist -- two-handed IK hold
				-- your own body is hidden in first person, so only other players get tilted
				local target = (armed and not mine) and (char:GetAttribute("AimPitch") or 0) or 0
				r.pitch += (target - r.pitch) * k
				local p = math.rad(r.pitch)
				local tilt = math.abs(r.pitch) > 0.1 and {
					Waist = CFrame.Angles(-p * split.Waist, 0, 0), Neck = CFrame.Angles(-p * split.Neck, 0, 0),
					RightShoulder = CFrame.Angles(p * split.Shoulders, 0, 0), LeftShoulder = CFrame.Angles(p * split.Shoulders, 0, 0),
				} or nil
				local stance
				if mine then
					stance = St.ADS > 0.5 and "Aim" or (St.Sprinting and "Sprint" or "Ready")
				else
					stance = char:GetAttribute("Stance") or "Ready"
				end
				-- pistols (left hand behind the front of the right hand) have their own stances
				local wdef = armed and Config.Weapons[gun:GetAttribute("WeaponId") or ""]
				local isPistol = wdef and wdef.HandL and wdef.HandR and wdef.HandL.Z >= wdef.HandR.Z - 0.3
				local holdSet = isPistol and H.Pistol or H
				local want, follow, twist, headTilt = holdFor(stance, holdSet)
				local kh = math.min(dt * H.Blend, 1)
				r.hold = r.hold and r.hold:Lerp(want, kh) or want
				r.follow += (follow - r.follow) * kh
				r.twist = (r.twist or 0) + ((hold and twist or 0) - (r.twist or 0)) * kh
				-- head tipped onto the gun while aiming (GunHold.Aim.HeadTilt, item 25)
				local ht = hold and headTilt and Vector3.new(headTilt[1], headTilt[2], headTilt[3]) or Vector3.zero
				r.head = (r.head or Vector3.zero):Lerp(ht, kh)
				-- shoulders turned toward the gun (left shoulder forward); the neck turns back so the head faces ahead
				local hd = r.head
				local turn = (math.abs(r.twist) > 0.05 or hd.Magnitude > 0.05) and {Waist = CFrame.Angles(0, math.rad(r.twist), 0),
					Neck = CFrame.Angles(0, -math.rad(r.twist), 0) * CFrame.Angles(math.rad(hd.X), math.rad(hd.Y), math.rad(hd.Z))} or nil

				-- while the engine skips animating a far-away rig, Transform isn't reset, so layering would pile up
				if not (r.animator and r.animator.EvaluationThrottled) then
					local throwT = (workspace:GetServerTimeNow() - (char:GetAttribute("ThrowAt") or -99)) / Config.Grenade.ThrowAnimTime
					local throwing = not mine and throwT >= 0 and throwT < 1
					for name, j in r.j do
						local side = hold and IK_JOINTS[name]
						if side and not (side == "L" and throwing) then
							continue -- solved below from the gun (overrides the running arm swing)
						end
						local c, s, a, t = CROUCH[name], SLIDE[name], armed and not hold and ARMS[name], tilt and tilt[name]
						if side then t = nil end -- the left arm while throwing: no aim tilt from the old pose
						if throwing and THROW_BACK[name] then a = throwPose(name, a or nil, throwT) end
						local tw = turn and turn[name]
						if c or s or a or t or tw then
							local off = t or CFrame.identity -- tilt first, in the body's frame, so the arm pose rides on it
							if tw then off = tw * off end
							if c and r.crouch > 0.001 then off *= ID:Lerp(c, r.crouch) end
							if s and r.slide > 0.001 then off *= ID:Lerp(s, r.slide) end
							if a then off *= a end
							j.Transform = off * j.Transform
						end
					end

					if hold then
						-- where the upper torso is this frame (root and waist already posed above)
						local root = hum.RootPart
						local RJ, WJ = r.j.Root, r.j.Waist
						if root and RJ and WJ then
							local lower = root.CFrame * RJ.Attachment0.CFrame * RJ.Transform * RJ.Attachment1.CFrame:Inverse()
							local torso = lower * WJ.Attachment0.CFrame * WJ.Transform * WJ.Attachment1.CFrame:Inverse()
							-- the gun: placed from a point near the right shoulder, then tipped up/down around its own middle
							-- (between the hands) to face where the player looks, so both hands stay on it (item 25)
							local gunCF = CFrame.new((torso * CFrame.new(H.Pivot)).Position) * root.CFrame.Rotation
								* CFrame.new(r.hold.Position) * CFrame.Angles(p * r.follow, 0, 0) * r.hold.Rotation
							local def = Config.Weapons[gun:GetAttribute("WeaponId") or ""]
							local gs = gun:GetScale() -- the held gun is drawn smaller (GunHold.WorldScale), so its hand spots are too
							local front = (def and def.HandL or Vector3.new(0, -0.15, -0.8)) * gs
							local back = (def and def.HandR or Vector3.new(0, -0.2, 0.4)) * gs
							local LS, LE, LW = r.j.LeftShoulder, r.j.LeftElbow, r.j.LeftWrist
							local reach = (LE.Attachment0.Position - LS.Attachment1.Position).Magnitude + (LW.Attachment0.Position - LE.Attachment1.Position).Magnitude
							local sp = (torso * LS.Attachment0.CFrame).Position
							if front.Z < back.Z - 0.3 then
								-- long gun: the left hand cups the handguard from underneath (GunHold.LeftUnder, item 25)
								local down = Vector3.new(0, -(H.LeftUnder or 0) * gs, 0)
								front, back = front + down, back + down
							end
							if holdSet.LeftOffset then -- pistol: the left hand wraps the side of the grip
								front, back = front + holdSet.LeftOffset * gs, back + holdSet.LeftOffset * gs
							end
							local lrot = angles(holdSet.LeftHandRot or H.LeftHandRot)
							solveArm({r.j.RightShoulder, r.j.RightElbow, r.j.RightWrist}, torso, gunCF * weld.C0:Inverse(), root.CFrame:VectorToWorldSpace(H.ElbowR))
							if not throwing then
								local grip = front
								if H.LeftSlide then -- long gun: slide back toward the receiver until the hand can reach
									for i = 0, 10 do
										grip = front:Lerp(back, i / 10 * (H.LeftSlideMax or 0.8))
										if ((gunCF * CFrame.new(grip) * lrot * LW.Attachment1.CFrame).Position - sp).Magnitude <= reach - 0.05 then break end
									end
								end
								local handL = gunCF * CFrame.new(grip) * lrot
								solveArm({r.j.LeftShoulder, r.j.LeftElbow, r.j.LeftWrist}, torso, handL, root.CFrame:VectorToWorldSpace(H.ElbowL))
							end
						end
					end
				end

				if mine then
					local drop = Config.CrouchDrop * r.crouch + Config.SlideDrop * r.slide
					hum.HipHeight = r.baseHip - drop
					St.PoseDrop = drop
					local lean = St.LeanTarget or 0 -- -1 left, 0, 1 right (Movement; the server tilts the body, item 20)
					if pose ~= lastSent or stance ~= lastStance or lean ~= lastLean then
						lastSent, lastStance, lastLean = pose, stance, lean
						ctx.Remotes.Pose:FireServer(pose, stance, lean)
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
