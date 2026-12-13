-- Gun shapes for GunBuilder (fix-list item 5). Gun-local space: the gun points toward -Z, +Y is up, +X is the
-- gun's right. The first part of each gun is the body: it must stay at (0, 0, 0) because the gun is placed by it.
-- Each part: {size, offset, role, shape, rotation, material, color}
--   role: "main", "accent" or "dark", which the skin recolours. Material/color are optional overrides.
--   A material starting with "@" (e.g. "@grip") is looked up in Config.GunLook.Materials (item 28).
--   shape: nil = box, "Cyl" = cylinder lying along Z (size = {width, height, length}), "Ball", "Wedge".
--   rotation: degrees {x, y, z}. Positive x tips the part's top toward the back (+Z).
-- Anchor points the rest of the game uses (Rail, Muzzle, GripPos, MagPos, hands, Sight) stay in Config.Weapons.
local V = Vector3.new
local GunModels = {}

-- n copies of a part spaced along Z (rail ribs, vents, grooves)
local function rep(list, n, z0, dz, fn)
	for i = 0, n - 1 do table.insert(list, fn(z0 + dz * i)) end
end
-- the same part on both sides of the gun
local function pair(list, size, off, role, shape, rot, mat)
	table.insert(list, {size, V(off.X, off.Y, off.Z), role, shape, rot, mat})
	table.insert(list, {size, V(-off.X, off.Y, off.Z), role, shape, rot, mat})
end

-- trigger guard and trigger, guard front at z, bottom at y
local function triggerGroup(list, z, y, len)
	table.insert(list, {V(0.05, 0.03, len), V(0, y, z + len / 2), "dark"})
	table.insert(list, {V(0.05, 0.14, 0.03), V(0, y + 0.07, z), "dark"})
	table.insert(list, {V(0.03, 0.1, 0.03), V(0, y + 0.07, z + len * 0.45), "dark", nil, V(-15, 0, 0)})
end

do -- VX-12 Rifle: modern carbine
	local p = {
		{V(0.24, 0.3, 1.3), V(0, 0, 0), "main"},                                 -- lower receiver (body)
		{V(0.27, 0.14, 1.4), V(0, 0.11, -0.05), "main"},                         -- upper receiver
		{V(0.14, 0.05, 1.3), V(0, 0.205, -0.15), "dark"},                        -- top rail
		{V(0.01, 0.08, 0.3), V(0.136, 0.1, -0.05), "dark"},                      -- ejection port
		{V(0.1, 0.05, 0.12), V(0, 0.17, 0.62), "dark"},                          -- charging handle
		{V(0.06, 0.06, 0.12), V(0.15, 0.1, 0.35), "dark", "Cyl"},                -- forward assist
		{V(0.01, 0.04, 0.08), V(0.121, -0.05, 0.25), "accent"},                  -- fire selector
		{V(0.2, 0.16, 0.3), V(0, -0.22, -0.05), "main"},                         -- magazine well
		{V(0.16, 0.35, 0.26), V(0, -0.45, -0.07), "dark", nil, V(12, 0, 0)},     -- magazine, curved in two pieces
		{V(0.16, 0.3, 0.26), V(0, -0.72, -0.15), "dark", nil, V(24, 0, 0)},
		{V(0.19, 0.05, 0.3), V(0, -0.87, -0.22), "dark", nil, V(24, 0, 0)},      -- magazine base plate
		{V(0.18, 0.45, 0.22), V(0, -0.36, 0.55), "dark", nil, V(-18, 0, 0), "@grip"}, -- pistol grip
		{V(0.19, 0.05, 0.24), V(0, -0.58, 0.62), "dark", nil, V(-18, 0, 0), "@grip"},
		{V(0.13, 0.13, 0.6), V(0, 0.06, 0.9), "dark", "Cyl"},                    -- buffer tube
		{V(0.2, 0.3, 0.6), V(0, -0.02, 1.35), "dark"},                           -- stock
		{V(0.2, 0.08, 0.5), V(0, 0.16, 1.33), "dark"},                           -- cheek rest
		{V(0.18, 0.08, 0.45), V(0, -0.2, 1.25), "dark", nil, V(12, 0, 0)},       -- stock underside
		{V(0.22, 0.42, 0.06), V(0, -0.04, 1.67), "dark", nil, nil, "@pad"},      -- butt pad
		{V(0.3, 0.26, 0.95), V(0, 0.04, -1.12), "accent"},                       -- handguard
		{V(0.14, 0.05, 0.9), V(0, 0.195, -1.12), "dark"},                        -- handguard top rail
		{V(0.12, 0.04, 0.7), V(0, -0.11, -1.15), "dark"},                        -- handguard bottom rail
		{V(0.08, 0.08, 0.5), V(0, 0.06, -1.75), "dark", "Cyl", nil, "@barrel"},  -- barrel
		{V(0.12, 0.12, 0.16), V(0, 0.06, -1.94), "dark", "Cyl", nil, "@barrel"}, -- muzzle brake
		{V(0.13, 0.02, 0.03), V(0, 0.06, -1.97), "main"},
	}
	triggerGroup(p, 0.14, -0.3, 0.32)
	rep(p, 6, -0.7, 0.22, function(z) return {V(0.16, 0.03, 0.04), V(0, 0.235, z), "dark"} end)   -- rail ribs
	rep(p, 4, -1.48, 0.22, function(z) return {V(0.16, 0.03, 0.04), V(0, 0.225, z), "dark"} end)
	rep(p, 3, -1.35, 0.25, function(z) return {V(0.31, 0.06, 0.16), V(0, 0.04, z), "dark"} end)   -- handguard vents
	pair(p, V(0.02, 0.1, 0.04), V(0.06, -0.1, 1.5), "main")                                       -- sling loops
	GunModels.AR = p
