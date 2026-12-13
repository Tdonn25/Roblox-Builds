-- Builds a gun model procedurally from Config (no assets needed). Skins and attachments change how it looks.
-- Shapes come from GunModels (cylinders, wedges, rotated parts); anchor points and stats from Config.Weapons.
local Config = require(script.Parent.Config)
local GunModels = require(script.Parent.GunModels)
local V = Vector3.new
local GunBuilder = {}

local SHAPES = {Cyl = Enum.PartType.Cylinder, Ball = Enum.PartType.Ball}

-- texture over a material (item 28): one MaterialVariant per material in Config.GunLook.Textures, made on first use
local function textureFor(matName)
	local id = Config.GunLook.Textures[matName]
	if not id or id == "" then return nil end
	local name = "Gun_" .. matName
	local MS = game:GetService("MaterialService")
	if not MS:FindFirstChild(name) then
		local mv = Instance.new("MaterialVariant")
		mv.Name = name; mv.BaseMaterial = Enum.Material[matName]; mv.ColorMap = id
		mv.StudsPerTile = Config.GunLook.TextureStuds or 1
		mv.Parent = MS
	end
	return name
end

local function newPart(size, color, material, anchored, name, shape)
	local p = Instance.new(shape == "Wedge" and "WedgePart" or "Part")
	if SHAPES[shape] then p.Shape = SHAPES[shape] end
	p.Name = name; p.Size = size; p.Color = color; p.Material = material; p.Anchored = anchored
	p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; p.CastShadow = false; p.Massless = true
	p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
	return p
end

-- reticle on a reflex sight's glass (item 29), drawn with GUI frames on the side facing the eye.
-- The centre of the glass is the aim point. Shapes: "Dot", "CircleDot", "Chevron", "Cross".
function GunBuilder.DrawReticle(lens, O)
	local pps = 2000 -- GUI pixels per stud on the glass
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Reticle"; gui.Face = Enum.NormalId.Back; gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = pps; gui.LightInfluence = 0; gui.Brightness = 2; gui.ClipsDescendants = true
	local col, d = O.ReticleColor, (O.ReticleSize or 0.01) * pps -- dot size in pixels
	local function piece(w, h, x, y, rot, round)
		local f = Instance.new("Frame")
		f.AnchorPoint = Vector2.new(0.5, 0.5); f.Size = UDim2.fromOffset(w, h)
		f.Position = UDim2.new(0.5, x, 0.5, y); f.Rotation = rot or 0
		f.BackgroundColor3 = col; f.BorderSizePixel = 0; f.Parent = gui
		if round then Instance.new("UICorner", f).CornerRadius = UDim.new(0.5, 0) end
		return f
	end
	local shape = O.Reticle or "Dot"
	if shape ~= "Chevron" then piece(d, d, 0, 0, 0, true) end -- centre dot
	if shape == "CircleDot" then
		local ring = piece(d * 6, d * 6, 0, 0, 0, true)
		ring.BackgroundTransparency = 1
		local s = Instance.new("UIStroke"); s.Color = col; s.Thickness = math.max(d * 0.35, 1); s.Parent = ring
	elseif shape == "Chevron" then -- an upside-down V whose tip is the aim point
		local L, t = d * 3, d * 0.6
		local a = L / 2 * math.sqrt(0.5)
		piece(L, t, -a, a, -45)
		piece(L, t, a, a, 45)
	elseif shape == "Cross" then -- four short bars round the dot, with a gap
		local L, t, gap = d * 2.5, d * 0.45, d * 1.2
		local o = gap + L / 2
		piece(L, t, o, 0); piece(L, t, -o, 0); piece(t, L, 0, o); piece(t, L, 0, -o)
	end
	gui.Parent = lens
	return gui
end

