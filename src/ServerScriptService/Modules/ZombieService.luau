-- Zombie Horde (fix-list item 22): code-built zombies that come in waves. Players fight together.
-- Rules and numbers are in Config.Modes (Id "HORDE", .Horde). ModeService starts and stops it.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local PathfindingService = game:GetService("PathfindingService")

local ZombieService = {}
local cfg            -- Config.Modes[HORDE].Horde while a horde match runs
local folder         -- workspace folder holding the zombies
local spawns = {}
local wave, running = 0, false
local onWaveStart    -- callback(wave): bring players who are out back in
local token = 0      -- bumps on Stop so old loops end

local V, C = Vector3.new, Color3.fromRGB

-- a zombie: a plain blocky body held together by welds (no animation), green skin and torn clothes
local function buildZombie(pos, health, speed)
	local m = Instance.new("Model")
	m.Name = "Zombie"
	m:SetAttribute("Zombie", true)
	local skin, shirt, pants = C(110, 160, 90), C(90, 80, 70), C(60, 70, 90)
	local function part(name, size, offset, color)
		local p = Instance.new("Part")
		p.Name = name; p.Size = size; p.Color = color
		p.Material = Enum.Material.SmoothPlastic
		p.CFrame = CFrame.new(pos) * offset
		p.CanCollide = name == "HumanoidRootPart" or name == "Torso"
		p.Parent = m
		return p
	end
	local root = part("HumanoidRootPart", V(2, 2, 1), CFrame.new(), shirt)
	root.Transparency = 1
	part("Torso", V(2, 2, 1), CFrame.new(), shirt)
	local head = part("Head", V(1.2, 1.2, 1.2), CFrame.new(0, 1.6, 0), skin)
	-- arms held out in front, the classic zombie reach
	part("Left Arm", V(1, 1, 2.2), CFrame.new(-1.5, 0.6, -0.8), skin)
	part("Right Arm", V(1, 1, 2.2), CFrame.new(1.5, 0.6, -0.8), skin)
	part("Left Leg", V(1, 2, 1), CFrame.new(-0.5, -2, 0), pants)
	part("Right Leg", V(1, 2, 1), CFrame.new(0.5, -2, 0), pants)
	for _, p in m:GetChildren() do
		if p ~= root then
			local w = Instance.new("WeldConstraint"); w.Part0 = root; w.Part1 = p; w.Parent = p
		end
	end
	-- glowing eyes so they read in dark maps
	for _, x in {-0.25, 0.25} do
		local eye = Instance.new("Part")
		eye.Name = "Eye"; eye.Size = V(0.2, 0.15, 0.05); eye.Material = Enum.Material.Neon; eye.Color = C(255, 60, 40)
		eye.CanCollide = false; eye.CanQuery = false; eye.Massless = true
		eye.CFrame = head.CFrame * CFrame.new(x, 0.15, -0.61)
		local w = Instance.new("WeldConstraint"); w.Part0 = head; w.Part1 = eye; w.Parent = eye
		eye.Parent = m
	end
	local hum = Instance.new("Humanoid")
	hum.RigType = Enum.HumanoidRigType.R6
	hum.HipHeight = 0
	hum.MaxHealth = health; hum.Health = health
	hum.WalkSpeed = speed
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.BreakJointsOnDeath = false
	hum.Parent = m
	m.PrimaryPart = root
	m.Parent = folder
	root:SetNetworkOwner(nil) -- the server moves them, so clients can't drag them around
	return m, hum, root
end

local function nearestPlayer(pos)
	local best, bestD
	for _, pl in Players:GetPlayers() do
		local char = pl.Character
		local r = char and char:FindFirstChild("HumanoidRootPart")
		local h = char and char:FindFirstChildOfClass("Humanoid")
		if r and h and h.Health > 0 and pl:GetAttribute("InMatch") then
			local d = (r.Position - pos).Magnitude
			if not bestD or d < bestD then best, bestD = pl, d end
		end
	end
	return best, bestD
end

