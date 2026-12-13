-- Bright, lively lobby: tiled floor, glowing podium with a holo core, orbiting cubes, light poles, benches, trees.
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local V, C, M = Vector3.new, Color3.fromRGB, Enum.Material

local Lobby = {}

function Lobby.Build()
	local o = Config.LobbyCenter
	local f = Instance.new("Folder")
	f.Name = "Lobby"
	local neons, spinners, orbiters = {}, {}, {}

	local function part(size, pos, color, mat, props)
		local p = Instance.new("Part")
		p.Anchored = true; p.Size = size; p.Position = o + pos; p.Color = color; p.Material = mat or M.SmoothPlastic
		p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
		for k, v in props or {} do p[k] = v end
		p.Parent = f
		return p
	end
	local function disc(diam, h, pos, color, mat, props)
		props = props or {}
		props.Shape = Enum.PartType.Cylinder
		props.Orientation = V(0, 0, 90)
		return part(V(h, diam, diam), pos, color, mat, props)
	end
	local function neon(p, light)
		p.Material = M.Neon; p.CanCollide = false
		p:SetAttribute("Off", (#neons % 8) / 16)
		table.insert(neons, p)
		if light then
			local l = Instance.new("PointLight")
			l.Range = light * Config.LobbyLightRangeScale; l.Brightness = Config.LobbyLightBrightness; l.Color = C(0, 255, 255); l.Parent = p
		end
		return p
	end
	local function neonBar(size, pos, light) return neon(part(size, pos, C(0, 255, 255)), light) end

	-- floor: light tiles so the lobby reads bright and clean
	part(V(194, 2, 194), V(0, -1, 0), C(70, 76, 104), M.Concrete)
	for ix = -5, 5 do
		for iz = -5, 5 do
			part(V(15.4, 0.3, 15.4), V(ix * 16, 0.15, iz * 16), (ix + iz) % 2 == 0 and C(120, 130, 175) or C(96, 106, 148), M.SmoothPlastic)
		end
	end
	for _, s in {-1, 1} do
		neonBar(V(190, 0.6, 0.8), V(0, 0.4, s * 95)); neonBar(V(0.8, 0.6, 190), V(s * 95, 0.4, 0))
		neonBar(V(130, 0.5, 0.6), V(0, 0.45, s * 56)); neonBar(V(0.6, 0.5, 130), V(s * 56, 0.45, 0))
	end

	-- podium + holo core
	disc(46, 2, V(0, 1, 0), C(60, 66, 94), M.Metal)
	disc(36, 2, V(0, 3, 0), C(150, 160, 205), M.Metal)
	neon(disc(38, 0.5, V(0, 2.1, 0), C(0, 255, 255), M.Neon), 40)
	local core = part(V(7, 7, 7), V(0, 16, 0), C(0, 255, 255), M.Neon, {Shape = Enum.PartType.Ball, CanCollide = false, Transparency = 0.3})
	neon(core, 70)
	local em = Instance.new("ParticleEmitter")
	em.Rate = 25; em.Lifetime = NumberRange.new(1.5, 2.5); em.Speed = NumberRange.new(2, 5); em.SpreadAngle = Vector2.new(180, 180)
	em.Size = NumberSequence.new(0.5, 0); em.LightEmission = 1; em.Color = ColorSequence.new(C(120, 255, 255)); em.Parent = core
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(300, 60); bb.StudsOffset = V(0, 8, 0); bb.AlwaysOnTop = false; bb.Parent = core
	local bt = Instance.new("TextLabel")
	bt.Size = UDim2.fromScale(1, 1); bt.BackgroundTransparency = 1; bt.Text = "LOADOUT  -  SHOP  -  VOTE"
	bt.TextScaled = true; bt.Font = Enum.Font.GothamBlack; bt.TextColor3 = C(255, 255, 255); bt.TextStrokeTransparency = 0.4; bt.Parent = bb
	for i, tilt in {0, 1.05, 2.1} do
		local r = neon(disc(15 + i * 3, 0.35, V(0, 16, 0), C(0, 255, 255), M.Neon))
		table.insert(spinners, {part = r, tilt = tilt, speed = 0.6 + i * 0.3})
	end
	for i = 1, 10 do
		local c = neon(part(V(1.4, 1.4, 1.4), V(0, 18, 0), C(255, 0, 200)))
		table.insert(orbiters, {part = c, a = i / 10 * math.pi * 2})
	end

	-- raised stage under the billboard
	part(V(104, 1.5, 28), V(0, 0.75, -66), C(80, 88, 124), M.Metal)
	part(V(88, 1.5, 18), V(0, 2.25, -70), C(100, 110, 150), M.Metal)
	neonBar(V(104, 0.4, 0.5), V(0, 1.6, -52)); neonBar(V(88, 0.4, 0.5), V(0, 3.1, -61))
	local sign = part(V(70, 26, 2), V(0, 28, -84), C(30, 34, 54), M.Metal)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back; gui.Parent = sign
	local t1 = Instance.new("TextLabel")
	t1.Size = UDim2.fromScale(1, 0.65); t1.BackgroundTransparency = 1; t1.Text = Config.GameName
	t1.TextScaled = true; t1.Font = Enum.Font.GothamBlack; t1.TextColor3 = C(255, 190, 40); t1.Parent = gui
	local t2 = Instance.new("TextLabel")
	t2.Size = UDim2.fromScale(1, 0.25); t2.Position = UDim2.fromScale(0, 0.68); t2.BackgroundTransparency = 1
	t2.Text = "Build your loadout. Vote a map. Win the match."; t2.TextScaled = true
	t2.Font = Enum.Font.GothamBold; t2.TextColor3 = C(225, 230, 250); t2.Parent = gui
	neonBar(V(72, 0.8, 0.8), V(0, 41.4, -84), 50); neonBar(V(72, 0.8, 0.8), V(0, 14.6, -84))

	-- pillars, light poles, benches, planters
	for i = 1, 8 do
		local a = i / 8 * math.pi * 2 + 0.39
		local x, z = math.cos(a) * 80, math.sin(a) * 80
		disc(5, 30, V(x, 15, z), C(70, 78, 112), M.Metal)
		neonBar(V(5.4, 1, 5.4), V(x, 30, z), 60)
	end
	for i = 1, 8 do
		local a = i / 8 * math.pi * 2
		local x, z = math.cos(a) * 62, math.sin(a) * 62
		disc(0.9, 14, V(x, 7, z), C(60, 66, 90), M.Metal)
		local lamp = part(V(2, 2, 2), V(x, 15, z), C(255, 240, 200), M.Neon, {Shape = Enum.PartType.Ball, CanCollide = false})
		local l = Instance.new("PointLight"); l.Range = 55 * Config.LobbyLightRangeScale; l.Brightness = Config.LobbyLightBrightness; l.Color = C(255, 235, 200); l.Parent = lamp
	end
	for i = 1, 8 do
		local a = i / 8 * math.pi * 2 + 0.39
		local x, z = math.cos(a) * 52, math.sin(a) * 52
		local ori = V(0, -math.deg(a) + 90, 0)
		part(V(8, 1, 2.6), V(x, 1.7, z), C(55, 62, 92), M.Metal, {Orientation = ori})
		part(V(6, 1.2, 1.6), V(x, 0.6, z), C(40, 44, 66), M.Metal, {Orientation = ori})
		neon(part(V(8, 0.2, 0.3), V(x, 2.3, z), C(0, 255, 255), M.Neon, {Orientation = ori}))
	end
	for _, p in {{-72, -44}, {72, -44}, {-72, 44}, {72, 44}} do
		part(V(14, 1.5, 14), V(p[1], 0.75, p[2]), C(60, 66, 94), M.Metal)
		disc(1.8, 9, V(p[1], 6, p[2]), C(110, 78, 50), M.Wood)
		part(V(11, 11, 11), V(p[1], 15, p[2]), C(50, 200, 160), M.SmoothPlastic, {Shape = Enum.PartType.Ball})
		part(V(7, 7, 7), V(p[1] + 4, 11, p[2] + 2), C(70, 220, 175), M.SmoothPlastic, {Shape = Enum.PartType.Ball})
	end

	-- invisible containment
	for _, s in {-1, 1} do
		part(V(198, 120, 2), V(0, 60, s * 98), C(0, 0, 0), M.SmoothPlastic, {Transparency = 1})
		part(V(2, 120, 198), V(s * 98, 60, 0), C(0, 0, 0), M.SmoothPlastic, {Transparency = 1})
	end
	part(V(198, 2, 198), V(0, 120, 0), C(0, 0, 0), M.SmoothPlastic, {Transparency = 1})

	f.Parent = workspace

	task.spawn(function()
		local t, h, n = 0, 0, 0
		while f.Parent do
			t += 0.05; n += 1
			if n % 3 == 0 then
				h = (h + 0.006) % 1
				for _, p in neons do
					local col = Color3.fromHSV((h + p:GetAttribute("Off")) % 1, 0.85, 1)
					p.Color = col
					local l = p:FindFirstChildOfClass("PointLight")
					if l then l.Color = col end
				end
			end
			for _, s in spinners do
				s.part.CFrame = CFrame.new(o + V(0, 16, 0)) * CFrame.Angles(0, t * s.speed, 0) * CFrame.Angles(s.tilt, 0, math.rad(90))
			end
			for _, ob in orbiters do
				local a = ob.a + t * 0.6
				ob.part.CFrame = CFrame.new(o + V(math.cos(a) * 14, 18 + math.sin(t * 2 + ob.a) * 1.5, math.sin(a) * 14)) * CFrame.Angles(t, t, 0)
			end
			task.wait(0.05)
		end
	end)

	local spawns = {}
	for i = 1, 12 do
		local a = i / 12 * math.pi * 2
		table.insert(spawns, o + V(math.cos(a) * 40, 3.5, math.sin(a) * 40))
	end
	return f, spawns
end

return Lobby
