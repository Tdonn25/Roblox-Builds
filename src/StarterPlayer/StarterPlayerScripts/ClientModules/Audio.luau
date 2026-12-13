local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")
local Debris = game:GetService("Debris")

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
		s.SoundId = id; s.Looped = #list == 1; s.SoundGroup = music; s.Volume = 1; s.Parent = SoundService
		s:Play()
		current = s
		if #list > 1 then s.Ended:Connect(function() if current == s then playMusic(list) end end) end
	end

	local function refresh() playMusic(player:GetAttribute("InMatch") and Config.Music.Match or Config.Music.Lobby) end
	player:GetAttributeChangedSignal("InMatch"):Connect(refresh)
	refresh()

	function Audio.SetMusic(v) ctx.Settings.Music = v; music.Volume = v end
	function Audio.SetSFX(v) ctx.Settings.SFX = v; sfx.Volume = v end

	function Audio.Play(name, pos)
		local id = Config.Sounds[name]
		if not id or id == "" then return end
		local s = Instance.new("Sound")
		s.SoundId = id; s.SoundGroup = sfx
		if typeof(pos) == "Vector3" then
			local a = Instance.new("Part")
			a.Anchored = true; a.CanCollide = false; a.CanQuery = false; a.Transparency = 1; a.Size = Vector3.one; a.Position = pos
			a.Parent = workspace
			s.RollOffMaxDistance = 250; s.Parent = a
			Debris:AddItem(a, 4)
		else
			s.Parent = SoundService
			Debris:AddItem(s, 4)
		end
		s:Play()
	end
end

return Audio
