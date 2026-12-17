-- Server-authoritative shooting: fire-rate, ammo, reloads, raycasts, damage.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local GunBuilder = require(RS.Shared.GunBuilder)

local WeaponService = {Enabled = false}
local states = {}
local rng = Random.new()
local Remotes, DataService

-- apply damage and return how much health it really took off (damage numbers, item 30; match stats, item 31)
local function dealDamage(hum, amount)
	local before = hum.Health
	hum:TakeDamage(amount)
	return math.max(0, before - math.max(hum.Health, 0))
end

local function attachWorld(player)
	local st, char = states[player], player.Character
	if not st or not char then return end
	local old = char:FindFirstChild("WorldGun")
	if old then old:Destroy() end
	local w = st.Weapons[st.Current]
	GunBuilder.AttachToCharacter(char, GunBuilder.Build(w.Id, w.Skin, w.Attach, false))
end

-- spare ammo for a fresh gun: never runs out in modes with UnlimitedAmmo (Config.Modes, item 36). math.huge stays
-- math.huge when a reload takes from it, so you still reload every magazine.
local function spareAmmo(stats)
	if WeaponService.UnlimitedAmmo and WeaponService.UnlimitedAmmo() then return math.huge end
	return stats.Reserve
end

function WeaponService.Equip(player)
	local lo = DataService.GetLoadout(player)
	local st = {Weapons = {}, Current = 1, Reloading = false, Token = 0, BlockUntil = os.clock() + 0.3}
	local payload = {}
	for i, d in lo do
		local stats = Config.GetStats(d.Id, d.Attach)
		st.Weapons[i] = {Id = d.Id, Skin = d.Skin, Attach = d.Attach, Stats = stats, Mag = stats.Mag, Reserve = spareAmmo(stats), Last = 0}
		payload[i] = {Id = d.Id, Skin = d.Skin, Attach = d.Attach, Mag = stats.Mag, Reserve = st.Weapons[i].Reserve}
	end
	st.Grenades, st.LastThrow = Config.Grenade.PerLife, 0 -- refilled every life
	player:SetAttribute("Grenades", st.Grenades)
	states[player] = st
	Remotes.Equip:FireClient(player, payload)
	local ok, err = pcall(attachWorld, player)
	if not ok then warn("[Weapon] world gun failed: " .. tostring(err)) end
end

-- Golden Shot (fix-list item 22): replace the loadout with one special gun that cannot be switched away from.
-- Stats come from the base gun with Damage replaced (Config.Modes GOLD).
function WeaponService.GiveSpecial(player, weaponId, skin, damage)
	local st = states[player]
	if not st then return false end
	local stats = Config.GetStats(weaponId, {})
	stats.Damage = damage or stats.Damage -- nil keeps the gun's own damage (Keep Away's pistol)
	st.Weapons = {{Id = weaponId, Skin = skin, Attach = {}, Stats = stats, Mag = stats.Mag, Reserve = spareAmmo(stats), Last = 0}}
	st.Current, st.Reloading = 1, false
	st.Token += 1
	st.BlockUntil = os.clock() + 0.35
	Remotes.Equip:FireClient(player, {{Id = weaponId, Skin = skin, Attach = {}, Mag = stats.Mag, Reserve = st.Weapons[1].Reserve}})
	pcall(attachWorld, player)
	return true
end

function WeaponService.Clear(player)
	if states[player] then
		states[player] = nil
		player:SetAttribute("Grenades", 0)
		Remotes.Equip:FireClient(player, nil)
	end
end

local function startReload(player)
	local st = states[player]
	if not st or st.Reloading then return end
	local w = st.Weapons[st.Current]
	if w.Mag >= w.Stats.Mag or w.Reserve <= 0 then return end
	st.Reloading = true
	st.Token += 1
	local tok, idx = st.Token, st.Current
	local qh = player:GetAttribute("Ability") == "QuickHands" and Config.Abilities.QuickHands -- item 24
	local time = w.Stats.Reload * (qh and qh.ReloadMult or 1)
	Remotes.ReloadStart:FireClient(player, idx, time)
	task.delay(time, function()
		if states[player] ~= st or st.Token ~= tok then return end
		local take = math.min(w.Stats.Mag - w.Mag, w.Reserve)
		w.Mag += take; w.Reserve -= take
		st.Reloading = false
		Remotes.Ammo:FireClient(player, idx, w.Mag, w.Reserve)
	end)
end

