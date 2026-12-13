-- Ranked rating (fix-list item 23). Elo rating saved in the profile's Rating field; tuning in Config.Ranked.
-- MatchService calls Start when a match begins, Join for late joiners, Finish with the final results, and
-- Main calls Leave (before saving) when someone quits mid-match.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)

local RankedService = {}
local DataService
local active = false     -- does the running match count?
local teams = false      -- team mode (rated by team average)?
local startT = 0
local joinT = {}         -- player -> os.clock() when they entered the match
local left = {}          -- players already rated as leavers this match

local function expected(a, b) return 1 / (1 + 10 ^ ((b - a) / 400)) end

local function rating(pl)
	local p = DataService.Get(pl)
	return p and p.Rating or Config.Ranked.StartRating
end

local function apply(pl, delta)
	local p = DataService.Get(pl)
	if not p then return 0 end
	delta = math.round(delta)
	print(string.format("[Ranked] %s %d -> %d (%+d)", pl.Name, p.Rating, math.max(0, p.Rating + delta), delta))
	p.Rating = math.max(0, p.Rating + delta)
	p.RankedGames += 1
	p.PeakRating = math.max(p.PeakRating, p.Rating)
	pl:SetAttribute("Rating", p.Rating)
	return delta
end

function RankedService.Init(dataService)
	DataService = dataService
	RS:SetAttribute("RankedMatch", false)
end

-- players: the non-AFK players starting the match
function RankedService.Start(modeId, players)
	local R = Config.Ranked
	local mode
	for _, m in Config.Modes do if m.Id == modeId then mode = m end end
	active = R.Enabled and R.Modes[modeId] == true and #players >= R.MinPlayers
	teams = mode ~= nil and mode.Teams == true
	startT = os.clock()
	joinT, left = {}, {}
	if active then for _, pl in players do joinT[pl] = startT end end
	RS:SetAttribute("RankedMatch", active)
	return active
end

function RankedService.IsActive() return active end

function RankedService.Join(pl)
	if active and not joinT[pl] and not pl:GetAttribute("AFK") then joinT[pl] = os.clock() end
end

-- quitting a counted match: rated as a loss against everyone still in it
function RankedService.Leave(pl)
	if not (active and joinT[pl] and Config.Ranked.LeaverIsLast) or left[pl] then return end
	left[pl] = true
	local others = {}
	for other in joinT do if other ~= pl and other.Parent and not left[other] then table.insert(others, other) end end
	if #others == 0 then return end
	local myR, delta = rating(pl), 0
	if teams then
		local mine, theirs, nm, nt = myR, 0, 1, 0
		local myTeam = pl:GetAttribute("Team")
		for _, o in others do
			if o:GetAttribute("Team") == myTeam then mine += rating(o); nm += 1 else theirs += rating(o); nt += 1 end
		end
		if nt == 0 then return end
		delta = Config.Ranked.K * (0 - expected(mine / nm, theirs / nt))
	else
		local k = Config.Ranked.K / #others
		for _, o in others do delta += k * (0 - expected(myR, rating(o))) end
	end
	apply(pl, delta)
end

-- rows: final results in order (MatchService/ModeService.Results); winners: UserId -> true.
-- Adds RatingDelta and Rating to each rated row, for the results screen.
function RankedService.Finish(rows, winners)
	if not active then return end
	active = false
	RS:SetAttribute("RankedMatch", false)
	local endT = os.clock()
	local need = (endT - startT) * Config.Ranked.MinPresence
	local rated = {}
	for _, r in rows do
		local pl = Players:GetPlayerByUserId(r.UserId)
		if pl and joinT[pl] and not left[pl] and endT - joinT[pl] >= need then
			table.insert(rated, {row = r, pl = pl, r = rating(pl)})
		end
	end
	if #rated < Config.Ranked.MinPlayers then return end

	local deltas = {}
	if teams then
		local sum, n = {}, {}
		for _, e in rated do
			local t = e.row.Team or e.pl:GetAttribute("Team")
			e.team = t
			if t then sum[t] = (sum[t] or 0) + e.r; n[t] = (n[t] or 0) + 1 end
		end
		local anyWin = false
		for _, e in rated do if winners[e.row.UserId] then anyWin = true end end
		for _, e in rated do
			if e.team then
				local oppSum, oppN = 0, 0
				for t, s in sum do if t ~= e.team then oppSum += s; oppN += n[t] end end
				if oppN > 0 then
					local S = not anyWin and 0.5 or (winners[e.row.UserId] and 1 or 0)
					deltas[e] = Config.Ranked.K * (S - expected(sum[e.team] / n[e.team], oppSum / oppN))
				end
			end
		end
	else
		-- rows are already in final order; equal lives and kills count as a draw
		local function key(r) return (r.Lives or 0) * 100000 + r.Kills end
		local k = Config.Ranked.K / (#rated - 1)
		for i, a in rated do
			local d = 0
			for j, b in rated do
				if i ~= j then
					local S = key(a.row) == key(b.row) and 0.5 or (i < j and 1 or 0)
					d += k * (S - expected(a.r, b.r))
				end
			end
			deltas[a] = d
		end
	end
	for e, d in deltas do
		e.row.RatingDelta = apply(e.pl, d)
		e.row.Rating = DataService.Get(e.pl) and DataService.Get(e.pl).Rating
	end
end

function RankedService.Stop()
	active = false
	joinT, left = {}, {}
	RS:SetAttribute("RankedMatch", false)
end

return RankedService
