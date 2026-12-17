-- All UI is built in code: HUD, lobby menu, loadout editor, shop, passes, settings, map vote, results.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local TweenService = game:GetService("TweenService")

local C3 = Color3.fromRGB
local T = {Bg = C3(12, 14, 22), Panel = C3(22, 25, 37), Panel2 = C3(38, 42, 60), Accent = C3(255, 166, 0),
	Text = C3(240, 242, 250), Dim = C3(150, 156, 175), Good = C3(80, 220, 120), Bad = C3(240, 80, 80)}
local CENTER, LEFT, RIGHT = Enum.TextXAlignment.Center, Enum.TextXAlignment.Left, Enum.TextXAlignment.Right

local function New(cls, props, kids)
	local o = Instance.new(cls)
	local parent = props and props.Parent
	for k, v in props or {} do if k ~= "Parent" then o[k] = v end end
	for _, k in kids or {} do k.Parent = o end
	o.Parent = parent
	return o
end
local function Corner(o, r) return New("UICorner", {CornerRadius = UDim.new(0, r or 8), Parent = o}) end
local function Stroke(o, col, th) return New("UIStroke", {Color = col or T.Panel2, Thickness = th or 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = o}) end
local function Label(parent, text, size, pos, ts, props)
	local l = New("TextLabel", {Parent = parent, BackgroundTransparency = 1, Text = text, Size = size, Position = pos or UDim2.new(),
		TextSize = ts or 16, Font = Enum.Font.GothamBold, TextColor3 = T.Text, TextXAlignment = LEFT})
	for k, v in props or {} do l[k] = v end
	return l
end
local function Button(parent, text, size, pos, cb, col)
	local b = New("TextButton", {Parent = parent, Text = text, Size = size, Position = pos or UDim2.new(), BackgroundColor3 = col or T.Panel2,
		TextColor3 = T.Text, Font = Enum.Font.GothamBold, TextSize = 14, AutoButtonColor = true})
	Corner(b, 6)
	if cb then b.Activated:Connect(cb) end
	return b
end
local function clear(f) for _, c in f:GetChildren() do c:Destroy() end end
local function fmtNum(n)
	local r = tostring(math.floor(n)):reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (r:gsub("^,", ""))
