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
	bb.Size = UDim2.fromOffset(300, 60); bb.StudsOffset = V(0, 8, 0); bb.AlwaysOnTop = false
	bb.MaxDistance = 160 -- only inside the lobby (it used to show in the sky over every match map)
	bb.Parent = core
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
	-- signs mounted on the pillars, facing the middle (fix-list item 6; the old big sign hid behind two pillars)
	local function sign(pos, size, lines, colors)
		local p = part(size, pos, C(30, 34, 54), M.Metal)
		p.CFrame = CFrame.lookAt(o + pos, o + V(0, pos.Y, 0))
		local gui = Instance.new("SurfaceGui")
		gui.Face = Enum.NormalId.Front; gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud; gui.PixelsPerStud = 30; gui.Parent = p
		for i, text in lines do
			local t = Instance.new("TextLabel")
			t.Size = UDim2.fromScale(0.92, 0.9 / #lines); t.Position = UDim2.fromScale(0.04, 0.05 + (i - 1) * 0.9 / #lines)
			t.BackgroundTransparency = 1; t.Text = text; t.TextScaled = true
			t.Font = i == 1 and Enum.Font.GothamBlack or Enum.Font.GothamBold
			t.TextColor3 = colors[i] or C(225, 230, 250); t.Parent = gui
		end
		for _, dy in {size.Y / 2 + 0.3, -size.Y / 2 - 0.3} do -- glowing trim above and below
			local bar = neonBar(V(size.X + 0.4, 0.5, 0.5), pos)
			bar.CFrame = p.CFrame * CFrame.new(0, dy, 0)
		end
		return p
	end
	local function onPillar(i, y, size, lines, colors)
		local a = i / 8 * math.pi * 2 + 0.39
		local r = 80 - 2.5 - size.Z / 2 -- on the pillar's inner face
		return sign(V(math.cos(a) * r, y, math.sin(a) * r), size, lines, colors)
	end
	onPillar(5, 20, V(22, 11, 0.8), {Config.GameName, "FREE FOR ALL"}, {C(255, 190, 40), C(0, 230, 255)})
	onPillar(6, 20, V(22, 11, 0.8), {"BUILD YOUR LOADOUT", "Vote a map. Win the match.", "M = menu"}, {C(255, 190, 40)})
	onPillar(2, 12, V(12, 6, 0.6), {"OBBY", "this way!"}, {C(80, 255, 120)})
	onPillar(1, 12, V(12, 6, 0.6), {"OBBY", "this way!"}, {C(80, 255, 120)})
	for k, i in {3, 4, 7, 8} do -- banners on the pillars without signs
		local a = i / 8 * math.pi * 2 + 0.39
		local pos = V(math.cos(a) * 77.2, 17, math.sin(a) * 77.2)
		local b = part(V(5, 16, 0.3), pos, k % 2 == 0 and C(255, 170, 40) or C(40, 170, 255), M.Fabric)
		b.CFrame = CFrame.lookAt(o + pos, o + V(0, pos.Y, 0))
		local stripe = neonBar(V(5.2, 0.6, 0.4), pos)
		stripe.CFrame = b.CFrame * CFrame.new(0, 5, -0.1)
		local tip = part(V(3.5, 3.5, 0.3), pos, b.Color, M.Fabric, {CFrame = b.CFrame * CFrame.new(0, -8, 0) * CFrame.Angles(0, 0, math.rad(45))})
		tip.CanCollide = false
	end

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


	-- Obby (fix-list item 6): a rising course along the back corner while you wait. Green pads are checkpoints
	-- (step on the start pad to go back to your last one), the gold pad at the top is the finish.
	-- The client (ClientModules/Obby) handles touches, sounds and teleports; nothing here gives rewards.
	local course = Instance.new("Folder"); course.Name = "Obby"
	local function obPart(size, pos, color, mat, kind, index)
		local p = part(size, pos, color, mat or M.SmoothPlastic)
		if kind then p:SetAttribute("Obby", kind); p:SetAttribute("Index", index or 0) end
		p.Parent = course
		return p
	end
	local route = {} -- {x, z, width, depth}: along the back wall, then down the left wall
	for i = 0, 6 do table.insert(route, {-12 - i * 11.5, 88}) end
	for i = 1, 8 do table.insert(route, {-88, 88 - i * 11}) end
	local nCP = 0
	for i, r in route do
		local y = 1.5 + i * Config.ObbyStepHeight
		local pos = V(r[1], y, r[2])
		local last = i == #route
		if last then
			obPart(V(12, 1, 12), pos, C(255, 200, 40), M.Neon, "Finish")
			local cup = part(V(1.6, 3, 1.6), pos + V(0, 2, 0), C(255, 210, 60), M.Metal, {CanCollide = false})
			cup.Parent = course
		elseif i % 5 == 0 then
			nCP += 1
			obPart(V(7, 1, 7), pos, C(60, 230, 110), M.Neon, "Checkpoint", nCP)
		else
			local hue = (i / #route) * 0.8
			local narrow = i % 3 == 2 -- every third pad is a thin beam
			local size = narrow and (i <= 7 and V(9, 1, 2) or V(2, 1, 9)) or V(5, 1, 5)
			obPart(size, pos, Color3.fromHSV(hue, 0.55, 1), M.SmoothPlastic, "Step", i)
		end
	end
	-- start pad and arch
	obPart(V(10, 0.6, 8), V(-2, 0.6, 88), C(60, 230, 110), M.Neon, "Start", 0)
	part(V(1.5, 12, 1.5), V(-8, 6.3, 92), C(70, 78, 112), M.Metal).Parent = course
	part(V(1.5, 12, 1.5), V(4, 6.3, 92), C(70, 78, 112), M.Metal).Parent = course
	local arch = part(V(14, 3, 1.5), V(-2, 13.8, 92), C(30, 34, 54), M.Metal)
	arch.Parent = course
	local ag = Instance.new("SurfaceGui"); ag.Face = Enum.NormalId.Front; ag.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud; ag.PixelsPerStud = 30; ag.Parent = arch
	local at = Instance.new("TextLabel")
	at.Size = UDim2.fromScale(1, 1); at.BackgroundTransparency = 1; at.Text = "OBBY  >>"; at.TextScaled = true
	at.Font = Enum.Font.GothamBlack; at.TextColor3 = C(80, 255, 120); at.Parent = ag
	arch.CFrame = CFrame.lookAt(arch.Position, arch.Position + V(0, 0, -1)) -- text faces into the lobby
	course.Parent = f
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