function WeaponService.Init(remotes, dataService)
	Remotes, DataService = remotes, dataService

	Remotes.Reload.OnServerEvent:Connect(startReload)

	Remotes.Switch.OnServerEvent:Connect(function(player, idx)
		local st = states[player]
		if not st or (idx ~= 1 and idx ~= 2) or idx == st.Current or not st.Weapons[idx] then return end -- a special gun has no slot 2
		st.Current = idx
		st.Reloading = false
		st.Token += 1
		st.BlockUntil = os.clock() + 0.35
		pcall(attachWorld, player)
		local w = st.Weapons[idx]
		Remotes.Ammo:FireClient(player, idx, w.Mag, w.Reserve)
	end)

	Remotes.Fire.OnServerEvent:Connect(function(player, origin, dir, ads)
		local st = states[player]
		if not st or not WeaponService.Enabled then return end
		if typeof(origin) ~= "Vector3" or typeof(dir) ~= "Vector3" or dir.Magnitude < 0.5 then return end
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local myHead = char and char:FindFirstChild("Head")
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if not hum or hum.Health <= 0 or not myHead or not root then return end
		if (origin - myHead.Position).Magnitude > 10 then origin = myHead.Position end
		dir = dir.Unit
		-- the shot must start where the shooter can really see from: nothing solid between their body and the
		-- claimed origin (stops shooting from a camera pushed through a wall, e.g. while leaning, item 20)
		local losParams = RaycastParams.new()
		losParams.FilterType = Enum.RaycastFilterType.Exclude
		losParams.FilterDescendantsInstances = {char}
		local neck = root.Position + Vector3.new(0, 1.5, 0)
		if workspace:Raycast(neck, origin - neck, losParams) then origin = myHead.Position end

		local w = st.Weapons[st.Current]
		local now = os.clock()
		if st.Reloading or now < st.BlockUntil or w.Mag <= 0 then return end
		if now - w.Last < (60 / w.Stats.RPM) * 0.8 then return end
		w.Last = now
		w.Mag -= 1

		local stats = w.Stats
		local spread = (ads == true) and stats.ADSSpread or stats.Spread
		spread += (root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude * 0.04

		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = {char}
		local base = CFrame.lookAt(Vector3.zero, dir)
		local hits, tracers = {}, 0
		local npcHits = {} -- Zombie Horde: zombies hit by this shot

		for _ = 1, stats.Pellets do
			local d = dir
			if spread > 0 then
				local r = math.tan(math.rad(spread)) * math.sqrt(rng:NextNumber())
				local th = rng:NextNumber(0, math.pi * 2)
				d = (base.LookVector + base.RightVector * math.cos(th) * r + base.UpVector * math.sin(th) * r).Unit
			end
			local result = workspace:Raycast(origin, d * stats.Range, params)
			local endPos = result and result.Position or origin + d * stats.Range
			if tracers < 3 then
				tracers += 1
				Remotes.Tracer:FireAllClients(player, origin + d * 2.5, endPos, stats.Silent == true, w.Id) -- w.Id: lets clients play this gun's shot sound
			end
			if result then
				local model = result.Instance:FindFirstAncestorOfClass("Model")
				local vh = model and model:FindFirstChildOfClass("Humanoid")
				local victim = model and Players:GetPlayerFromCharacter(model)
				if vh and victim and victim ~= player and vh.Health > 0 and victim:GetAttribute("InMatch")
					and (not WeaponService.CanDamage or WeaponService.CanDamage(player, victim)) then -- team modes: no friendly fire
					local dmg = stats.Damage * (1 - 0.35 * math.clamp((endPos - origin).Magnitude / stats.Range, 0, 1))
					local isHead = result.Instance.Name == "Head"
					if isHead then dmg *= stats.Head end
					local h = hits[victim] or {hum = vh, dmg = 0, head = false}
					h.dmg += dmg
					h.head = h.head or isHead
					hits[victim] = h
				end
				if vh and not victim and vh.Health > 0 and WeaponService.IsTarget and WeaponService.IsTarget(model) then -- Zombie Horde
					local dmg = stats.Damage * (1 - 0.35 * math.clamp((endPos - origin).Magnitude / stats.Range, 0, 1))
					local isHead = result.Instance.Name == "Head"
					if isHead then dmg *= stats.Head end
					local h = npcHits[model] or {hum = vh, dmg = 0, head = false}
					h.dmg += dmg
					h.head = h.head or isHead
					npcHits[model] = h
				end
			end
		end

		if WeaponService.OnShot then WeaponService.OnShot(player, next(hits) ~= nil or next(npcHits) ~= nil) end -- accuracy (item 31)
		for model, h in npcHits do
			local dealt = dealDamage(h.hum, h.dmg)
			local killed = h.hum.Health <= 0
			Remotes.Hit:FireClient(player, h.head, killed, dealt, model, "Bullet") -- damage and who: the shooter's damage number (item 30)
			if WeaponService.OnDamage then WeaponService.OnDamage(player, dealt) end
			if killed and not h.hum:GetAttribute("Counted") then
				h.hum:SetAttribute("Counted", true)
				if WeaponService.OnTargetKill then WeaponService.OnTargetKill(player, model, h.head) end
			end
		end
		for victim, h in hits do
			if not (victim.Character and victim.Character:FindFirstChildOfClass("ForceField")) then
				local dealt = dealDamage(h.hum, h.dmg)
				local killed = h.hum.Health <= 0
				Remotes.Hit:FireClient(player, h.head, killed, dealt, victim.Character, "Bullet") -- damage number (item 30)
				if dealt > 0 then Remotes.Hurt:FireClient(victim, dealt, origin) end -- the victim's red edge glow, toward the shooter (item 30)
				if WeaponService.OnDamage then WeaponService.OnDamage(player, dealt) end
				if killed and not h.hum:GetAttribute("Counted") then
					h.hum:SetAttribute("Counted", true)
					if w.Reserve < math.huge then -- a kill tops up the spare ammo, unless it is unlimited (item 36)
						w.Reserve = math.min(w.Reserve + math.floor(stats.Mag * 0.5), stats.Reserve)
					end
					if WeaponService.OnKill then WeaponService.OnKill(player, victim, w.Id, h.head) end
				end
			end
		end
		Remotes.Ammo:FireClient(player, st.Current, w.Mag, w.Reserve)
	end)


	-- Grenades (fix-list item 13). The client only says which way it's looking; the server checks it may throw,
	-- throws from the player's own head, runs the physics and decides all damage.
	local G = Config.Grenade
	local function blastHits(thrower, pos, ignore, directVictim)
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = ignore
		for _, victim in Players:GetPlayers() do
			local char = victim.Character
			local vh = char and char:FindFirstChildOfClass("Humanoid")
			local root = char and char:FindFirstChild("HumanoidRootPart")
			if vh and root and vh.Health > 0 and victim:GetAttribute("InMatch") and not char:FindFirstChildOfClass("ForceField")
				and (victim == thrower or not WeaponService.CanDamage or WeaponService.CanDamage(thrower, victim)) then -- team modes: no friendly fire
				local d = (root.Position - pos).Magnitude
				local dmg = 0
				if victim == directVictim or d <= G.KillRadius then
					dmg = vh.MaxHealth * 2
				elseif d <= G.Radius then
					-- walls block the blast: look for anything solid between the blast and the body
					local block = workspace:Raycast(pos, root.Position - pos, params)
					local blocked = block and not block.Instance:IsDescendantOf(char)
					if not blocked then dmg = G.MaxDamage * (1 - (d - G.KillRadius) / (G.Radius - G.KillRadius)) end
				end
				if victim == thrower then dmg *= G.SelfDamage end
				if dmg > 0 then
					local dealt = dealDamage(vh, dmg)
					local killed = vh.Health <= 0
					if dealt > 0 then Remotes.Hurt:FireClient(victim, dealt, pos) end -- red edge glow toward the blast (item 30)
					if victim ~= thrower then
						Remotes.Hit:FireClient(thrower, false, killed, dealt, char, "Grenade") -- damage number (item 30)
						if WeaponService.OnDamage then WeaponService.OnDamage(thrower, dealt) end
						if killed and not vh:GetAttribute("Counted") then
							vh:SetAttribute("Counted", true)
							if WeaponService.OnKill then WeaponService.OnKill(thrower, victim, "Grenade", false) end
						end
					end
				end
			end
		end
		-- Zombie Horde: the blast hurts zombies too (same falloff, no wall check: they swarm)
		for _, model in WeaponService.GetTargets and WeaponService.GetTargets() or {} do
			local vh = model:FindFirstChildOfClass("Humanoid")
			local root = model.PrimaryPart
			if vh and root and vh.Health > 0 then
				local d = (root.Position - pos).Magnitude
				local dmg = (d <= G.KillRadius) and vh.MaxHealth * 2 or (d <= G.Radius and G.MaxDamage * (1 - (d - G.KillRadius) / (G.Radius - G.KillRadius)) or 0)
				if dmg > 0 then
					local dealt = dealDamage(vh, dmg)
					local killed = vh.Health <= 0
					Remotes.Hit:FireClient(thrower, false, killed, dealt, model, "Grenade") -- damage number (item 30)
					if WeaponService.OnDamage then WeaponService.OnDamage(thrower, dealt) end
					if killed and not vh:GetAttribute("Counted") then
						vh:SetAttribute("Counted", true)
						if WeaponService.OnTargetKill then WeaponService.OnTargetKill(thrower, model, false) end
					end
				end
			end
		end
	end

	Remotes.Grenade.OnServerEvent:Connect(function(player, look)
		local st = states[player]
		if not st or not WeaponService.Enabled then return end
		if typeof(look) ~= "Vector3" or look ~= look or look.Magnitude < 0.5 or look.Magnitude > 2 then return end
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local head = char and char:FindFirstChild("Head")
		if not hum or hum.Health <= 0 or not head then return end
		local now = os.clock()
		if st.Grenades <= 0 or now - st.LastThrow < G.Cooldown then return end
		st.Grenades -= 1
		st.LastThrow = now
		player:SetAttribute("Grenades", st.Grenades)
		char:SetAttribute("ThrowAt", workspace:GetServerTimeNow()) -- every client plays the throwing arm (Poses)

		-- let go when the arm comes forward, from the left hand (unless a wall is between head and hand)
		task.wait(G.ReleaseDelay)
		if hum.Health <= 0 or not head.Parent or player.Character ~= char then return end
		local hand = char:FindFirstChild("LeftHand")
		local from = head.Position + look.Unit * 1.5
		if hand then
			local handPos = hand.Position + look.Unit * 1
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Exclude
			params.FilterDescendantsInstances = {char}
			if not workspace:Raycast(head.Position, handPos - head.Position, params) then from = handPos end
		end
		local dir = (look.Unit + Vector3.new(0, G.ThrowLift, 0)).Unit
		local nade = Instance.new("Part")
		nade.Name = "Grenade"; nade.Shape = Enum.PartType.Ball; nade.Size = Vector3.one * 0.6
		nade.Color = Color3.fromRGB(60, 80, 50); nade.Material = Enum.Material.Metal
		nade.CustomPhysicalProperties = PhysicalProperties.new(2, 0.6, G.Bounce or 0.3)
		nade.CanTouch = true; nade.CanQuery = false
		nade.CFrame = CFrame.new(from)
		local light = Instance.new("PointLight"); light.Color = Color3.fromRGB(255, 80, 40); light.Range = 6; light.Brightness = 2; light.Parent = nade
		nade.Parent = workspace
		nade:SetNetworkOwner(nil) -- the server runs its physics, not the thrower
		-- lighter gravity for a readable lob (Config.Grenade.Gravity): an upward push that cancels part of gravity
		local gravity = G.Gravity or 1
		if gravity ~= 1 then
			local att = Instance.new("Attachment"); att.Parent = nade
			local lift = Instance.new("VectorForce")
			lift.Attachment0 = att; lift.RelativeTo = Enum.ActuatorRelativeTo.World; lift.ApplyAtCenterOfMass = true
			lift.Force = Vector3.new(0, nade:GetMass() * workspace.Gravity * (1 - gravity), 0)
			lift.Parent = nade
		end
		nade.AssemblyLinearVelocity = dir * G.ThrowSpeed + head.AssemblyLinearVelocity * 0.5
		local nadeChar = char
		-- once it's on the ground, rolling dies out quickly (Config.Grenade.RollDrag) instead of rolling like a marble
		local groundParams = RaycastParams.new()
		groundParams.FilterType = Enum.RaycastFilterType.Exclude
		groundParams.FilterDescendantsInstances = {nade}
		local rollConn = RunService.Heartbeat:Connect(function(dt)
			if not nade.Parent or (G.RollDrag or 0) <= 0 then return end
			if workspace:Raycast(nade.Position, Vector3.new(0, -(nade.Size.Y / 2 + 0.15), 0), groundParams) then
				local v = nade.AssemblyLinearVelocity
				local k = math.exp(-G.RollDrag * dt)
				nade.AssemblyLinearVelocity = Vector3.new(v.X * k, v.Y, v.Z * k)
				nade.AssemblyAngularVelocity *= k
			end
		end)

		local done = false
		local function explode(directVictim)
			if done then return end
			done = true
			rollConn:Disconnect()
			local pos = nade.Position
			nade:Destroy()
			local boom = Instance.new("Explosion") -- looks only: no pressure, breaks nothing; damage is ours below
			boom.BlastPressure = 0; boom.DestroyJointRadiusPercent = 0; boom.BlastRadius = G.Radius * 0.5
			boom.Position = pos; boom.Parent = workspace
			Remotes.Grenade:FireAllClients(pos) -- each client plays the explosion sound there
			local ignore = {}
			for _, p in Players:GetPlayers() do if p.Character then table.insert(ignore, p.Character) end end
			if player.Parent then blastHits(player, pos, ignore, directVictim) end
		end
		nade.Touched:Connect(function(hit)
			if done then return end
			local model = hit:FindFirstAncestorOfClass("Model")
			local victim = model and Players:GetPlayerFromCharacter(model)
			if victim and model ~= nadeChar and victim:GetAttribute("InMatch") then explode(victim) end
		end)
		task.delay(G.Fuse, explode)
	end)
	Players.PlayerRemoving:Connect(function(player) states[player] = nil end)
end

return WeaponService
