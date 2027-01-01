-- Remembers the online scores of players with a QR profile (see SL-QRProfiles.lua), so that the music
-- wheel, folder stats, and pane display can show them along with scores from this machine.
--
-- Arrow Cloud sends scores for many charts at once; see ScreenSelectMusic overlay/ImportScores.lua.
-- GrooveStats only sends them for one chart at a time, so those are added as the player browses.
--
-- SL[pn].OnlineScores.Scores[chart hash] = { score from 0 to 10000, lamp, count }
-- Lamps are the same as in MusicWheelItem Grades/GetLamp.lua:
--   0 quint, 1 quad, 2 excellent, 3 great, 51 passed, 52 failed
-- count is the number of judgments that kept the player from the next lamp, or 99 if it's unknown.

local filename = "Online Scores.json"

local GetPath = function(player)
	return PROFILEMAN:GetProfileDir(player == PLAYER_1 and "ProfileSlot_Player1" or "ProfileSlot_Player2") .. filename
end

LoadOnlineScores = function(player)
	local store = { Scores={}, Imported="" }
	local f = RageFileUtil.CreateRageFile()
	if f:Open(GetPath(player), 1) then
		local ok, data = pcall(JsonDecode, f:Read())
		f:Close()
		if ok and type(data) == "table" and type(data.Scores) == "table" then
			store.Imported = tostring(data.Imported or "")
			store.Importing = tostring(data.Importing or "")
			store.NextChart = tonumber(data.NextChart)
			for hash, s in pairs(data.Scores) do
				if type(s) == "table" and type(s[1]) == "number" and type(s[2]) == "number" and type(s[3]) == "number" then
					store.Scores[hash] = { s[1], s[2], s[3] }
				end
			end
		end
	end
	f:destroy()
	SL[ToEnumShortString(player)].OnlineScores = store
end

SaveOnlineScores = function(player)
	local store = SL[ToEnumShortString(player)].OnlineScores
	if not store or not store.Changed or not IsQRProfile(player) then return end
	local f = RageFileUtil.CreateRageFile()
	if f:Open(GetPath(player), 2) then
		-- An empty table would be written as a list.
		f:Write(JsonEncode({ Imported=store.Imported, Importing=store.Importing, NextChart=store.NextChart, Scores=next(store.Scores) and store.Scores or nil }))
		f:Close()
		store.Changed = false
	end
	f:destroy()
end

-- Keep the best score and the best lamp, which can be from different plays.
AddOnlineScore = function(store, hash, score, lamp, count)
	local old = store.Scores[hash]
	local new = { score, lamp, count }
	if old then
		new[1] = math.max(old[1], score)
		if old[2] < lamp then
			new[2], new[3] = old[2], old[3]
		elseif old[2] == lamp then
			new[3] = math.min(old[3], count)
		end
		if old[1] == new[1] and old[2] == new[2] and old[3] == new[3] then return false end
	end
	store.Scores[hash] = new
	store.Changed = true
	return true
end

-- whites is nil if unknown
local GetLamp = function(whites, e, g, others)
	if others > 0 then return 51, 99 end
	if g > 0 then return 3, math.min(g, 99) end
	if e > 0 then return 2, math.min(e, 99) end
	if whites == 0 then return 0, 99 end
	return 1, math.min(whites or 99, 99)
end

-- -----------------------------------------------------------------------
-- GrooveStats

-- GrooveStats doesn't send lamps, but the comment on a score lists its judgments; see
-- CreateCommentString().  It doesn't mention dropped holds or mines.  They lower the score though, so
-- work out what the score should be without any.  If that isn't what it is, something else happened.
-- That also catches comments that were written by something else, and mean something else.
local GetLampFromComment = function(comment, score, steps)
	local n = { w=0, e=0, g=0, d=0, wo=0, m=0 }
	for count, kind in (", " .. tostring(comment or "")):gmatch(", (%d+)(%l+)%f[,%z]") do
		if n[kind] then n[kind] = tonumber(count) end
	end

	local radar = steps:GetRadarValues(PLAYER_1)
	local holds = radar:GetValue("RadarCategory_Holds") + radar:GetValue("RadarCategory_Rolls")
	local max = 5 * (radar:GetValue("RadarCategory_TapsAndHolds") + holds)
	if max <= 0 then return 51, 99 end

	local lost = n.e + 3*n.g + 5*n.d + 11*n.wo + 17*n.m
	local Matches = function(more) return math.floor((max - lost - more) / max * 10000 + 0.000001) == score end

	local full_combo = Matches(0)
	if not full_combo then
		-- Hitting a mine doesn't break a full combo, but dropping a hold does.
		for i=1, math.min(radar:GetValue("RadarCategory_Mines"), 20) do
			if Matches(6*i) then full_combo = true break end
		end
		for i=1, math.min(holds, 24) do
			if Matches(5*i) then full_combo = false break end
		end
	end
	if not full_combo then return 51, 99 end
	return GetLamp(tostring(comment):find("^FA%+") and n.w or nil, n.e, n.g, n.d + n.wo + n.m)