end

do -- Hornet SMG: compact, folding stock
	local p = {
		{V(0.24, 0.28, 1.1), V(0, 0, 0), "main"},                                -- receiver (body)
		{V(0.26, 0.12, 1.15), V(0, 0.1, -0.02), "main"},
		{V(0.13, 0.04, 0.8), V(0, 0.18, -0.05), "dark"},                         -- top rail
		{V(0.01, 0.07, 0.22), V(0.131, 0.08, -0.1), "dark"},                     -- ejection port
		{V(0.12, 0.04, 0.04), V(0.16, 0.12, -0.45), "dark"},                     -- cocking handle
		{V(0.01, 0.04, 0.08), V(0.121, -0.05, 0.15), "accent"},                  -- selector
		{V(0.28, 0.24, 0.45), V(0, 0.02, -0.75), "accent"},                      -- handguard
		{V(0.08, 0.08, 0.3), V(0, 0.04, -1.1), "dark", "Cyl", nil, "@barrel"},   -- barrel
		{V(0.11, 0.11, 0.1), V(0, 0.04, -1.18), "dark", "Cyl", nil, "@barrel"},  -- muzzle
		{V(0.18, 0.12, 0.24), V(0, -0.19, -0.1), "main"},                        -- magazine well
		{V(0.13, 0.55, 0.2), V(0, -0.5, -0.13), "dark", nil, V(8, 0, 0)},        -- straight magazine
		{V(0.15, 0.04, 0.23), V(0, -0.78, -0.17), "dark", nil, V(8, 0, 0)},
		{V(0.16, 0.4, 0.2), V(0, -0.32, 0.33), "dark", nil, V(-15, 0, 0), "@grip"}, -- grip
		{V(0.17, 0.04, 0.22), V(0, -0.52, 0.38), "dark", nil, V(-15, 0, 0), "@grip"},
		{V(0.2, 0.14, 0.08), V(0, 0.03, 0.58), "dark"},                          -- stock hinge
		{V(0.03, 0.03, 0.55), V(0, -0.1, 0.84), "dark", nil, V(-8, 0, 0)},       -- lower stock bar
		{V(0.2, 0.3, 0.05), V(0, -0.02, 1.12), "dark", nil, nil, "@pad"},        -- butt plate
	}
	triggerGroup(p, 0.02, -0.25, 0.26)
	pair(p, V(0.03, 0.03, 0.55), V(0.08, 0.08, 0.84), "dark")                                     -- stock wires
	rep(p, 4, -0.38, 0.18, function(z) return {V(0.15, 0.03, 0.04), V(0, 0.21, z), "dark"} end)   -- rail ribs
	rep(p, 2, -0.85, 0.18, function(z) return {V(0.29, 0.06, 0.1), V(0, 0.02, z), "dark"} end)    -- vents
	GunModels.SMG = p
end

