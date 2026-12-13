-- Builds a gun model procedurally from Config (no assets needed). Skins and attachments change how it looks.
local Config = require(script.Parent.Config)
local V = Vector3.new
local GunBuilder = {}

local function newPart(size, color, material, anchored, name)
	local p = Instance.new("Part")
	p.Name = name; p.Size = size; p.Color = color; p.Material = material; p.Anchored = anchored
	p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; p.CastShadow = false; p.Massless = true
	p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
	return p
end

function GunBuilder.Build(weaponId, skinId, attach, anchored)
	local w = Config.Weapons[weaponId]
	local skin = Config.Skins[skinId] or Config.Skins.Default
	attach = attach or {}
	local model = Instance.new("Model")
	model.Name = "Gun"
	local body

	local function add(size, off, role, matOverride, colorOverride)
		local color = colorOverride or (role == "accent" and skin.Accent) or (role == "dark" and skin.Dark) or skin.Main
		local matName = matOverride or (role == "accent" and (skin.AccentMaterial or skin.Material)) or skin.Material
		local p = newPart(size, color, Enum.Material[matName], anchored, role)
		p.CFrame = CFrame.new(off)
		p.Parent = model
		if not body then
			body = p
			model.PrimaryPart = p
		elseif not anchored then
			local wd = Instance.new("Weld")
			wd.Part0 = body; wd.Part1 = p; wd.C0 = CFrame.new(off); wd.Parent = p
		end
		return p
	end
	local function has(cat) return table.find(w.Categories, cat) ~= nil end

	for _, d in w.Parts do add(d[1], d[2], d[3]) end

	-- optics
	local rail = w.Rail
	if has("Optic") and attach.Optic == "RedDot" then
		add(V(0.18, 0.1, 0.3), rail + V(0, 0.05, 0), "dark")
		add(V(0.16, 0.09, 0.02), rail + V(0, 0.13, -0.12), "dark", "Glass", Color3.fromRGB(255, 60, 60))
	elseif has("Optic") and attach.Optic == "Scope4x" then
		add(V(0.18, 0.18, 0.8), rail + V(0, 0.14, 0), "dark", "Metal")
		add(V(0.14, 0.14, 0.04), rail + V(0, 0.14, -0.41), "dark", "Neon", Color3.fromRGB(80, 160, 255))
	elseif has("Optic") then
		add(V(0.06, 0.1, 0.06), rail + V(0, 0.05, 0.55), "dark")
		add(V(0.04, 0.12, 0.04), rail + V(0, 0.06, w.Muzzle.Z + 0.35), "dark")
	end

	-- barrel
	local muzzle = w.Muzzle
	if has("Barrel") and attach.Barrel == "Suppressor" then
		add(V(0.17, 0.17, 0.75), muzzle + V(0, 0, -0.3), "dark", "Metal")
		muzzle = muzzle + V(0, 0, -0.7)
	elseif has("Barrel") and attach.Barrel == "Compensator" then
		add(V(0.2, 0.2, 0.22), muzzle + V(0, 0, -0.05), "accent")
	end

	-- grip
	if has("Grip") and w.GripPos then
		if attach.Grip == "VertGrip" then add(V(0.14, 0.4, 0.14), w.GripPos, "dark")
		elseif attach.Grip == "AngledGrip" then add(V(0.14, 0.14, 0.45), w.GripPos + V(0, 0.05, -0.15), "accent") end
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

-- Third-person gun: raise the right arm and weld the gun to the hand (R15).
function GunBuilder.AttachToCharacter(char, model)
	local hand = char:FindFirstChild("RightHand")
	local upper = char:FindFirstChild("RightUpperArm")
	if not hand or not model.PrimaryPart then model:Destroy() return end
	local shoulder = upper and upper:FindFirstChild("RightShoulder")
	if shoulder and not char:GetAttribute("ArmRaised") then
		char:SetAttribute("ArmRaised", true)
		shoulder.C0 = shoulder.C0 * CFrame.Angles(math.rad(85), 0, 0)
	end
	model.Name = "WorldGun"
	model.Parent = char
	local wd = Instance.new("Weld")
	wd.Part0 = hand; wd.Part1 = model.PrimaryPart
	wd.C0 = CFrame.new(0, -0.5, 0.1) * CFrame.Angles(math.rad(-90), 0, 0)
	wd.Parent = model.PrimaryPart
end

return GunBuilder