end

-- data is what GrooveStats sent for this player about the chart they're on.
AddGrooveStatsScore = function(player, data)
	local store = SL[ToEnumShortString(player)].OnlineScores
	local steps = GAMESTATE:GetCurrentSteps(player)
	if not store or not steps or type(data) ~= "table" or type(data.gsLeaderboard) ~= "table" then return end
	local hash = data.chartHash
	if type(hash) ~= "string" or hash == "" or SL[ToEnumShortString(player)].Streams.Hash ~= hash then return end

	for entry in ivalues(data.gsLeaderboard) do
		if entry.isSelf and type(entry.score) == "number" then
			local lamp, count = 52, 99
			if not entry.isFail then
				lamp, count = GetLampFromComment(entry.comments, entry.score, steps)
			end
			if AddOnlineScore(store, hash, entry.score, lamp, count) then
				MESSAGEMAN:Broadcast("OnlineScoresChanged")
			end
			return
		end
	end
end

-- -----------------------------------------------------------------------
-- Arrow Cloud

-- scores is the decoded "scores" from /v1/retrieve-scores.  3 is the ITG leaderboard, and 2 is EX,
-- which is the one that knows about white Fantastics.
AddArrowCloudScores = function(store, scores)
	local changed = false
	for hash, boards in pairs(scores) do
		local itg = type(boards) == "table" and boards["3"]
		local score = type(itg) == "table" and tonumber(itg.score)
		if score then
			local j, r = itg.judgments or {}, itg.radar or {}
			local lamp, count = 51, 99
			if itg.grade == "F" then
				lamp = 52
			elseif j["Fantastic (23ms)"] and j.Miss and r.holdsTotal and r.rollsTotal then
				local whites
				local ex = type(boards["2"]) == "table" and boards["2"]
				-- It's only the same play if it was at the same time.
				if ex and ex.date == itg.date and type(ex.judgments) == "table" then whites = ex.judgments["Fantastic (23ms)"] end
				local dropped = (r.holdsTotal - (r.holdsHeld or 0)) + (r.rollsTotal - (r.rollsHit or 0))
				lamp, count = GetLamp(whites, j.Excellent or 0, j.Great or 0,
					(j.Decent or 0) + (j["Way Off"] or 0) + j.Miss + dropped)
			end
			if AddOnlineScore(store, hash, math.floor(score * 100 + 0.5), lamp, count) then changed = true end
		end
	end
	return changed
end

-- -----------------------------------------------------------------------
-- Using them

-- The chart that the music wheel shows a grade for, like the engine does it
local GetWheelSteps = function(player, song)
	local current = GAMESTATE:GetCurrentSteps(player)
	local difficulty = current and current:GetDifficulty() or GAMESTATE:GetPreferredDifficulty(player)
	local stepstype = current and current:GetStepsType() or GAMESTATE:GetCurrentStyle():GetStepsType()
	-- New players don't have a preferred difficulty until the first song is highlighted.
	return difficulty and song:GetOneSteps(stepstype, difficulty)
end

GetOnlineScore = function(player, steps)
	local store = SL[ToEnumShortString(player)].OnlineScores
	if not store or not steps then return nil end
	return store.Scores[steps:GetGrooveStatsHash()]
end

GetOnlineScoreForWheel = function(player, song)
	if not song or not player or not SL[ToEnumShortString(player)].OnlineScores then return nil end
	return GetOnlineScore(player, GetWheelSteps(player, song))
end

local tiers
-- "Grade_Tier00" is a quint, as elsewhere in this theme.
GetOnlineGrade = function(online)
	if online[2] == 52 then return "Grade_Failed" end
	if online[2] == 0 then return "Grade_Tier00" end
	if not tiers then
		tiers = {}
		for i=1, THEME:GetMetric("PlayerStageStats", "NumGradeTiersUsed") do
			tiers[i] = THEME:GetMetric("PlayerStageStats", ("GradePercentTier%02d"):format(i))
		end
	end
	for i, percent in ipairs(tiers) do
		if online[1] >= percent * 10000 - 0.01 then return ("Grade_Tier%02d"):format(i) end
	end
	return "Grade_Failed"
end

-- The better of two grades; either can be nil
GetBetterGrade = function(a, b)
	if not a or not b then return a or b end
	if a == "Grade_Failed" then return b end
	if b == "Grade_Failed" then return a end
	return a < b and a or b
end