do -- Breacher Shotgun: pump action
	local p = {
		{V(0.26, 0.32, 1.5), V(0, 0, 0), "main"},                                -- receiver (body)
		{V(0.26, 0.12, 1.4), V(0, 0.14, 0), "main", "Cyl"},                      -- rounded top
		{V(0.12, 0.04, 0.9), V(0, 0.21, -0.15), "dark"},                         -- rail
		{V(0.01, 0.1, 0.35), V(0.131, 0.08, -0.2), "dark"},                      -- ejection port
		{V(0.14, 0.01, 0.4), V(0, -0.161, -0.25), "dark"},                       -- loading port
		{V(0.16, 0.16, 1.5), V(0, 0.1, -1.45), "dark", "Cyl", nil, "@barrel"},   -- barrel
		{V(0.05, 0.03, 1.4), V(0, 0.19, -1.45), "dark"},                         -- vent rib
		{V(0.14, 0.14, 1.1), V(0, -0.08, -1.2), "dark", "Cyl", nil, "@barrel"},  -- magazine tube
		{V(0.15, 0.15, 0.06), V(0, -0.08, -1.78), "main", "Cyl"},
		{V(0.26, 0.2, 0.6), V(0, -0.09, -1.0), "accent"},                        -- pump
		{V(0.2, 0.3, 0.06), V(0, 0.02, -1.85), "dark"},                          -- barrel clamp
		{V(0.05, 0.05, 0.05), V(0, 0.22, -2.12), "accent", "Ball"},              -- bead
		{V(0.2, 0.24, 0.4), V(0, -0.07, 0.9), "dark", nil, V(-10, 0, 0)},        -- stock wrist
		{V(0.22, 0.36, 0.75), V(0, -0.13, 1.45), "dark"},                        -- stock
		{V(0.2, 0.06, 0.6), V(0, 0.07, 1.42), "dark"},                           -- comb
		{V(0.24, 0.42, 0.06), V(0, -0.13, 1.84), "dark", nil, nil, "@pad"},      -- butt pad
	}
	triggerGroup(p, 0.25, -0.25, 0.3)
	rep(p, 4, -1.2, 0.13, function(z) return {V(0.27, 0.21, 0.03), V(0, -0.09, z), "dark"} end)   -- pump grooves
	pair(p, V(0.02, 0.1, 0.04), V(0.06, -0.15, -1.6), "main")
	GunModels.Shotgun = p
end

do -- Longshot Sniper: bolt action with scope (the sniper always aims through the scope screen)
	local glass = Color3.fromRGB(70, 130, 220)
	local p = {
		{V(0.24, 0.3, 1.5), V(0, 0, 0), "main"},                                 -- action (body)
		{V(0.2, 0.2, 1.3), V(0, 0.08, -0.05), "main", "Cyl"},                    -- receiver
		{V(0.25, 0.04, 0.04), V(0.18, 0.08, 0.45), "dark"},                      -- bolt handle
		{V(0.08, 0.08, 0.08), V(0.31, 0.06, 0.45), "dark", "Ball"},
		{V(0.1, 0.1, 2.2), V(0, 0.05, -1.85), "dark", "Cyl", nil, "@barrel"},    -- barrel
		{V(0.14, 0.14, 0.22), V(0, 0.05, -2.88), "dark", "Cyl", nil, "@barrel"}, -- muzzle brake
		{V(0.15, 0.03, 0.05), V(0, 0.05, -2.9), "main"},
		{V(0.24, 0.24, 1.0), V(0, -0.1, -0.95), "accent"},                       -- forend
		{V(0.22, 0.36, 0.9), V(0, -0.1, 1.2), "accent"},                         -- stock
		{V(0.2, 0.1, 0.5), V(0, 0.13, 1.15), "dark"},                            -- cheek riser
		{V(0.24, 0.5, 0.06), V(0, -0.12, 1.68), "dark", nil, nil, "@pad"},       -- butt pad
		{V(0.16, 0.38, 0.2), V(0, -0.36, 0.45), "accent", nil, V(-20, 0, 0)},    -- grip
		{V(0.15, 0.25, 0.4), V(0, -0.3, 0.05), "dark"},                          -- magazine
		{V(0.16, 0.16, 1.1), V(0, 0.36, -0.1), "dark", "Cyl", nil, "@metal"},    -- scope tube
		{V(0.24, 0.24, 0.25), V(0, 0.36, -0.72), "dark", "Cyl", nil, "@metal"},  -- objective bell
		{V(0.2, 0.2, 0.2), V(0, 0.36, 0.5), "dark", "Cyl", nil, "@metal"},       -- eyepiece
		{V(0.2, 0.2, 0.02), V(0, 0.36, -0.85), "dark", "Cyl", nil, "Glass", glass}, -- lens
		{V(0.08, 0.08, 0.1), V(0, 0.47, -0.1), "dark", "Cyl", V(90, 0, 0)},      -- turrets
		{V(0.08, 0.08, 0.1), V(0.11, 0.36, -0.1), "dark", "Cyl", V(0, 90, 0)},
	}
	triggerGroup(p, 0.25, -0.25, 0.3)
	pair(p, V(0.04, 0.04, 0.6), V(0.07, -0.25, -1.2), "dark")                                     -- folded bipod
	rep(p, 2, -0.4, 0.62, function(z) return {V(0.1, 0.12, 0.08), V(0, 0.24, z), "dark"} end)     -- scope mounts
	GunModels.Sniper = p