-- reticle on the 4x scope's lens (item 26): thin lines across the lens with thicker posts toward the edges.
-- Shapes: "Cross", "Chevron" (a ^ on a thin horizontal line), "Dot" (a dot on thin lines).
function GunBuilder.DrawScopeReticle(lens, O)
	local pps = 4000
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Reticle"; gui.Face = Enum.NormalId.Back; gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = pps; gui.LightInfluence = 0; gui.Brightness = 1.5; gui.ClipsDescendants = true
	local col = O.ReticleColor
	local w = math.max((O.LineWidth or 0.0008) * pps, 1)
	local span = lens.Size.X * pps
	local function piece(sx, sy, x, y, rot, round)
		local f = Instance.new("Frame")
		f.AnchorPoint = Vector2.new(0.5, 0.5); f.Size = UDim2.fromOffset(sx, sy)
		f.Position = UDim2.new(0.5, x, 0.5, y); f.Rotation = rot or 0
		f.BackgroundColor3 = col; f.BorderSizePixel = 0; f.Parent = gui
		if round then Instance.new("UICorner", f).CornerRadius = UDim.new(0.5, 0) end
	end
	local shape = O.Reticle or "Cross"
	piece(span, w, 0, 0) -- thin horizontal line
	if shape ~= "Chevron" then piece(w, span, 0, 0) end -- thin vertical line
	-- thicker posts from part way out to the edge (left, right, bottom)
	local gap, post = span * 0.22, w * 3
	local len = span / 2 - gap
	piece(len, post, -(gap + len / 2), 0); piece(len, post, gap + len / 2, 0); piece(post, len, 0, gap + len / 2)
	if shape == "Chevron" then
		local L, t = span * 0.07, w * 1.6
		local a = L / 2 * math.sqrt(0.5)
		piece(L, t, -a, a, -45); piece(L, t, a, a, 45)
	elseif shape == "Dot" then
		piece(w * 4, w * 4, 0, 0, 0, true)
	end
	gui.Parent = lens
	return gui
end

