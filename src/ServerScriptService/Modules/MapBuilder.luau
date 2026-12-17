-- Six procedurally generated maps (no assets required).
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local V, C, M = Vector3.new, Color3.fromRGB, Enum.Material

local MapBuilder = {}
-- true only while MapBuilder.Build runs: terrain is written then. The vote-card preview builds the same maps but
-- must not touch workspace terrain, so terrain helpers fall back to plain parts there.
local liveBuild = false

local function part(parent, size, cf, color, mat, props)
	local p = Instance.new("Part")
	p.Anchored = true; p.Size = size; p.CFrame = cf; p.Color = color
	p.Material = mat or M.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props or {} do p[k] = v end
	p.Parent = parent
	return p
end

local function kit(o, folder)
	local k = {Spawns = {}}
	function k.box(x, z, sx, sy, sz, color, mat, yaw, y0)
		y0 = y0 or 0
		return part(folder, V(sx, sy, sz), CFrame.new(o.X + x, o.Y + y0 + sy / 2, o.Z + z) * CFrame.Angles(0, yaw or 0, 0), color, mat)
	end
	-- plank ramp starting at (x,z) [height y0] and rising toward the direction of `yaw`
	function k.ramp(x, z, width, run, rise, yaw, color, mat, y0)
		local len = math.sqrt(run * run + rise * rise)
		local ang = math.atan2(rise, run)
		local cf = CFrame.new(o.X + x, o.Y + (y0 or 0), o.Z + z) * CFrame.Angles(0, yaw, 0) * CFrame.new(0, rise / 2, -run / 2) * CFrame.Angles(ang, 0, 0)
		return part(folder, V(width, 1, len), cf, color, mat)
	end
	function k.neon(x, y, z, sx, sy, sz, color)
		return part(folder, V(sx, sy, sz), CFrame.new(o.X + x, o.Y + y, o.Z + z), color, M.Neon, {CanCollide = false})
	end
	function k.cyl(x, z, h, d, color, mat, y0)
		return part(folder, V(h, d, d), CFrame.new(o.X + x, o.Y + (y0 or 0) + h / 2, o.Z + z) * CFrame.Angles(0, 0, math.rad(90)), color, mat, {Shape = Enum.PartType.Cylinder})
	end
	function k.ball(x, y, z, d, color, mat, collide)
		return part(folder, V(d, d, d), CFrame.new(o.X + x, o.Y + y, o.Z + z), color, mat, {Shape = Enum.PartType.Ball, CanCollide = collide ~= false})
	end
	function k.lamp(x, y, z, color, range, brightness)
		local p = part(folder, V(1.2, 1.2, 1.2), CFrame.new(o.X + x, o.Y + y, o.Z + z), color, M.Neon, {Shape = Enum.PartType.Ball, CanCollide = false})
		local l = Instance.new("PointLight")
		l.Color = color; l.Range = range or 30; l.Brightness = brightness or 1.5; l.Parent = p
		return p
	end
	function k.post(x, z, h, color)
		k.cyl(x, z, h, 0.8, C(50, 54, 64), M.Metal)
		k.lamp(x, h + 0.6, z, color or C(255, 220, 150), 38, 2)
	end
	-- a ball of tree leaves (item 32): solid (Config.Trees.SolidLeaves) so nobody can hide with their head inside it,
	-- and tagged "Leaves" so Movement slides anyone standing on top back off
	function k.leaves(x, y, z, d, color)
		local b = k.ball(x, y, z, d, color, M.Grass, Config.Trees.SolidLeaves == true)
		b:SetAttribute("Leaves", true)
		return b
	end
	function k.tree(x, z, s, trunk, leaf)
		s = s or 1
		k.cyl(x, z, 10 * s, 2 * s, trunk or C(100, 70, 40), M.Wood)
		k.leaves(x, 14 * s, z, 12 * s, leaf or C(60, 140, 60))
		k.leaves(x + 3 * s, 11 * s, z + 1, 8 * s, leaf or C(50, 125, 55))
		k.leaves(x - 3 * s, 12 * s, z - 2, 8 * s, leaf or C(70, 150, 65))
	end
	function k.pine(x, z, s)
		s = s or 1
		k.cyl(x, z, 4 * s, 1.6 * s, C(90, 62, 40), M.Wood)
		local g = C(40, 98, 70)
		k.box(x, z, 10 * s, 3 * s, 10 * s, g, M.Grass, 0, 3 * s)
		k.box(x, z, 7.5 * s, 3 * s, 7.5 * s, g, M.Grass, 0, 6 * s)
		k.box(x, z, 5 * s, 3 * s, 5 * s, g, M.Grass, 0, 9 * s)
		k.box(x, z, 2.6 * s, 3 * s, 2.6 * s, C(240, 245, 250), M.Snow, 0, 12 * s)
	end
	function k.barrel(x, z, color)
		k.cyl(x, z, 3.4, 2.4, color or C(190, 70, 40), M.Metal)
		k.cyl(x, z, 0.4, 2.5, C(30, 30, 34), M.Metal, 1.5)
	end
	function k.arena(size, wallH, floorColor, floorMat, wallColor, wallMat)
		if floorColor then part(folder, V(size, 2, size), CFrame.new(o.X, o.Y - 1, o.Z), floorColor, floorMat) end
		local h = size / 2
		-- the walls go on below the ground (item 35): terrain dips at its edge, and the sky showed under them there
		local deep = liveBuild and Config.MapEdges.WallDepth or 0 -- not in the vote preview (no terrain there to hide it)
		k.box(0, -h - 1, size + 4, wallH + deep, 2, wallColor, wallMat, 0, -deep)
		k.box(0, h + 1, size + 4, wallH + deep, 2, wallColor, wallMat, 0, -deep)
		k.box(-h - 1, 0, 2, wallH + deep, size + 4, wallColor, wallMat, 0, -deep)
		k.box(h + 1, 0, 2, wallH + deep, size + 4, wallColor, wallMat, 0, -deep)
		part(folder, V(size + 4, 2, size + 4), CFrame.new(o.X, o.Y + wallH + 25, o.Z), wallColor, M.SmoothPlastic, {Transparency = 1})
	end
	-- Terrain ground (fix-list item 14 step 4). Flat terrain floor, top at ground level, covering the arena.
	-- In the vote preview it is a plain part instead (same colour), since previews can't hold terrain.
	function k.ground(size, mat, color, partMat)
		if not liveBuild then
			part(folder, V(size, 2, size), CFrame.new(o.X, o.Y - 1, o.Z), color, partMat or mat)
			return
		end
		workspace.Terrain:SetMaterialColor(mat, color)
		-- smooth terrain shows its surface about 2 studs above the filled block, so fill to -2 for a surface at 0
		workspace.Terrain:FillBlock(CFrame.new(o.X, o.Y - 6, o.Z), V(size, 8, size), mat)
		-- terrain is drawn in blocks, and while their detail loads (just after you spawn, or moving fast) thin cracks open
		-- between them and the sky showed through, often beside buildings (item 35). These ground-coloured sheets lie just
		-- under the surface to fill the cracks: one near the surface, one lower that reaches the walls where the ground dips.
		for _, sheet in {{size - 24, -1}, {size, -5}} do
			part(folder, V(sheet[1], 1, sheet[1]), CFrame.new(o.X, o.Y + sheet[2] - 0.5, o.Z), color, partMat or mat,
				{Name = "UnderGround", CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false})
		end
		-- some terrain sticks out past the border walls: an invisible strip along their outside (item 35) means anyone
		-- who gets over a wall dies there instead of standing on it. Same idea as Foundry's lava. Shots pass through it.
		local mid = size / 2 + 2.5 + 8 -- starts half a stud out from the walls' outer faces, 16 wide
		for _, s in {-1, 1} do
			for _, sz in {{V(size + 37, 18, 16), V(0, -3, s * mid)}, {V(16, 18, size + 37), V(s * mid, -3, 0)}} do
				local strip = part(folder, sz[1], CFrame.new(o + sz[2]), color, M.SmoothPlastic, {Name = "OutOfMap", Transparency = 1, CanCollide = false, CanQuery = false})
				strip.Touched:Connect(function(hit)
					local hum = hit.Parent and hit.Parent:FindFirstChildOfClass("Humanoid")
					if hum and hum.Health > 0 then hum.Health = 0 end
				end)
			end
		end
	end
	-- repaint a patch of the terrain floor (paths, roads, mud); a thin part in the preview
	function k.paint(x, z, sx, sz, mat, color)
		if not liveBuild then
			part(folder, V(sx, 0.2, sz), CFrame.new(o.X + x, o.Y + 0.1, o.Z + z), color, mat)
			return
		end
		workspace.Terrain:SetMaterialColor(mat, color)
		workspace.Terrain:FillBlock(CFrame.new(o.X + x, o.Y - 4, o.Z + z), V(sx, 4, sz), mat)
	end
	-- low banks of terrain along the inside of the arena walls (dunes, snow drifts, earth). Only the top of each
	-- buried ball shows. Skips spots near spawns so nobody spawns inside a bank. Call after all spawns are added.
	function k.banks(size, mat, rng, step, rMin, rMax, hMin, hMax, rockMat, rockEvery)
		if not liveBuild then return end
		local h = size / 2
		local n = 0
		for side = 1, 4 do
			for t = -h + step / 2, h - step / 2, step do
				local r = rng:NextNumber(rMin, rMax)
				local inset = r * 0.45
				local x, z
				if side == 1 then x, z = t, -h + inset elseif side == 2 then x, z = t, h - inset
				elseif side == 3 then x, z = -h + inset, t else x, z = h - inset, t end
				local clear = true
				for _, s in k.Spawns do
					if (V(s.X - o.X, 0, s.Z - o.Z) - V(x, 0, z)).Magnitude < r + 4 then clear = false break end
				end
				if clear then
					n += 1
					local cap = rng:NextNumber(hMin, hMax)
					local m = (rockMat and rockEvery and n % rockEvery == 0) and rockMat or mat
					workspace.Terrain:FillBall(V(o.X + x, o.Y + cap - r - 2, o.Z + z), r, m)
				end
			end
		end
	end
	function k.ringSpawns(radius, count, y)
		for i = 1, count do
			local a = (i / count) * math.pi * 2
			table.insert(k.Spawns, V(o.X + math.cos(a) * radius, o.Y + (y or 3), o.Z + math.sin(a) * radius))
		end
	end
	function k.spawn(x, z, y)
		table.insert(k.Spawns, V(o.X + x, o.Y + (y or 3), o.Z + z))
	end
	-- straight wall centred at (x,z), running along "x" or "z". holes = {{offset along wall, width, bottom, height}}
	-- for doors and windows; the pieces around each hole are built so the hole stays open.
	function k.wall(x, z, axis, len, h, t, holes, color, mat, y0)
		y0 = y0 or 0
		local list = table.clone(holes or {})
		table.sort(list, function(a, b) return a[1] < b[1] end)
		local function seg(a, b, bottom, top)
			if b - a < 0.05 or top - bottom < 0.05 then return end
			local mid, l = (a + b) / 2, b - a
			if axis == "x" then k.box(x + mid, z, l, top - bottom, t, color, mat, 0, y0 + bottom)
			else k.box(x, z + mid, t, top - bottom, l, color, mat, 0, y0 + bottom) end
		end
		local cur = -len / 2
		for _, hl in list do
			local a, b = hl[1] - hl[2] / 2, hl[1] + hl[2] / 2
			seg(cur, a, 0, h)
			seg(a, b, 0, hl[3])
			seg(a, b, hl[3] + hl[4], h)
			cur = b
		end
		seg(cur, len / 2, 0, h)
	end
	-- floor slab whose top is at `level`, with an optional rectangular hole {x0, x1, z0, z1} (stairwell)
	function k.slab(cx, cz, w, d, level, hole, color, mat)
		local x0, x1, z0, z1 = cx - w / 2, cx + w / 2, cz - d / 2, cz + d / 2
		local function piece(ax, bx, az, bz)
			if bx - ax > 0.05 and bz - az > 0.05 then k.box((ax + bx) / 2, (az + bz) / 2, bx - ax, 1, bz - az, color, mat, 0, level - 1) end
		end
		if not hole then piece(x0, x1, z0, z1) return end
		piece(x0, hole[1], z0, z1)
		piece(hole[2], x1, z0, z1)
		piece(hole[1], hole[2], z0, hole[3])
		piece(hole[1], hole[2], hole[4], z1)
	end
	-- enterable building, w along X and d along Z. opts: floors, fh (floor height), color, mat, trim, trimMat,
	-- floorColor, floorMat, stairColor, stairMat,
	-- doors = {N = {offsets}, S = ..., E = ..., W = ...} (N is the -Z side). Every wall gets windows where there's room,
	-- the roof has a waist-high parapet, and ramps climb along the inside walls through each floor to the roof.
	function k.house(cx, cz, w, d, opts)
		local floors, fh, t = opts.floors or 1, opts.fh or 11, 1
		local col, mat, trim = opts.color, opts.mat or M.Brick, opts.trim or C(120, 84, 54)
		local trimMat = opts.trimMat or M.Wood
		local doors = opts.doors or {}
		local DW, DH, WW, WB, WH = 5, 8, 3.5, 4.5, 3
		local inset = Config.MapEdges.SlabInset -- floors stop just short of the outer wall faces, or the two flicker (item 35)
		k.box(cx, cz, w - 2 * inset, 0.4, d - 2 * inset, opts.floorColor or C(150, 110, 76), opts.floorMat or M.WoodPlanks)
		local sides = {
			N = {cx, cz - d / 2 + t / 2, "x", w}, S = {cx, cz + d / 2 - t / 2, "x", w},
			W = {cx - w / 2 + t / 2, cz, "z", d - 2 * t}, E = {cx + w / 2 - t / 2, cz, "z", d - 2 * t},
		}
		for i = 0, floors - 1 do
			for name, s in sides do
				local holes = {}
				if i == 0 then for _, off in doors[name] or {} do table.insert(holes, {off, DW, 0, DH}) end end
				local len = s[4]
				for off = -len / 2 + 4, len / 2 - 4, 7 do
					local clear = true
					for _, hl in holes do if math.abs(hl[1] - off) < (hl[2] + WW) / 2 + 1 then clear = false end end
					if clear then table.insert(holes, {off, WW, WB, WH}) end
				end
				k.wall(s[1], s[2], s[3], len, fh, t, holes, col, mat, i * fh)
			end
			local ty = (i + 1) * fh - 0.3 -- trim band between floors: four strips on the outside of the walls
			k.box(cx, cz - d / 2 - 0.15, w + 0.6, 0.6, 0.3, trim, trimMat, 0, ty); k.box(cx, cz + d / 2 + 0.15, w + 0.6, 0.6, 0.3, trim, trimMat, 0, ty)
			k.box(cx - w / 2 - 0.15, cz, 0.3, 0.6, d, trim, trimMat, 0, ty); k.box(cx + w / 2 + 0.15, cz, 0.3, 0.6, d, trim, trimMat, 0, ty)
		end
		-- stair ramps: alternate west/east inner strips so a ramp never runs under the next one
		local innerD = d - 2 * t
		local zStart = cz - d / 2 + t + 2.5 -- small landing between the back wall and the foot of each ramp
		local run = math.min(innerD - 3.5, fh * 1.6)
		local SW, HW = 5, 6.5 -- ramp width; stairwell hole is wider so shoulders clear the floor above
		for i = 0, floors - 1 do
			local west = i % 2 == 0
			local edge = west and (cx - w / 2 + t) or (cx + w / 2 - t)
			local dir = west and 1 or -1
			k.ramp(edge + dir * SW / 2, zStart, SW, run, fh, math.pi, opts.stairColor or C(130, 92, 58), opts.stairMat or M.WoodPlanks, i * fh)
			local hx0, hx1 = math.min(edge, edge + dir * HW), math.max(edge, edge + dir * HW)
			-- (the hole runs a hair into the wall it touches, so the strip left inside that wall doesn't flicker either)
			k.slab(cx, cz, w - 2 * inset, d - 2 * inset, (i + 1) * fh, {west and hx0 - inset or hx0, west and hx1 or hx1 + inset, zStart - 0.5, zStart + run + 0.5}, col, M.Concrete)
			-- over the last few studs the floor closes in to meet the ramp edge, so you step off sideways without a gap
			local fx0, fx1 = math.min(edge + dir * SW, edge + dir * HW), math.max(edge + dir * SW, edge + dir * HW)
			local fz0, fz1 = zStart + run - 3, zStart + run + 0.5
			k.box((fx0 + fx1) / 2, (fz0 + fz1) / 2, fx1 - fx0, 1, fz1 - fz0, col, M.Concrete, 0, (i + 1) * fh - 1)
		end
		local H = floors * fh
		for _, s in sides do k.wall(s[1], s[2], s[3], s[4], 3, t, nil, col, mat, H) end -- roof parapet
	end
	-- railway boxcar you can walk through (doors on both long sides)
	function k.boxcar(x, z, len, color)
		for _, dx in {-len / 2 + 4, len / 2 - 4} do k.box(x + dx, z, 5, 1.5, 7, C(40, 38, 36), M.Metal) end
		k.box(x, z, len, 0.8, 9, C(70, 60, 50), M.Metal, 0, 1.5)
		local y0 = 2.3
		k.wall(x, z - 4, "x", len, 8, 1, {{0, 6, 0, 7}}, color, M.CorrodedMetal, y0)
		k.wall(x, z + 4, "x", len, 8, 1, {{0, 6, 0, 7}}, color, M.CorrodedMetal, y0)
		k.box(x - len / 2 + 0.5, z, 1, 8, 7, color, M.CorrodedMetal, 0, y0)
		k.box(x + len / 2 - 0.5, z, 1, 8, 7, color, M.CorrodedMetal, 0, y0)
		k.box(x, z, len + 0.6, 0.6, 9.6, C(80, 70, 62), M.Metal, 0, y0 + 8)
		k.box(x, z - 5.2, 6, 1.1, 2, C(80, 70, 62), M.Metal) -- step up to each door
		k.box(x, z + 5.2, 6, 1.1, 2, C(80, 70, 62), M.Metal)
	end
	-- storage tank with bands and a domed top
	function k.tank(x, z, d, h, color)
		k.cyl(x, z, h, d, color, M.Metal)
		for _, y in {h * 0.3, h * 0.7} do k.cyl(x, z, 0.5, d + 0.3, C(60, 60, 66), M.Metal, y) end
		part(folder, V(d * 0.95, d * 0.3, d * 0.95), CFrame.new(o.X + x, o.Y + h, o.Z + z), color, M.Metal, {Shape = Enum.PartType.Ball})
	end
	-- horizontal pipe between two points on the same X or Z line, centre at height y
	function k.pipe(x1, z1, x2, z2, y, d, color)
		local len = math.max(math.abs(x2 - x1), math.abs(z2 - z1))
		local yaw = (x1 == x2) and math.rad(90) or 0
		return part(folder, V(len, d, d), CFrame.new(o.X + (x1 + x2) / 2, o.Y + y, o.Z + (z1 + z2) / 2) * CFrame.Angles(0, yaw, 0), color or C(110, 104, 96), M.Metal, {Shape = Enum.PartType.Cylinder})
	end
	-- lumpy boulder from a few tilted blocks; rng keeps every round identical
	function k.rock(x, z, s, rng, color)
		for i = 1, 3 do
			local cf = CFrame.new(o.X + x + rng:NextNumber(-s, s) * 0.3, o.Y + s * 0.3 * i / 2, o.Z + z + rng:NextNumber(-s, s) * 0.3)
				* CFrame.Angles(rng:NextNumber(-0.4, 0.4), rng:NextNumber(0, math.pi), rng:NextNumber(-0.4, 0.4))
			part(folder, V(s * (1.1 - i * 0.2), s * 0.7, s * (1 - i * 0.15)), cf, color or C(168, 112, 80), M.Rock)
		end
	end
	-- wooden fence along X or Z from (x1,z1) to (x2,z2)
	function k.fence(x1, z1, x2, z2, color)
		color = color or C(120, 84, 54)
		local len = math.max(math.abs(x2 - x1), math.abs(z2 - z1))
		local alongX = z1 == z2
		for s = 0, len, 6 do
			k.box(alongX and math.min(x1, x2) + s or x1, alongX and z1 or math.min(z1, z2) + s, 0.6, 4, 0.6, color, M.Wood)
		end
		for _, y in {1.5, 3.2} do
			k.box((x1 + x2) / 2, (z1 + z2) / 2, alongX and len or 0.3, 0.4, alongX and 0.3 or len, color, M.Wood, 0, y)
		end
	end
	function k.cactus(x, z, g)
		g = g or C(70, 130, 70)
		k.cyl(x, z, 8, 1.8, g, M.Grass)
		k.box(x + 1.3, z, 2.6, 0.9, 0.9, g, M.Grass, 0, 3.5)
		k.cyl(x + 2.4, z, 3.5, 1.2, g, M.Grass, 3.5)
		k.box(x - 1.3, z, 2.6, 0.9, 0.9, g, M.Grass, 0, 4.8)
		k.cyl(x - 2.4, z, 3, 1.2, g, M.Grass, 4.8)
	end
	-- market stall: table, crates and a cloth awning on four posts
	function k.stall(x, z, cloth, wood)
		wood = wood or C(120, 84, 54)
		for _, d in {{-3.5, -2.5}, {3.5, -2.5}, {-3.5, 2.5}, {3.5, 2.5}} do k.box(x + d[1], z + d[2], 0.5, 7, 0.5, wood, M.Wood) end
		part(folder, V(8.6, 0.3, 6.6), CFrame.new(o.X + x, o.Y + 7.3, o.Z + z) * CFrame.Angles(math.rad(8), 0, 0), cloth, M.Fabric)
		k.box(x, z, 7, 2.6, 2.4, wood, M.WoodPlanks)
		k.box(x - 2, z, 1.6, 1.2, 1.6, C(200, 150, 60), M.Wood, 0.3, 2.6)
		k.box(x + 1.8, z, 1.4, 1.4, 1.4, C(170, 70, 50), M.Wood, -0.2, 2.6)
	end
	function k.crates(x, z, s, yaw, stack, color)
		color = color or C(140, 98, 62)
		k.box(x, z, s, s, s, color, M.Wood, yaw)
		if stack and stack > 1 then k.box(x, z, s * 0.8, s * 0.8, s * 0.8, color, M.Wood, yaw + 0.3, s) end
	end
	-- shipping container 24 x 9 x 10, long side along "x" or "z". open = walk-through shell with both ends open.
	function k.container(x, z, along, color, open)
		local L, W, H, t = 24, 10, 9, 0.6
		local sx, sz = L, W
		if along == "z" then sx, sz = W, L end
		local dark = color:Lerp(C(20, 20, 24), 0.35)
		if not open then
			k.box(x, z, sx, H, sz, color, M.CorrodedMetal)
			if along == "x" then k.box(x + L / 2 + 0.1, z, 0.2, H - 1, W - 1, dark, M.Metal, 0, 0.5)
			else k.box(x, z + L / 2 + 0.1, W - 1, H - 1, 0.2, dark, M.Metal, 0, 0.5) end
			return
		end
		local inset = Config.MapEdges.SlabInset -- see k.house
		k.box(x, z, sx - 2 * inset, 0.4, sz - 2 * inset, dark, M.Metal)
		k.box(x, z, sx, t, sz, color, M.CorrodedMetal, 0, H - t)
		if along == "x" then
			k.box(x, z - W / 2 + t / 2, L, H - t, t, color, M.CorrodedMetal)
			k.box(x, z + W / 2 - t / 2, L, H - t, t, color, M.CorrodedMetal)
		else
			k.box(x - W / 2 + t / 2, z, t, H - t, L, color, M.CorrodedMetal)
			k.box(x + W / 2 - t / 2, z, t, H - t, L, color, M.CorrodedMetal)
		end
	end
	function k.snowman(x, z)
		local s = C(240, 245, 250)
		k.ball(x, 2.5, z, 5, s, M.Snow)
		k.ball(x, 6.3, z, 3.8, s, M.Snow)
		k.ball(x, 9.2, z, 2.8, s, M.Snow)
		k.box(x, z - 1.6, 0.4, 0.4, 1, C(240, 130, 40), M.SmoothPlastic, 0, 9)
	end
	function k.nearSpawn(x, z, r)
		for _, s in k.Spawns do
			if (V(s.X - o.X, 0, s.Z - o.Z) - V(x, 0, z)).Magnitude < r then return true end
		end
		return false
	end
	return k
end

local builders = {}

---------------------------------------------------------------------------------------
-- Desert outpost town, 300 x 300 (was a 240 open square). Fort in the middle; market street to the north, train depot
-- to the south, oil yard to the west, mesa to the east. Layout is fixed (no random scatter) so routes stay readable.
builders.Dustyard = function(o, folder)
	local k = kit(o, folder)
	local adobe, adobe2, wood, sandbag = C(184, 134, 92), C(200, 158, 112), C(140, 98, 62), C(196, 176, 130)
	local dirt = C(170, 140, 96)
	local rng = Random.new(7)
	local S = 300
	k.arena(S, 28, nil, nil, adobe, M.Brick)
	k.ground(S, M.Sand, C(224, 190, 130)) -- terrain sand (item 14 step 4; was a flat Sand part)
	-- roads: the two main roads cross at the fort; market street runs east-west in the north
	k.paint(0, 0, 14, S - 4, M.Ground, dirt)
	k.paint(0, 0, S - 4, 14, M.Ground, dirt)
	k.paint(0, -96, S - 4, 12, M.Ground, dirt)

	-- centre: two-storey fort (door on every side, windows upstairs, roof parapet) and a water tower
	k.house(0, 0, 30, 30, {floors = 2, fh = 10, color = adobe, doors = {N = {0}, S = {0}, E = {0}, W = {0}}})
	for _, sx in {-1, 1} do for _, sz in {-1, 1} do k.lamp(sx * 14, 23.6, sz * 14, C(255, 190, 110), 14, 1) end end -- small reach: at range 40 these four lit the whole fort and washed it out (owner 2026-12-13)
	for _, d in {{-5, -5}, {5, -5}, {-5, 5}, {5, 5}} do k.box(-30 + d[1], 30 + d[2], 1.2, 18, 1.2, wood, M.Wood) end
	k.cyl(-30, 30, 10, 13, C(150, 120, 90), M.WoodPlanks, 18)
	part(folder, V(14, 4, 14), CFrame.new(o.X - 30, o.Y + 29.5, o.Z + 30), C(110, 80, 60), M.Wood, {Shape = Enum.PartType.Ball})
	for _, c in {{30, 30}, {30, -30}, {-30, -30}} do -- sandbag arcs on the plaza corners
		for i = 0, 5 do
			local a = i * 0.45 + math.atan2(-c[2], -c[1]) - 1.1
			k.box(c[1] + math.cos(a) * 8, c[2] + math.sin(a) * 8, 6, 2.4, 2.4, sandbag, M.Fabric, -a)
		end
	end

	-- north: market street, houses on both sides (doors face the street; south row also opens toward the fort)
	for _, h in {{-112, 22, 2}, {-78, 18, 1}, {45, 20, 1}, {82, 22, 2}, {118, 18, 1}} do
		k.house(h[1], -124, h[2], 18, {floors = h[3], color = (h[1] % 2 == 0) and adobe or adobe2, doors = {S = {0}, N = {h[2] / 4}}})
	end
	for _, h in {{-110, 20, 1}, {-62, 20, 2}, {52, 20, 2}, {100, 22, 1}} do
		k.house(h[1], -68, h[2], 16, {floors = h[3], color = (h[1] % 4 == 0) and adobe2 or adobe, doors = {N = {0}, S = {-h[2] / 4}}})
	end
	k.stall(-22, -106, C(200, 60, 50)); k.stall(22, -106, C(60, 120, 190))
	k.stall(-26, -86, C(230, 180, 60)); k.stall(26, -86, C(80, 160, 90))
	k.crates(-36, -104, 4, 0.2, 2); k.crates(36, -88, 4, -0.3, 1)

	-- south: train depot. Track across the map, three walk-through boxcars, platform and station building
	for _, z in {109.5, 114.5} do k.box(0, z, S - 6, 0.5, 0.4, C(90, 90, 96), M.Metal) end
	for x = -144, 144, 6 do k.box(x, 112, 1.6, 0.3, 8, C(100, 74, 50), M.Wood) end
	k.boxcar(-95, 112, 26, C(150, 70, 50)); k.boxcar(-45, 112, 26, C(90, 100, 120)); k.boxcar(70, 112, 26, C(170, 130, 60))
	k.box(42, 92, 60, 2, 10, C(160, 150, 140), M.Concrete)
	k.house(42, 72, 26, 14, {floors = 1, color = adobe2, doors = {N = {-6}, S = {6}, W = {0}}})
	k.crates(20, 92, 4, 0.1, 2) -- (stands on the platform edge as cover)
	-- southwest corral and the two south watchtowers
	k.fence(-120, 55, -80, 55); k.fence(-120, 85, -104, 85); k.fence(-96, 85, -80, 85)
	k.fence(-120, 55, -120, 85); k.fence(-80, 55, -80, 66); k.fence(-80, 74, -80, 85)
	for _, b in {{-110, 63}, {-108, 66}, {-92, 78}} do k.box(b[1], b[2], 4, 3, 5, C(214, 186, 100), M.Fabric, 0.2) end
	k.box(-100, 72, 8, 2, 2.5, wood, M.WoodPlanks)
	for _, sx in {-1, 1} do
		local cx, cz = sx * 128, 133
		for _, d in {{-6, -6}, {6, -6}, {-6, 6}, {6, 6}} do k.box(cx + d[1], cz + d[2], 1.5, 14, 1.5, wood, M.Wood) end
		k.box(cx, cz, 16, 1, 16, wood, M.WoodPlanks, 0, 14)
		for _, d in {{-8, -8}, {8, -8}, {-8, 8}, {8, 8}} do k.box(cx + d[1] * 0.95, cz + d[2] * 0.95, 1, 7, 1, wood, M.Wood, 0, 15) end
		k.box(cx, cz, 19, 0.8, 19, adobe, M.Brick, 0, 22)
		k.ramp(cx - sx * 38, cz, 8, 30, 15, -math.asin(sx), wood, M.WoodPlanks)
		k.lamp(cx, 20.5, cz, C(255, 200, 120), 35, 2)
	end
	k.house(108, 68, 16, 14, {floors = 1, color = adobe, doors = {W = {0}, N = {3}}}) -- southeast shed

	-- west: oil yard. Tanks, pipes (crouch cover), a shack, and a derrick whose platform looks down the main road
	k.tank(-118, -26, 18, 14, C(190, 186, 176)); k.tank(-118, 26, 18, 14, C(176, 90, 60)); k.tank(-82, -28, 12, 10, C(190, 186, 176))
	k.pipe(-109, -26, -88, -26, 1.6, 2.2); k.pipe(-109, 26, -64, 26, 1.4, 2); k.pipe(-64, 26, -64, 12, 1.4, 2)
	k.house(-62, -28, 14, 12, {floors = 1, color = adobe2, doors = {E = {0}, W = {0}}})
	for _, d in {{-6, -6}, {6, -6}, {-6, 6}, {6, 6}} do
		part(folder, V(1.2, 17, 1.2), CFrame.new(o.X - 134 + d[1] * 0.8, o.Y + 8, o.Z + d[2] * 0.8) * CFrame.Angles(math.rad(-d[2] * 0.7), 0, math.rad(d[1] * 0.7)), C(90, 80, 70), M.Metal)
	end
	k.box(-134, 0, 12, 1, 12, wood, M.WoodPlanks, 0, 16)
	k.wall(-134, -6, "x", 12, 3, 0.4, nil, C(90, 80, 70), M.Metal, 17); k.wall(-134, 6, "x", 12, 3, 0.4, nil, C(90, 80, 70), M.Metal, 17)
	k.wall(-140, 0, "z", 12, 3, 0.4, nil, C(90, 80, 70), M.Metal, 17)
	-- derrick tower: four legs lean in from the platform to a crown block (was four plates floating in the air)
	for _, d in {{-1, -1}, {1, -1}, {-1, 1}, {1, 1}} do
		local a = Vector3.new(o.X - 134 + d[1] * 5, o.Y + 16.5, o.Z + d[2] * 5)
		local b = Vector3.new(o.X - 134 + d[1] * 1.2, o.Y + 34, o.Z + d[2] * 1.2)
		part(folder, V(0.6, 0.6, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b), C(90, 80, 70), M.Metal)
	end
	for _, y in {22, 28} do -- cross braces
		local w = 10 - (y - 16.5) * 0.43
		k.box(-134, 0, w, 0.4, 0.4, C(90, 80, 70), M.Metal, 0, y); k.box(-134, 0, 0.4, 0.4, w, C(90, 80, 70), M.Metal, 0, y)
	end
	k.box(-134, 0, 3.4, 1.2, 3.4, C(90, 80, 70), M.Metal, 0, 34) -- crown block
	k.ramp(-96, 0, 7, 32, 16, math.pi / 2, wood, M.WoodPlanks) -- lines up with the platform (between its legs)
	for _, b in {{-95, -12}, {-100, 40}, {-70, -45}, {-140, -50}, {-48, 10}} do
		k.barrel(b[1], b[2], C(190, 70, 40)); k.barrel(b[1] + 2.8, b[2] + 1, C(200, 170, 50))
	end

	-- east: mesa with a ramp up from the main road, rocks and low cover on top
	k.box(116, 0, 48, 12, 60, C(196, 140, 96), M.Sandstone)
	k.box(116, 0, 46, 0.4, 58, C(214, 170, 116), M.Sand, 0, 12)
	k.ramp(66, 0, 10, 26, 12, -math.pi / 2, C(196, 140, 96), M.Sandstone)
	for _, r in {{90, -34, 8}, {95, 34, 9}, {140, 36, 7}, {140, -36, 8}, {70, 30, 6}, {72, -36, 7}} do k.rock(r[1], r[2], r[3], rng) end
	k.box(110, -15, 12, 3, 2, C(176, 120, 84), M.Rock, 0.3, 12.4); k.box(126, 12, 2, 3, 12, C(176, 120, 84), M.Rock, -0.2, 12.4)

	-- cover ring between the fort and the districts: low walls (crouch), crate stacks, two ruined L walls
	k.box(-40, -15, 14, 4, 2, adobe, M.Brick); k.box(40, 15, 14, 4, 2, adobe, M.Brick)
	k.box(-15, 40, 2, 4, 14, adobe, M.Brick); k.box(15, -40, 2, 4, 14, adobe, M.Brick)
	for _, c in {{-30, -48, 6, 2}, {35, -48, 5, 1}, {-48, 35, 6, 1}, {30, 50, 6, 2}, {62, -22, 5, 2}, {-62, 20, 5, 1}, {15, -62, 6, 1}, {-15, 62, 5, 2}} do
		k.crates(c[1], c[2], c[3], c[1] * 0.01, c[4])
	end
	for _, r in {{-45, -50, 1}, {55, 54.9, -1}} do -- (54.9, not 55: at 55 it flickered inside the station wall, item 35)
		k.box(r[1], r[2] - r[3] * 5, 2, 9, 12, adobe, M.Brick); k.box(r[1] + r[3] * 5, r[2] - r[3] * 10, 12, 9, 2, adobe, M.Brick)
	end
	for _, c in {{130, -60}, {80, 42}, {-130, -70}, {-30, 125}, {130, 60}, {-55, 95}} do k.cactus(c[1], c[2]) end
	-- lamp posts along the roads
	for _, p in {{9, -40}, {-9, 40}, {40, 9}, {-40, -9}, {-40, -90}, {40, -102}, {8, 100}} do k.post(p[1], p[2], 10) end

	-- 23 spawns spread over every area; MatchService still picks the one farthest from enemies
	for _, s in {{-135, -96}, {-60, -96}, {60, -96}, {135, -96}, {-112, -124}, {82, -124}, {-140, -45}, {-60, -45},
		{-140, 40}, {-75, 10}, {140, -45}, {140, 45}, {70, -25}, {-135, 95}, {-70, 90}, {-10, 135}, {100, 95},
		{135, 100}, {42, 72}, {-98, 62}, {25, -55}, {-25, 60}} do
		k.spawn(s[1], s[2])
	end
	k.spawn(120, 0, 15) -- on the mesa
	-- terrain banks along the walls: sand dunes with the odd sandstone outcrop (item 14 step 4)
	k.banks(S, M.Sand, Random.new(71), 22, 9, 14, 2, 4.5, M.Sandstone, 4)
	return k.Spawns
end

---------------------------------------------------------------------------------------
-- Neon facility, 250 x 250 (was a 200 open hall). Reactor in the middle; balconies north and south with rooms
-- underneath, two catwalks joining them, a two-storey server building to the west, kiosks and a garden to the east.
builders.NeonComplex = function(o, folder)
	local k = kit(o, folder)
	local dark, panel = C(66, 72, 98), C(108, 116, 150)
	local cyan, pink = C(0, 255, 255), C(255, 0, 200)
	local S = 250
	local h = S / 2
	k.arena(S, 36, dark, M.Concrete, panel, M.Metal)
	for _, s in {-1, 1} do
		k.neon(0, 1, s * (h - 1), S - 2, 0.6, 0.4, cyan); k.neon(s * (h - 1), 1, 0, 0.4, 0.6, S - 2, pink)
		k.neon(0, 30, s * (h - 1), S - 2, 0.6, 0.4, pink); k.neon(s * (h - 1), 30, 0, 0.4, 0.6, S - 2, cyan)
	end
	-- glowing floor grid
	for x = -100, 100, 50 do k.neon(x, 0.06, 0, 0.3, 0.05, S - 4, C(0, 140, 160)); k.neon(0, 0.06, x, S - 4, 0.05, 0.3, C(160, 0, 120)) end

	-- balconies (top at 14) with a row of four rooms underneath each, joined by inner doorways
	for _, s in {-1, 1} do
		k.box(0, s * 114, S - 4, 2, 20, panel, M.Metal, 0, 12)
		k.neon(0, 14.2, s * 104, S - 4, 0.4, 0.4, cyan)
		local holes = {}
		for _, x in {-90, -30, 30, 90} do table.insert(holes, {x, 5, 0, 8}) end
		for _, x in {-112, -66, -50, -10, 10, 50, 66, 112} do table.insert(holes, {x, 3.5, 4.5, 3}) end
		k.wall(0, s * 104.5, "x", S - 4, 12, 1, holes, dark, M.Metal)
		for _, x in {-60, 0, 60} do k.wall(x, s * 114.5, "z", 19, 12, 1, {{0, 5, 0, 8}}, dark, M.Metal) end
		for _, x in {-90, -30, 30, 90} do k.lamp(x, 10, s * 114, (x % 60 == 0) and cyan or pink, 22, 1) end
		for _, x in {-80, 80} do k.ramp(x, s * 68, 12, 36, 14, s == -1 and 0 or math.pi, panel, M.Metal) end
		for x = -100, 100, 50 do k.lamp(x, 28, s * 120, x % 100 == 0 and cyan or pink, 70, 3.5) end
	end
	-- catwalks from balcony to balcony, with low rails
	for _, s in {-1, 1} do
		local x = s * 62
		k.box(x, 0, 6, 1, 208, panel, M.DiamondPlate, 0, 13)
		k.neon(x, 12.9, 0, 6.2, 0.2, 208, pink)
		for _, side in {-3, 3} do
			k.box(x + side, 0, 0.3, 1.2, 208, dark, M.Metal, 0, 14)
			k.neon(x + side, 15.3, 0, 0.35, 0.15, 208, cyan)
		end
		for _, z in {-60, -20, 20, 60} do k.box(x, z, 2, 13, 2, dark, M.Metal) end
	end

	-- reactor on a platform, ringed by low panels
	k.box(0, 0, 24, 2, 24, panel, M.Metal)
	local reactor = part(folder, V(26, 12, 12), CFrame.new(o.X, o.Y + 15, o.Z) * CFrame.Angles(0, 0, math.rad(90)), cyan, M.Neon, {Shape = Enum.PartType.Cylinder})
	local rl = Instance.new("PointLight"); rl.Color = cyan; rl.Range = 70; rl.Brightness = 3; rl.Parent = reactor
	for _, r in {4, 15, 26} do part(folder, V(0.8, 14, 14), CFrame.new(o.X, o.Y + r + 1, o.Z) * CFrame.Angles(0, 0, math.rad(90)), pink, M.Neon, {Shape = Enum.PartType.Cylinder, CanCollide = false}) end
	for i = 0, 7 do
		local a = i * math.pi / 4 + math.pi / 8
		k.box(math.cos(a) * 24, math.sin(a) * 24, 8, 4, 1.5, panel, M.Metal, -a + math.pi / 2)
		k.neon(math.cos(a) * 24, 4.15, math.sin(a) * 24, 1, 0.3, 1, i % 2 == 0 and cyan or pink)
	end

	-- west: two-storey server building with rows of racks downstairs
	k.house(-92, 0, 34, 40, {floors = 2, fh = 11, color = panel, mat = M.Metal, trim = cyan, trimMat = M.Neon, floorColor = C(50, 54, 70),
		floorMat = M.Metal, stairColor = dark, stairMat = M.DiamondPlate, doors = {E = {-10, 10}, W = {0}, N = {0}, S = {0}}})
	for _, x in {-95, -85} do
		for _, z in {-9, 9} do
			k.box(x, z, 2, 7, 8, C(30, 32, 44), M.Metal, 0, 0.4)
			k.neon(x + 1.05, 4, z, 0.1, 5, 7, (z > 0) and cyan or pink)
		end
	end
	k.lamp(-92, 9.5, 0, cyan, 26, 1.2); k.lamp(-92, 20.5, 0, pink, 26, 1.2)

	-- east: two kiosks, planters with trees, and a glowing fountain
	local kiosk = {color = panel, mat = M.Metal, trim = pink, trimMat = M.Neon, floorColor = C(50, 54, 70), floorMat = M.Metal, stairColor = dark, stairMat = M.DiamondPlate}
	kiosk.doors = {S = {0}, E = {0}}; k.house(88, -40, 20, 16, kiosk) -- no west door: the stairs run along that wall
	kiosk.doors = {N = {0}, E = {0}}; k.house(88, 40, 20, 16, table.clone(kiosk))
	k.neon(88, 13.5, -40, 10, 1.5, 0.4, cyan); k.neon(88, 13.5, 40, 10, 1.5, 0.4, pink) -- signs on the roofs
	k.cyl(100, 0, 1.5, 14, dark, M.Metal)
	k.cyl(100, 0, 1, 11, pink, M.Neon, 1.5)
	local spout = k.cyl(100, 0, 6, 2, cyan, M.Neon, 1.5)
	local fl = Instance.new("PointLight"); fl.Color = cyan; fl.Range = 30; fl.Brightness = 1.5; fl.Parent = spout
	for _, p in {{70, -15}, {70, 15}, {116, -22}, {116, 22}} do
		k.box(p[1], p[2], 10, 2.5, 4, dark, M.Metal)
		k.box(p[1], p[2], 9.4, 0.3, 3.4, C(60, 140, 70), M.Grass, 0, 2.5)
		k.tree(p[1], p[2], 0.55, C(60, 50, 60), C(40, 200, 160))
	end

	-- middle cover: neon-topped panels and a few glass screens
	for _, c in {{-40, -30, 0.3}, {40, 30, 0.3}, {-35, 42, -0.4}, {35, -42, -0.4}, {-18, -62, 0}, {18, 62, 0}, {0, -45, 1.57}, {0, 45, 1.57}, {-45, 70, 0.8}, {45, -70, 0.8}} do
		k.box(c[1], c[2], 8, 5, 3, panel, M.Metal, c[3])
		k.neon(c[1], 5.2, c[2], 5, 0.3, 1.5, (c[1] > 0) and cyan or pink)
	end
	for _, g in {{-45, 0, math.pi / 2}, {48, 0, math.pi / 2}, {25, -80, 0}, {-25, 80, 0}} do
		k.box(g[1], g[2], 16, 8, 0.6, C(120, 200, 255), M.Glass, g[3]).Transparency = 0.5
	end

	-- 24 spawns: balcony tops, rooms under the balconies, both buildings and the open floor
	for _, s in {-1, 1} do
		for _, x in {-100, 0, 100} do k.spawn(x, s * 114, 17) end -- balcony floor is at 14
		for _, x in {-90, 90} do k.spawn(x, s * 114) end
	end
	for _, p in {{-118, -50}, {-118, 50}, {-55, -30}, {-90, 17}, {110, -60}, {110, 60}, {115, 0}, {92, -40}, {92, 40},
		{-30, -80}, {30, 80}, {50, -80}, {-50, 80}, {-20, 25}} do
		k.spawn(p[1], p[2])
	end
	return k.Spawns
end

---------------------------------------------------------------------------------------
-- Snowy outpost, 320 x 320 (was 260 with random containers). Frozen pond in the middle under the sniper bridge;
-- research station north, container yard with a gantry crane south, log cabin and pines west, hangar and fuel east.
builders.FrostOutpost = function(o, folder)
	local k = kit(o, folder)
	local steel = C(70, 86, 104)
	local snow = C(205, 214, 226) -- old 235,242,250 (blew out to pure white once real lighting was on)
	local rng = Random.new(21)
	local S = 320
	k.arena(S, 30, nil, nil, C(170, 200, 225), M.Ice)
	k.ground(S, M.Snow, snow) -- terrain snow (item 14 step 4; was a flat Snow part)
	part(folder, V(70, 0.4, 70), CFrame.new(o.X, o.Y + 0.2, o.Z), C(150, 205, 240), M.Ice)

	-- sniper towers (platform top at 20) with a low wall, a canopy, ramps from the outside, bridge between them
	for _, s in {-1, 1} do
		local tx = s * 95
		for _, dx in {-9, 9} do for _, dz in {-9, 9} do k.box(tx + dx, dz, 2, 18, 2, steel, M.Metal) end end
		k.box(tx, 0, 22, 2, 22, steel, M.Metal, 0, 18)
		k.wall(tx + s * 10.7, 0, "z", 22, 3, 0.6, {{0, 10.5, 0, 3}}, steel, M.Metal, 20)
		k.wall(tx - s * 10.7, 0, "z", 22, 3, 0.6, {{0, 7, 0, 3}}, steel, M.Metal, 20)
		k.wall(tx, -10.7, "x", 22, 3, 0.6, nil, steel, M.Metal, 20)
		k.wall(tx, 10.7, "x", 22, 3, 0.6, nil, steel, M.Metal, 20)
		for _, dx in {-10.5, 10.5} do for _, dz in {-10.5, 10.5} do k.box(tx + dx, dz, 0.8, 7, 0.8, steel, M.Metal, 0, 20) end end
		k.box(tx, 0, 23, 0.6, 23, snow, M.Snow, 0, 27)
		k.ramp(s * 133, 0, 10, 28, 20, s == 1 and math.pi / 2 or -math.pi / 2, steel, M.DiamondPlate)
		k.lamp(tx, 25, 0, C(255, 220, 150), 45, 2)
	end
	k.box(0, 0, 168, 1.5, 6, steel, M.DiamondPlate, 0, 18.5)
	for _, side in {-2.9, 2.9} do k.box(0, side, 168, 1.2, 0.3, steel, M.Metal, 0, 20) end
	for _, x in {-45, 45} do k.box(x, 0, 2, 18.5, 2, steel, M.Metal) end
	for _, x in {-50, 0, 50} do k.lamp(x, 22.5, 3.3, C(255, 235, 170), 22, 1.5) end

	-- pond edge: ice spikes, rocks and a snowman
	for i = 0, 7 do
		local a = i * math.pi / 4 + 0.3
		k.box(math.cos(a) * 42, math.sin(a) * 42, 2.2, 6 + (i % 3) * 2, 2.2, C(170, 220, 255), M.Ice, a).Transparency = 0.25
	end
	k.snowman(-22, 44)

	-- north: research station (two storeys) with two huts, a radio mast and generators
	local red, white = C(190, 75, 55), C(225, 230, 236)
	k.house(0, -118, 44, 26, {floors = 2, fh = 11, color = red, mat = M.Metal, trim = white, trimMat = M.SmoothPlastic,
		floorColor = C(90, 96, 104), floorMat = M.Metal, stairColor = steel, stairMat = M.DiamondPlate, doors = {S = {-12, 12}, N = {8}}})
	local hut = {color = white, mat = M.SmoothPlastic, trim = red, trimMat = M.Metal, floorColor = C(90, 96, 104), floorMat = M.Metal,
		stairColor = steel, stairMat = M.DiamondPlate}
	hut.doors = {S = {0}, E = {0}}; k.house(-70, -120, 22, 18, hut)
	hut = table.clone(hut); hut.doors = {S = {0}, E = {0}}; k.house(70, -120, 22, 18, hut)
	k.box(35, -145, 1.2, 40, 1.2, steel, M.Metal)
	for y = 8, 32, 8 do k.box(35, -145, 6, 0.5, 0.5, steel, M.Metal, 0, y) end
	k.lamp(35, 40.8, -145, C(255, 60, 50), 20, 1.5)
	for _, g in {{-30, -100}, {30, -100}} do k.box(g[1], g[2], 6, 4, 4, C(200, 170, 40), M.Metal); k.box(g[1], g[2], 4, 0.6, 3, C(60, 60, 66), M.Metal, 0, 4) end

	-- south: container yard in three rows, some walk-through, some with ramps to the top, under a gantry crane
	local cols = {C(200, 90, 40), C(50, 100, 170), C(170, 50, 50), C(60, 130, 80)}
	local yard = {
		{-70, 72, "x", 1, false}, {-38, 72, "x", 2, false}, {22, 72, "x", 3, true}, {55, 72, "x", 4, false}, {92, 72, "x", 1, true},
		{-100, 110, "z", 3, false}, {-60, 110, "z", 2, true}, {-20, 110, "z", 4, false}, {25, 110, "z", 1, true}, {65, 110, "z", 3, false}, {105, 110, "z", 2, true},
		{-75, 145, "x", 4, false}, {-20, 145, "x", 1, true}, {40, 145, "x", 2, false}, {95, 145, "x", 3, false},
	}
	for _, c in yard do k.container(c[1], c[2], c[3], cols[c[4]], c[5]) end
	k.ramp(-38, 89, 8, 12, 9, 0, steel, M.DiamondPlate)
	k.ramp(55, 55, 8, 12, 9, math.pi, steel, M.DiamondPlate)
	k.ramp(-83, 110, 8, 12, 9, math.pi / 2, steel, M.DiamondPlate)
	k.ramp(48, 110, 8, 12, 9, -math.pi / 2, steel, M.DiamondPlate)
	local yellow = C(220, 180, 40)
	for _, x in {-62, 62} do for _, z in {124, 132} do k.box(x, z, 2, 26, 2, yellow, M.Metal) end end
	for _, z in {124, 132} do k.box(0, z, 126, 2, 1.5, yellow, M.Metal, 0, 26) end
	k.box(10, 128, 4, 2, 9, C(60, 60, 66), M.Metal, 0, 24)
	k.box(10, 128, 0.3, 9, 0.3, C(30, 30, 34), M.Metal, 0, 15)
	k.box(10, 128, 1.5, 1.5, 1.5, yellow, M.Metal, 0, 13.5)
	for _, b in {{-5, 90}, {-2, 92}, {70, 92}, {115, 128}, {-120, 75}} do k.barrel(b[1], b[2], C(190, 70, 40)) end

	-- west: log cabin among pines, campfire with log benches
	k.house(-130, -55, 22, 18, {color = C(120, 84, 54), mat = M.WoodPlanks, trim = C(90, 62, 40), doors = {E = {0}, S = {0}}})
	k.lamp(-60, 1.2, 35, C(255, 130, 40), 40, 2.5)
	for a = 0, 2 do k.box(-60, 35, 3, 0.7, 0.7, C(90, 62, 40), M.Wood, a * 1.05, 0) end
	for i = 0, 2 do
		local a = i * 2.1
		k.box(-60 + math.cos(a) * 6, 35 + math.sin(a) * 6, 6, 1.5, 1.5, C(100, 70, 45), M.Wood, -a + math.pi / 2)
	end
	for _, p in {{-150, -140, 1.4}, {-138, -150, 1.1}, {-148, -100, 1.3}, {-120, -92, 1.0}, {-150, -75, 1.2}, {-105, -70, 1.1},
		{-150, -30, 1.4}, {-118, -25, 1.0}, {-150, 30, 1.3}, {-135, 50, 1.1}, {-150, 70, 1.2}, {-112, -140, 1.2},
		{148, 148, 1.4}, {135, 130, 1.1}, {150, 115, 1.2}, {-150, 150, 1.3}, {-100, 150, 1.0}, {150, -150, 1.2}} do
		k.pine(p[1], p[2], p[3])
	end

	-- east: hangar with fuel tanks and pipes
	k.house(125, -50, 30, 36, {floors = 1, fh = 13, color = C(120, 130, 140), mat = M.Metal, trim = yellow, trimMat = M.Metal,
		floorColor = C(90, 96, 104), floorMat = M.Concrete, stairColor = steel, stairMat = M.DiamondPlate, doors = {W = {10}, S = {0}, N = {0}}})
	k.lamp(125, 11, -50, C(255, 235, 200), 30, 1.2)
	k.tank(115, -122, 10, 12, C(210, 210, 200))
	k.tank(140, -102, 8, 10, C(210, 210, 200))
	k.pipe(115, -112, 115, -70, 2, 1.4)
	k.pipe(140, -97, 140, -70, 2, 1.4)
	for _, b in {{103, -85}, {105, -88}, {100, -88}} do k.barrel(b[1], b[2], C(60, 120, 170)) end

	-- middle cover: snow walls, rocks, lamp posts
	for _, w in {{-50, -45, 0}, {50, 45, 0}, {-52, 48, math.pi / 2}, {52, -48, math.pi / 2}, {0, -62, 0}, {0, 54, 0},
		{-95, -40, 0.4}, {95, 40, 0.4}, {-95, 75, 0}, {95, -80, 0}, {-40, -85, 0}, {40, -85, 0}} do
		k.box(w[1], w[2], 10, 3.5, 2.5, snow, M.Snow, w[3])
	end
	for _, r in {{-95, 30, 5}, {95, -30, 5}, {-125, 100, 6}, {130, 20, 4}, {-25, -150, 5}, {-140, 120, 6}} do k.rock(r[1], r[2], r[3], rng, C(90, 100, 110)) end
	for _, p in {{-42, -42}, {42, -42}, {-42, 42}, {42, 42}, {0, -95}, {0, 90}, {-100, -88}, {100, -95}} do k.post(p[1], p[2], 12) end

	-- 26 spawns spread through every area
	for _, p in {{5, -112}, {-66, -118}, {74, -118}, {128, -45}, {-127, -52}, {-10, 90}, {40, 90}, {-80, 90}, {78, 130},
		{-45, 130}, {10, 130}, {-125, 135}, {132, 95}, {-145, -20}, {-100, 40}, {140, 22}, {110, -88}, {-40, -95},
		{40, -95}, {-110, -112}, {122, -148}, {-60, -20}, {60, 20}} do
		k.spawn(p[1], p[2])
	end
	k.spawn(-95, 0, 23); k.spawn(95, 0, 23); k.spawn(-38, 72, 12)
	-- terrain banks along the walls: snow drifts with the odd rock (item 14 step 4)
	k.banks(S, M.Snow, Random.new(72), 22, 9, 15, 2.5, 5, M.Rock, 5)
	return k.Spawns
end

---------------------------------------------------------------------------------------
-- Jungle ruins, 310 x 310 (was 250 with random walls and trees). Stepped temple in the middle with a chamber you
-- can walk through; stone village north, river with a waterfall and tree houses east, overgrown courtyard south,
-- dig camp and a two-storey archive west.
builders.JungleTemple = function(o, folder)
	local k = kit(o, folder)
	local stone, moss = C(124, 130, 116), C(86, 118, 76)
	local wood = C(110, 78, 50)
	local fire = C(255, 170, 60)
	local rng = Random.new(33)
	local S = 310
	k.arena(S, 26, nil, nil, stone, M.Slate)
	k.ground(S, M.Grass, C(72, 132, 62)) -- terrain grass (item 14 step 4; was a flat Grass part)

	-- temple: hollow base tier (chamber, doors on every side), two solid tiers above, stairs north and south
	local tw = 64
	k.wall(0, -tw / 2 + 1.5, "x", tw, 8, 3, {{-16, 6, 0, 6}, {16, 6, 0, 6}}, stone, M.Slate)
	k.wall(0, tw / 2 - 1.5, "x", tw, 8, 3, {{-16, 6, 0, 6}, {16, 6, 0, 6}}, stone, M.Slate)
	k.wall(-tw / 2 + 1.5, 0, "z", tw - 6, 8, 3, {{0, 6, 0, 6}}, stone, M.Slate)
	k.wall(tw / 2 - 1.5, 0, "z", tw - 6, 8, 3, {{0, 6, 0, 6}}, stone, M.Slate)
	k.slab(0, 0, tw, tw, 8, nil, stone, M.Slate)
	k.box(0, 0, tw - 6, 0.3, tw - 6, C(96, 100, 90), M.Cobblestone)
	for _, sx in {-1, 1} do for _, sz in {-1, 1} do k.cyl(sx * 12, sz * 12, 7, 3, moss, M.Slate) end end
	k.box(0, 0, 6, 2.5, 4, moss, M.Slate)
	local relic = k.neon(0, 3.6, 0, 1.4, 1.4, 1.4, C(60, 255, 140)); relic.CFrame = relic.CFrame * CFrame.Angles(0.6, 0.6, 0)
	local rl = Instance.new("PointLight"); rl.Color = C(60, 255, 140); rl.Range = 28; rl.Brightness = 1.5; rl.Parent = relic
	k.box(0, 0, 46, 6, 46, stone, M.Slate, 0, 8)
	k.box(0, 0, 28, 6, 28, moss, M.Slate, 0, 14)
	for _, sgn in {-1, 1} do
		local yaw = sgn == 1 and 0 or math.pi
		k.ramp(0, sgn * 44, 8, 12, 8, yaw, moss, M.Slate)
		k.ramp(0, sgn * 32, 8, 9, 6, yaw, moss, M.Slate, 8)
		k.ramp(0, sgn * 23, 8, 9, 6, yaw, moss, M.Slate, 14)
	end
	for _, sx in {-1, 1} do for _, sz in {-1, 1} do
		k.cyl(sx * 10, sz * 10, 7, 2.4, stone, M.Slate, 20)
		k.post(sx * 30, sz * 30, 3, fire)
	end end
	k.box(0, 0, 24, 1, 24, moss, M.Slate, 0, 27)
	local crystal = k.neon(0, 23.5, 0, 3, 5, 3, C(60, 255, 140)); crystal.CFrame = crystal.CFrame * CFrame.Angles(0.5, 0.7, 0.3)
	local cl = Instance.new("PointLight"); cl.Color = C(60, 255, 140); cl.Range = 50; cl.Brightness = 3; cl.Parent = crystal
	-- ring of broken pillars
	for i = 1, 14 do
		local a = i / 14 * math.pi * 2 + 0.2
		local h = rng:NextInteger(6, 20)
		k.cyl(math.cos(a) * 56, math.sin(a) * 56, h, 4, stone, M.Slate)
		if h > 14 then k.box(math.cos(a) * 56, math.sin(a) * 56, 5, 1.2, 5, moss, M.Slate, 0, h) end
	end

	-- north: stone village with a well, and a two-storey watch house in the corner
	local hutOpts = {color = stone, mat = M.Slate, trim = moss, trimMat = M.Slate, floorColor = C(96, 100, 90), floorMat = M.Cobblestone, stairColor = wood, stairMat = M.WoodPlanks}
	for _, hx in {-70, 0, 70} do
		local opts = table.clone(hutOpts); opts.doors = {S = {0}, E = {0}}
		k.house(hx, hx == 0 and -122 or -115, 18, 16, opts)
	end
	local watch = table.clone(hutOpts); watch.floors = 2; watch.doors = {S = {0}, E = {0}}
	k.house(-125, -120, 20, 20, watch)
	k.cyl(0, -95, 3, 7, stone, M.Slate)
	k.cyl(0, -95, 0.2, 5, C(40, 70, 90), M.Glass, 3)
	for _, x in {-2.8, 2.8} do k.box(x, -95, 0.6, 7, 0.6, wood, M.Wood) end
	k.box(0, -95, 7, 0.6, 2, wood, M.Wood, 0, 7)
	k.post(-35, -105, 6, fire); k.post(35, -105, 6, fire)

	-- east: river running north-south with a waterfall, two bridges, and two tree houses beyond it
	local water = C(60, 130, 170)
	part(folder, V(14, 0.2, S), CFrame.new(o.X + 100, o.Y + 0.1, o.Z), water, M.Glass, {Transparency = 0.25})
	part(folder, V(14, 26, 1), CFrame.new(o.X + 100, o.Y + 13, o.Z - S / 2 + 0.6), C(170, 220, 240), M.Glass, {Transparency = 0.35, CanCollide = false})
	for _, r in {{92, -150, 5}, {108, -148, 6}, {91, -100, 3}, {109, -70, 4}, {91, -10, 4}, {109, 20, 3}, {91, 100, 4}, {109, 130, 5}} do k.rock(r[1], r[2], r[3], rng, C(100, 106, 98)) end
	for _, bz in {-40, 60} do
		k.box(100, bz, 18, 0.6, 6, wood, M.WoodPlanks, 0, 0.2)
		for _, side in {-2.8, 2.8} do
			k.box(100, bz + side, 18, 0.3, 0.3, wood, M.Wood, 0, 3)
			for _, x in {92, 100, 108} do k.box(x, bz + side, 0.4, 3, 0.4, wood, M.Wood) end
		end
	end
	local function treehouse(x, z)
		k.cyl(x, z, 26, 5, C(100, 70, 40), M.Wood)
		k.box(x, z, 20, 1, 20, wood, M.WoodPlanks, 0, 11)
		k.wall(x, z - 9.8, "x", 20, 3, 0.4, nil, wood, M.WoodPlanks, 12)
		k.wall(x - 9.8, z, "z", 19, 3, 0.4, nil, wood, M.WoodPlanks, 12)
		k.wall(x + 9.8, z, "z", 19, 3, 0.4, nil, wood, M.WoodPlanks, 12)
		k.wall(x, z + 9.8, "x", 20, 3, 0.4, {{0, 8, 0, 3}}, wood, M.WoodPlanks, 12)
		for _, d in {{-9, -9}, {9, -9}, {-9, 9}, {9, 9}} do k.box(x + d[1], z + d[2], 0.8, 11, 0.8, C(100, 70, 40), M.Wood) end
		k.ramp(x, z + 28, 7, 18, 12, 0, wood, M.WoodPlanks)
		-- leaves lifted clear of the floor and solid (item 32), so nobody stands up here with their head hidden in them
		local lift = Config.Trees.TreehouseLeafLift or 0
		for _, b in {{0, 0, 26, 18}, {6, 4, 22, 12}, {-6, -3, 23, 12}} do
			k.leaves(x + b[1], b[3] + lift, z + b[2], b[4], C(60, 140, 60))
		end
	end
	treehouse(130, 10)
	treehouse(132, -90)

	-- south: overgrown courtyard with a statue
	k.wall(0, 92, "x", 52, 7, 2, {{0, 8, 0, 7}, {-16, 3.5, 3.5, 2.5}, {16, 3.5, 3.5, 2.5}}, stone, M.Slate)
	k.wall(0, 132, "x", 52, 7, 2, {{12, 8, 0, 7}}, moss, M.Slate)
	k.wall(-25, 112, "z", 38, 7, 2, {{0, 8, 0, 7}}, stone, M.Slate)
	k.wall(25, 112, "z", 38, 5, 2, {{-8, 8, 0, 5}}, moss, M.Slate)
	k.box(0, 112, 5, 2, 5, stone, M.Slate)
	k.box(0, 112, 2.4, 6, 2, moss, M.Slate, 0, 2)
	k.box(0, 112, 2.6, 2.6, 2.6, moss, M.Slate, 0, 8)
	k.post(-20, 97, 5, fire); k.post(20, 127, 5, fire)

	-- west: dig camp (tents, crates, fenced pit) and a two-storey archive
	for _, t in {{-125, -25}, {-125, -5}, {-105, -32}} do k.stall(t[1], t[2], C(170, 150, 100), wood) end
	k.fence(-132, 17, -108, 17); k.fence(-132, 33, -108, 33); k.fence(-132, 17, -132, 33); k.fence(-108, 17, -108, 26)
	for _, b in {{-125, 22}, {-119, 28}, {-114, 21}} do k.box(b[1], b[2], 4, 1.5, 3, stone, M.Slate, rng:NextNumber(0, 1)) end
	k.crates(-95, 10, 4, 0.2, 2); k.crates(-98, -12, 4, 0.6, 1); k.crates(-93, -16, 3, 0.1, 1)
	k.post(-100, -45, 8, C(255, 230, 180))
	local archive = table.clone(hutOpts); archive.floors = 2; archive.doors = {E = {0}, S = {-6}}
	k.house(-120, 85, 26, 20, archive)

	-- ruined walls between the areas
	for _, w in {{-62, 62, 0.7, 6}, {62, 62, -0.7, 6}, {-62, -62, -0.7, 6}, {62, -62, 0.7, 6}, {-80, 0, math.pi / 2, 3}, {75, 0, math.pi / 2, 3},
		{-40, -140, 0, 4}, {40, -140, 0, 4}} do
		k.box(w[1], w[2], 14, w[4], 2, w[4] > 4 and moss or stone, M.Slate, w[3])
	end

	-- trees and bushes
	for _, t in {{-140, -140, 1.3}, {-100, -145, 1.1}, {-145, -85, 1.2}, {-90, -88, 1.0}, {75, -140, 1.2}, {80, -75, 1.0},
		{140, -140, 1.3}, {150, -40, 1.0}, {120, 90, 1.2}, {145, 135, 1.3}, {120, 140, 1.0}, {145, 60, 1.1},
		{60, 140, 1.2}, {75, 100, 1.1}, {50, 75, 1.0}, {-60, 140, 1.2}, {-100, 140, 1.0}, {-140, 140, 1.3},
		{-75, 100, 1.1}, {-145, 60, 1.0}, {-150, -60, 1.2}, {-85, 45, 1.0}, {-50, -80, 1.0}, {50, -80, 1.1},
		{-95, -60, 1.1}, {-30, -55, 0.9}, {30, -55, 1.0}, {-110, -80, 1.2}, {35, -125, 1.0}, {-35, -125, 1.1}, {-90, 70, 1.2},
		{-40, 50, 0.9}, {40, 50, 1.0}, {-110, 115, 1.1}, {80, 40, 1.2}, {80, -30, 1.0}, {30, 145, 1.1}, {-30, 145, 1.2}} do
		k.tree(t[1], t[2], t[3])
	end

	-- 26 spawns
	k.spawn(5, 5, 23)
	for _, p in {{-22, 0}, {22, 0}, {-66, -113}, {4, -120}, {74, -113}, {-120, -118}, {140, 30}, {125, -40}, {140, 110},
		{-140, -10}, {-95, -30}, {-140, 40}, {-115, 85}, {-15, 105}, {15, 120}, {70, 120}, {-70, 120},
		{-60, -30}, {60, 30}, {0, -70}, {0, 70}, {-40, -150}, {40, -150}} do
		k.spawn(p[1], p[2])
	end
	k.spawn(125, 4, 15); k.spawn(127, -95, 15)
	for _ = 1, 30 do
		local x, z = rng:NextInteger(-150, 150), rng:NextInteger(-150, 150)
		if V(x, 0, z).Magnitude > 50 and not k.nearSpawn(x, z, 6) then k.ball(x, 1, z, 3.5, C(50, 150, 60), M.Grass, false) end
	end
	-- terrain: leafy patches across the clearing, earth banks with mossy rocks along the walls (item 14 step 4)
	if liveBuild then
		local prng = Random.new(73)
		for _ = 1, 14 do
			local s = prng:NextNumber(14, 30)
			k.paint(prng:NextNumber(-S / 2 + 20, S / 2 - 20), prng:NextNumber(-S / 2 + 20, S / 2 - 20), s, s * prng:NextNumber(0.6, 1), M.LeafyGrass, C(64, 120, 52))
		end
	end
	k.banks(S, M.Grass, Random.new(74), 20, 9, 14, 2, 4.5, M.Slate, 4)
	return k.Spawns
end

---------------------------------------------------------------------------------------
-- Rooftops: 3 x 3 roofs of 72 studs on a 100-stud grid (was 56 on 80, about +25% across). Roofs sit at three heights
-- (30/36/42) joined by railed ramps. Helipad tower in the middle; garden, construction site, utility roof, office
-- penthouse, billboard, pool deck, radio mast and warehouse around it. Fall below the rooftops and you're out.
builders.Skyline = function(o, folder)
	local k = kit(o, folder)
	local concrete, dark, steel = C(92, 96, 110), C(40, 44, 56), C(120, 126, 140)
	local cyan, warm, red = C(0, 230, 255), C(255, 200, 110), C(255, 50, 60)
	local white, wood, leaf = C(230, 230, 226), C(120, 84, 54), C(70, 150, 70)
	local yellow, orange = C(230, 180, 40), C(230, 110, 40)
	local G, R = 100, 72 -- grid spacing and roof size
	local rng = Random.new(5)
	-- heights[i][j]: i is the column (X), j the row (Z). Neighbours always differ by 6, so every bridge is a gentle ramp.
	local heights = {[-1] = {[-1] = 36, [0] = 30, [1] = 36}, [0] = {[-1] = 42, [0] = 36, [1] = 30}, [1] = {[-1] = 36, [0] = 42, [1] = 36}}
	local spawns = {}
	-- a kit whose origin is the middle of roof (i, j), at roof level, so each roof is laid out in its own coordinates
	local function roof(i, j) return kit(V(o.X + i * G, o.Y + heights[i][j], o.Z + j * G), folder) end
	local function keep(r) for _, s in r.Spawns do table.insert(spawns, s) end end
	local function umbrella(r, x, z, cloth)
		r.box(x, z, 0.4, 7, 0.4, dark, M.Metal)
		r.cyl(x, z, 0.4, 8, cloth, M.Fabric, 7)
		r.cyl(x, z, 2.5, 3, white, M.SmoothPlastic)
	end

	-- the buildings: window bands (top band lit), a cornice, and a parapet with a gap wherever a bridge arrives
	for i = -1, 1 do
		for j = -1, 1 do
			local x, z, h = i * G, j * G, heights[i][j]
			k.box(x, z, R, h, R, concrete, M.Concrete)
			k.box(x, z, R + 1.6, 1, R + 1.6, dark, M.Concrete, 0, h - 2.5)
			for b, y in {h * 0.25, h * 0.5, h * 0.75} do
				for _, s in {-1, 1} do
					local lit = b == 3
					local col = lit and (rng:NextNumber() > 0.5 and cyan or warm) or C(60, 80, 100)
					local mat = lit and M.Neon or M.Glass
					k.box(x, z + s * (R / 2 + 0.15), R - 6, 2.4, 0.3, col, mat, 0, y)
					k.box(x + s * (R / 2 + 0.15), z, 0.3, 2.4, R - 6, col, mat, 0, y)
				end
			end
			local r = roof(i, j)
			local gap = {{0, 10, 0, 3}}
			r.wall(0, -R / 2 + 0.5, "x", R, 3, 1, j > -1 and gap or nil, dark, M.Concrete)
			r.wall(0, R / 2 - 0.5, "x", R, 3, 1, j < 1 and gap or nil, dark, M.Concrete)
			r.wall(-R / 2 + 0.5, 0, "z", R - 2, 3, 1, i > -1 and gap or nil, dark, M.Concrete)
			r.wall(R / 2 - 0.5, 0, "z", R - 2, 3, 1, i < 1 and gap or nil, dark, M.Concrete)
		end
	end

	-- bridges: steel ramps from the lower roof up to the higher one, with glowing rails on both sides
	local function bridge(x0, z0, run, rise, yaw, low, alongX)
		k.ramp(x0, z0, 8, run, rise, yaw, steel, M.DiamondPlate, low - 0.5)
		for _, s in {-4.2, 4.2} do
			k.ramp(alongX and x0 or x0 + s, alongX and z0 + s or z0, 0.3, run, rise, yaw, cyan, M.Neon, low + 1.5)
		end
	end
	for i = -1, 0 do
		for j = -1, 1 do
			local ha, hb = heights[i][j], heights[i + 1][j]
			local xa, xb = i * G + R / 2, (i + 1) * G - R / 2
			if ha < hb then bridge(xa, j * G, xb - xa, hb - ha, -math.pi / 2, ha, true)
			else bridge(xb, j * G, xb - xa, ha - hb, math.pi / 2, hb, true) end
		end
	end
	for i = -1, 1 do
		for j = -1, 0 do
			local ha, hb = heights[i][j], heights[i][j + 1]
			local za, zb = j * G + R / 2, (j + 1) * G - R / 2
			if ha < hb then bridge(i * G, za, zb - za, hb - ha, math.pi, ha, false)
			else bridge(i * G, zb, zb - za, ha - hb, 0, hb, false) end
		end
	end

	-- centre (36): two-storey control building with a helipad on its roof
	local r = roof(0, 0)
	r.house(0, 0, 30, 24, {floors = 2, fh = 11, color = C(70, 76, 92), mat = M.Concrete, trim = cyan, trimMat = M.Neon,
		floorColor = C(50, 54, 66), floorMat = M.Metal, stairColor = steel, stairMat = M.DiamondPlate, doors = {N = {0}, S = {0}, E = {0}}})
	r.cyl(0, 0, 0.3, 14, C(54, 58, 66), M.Concrete, 22)
	for _, dx in {-2, 2} do r.neon(dx, 22.35, 0, 1, 0.1, 6, warm) end
	r.neon(0, 22.35, 0, 3, 0.1, 1, warm)
	r.box(-12, -10, 0.6, 5, 0.6, dark, M.Metal, 0, 22)
	r.lamp(-12, 27.6, -10, red, 30, 1.5)
	r.box(-26, -20, 7, 4, 5, steel, M.Metal); r.box(26, 20, 7, 4, 5, steel, M.Metal)
	r.cyl(24, -24, 3, 3, dark, M.Metal); r.cyl(-24, 24, 3, 3, dark, M.Metal)
	r.box(-24, 14, 2, 3.5, 10, concrete, M.Concrete); r.box(24, -14, 2, 3.5, 10, concrete, M.Concrete)
	r.spawn(-18, -28); r.spawn(18, 28); r.spawn(0, 4)
	keep(r)

	-- north-west (36): rooftop garden with a fountain, hedges, trees in planters and a gazebo
	r = roof(-1, -1)
	r.cyl(0, 0, 1.2, 12, concrete, M.Concrete)
	r.cyl(0, 0, 0.3, 10.5, C(80, 160, 220), M.Glass, 1).Transparency = 0.3
	r.cyl(0, 0, 4, 1.5, concrete, M.Concrete, 1.2)
	r.box(-20, -12, 16, 3, 2.5, leaf, M.Grass); r.box(12, -22, 2.5, 3, 14, leaf, M.Grass)
	r.box(-22, 18, 2.5, 6, 14, leaf, M.Grass); r.box(20, 10, 14, 6, 2.5, leaf, M.Grass)
	for _, p in {{-28, -28}, {28, -28}, {-28, 28}, {28, 28}} do
		r.box(p[1], p[2], 6, 1.5, 6, concrete, M.Concrete)
		r.tree(p[1], p[2], 0.6)
	end
	for _, dx in {-4, 4} do for _, dz in {-4, 4} do r.box(22 + dx, -20 + dz, 0.6, 7, 0.6, wood, M.Wood) end end
	r.box(22, -20, 11, 0.6, 11, C(150, 60, 50), M.WoodPlanks, 0, 7)
	r.box(22, -20, 6, 1.5, 2, wood, M.WoodPlanks)
	r.box(0, 10, 6, 1.5, 2, wood, M.WoodPlanks); r.box(0, -10, 6, 1.5, 2, wood, M.WoodPlanks)
	r.post(-10, 14, 9, warm)
	r.spawn(-10, -26); r.spawn(26, -4); r.spawn(-24, 4)
	keep(r)

	-- north (42): construction site, a steel deck you can climb, a tower crane, girders and site clutter
	r = roof(0, -1)
	r.slab(-1, -16, 38, 16, 12, nil, steel, M.DiamondPlate)
	for _, c in {{-19.5, -23.5}, {-1, -23.5}, {17.5, -23.5}, {-19.5, -8.5}, {-1, -8.5}} do r.box(c[1], c[2], 1.2, 11, 1.2, orange, M.Metal) end
	for _, c in {{-19.5, -23.5}, {-1, -23.5}, {17.5, -23.5}} do r.box(c[1], c[2], 1.2, 7, 1.2, orange, M.Metal, 0, 12) end
	r.box(-1, -23.6, 38, 3, 0.8, orange, M.Metal, 0, 12) -- girder along the back of the deck (cover up top)
	r.box(-10, -8.6, 18, 1, 0.5, yellow, M.Metal, 0, 13) -- front rail
	r.ramp(-34, -16, 6, 14, 12, -math.pi / 2, steel, M.DiamondPlate) -- climbs from the west edge, clear of the bridge paths
	r.box(28, -28, 3, 56, 3, yellow, M.Metal)
	r.box(8, -28, 64, 2, 2, yellow, M.Metal, 0, 56)
	r.box(36, -28, 5, 4, 4, concrete, M.Concrete, 0, 52)
	r.box(-12, -28, 0.2, 26, 0.2, dark, M.Metal, 0, 30).CanCollide = false
	r.box(-12, -28, 10, 1, 1.5, orange, M.Metal, 0, 29)
	r.lamp(28, 57.5, -28, red, 30, 1.5)
	r.box(-22, 15, 14, 1, 1.5, orange, M.Metal); r.box(-22, 17, 14, 1, 1.5, orange, M.Metal); r.box(-22, 16, 14, 1, 1.5, orange, M.Metal, 0, 1)
	r.box(-8, 24, 5, 3, 4, C(200, 195, 180), M.Fabric)
	r.box(22, 18, 4, 2, 6, yellow, M.Metal); r.ball(22, 4, 18, 5, orange, M.Metal)
	r.box(-28, 28, 4, 8, 4, C(50, 110, 200), M.SmoothPlastic)
	r.box(14, 26, 10, 3, 1, orange, M.SmoothPlastic); r.box(-10, 6, 10, 3, 1, orange, M.SmoothPlastic)
	r.box(8, 4, 2, 7, 10, C(190, 150, 100), M.WoodPlanks)
	r.post(-28, -6, 9, warm)
	r.spawn(-10, -16); r.spawn(-10, -16, 15); r.spawn(-16, 28)
	keep(r)

	-- north-east (36): utility roof, wooden water tower, air-con units, solar panels and a maintenance shed
	r = roof(1, -1)
	for _, dx in {-6, 6} do for _, dz in {-6, 6} do r.box(18 + dx, -18 + dz, 1.2, 20, 1.2, C(110, 80, 60), M.Wood) end end
	r.box(18, -18, 14, 0.6, 14, C(110, 80, 60), M.WoodPlanks, 0, 20)
	r.cyl(18, -18, 12, 13, C(150, 110, 80), M.WoodPlanks, 20.6)
	for _, y in {24, 28} do r.cyl(18, -18, 0.5, 13.6, dark, M.Metal, y) end
	r.cyl(18, -18, 2, 9, dark, M.Metal, 32.6)
	r.lamp(18, 19, -18, warm, 40, 1.5)
	for _, p in {{-22, -24}, {-10, -24}, {-22, -12}, {-10, -12}} do
		r.box(p[1], p[2], 7, 5, 5, C(170, 174, 180), M.Metal)
		r.cyl(p[1], p[2], 0.6, 4, dark, M.Metal, 5)
	end
	r.pipe(-30, -28, -30, 8, 2, 1.6)
	for _, x in {-24, -14} do
		for _, z in {10, 22} do
			r.ramp(x, z, 8, 4, 2, 0, C(30, 40, 80), M.Glass, 1.5)
			for _, dx in {-3.5, 3.5} do r.box(x + dx, z - 0.4, 0.4, 1.5, 0.4, dark, M.Metal); r.box(x + dx, z - 3.6, 0.4, 3.5, 0.4, dark, M.Metal) end
		end
	end
	r.house(16, 14, 16, 18, {floors = 1, fh = 10, color = C(150, 156, 166), mat = M.Metal, trim = yellow, trimMat = M.Metal,
		floorColor = C(90, 96, 104), floorMat = M.Metal, stairColor = steel, stairMat = M.DiamondPlate, doors = {S = {2}, N = {2}}})
	r.spawn(-2, -26); r.spawn(26, 4); r.spawn(-20, 30); r.spawn(19, 14)
	keep(r)

	-- west (30): two-storey office penthouse with desks, and a terrace with umbrellas and planters
	r = roof(-1, 0)
	r.house(0, 0, 36, 28, {floors = 2, fh = 11, color = C(215, 220, 228), mat = M.SmoothPlastic, trim = dark, trimMat = M.Metal,
		floorColor = C(120, 110, 100), floorMat = M.Fabric, stairColor = steel, stairMat = M.DiamondPlate, doors = {E = {-6, 6}, N = {6}, S = {6}}})
	for _, p in {{0, -6}, {0, 6}, {8, -6}, {8, 6}} do r.box(p[1], p[2], 5, 3, 3, C(140, 100, 70), M.Wood) end
	r.lamp(4, 9.5, 0, warm, 26, 1)
	for n, p in {{-26, -26}, {26, -26}, {-26, 26}, {26, 26}} do umbrella(r, p[1], p[2], n % 2 == 0 and C(200, 70, 60) or C(60, 140, 200)) end
	r.box(-30, 0, 2, 3, 14, leaf, M.Grass)
	r.spawn(-28, -12); r.spawn(24, -18); r.spawn(4, 0); r.spawn(-4, 0, 14); r.spawn(22, 18)
	keep(r)

	-- east (42): giant billboard with a sniper catwalk in front of it, a small rooftop bar, crates
	r = roof(1, 0)
	for _, z in {-20, -7, 7, 20} do r.box(31, z, 1.5, 26, 1.5, dark, M.Metal) end
	r.box(31.5, 0, 1, 14, 46, C(250, 120, 70), M.SmoothPlastic, 0, 12)
	r.box(30.9, 0, 0.2, 3, 40, C(255, 230, 120), M.SmoothPlastic, 0, 20)
	r.box(30.9, -8, 0.2, 2, 22, C(60, 50, 80), M.SmoothPlastic, 0, 15)
	for _, y in {12, 26} do r.neon(30.8, y, 0, 0.3, 0.5, 46, warm) end
	for _, z in {-23, 23} do r.neon(30.8, 19, z, 0.3, 14, 0.5, warm) end
	r.lamp(29, 28, 0, warm, 40, 1.5)
	r.box(26, -3, 5, 1, 50, steel, M.DiamondPlate, 0, 7)
	for _, z in {-26, -3, 20} do r.box(26, z, 0.8, 7, 0.8, dark, M.Metal) end
	r.box(23.7, 1, 0.4, 2.5, 42, steel, M.Metal, 0, 8) -- waist-high wall along the catwalk (cover for snipers)
	r.ramp(8, -26, 5, 15.5, 8, -math.pi / 2, steel, M.DiamondPlate)
	r.house(-16, 16, 18, 18, {floors = 1, fh = 10, color = C(60, 40, 60), mat = M.Brick, trim = C(255, 0, 200), trimMat = M.Neon,
		floorColor = C(60, 50, 50), floorMat = M.WoodPlanks, stairColor = steel, stairMat = M.DiamondPlate, doors = {N = {0}, E = {0}}})
	r.neon(-16, 14.5, 7, 10, 1.5, 0.4, C(255, 0, 200))
	r.lamp(-16, 8.5, 18, C(255, 0, 200), 22, 1)
	r.box(-20, -20, 7, 5, 5, steel, M.Metal)
	r.crates(6, -16, 4, 0.3, 2); r.barrel(10, -12); r.crates(14, 24, 4, 0.5)
	r.spawn(26, 10, 11); r.spawn(-26, -6); r.spawn(-14, 16); r.spawn(0, 22)
	keep(r)

	-- south-west (36): pool deck with a raised pool, loungers, a hot tub and a cabana
	r = roof(-1, 1)
	r.box(-16, -21.5, 25, 1.5, 1, white, M.Concrete); r.box(-16, -6.5, 25, 1.5, 1, white, M.Concrete)
	r.box(-28.5, -14, 1, 1.5, 14, white, M.Concrete); r.box(-3.5, -14, 1, 1.5, 14, white, M.Concrete)
	r.box(-16, -14, 24, 0.2, 14, C(90, 180, 230), M.SmoothPlastic)
	local water = r.box(-16, -14, 24, 1.1, 14, C(60, 150, 230), M.Glass, 0, 0.2)
	water.Transparency = 0.45; water.CanCollide = false
	r.box(-16, -24, 2, 2, 2, concrete, M.Concrete); r.box(-16, -21, 2, 0.4, 6, white, M.SmoothPlastic, 0, 2)
	for _, x in {-24, -16, -8} do r.box(x, 3, 2.5, 1, 6, white, M.Fabric) end
	umbrella(r, -20, 3, C(240, 200, 60)); umbrella(r, -12, 3, C(60, 180, 160))
	r.cyl(18, -18, 2, 10, white, M.Concrete)
	r.cyl(18, -18, 0.3, 9, C(80, 170, 220), M.Glass, 1.6).Transparency = 0.3
	r.house(-20, 22, 16, 18, {floors = 1, fh = 10, color = C(235, 225, 200), mat = M.WoodPlanks, trim = C(60, 150, 200), trimMat = M.Wood,
		floorColor = C(150, 110, 76), floorMat = M.WoodPlanks, doors = {N = {0}, E = {0}}})
	r.box(16, 20, 10, 3.5, 3, C(140, 100, 70), M.Wood)
	r.tree(24, -26, 0.7); r.tree(26, 26, 0.7)
	r.post(6, -26, 9, warm)
	r.spawn(-24, -28); r.spawn(8, 24); r.spawn(-17, 22); r.spawn(24, -6)
	keep(r)

	-- south (30): radio mast, satellite dishes, generators and a two-storey equipment building
	r = roof(0, 1)
	r.box(20, 16, 6, 3, 6, concrete, M.Concrete)
	for n = 0, 4 do r.box(20, 16, 2, 10, 2, n % 2 == 0 and white or red, M.Metal, 0, 3 + n * 10) end
	r.lamp(20, 53.6, 16, red, 30, 1.5)
	local base = V(o.X, o.Y + heights[0][1], o.Z + G)
	for _, d in {{-22, -22, 0.6}, {-28, 8, 2.4}} do
		r.box(d[1], d[2], 1, 4, 1, dark, M.Metal)
		part(folder, V(0.6, 7, 7), CFrame.new(base + V(d[1], 5.5, d[2])) * CFrame.Angles(0, d[3], 0) * CFrame.Angles(0, 0, math.rad(-55)),
			C(230, 230, 230), M.SmoothPlastic, {Shape = Enum.PartType.Cylinder})
	end
	r.house(-12, 20, 20, 20, {floors = 2, fh = 11, color = C(110, 116, 126), mat = M.Concrete, trim = yellow, trimMat = M.Metal,
		floorColor = C(90, 96, 104), floorMat = M.Metal, stairColor = steel, stairMat = M.DiamondPlate, doors = {N = {0}, E = {0}}})
	r.box(8, -20, 6, 4, 4, yellow, M.Metal); r.box(-8, -20, 6, 4, 4, yellow, M.Metal)
	r.box(16, -6, 10, 3.5, 2, concrete, M.Concrete)
	r.post(2, 8, 9, warm)
	r.spawn(22, -22); r.spawn(-12, 20); r.spawn(6, 26); r.spawn(26, -4)
	keep(r)

	-- south-east (36): brick warehouse, a walk-through container, crates, pallets and a forklift
	r = roof(1, 1)
	r.house(14, 14, 28, 20, {floors = 2, fh = 11, color = C(150, 90, 70), mat = M.Brick, trim = C(70, 60, 55), trimMat = M.Concrete,
		doors = {N = {0}, S = {0}, E = {0}}})
	r.lamp(14, 9.5, 14, warm, 28, 1.2)
	r.container(-16, -20, "x", C(50, 100, 170), true)
	r.crates(14, -20, 5, 0.2, 2); r.crates(22, -14, 4, 0.5); r.crates(-22, 14, 5, 0, 2); r.crates(-14, 24, 4, 0.4)
	r.box(6, -28, 5, 0.5, 5, C(150, 110, 70), M.WoodPlanks); r.crates(6, -28, 3, 0.1, 1)
	r.box(24, -26, 4, 3, 6, yellow, M.Metal); r.box(24, -29.5, 3, 6, 0.5, dark, M.Metal)
	for _, dx in {-1.6, 1.6} do r.box(24 + dx, -24, 0.3, 3, 0.3, dark, M.Metal, 0, 3) end
	r.box(24, -24.5, 3.6, 0.4, 3.6, dark, M.Metal, 0, 6)
	r.spawn(-20, 4); r.spawn(16, 12); r.spawn(28, -4); r.spawn(-24, 28)
	keep(r)

	-- the city far below (you die before you reach it) and a ring of skyscrapers around the edge
	part(folder, V(900, 1, 900), CFrame.new(o.X, o.Y - 0.5, o.Z), C(50, 52, 58), M.Asphalt)
	for _, n in {-50, 50} do
		k.box(n, 0, 0.8, 0.1, 420, C(220, 190, 60), M.SmoothPlastic)
		k.box(0, n, 420, 0.1, 0.8, C(220, 190, 60), M.SmoothPlastic)
	end
	for n = 1, 22 do
		local a = n / 22 * math.pi * 2
		local w, h = rng:NextInteger(30, 50), rng:NextInteger(70, 160)
		local x, z = math.cos(a) * 280, math.sin(a) * 280
		k.box(x, z, w, h, w, concrete, M.Concrete, -a)
		for y = 10, h - 4, 12 do k.neon(0, 0, 0, 1, 1.5, w * 0.8, rng:NextNumber() > 0.5 and cyan or warm).CFrame = CFrame.new(o.X + x - math.cos(a) * (w / 2 + 0.2), o.Y + y, o.Z + z - math.sin(a) * (w / 2 + 0.2)) * CFrame.Angles(0, -a, 0) end
	end
	return spawns, o.Y + 10 -- fall below the rooftops and you're out
end

---------------------------------------------------------------------------------------
-- Foundry, 300 x 300 (was 240 with random crates). Lava river across the middle with a casting island under a gantry
-- and a ladle; casting hall, conveyor line and ore yard to the north; storage racks, a control room on stilts and a tank
-- farm to the south; high catwalks along the east and west walls cross the river. Darker, so the lava carries the scene.
builders.Foundry = function(o, folder)
	local k = kit(o, folder)
	local steel, rust, lavaC = C(86, 90, 100), C(120, 70, 50), C(255, 100, 25)
	local dark, yellow, brick = C(46, 46, 52), C(220, 170, 40), C(110, 62, 48)
	local warmLight = C(255, 200, 120)
	local rng = Random.new(44)
	local S = 300
	local h = S / 2
	k.arena(S, 30, nil, nil, C(66, 54, 50), M.CorrodedMetal)
	-- floor either side of the lava river (the river runs along X, z -14..14)
	local bank = h - 14
	part(folder, V(S, 2, bank), CFrame.new(o.X, o.Y - 1, o.Z + 14 + bank / 2), steel, M.DiamondPlate)
	part(folder, V(S, 2, bank), CFrame.new(o.X, o.Y - 1, o.Z - 14 - bank / 2), steel, M.DiamondPlate)
	part(folder, V(S, 1, 28), CFrame.new(o.X, o.Y - 4, o.Z), C(60, 20, 10), M.Slate)
	local lava = part(folder, V(S, 2, 28), CFrame.new(o.X, o.Y - 1.5, o.Z), lavaC, M.Neon)
	lava.Touched:Connect(function(hit)
		local hum = hit.Parent and hit.Parent:FindFirstChildOfClass("Humanoid")
		if hum then hum.Health = 0 end
	end)
	for _, x in {-125, -55, 55, 125} do k.lamp(x, 3, 0, lavaC, 50, 2) end
	-- side bridges
	for _, x in {-90, 90} do
		k.box(x, 0, 12, 1, 34, steel, M.DiamondPlate, 0, -0.5)
		for _, s in {-1, 1} do k.box(x + s * 5.8, 0, 0.4, 1.2, 30, yellow, M.Metal, 0, 0.5) end
	end

	-- casting island in the middle of the river: crucible under a gantry, a ladle pouring into it
	k.box(0, 0, 44, 2, 36, steel, M.DiamondPlate, 0, -2)
	for _, s in {-1, 1} do k.box(s * 21, 0, 2, 3, 28, dark, M.Metal) end
	k.cyl(0, 0, 4, 14, dark, M.Metal)
	local pit = k.cyl(0, 0, 0.4, 11.5, lavaC, M.Neon, 3.8)
	local pl = Instance.new("PointLight"); pl.Color = lavaC; pl.Range = 45; pl.Brightness = 2.5; pl.Parent = pit
	for _, x in {-18, 18} do for _, z in {-16, 16} do k.box(x, z, 2, 32, 2, yellow, M.Metal) end end
	for _, z in {-16, 16} do k.box(0, z, 38, 2, 2, yellow, M.Metal, 0, 32) end
	k.box(6, 0, 3, 2, 34, yellow, M.Metal, 0, 30)
	for _, z in {-2.5, 2.5} do k.box(6, z, 0.25, 10, 0.25, dark, M.Metal, 0, 20).CanCollide = false end
	part(folder, V(9, 9, 9), CFrame.new(o.X + 7, o.Y + 15.5, o.Z) * CFrame.Angles(0, 0, math.rad(125)), dark, M.Metal, {Shape = Enum.PartType.Cylinder})
	k.neon(0.8, 10.3, 0, 1.6, 12.6, 1.6, C(255, 140, 40)) -- the pour, from the low side of the ladle lip into the crucible

	-- north-west: two-storey casting hall with glowing moulds on the floor
	k.house(-90, -92, 44, 30, {floors = 2, fh = 11, color = brick, mat = M.Brick, trim = rust, trimMat = M.CorrodedMetal,
		floorColor = C(70, 66, 64), floorMat = M.Concrete, stairColor = steel, stairMat = M.DiamondPlate, doors = {S = {-10, 10}, E = {0}, N = {6}}})
	for _, x in {-82, -72} do
		for _, z in {-98, -86} do
			k.box(x, z, 6, 1.5, 4, dark, M.Metal)
			k.neon(x, 1.55, z, 5, 0.1, 3, lavaC)
		end
	end
	k.lamp(-90, 9.5, -92, lavaC, 30, 1.2)

	-- north: conveyor belts carrying hot ingots, and a big press you can walk under
	for _, c in {{-10, -48, 44}, {20, -118, 40}} do
		k.box(c[1], c[2], c[3], 2.5, 4, dark, M.Metal)
		k.box(c[1], c[2], c[3], 0.3, 3.4, C(30, 30, 34), M.Fabric, 0, 2.5)
		for x = c[1] - c[3] / 2 + 4, c[1] + c[3] / 2 - 4, 8 do k.neon(x, 3.3, c[2], 3, 1, 1.6, C(255, 150, 60)) end
	end
	for _, dx in {-7, 7} do for _, dz in {-4, 4} do k.box(10 + dx, -82 + dz, 2, 14, 2, rust, M.Metal) end end
	k.box(10, -82, 18, 5, 12, rust, M.CorrodedMetal, 0, 14)
	k.box(10, -82, 1.5, 2, 1.5, dark, M.Metal, 0, 12)
	k.box(10, -82, 8, 4, 6, dark, M.Metal, 0, 8)
	k.box(10, -82, 10, 1, 8, dark, M.Metal)
	for _, b in {{-36, -60}, {-34, -63}, {38, -100}, {-50, -110}} do k.barrel(b[1], b[2], yellow) end

	-- north-east: ore yard, ore piles, a hopper on legs, mine rails with carts
	for _, r in {{90, -60, 9}, {125, -115, 10}, {70, -125, 8}, {120, -70, 7}} do k.rock(r[1], r[2], r[3], rng, C(90, 70, 60)) end
	for _, dx in {-6, 6} do for _, dz in {-6, 6} do k.box(95 + dx, -95 + dz, 1.5, 16, 1.5, rust, M.Metal) end end
	k.box(95, -95, 14, 8, 14, rust, M.CorrodedMetal, 0, 16)
	k.box(95, -95, 4, 4, 4, dark, M.Metal, 0, 12)
	for _, dx in {-2, 2} do k.box(105 + dx, -80, 0.4, 0.4, 110, C(110, 104, 96), M.Metal) end
	for _, z in {-50, -110} do
		k.box(105, z, 4.4, 0.6, 5, dark, M.Metal, 0, 0.4)
		k.box(105, z, 4, 3, 6, C(80, 70, 60), M.Metal, 0, 1)
		k.box(105, z, 3.4, 1, 5, C(90, 70, 60), M.Rock, 0, 3.6)
	end
	k.post(70, -40, 12, warmLight)

	-- south-west: storage racks (full-height cover) with crates, and a forklift
	for _, x in {-118, -100, -82} do
		k.box(x, 95, 3, 12, 34, dark, M.Metal)
		for _, y in {4, 8} do k.box(x, 95, 3.6, 0.4, 34, yellow, M.Metal, 0, y) end
		for _, z in {85, 100} do k.box(x, z, 3.2, 3, 4, C(140, 98, 62), M.Wood, 0, 4.4) end
	end
	k.box(-60, 75, 4, 3, 6, yellow, M.Metal); k.box(-60, 71.5, 3, 6, 0.5, dark, M.Metal)
	for _, dx in {-1.6, 1.6} do k.box(-60 + dx, 77.5, 0.3, 3, 0.3, dark, M.Metal, 0, 3) end
	k.box(-60, 76.5, 3.6, 0.4, 3.6, dark, M.Metal, 0, 6)
	k.crates(-60, 140, 5, 0.2, 2); k.crates(-72, 132, 4, 0.6)
	k.post(-70, 112, 12, warmLight)

	-- south: control room on stilts overlooking the river, ramp up from the back
	for _, dx in {-13, 13} do for _, dz in {-8, 8} do k.box(dx, 80 + dz, 1.5, 11, 1.5, rust, M.Metal) end end
	k.box(0, 80, 30, 1, 20, steel, M.DiamondPlate, 0, 11)
	k.ramp(0, 120, 6, 30, 12, 0, steel, M.DiamondPlate)
	k.box(0, 70.5, 30, 2.5, 1, steel, M.Metal, 0, 12)
	for _, s in {-1, 1} do k.box(s * 14.5, 80, 1, 2.5, 19, steel, M.Metal, 0, 12) end
	k.wall(0, 73.5, "x", 16, 8, 1, {{-4, 5, 3, 3}, {4, 5, 3, 3}}, dark, M.Metal, 12)
	k.wall(0, 82.5, "x", 16, 8, 1, {{-5.5, 3, 3, 3}, {0, 4, 0, 7}, {5.5, 3, 3, 3}}, dark, M.Metal, 12)
	for _, s in {-1, 1} do k.wall(s * 7.5, 78, "z", 8, 8, 1, {{0, 4, 3, 3}}, dark, M.Metal, 12) end
	k.box(0, 78, 17, 0.6, 11, dark, M.Metal, 0, 20)
	k.box(0, 75.5, 10, 2, 2, C(30, 32, 40), M.Metal, 0, 12) -- console, low enough to see out over
	k.neon(0, 14.3, 75.2, 8, 0.6, 0.2, C(40, 140, 190))
	k.lamp(0, 19, 78, C(120, 200, 255), 20, 1)

	-- south-east: tank farm with pipes and a pump house
	k.tank(95, 60, 16, 18, C(160, 160, 150)); k.tank(125, 95, 12, 14, C(160, 160, 150)); k.tank(85, 115, 12, 14, C(150, 140, 120))
	k.pipe(103, 60, 125, 60, 9, 1.6); k.pipe(125, 60, 125, 89, 9, 1.6); k.pipe(85, 68, 85, 109, 9, 1.6)
	k.house(120, 40, 22, 18, {floors = 1, fh = 10, color = C(96, 100, 108), mat = M.Metal, trim = yellow, trimMat = M.Metal,
		floorColor = C(70, 66, 64), floorMat = M.Concrete, stairColor = steel, stairMat = M.DiamondPlate, doors = {N = {0}, S = {0}, E = {0}}})
	k.post(70, 95, 12, warmLight)

	-- high catwalks along the east and west walls (top at 14), crossing the river, ramps at both ends
	for _, s in {-1, 1} do
		local x = s * 135
		k.box(x, 0, 6, 1, 200, steel, M.DiamondPlate, 0, 13)
		k.box(x - s * 2.8, 0, 0.4, 2.5, 200, rust, M.Metal, 0, 14)
		for z = -90, 90, 30 do if math.abs(z) > 16 then k.box(x, z, 1.5, 13, 1.5, rust, M.Metal) end end
		k.ramp(x, -130, 6, 30, 14, math.pi, steel, M.DiamondPlate)
		k.ramp(x, 130, 6, 30, 14, 0, steel, M.DiamondPlate)
		k.lamp(s * 147, 20, 0, warmLight, 45, 1.5)
	end

	-- pipes along the walls, chimneys in the corners
	for _, s in {-1, 1} do
		part(folder, V(S - 16, 2.4, 2.4), CFrame.new(o.X, o.Y + 10, o.Z + s * (h - 2)), rust, M.CorrodedMetal, {Shape = Enum.PartType.Cylinder})
		part(folder, V(S - 16, 2.4, 2.4), CFrame.new(o.X + s * (h - 2), o.Y + 22, o.Z) * CFrame.Angles(0, math.pi / 2, 0), rust, M.CorrodedMetal, {Shape = Enum.PartType.Cylinder})
		for _, sx in {-1, 1} do k.cyl(sx * 120, s * 140, 50, 10, rust, M.CorrodedMetal) end
	end

	-- low cover on both banks
	for _, c in {{-45, -28, 0}, {45, -30, 0}, {-30, -62, 1.57}, {55, -75, 0.4}, {-40, -130, 0}, {40, -140, 0},
		{-45, 28, 0}, {45, 30, 0}, {-35, 55, 1.57}, {40, 60, 0.5}, {-40, 130, 0}, {30, 135, 0}} do
		k.box(c[1], c[2], 9, 3.5, 3, rust, M.CorrodedMetal, c[3])
	end
	-- roof trusses resting on the walls, stacked steel coils, piles of girders
	for _, x in {-100, -50, 50, 100} do k.box(x, 0, 2, 3, S, dark, M.Metal, 0, 30) end
	for _, g in {{-40, -95}, {50, -50}, {-10, 45}, {60, 125}} do
		for _, c in {{0, -3.5, 3}, {0, 3.5, 3}, {0, 0, 8.6}} do
			part(folder, V(4, 6, 6), CFrame.new(o.X + g[1] + c[1], o.Y + c[3], o.Z + g[2] + c[2]), C(140, 146, 156), M.Metal, {Shape = Enum.PartType.Cylinder})
		end
	end
	for _, g in {{-80, -40}, {80, 40}, {-100, -130}} do
		for n = 0, 2 do k.box(g[1], g[2] + (n == 1 and 0 or (n - 1) * 1.8), 16, 1.2, 1.6, rust, M.Metal, 0, n == 1 and 1.2 or 0) end
	end
	-- south: one-storey pattern shop
	k.house(-40, 110, 26, 20, {floors = 1, fh = 10, color = C(120, 104, 90), mat = M.WoodPlanks, trim = rust, trimMat = M.Metal,
		floorColor = C(90, 70, 50), floorMat = M.WoodPlanks, stairColor = steel, stairMat = M.DiamondPlate, doors = {N = {0}, E = {0}, S = {0}}})
	for _, z in {104, 114} do k.box(-32, z, 6, 3, 3, C(140, 98, 62), M.Wood) end

	-- 28 spawns: both banks, the hall (both floors), racks, the pattern shop, the control room, catwalks and the island
	for _, p in {{-95, -92}, {-130, -40}, {-60, -40}, {-20, -30}, {10, -60}, {30, -100}, {-30, -140}, {75, -30}, {130, -40},
		{60, -100}, {100, -135}, {-109, 95}, {-91, 95}, {-60, 40}, {0, 80}, {20, 120}, {60, 80}, {100, 95}, {122, 40},
		{40, 40}, {-30, 35}, {-12, 8}, {-36, 110}, {-20, 85}} do
		k.spawn(p[1], p[2])
	end
	k.spawn(-95, -92, 14); k.spawn(0, 80, 15); k.spawn(-135, -60, 17); k.spawn(135, 60, 17)
	return k.Spawns
end

---------------------------------------------------------------------------------------
-- The all-indoor map: endless-looking yellow rooms under a low ceiling of buzzing light panels, 252 x 252.
-- A 14 x 14 grid of 18-stud cells. A maze is carved first (so every cell is reachable), then extra walls are opened
-- so routes loop, then five rooms are cleared: pillar hall in the middle, office (north-west), storage (north-east),
-- flooded rooms (south-west) and a cubicle farm with half the lights out (south-east). Same seed, same map every round.
builders.Backrooms = function(o, folder)
	local k = kit(o, folder)
	local N, CELL, H = 14, 18, 12 -- cells per side, cell size, ceiling height
	local S = N * CELL
	local carpet, paper, paper2, ceil = C(176, 152, 90), C(214, 198, 128), C(206, 190, 118), C(222, 214, 180)
	local panelOn, panelOff = C(255, 250, 225), C(190, 186, 170)
	local rng = Random.new(77)
	k.arena(S, H, carpet, M.Carpet, paper, M.Plaster)
	local function hide(p) p:SetAttribute("NoPreview", true); return p end -- keeps the vote card's mini view open-topped
	hide(part(folder, V(S + 4, 1, S + 4), CFrame.new(o.X, o.Y + H + 0.5, o.Z), ceil, M.Plaster))
	for n = -S / 2 + 6, S / 2 - 6, 6 do -- ceiling tile grid
		hide(k.box(n, 0, 0.15, 0.1, S, C(170, 162, 130), M.SmoothPlastic, 0, H - 0.1)).CanCollide = false
		hide(k.box(0, n, S, 0.1, 0.15, C(170, 162, 130), M.SmoothPlastic, 0, H - 0.1)).CanCollide = false
	end

	local function cx(i) return (i - (N - 1) / 2) * CELL end
	-- rooms in cell coordinates {i0, i1, j0, j1}: every wall inside one is removed
	local rooms = {hall = {5, 8, 5, 8}, office = {1, 3, 1, 3}, storage = {10, 12, 1, 2}, flood = {1, 3, 10, 12}, cubes = {9, 12, 9, 12}}
	local function roomOf(i, j)
		for name, r in rooms do if i >= r[1] and i <= r[2] and j >= r[3] and j <= r[4] then return name end end
		return nil
	end
	-- walls: v[i][j] between cell (i,j) and (i+1,j); h[i][j] between (i,j) and (i,j+1). true = wall stays
	local v, h = {}, {}
	for i = 0, N - 1 do v[i], h[i] = {}, {} for j = 0, N - 1 do v[i][j], h[i][j] = true, true end end
	-- maze (depth-first backtracker) so every cell connects
	local seen, stack = {[0] = true}, {{0, 0}}
	while #stack > 0 do
		local c = stack[#stack]
		local opts = {}
		for _, d in {{1, 0}, {-1, 0}, {0, 1}, {0, -1}} do
			local ni, nj = c[1] + d[1], c[2] + d[2]
			if ni >= 0 and ni < N and nj >= 0 and nj < N and not seen[ni * N + nj] then table.insert(opts, {ni, nj, d}) end
		end
		if #opts == 0 then table.remove(stack) else
			local pick = opts[rng:NextInteger(1, #opts)]
			local d = pick[3]
			if d[1] == 1 then v[c[1]][c[2]] = false elseif d[1] == -1 then v[pick[1]][c[2]] = false
			elseif d[2] == 1 then h[c[1]][c[2]] = false else h[c[1]][pick[2]] = false end
			seen[pick[1] * N + pick[2]] = true
			table.insert(stack, {pick[1], pick[2]})
		end
	end
	-- open extra walls so there are loops (an FPS maze with dead ends everywhere plays badly), then clear the rooms
	for i = 0, N - 1 do
		for j = 0, N - 1 do
			if rng:NextNumber() < Config.BackroomsOpenness then v[i][j] = false end
			if rng:NextNumber() < Config.BackroomsOpenness then h[i][j] = false end
			local r = roomOf(i, j)
			if r and roomOf(i + 1, j) == r then v[i][j] = false end
			if r and roomOf(i, j + 1) == r then h[i][j] = false end
		end
	end
	-- draw the walls. Open edges outside rooms are half doorways (a wall with a door-sized hole), half fully open.
	local door = {}
	for i = 0, N - 1 do
		door[i] = {}
		for j = 0, N - 1 do
			for _, e in {{"v", i < N - 1}, {"h", j < N - 1}} do
				if e[2] then
					local wall = (e[1] == "v" and v or h)[i][j]
					local a, b = roomOf(i, j), (e[1] == "v") and roomOf(i + 1, j) or roomOf(i, j + 1)
					local holes
					if not wall then
						holes = false
						if not (a and a == b) and rng:NextNumber() < 0.5 then holes = {{rng:NextInteger(-3, 3), 6, 0, 8.5}} end
					end
					local col = rng:NextNumber() < 0.5 and paper or paper2
					if holes ~= false then
						if e[1] == "v" then k.wall(cx(i) + CELL / 2, cx(j), "z", CELL, H, 1, holes, col, M.Plaster)
						else k.wall(cx(i), cx(j) + CELL / 2, "x", CELL, H, 1, holes, col, M.Plaster) end
						door[i][j .. e[1]] = true
					end
				end
			end
		end
	end
	-- a post at every inside corner a wall touches (hides the joins), and at every corner of the pillar hall
	for a = 0, N - 2 do
		for b = 0, N - 2 do
			local touched = door[a][b .. "v"] or door[a][(b + 1) .. "v"] or door[a][b .. "h"] or door[a + 1][b .. "h"]
			local hall = roomOf(a, b) == "hall" and roomOf(a + 1, b + 1) == "hall"
			if touched or hall then
				local w = hall and 3 or 1.4
				k.box(cx(a) + CELL / 2, cx(b) + CELL / 2, w, H, w, hall and ceil or paper, M.Plaster)
			end
		end
	end

	-- light panels: one per cell; a few are dead, most of the cubicle farm is out; some flicker
	local flicker = {}
	for i = 0, N - 1 do
		for j = 0, N - 1 do
			local dead = rng:NextNumber() < (roomOf(i, j) == "cubes" and 0.6 or 0.08)
			local p = hide(k.box(cx(i), cx(j), 6, 0.2, 3, dead and panelOff or panelOn, dead and M.SmoothPlastic or M.Neon, 0, H - 0.2))
			p.CanCollide = false
			if not dead and i % 3 == 1 and j % 3 == 1 then
				local l = Instance.new("PointLight"); l.Color = C(255, 238, 190); l.Range = 26; l.Brightness = 1; l.Parent = p
			elseif not dead and rng:NextNumber() < 0.04 then table.insert(flicker, p) end
		end
	end
	for _, p in flicker do
		task.spawn(function()
			local r = Random.new()
			while p.Parent do
				task.wait(r:NextNumber(1.5, 6))
				for _ = 1, r:NextInteger(1, 3) do
					p.Material = M.SmoothPlastic; p.Color = panelOff
					task.wait(r:NextNumber(0.04, 0.15))
					p.Material = M.Neon; p.Color = panelOn
					task.wait(r:NextNumber(0.04, 0.2))
				end
			end
		end)
	end

	-- damp stains on the carpet
	for _ = 1, 30 do
		local x, z = rng:NextNumber(-S / 2 + 6, S / 2 - 6), rng:NextNumber(-S / 2 + 6, S / 2 - 6)
		for _ = 1, 2 do -- two overlapping discs make a blotch
			local st = k.cyl(x + rng:NextNumber(-2, 2), z + rng:NextNumber(-2, 2), 0.04, rng:NextNumber(3, 7), C(120, 98, 52), M.Carpet)
			st.CanCollide = false; st.CanQuery = false; st.Transparency = 0.35
		end
	end

	-- pillar hall: one lone chair in the middle
	k.box(-9, 9, 2, 0.4, 2, C(120, 110, 90), M.Fabric, 0.4, 1.6)
	k.box(-8.3, 8.3, 0.3, 2, 2, C(120, 110, 90), M.Fabric, 0.4, 2)
	for _, d in {{-0.8, -0.8}, {0.8, -0.8}, {-0.8, 0.8}, {0.8, 0.8}} do k.box(-9 + d[1], 9 + d[2], 0.2, 1.6, 0.2, C(60, 60, 64), M.Metal) end

	-- office (north-west): desks, a computer, filing cabinets, a water cooler
	local function desk(x, z) -- laminate top on two side panels
		k.box(x, z, 6, 0.3, 3, C(205, 196, 168), M.SmoothPlastic, 0, 2.7)
		for _, s in {-2.85, 2.85} do k.box(x + s, z, 0.3, 2.7, 3, C(150, 142, 120), M.SmoothPlastic) end
	end
	local ox, oz = cx(2), cx(2)
	for _, d in {{-14, -12}, {0, -12}, {14, -12}, {-14, 8}, {14, 8}} do
		desk(ox + d[1], oz + d[2])
		k.box(ox + d[1], oz + d[2] + 2.6, 1.8, 1.6, 1.8, C(60, 60, 70), M.Fabric)
	end
	k.box(ox, oz - 12, 2.4, 2, 2, C(205, 200, 180), M.SmoothPlastic, 0, 3)
	k.box(ox, oz - 10.95, 1.8, 1.4, 0.1, C(80, 140, 120), M.Neon, 0, 3.3)
	for _, z in {-4, 0, 4} do k.box(ox - 24, oz + z, 2.5, 5, 3, C(150, 154, 160), M.Metal) end
	k.box(ox + 24, oz - 4, 2, 4, 2, C(220, 222, 226), M.SmoothPlastic)
	k.cyl(ox + 24, oz - 4, 2, 1.8, C(150, 200, 230), M.Glass, 4).Transparency = 0.3

	-- storage (north-east): stacks of cardboard boxes on pallets
	local sx, sz = cx(11), (cx(1) + cx(2)) / 2
	for _, b in {{-14, -8}, {-4, -10}, {8, -6}, {16, 6}, {-12, 8}, {2, 10}} do
		k.box(sx + b[1], sz + b[2], 5, 0.5, 5, C(150, 112, 70), M.WoodPlanks)
		local n = rng:NextInteger(1, 3)
		for y = 0, n - 1 do k.box(sx + b[1], sz + b[2], 4.4 - y * 0.4, 2.4, 4.4 - y * 0.4, C(180, 140, 90), M.Cardboard, rng:NextNumber(-0.2, 0.2), 0.5 + y * 2.4) end
	end

	-- flooded rooms (south-west): ankle-deep murky water over darker carpet
	local fx, fz = cx(2), cx(11)
	k.box(fx, fz, 3 * CELL, 0.05, 3 * CELL, C(120, 104, 64), M.Carpet).CanCollide = false
	local water = k.box(fx, fz, 3 * CELL, 0.5, 3 * CELL, C(118, 122, 92), M.SmoothPlastic) -- not Glass: Glass mirrors the outdoor sky
	water.Transparency = 0.4; water.CanCollide = false; water.CanQuery = false -- bullets pass through

	-- cubicle farm (south-east): half-height partitions in rows
	local ux, uz = (cx(9) + cx(12)) / 2, (cx(9) + cx(12)) / 2
	for row = -1, 1 do
		for col = -1, 1 do
			local x, z = ux + col * 20, uz + row * 20
			k.box(x, z - 4, 10, 5, 0.6, C(190, 180, 150), M.Fabric)
			k.box(x - 5, z, 0.6, 5, 8, C(190, 180, 150), M.Fabric)
			desk(x + 1, z - 2.2)
		end
	end

	-- an exit sign over a door that leads nowhere in particular
	k.box(cx(13) + CELL / 2 - 0.6, cx(6), 0.3, 1, 3, C(40, 200, 90), M.Neon, 0, H - 2)

	-- 26 spawns: cell centres spread across the maze, plus a few in the rooms
	for i = 0, N - 1 do
		for j = 0, N - 1 do
			if (i * 5 + j * 3) % 7 == 0 and not roomOf(i, j) then k.spawn(cx(i), cx(j)) end
		end
	end
	for _, p in {{cx(5) + 4, cx(5) + 4}, {cx(8) - 4, cx(8) - 4}, {ox + 7, oz}, {sx, sz}, {fx, fz}, {ux + 10, uz + 10}} do k.spawn(p[1], p[2]) end
	return k.Spawns
end

function MapBuilder.Build(id)
	local o = Config.MapOrigin
	local folder = Instance.new("Folder")
	folder.Name = "ActiveMap"
	workspace.Terrain:Clear() -- terrain from the last map
	pcall(function() workspace.Terrain.Decoration = Config.TerrainGrassBlades == true end)
	liveBuild = true
	local ok, spawns, deathY = pcall(builders[id], o, folder)
	liveBuild = false
	if not ok then error(spawns, 0) end
	-- the terrain belongs to this map: clear it when the map is removed (back to the lobby, or the next map)
	folder.Destroying:Connect(function() workspace.Terrain:Clear() end)
	folder.Parent = workspace
	-- optional per-map lamp strength (Config.Maps[].LightScale, default 1)
	local scale = 1
	for _, m in Config.Maps do if m.Id == id and m.LightScale then scale = m.LightScale end end
	if scale ~= 1 then
		for _, d in folder:GetDescendants() do if d:IsA("Light") then d.Brightness *= scale end end
	end
	return folder, spawns, o, deathY or (o.Y - 30)
end


-- Small copy of a map for the vote card's mini view (fix-list item 7). Same builder, but kept out of workspace
-- (in ReplicatedStorage, so clients can show it in a ViewportFrame): no lights, effects, invisible walls or tiny parts.
function MapBuilder.BuildPreview(id, parent)
	local folder = Instance.new("Folder")
	builders[id](Config.MapOrigin, folder)
	local model = Instance.new("Model")
	model.Name = id
	for _, d in folder:GetDescendants() do
		if d:IsA("BasePart") then
			local s = d.Size
			if d.Transparency < 0.95 and math.max(s.X, s.Y, s.Z) >= Config.VotePreviewMinPartSize and not d:GetAttribute("NoPreview") then
				d.Anchored = true; d.CanCollide = false; d.CanQuery = false; d.CanTouch = false
				d:ClearAllChildren()
				d.Parent = model
			end
		end
	end
	folder:Destroy()
	model.Parent = parent
	return model
end
return MapBuilder
