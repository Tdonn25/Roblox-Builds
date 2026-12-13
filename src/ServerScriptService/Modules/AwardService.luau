-- End-of-match awards (fix-list item 31). Keeps each player's numbers for the current match only (nothing is
-- saved) and picks the award winners when it ends. The awards, their order and minimums are in Config.Awards.
local Config = require(game:GetService("ReplicatedStorage").Shared.Config)

local AwardService = {}
local stats = {}             -- player -> this match's numbers
local firstKill, lastKill    -- player

local function get(player)
	local s = stats[player]
	if not s then
		s = {Name = player.Name, UserId = player.UserId, Kills = 0, Headshots = 0, Streak = 0, BestStreak = 0,
			Damage = 0, GrenadeKills = 0, Deaths = 0, Shots = 0, Landed = 0}
		stats[player] = s
	end
	return s
end

function AwardService.Start() -- a new match: everyone starts from zero
	stats, firstKill, lastKill = {}, nil, nil
end

function AwardService.Shot(player, landed) -- one trigger pull (a shotgun blast is one shot)
	local s = get(player)
	s.Shots += 1
	if landed then s.Landed += 1 end
end

function AwardService.Damage(player, amount)
	local s = get(player)
	s.Damage += amount
end

function AwardService.Kill(player, grenade, head) -- zombies count too (Zombie Horde)
	local s = get(player)
	s.Kills += 1
	s.Streak += 1
	s.BestStreak = math.max(s.BestStreak, s.Streak)
	if head then s.Headshots += 1 end
	if grenade then s.GrenadeKills += 1 end
	firstKill = firstKill or player
	lastKill = player
end

function AwardService.Death(player)
	local s = get(player)
	s.Deaths += 1
	s.Streak = 0
end

-- how each award reads a player's number. Higher is better unless Lower is set.
local SCORE = {
	FirstBlood = function(_, pl) return pl == firstKill and 1 or 0 end,
	FinalBlow = function(_, pl) return pl == lastKill and 1 or 0 end,
	Sharpshooter = function(s) return s.Headshots end,
	OnFire = function(s) return s.BestStreak end,
	HeavyHitter = function(s) return math.floor(s.Damage + 0.5) end,
	Boom = function(s) return s.GrenadeKills end,
	Survivor = function(s) return s.Deaths end,
	DeadEye = function(s) return s.Shots > 0 and math.floor(100 * s.Landed / s.Shots + 0.5) or 0 end,
}

-- List of awards won this match, in Config order: {Id, Name, Text, Color, Symbol, Winners = {{Name, UserId}}}.
-- Ties share the award. An award nobody qualifies for is left out.
function AwardService.Results(onlyUserIds)
	local A = Config.Awards
	local out = {}
	if not (A and A.Enabled) then return out end
	for _, a in A.List do
		local score = SCORE[a.Id]
		if score and a.On ~= false then
			local best, winners = nil, {}
			for pl, s in stats do
				-- only players on the results screen; Survivor and Dead Eye also need enough kills / shots
				local ok = (not onlyUserIds or onlyUserIds[s.UserId]) and s.Kills >= (a.MinKills or 0) and s.Shots >= (a.MinShots or 0)
				local v = ok and score(s, pl)
				if v and (a.Lower or v >= (a.Min or 1)) then
					local better = best == nil or (a.Lower and v < best) or (not a.Lower and v > best)
					if better then best, winners = v, {} end
					if v == best then table.insert(winners, {Name = s.Name, UserId = s.UserId}) end
				end
			end
			if best ~= nil then
				table.sort(winners, function(x, y) return x.Name < y.Name end)
				local text = (best == 0 and a.TextZero) or (best == 1 and a.TextOne) or a.Text -- wording for 0 / 1 ("never died", "1 death")
				if string.find(text, "%%d") then text = string.format(text, best) end
				table.insert(out, {Id = a.Id, Name = a.Name, Text = text, Color = a.Color,
					Symbol = a.Symbol, Winners = winners})
			end
		end
	end
	return out
end

return AwardService