-- one zombie's brain: walk a path to the nearest player, hit them when close
local function think(m, hum, root, myToken)
	local lastHit = 0
	task.spawn(function()
		while running and token == myToken and m.Parent and hum.Health > 0 do
			local target, dist = nearestPlayer(root.Position)
			local tRoot = target and target.Character and target.Character:FindFirstChild("HumanoidRootPart")
			if tRoot then
				if dist <= cfg.HitRange then
					if os.clock() - lastHit >= cfg.HitCooldown then
						lastHit = os.clock()
						local th = target.Character:FindFirstChildOfClass("Humanoid")
						if th and not target.Character:FindFirstChildOfClass("ForceField") then
							th:TakeDamage(cfg.HitDamage)
							local hurt = RS:FindFirstChild("Remotes") and RS.Remotes:FindFirstChild("Hurt")
							if hurt then hurt:FireClient(target, cfg.HitDamage, root.Position) end -- red edge glow toward the zombie (item 30)
						end
					end
					hum:MoveTo(tRoot.Position)
					task.wait(0.2)
				elseif dist <= cfg.DirectRange then
					hum:MoveTo(tRoot.Position) -- close and usually in sight: just walk at them
					task.wait(0.3)
				else
					local path = PathfindingService:CreatePath({AgentRadius = 2, AgentHeight = 5, AgentCanJump = true})
					local ok = pcall(path.ComputeAsync, path, root.Position, tRoot.Position)
					if ok and path.Status == Enum.PathStatus.Success then
						local points = path:GetWaypoints()
						-- follow the first few waypoints, then think again (the target keeps moving)
						for i = 2, math.min(#points, 6) do
							if not (running and m.Parent and hum.Health > 0) then break end
							if points[i].Action == Enum.PathWaypointAction.Jump then hum.Jump = true end
							hum:MoveTo(points[i].Position)
							local reached = hum.MoveToFinished:Wait()
							if not reached then break end
						end
					else
						hum:MoveTo(tRoot.Position)
						task.wait(0.5)
					end
				end
			else
				task.wait(0.5)
			end
		end
	end)
end

local function alive()
	local n = 0
	if folder then
		for _, m in folder:GetChildren() do
			local h = m:FindFirstChildOfClass("Humanoid")
			if h and h.Health > 0 then n += 1 end
		end
	end
	return n
end

-- spawn points far from every player, so zombies don't appear on top of anyone
local function zombieSpawn()
	local best, bestD
	for _ = 1, 8 do
		local s = spawns[math.random(#spawns)]
		local _, d = nearestPlayer(s)
		d = d or 1e9
		if not bestD or d > bestD then best, bestD = s, d end
	end
	return best
end

local function runWaves(myToken)
	task.wait(cfg.FirstWaveDelay)
	while running and token == myToken do
		wave += 1
		RS:SetAttribute("HordeWave", wave)
		if onWaveStart then onWaveStart(wave) end
		local players = 0
		for _, pl in Players:GetPlayers() do if pl:GetAttribute("InMatch") then players += 1 end end
		local count = math.floor((cfg.BaseCount + cfg.CountPerWave * (wave - 1)) * (1 + cfg.CountPerExtraPlayer * math.max(0, players - 1)))
		local health = cfg.BaseHealth * (1 + cfg.HealthPerWave * (wave - 1))
		local speed = math.min(cfg.MaxSpeed, cfg.BaseSpeed + cfg.SpeedPerWave * (wave - 1))
		local made = 0
		while made < count and running and token == myToken do
			if alive() < cfg.MaxAlive then
				local m, hum, root = buildZombie(zombieSpawn(), health, speed)
				hum.Died:Connect(function()
					task.delay(2, function() if m.Parent then m:Destroy() end end)
				end)
				think(m, hum, root, myToken)
				made += 1
			end
			RS:SetAttribute("HordeLeft", count - made + alive())
			task.wait(cfg.SpawnInterval)
		end
		while running and token == myToken and alive() > 0 do
			RS:SetAttribute("HordeLeft", alive())
			task.wait(0.5)
		end
		RS:SetAttribute("HordeLeft", 0)
		if not running or token ~= myToken then return end
		if wave >= cfg.Waves then
			ZombieService.Won = true
			return
		end
		task.wait(cfg.WaveBreak)
	end
end

function ZombieService.Start(hordeCfg, mapSpawns, waveStartCallback)
	ZombieService.Stop()
	cfg, spawns, onWaveStart = hordeCfg, mapSpawns, waveStartCallback
	wave, running = 0, true
	ZombieService.Won = false
	token += 1
	folder = Instance.new("Folder")
	folder.Name = "Zombies"
	folder.Parent = workspace:FindFirstChild("ActiveMap") or workspace
	RS:SetAttribute("HordeWave", 0)
	RS:SetAttribute("HordeWaves", cfg.Waves)
	task.spawn(runWaves, token)
end

function ZombieService.Stop()
	running = false
	token += 1
	if folder then folder:Destroy(); folder = nil end
	RS:SetAttribute("HordeWave", nil)
	RS:SetAttribute("HordeWaves", nil)
	RS:SetAttribute("HordeLeft", nil)
end

function ZombieService.Wave()
	return wave
end

-- is this model one of our zombies?
function ZombieService.IsZombie(model)
	return model ~= nil and model:GetAttribute("Zombie") == true and folder ~= nil and model:IsDescendantOf(folder)
end

-- every living zombie (for grenade blasts)
function ZombieService.GetTargets()
	local list = {}
	if folder then
		for _, m in folder:GetChildren() do table.insert(list, m) end
	end
	return list
end

return ZombieService