end

do -- P9 Pistol
	local p = {
		{V(0.19, 0.14, 0.75), V(0, 0, 0), "main"},                               -- frame (body)
		{V(0.22, 0.2, 0.95), V(0, 0.19, -0.02), "accent"},                       -- slide
		{V(0.08, 0.01, 0.18), V(0.04, 0.292, -0.05), "dark"},                    -- ejection port
		{V(0.09, 0.09, 0.06), V(0, 0.2, -0.5), "dark", "Cyl", nil, "@barrel"},   -- barrel tip
		{V(0.15, 0.05, 0.3), V(0, -0.09, -0.25), "main"},                        -- accessory rail
		{V(0.18, 0.48, 0.25), V(0, -0.32, 0.3), "dark", nil, V(-12, 0, 0)},      -- grip
		{V(0.19, 0.05, 0.26), V(0, -0.57, 0.36), "dark", nil, V(-12, 0, 0)},     -- magazine base
		{V(0.06, 0.08, 0.06), V(0, 0.2, 0.48), "dark"},                          -- hammer
		{V(0.12, 0.04, 0.1), V(0, 0.07, 0.45), "main"},                          -- beavertail
	}
	triggerGroup(p, -0.12, -0.2, 0.25)
	for _, z in {0.25, 0.3, 0.35, 0.4} do pair(p, V(0.01, 0.12, 0.025), V(0.111, 0.19, z), "dark") end -- serrations
	pair(p, V(0.01, 0.34, 0.17), V(0.096, -0.33, 0.31), "dark", nil, V(-12, 0, 0), "@grip")       -- grip panels
	GunModels.Pistol = p
end

do -- Marshal Revolver
	local p = {
		{V(0.2, 0.28, 0.65), V(0, 0, 0), "main"},                                -- frame (body)
		{V(0.3, 0.3, 0.32), V(0, 0.05, -0.2), "accent", "Cyl"},                  -- cylinder
		{V(0.06, 0.06, 0.36), V(0, 0.05, -0.2), "dark", "Cyl"},                  -- cylinder pin
		{V(0.14, 0.06, 0.5), V(0, 0.18, -0.15), "main"},                         -- top strap
		{V(0.13, 0.13, 0.95), V(0, 0.1, -0.82), "dark", "Cyl", nil, "@barrel"},  -- barrel
		{V(0.06, 0.04, 0.95), V(0, 0.18, -0.82), "main"},                        -- barrel rib
		{V(0.1, 0.1, 0.75), V(0, -0.01, -0.73), "main"},                         -- ejector shroud
		{V(0.06, 0.12, 0.1), V(0, 0.18, 0.3), "dark", nil, V(-25, 0, 0)},        -- hammer
		{V(0.18, 0.5, 0.26), V(0, -0.32, 0.42), "dark", nil, V(-20, 0, 0), "@grip"}, -- grip
		{V(0.19, 0.05, 0.27), V(0, -0.56, 0.51), "main", nil, V(-20, 0, 0)},     -- grip cap
	}
	triggerGroup(p, -0.02, -0.25, 0.25)
	for i = 0, 5 do -- flutes around the cylinder
		local a = math.rad(i * 60 + 30)
		table.insert(p, {V(0.04, 0.04, 0.3), V(math.cos(a) * 0.14, 0.05 + math.sin(a) * 0.14, -0.2), "dark"})
	end
	GunModels.Revolver = p
