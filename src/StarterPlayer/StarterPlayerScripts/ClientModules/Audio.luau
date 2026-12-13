local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")
local Debris = game:GetService("Debris")
local ContentProvider = game:GetService("ContentProvider")
local TweenService = game:GetService("TweenService")
local RS = game:GetService("ReplicatedStorage")

local Audio = {}

function Audio.Init(ctx)
	ctx.Audio = Audio
	local player = Players.LocalPlayer
	local Config = ctx.Config
	local music = Instance.new("SoundGroup"); music.Name = "Music"; music.Volume = ctx.Settings.Music; music.Parent = SoundService
	local sfx = Instance.new("SoundGroup"); sfx.Name = "SFX"; sfx.Volume = ctx.Settings.SFX; sfx.Parent = SoundService
	local current

	local function playMusic(list)
		if current then current:Destroy(); current = nil end
		local id = list and list[math.random(#list)]
		if not id or id == "" then return end
		local s = Instance.new("Sound")
		s.SoundId = id; s.Looped = #list == 1; s.SoundGroup = music; s.Volume = Config.MusicVolume; s.Parent = SoundService
		s:Play()
		current = s
		if #list > 1 then s.Ended:Connect(function() if current == s then playMusic(list) end end) end
	end

	-- background loop for the lobby or the current map; shares the Music slider and fades between places
	local ambient, ambientId
	local function fade(s, to, done)
		local tw = TweenService:Create(s, TweenInfo.new(Config.AmbientFadeTime), {Volume = to})
		if done then tw.Completed:Connect(done) end
		tw:Play()
	end
	local function playAmbient(id, key)
		if id == ambientId then return end
		ambientId = id
		if ambient then local old = ambient; fade(old, 0, function() old:Destroy() end); ambient = nil end
		if not id or id == "" then return end
		local s = Instance.new("Sound")
		s.SoundId = id; s.Looped = true; s.SoundGroup = music; s.Volume = 0; s.Parent = SoundService
		s:Play()
		fade(s, Config.AmbientVolume * (Config.SoundLevels[key] or 1))
		ambient = s
	end
	local function ambientFor()
		if not player:GetAttribute("InMatch") then return Config.LobbyAmbient, "Ambient_Lobby" end
		local name = RS:GetAttribute("MapName")
		for _, m in Config.Maps do if m.Name == name then return m.Ambient, "Ambient_" .. m.Id end end
	end

	local function refresh()
		playMusic(player:GetAttribute("InMatch") and Config.Music.Match or Config.Music.Lobby)
		playAmbient(ambientFor())
	end
	player:GetAttributeChangedSignal("InMatch"):Connect(refresh)
	RS:GetAttributeChangedSignal("MapName"):Connect(function() playAmbient(ambientFor()) end)
	refresh()

	function Audio.SetMusic(v) ctx.Settings.Music = v; music.Volume = v end
	function Audio.SetSFX(v) ctx.Settings.SFX = v; sfx.Volume = v end

	-- one loaded Sound per id; plays clone it, so a sound is fetched once and the first shot isn't silent or late.
	-- Templates sit (silent) in SoundService because a Sound only finishes loading once it is in the game.
	local templateFolder = Instance.new("Folder"); templateFolder.Name = "SoundTemplates"; templateFolder.Parent = SoundService
	local templates = {}
	local function template(id)
		local t = templates[id]
		if not t then t = Instance.new("Sound"); t.SoundId = id; t.Volume = Config.SFXVolume; t.Parent = templateFolder; templates[id] = t end
		return t
	end
	task.spawn(function()
		local list = {}
		local function add(id) if id and id ~= "" and not templates[id] then table.insert(list, template(id)) end end
		for _, id in Config.Sounds do add(id) end
		for _, w in Config.Weapons do add(w.ShotSound); add(w.ReloadSound) end
		for _, l in Config.Music do for _, id in l do add(id) end end
		add(Config.LobbyAmbient)
		for _, m in Config.Maps do add(m.Ambient) end
		if #list > 0 then ContentProvider:PreloadAsync(list) end
	end)

	local PITCHED = {Shot = true, ShotSilenced = true}

	-- name: a key of Config.Sounds. weaponId (optional): use that gun's own <name>Sound (e.g. ShotSound) if it has one.
	function Audio.Play(name, pos, weaponId)
		local w = weaponId and Config.Weapons[weaponId]
		local id = w and w[name .. "Sound"]
		local level = Config.SoundLevels[weaponId and id and id ~= "" and weaponId .. name or name] or 1
		if not id or id == "" then id = Config.Sounds[name] end
		if not id or id == "" then return end
		local s = template(id):Clone()
		s.SoundGroup = sfx; s.Volume = Config.SFXVolume * level
		if PITCHED[name] then s.PlaybackSpeed = 1 + (math.random() * 2 - 1) * Config.ShotPitchVariation end
		local life = math.max(4, s.TimeLength / s.PlaybackSpeed + 0.3) -- long sounds (sniper echo) aren't cut off
		if typeof(pos) == "Vector3" then
			local a = Instance.new("Part")
			a.Anchored = true; a.CanCollide = false; a.CanQuery = false; a.Transparency = 1; a.Size = Vector3.one; a.Position = pos
			a.Parent = workspace
			s.RollOffMaxDistance = 250; s.Parent = a
			Debris:AddItem(a, life)
		else
			s.Parent = SoundService
			Debris:AddItem(s, life)
		end
		s:Play()
	end
end

return Audio