function GunBuilder.Build(weaponId, skinId, attach, anchored)
	local w = Config.Weapons[weaponId]
	local skin = Config.Skins[skinId] or Config.Skins.Default
	attach = attach or {}
	local model = Instance.new("Model")
	model.Name = "Gun"
	local body

	-- shape: nil (box), "Cyl" (lying along Z, size = {width, height, length}), "Ball" or "Wedge"; rot in degrees
	local function add(size, off, role, matOverride, colorOverride, shape, rot, transparency)
		local color = colorOverride or (role == "accent" and skin.Accent) or (role == "dark" and skin.Dark) or skin.Main
		local matName = matOverride
		if matName and matName:sub(1, 1) == "@" then -- a part type (item 28): Config.GunLook.Materials, "Skin" = skin's
			local look = Config.GunLook.Materials[matName:sub(2)]
			matName = look ~= "Skin" and look or nil
		end
		matName = matName or (role == "accent" and (skin.AccentMaterial or skin.Material)) or skin.Material
		local cf = CFrame.new(off)
		if rot then cf *= CFrame.Angles(math.rad(rot.X), math.rad(rot.Y), math.rad(rot.Z)) end
		if shape == "Cyl" then -- Roblox cylinders lie along X: turn it to lie along Z
			size = V(size.Z, size.Y, size.X)
			cf *= CFrame.Angles(0, math.rad(90), 0)
		end
		local p = newPart(size, color, Enum.Material[matName], anchored, role, shape)
		local variant = textureFor(matName)
		if variant then p.MaterialVariant = variant end
		if transparency then p.Transparency = transparency end
		p.CFrame = cf
		p.Parent = model
		if not body then
			body = p
			model.PrimaryPart = p
		elseif not anchored then
			local wd = Instance.new("Weld")
			wd.Part0 = body; wd.Part1 = p; wd.C0 = cf; wd.Parent = p
		end
		return p
	end
	local function has(cat) return table.find(w.Categories, cat) ~= nil end

	for _, d in GunModels[weaponId] or w.Parts do add(d[1], d[2], d[3], d[6], d[7], d[4], d[5]) end
	if Config.GunLook.Details then -- small detail parts (item 28)
		for _, d in GunModels.Details[weaponId] or {} do add(d[1], d[2], d[3], d[6], d[7], d[4], d[5]) end
	end

	-- optics. SightY is the eye height when aiming (Weapons lines the camera up with it).
	local rail = w.Rail
	local sightY = w.Sight
	if has("Optic") and attach.Optic == "RedDot" then
		-- open reflex sight (item 29): low housing, a thin frame round a wide tinted window,
		-- and the reticle drawn on the glass (Config.Optics.RedDot). The window's centre is the eye height.
		local O = Config.Optics.RedDot
		local gw, gh, fr = O.WindowWidth or 0.2, O.WindowHeight or 0.15, O.FrameThickness or 0.012 -- window, frame
		sightY = rail.Y + 0.075 + gh / 2
		local fz = rail.Z - 0.05 -- the window's depth along the gun
		add(V(0.15, 0.045, 0.28), rail + V(0, 0.0225, 0), "dark")                                 -- rail clamp
		add(V(gw + 2 * fr, 0.03, 0.2), rail + V(0, 0.06, -0.02), "dark", "Metal")                 -- housing
		add(V(0.05, 0.022, 0.035), V(0, rail.Y + 0.086, fz + 0.05), "dark", "Metal")              -- emitter
		add(V(fr, gh + fr, 0.05), V(gw / 2 + fr / 2, sightY + fr / 2, fz), "dark", "Metal")        -- frame sides
		add(V(fr, gh + fr, 0.05), V(-gw / 2 - fr / 2, sightY + fr / 2, fz), "dark", "Metal")
		add(V(gw + 2 * fr, fr, 0.05), V(0, sightY + gh / 2 + fr / 2, fz), "dark", "Metal")               -- frame top
		add(V(0.012, 0.04, 0.05), V(gw / 2 + fr + 0.006, rail.Y + 0.06, fz + 0.06), "accent")    -- brightness buttons
		local lens = add(V(gw, gh, 0.006), V(0, sightY, fz), "dark", "SmoothPlastic", O.GlassTint, nil, nil, O.GlassTransparency)
		-- the reticle is only drawn on your own gun (anchored view model); other players see the housing
		if anchored then GunBuilder.DrawReticle(lens, O) end
	elseif has("Optic") and attach.Optic == "Scope4x" then
		-- 4x scope you look through (item 26): while aiming, the tube and front bell fade out on your own gun
		-- (they carry the ScopeBody attribute), the eyepiece ring frames the view, the reticle is on a lens
		-- inside the ring, and the eye sits Config.Optics.Scope4x.EyeRelief behind the ring (SightZ).
		local O = Config.Optics.Scope4x
		sightY = rail.Y + 0.14
		-- compact (owner: shorter, so it doesn't look like a sniper scope): tube 0.45 long, was 0.75
		local function fades(p) p:SetAttribute("ScopeBody", true) return p end
		fades(add(V(0.14, 0.14, 0.45), rail + V(0, 0.14, 0), "dark", "Metal", nil, "Cyl"))       -- tube
		fades(add(V(0.17, 0.17, 0.1), rail + V(0, 0.14, -0.24), "dark", "Metal", nil, "Cyl"))    -- front bell
		fades(add(V(0.145, 0.145, 0.01), rail + V(0, 0.14, -0.29), "dark", "Neon", Color3.fromRGB(80, 160, 255), "Cyl"))
		-- eyepiece: an open eight-sided ring, so you can see through it
		local ri, rt, ez = 0.072, O.RingThickness or 0.01, rail.Z + 0.24 -- inner radius, wall thickness, depth along gun
		for k = 0, 7 do
			local a = math.rad(k * 45)
			local r = ri + rt / 2
			add(V(2 * (ri + rt) * math.tan(math.rad(22.5)), rt, 0.05), V(-math.sin(a) * r, sightY + math.cos(a) * r, ez + 0.025),
				"dark", "Metal", nil, nil, V(0, 0, k * 45))
		end
		if anchored then -- your own gun: the lens with the reticle
			local lens = add(V(0.11, 0.11, 0.004), V(0, sightY, ez + 0.03), "dark", "SmoothPlastic", O.LensTint, nil, nil,
				O.LensTransparency)
			GunBuilder.DrawScopeReticle(lens, O)
		end
		model:SetAttribute("SightZ", ez + 0.05 + (O.EyeRelief or 0.8))
		local turret = add(V(0.06, 0.06, 0.08), rail + V(0, 0.24, -0.02), "dark", "Metal", nil, "Cyl", V(90, 0, 0))
		local m1 = add(V(0.1, 0.06, 0.08), rail + V(0, 0.04, -0.13), "dark")                     -- mounts
		local m2 = add(V(0.1, 0.06, 0.08), rail + V(0, 0.04, 0.13), "dark")
		for _, p in {turret, m1, m2} do p:SetAttribute("ScopeBody", true) end -- fade these too while aiming
	elseif w.Iron then
		-- iron sights: the top of the front post sits in the middle of the rear ring/notch, at the eye height
		local S, base, rz, fz = w.Sight, rail.Y, w.Iron.Rear, w.Iron.Front
		local I = w.Iron
		if I.Style == "Ring" then
			local h, t = I.Hole or 0.035, I.Thick or 0.03 -- hole half-size, ring thickness
			local gw = I.Guard or 0.02 -- front post guard width
			add(V(2 * (h + t), t, 0.04), V(0, S + h + t / 2, rz), "dark")
			add(V(2 * (h + t), t, 0.04), V(0, S - h - t / 2, rz), "dark")
			add(V(t, 2 * h, 0.04), V(h + t / 2, S, rz), "dark")
			add(V(t, 2 * h, 0.04), V(-h - t / 2, S, rz), "dark")
			local stem = S - h - t - base
			if stem > 0.01 then add(V(I.Stem or 0.1, stem, 0.06), V(0, base + stem / 2, rz), "dark") end
			add(V(gw, S + 0.02 - base, 0.03), V(0.05, (S + 0.02 + base) / 2, fz), "dark")   -- front post guards
			add(V(gw, S + 0.02 - base, 0.03), V(-0.05, (S + 0.02 + base) / 2, fz), "dark")
		else -- "Notch": two rear posts with a gap, tops level with the front post
			local nb = S - 0.04
			if nb - base > 0.01 then add(V(0.16, nb - base, 0.05), V(0, (nb + base) / 2, rz), "dark") end
			add(V(0.05, 0.04, 0.05), V(0.05, S - 0.02, rz), "dark")
			add(V(0.05, 0.04, 0.05), V(-0.05, S - 0.02, rz), "dark")
		end
		-- front post: a short bright tip whose top is the aim point, on a thin dark stalk down to the gun (item 27)
		local pw = I.Post or 0.022
		local tip = math.min(I.PostHeight or Config.IronPostHeight, S - base)
		add(V(pw, tip, pw), V(0, S - tip / 2, fz), "accent", "Neon", Color3.fromRGB(255, 120, 40))
		if S - tip - base > 0.005 then add(V(pw, S - tip - base, pw), V(0, (S - tip + base) / 2, fz), "dark") end
	end
	model:SetAttribute("SightY", sightY)
	model:SetAttribute("WeaponId", weaponId) -- other clients use it to find where the left hand goes (Config HandL)

	-- barrel
	local muzzle = w.Muzzle
	if has("Barrel") and attach.Barrel == "Suppressor" then
		add(V(0.17, 0.17, 0.75), muzzle + V(0, 0, -0.3), "dark", "Metal", nil, "Cyl")
		add(V(0.19, 0.19, 0.05), muzzle + V(0, 0, -0.66), "dark", "Metal", nil, "Cyl")
		muzzle = muzzle + V(0, 0, -0.7)
	elseif has("Barrel") and attach.Barrel == "Compensator" then
		add(V(0.18, 0.18, 0.22), muzzle + V(0, 0, -0.05), "accent", nil, nil, "Cyl")
		add(V(0.19, 0.03, 0.04), muzzle + V(0, 0.02, -0.08), "dark")
	end

	-- grip
	if has("Grip") and w.GripPos then
		if attach.Grip == "VertGrip" then
			add(V(0.13, 0.13, 0.38), w.GripPos, "dark", nil, nil, "Cyl", V(90, 0, 0))
			add(V(0.12, 0.05, 0.16), w.GripPos + V(0, 0.19, 0), "dark")
		elseif attach.Grip == "AngledGrip" then add(V(0.14, 0.14, 0.45), w.GripPos + V(0, 0.08, -0.15), "accent", nil, nil, nil, V(-20, 0, 0)) end
	end

	-- magazine
	if has("Mag") and w.MagPos then
		if attach.Mag == "ExtMag" then add(V(0.18, 0.3, 0.3), w.MagPos + V(0, -0.1, 0), "accent")
		elseif attach.Mag == "FastMag" then add(V(0.19, 0.1, 0.3), w.MagPos + V(0, 0.25, 0), "accent", "Neon", Color3.fromRGB(255, 140, 20)) end
	end

	local att = Instance.new("Attachment")
	att.Name = "Muzzle"; att.Position = muzzle; att.Parent = body
	model:SetAttribute("MuzzleZ", muzzle.Z)
	return model
end

-- First-person arms for the viewmodel (anchored, same space as the gun, call right after Build)
function GunBuilder.AddArms(model, weaponId, skinColor)
	local w = Config.Weapons[weaponId]
	local sleeve = Color3.fromRGB(46, 52, 68)
	local function arm(hand, elbowOff)
		local elbow = hand + elbowOff
		local dir = (elbow - hand).Unit
		local len = (elbow - hand).Magnitude
		local fore = 0.8
		local function seg(size, dist, color, mat)
			local p = newPart(size, color, mat, true, "arm")
			p.CFrame = CFrame.lookAt(hand + dir * dist, hand)
			p.Parent = model
		end
		seg(Vector3.new(0.3, 0.3, 0.35), 0, skinColor, Enum.Material.SmoothPlastic)
		seg(Vector3.new(0.3, 0.3, fore), fore / 2, skinColor, Enum.Material.SmoothPlastic)
		seg(Vector3.new(0.38, 0.38, len - fore), fore + (len - fore) / 2, sleeve, Enum.Material.Fabric)
	end
	if w.HandR then arm(w.HandR, Vector3.new(0.55, -0.9, 1.9)) end
	if w.HandL then arm(w.HandL, Vector3.new(-0.75, -0.8, 1.7)) end
end

-- Third-person gun: weld the gun to the right hand (R15). Each client raises the arms to hold it
-- (ClientModules/Poses, Config.GunArmPose); R15 joints no longer allow C0 edits.
function GunBuilder.AttachToCharacter(char, model)
	local hand = char:FindFirstChild("RightHand")
	if not hand or not model.PrimaryPart then model:Destroy() return end
	model.Name = "WorldGun"
	-- size of the gun other players see (Config.GunHold.WorldScale, item 25)
	local H = Config.GunHold
	local s = H.WorldScale or 1
	if s ~= 1 then model:ScaleTo(s) end
	model.Parent = char
	-- the right hand holds the pistol grip from the side, fingers forward (item 25; it used to sit on top of the
	-- receiver, so the hand looked like it came over the gun). Spot = the gun's HandR plus GunHold.RightGripOffset.
	local def = Config.Weapons[model:GetAttribute("WeaponId") or ""]
	local grip = ((def and def.HandR or Vector3.new(0, -0.2, 0.5)) + (H.RightGripOffset or Vector3.zero)) * s
	local wd = Instance.new("Weld")
	wd.Part0 = hand; wd.Part1 = model.PrimaryPart
	wd.C0 = CFrame.Angles(math.rad(-90), 0, 0) * CFrame.new(-grip)
	wd.Parent = model.PrimaryPart
end

-- Muzzle flash (fix-list item 18, values in Config.MuzzleFlash): a flame, a four-point star and a short burst of
-- light. cf is the muzzle, pointing the way the gun points (-Z). It removes itself after `life` seconds.
function GunBuilder.MuzzleFlash(cf, scale, parent, life)
	local F = Config.MuzzleFlash
	scale = (scale or 1) * F.Size
	if not F.Enabled or scale <= 0 then return nil end
	local m = Instance.new("Model"); m.Name = "MuzzleFlash"
	local base = cf * CFrame.Angles(0, 0, math.random() * math.pi * 2) -- turn the star a little each shot
	local flame = newPart(V(0.8, 0.32, 0.32) * scale, F.Color, Enum.Material.Neon, true, "Flame", "Cyl")
	flame.CFrame = base * CFrame.new(0, 0, -0.4 * scale) * CFrame.Angles(0, math.rad(90), 0) -- cylinders run along X
	flame.Transparency = 0.1
	flame.Parent = m
	for i = 0, 3 do
		local tip = newPart(V(0.06, 0.5, 0.06) * scale, F.TipColor, Enum.Material.Neon, true, "Tip")
		tip.CFrame = base * CFrame.Angles(0, 0, i * math.pi / 2) * CFrame.new(0, 0.22 * scale, -0.12 * scale) * CFrame.Angles(math.rad(-30), 0, 0)
		tip.Parent = m
	end
	if F.LightBrightness > 0 then
		local light = Instance.new("PointLight")
		light.Color = F.Color; light.Brightness = F.LightBrightness; light.Range = F.LightRange * math.min(scale, 1.5)
		light.Parent = flame
	end
	m.Parent = parent
	game:GetService("Debris"):AddItem(m, life or F.Time)
	return m
end

return GunBuilder