end
local function fmtTime(t) t = math.max(0, math.floor(t)); return string.format("%d:%02d", t // 60, t % 60) end

local UI = {}

function UI.Init(ctx)
	local player = Players.LocalPlayer
	local Config, Remotes, St = ctx.Config, ctx.Remotes, ctx.State
	local GunBuilder = require(RS.Shared.GunBuilder)
	local self = {}
	ctx.UI = self

	local mapById = {}
	for _, m in Config.Maps do mapById[m.Id] = m end

	local gui = New("ScreenGui", {Name = "ArenaUI", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 5,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = player:WaitForChild("PlayerGui")})

	----------------------------------------------------------------------------------
	-- Toasts
	local toasts = New("Frame", {Parent = gui, BackgroundTransparency = 1, Size = UDim2.fromOffset(380, 140), Position = UDim2.new(0.5, -190, 1, -230)})
	New("UIListLayout", {Parent = toasts, VerticalAlignment = Enum.VerticalAlignment.Bottom, Padding = UDim.new(0, 4), HorizontalAlignment = Enum.HorizontalAlignment.Center})
	function self.Toast(msg, good)
		local l = Label(toasts, msg, UDim2.new(1, 0, 0, 28), nil, 15, {BackgroundTransparency = 0.15, BackgroundColor3 = T.Panel,
			TextXAlignment = CENTER, TextColor3 = good == false and T.Bad or (good and T.Good or T.Text)})
		Corner(l, 6)
		task.delay(2.6, function() l:Destroy() end)
	end

	-- Top status bar
	local top = New("Frame", {Parent = gui, Size = UDim2.fromOffset(440, 64), Position = UDim2.new(0.5, -220, 0, 12), BackgroundColor3 = T.Bg, BackgroundTransparency = 0.25})
	Corner(top, 10); Stroke(top, T.Accent, 1)
	local topMain = Label(top, "", UDim2.new(1, 0, 0, 34), UDim2.new(0, 0, 0, 4), 22, {TextXAlignment = CENTER})
	local topSub = Label(top, "", UDim2.new(1, 0, 0, 22), UDim2.new(0, 0, 0, 38), 13, {TextXAlignment = CENTER, TextColor3 = T.Dim})

	----------------------------------------------------------------------------------
	-- HUD (in match)
	local hud = New("Frame", {Parent = gui, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false})

	local cross = New("Frame", {Parent = hud, Size = UDim2.fromOffset(0, 0), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1})
	local lines = {}
	for i, d in {{0, -1, 2, 10}, {0, 1, 2, 10}, {-1, 0, 10, 2}, {1, 0, 10, 2}} do
		lines[i] = {d = d, f = New("Frame", {Parent = cross, BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Size = UDim2.fromOffset(d[3], d[4]), AnchorPoint = Vector2.new(0.5, 0.5)})}
	end
	local centreDot = New("Frame", {Parent = hud, Size = UDim2.fromOffset(3, 3), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = T.Accent, BorderSizePixel = 0})

	local hm = New("Frame", {Parent = hud, Size = UDim2.fromOffset(0, 0), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, Visible = false})
	local hmLines = {}
	for _, rot in {45, -45} do
		table.insert(hmLines, New("Frame", {Parent = hm, Size = UDim2.fromOffset(2, 26), AnchorPoint = Vector2.new(0.5, 0.5), Rotation = rot, BorderSizePixel = 0, BackgroundColor3 = Color3.new(1, 1, 1)}))
	end
	local hmToken = 0
	local hmScale = New("UIScale", {Parent = hm})
	function self.Hitmarker(head, kill) -- pops in a little big, then shrinks and fades (item 8)
		hmToken += 1
		local tok = hmToken
		local dur = (kill and 0.3 or 0.15) * Config.UIAnimSpeed
		for _, l in hmLines do
			l.BackgroundColor3 = kill and T.Bad or (head and T.Accent or Color3.new(1, 1, 1))
			l.BackgroundTransparency = 0
			TweenService:Create(l, TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {BackgroundTransparency = 1}):Play()
		end
		hmScale.Scale = kill and 1.6 or 1.3
		TweenService:Create(hmScale, TweenInfo.new(dur * 0.6, Enum.EasingStyle.Back), {Scale = 1}):Play()
		hm.Visible = true
		task.delay(dur, function() if hmToken == tok then hm.Visible = false end end)
	end

	-- Getting hit (item 30): a soft red glow round the screen edges, plus a stronger arc on the side the hit came
	-- from. Only the server's Hurt event starts it (Config.HurtFeedback). Built from frames with gradients, no images.
	local hurtColor = Config.HurtFeedback and Config.HurtFeedback.Color or C3(200, 20, 20)
	-- one red strip along a screen edge, solid at the edge and fading inward. span = share of the side it covers (centred)
	local function edge(parent, side, depth, span)
		local horiz = side == "Top" or side == "Bottom"
		local off = (1 - span) / 2
		local f = New("Frame", {Parent = parent, BorderSizePixel = 0, BackgroundColor3 = hurtColor,
			Size = horiz and UDim2.fromScale(span, depth) or UDim2.fromScale(depth, span),
			Position = side == "Top" and UDim2.fromScale(off, 0) or side == "Bottom" and UDim2.fromScale(off, 1 - depth)
				or side == "Left" and UDim2.fromScale(0, off) or UDim2.fromScale(1 - depth, off)})
		New("UIGradient", {Parent = f, Rotation = ({Top = 90, Bottom = -90, Left = 0, Right = 180})[side],
			Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.45, 0.6), NumberSequenceKeypoint.new(1, 1)})})
		return f
	end
	local SIDES = {"Top", "Bottom", "Left", "Right"}
	local hurtGlow = New("CanvasGroup", {Parent = hud, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, GroupTransparency = 1, ZIndex = 0})
	for _, side in SIDES do edge(hurtGlow, side, (side == "Top" or side == "Bottom") and 0.16 or 0.12, 1) end
	local hurtArcs = {} -- the direction hint: a deeper strip over the middle half of one side
	for _, side in SIDES do
		hurtArcs[side] = New("CanvasGroup", {Parent = hud, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, GroupTransparency = 1, ZIndex = 0})
		edge(hurtArcs[side], side, (side == "Top" or side == "Bottom") and 0.12 or 0.09, 0.5)
	end
	local hurtTween, arcTweens = nil, {}
	Remotes.Hurt.OnClientEvent:Connect(function(dealt, from)
		local H = Config.HurtFeedback
		if not (H and H.Enabled) or type(dealt) ~= "number" or dealt <= 0 or not hud.Visible then return end
		local strength = math.clamp(H.Intensity * math.clamp(dealt / H.FullAt, 0.35, 1), 0, 1)
		hurtGlow.GroupTransparency = math.min(hurtGlow.GroupTransparency, 1 - strength)
		if hurtTween then hurtTween:Cancel() end
		hurtTween = TweenService:Create(hurtGlow, TweenInfo.new(H.FadeTime, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {GroupTransparency = 1})
		hurtTween:Play()
		if H.ShowDirection and typeof(from) == "Vector3" then
			-- which side of the view the hit came from: front = top edge, behind = bottom edge
			local rel = workspace.CurrentCamera.CFrame:PointToObjectSpace(from)
			local ang = math.deg(math.atan2(rel.X, -rel.Z))
			local side = math.abs(ang) <= 45 and "Top" or math.abs(ang) >= 135 and "Bottom" or ang > 0 and "Right" or "Left"
			local g = hurtArcs[side]
			g.GroupTransparency = 1 - math.min(1, strength * 2)
			if arcTweens[side] then arcTweens[side]:Cancel() end
			arcTweens[side] = TweenService:Create(g, TweenInfo.new(H.DirectionTime, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {GroupTransparency = 1})
			arcTweens[side]:Play()
		end
	end)

	-- Damage numbers (fix-list item 30). Drawn only when the server's Hit event says how much your hit did and to
	-- whom. Hits on the same enemy within StackWindow add to one number that pops each time (Config.DamageNumbers).
	local dmgParent = gui.Parent -- PlayerGui: billboards there draw over their Adornee in the world
	local stacks = setmetatable({}, {__mode = "k"}) -- target model -> its current number
	function self.DamageNumber(target, dealt, head, killed, kind)
		local D = Config.DamageNumbers
		if not (D and D.Enabled) or typeof(target) ~= "Instance" or not target:IsA("Model") or type(dealt) ~= "number" or dealt <= 0 then return end
		if not D.ShowOnZombies and not Players:GetPlayerFromCharacter(target) then return end
		local anchor = target:FindFirstChild("Head") or target.PrimaryPart
		if not anchor then return end
		local now = os.clock()
		local s = stacks[target]
		if not (s and s.gui.Parent and now - s.last < D.StackWindow) then
			-- a fresh number, nudged sideways a little so it doesn't sit right on top of the last one
			local bb = New("BillboardGui", {Name = "DamageNumber", Parent = dmgParent, Adornee = anchor, AlwaysOnTop = true, Size = UDim2.fromOffset(160, 70),
				MaxDistance = D.MaxDistance, ResetOnSpawn = false, LightInfluence = 0})
			local holder = New("Frame", {Parent = bb, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1)})
			local scale = New("UIScale", {Parent = holder})
			local tag = Label(holder, "", UDim2.new(1, 0, 0, D.TagSize + 4), UDim2.new(), D.TagSize,
				{TextXAlignment = CENTER, Font = Enum.Font.GothamBlack, TextStrokeTransparency = 0.3})
			local num = Label(holder, "", UDim2.new(1, 0, 1, -(D.TagSize + 4)), UDim2.fromOffset(0, D.TagSize + 4), D.TextSize,
				{TextXAlignment = CENTER, TextYAlignment = Enum.TextYAlignment.Top, Font = Enum.Font.GothamBlack, TextStrokeTransparency = 0.2})
			s = {gui = bb, num = num, tag = tag, scale = scale, total = 0, head = false, kill = false, grenade = false,
				x = (math.random() - 0.5) * 1.2, token = 0}
			stacks[target] = s
		end
		s.last = now
		s.total += dealt
		s.head = s.head or head == true
		s.kill = s.kill or killed == true
		s.grenade = s.grenade or kind == "Grenade"
		s.token += 1
		local tok = s.token
		local col = s.kill and D.Colors.Kill or (s.head and D.Colors.Headshot) or (s.grenade and D.Colors.Grenade) or D.Colors.Body
		s.num.Text = tostring(math.floor(s.total + 0.5))
		s.num.TextColor3 = col
		s.num.TextSize = math.floor(D.TextSize * (s.head and D.HeadshotScale or 1))
		s.tag.Text = s.kill and (s.head and "HEADSHOT KILL" or "KILL") or (s.head and "HEADSHOT" or "")
		s.tag.TextColor3 = col
		for _, l in {s.num, s.tag} do l.TextTransparency = 0; l.TextStrokeTransparency = 0.25 end
		-- pop, then float up and fade out over Lifetime (restarted by every hit on this stack)
		s.scale.Scale = D.PopScale
		TweenService:Create(s.scale, TweenInfo.new(0.18, Enum.EasingStyle.Back), {Scale = 1}):Play()
		s.gui.StudsOffset = Vector3.new(s.x, 1.6, 0)
		TweenService:Create(s.gui, TweenInfo.new(D.Lifetime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {StudsOffset = Vector3.new(s.x, 1.6 + D.Rise, 0)}):Play()
		local fade = TweenInfo.new(D.Lifetime * 0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, D.Lifetime * 0.5)
		for _, l in {s.num, s.tag} do TweenService:Create(l, fade, {TextTransparency = 1, TextStrokeTransparency = 1}):Play() end
		local bbGui = s.gui
		task.delay(D.Lifetime + 0.05, function()
			if s.token == tok then
				bbGui:Destroy()
				if stacks[target] == s then stacks[target] = nil end
			end
		end)
	end

	local hpBack = New("Frame", {Parent = hud, Size = UDim2.fromOffset(280, 18), Position = UDim2.new(0, 24, 1, -44), BackgroundColor3 = T.Bg, BackgroundTransparency = 0.3})
	Corner(hpBack, 6)
	-- pale "damage taken" bar behind the health bar: it catches up a moment after you get hit (item 8)
	local hpLag = New("Frame", {Parent = hpBack, Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 0.9, 0.85), BackgroundTransparency = 0.35, BorderSizePixel = 0}); Corner(hpLag, 6)
	local hpFill = New("Frame", {Parent = hpBack, Size = UDim2.fromScale(1, 1), BackgroundColor3 = T.Good, BorderSizePixel = 0}); Corner(hpFill, 6)
	local hpText = Label(hud, "100", UDim2.fromOffset(280, 24), UDim2.new(0, 24, 1, -72), 20)

	-- coins during matches (fix-list item 12), with a "+50" that floats up when a kill pays out
	local coinHud = Label(hud, "", UDim2.fromOffset(280, 24), UDim2.new(0, 24, 1, -100), 20, {TextColor3 = C3(255, 220, 100)})
	local coinPop = Label(hud, "", UDim2.fromOffset(160, 22), UDim2.new(0, 24, 1, -124), 18, {TextColor3 = C3(255, 220, 100), TextTransparency = 1})
	local lastCoins
	ctx.Events.Profile.Event:Connect(function(p)
		if not p then return end
		if lastCoins and p.Coins > lastCoins and hud.Visible then
			coinPop.Text = "+" .. fmtNum(p.Coins - lastCoins)
			coinPop.Position = UDim2.new(0, 24, 1, -124); coinPop.TextTransparency = 0
			TweenService:Create(coinPop, TweenInfo.new(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{Position = UDim2.new(0, 24, 1, -150), TextTransparency = 1}):Play()
		end
		lastCoins = p.Coins
		coinHud.Text = fmtNum(p.Coins) .. " COINS"
	end)

	local ammoText = Label(hud, "", UDim2.fromOffset(260, 48), UDim2.new(1, -284, 1, -86), 40, {TextXAlignment = RIGHT})
	local wpnText = Label(hud, "", UDim2.fromOffset(260, 22), UDim2.new(1, -284, 1, -112), 16, {TextXAlignment = RIGHT, TextColor3 = T.Accent})
	local nadeText = Label(hud, "", UDim2.fromOffset(260, 20), UDim2.new(1, -284, 1, -134), 14, {TextXAlignment = RIGHT, TextColor3 = T.Dim, TextStrokeTransparency = 0.4}) -- outline: readable on snow
	local function showNades() local n = player:GetAttribute("Grenades") or 0; nadeText.Text = "GRENADES  " .. string.rep("● ", n) .. (n == 0 and "-" or ""); nadeText.TextColor3 = n > 0 and T.Text or T.Dim end
	player:GetAttributeChangedSignal("Grenades"):Connect(showNades)
	showNades()
	local reloadText = Label(hud, "RELOADING", UDim2.fromOffset(300, 26), UDim2.new(0.5, -150, 0.62, 0), 20, {TextXAlignment = CENTER, TextColor3 = T.Accent, Visible = false})
	Label(hud, "1/2 Switch   R Reload   RMB Aim   G Grenade   SHIFT Sprint   C Slide   Q/E Lean" .. (Config.Lean.Toggle and " on/off" or "") .. "   TAB Scoreboard", UDim2.fromOffset(720, 18), UDim2.new(0, 24, 1, -22), 12, {TextColor3 = T.Dim})

	function self.SetAmmo(name, mag, reserve)
		if not name then ammoText.Text = ""; wpnText.Text = ""; reloadText.Visible = false return end
		ammoText.Text = string.format("%d / ", mag) .. (reserve == math.huge and "∞" or string.format("%d", reserve)) -- ∞: unlimited spare ammo in this mode (item 36)
		ammoText.TextColor3 = mag == 0 and T.Bad or T.Text
		wpnText.Text = name
		reloadText.Visible = St.Reloading
	end

	-- scope overlay (sniper)
	local scope = New("Frame", {Parent = gui, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false})
	local ring = New("Frame", {Parent = scope, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1})
	New("UIAspectRatioConstraint", {Parent = ring, AspectRatio = 1, DominantAxis = Enum.DominantAxis.Height})
	New("UICorner", {Parent = ring, CornerRadius = UDim.new(0.5, 0)})
	New("UIStroke", {Parent = ring, Color = Color3.new(0, 0, 0), Thickness = 1600, ApplyStrokeMode = Enum.ApplyStrokeMode.Border})
	New("Frame", {Parent = scope, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0})
	New("Frame", {Parent = scope, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, 1, 1, 0), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0})
	function self.SetScope(on) scope.Visible = on and hud.Visible end

	-- health
	local function bindChar(char)
		local hum = char:WaitForChild("Humanoid")
		local function upd()
			local h = math.max(0, hum.Health)
			local size = UDim2.fromScale(h / hum.MaxHealth, 1)
			TweenService:Create(hpFill, TweenInfo.new(0.15 * Config.UIAnimSpeed), {Size = size}):Play()
			-- the pale bar waits a moment, then slides down (healing just moves it up at once)
			if size.X.Scale >= hpLag.Size.X.Scale then hpLag.Size = size
			else TweenService:Create(hpLag, TweenInfo.new(0.5 * Config.UIAnimSpeed, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, 0.35 * Config.UIAnimSpeed), {Size = size}):Play() end
			hpFill.BackgroundColor3 = h < 30 and T.Bad or T.Good
			hpText.Text = tostring(math.ceil(h))
		end
		hum.HealthChanged:Connect(upd)
		upd()
	end
	if player.Character then task.spawn(bindChar, player.Character) end
	player.CharacterAdded:Connect(bindChar)

	-- kill feed
	local lastKiller
	local feed = New("Frame", {Parent = hud, Size = UDim2.fromOffset(360, 220), Position = UDim2.new(1, -380, 0, 20), BackgroundTransparency = 1})
	New("UIListLayout", {Parent = feed, Padding = UDim.new(0, 3), HorizontalAlignment = Enum.HorizontalAlignment.Right, SortOrder = Enum.SortOrder.LayoutOrder})
	local feedN = 0
	Remotes.KillFeed.OnClientEvent:Connect(function(killer, victim, weapon, head)
		local mine = killer == player.Name or victim == player.Name
		-- each line slides in from the right and fades out (item 8); the oldest goes when there are too many
		feedN += 1
		local row = New("Frame", {Parent = feed, Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, LayoutOrder = feedN})
		local l = Label(row, killer .. "  [" .. weapon .. (head and " HS" or "") .. "]  " .. victim, UDim2.new(1, 0, 1, 0), UDim2.fromOffset(380, 0), 14, {
			BackgroundColor3 = mine and T.Accent or T.Bg, BackgroundTransparency = 0.3, TextColor3 = mine and Color3.new(0, 0, 0) or T.Text, TextXAlignment = RIGHT})
		Corner(l, 4)
		TweenService:Create(l, TweenInfo.new(0.25 * Config.UIAnimSpeed, Enum.EasingStyle.Quart), {Position = UDim2.new()}):Play()
		local rows = {}
		for _, c in feed:GetChildren() do if c:IsA("Frame") then table.insert(rows, c) end end
		table.sort(rows, function(a, b) return a.LayoutOrder < b.LayoutOrder end)
		for i = 1, #rows - Config.KillFeedMax do rows[i]:Destroy() end
		task.delay(Config.KillFeedTime, function()
			if not row.Parent then return end
			local fade = TweenInfo.new(0.4 * Config.UIAnimSpeed)
			TweenService:Create(l, fade, {BackgroundTransparency = 1, TextTransparency = 1}):Play()
			task.delay(0.4 * Config.UIAnimSpeed, function() row:Destroy() end)
		end)
		if victim == player.Name then lastKiller = killer end
	end)

	-- Kill list (fix-list item 37): a thin strip under the timer with the leaders by kills, plus you when you're not
	-- one of them. Equal kills share a place. Reads the same leaderstats as the scoreboard (Config.KillList).
	local killList = New("Frame", {Name = "KillList", Parent = hud, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 80), Size = UDim2.fromOffset(440, 24), BackgroundTransparency = 1, Visible = false})
	local killChips = {}
	local function killChip(i)
		local c = killChips[i]
		if c then return c end
		c = New("Frame", {Parent = killList, BackgroundTransparency = 0.25, BorderSizePixel = 0}); Corner(c, 6)
		local ell = {TextTruncate = Enum.TextTruncate.AtEnd}
		killChips[i] = {Frame = c, Place = Label(c, "", UDim2.new(0, 20, 1, 0), UDim2.fromOffset(6, 0), 13),
			Name = Label(c, "", UDim2.new(1, -62, 1, 0), UDim2.fromOffset(26, 0), 13, ell),
			Kills = Label(c, "", UDim2.new(0, 32, 1, 0), UDim2.new(1, -38, 0, 0), 14, {TextXAlignment = RIGHT})}
		return killChips[i]
	end
	local function killRows() -- everyone in the match, best first; the same people as on the results screen
		local rows = {}
		for _, pl in Players:GetPlayers() do
			local ls = pl:FindFirstChild("leaderstats")
			local k, d = ls and ls:FindFirstChild("Kills"), ls and ls:FindFirstChild("Deaths")
			if k and d and not (pl:GetAttribute("AFK") and k.Value + d.Value == 0) then
				table.insert(rows, {Name = pl.Name, Me = pl == player, K = k.Value, D = d.Value})
			end
		end
		return rows
	end
	local function updateKillList(show, dead)
		local KL = Config.KillList
		local view = gui.AbsoluteSize
		-- on a short screen the death text comes up to here: make room for it
		show = show and KL ~= nil and KL.Enabled and not (dead and view.Y * 0.2 < 108)
		killList.Visible = show
		-- wide enough for names but clear of the kill feed; on a narrow screen the feed starts below the list instead
		local width = math.clamp(view.X - 780, 440, 640)
		local narrow = view.X < 440 + 780
		feed.Position = UDim2.new(1, -380, 0, show and narrow and 110 or 20)
		if not show then return end
		local rows = killRows()
		-- same kills: fewer deaths first, then by name, so the order never flickers
		table.sort(rows, function(a, b)
			if a.K ~= b.K then return a.K > b.K end
			if a.D ~= b.D then return a.D < b.D end
			return a.Name < b.Name
		end)
		local shown, meShown = {}, false
		for i, r in rows do
			r.Place = (i > 1 and rows[i - 1].K == r.K) and rows[i - 1].Place or i
			if i <= KL.Top then table.insert(shown, r); meShown = meShown or r.Me
			elseif r.Me and not meShown then table.insert(shown, r) end
		end
		killList.Size = UDim2.fromOffset(width, 24)
		local n = #shown
		local w = math.min((width - 4 * (n - 1)) / math.max(n, 1), 190) -- with few players the boxes stay small, in the middle
		local x0 = (width - (w * n + 4 * (n - 1))) / 2
		for i, r in shown do
			local c = killChip(i)
			c.Frame.Visible = true
			c.Frame.Size = UDim2.new(0, w, 1, 0); c.Frame.Position = UDim2.fromOffset(x0 + (i - 1) * (w + 4), 0)
			c.Frame.BackgroundColor3 = r.Me and T.Accent or T.Bg
			c.Place.Text = rows[1].K > 0 and tostring(r.Place) or "-" -- no places until someone has a kill
			c.Name.Text = r.Me and "YOU" or r.Name
			c.Kills.Text = tostring(r.K)
			local text = r.Me and Color3.new(0, 0, 0) or T.Text
			c.Name.TextColor3 = text; c.Kills.TextColor3 = text
			c.Place.TextColor3 = r.Me and text or T.Accent
		end
		for i = n + 1, #killChips do killChips[i].Frame.Visible = false end
	end

	-- death overlay + countdown
	local death = New("Frame", {Parent = hud, Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1 - Config.Death.OverlayDarkness, Visible = false})
	local deathText = Label(death, "ELIMINATED", UDim2.new(1, 0, 0, 48), UDim2.fromScale(0, 0.2), 36, {TextXAlignment = CENTER, TextColor3 = T.Bad, TextStrokeTransparency = 0.5}) -- higher up since item 33, so the middle stays clear
	local countdown = Label(hud, "", UDim2.fromScale(1, 0.2), UDim2.fromScale(0, 0.25), 70, {TextXAlignment = CENTER, TextColor3 = T.Accent, Visible = false})

	-- scoreboard (hold TAB)
	local board = New("Frame", {Parent = gui, Size = UDim2.fromOffset(540, 400), Position = UDim2.new(0.5, -270, 0.5, -200), BackgroundColor3 = T.Bg, BackgroundTransparency = 0.1, Visible = false})
	Corner(board, 10); Stroke(board, T.Accent, 2)
	Label(board, "SCOREBOARD", UDim2.new(1, 0, 0, 36), UDim2.new(0, 16, 0, 4), 20, {TextColor3 = T.Accent})
	local boardList = New("Frame", {Parent = board, Size = UDim2.new(1, -24, 1, -50), Position = UDim2.new(0, 12, 0, 42), BackgroundTransparency = 1})
	New("UIListLayout", {Parent = boardList, Padding = UDim.new(0, 3)})
	local function buildBoard()
		clear(boardList)
		New("UIListLayout", {Parent = boardList, Padding = UDim.new(0, 3)})
		local rows = {}
		for _, pl in Players:GetPlayers() do
			local ls = pl:FindFirstChild("leaderstats")
			table.insert(rows, {pl = pl, k = ls and ls.Kills.Value or 0, d = ls and ls.Deaths.Value or 0})
		end
		table.sort(rows, function(a, b) return a.k > b.k end)
		for i, r in rows do
			if i > 12 then break end
			local row = New("Frame", {Parent = boardList, Size = UDim2.new(1, 0, 0, 26), BackgroundColor3 = r.pl == player and T.Panel2 or T.Panel})
			Corner(row, 4)
			Label(row, i .. ".  " .. (r.pl:GetAttribute("VIP") and "[VIP] " or "") .. r.pl.Name .. (r.pl:GetAttribute("AFK") and "  [AFK]" or ""), UDim2.new(0.6, 0, 1, 0), UDim2.new(0, 8, 0, 0), 14)
			Label(row, "K " .. r.k, UDim2.new(0.18, 0, 1, 0), UDim2.new(0.6, 0, 0, 0), 14, {TextColor3 = T.Good})
			Label(row, "D " .. r.d, UDim2.new(0.18, 0, 1, 0), UDim2.new(0.8, 0, 0, 0), 14, {TextColor3 = T.Bad})
		end
	end
	UIS.InputBegan:Connect(function(i, gp)
		if i.KeyCode == Enum.KeyCode.Tab then buildBoard(); board.Visible = true end
	end)
	UIS.InputEnded:Connect(function(i) if i.KeyCode == Enum.KeyCode.Tab then board.Visible = false end end)

	----------------------------------------------------------------------------------
	-- Lobby UI
	local lobby = New("Frame", {Parent = gui, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1})

	local card = New("Frame", {Parent = lobby, Size = UDim2.fromOffset(280, 92), Position = UDim2.fromOffset(16, 16), BackgroundColor3 = T.Bg, BackgroundTransparency = 0.2})
	Corner(card, 10); Stroke(card, T.Panel2, 1)
	local nameL = Label(card, player.DisplayName, UDim2.new(1, -16, 0, 24), UDim2.new(0, 12, 0, 6), 18)
	local levelL = Label(card, "LV 1", UDim2.new(1, -16, 0, 18), UDim2.new(0, 12, 0, 30), 14, {TextColor3 = T.Accent})
	local coinsL = Label(card, "0 COINS", UDim2.new(1, -16, 0, 18), UDim2.new(0, 12, 0, 50), 14, {TextXAlignment = RIGHT, TextColor3 = C3(255, 220, 100)})
	local xpBack = New("Frame", {Parent = card, Size = UDim2.new(1, -24, 0, 6), Position = UDim2.new(0, 12, 1, -14), BackgroundColor3 = T.Panel2, BorderSizePixel = 0}); Corner(xpBack, 3)
	local xpFill = New("Frame", {Parent = xpBack, Size = UDim2.fromScale(0, 1), BackgroundColor3 = T.Accent, BorderSizePixel = 0}); Corner(xpFill, 3)
	local statsL = Label(card, "", UDim2.new(1, -16, 0, 18), UDim2.new(0, 12, 0, 50), 12, {TextColor3 = T.Dim})
	local rankL = Label(card, "", UDim2.new(1, -24, 0, 18), UDim2.new(0, 12, 0, 30), 14, {TextXAlignment = RIGHT}) -- item 23

	local function updateCard()
		local p = ctx.Profile
		if not p then return end
		levelL.Text = "LV " .. p.Level .. (p.Passes and p.Passes.VIP and "   [VIP]" or "")
		coinsL.Text = fmtNum(p.Coins) .. " COINS"
		statsL.Text = string.format("K %d  D %d  W %d", p.Kills, p.Deaths, p.Wins)
		local tier = Config.Tier(p.Rating)
		rankL.Text = string.upper(tier.Name) .. "  " .. (p.Rating or 0); rankL.TextColor3 = tier.Color
		local start, nxt = ((p.Level - 1) ^ 2) * 100, (p.Level ^ 2) * 100
		xpFill.Size = UDim2.fromScale(math.clamp((p.XP - start) / (nxt - start), 0, 1), 1)
	end

	local nav = New("Frame", {Parent = lobby, Size = UDim2.fromOffset(760, 52), Position = UDim2.new(0.5, -380, 1, -76), BackgroundTransparency = 1})
	New("UIListLayout", {Parent = nav, FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), HorizontalAlignment = Enum.HorizontalAlignment.Center})
	Label(lobby, "SHIFT sprint   C slide   Walk around the lobby while you wait!   M menu", UDim2.new(1, 0, 0, 18), UDim2.new(0, 0, 1, -20), 12, {TextXAlignment = CENTER, TextColor3 = T.Dim})

	----------------------------------------------------------------------------------
	-- Menu window
	local menu = New("Frame", {Parent = lobby, Size = UDim2.fromOffset(920, 580), Position = UDim2.new(0.5, -460, 0.5, -290), BackgroundColor3 = T.Bg, Visible = false, ZIndex = 10})
	Corner(menu, 12); Stroke(menu, T.Accent, 2)
	local tabBar = New("Frame", {Parent = menu, BackgroundTransparency = 1, Size = UDim2.new(1, -70, 0, 40), Position = UDim2.fromOffset(12, 8)})
	New("UIListLayout", {Parent = tabBar, FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6)})
	local content = New("Frame", {Parent = menu, BackgroundTransparency = 1, Size = UDim2.new(1, -24, 1, -64), Position = UDim2.fromOffset(12, 54)})

	local currentTab, inspect, previewConn = "Loadout", "AR", nil
	local weaponTab, rightTab = "Primary", "Optic" -- loadout category tabs (fix-list item 10)
	local render

	local BUY_ACTIONS = {BuyWeapon = true, BuyAttach = true, BuySkin = true} -- these play the Purchase sound
	local function act(...)
		local ok, r = pcall(function(...) return Remotes.Shop:InvokeServer(...) end, ...)
		if not ok or not r then return nil end
		if r.profile then ctx.SetProfile(r.profile) end
		if r.msg and r.msg ~= "" then self.Toast(r.msg, r.ok) end
		if r.ok then ctx.Audio.Play(BUY_ACTIONS[(...)] and "Purchase" or "Click") end
		return r
	end

	local function statBar(parent, y, label, frac)
		Label(parent, label, UDim2.fromOffset(90, 16), UDim2.new(0, 12, 0, y), 12, {TextColor3 = T.Dim})
		local back = New("Frame", {Parent = parent, Size = UDim2.new(1, -120, 0, 8), Position = UDim2.new(0, 104, 0, y + 4), BackgroundColor3 = T.Panel2, BorderSizePixel = 0}); Corner(back, 4)
		New("Frame", {Parent = back, Size = UDim2.fromScale(math.clamp(frac, 0.03, 1), 1), BackgroundColor3 = T.Accent, BorderSizePixel = 0}).Name = "Fill"
		Corner(back.Fill, 4)
	end

	-- a row of small category tabs; the selected one is highlighted
	local function tabRow(parent, names, labels, selected, pos, width, onPick)
		local bar = New("Frame", {Parent = parent, BackgroundTransparency = 1, Size = UDim2.new(0, width, 0, 26), Position = pos})
		New("UIListLayout", {Parent = bar, FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4)})
		local w = math.floor((width - 4 * (#names - 1)) / #names)
		for _, n in names do
			local on = n == selected
			local b = Button(bar, labels[n] or n:upper(), UDim2.fromOffset(w, 26), nil, function() onPick(n) end, on and T.Accent or T.Panel2)
			b.TextColor3 = on and Color3.new(0, 0, 0) or T.Text
			b.TextSize = 11
		end
		return bar
	end

	local function renderLoadout()
		local p = ctx.Profile
		if not p then Label(content, "Loading profile...", UDim2.fromScale(1, 1), nil, 20, {TextXAlignment = CENTER}) return end
		local lo = p.Loadouts[p.Selected]
		local def = Config.Weapons[inspect]

		-- left: slots + weapons
		local left = New("Frame", {Parent = content, BackgroundColor3 = T.Panel, Size = UDim2.new(0, 220, 1, 0)}); Corner(left, 8)
		Label(left, "LOADOUT SLOT", UDim2.new(1, -16, 0, 18), UDim2.fromOffset(8, 6), 12, {TextColor3 = T.Dim})
		for i = 1, p.MaxSlots do
			Button(left, tostring(i), UDim2.fromOffset(36, 28), UDim2.fromOffset(8 + (i - 1) * 40, 26), function() act("SetSlot", i) end, i == p.Selected and T.Accent or T.Panel2).TextColor3 = i == p.Selected and Color3.new(0, 0, 0) or T.Text
		end
		if p.MaxSlots < Config.MaxSlotsExtra then
			Label(left, "More slots in PASSES", UDim2.new(1, -16, 0, 14), UDim2.fromOffset(8, 56), 11, {TextColor3 = T.Dim})
		end
		-- weapon categories: only the chosen slot's guns are listed
		if def.Slot ~= weaponTab then weaponTab = def.Slot end
		tabRow(left, {"Primary", "Secondary"}, {}, weaponTab, UDim2.fromOffset(8, 74), 204, function(slot)
			if slot == weaponTab then return end
			weaponTab = slot
			local pick = lo[slot]
			if not pick then
				for _, id in Config.WeaponOrder do if Config.Weapons[id].Slot == slot then pick = id break end end
			end
			inspect = pick or inspect
			render()
		end)
		local list = New("ScrollingFrame", {Parent = left, BackgroundTransparency = 1, Size = UDim2.new(1, -8, 1, -112), Position = UDim2.fromOffset(4, 106), ScrollBarThickness = 3,
			CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, BorderSizePixel = 0})
		New("UIListLayout", {Parent = list, Padding = UDim.new(0, 4)})
		for _, id in Config.WeaponOrder do
			local w = Config.Weapons[id]
			if w.Slot ~= weaponTab then continue end
			local owned = p.OwnedWeapons[id]
			local equipped = lo[w.Slot] == id
			local status = equipped and "EQUIPPED" or (owned and "OWNED" or fmtNum(w.Price) .. "c")
			local b = Button(list, "", UDim2.new(1, -6, 0, 44), nil, function() inspect = id; render() end, id == inspect and C3(60, 66, 94) or T.Panel2)
			Label(b, w.Name, UDim2.new(1, -12, 0, 22), UDim2.fromOffset(8, 3), 13, {TextXAlignment = LEFT})
			Label(b, w.Slot:upper() .. "  -  " .. status, UDim2.new(1, -12, 0, 16), UDim2.fromOffset(8, 24), 11, {TextColor3 = equipped and T.Good or (owned and T.Dim or C3(255, 220, 100))})
		end

		-- middle: preview, stats, buy/equip
		local mid = New("Frame", {Parent = content, BackgroundColor3 = T.Panel, Size = UDim2.new(0, 360, 1, 0), Position = UDim2.fromOffset(228, 0)}); Corner(mid, 8)
		local attach = p.Attach[inspect] or {}
		local skinId = p.Skins[inspect] or "Default"
		if not Config.OwnsSkin(p, skinId) then skinId = "Default" end
		local vp = New("ViewportFrame", {Parent = mid, Size = UDim2.new(1, -16, 0, 200), Position = UDim2.fromOffset(8, 8), BackgroundColor3 = T.Bg, Ambient = C3(160, 160, 170), LightColor = C3(255, 255, 255)})
		Corner(vp, 8)
		local vcam = New("Camera", {Parent = vp, FieldOfView = 38, CFrame = CFrame.lookAt(Vector3.new(0, 0.7, 5.2), Vector3.new(0, -0.1, 0))}) -- closer, to show the gun detail
		vp.CurrentCamera = vcam
		local gun = GunBuilder.Build(inspect, skinId, attach, true)
		gun.Parent = vp
		previewConn = RunService.RenderStepped:Connect(function() gun:PivotTo(CFrame.Angles(0, os.clock() * 0.9, 0) * CFrame.Angles(0.15, 0, 0)) end)

		Label(mid, def.Name, UDim2.new(1, -16, 0, 24), UDim2.fromOffset(12, 212), 18, {TextColor3 = T.Accent})
		Label(mid, def.Desc, UDim2.new(1, -16, 0, 16), UDim2.fromOffset(12, 236), 12, {TextColor3 = T.Dim})
		local s = Config.GetStats(inspect, attach)
		statBar(mid, 262, "DAMAGE", s.Damage * s.Pellets / 120)
		statBar(mid, 282, "FIRE RATE", s.RPM / 900)
		statBar(mid, 302, "RANGE", s.Range / 800)
		statBar(mid, 322, "MAGAZINE", s.Mag / 40)
		statBar(mid, 342, "HANDLING", (3.6 - s.Reload) / 3 + 0.1)
		statBar(mid, 362, "CONTROL", 1 - s.Recoil / 6.5)
		local owned = p.OwnedWeapons[inspect]
		local equipped = lo[def.Slot] == inspect
		if not owned then
			Button(mid, "BUY  -  " .. fmtNum(def.Price) .. " COINS", UDim2.new(1, -24, 0, 36), UDim2.new(0, 12, 1, -48), function() act("BuyWeapon", inspect) end, T.Accent).TextColor3 = Color3.new(0, 0, 0)
		elseif equipped then
			Button(mid, "EQUIPPED IN SLOT " .. p.Selected, UDim2.new(1, -24, 0, 36), UDim2.new(0, 12, 1, -48), nil, T.Panel2).TextColor3 = T.Good
		else
			Button(mid, "EQUIP AS " .. def.Slot:upper(), UDim2.new(1, -24, 0, 36), UDim2.new(0, 12, 1, -48), function() act("SetWeapon", inspect) end, T.Good).TextColor3 = Color3.new(0, 0, 0)
		end

		-- right: attachments + skins
		-- category tabs: this gun's attachment slots plus skins; only the chosen one is listed
		local cats = table.clone(def.Categories)
		table.insert(cats, "Skins")
		if not table.find(cats, rightTab) then rightTab = cats[1] end
		local rightPanel = New("Frame", {Parent = content, BackgroundColor3 = T.Panel, Size = UDim2.new(1, -596, 1, 0), Position = UDim2.fromOffset(596, 0)}); Corner(rightPanel, 8)
		tabRow(rightPanel, cats, {}, rightTab, UDim2.fromOffset(6, 6), 284, function(cat) rightTab = cat; render() end)
		local right = New("ScrollingFrame", {Parent = rightPanel, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, -38), Position = UDim2.fromOffset(0, 38),
			ScrollBarThickness = 4, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, BorderSizePixel = 0})
		New("UIListLayout", {Parent = right, Padding = UDim.new(0, 4)})
		New("UIPadding", {Parent = right, PaddingTop = UDim.new(0, 6), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 10), PaddingBottom = UDim.new(0, 6)})
		local function row(text, sub, col, cb)
			local b = Button(right, "", UDim2.new(1, 0, 0, 32), nil, cb, T.Panel2)
			Label(b, text, UDim2.new(0.62, 0, 1, 0), UDim2.fromOffset(8, 0), 13, {TextColor3 = col or T.Text})
			Label(b, sub, UDim2.new(0.38, -8, 1, 0), UDim2.new(0.62, 0, 0, 0), 12, {TextXAlignment = RIGHT, TextColor3 = T.Dim})
		end
		for _, cat in def.Categories do
			if cat ~= rightTab then continue end
			row("None", attach[cat] == nil and "EQUIPPED" or "", T.Text, function() act("SetAttach", inspect, cat, "None") end)
			for _, aid in Config.AttachOrder do
				local a = Config.Attachments[aid]
				if a.Cat == cat then
					local isOwned = p.OwnedAttach[aid]
					local sub = attach[cat] == aid and "EQUIPPED" or (isOwned and "OWNED" or fmtNum(a.Price) .. "c")
					row(a.Name, sub, attach[cat] == aid and T.Good or T.Text, function()
						if not isOwned then
							local r = act("BuyAttach", aid)
							if not (r and r.ok) then return end
						end
						act("SetAttach", inspect, cat, aid)
					end)
				end
			end
		end
		for _, sid in rightTab == "Skins" and Config.SkinOrder or {} do
			local sk = Config.Skins[sid]
			local isOwned = Config.OwnsSkin(p, sid)
			local sub = (p.Skins[inspect] or "Default") == sid and "EQUIPPED" or (isOwned and "OWNED" or (sk.Premium and "PREMIUM" or (sk.VIP and "VIP" or fmtNum(sk.Price) .. "c")))
			row(sk.Name, sub, Config.RarityColors[sk.Rarity], function()
				if isOwned then act("SetSkin", inspect, sid)
				elseif sk.Premium then act("PromptPass", "PremiumSkins")
				elseif sk.VIP then act("PromptPass", "VIP")
				else
					local r = act("BuySkin", sid)
					if r and r.ok then act("SetSkin", inspect, sid) end
				end
			end)
		end
	end

	local function renderShop()
		local p = ctx.Profile
		if not p then return end
		local scroll = New("ScrollingFrame", {Parent = content, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ScrollBarThickness = 4, BorderSizePixel = 0,
			CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y})
		New("UIGridLayout", {Parent = scroll, CellSize = UDim2.fromOffset(208, 150), CellPadding = UDim2.fromOffset(8, 8)})
		for _, sid in Config.SkinOrder do
			local sk = Config.Skins[sid]
			local isOwned = Config.OwnsSkin(p, sid)
			local f = New("Frame", {Parent = scroll, BackgroundColor3 = T.Panel}); Corner(f, 8); Stroke(f, Config.RarityColors[sk.Rarity], 1)
			for i, col in {sk.Main, sk.Accent, sk.Dark} do
				New("Frame", {Parent = f, Size = UDim2.new(0.333, -8, 0, 46), Position = UDim2.new((i - 1) * 0.333, 6, 0, 8), BackgroundColor3 = col, BorderSizePixel = 0}).Name = "S" .. i
				Corner(f["S" .. i], 6)
			end
			Label(f, sk.Name, UDim2.new(1, -12, 0, 20), UDim2.fromOffset(8, 62), 14)
			Label(f, sk.Rarity:upper(), UDim2.new(1, -12, 0, 14), UDim2.fromOffset(8, 82), 11, {TextColor3 = Config.RarityColors[sk.Rarity]})
			local txt = isOwned and "OWNED" or (sk.Premium and "PREMIUM PASS" or (sk.VIP and "VIP PASS" or "BUY  " .. fmtNum(sk.Price) .. "c"))
			local b = Button(f, txt, UDim2.new(1, -16, 0, 28), UDim2.new(0, 8, 1, -36), function()
				if isOwned then self.Toast("Equip skins from the LOADOUT tab", nil)
				elseif sk.Premium then act("PromptPass", "PremiumSkins")
				elseif sk.VIP then act("PromptPass", "VIP")
				else act("BuySkin", sid) end
			end, isOwned and T.Panel2 or T.Accent)
			b.TextColor3 = isOwned and T.Good or Color3.new(0, 0, 0)
		end
	end

	local function renderPasses()
		local p = ctx.Profile
		if not p then return end
		local scroll = New("ScrollingFrame", {Parent = content, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ScrollBarThickness = 4, BorderSizePixel = 0,
			CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y})
		New("UIListLayout", {Parent = scroll, Padding = UDim.new(0, 8)})
		Label(scroll, "GAMEPASSES", UDim2.new(1, 0, 0, 22), nil, 16, {TextColor3 = T.Accent})
		for _, key in Config.PassOrder do
			local def = Config.Gamepasses[key]
			local owned = p.Passes and p.Passes[key]
			local f = New("Frame", {Parent = scroll, Size = UDim2.new(1, -10, 0, 70), BackgroundColor3 = T.Panel}); Corner(f, 8)
			Label(f, def.Name, UDim2.new(1, -220, 0, 26), UDim2.fromOffset(14, 8), 18)
			Label(f, def.Desc, UDim2.new(1, -220, 0, 30), UDim2.fromOffset(14, 34), 12, {TextColor3 = T.Dim, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top})
			local b = Button(f, owned and "OWNED" or ("BUY  R$ " .. def.Robux), UDim2.fromOffset(180, 40), UDim2.new(1, -196, 0.5, -20), function() if not owned then act("PromptPass", key) end end, owned and T.Panel2 or T.Accent)
			b.TextColor3 = owned and T.Good or Color3.new(0, 0, 0)
		end
		Label(scroll, "COIN PACKS", UDim2.new(1, 0, 0, 22), nil, 16, {TextColor3 = T.Accent})
		local packs = New("Frame", {Parent = scroll, Size = UDim2.new(1, -10, 0, 90), BackgroundTransparency = 1})
		New("UIListLayout", {Parent = packs, FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8)})
		for i, prod in Config.Products do
			local f = New("Frame", {Parent = packs, Size = UDim2.new(0.333, -6, 1, 0), BackgroundColor3 = T.Panel}); Corner(f, 8)
			Label(f, prod.Name, UDim2.new(1, -12, 0, 24), UDim2.fromOffset(10, 8), 16, {TextColor3 = C3(255, 220, 100)})
			Button(f, "BUY  R$ " .. prod.Robux, UDim2.new(1, -20, 0, 34), UDim2.new(0, 10, 1, -44), function() act("PromptProduct", i) end, T.Accent).TextColor3 = Color3.new(0, 0, 0)
		end
	end

	local function renderSettings()
		local s = ctx.Settings
		local rows = {
			{"Music & ambience", "Music", 0.1, 0, 1, function(v) ctx.Audio.SetMusic(v) end},
			{"SFX volume", "SFX", 0.1, 0, 1, function(v) ctx.Audio.SetSFX(v) end},
			{"Mouse sensitivity", "Sens", 0.1, 0.2, 2, function() end},
			{"Field of view", "FOV", 5, 60, 100, function() end},
		}
		local y = 10
		for _, r in rows do
			local f = New("Frame", {Parent = content, Size = UDim2.new(1, 0, 0, 56), Position = UDim2.fromOffset(0, y), BackgroundColor3 = T.Panel}); Corner(f, 8)
			Label(f, r[1], UDim2.new(0.5, 0, 1, 0), UDim2.fromOffset(16, 0), 16)
			local val = Label(f, "", UDim2.fromOffset(90, 56), UDim2.new(1, -190, 0, 0), 16, {TextXAlignment = CENTER, TextColor3 = T.Accent})
			local function show() val.Text = string.format(r[2] == "FOV" and "%d" or "%.1f", s[r[2]]) end
			local function step(d) s[r[2]] = math.clamp(math.floor((s[r[2]] + d) / r[3] + 0.5) * r[3], r[4], r[5]); r[6](s[r[2]]); show() end
			Button(f, "-", UDim2.fromOffset(36, 32), UDim2.new(1, -234, 0.5, -16), function() step(-r[3]) end)
			Button(f, "+", UDim2.fromOffset(36, 32), UDim2.new(1, -52, 0.5, -16), function() step(r[3]) end)
			show()
			y += 64
		end
		Label(content, "Controls:  WASD move   SHIFT sprint   C slide / crouch   LMB fire   RMB aim   R reload   1 / 2 / wheel switch   Q / E lean" .. (Config.Lean.Toggle and " on / off" or "") .. "   TAB scoreboard",
			UDim2.new(1, 0, 0, 40), UDim2.fromOffset(0, y + 10), 13, {TextColor3 = T.Dim, TextWrapped = true})
	end

	-- Abilities and spins (fix-list item 24). Every outcome's odds are listed before you spin (Roblox rule).
	local function pct(x) return (x == math.floor(x)) and string.format("%d%%", x) or string.format("%.1f%%", x) end
	local function abilityOdds(odds, id)
		local r, n = Config.Abilities[id].Rarity, 0
		for _, other in Config.AbilityOrder do if Config.Abilities[other].Rarity == r then n += 1 end end
		return odds[r] / n
	end
	local function renderAbilities()
		local p = ctx.Profile
		if not p then return end
		local owned, S = p.Abilities or {}, Config.Spins
		-- left: your abilities
		local left = New("Frame", {Parent = content, BackgroundTransparency = 1, Size = UDim2.new(0.5, -8, 1, 0)})
		Label(left, "YOUR ABILITIES   (use with " .. Config.AbilityKey.Name .. " in matches; off in rated matches)", UDim2.new(1, 0, 0, 20), nil, 13, {TextColor3 = T.Accent})
		for i, id in Config.AbilityOrder do
			local a = Config.Abilities[id]
			local has, on = owned[id] == true, p.Ability == id
			local f = New("Frame", {Parent = left, Size = UDim2.new(1, 0, 0, 72), Position = UDim2.fromOffset(0, 26 + (i - 1) * 78), BackgroundColor3 = T.Panel}); Corner(f, 8)
			Stroke(f, has and Config.RarityColors[a.Rarity] or T.Panel2, 1)
			Label(f, a.Name, UDim2.new(1, -140, 0, 22), UDim2.fromOffset(12, 6), 16, {TextColor3 = has and T.Text or T.Dim})
			Label(f, a.Rarity:upper(), UDim2.new(1, -140, 0, 14), UDim2.fromOffset(12, 28), 11, {TextColor3 = Config.RarityColors[a.Rarity]})
			Label(f, a.Desc, UDim2.new(1, -140, 0, 24), UDim2.fromOffset(12, 44), 12, {TextColor3 = T.Dim, TextWrapped = true})
			local b = Button(f, on and "EQUIPPED" or (has and "EQUIP" or "LOCKED"), UDim2.fromOffset(110, 34), UDim2.new(1, -122, 0.5, -17), function()
				if on then act("EquipAbility", "") elseif has then act("EquipAbility", id) end
			end, on and T.Good or (has and T.Accent or T.Panel2))
			b.TextColor3 = (on or has) and Color3.new(0, 0, 0) or T.Dim
		end
		-- right: spins and odds
		local right = New("Frame", {Parent = content, BackgroundTransparency = 1, Size = UDim2.new(0.5, -8, 1, 0), Position = UDim2.new(0.5, 8, 0, 0)})
		local wait = (p.LastFreeSpin or 0) + S.FreeCooldown - workspace:GetServerTimeNow()
		local fb = Button(right, wait > 0 and string.format("FREE SPIN IN %dh %02dm", wait // 3600, wait % 3600 // 60) or "FREE SPIN",
			UDim2.new(0.5, -4, 0, 48), nil, function() if wait <= 0 then act("FreeSpin") end end, wait > 0 and T.Panel2 or T.Good)
		fb.TextColor3 = wait > 0 and T.Dim or Color3.new(0, 0, 0); fb.TextSize = 15
		if p.LuckyBlocked then
			Label(right, "Lucky spin is not available in your region", UDim2.new(0.5, -4, 0, 48), UDim2.new(0.5, 4, 0, 0), 12,
				{TextColor3 = T.Dim, TextWrapped = true, TextXAlignment = CENTER})
		else
			local lb = Button(right, "LUCKY SPIN  R$ " .. S.LuckyRobux, UDim2.new(0.5, -4, 0, 48), UDim2.new(0.5, 4, 0, 0), function() act("LuckySpin") end, T.Accent)
			lb.TextColor3 = Color3.new(0, 0, 0); lb.TextSize = 15
		end
		Label(right, "ODDS OF EVERY PRIZE", UDim2.new(1, 0, 0, 20), UDim2.fromOffset(0, 62), 14, {TextColor3 = T.Accent})
		local cols = {{"Ability", 0, 0.38}, {"Rarity", 0.38, 0.22}, {"Free spin", 0.6, 0.2}, {"Lucky spin", 0.8, 0.2}}
		local function row(y, vals, col, bg)
			local f = New("Frame", {Parent = right, Size = UDim2.new(1, 0, 0, 26), Position = UDim2.fromOffset(0, y), BackgroundColor3 = T.Panel, BackgroundTransparency = bg and 0 or 1}); Corner(f, 4)
			for i, c in cols do
				Label(f, vals[i], UDim2.new(c[3], -8, 1, 0), UDim2.new(c[2], 8, 0, 0), 13, {TextColor3 = (i == 2 and col) or (i == 1 and T.Text) or T.Dim})
			end
		end
		row(86, {"PRIZE", "RARITY", "FREE", p.LuckyBlocked and "" or "LUCKY"}, T.Dim, false)
		local y = 112
		local tf, tl = 0, 0
		for _, id in Config.AbilityOrder do
			local a = Config.Abilities[id]
			local of, ol = abilityOdds(S.FreeOdds, id), abilityOdds(S.LuckyOdds, id)
			tf += of; tl += ol
			row(y, {a.Name .. (owned[id] and "  *" or ""), a.Rarity, pct(of), p.LuckyBlocked and "" or pct(ol)}, Config.RarityColors[a.Rarity], true)
			y += 30
		end
		row(y, {"Total", "", pct(tf), p.LuckyBlocked and "" or pct(tl)}, T.Dim, false)
		local dup = {}
		for _, r in S.RarityOrder do table.insert(dup, r .. " " .. S.DuplicateCoins[r]) end
		Label(right, "* you own it already: winning it again gives coins instead (" .. table.concat(dup, ", ") .. ").",
			UDim2.new(1, 0, 0, 34), UDim2.fromOffset(0, y + 32), 12, {TextColor3 = T.Dim, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top})
	end

	-- spin result: names flick past, then the prize
	local spinBox = New("Frame", {Parent = gui, Size = UDim2.fromOffset(360, 150), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), BackgroundColor3 = T.Bg, Visible = false, ZIndex = 40})
	Corner(spinBox, 12); Stroke(spinBox, T.Accent, 2)
	local spinName = Label(spinBox, "", UDim2.new(1, 0, 0, 44), UDim2.fromOffset(0, 30), 30, {TextXAlignment = CENTER, ZIndex = 41})
	local spinSub = Label(spinBox, "", UDim2.new(1, -20, 0, 40), UDim2.fromOffset(10, 82), 15, {TextXAlignment = CENTER, ZIndex = 41, TextColor3 = T.Dim, TextWrapped = true})
	local spinToken = 0
	Remotes.SpinResult.OnClientEvent:Connect(function(out)
		if type(out) ~= "table" or not Config.Abilities[out.Ability] then return end
		spinToken += 1
		local tok = spinToken
		spinBox.Visible = true; spinSub.Text = ""
		task.spawn(function()
			for i = 1, 18 do
				local id = Config.AbilityOrder[(i % #Config.AbilityOrder) + 1]
				spinName.Text = Config.Abilities[id].Name; spinName.TextColor3 = Config.RarityColors[Config.Abilities[id].Rarity]
				ctx.Audio.Play("Click")
				task.wait(0.04 + i * 0.006)
				if tok ~= spinToken then return end
			end
			local a = Config.Abilities[out.Ability]
			spinName.Text = a.Name; spinName.TextColor3 = Config.RarityColors[a.Rarity]
			spinSub.Text = out.Duplicate and (a.Rarity:upper() .. "  -  already owned: +" .. out.Coins .. " coins") or (a.Rarity:upper() .. "  -  NEW ABILITY!")
			ctx.Audio.Play("Purchase")
			task.wait(3)
			if tok == spinToken then spinBox.Visible = false end
		end)
	end)

	local tabs = {Loadout = renderLoadout, Abilities = renderAbilities, Shop = renderShop, Passes = renderPasses, Settings = renderSettings}
	local order = {"Loadout", "Abilities", "Shop", "Passes", "Settings"}
	local tabButtons = {}
	render = function()
		if not menu.Visible then return end
		if previewConn then previewConn:Disconnect(); previewConn = nil end
		clear(content)
		for n, b in tabButtons do
			b.BackgroundColor3 = n == currentTab and T.Accent or T.Panel2
			b.TextColor3 = n == currentTab and Color3.new(0, 0, 0) or T.Text
		end
		tabs[currentTab]()
	end
	for _, n in order do
		tabButtons[n] = Button(tabBar, n:upper(), UDim2.fromOffset(130, 36), nil, function() currentTab = n; render() end)
	end
	function self.Open(tab)
		menu.Parent = lobby.Visible and lobby or gui -- the death screen opens it during a match (item 33)
		currentTab = tab or currentTab; menu.Visible = true; render()
	end
	function self.MenuOpen() return menu.Visible end
	function self.Close()
		menu.Visible = false
		menu.Parent = lobby
		if previewConn then previewConn:Disconnect(); previewConn = nil end
	end
	Button(menu, "X", UDim2.fromOffset(34, 34), UDim2.new(1, -46, 0, 10), self.Close, T.Bad)
	for _, n in order do
		Button(nav, n:upper(), UDim2.fromOffset(120, 44), nil, function() if menu.Visible and currentTab == n then self.Close() else self.Open(n) end end, T.Panel).TextSize = 15
	end
	-- AFK button (item 21): sit out matches until you press a key (ClientModules/Afk)
	Button(nav, "AFK", UDim2.fromOffset(90, 44), nil, function() self.Close(); if ctx.GoAfk then ctx.GoAfk() end end, T.Panel).TextSize = 15
	UIS.InputBegan:Connect(function(i, gp)
		if gp or not lobby.Visible then return end
		if i.KeyCode == Enum.KeyCode.M then if menu.Visible then self.Close() else self.Open() end end
	end)

	ctx.Events.Profile.Event:Connect(function() updateCard(); render() end)

	----------------------------------------------------------------------------------
	-- Map vote
	local VOTE_W = 1000 -- maps on the left, modes on the right (item 22: every mode visible)
	local voteFrame = New("Frame", {Parent = lobby, Size = UDim2.fromOffset(VOTE_W, 496), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 88), BackgroundColor3 = T.Bg, BackgroundTransparency = 0.05, Visible = false, ZIndex = 20})
	Corner(voteFrame, 12); Stroke(voteFrame, T.Accent, 2)
	local voteScale = New("UIScale", {Parent = voteFrame}) -- shrinks the whole vote panel on short or narrow screens
	Label(voteFrame, "VOTE  -  pick a map and a game mode!", UDim2.new(1, -60, 0, 34), UDim2.fromOffset(18, 8), 22, {TextColor3 = T.Accent})
	local voteCards, myVote, builtFor, voteHidden = {}, nil, nil, false
	-- mode vote row under the map cards (fix-list item 22)
	local modeBtns, myModeVote = {}, nil
	local lockedModes = {}
	local modeById = {}
	for _, m in Config.Modes do modeById[m.Id] = m end
	local mapsH = 484 -- height of the map card area, set by buildVote
	local MODE_X, TILE_W, TILE_H = 636, 171, 94
	Label(voteFrame, "GAME MODE", UDim2.fromOffset(340, 22), UDim2.fromOffset(MODE_X, 50), 16, {TextColor3 = T.Accent})
	-- every mode always gets a tile; ones that can't be played this round are greyed with the reason
	for i, m in Config.Modes do
		local col, row = (i - 1) % 2, math.floor((i - 1) / 2)
		local id = m.Id
		local b = Button(voteFrame, "", UDim2.fromOffset(TILE_W, TILE_H), UDim2.fromOffset(MODE_X + col * (TILE_W + 8), 76 + row * (TILE_H + 8)), function()
			if lockedModes[id] then return end
			myModeVote = id; Remotes.Vote:FireServer(id); ctx.Audio.Play("Click")
		end, T.Panel2)
		b:SetAttribute("ModeId", id)
		Label(b, m.Name, UDim2.new(1, -16, 0, 20), UDim2.fromOffset(8, 5), 15).Name = "Title"
		Label(b, m.Vote or m.Desc, UDim2.new(1, -16, 0, 46), UDim2.fromOffset(8, 26), 12,
			{TextColor3 = T.Dim, TextWrapped = true, TextTruncate = Enum.TextTruncate.AtEnd, TextYAlignment = Enum.TextYAlignment.Top}).Name = "Line"
		Label(b, "0 votes", UDim2.new(1, -16, 0, 18), UDim2.new(0, 8, 1, -21), 13, {TextColor3 = T.Accent}).Name = "Count"
		table.insert(modeBtns, b)
	end
	local function fitVote()
		local rowsH = 76 + math.ceil(#Config.Modes / 2) * (TILE_H + 8)
		local h = math.max(mapsH, rowsH) + 6
		voteFrame.Size = UDim2.fromOffset(VOTE_W, h)
		local vp = workspace.CurrentCamera.ViewportSize
		voteScale.Scale = math.min(1, (vp.Y - 88 - 76) / h, (vp.X - 20) / VOTE_W) -- room for the top bar and the bottom buttons
	end

	-- close after voting (fix-list item 7); the button below the top bar brings it back while the vote runs
	local voteClose = Button(voteFrame, "X", UDim2.fromOffset(34, 34), UDim2.new(1, -46, 0, 10), function() voteHidden = true; ctx.Audio.Play("Click") end, T.Bad)
	local voteOpen = Button(lobby, "SHOW MAP VOTE", UDim2.fromOffset(180, 36), UDim2.new(0.5, -90, 0, 88), function() voteHidden = false; ctx.Audio.Play("Click") end, T.Accent)
	voteOpen.TextColor3 = T.Bg; voteOpen.Visible = false
	local function fillPreview(c)
		local folder = RS:FindFirstChild("MapPreviews")
		local src = folder and folder:FindFirstChild(c:GetAttribute("MapId"))
		if not src or c.View:FindFirstChild("Map") then return end
		local m = src:Clone(); m.Name = "Map"; m.Parent = c.View
		local cf, size = m:GetBoundingBox()
		c:SetAttribute("Centre", cf.Position)
		c:SetAttribute("Reach", math.max(size.X, size.Z) * 0.5)
	end
	local function buildVote(optsJson)
		for _, c in voteCards do c:Destroy() end
		voteCards = {}
		builtFor = optsJson
		myVote = nil
		myModeVote = nil
		voteHidden = false
		local ok, opts = pcall(HttpService.JSONDecode, HttpService, optsJson)
		if not ok then return end
		-- up to 3 cards per row on the left; with more than 3 maps the cards get shorter so two rows fit (Config.VoteMapCount)
		local rows = math.max(1, math.ceil(#opts / 3))
		local cardH, viewH = 290, 150
		if rows > 1 then cardH, viewH = 206, 104 end
		mapsH = 52 + rows * (cardH + 10)
		for i, id in opts do
			local m = mapById[id]
			local col, row = (i - 1) % 3, math.floor((i - 1) / 3)
			local c = Button(voteFrame, "", UDim2.fromOffset(196, cardH), UDim2.fromOffset(14 + col * 204, 52 + row * (cardH + 10)), function() myVote = id; Remotes.Vote:FireServer(id); ctx.Audio.Play("Click") end, T.Panel2)
			c:SetAttribute("MapId", id)
			Label(c, m.Name, UDim2.new(1, -16, 0, 28), UDim2.fromOffset(10, 6), 18)
			-- live mini view of the map (the server builds a light copy in ReplicatedStorage.MapPreviews)
			local vp = New("ViewportFrame", {Parent = c, Name = "View", Size = UDim2.new(1, -16, 0, viewH), Position = UDim2.fromOffset(8, 36),
				BackgroundColor3 = C3(120, 170, 230), Ambient = C3(170, 170, 180), LightColor = C3(255, 250, 240), LightDirection = Vector3.new(-1, -2, -0.5)})
			Corner(vp, 6)
			local cam = Instance.new("Camera"); cam.FieldOfView = 45; cam.Parent = vp
			vp.CurrentCamera = cam
			fillPreview(c)
			Label(c, m.Desc, UDim2.new(1, -20, 0, cardH - viewH - 74), UDim2.fromOffset(10, viewH + 42), 12, {TextColor3 = T.Dim, TextWrapped = true, TextTruncate = Enum.TextTruncate.AtEnd, TextYAlignment = Enum.TextYAlignment.Top})
			Label(c, "0 votes", UDim2.new(1, -16, 0, 24), UDim2.new(0, 10, 1, -30), 14, {TextColor3 = T.Accent}).Name = "Count"
			table.insert(voteCards, c)
		end
	end
	RunService.RenderStepped:Connect(function()
		if not voteFrame.Visible then return end
		local a = os.clock() * Config.VotePreviewSpin
		for i, c in voteCards do
			local centre, reach = c:GetAttribute("Centre"), c:GetAttribute("Reach")
			if centre then
				local ang = a + i * 2
				c.View.Camera.CFrame = CFrame.lookAt(centre + Vector3.new(math.cos(ang) * reach * 1.25, reach * 0.95, math.sin(ang) * reach * 1.25), centre)
			end
		end
	end)

	-- Results
	local results = New("Frame", {Parent = gui, Size = UDim2.fromOffset(520, 380), Position = UDim2.new(0.5, -260, 0.5, -190), BackgroundColor3 = T.Bg, BackgroundTransparency = 0.05, Visible = false})
	Corner(results, 12); Stroke(results, T.Accent, 2)
	local resTitle = Label(results, "MATCH OVER", UDim2.new(1, 0, 0, 44), UDim2.fromOffset(0, 8), 28, {TextXAlignment = CENTER, TextColor3 = T.Accent})
	local resList = New("Frame", {Parent = results, Size = UDim2.new(1, -32, 1, -70), Position = UDim2.fromOffset(16, 58), BackgroundTransparency = 1})
	New("UIListLayout", {Parent = resList, Padding = UDim.new(0, 4)})

	-- End-of-match awards (fix-list item 31): a column of cards to the right of the results, sliding in one at a
	-- time (Config.Awards). Your own awards get a gold edge, a "YOU" tag and a chime.
	local AW, AH, AGAP = 320, 54, 6
	local awardCol = New("Frame", {Parent = results, BackgroundTransparency = 1, Size = UDim2.new(0, AW, 1, 0), Position = UDim2.new(1, 14, 0, 0)})
	local awardToken = 0
	local function showAwards(list)
		awardToken += 1
		local tok = awardToken
		clear(awardCol)
		local any = #list > 0
		-- with awards the two panels sit side by side, centred together; without, the results stay centred
		local w = 520 + (any and AW + 14 or 0)
		results.Position = UDim2.new(0.5, -w / 2, 0.5, -190)
		if not any then return end
		Label(awardCol, "AWARDS", UDim2.new(1, 0, 0, 36), UDim2.fromOffset(0, 4), 24, {TextXAlignment = CENTER, TextColor3 = T.Accent, Font = Enum.Font.GothamBlack})
		local delay = Config.Awards and Config.Awards.CardDelay or 0.5
		for i, a in list do
			local mine, names = false, {}
			for _, wn in a.Winners or {} do
				table.insert(names, wn.Name)
				if wn.UserId == player.UserId then mine = true end
			end
			local col = typeof(a.Color) == "Color3" and a.Color or T.Accent
			-- the aCard is a fixed slot; its inner panel slides in from the right and fades in
			local slot = New("Frame", {Parent = awardCol, BackgroundTransparency = 1, Size = UDim2.fromOffset(AW, AH), Position = UDim2.fromOffset(0, 44 + (i - 1) * (AH + AGAP)), ClipsDescendants = false})
			local aCard = New("CanvasGroup", {Parent = slot, Size = UDim2.fromScale(1, 1), Position = UDim2.fromOffset(60, 0), GroupTransparency = 1,
				BackgroundColor3 = mine and C3(48, 40, 18) or T.Panel})
			Corner(aCard, 10); Stroke(aCard, mine and C3(255, 210, 60) or col, mine and 2 or 1)
			local badge = New("Frame", {Parent = aCard, Size = UDim2.fromOffset(40, 40), Position = UDim2.fromOffset(8, 7), BackgroundColor3 = col})
			Corner(badge, 20); Stroke(badge, C3(255, 255, 255), 2)
			Label(badge, tostring(a.Symbol or "*"), UDim2.fromScale(1, 1), nil, 22, {TextXAlignment = CENTER, Font = Enum.Font.GothamBlack, TextStrokeTransparency = 0.4})
			Label(aCard, tostring(a.Name), UDim2.new(1, -110, 0, 24), UDim2.fromOffset(58, 4), 18, {TextColor3 = col, Font = Enum.Font.GothamBlack})
			Label(aCard, table.concat(names, " & ") .. "  -  " .. tostring(a.Text), UDim2.new(1, -66, 0, 20), UDim2.fromOffset(58, 28), 14,
				{TextColor3 = T.Text, Font = Enum.Font.Gotham, TextTruncate = Enum.TextTruncate.AtEnd})
			if mine then
				Label(aCard, "YOU", UDim2.fromOffset(44, 22), UDim2.new(1, -52, 0, 5), 14, {TextXAlignment = CENTER, BackgroundTransparency = 0,
					BackgroundColor3 = C3(255, 210, 60), TextColor3 = T.Bg, Font = Enum.Font.GothamBlack})
			end
			task.delay(0.4 + (i - 1) * delay, function()
				if awardToken ~= tok or not aCard.Parent then return end
				TweenService:Create(aCard, TweenInfo.new(0.35 * Config.UIAnimSpeed, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
					{Position = UDim2.new(), GroupTransparency = 0}):Play()
				if mine then ctx.Audio.Play("Award") end
			end)
		end
	end

	Remotes.Results.OnClientEvent:Connect(function(rows, title, awards)
		clear(resList)
		New("UIListLayout", {Parent = resList, Padding = UDim.new(0, 4)})
		resTitle.Text = title or (rows[1] and ("WINNER: " .. rows[1].Name)) or "MATCH OVER"
		for i, r in rows do
			if i > 8 then break end
			local f = New("Frame", {Parent = resList, Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = r.Name == player.Name and T.Panel2 or T.Panel}); Corner(f, 6)
			Label(f, i .. ".  " .. r.Name, UDim2.new(0.45, 0, 1, 0), UDim2.fromOffset(10, 0), 15, r.Team and Config.TeamColors[r.Team] and {TextColor3 = Config.TeamColors[r.Team]} or nil)
			if r.RatingDelta then -- ranked rating change (item 23)
				Label(f, (r.RatingDelta >= 0 and "+" or "") .. r.RatingDelta .. " rating", UDim2.new(0.15, 0, 1, 0), UDim2.new(0.45, 0, 0, 0), 13, {TextColor3 = r.RatingDelta >= 0 and T.Good or T.Bad})
			end
			Label(f, r.Kills .. " kills", UDim2.new(0.2, 0, 1, 0), UDim2.new(0.6, 0, 0, 0), 14, {TextColor3 = T.Good})
			Label(f, r.Deaths .. " deaths", UDim2.new(0.2, 0, 1, 0), UDim2.new(0.8, 0, 0, 0), 14, {TextColor3 = T.Bad})
		end
		showAwards(type(awards) == "table" and awards or {})
	end)

	----------------------------------------------------------------------------------
	-- Mode switching + per-frame updates
	function self.ApplyCamera()
		if player:GetAttribute("InMatch") == true then
			player.CameraMinZoomDistance = 0.5; player.CameraMaxZoomDistance = 128
			player.CameraMode = Enum.CameraMode.LockFirstPerson
			UIS.MouseIconEnabled = false
		else
			player.CameraMinZoomDistance = 0.5; player.CameraMaxZoomDistance = 40
			player.CameraMode = Enum.CameraMode.Classic
			UIS.MouseBehavior = Enum.MouseBehavior.Default
			UIS.MouseIconEnabled = true
		end
	end
	local function applyMode()
		local inMatch = player:GetAttribute("InMatch") == true
		hud.Visible = inMatch
		lobby.Visible = not inMatch
		if inMatch then
			self.Close()
		else
			scope.Visible = false
			UIS.MouseDeltaSensitivity = 1
			lastKiller = nil
		end
		self.ApplyCamera()
	end
	player:GetAttributeChangedSignal("InMatch"):Connect(applyMode)
	Remotes.Notify.OnClientEvent:Connect(function(msg, good) -- server messages (Golden Shot pickups and drops)
		if type(msg) == "string" then self.Toast(msg, good) end
	end)
	applyMode()

	----------------------------------------------------------------------------------
	-- Death screen (fix-list item 33): respawn, spectate, loadout and shop while you wait. The buttons only ask;
	-- the server decides (Remotes.DeathAction) and tells us the timers through the RespawnAt, AutoRespawnAt and
	-- DeadMode attributes ("Respawn", "Out" = Last Stand out of lives, "Down" = Zombie Horde until the next wave).
	local DC = Config.Death
	local deadSince, myBody, spectating, specTarget = nil, nil, false, nil
	local deathStatus = Label(death, "", UDim2.new(1, 0, 0, 28), UDim2.new(0, 0, 0.2, 52), 20, {TextXAlignment = CENTER, TextColor3 = T.Text, TextStrokeTransparency = 0.5})
	local deathBar = New("Frame", {Parent = death, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 52), Position = UDim2.new(0, 0, 1, -140)})
	New("UIListLayout", {Parent = deathBar, FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 10)})
	local function deathButton(text, cb, col)
		local b = Button(deathBar, text, UDim2.fromOffset(160, 50), nil, cb, col or T.Panel)
		b.TextSize = 17
		return b
	end
	local function candidates() -- living players in the match; your own team first in team modes
		local list, myTeam = {}, player:GetAttribute("Team")
		for _, pl in Players:GetPlayers() do
			local h = pl ~= player and pl:GetAttribute("InMatch") and pl.Character and pl.Character:FindFirstChildOfClass("Humanoid")
			if h and h.Health > 0 and pl.Character:FindFirstChild("HumanoidRootPart") then table.insert(list, pl) end
		end
		table.sort(list, function(a, b)
			local ta, tb = myTeam ~= nil and a:GetAttribute("Team") == myTeam, myTeam ~= nil and b:GetAttribute("Team") == myTeam
			if ta ~= tb then return ta end
			return a.Name < b.Name
		end)
		return list
	end
	local function cycle(step)
		local list = candidates()
		if #list == 0 then specTarget = nil return end
		local i = table.find(list, specTarget)
		if i then i = (i - 1 + step) % #list + 1 else i = 1 end
		specTarget = list[i]
	end
	local function startSpectate()
		spectating = true
		local killer = lastKiller and Players:FindFirstChild(lastKiller)
		specTarget = nil
		if killer and table.find(candidates(), killer) then specTarget = killer else cycle(1) end
	end
	local respawnBtn = deathButton("RESPAWN", function() Remotes.DeathAction:FireServer("Respawn") end, T.Good)
	local specBtn = deathButton("SPECTATE", function()
		if spectating then spectating = false else startSpectate() end
	end)
	deathButton("LOADOUT", function() self.Open("Loadout") end)
	deathButton("SHOP", function() self.Open("Shop") end)
	local lobbyBtn = deathButton("BACK TO LOBBY", function() Remotes.DeathAction:FireServer("Lobby") end)
	-- who you're watching, with arrows (A / D or the arrow keys too)
	local specBar = New("Frame", {Parent = death, Size = UDim2.fromOffset(420, 46), Position = UDim2.new(0.5, -210, 1, -200), BackgroundColor3 = T.Bg, BackgroundTransparency = 0.2, Visible = false})
	Corner(specBar, 8); Stroke(specBar, T.Accent, 1)
	Button(specBar, "<", UDim2.fromOffset(46, 38), UDim2.fromOffset(4, 4), function() cycle(-1) end)
	Button(specBar, ">", UDim2.fromOffset(46, 38), UDim2.new(1, -50, 0, 4), function() cycle(1) end)
	local specName = Label(specBar, "", UDim2.new(1, -110, 1, 0), UDim2.fromOffset(55, 0), 18, {TextXAlignment = CENTER})

	local function enterDeath()
		deadSince, myBody = os.clock(), player.Character
		spectating, specTarget = false, nil
		-- free the mouse so the buttons can be clicked
		player.CameraMode = Enum.CameraMode.Classic
		UIS.MouseBehavior = Enum.MouseBehavior.Default
		UIS.MouseIconEnabled = true
	end
	local function leaveDeath()
		deadSince, myBody, spectating, specTarget = nil, nil, false, nil
		local cam = workspace.CurrentCamera
		cam.CameraType = Enum.CameraType.Custom
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if hum then cam.CameraSubject = hum end
		specBar.Visible = false
		self.Close()
		self.ApplyCamera()
	end
	local camParams = RaycastParams.new()
	camParams.FilterType = Enum.RaycastFilterType.Exclude
	local function deathCamera(dt)
		local cam = workspace.CurrentCamera
		cam.CameraType = Enum.CameraType.Scriptable
		local tChar = spectating and specTarget and specTarget.Character
		local tr = tChar and tChar:FindFirstChild("HumanoidRootPart")
		local k = math.min(1, dt * 8)
		if tr then
			-- over the shoulder of the player you're watching, pulled in if a wall is in the way
			local eye = tr.Position + Vector3.new(0, 2, 0)
			local want = (tr.CFrame * CFrame.new(1.8, 2.6, 8)).Position
			camParams.FilterDescendantsInstances = {tChar, workspace:FindFirstChild("Corpses")}
			local hit = workspace:Raycast(eye, want - eye, camParams)
			if hit then want = hit.Position + (eye - want).Unit * 0.6 end
			cam.CFrame = cam.CFrame:Lerp(CFrame.lookAt(want, tr.Position + tr.CFrame.LookVector * 14 + Vector3.new(0, 1.5, 0)), k)
			return
		end
		-- your own body, from above, slowly circling
		local body = myBody and (myBody:FindFirstChild("UpperTorso") or myBody:FindFirstChild("Head"))
		if body and body.Parent then
			-- first person hid your own body from you; show it again
			for _, d in myBody:GetDescendants() do
				if d:IsA("BasePart") or d:IsA("Decal") then d.LocalTransparencyModifier = 0 end
			end
			local p = body.Position
			local a = (os.clock() - deadSince) * 0.3
			local want = p + Vector3.new(math.cos(a) * 9, 7, math.sin(a) * 9)
			camParams.FilterDescendantsInstances = {myBody}
			local hit = workspace:Raycast(p, want - p, camParams)
			if hit then want = hit.Position + (p - want).Unit * 0.6 end
			cam.CFrame = cam.CFrame:Lerp(CFrame.lookAt(want, p), k)
		end
	end
	local function updateDeath(dt)
		local mode = player:GetAttribute("DeadMode")
		local now = workspace:GetServerTimeNow()
		local readyIn = (player:GetAttribute("RespawnAt") or 0) - now
		local autoIn = (player:GetAttribute("AutoRespawnAt") or 0) - now
		respawnBtn.Visible = mode == "Respawn"
		lobbyBtn.Visible = mode ~= "Respawn"
		specBtn.Visible = DC.SpectateEnabled
		specBtn.Text = spectating and "STOP WATCHING" or "SPECTATE"
		if mode == "Respawn" then
			local ready = readyIn <= 0
			respawnBtn.Text = ready and "RESPAWN" or ("RESPAWN (" .. math.ceil(readyIn) .. ")")
			respawnBtn.BackgroundColor3 = ready and T.Good or T.Panel2
			deathStatus.Text = "Back in " .. math.max(0, math.ceil(autoIn)) .. (ready and "  -  click RESPAWN or press SPACE to go now" or "")
		elseif mode == "Down" then
			deathStatus.Text = "You're down - you'll be back when the next wave starts"
		else
			deathStatus.Text = "Out of lives - watch the rest of the round"
		end
		-- players who are out start watching on their own after the death cam
		if DC.SpectateEnabled and mode ~= "Respawn" and not spectating and not specTarget and os.clock() - deadSince > DC.DeathCamTime then startSpectate() end
		if spectating then
			local tChar = specTarget and specTarget.Character
			local th = tChar and tChar:FindFirstChildOfClass("Humanoid")
			if not (th and th.Health > 0) then cycle(1) end
			specName.Text = specTarget and ("WATCHING  " .. specTarget.Name) or "No one to watch"
			specName.TextColor3 = specTarget and specTarget:GetAttribute("Team") and Config.TeamColors[specTarget:GetAttribute("Team")] or T.Text
		end
		specBar.Visible = spectating
		deathCamera(dt)
	end
	UIS.InputBegan:Connect(function(i, gp)
		if gp or not deadSince then return end
		if i.KeyCode == Enum.KeyCode.Space then Remotes.DeathAction:FireServer("Respawn")
		elseif spectating and (i.KeyCode == Enum.KeyCode.A or i.KeyCode == Enum.KeyCode.Left) then cycle(-1)
		elseif spectating and (i.KeyCode == Enum.KeyCode.D or i.KeyCode == Enum.KeyCode.Right) then cycle(1) end
	end)

	local accum, lastState = 0, nil
	RunService.RenderStepped:Connect(function(dt)
		if hud.Visible then
			local cam = workspace.CurrentCamera
			local px = St.CrossSpread * (cam.ViewportSize.Y / cam.FieldOfView)
			local gap = math.clamp(px, 4, 90)
			for _, l in lines do l.f.Position = UDim2.fromOffset(l.d[1] * (gap + 5), l.d[2] * (gap + 5)) end
			cross.Visible = St.ADS < 0.6
			centreDot.Visible = St.ADS < 0.6 -- aim with the sights, not the dot
			reloadText.Visible = St.Reloading
			local char = player.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			local dead = not hum or hum.Health <= 0
			if dead and not death.Visible then -- fade the dark overlay in instead of snapping (item 8)
				death.BackgroundTransparency = 1
				TweenService:Create(death, TweenInfo.new(0.4 * Config.UIAnimSpeed), {BackgroundTransparency = 1 - Config.Death.OverlayDarkness}):Play()
			end
			death.Visible = dead
			if dead then deathText.Text = lastKiller and ("ELIMINATED BY " .. lastKiller) or "ELIMINATED" end
			-- the death screen proper (item 33) runs while the server says you're on it
			if dead and player:GetAttribute("DeadMode") then
				if not deadSince then enterDeath() end
				updateDeath(dt)
				cross.Visible = false; centreDot.Visible = false
			elseif deadSince then
				leaveDeath()
			end
		elseif deadSince then
			leaveDeath()
		end

		accum += dt
		if accum < 0.1 then return end
		accum = 0
		local s = RS:GetAttribute("State") or "Waiting"
		if s ~= lastState then
			if s == "Voting" then self.Toast("Vote started! Pick a map and a mode.", true); ctx.Audio.Play("Click"); voteHidden = false end
			lastState = s
		end
		local remain = math.max(0, (RS:GetAttribute("EndTime") or 0) - workspace:GetServerTimeNow())
		local mapName = RS:GetAttribute("MapName") or ""
		local main, sub = "", ""
		topSub.TextColor3 = T.Dim
		if s == "Waiting" then main, sub = "WAITING FOR PLAYERS", "Need " .. Config.MinPlayers .. " player(s) to start"
		elseif s == "Intermission" then main, sub = "NEXT MATCH IN " .. fmtTime(remain), "Customize your loadout while you wait"
		elseif s == "Voting" then main, sub = "MAP VOTE  " .. math.ceil(remain), "Click a map and a mode to vote"
		elseif s == "Loading" then main = "LOADING MAP..."
		elseif s == "Starting" then main, sub = "GET READY", mapName .. "  -  " .. (RS:GetAttribute("ModeName") or "")
		elseif s == "Match" then
			local ls = player:FindFirstChild("leaderstats")
			main = fmtTime(remain)
			local limit = RS:GetAttribute("ScoreLimit") or Config.ScoreLimit
			local modeName = RS:GetAttribute("ModeName") or ""
			local myTeam = player:GetAttribute("Team")
			if myTeam then -- team mode: show both team scores
				local ok, sc = pcall(HttpService.JSONDecode, HttpService, RS:GetAttribute("TeamScores") or "{}")
				if not ok then sc = {} end
				local parts = {}
				for _, name in Config.TeamNames do table.insert(parts, string.upper(name) .. " " .. (sc[name] or 0)) end
				sub = modeName .. "  -  " .. table.concat(parts, " : ") .. "  -  FIRST TO " .. limit .. "  -  YOU ARE " .. string.upper(myTeam)
				local ps = RS:GetAttribute("PointState") -- Capture Point: who holds the circle
				if ps then sub ..= "  -  POINT: " .. string.upper(ps) end
				local okF, fs = pcall(HttpService.JSONDecode, HttpService, RS:GetAttribute("FlagState") or "null") -- Capture the Flag
				if okF and type(fs) == "table" then -- short form so it fits the bar: "RED 0 : BLUE 1 - TO 3 - YOU: RED - RED FLAG: PLAYER1 ..."
					sub = table.concat(parts, " : ") .. "  -  TO " .. limit .. "  -  YOU: " .. string.upper(myTeam)
					for _, name in Config.TeamNames do
						local st = (fs[name] or "?"):gsub("^taken by ", "")
						sub ..= "  -  " .. string.upper(name) .. " FLAG: " .. string.upper(st)
					end
				end
			elseif RS:GetAttribute("HordeWaves") then -- Zombie Horde: wave and zombies left
				local w, of, left = RS:GetAttribute("HordeWave") or 0, RS:GetAttribute("HordeWaves"), RS:GetAttribute("HordeLeft") or 0
				sub = modeName .. "  -  " .. (w == 0 and "GET READY" or ("WAVE " .. w .. " / " .. of .. "  -  ZOMBIES LEFT: " .. left))
					.. (player:GetAttribute("Down") and "  -  YOU'RE DOWN, BACK NEXT WAVE" or ("  -  KILLS: " .. (ls and ls.Kills.Value or 0)))
			elseif player:GetAttribute("Lives") ~= nil then -- Last Stand: lives instead of a kill target
				local lives, left = player:GetAttribute("Lives"), RS:GetAttribute("PlayersLeft") or 0
				sub = modeName .. "  -  " .. (lives > 0 and ("LIVES: " .. lives) or "YOU'RE OUT") .. "  -  PLAYERS LEFT: " .. left
			else
				sub = mapName .. "  -  FIRST TO " .. limit .. "  -  YOU: " .. (ls and ls.Kills.Value or 0)
				local modeCfg = modeById[RS:GetAttribute("ModeId") or ""]
				local carry = modeCfg and modeCfg.Carry
				if carry then -- Golden Shot / Keep Away: who has it
					local h = RS:GetAttribute("CarryHolder")
					local who = h == player.Name and "YOU!" or h or "up for grabs"
					if carry.HoldToWin then
						sub = modeName .. "  -  YOUR HOLD: " .. math.floor(player:GetAttribute("HoldTime") or 0) .. " / " .. carry.HoldToWin .. " s  -  FLAG: " .. who
					else
						sub ..= "  -  " .. carry.Label .. ": " .. who
					end
				end
			end
			topSub.TextColor3 = myTeam and Config.TeamColors[myTeam] or T.Dim
		elseif s == "Results" then main, sub = "MATCH OVER", "Returning to lobby in " .. math.ceil(remain) end
		topMain.Text, topSub.Text = main, sub
		local modeNow = modeById[RS:GetAttribute("ModeId") or ""]
		updateKillList(s == "Match" and hud.Visible and modeNow ~= nil and modeNow.KillList == true, death.Visible)

		countdown.Visible = s == "Starting" and hud.Visible
		if countdown.Visible then countdown.Text = tostring(math.ceil(remain)) end
		results.Visible = s == "Results"

		local showVote = s == "Voting" and lobby.Visible and not voteHidden
		voteOpen.Visible = s == "Voting" and lobby.Visible and voteHidden
		voteClose.Visible = myVote ~= nil
		voteFrame.Visible = showVote
		if showVote then
			local opts = RS:GetAttribute("VoteOptions") or "[]"
			if opts ~= builtFor then buildVote(opts) end
			local ok, tally = pcall(HttpService.JSONDecode, HttpService, RS:GetAttribute("Votes") or "{}")
			if not ok then tally = {} end
			for _, c in voteCards do
				local id = c:GetAttribute("MapId")
				fillPreview(c) -- in case the preview arrived after the card was made
				local n = tally[id] or 0
				c.Count.Text = n .. (n == 1 and " vote" or " votes")
				c.BackgroundColor3 = id == myVote and C3(70, 76, 110) or T.Panel2
			end
			fitVote()
			local okO, offered = pcall(HttpService.JSONDecode, HttpService, RS:GetAttribute("ModeOptions") or "[]")
			if not okO then offered = {} end
			local ok2, mt = pcall(HttpService.JSONDecode, HttpService, RS:GetAttribute("ModeVotes") or "{}")
			if not ok2 then mt = {} end
			local playing = #Players:GetPlayers()
			for _, b in modeBtns do
				local id = b:GetAttribute("ModeId")
				local m = modeById[id]
				local open = table.find(offered, id) ~= nil
				lockedModes[id] = not open
				if open then
					local n = mt[id] or 0
					b.Count.Text = n .. (n == 1 and " vote" or " votes")
					b.Count.TextColor3 = T.Accent
				else
					local need = m.MinPlayers or 1
					b.Count.Text = playing < need and ("NEEDS " .. need .. "+ PLAYERS") or "NOT THIS ROUND"
					b.Count.TextColor3 = C3(150, 150, 160)
				end
				b.Title.TextTransparency = open and 0 or 0.5
				b.Line.TextTransparency = open and 0 or 0.45
				b.AutoButtonColor = open
				b.BackgroundColor3 = id == myModeVote and C3(70, 76, 110) or (open and T.Panel2 or C3(30, 32, 40))
			end

		end
	end)

	if ctx.Profile then updateCard() end
end

return UI
