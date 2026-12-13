-- Client weapon controller: viewmodel (gun + arms), input, ADS, recoil, tracers. Matches are first person only.
-- The server validates every shot; this only handles feel and visuals.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")

local Weapons = {}
local HIDE = {"RightUpperArm", "RightLowerArm", "RightHand", "LeftUpperArm", "LeftLowerArm", "LeftHand"}

function Weapons.Init(ctx)
	local player = Players.LocalPlayer
	local Remotes, Config, St = ctx.Remotes, ctx.Config, ctx.State
	local GunBuilder = require(RS.Shared.GunBuilder)
	local fx = Instance.new("Folder"); fx.Name = "FX"; fx.Parent = workspace
	local function getCam() return workspace.CurrentCamera end

	local loadout, cur = nil, 1
	local firing, adsHeld, reloading = false, false, false
	local nextFire, reloadStart, reloadTime, emptyClick = 0, 0, 1, 0
	local recoilP, recoilY, kick, adsA, sprintA, switchA = 0, 0, 0, 0, 0, 0
	local appliedP, appliedY, lastShot = 0, 0, 0 -- recoil already added to the camera, so each frame applies only the change
	local swayX, swayY, bobT = 0, 0, 0
	local throwStart = -99 -- when G was last pressed (grenade toss)
	local scoped = false
	local hipCF = CFrame.new(0.95, -0.85, -1.6)
	local sprintCF = CFrame.new(0.55, -1.0, -1.3) * CFrame.Angles(math.rad(-12), math.rad(40), math.rad(-8))

	local function handColor()
		local char = player.Character
		local h = char and (char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm"))
		return h and h.Color or Color3.fromRGB(234, 184, 146)
	end

	local function clearVM()
		if loadout then for _, w in loadout do w.Model:Destroy() end end
	end

	local function pushAmmo()
		local w = loadout and loadout[cur]
		if w then ctx.UI.SetAmmo(w.Name, w.Mag, w.Reserve) else ctx.UI.SetAmmo(nil) end
	end

	local function showCurrent()
		for i, w in loadout do if i ~= cur then w.Model.Parent = nil end end
		St.SpeedMod = loadout[cur].Stats.SpeedMod
		switchA = 1
		scoped = false
		ctx.UI.SetScope(false)
		pushAmmo()
	end

	local function tracer(from, to)
		local dist = (to - from).Magnitude
		if dist < 1 then return end
		local p = Instance.new("Part")
		p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.CastShadow = false
		p.Material = Enum.Material.Neon; p.Color = Color3.fromRGB(255, 220, 120)
		p.Size = Vector3.new(0.06, 0.06, dist)
		p.CFrame = CFrame.lookAt(from, to) * CFrame.new(0, 0, -dist / 2)
		p.Parent = fx
		Debris:AddItem(p, 0.07)
		local s = Instance.new("Part")
		s.Anchored = true; s.CanCollide = false; s.CanQuery = false; s.CastShadow = false
		s.Shape = Enum.PartType.Ball; s.Material = Enum.Material.Neon; s.Color = Color3.fromRGB(255, 200, 90)
		s.Size = Vector3.one * 0.5; s.Position = to; s.Parent = fx
		Debris:AddItem(s, 0.1)
	end

	local function tryReload()
		local w = loadout and loadout[cur]
		if w and not reloading and w.Mag < w.Stats.Mag and w.Reserve > 0 then Remotes.Reload:FireServer() end
	end

	local function switchTo(idx)
		if not loadout or idx == cur or not loadout[idx] then return end
		loadout[cur].Model.Parent = nil
		cur = idx
		reloading = false; St.Reloading = false
		firing = false
		nextFire = os.clock() + 0.3
		Remotes.Switch:FireServer(idx)
		showCurrent()
		ctx.Audio.Play("Switch")
	end

	local function doFire(w)
		local cam = getCam()
		nextFire = os.clock() + 60 / w.Stats.RPM
		w.Mag -= 1
		local origin, dir = cam.CFrame.Position, cam.CFrame.LookVector
		Remotes.Fire:FireServer(origin, dir, adsA > 0.5)
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = {player.Character, fx, cam}
		local r = workspace:Raycast(origin, dir * math.min(w.Stats.Range, 400), params)
		local to = r and r.Position or origin + dir * math.min(w.Stats.Range, 300)
		local from = (w.Model:GetPivot() * CFrame.new(w.MuzzleOffset)).Position
		tracer(from, to)
		-- muzzle flash (Config.MuzzleFlash); put inside the gun model so it moves with the gun for its few frames
		local MF = Config.MuzzleFlash
		GunBuilder.MuzzleFlash(w.Model:GetPivot() * CFrame.new(w.MuzzleOffset), (MF.PerGun[w.Id] or 1) * MF.ViewScale * (w.Stats.Silent and MF.Silenced or 1), w.Model)
		ctx.Audio.Play(w.Stats.Silent and "ShotSilenced" or "Shot", nil, w.Id)
		local recoilMul = w.Stats.Recoil * Config.RecoilScale * (1 - adsA * Config.RecoilADSReduction)
		recoilP += recoilMul * Config.RecoilKick * (0.8 + math.random() * 0.4)
		recoilY += recoilMul * Config.RecoilSideKick * (math.random() * 2 - 1)
		lastShot = os.clock()
		kick = 1
		if not w.Stats.Auto then firing = false end
		pushAmmo()
	end

	-- server events ------------------------------------------------------------
	Remotes.Equip.OnClientEvent:Connect(function(payload)
		clearVM()
		loadout = nil
		firing, adsHeld, reloading, St.Reloading, St.Firing = false, false, false, false, false
		recoilP, recoilY, appliedP, appliedY = 0, 0, 0, 0
		St.SpeedMod = 0
		getCam().FieldOfView = 70
		ctx.UI.SetScope(false)
		if not payload then pushAmmo() return end
		loadout = {}
		local skin = handColor()
		for i, d in payload do
			local def = Config.Weapons[d.Id]
			local mz = def.Muzzle + (d.Attach.Barrel == "Suppressor" and Vector3.new(0, 0, -0.7) or Vector3.zero)
			local model = GunBuilder.Build(d.Id, d.Skin, d.Attach, true)
			GunBuilder.AddArms(model, d.Id, skin)
			loadout[i] = {
				Id = d.Id, Name = def.Name, Stats = Config.GetStats(d.Id, d.Attach), Mag = d.Mag, Reserve = d.Reserve,
				Model = model, Optic = d.Attach.Optic, MuzzleOffset = mz,
			}
		end
		cur = 1
		showCurrent()
	end)

	Remotes.Ammo.OnClientEvent:Connect(function(idx, mag, reserve)
		local w = loadout and loadout[idx]
		if not w then return end
		w.Mag, w.Reserve = mag, reserve
		if idx == cur then
			reloading = false; St.Reloading = false
			pushAmmo()
		end
	end)

	Remotes.ReloadStart.OnClientEvent:Connect(function(idx, t)
		if idx ~= cur then return end
		reloading = true; St.Reloading = true
		reloadStart, reloadTime = os.clock(), t
		pushAmmo()
		ctx.Audio.Play("Reload", nil, loadout and loadout[cur] and loadout[cur].Id)
	end)

	Remotes.Hit.OnClientEvent:Connect(function(head, killed, dealt, target, kind)
		ctx.UI.Hitmarker(head, killed)
		ctx.UI.DamageNumber(target, dealt, head, killed, kind) -- item 30: the server says how much and on whom
		ctx.Audio.Play(killed and "Kill" or (head and "Headshot" or "Hit"))
	end)

	local lastEnemyShot = setmetatable({}, {__mode = "k"})
	Remotes.Tracer.OnClientEvent:Connect(function(shooter, from, to, silent, weaponId)
		if shooter == player then return end
		-- start the tracer at the shooter's gun barrel when we can see it (the server sends a point near their head)
		local char = typeof(shooter) == "Instance" and shooter:IsA("Player") and shooter.Character
		local gun = char and char:FindFirstChild("WorldGun")
		local muzzle = gun and gun:FindFirstChild("Muzzle", true)
		if muzzle and muzzle:IsA("Attachment") then from = muzzle.WorldPosition end
		tracer(from, to)
		-- a shotgun blast sends up to 3 tracers at once: play one bang and one flash, not three
		local now = os.clock()
		if now - (lastEnemyShot[shooter] or 0) < 0.03 then return end
		lastEnemyShot[shooter] = now
		if muzzle and muzzle:IsA("Attachment") then
			local MF = Config.MuzzleFlash
			GunBuilder.MuzzleFlash(muzzle.WorldCFrame, (MF.PerGun[weaponId] or 1) * (silent and MF.Silenced or 1) * gun:GetScale(), fx)
		end
		ctx.Audio.Play(silent and "ShotSilenced" or "Shot", from, weaponId)
	end)

	-- grenade explosions (the server decides damage; this is only the sound)
	Remotes.Grenade.OnClientEvent:Connect(function(pos)
		if typeof(pos) == "Vector3" then ctx.Audio.Play("Explosion", pos) end
	end)

	-- input (mouse buttons always count in a match; there is nothing clickable on the HUD) -----------
	UIS.InputBegan:Connect(function(i, gp)
		if not loadout then return end
		local isMouse = i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.MouseButton2
		if gp and not (isMouse and player:GetAttribute("InMatch")) then return end
		if i.UserInputType == Enum.UserInputType.MouseButton1 then firing = true
		elseif i.UserInputType == Enum.UserInputType.MouseButton2 then adsHeld = true
		elseif i.KeyCode == Enum.KeyCode.R then tryReload()
		elseif i.KeyCode == Enum.KeyCode.One then switchTo(1)
		elseif i.KeyCode == Enum.KeyCode.Two then switchTo(2)
		elseif i.KeyCode == Enum.KeyCode.G and (player:GetAttribute("Grenades") or 0) > 0 and os.clock() - throwStart > Config.Grenade.ThrowAnimTime then
			throwStart = os.clock() -- plays the toss in step(); the server lets go after Config.Grenade.ReleaseDelay
			Remotes.Grenade:FireServer(getCam().CFrame.LookVector) -- the server checks the count and throws it
			ctx.Audio.Play("Switch")
		end
	end)
	UIS.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 then firing = false
		elseif i.UserInputType == Enum.UserInputType.MouseButton2 then adsHeld = false end
	end)
	UIS.InputChanged:Connect(function(i, gp)
		if not gp and loadout and i.UserInputType == Enum.UserInputType.MouseWheel then switchTo(cur == 1 and 2 or 1) end
	end)

	-- per-frame ----------------------------------------------------------------

	-- first-person grenade toss (item 13): the gun dips away while the left forearm winds back and throws
	local toss
	local function tossModel()
		if toss then return toss end
		local function bit(size, color, shape)
			local p = Instance.new("Part")
			p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; p.CastShadow = false
			p.Size = size; p.Color = color; p.Material = Enum.Material.SmoothPlastic
			if shape then p.Shape = shape end
			return p
		end
		toss = {arm = bit(Vector3.new(0.3, 1.3, 0.3), handColor()), hand = bit(Vector3.new(0.36, 0.36, 0.36), handColor()),
			nade = bit(Vector3.new(0.3, 0.3, 0.3), Color3.fromRGB(60, 80, 50), Enum.PartType.Ball)}
		return toss
	end
	local KEYS = { -- {time, camera-space CFrame of the hand}; the forearm hangs below the hand
		{0, CFrame.new(-0.75, -1.6, -0.8) * CFrame.Angles(math.rad(-20), 0, 0)},
		{0.6, CFrame.new(-0.6, -0.4, -0.6) * CFrame.Angles(math.rad(25), 0, math.rad(10))},    -- wound back
		{1, CFrame.new(-0.3, -0.3, -1.4) * CFrame.Angles(math.rad(-75), 0, 0)},                -- release
		{1.6, CFrame.new(-0.2, -1, -1.1) * CFrame.Angles(math.rad(-120), 0, 0)},               -- follow through
		{2.5, CFrame.new(-0.75, -1.8, -0.8) * CFrame.Angles(math.rad(-20), 0, 0)},
	}
	local function tossStep(cam, now)
		local G = Config.Grenade
		local t = (now - throwStart) / G.ThrowAnimTime
		local m = toss
		if t < 0 or t >= 1 then
			if m and m.arm.Parent then m.arm.Parent = nil; m.hand.Parent = nil; m.nade.Parent = nil end
			return 0
		end
		m = tossModel()
		local u = t * G.ThrowAnimTime / G.ReleaseDelay -- 1 = the moment the grenade leaves the hand
		local key = KEYS[#KEYS][2]
		for i = 1, #KEYS - 1 do
			local a, b = KEYS[i], KEYS[i + 1]
			if u < b[1] then
				local k = (u - a[1]) / (b[1] - a[1])
				key = a[2]:Lerp(b[2], k * k * (3 - 2 * k))
				break
			end
		end
		local handCF = cam.CFrame * key
		m.hand.CFrame = handCF
		m.arm.CFrame = handCF * CFrame.new(0, -0.75, 0)
		m.nade.CFrame = handCF * CFrame.new(0, 0.25, -0.1)
		m.arm.Parent = cam; m.hand.Parent = cam
		m.nade.Parent = u < 1 and cam or nil
		return t < 0.15 and t / 0.15 or (t > 0.8 and (1 - t) / 0.2 or 1) -- how far the gun is dipped
	end
	local function step(dt)
		local cam = getCam()
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local w = loadout and hum and hum.Health > 0 and loadout[cur] or nil

		if char and loadout then -- first person: hide own arms + world gun (viewmodel replaces them)
			local mod = 1
			for _, n in HIDE do
				local p = char:FindFirstChild(n)
				if p then p.LocalTransparencyModifier = mod end
			end
			local wg = char:FindFirstChild("WorldGun")
			if wg then
				for _, d in wg:GetDescendants() do
					if d:IsA("BasePart") then d.LocalTransparencyModifier = mod end
				end
			end
		end

		if not w then
			adsA = 0; St.ADS = 0; St.Firing = false
			if scoped then scoped = false; ctx.UI.SetScope(false) end
			if hum then hum.AutoRotate = true end
			UIS.MouseDeltaSensitivity = ctx.Settings.Sens
			return
		end

		hum.AutoRotate = true

		local speed = root and (root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude or 0
		local now = os.clock()

		-- recoil is a camera offset; shots use the recoiled camera direction.
		-- The default camera keeps whatever we rotate it by, so only the change since last frame is applied:
		-- the view kicks up, then comes back down as recoilP decays (same at any frame rate).
		local settle = (now - lastShot > Config.RecoilRecoveryDelay) and Config.RecoilRecoverySpeed or Config.RecoilRecoveryFiring
		local decay = math.exp(-dt * settle)
		recoilP *= decay; recoilY *= decay
		cam.CFrame = cam.CFrame * CFrame.Angles(math.rad(recoilP - appliedP), math.rad(recoilY - appliedY), 0)
		appliedP, appliedY = recoilP, recoilY
		-- lean (item 20): tilt the view; the default camera drops roll every frame, so the whole tilt goes on each frame
		if St.Lean and St.Lean ~= 0 then cam.CFrame = cam.CFrame * CFrame.Angles(0, 0, -math.rad(Config.Lean.CameraRoll) * St.Lean) end

		local wantADS = adsHeld and not St.Sprinting and not reloading
		adsA += ((wantADS and 1 or 0) - adsA) * math.min(dt * 12, 1)
		-- after a shot while sprinting (pistol), the gun comes up out of the sprint pose for a moment
		local sprintPose = St.Sprinting and now - lastShot > Config.SprintFireRaise
		sprintA += ((sprintPose and 1 or 0) - sprintA) * math.min(dt * (sprintPose and 10 or 20), 1)
		switchA = math.max(0, switchA - dt * 4)
		kick *= math.exp(-dt * 18)
		St.ADS = adsA
		St.Firing = firing
		St.SprintFire = w.Stats.SprintFire == true

		if firing and not reloading and switchA < 0.5 and now >= nextFire then
			if w.Mag > 0 then
				doFire(w)
			else
				if now > emptyClick then emptyClick = now + 0.4; ctx.Audio.Play("Empty"); tryReload() end
				if not w.Stats.Auto then firing = false end
			end
		end

		-- the 4x scope zooms to Config.Optics.Scope4x.Fov (item 26)
		local adsFov = (w.Optic == "Scope4x" and Config.Optics.Scope4x.Fov) or w.Stats.ADSFov
		cam.FieldOfView = ctx.Settings.FOV + (adsFov - ctx.Settings.FOV) * adsA
		UIS.MouseDeltaSensitivity = ctx.Settings.Sens * (1 - adsA * (1 - adsFov / ctx.Settings.FOV))
		St.CrossSpread = ((adsA > 0.5) and w.Stats.ADSSpread or w.Stats.Spread) + speed * 0.04 + recoilP * 0.4

		-- only the sniper uses the full-screen scope; the 4x is looked through with the gun on screen (item 26)
		local wantScope = w.Id == "Sniper" and adsA > 0.92
		if wantScope ~= scoped then scoped = wantScope; ctx.UI.SetScope(scoped) end
		if w.Optic == "Scope4x" then -- fade the 4x tube out while aiming so the eyepiece ring frames the view
			if not w.ScopeBody then
				w.ScopeBody = {}
				for _, p in w.Model:GetDescendants() do
					if p:GetAttribute("ScopeBody") then table.insert(w.ScopeBody, p) end
				end
			end
			local fade = math.clamp((adsA - 0.5) / 0.4, 0, 1)
			for _, p in w.ScopeBody do p.LocalTransparencyModifier = fade end
		end
		-- hide the first-person gun while looking through the sniper scope
		-- (was `scoped and nil or cam`, which in Luau always gives cam, so the gun never hid)
		local wantParent = cam
		if scoped then wantParent = nil end
		if w.Model.Parent ~= wantParent then w.Model.Parent = wantParent end

		-- viewmodel
		local md = UIS:GetMouseDelta()
		swayX += (-md.X * 0.0025 - swayX) * math.min(dt * 10, 1)
		swayY += (-md.Y * 0.0025 - swayY) * math.min(dt * 10, 1)
		bobT += dt * math.clamp(speed, 0, 24) * 0.55
		local def = Config.Weapons[w.Id]
		-- line the eye up with the iron sights or optic (GunBuilder works out the height for the attachments fitted)
		-- (SightZ: how far in front of the eye the gun sits when aiming; the 4x scope sets it from its eye relief)
		local adsCF = CFrame.new(0, -(w.Model:GetAttribute("SightY") or def.Sight), -(w.Model:GetAttribute("SightZ") or 1.35))
		local cf = hipCF:Lerp(adsCF, adsA):Lerp(sprintCF, sprintA * (1 - adsA))
		local bobAmt = (1 - adsA * 0.85) * math.min(speed / 16, 1.3)
		cf = cf * CFrame.new(math.sin(bobT) * 0.03 * bobAmt, math.abs(math.cos(bobT)) * 0.025 * bobAmt, 0)
		-- while aiming, sway and the shot kick are toned down (Config.ADSKick) so the sights stay on the screen centre
		local AK = Config.ADSKick
		local function ads(v) return 1 + (v - 1) * adsA end
		cf = cf * CFrame.Angles(swayY * ads(AK.Sway), swayX * ads(AK.Sway), 0)
		cf = cf * CFrame.new(0, 0.02 * kick * ads(AK.Lift), 0.14 * kick * ads(AK.Back)) * CFrame.Angles(math.rad(2.5 * kick * ads(AK.Tilt)), 0, 0)
		if reloading then
			local dip = math.sin(math.clamp((now - reloadStart) / reloadTime, 0, 1) * math.pi)
			cf = cf * CFrame.new(0, -0.5 * dip, 0.1 * dip) * CFrame.Angles(math.rad(-25 * dip), 0, math.rad(18 * dip))
		end
		if switchA > 0 then cf = cf * CFrame.new(0, -switchA, 0.3 * switchA) * CFrame.Angles(math.rad(-40 * switchA), 0, 0) end
		local tossDip = tossStep(cam, now)
		if tossDip > 0 then cf = cf * CFrame.new(0.2 * tossDip, -0.7 * tossDip, 0.2 * tossDip) * CFrame.Angles(math.rad(-30 * tossDip), 0, math.rad(-15 * tossDip)) end
		w.Model:PivotTo(cam.CFrame * cf)
	end

	local lastErr
	RunService:BindToRenderStep("ArenaWeapons", Enum.RenderPriority.Camera.Value + 1, function(dt)
		local ok, err = pcall(step, dt)
		if not ok and err ~= lastErr then
			lastErr = err
			warn("[Weapons] " .. tostring(err))
			ctx.UI.Toast("Weapon script error - check the Output window", false)
		end
	end)
end

return Weapons