end

-- Small detail parts (item 28): grip panels with ridges, screws and pins, magazine ribs. GunBuilder adds them
-- when Config.GunLook.Details is on. Same part format as above.
local function along(center, rotX, dy) -- a point dy along a part's own up axis, for parts tipped by rotX degrees
	local a = math.rad(rotX)
	return V(center.X, center.Y + dy * math.cos(a), center.Z + dy * math.sin(a))
end
-- ridges across both sides of a grip or magazine: n of them, `gap` apart, at side distance x
local function ridges(list, center, rotX, x, n, gap, size, mat)
	for i = 0, n - 1 do
		local c = along(center, rotX, (i - (n - 1) / 2) * gap)
		pair(list, size, V(x, c.Y, c.Z), "dark", nil, V(rotX, 0, 0), mat)
	end
end
-- a screw or pin head on both sides, facing out
local function screws(list, x, points, d)
	for _, pt in points do pair(list, V(d or 0.035, d or 0.035, 0.012), V(x, pt.X, pt.Y), "dark", "Cyl", V(0, 90, 0), "@metal") end
end
local G = V(0.01, 0.018, 0.15) -- one grip ridge
local D = {}
do -- rifle
	local d = {}
	local grip, mag = V(0, -0.36, 0.55), V(0, -0.45, -0.07)
	pair(d, V(0.012, 0.32, 0.17), V(0.093, grip.Y, grip.Z), "dark", nil, V(-18, 0, 0), "@grip")
	ridges(d, grip, -18, 0.1, 5, 0.06, G, "@grip")
	ridges(d, mag, 12, 0.083, 3, 0.09, V(0.008, 0.02, 0.2))
	screws(d, 0.123, {Vector2.new(-0.06, -0.5), Vector2.new(-0.06, 0.45)})
	screws(d, 0.138, {Vector2.new(0.11, 0.5)}, 0.03)
	D.AR = d
end
do -- SMG
	local d = {}
	local grip, mag = V(0, -0.32, 0.33), V(0, -0.5, -0.13)
	pair(d, V(0.012, 0.28, 0.15), V(0.083, grip.Y, grip.Z), "dark", nil, V(-15, 0, 0), "@grip")
	ridges(d, grip, -15, 0.09, 4, 0.06, V(0.01, 0.018, 0.13), "@grip")
	ridges(d, mag, 8, 0.068, 4, 0.1, V(0.008, 0.02, 0.15))
	screws(d, 0.123, {Vector2.new(-0.05, -0.35), Vector2.new(-0.05, 0.35)})
	D.SMG = d
end
do -- shotgun
	local d = {}
	ridges(d, V(0, -0.07, 0.9), -10, 0.102, 3, 0.06, V(0.01, 0.018, 0.3), "@grip")       -- stock wrist checkering
	screws(d, 0.133, {Vector2.new(-0.1, 0.35), Vector2.new(-0.1, -0.45)})
	D.Shotgun = d
end
do -- sniper
	local d = {}
	local grip = V(0, -0.36, 0.45)
	pair(d, V(0.012, 0.27, 0.15), V(0.083, grip.Y, grip.Z), "dark", nil, V(-20, 0, 0), "@grip")
	ridges(d, grip, -20, 0.09, 4, 0.06, V(0.01, 0.018, 0.13), "@grip")
	screws(d, 0.123, {Vector2.new(-0.06, -0.4), Vector2.new(-0.06, 0.3)})
	D.Sniper = d
end
do -- pistol
	local d = {}
	ridges(d, V(0, -0.33, 0.31), -12, 0.104, 5, 0.055, G, "@grip")
	screws(d, 0.112, {Vector2.new(0.15, -0.25)}, 0.03)                                    -- takedown pin
	D.Pistol = d
end
do -- revolver
	local d = {}
	local grip = V(0, -0.32, 0.42)
	pair(d, V(0.012, 0.36, 0.19), V(0.093, grip.Y, grip.Z), "dark", nil, V(-20, 0, 0), "@grip")
	ridges(d, grip, -20, 0.1, 5, 0.06, V(0.01, 0.018, 0.17), "@grip")
	screws(d, 0.103, {Vector2.new(0.05, 0.15)}, 0.03)
	D.Revolver = d
end
GunModels.Details = D

return GunModels
