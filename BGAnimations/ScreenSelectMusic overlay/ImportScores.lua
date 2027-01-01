-- Gets the scores that players with a QR profile have on Arrow Cloud, for every chart on this
-- machine, 1000 at a time.  Once a day is enough, unless songs were added.
-- See Scripts/SL-OnlineScores.lua
if GAMESTATE:IsCourseMode() then return Def.Actor{} end

local per_request = 1000
local songs_per_update = 200
local seconds_between_requests = 1

-- Looking up every chart takes a moment with many songs, so do it in parts and remember the result.
OnlineScoreCharts = OnlineScoreCharts or {}
local stepstype = GAMESTATE:GetCurrentStyle():GetStepsType()
local charts = OnlineScoreCharts[stepstype]
local songs, next_song, found

local AddCharts = function()
	if not songs then
		songs, next_song, found = SONGMAN:GetAllSongs(), 1, { Seen={} }
	end
	for i=next_song, math.min(next_song + songs_per_update - 1, #songs) do
		for steps in ivalues(songs[i]:GetStepsByStepsType(stepstype)) do
			local hash = steps:GetGrooveStatsHash()
			if #hash == 16 and not found.Seen[hash] and hash:find("^[0-9a-f]+$") then
				found.Seen[hash] = true
				found[#found+1] = hash
			end
		end
	end
	next_song = next_song + songs_per_update
	if next_song > #songs then
		found.Seen = nil
		charts, songs = found, nil
		OnlineScoreCharts[stepstype] = charts
	end
end

-- Who to get scores for next, if anyone
local FindPlayer = function()
	if not SL.ArrowCloud.Enabled then return nil end
	for player in ivalues(GAMESTATE:GetHumanPlayers()) do
		local pn = ToEnumShortString(player)
		local store = SL[pn].OnlineScores
		if store and not store.Stopped and SL[pn].ArrowCloudApiKey ~= "" then
			if not charts then return player end
			local id = ("%s %s %d"):format(("%04d-%02d-%02d"):format(Year(), MonthOfYear()+1, DayOfMonth()), ToEnumShortString(stepstype), #charts)
			if store.Imported ~= id then return player, store, id end
		end
	end
	return nil
end

local waiting = false

local Request = function(player, store, id)
	-- Carry on from where the last game got to, unless the songs or the day have changed.
	if store.Importing ~= id then store.Importing, store.NextChart = id, 1 end
	local from = store.NextChart or 1
	local list = {}
	for i=from, math.min(from + per_request - 1, #charts) do list[#list+1] = charts[i] end

	waiting = true
	NETWORK:HttpRequest{
		url = SL.ArrowCloud.BaseURL .. "/v1/retrieve-scores",
		method = "POST",
		headers = {
			["Content-Type"] = "application/json",
			["Authorization"] = "Bearer " .. SL[ToEnumShortString(player)].ArrowCloudApiKey,
		},
		body = '{"chartHashes":["' .. table.concat(list, '","') .. '"],"leaderboardIds":[2,3]}',
		connectTimeout = 10,
		transferTimeout = 30,
		-- This can be after we've left the screen, which is fine.
		onResponse = function(response)
			waiting = false
			local ok, data = false, nil
			if response.statusCode == 200 then ok, data = pcall(JsonDecode, response.body) end
			if not ok or type(data) ~= "table" or type(data.scores) ~= "table" then
				-- Try again in another game.  What we already have is kept.
				store.Stopped = true
				return
			end
			local changed = AddArrowCloudScores(store, data.scores)
			store.NextChart = from + per_request
			store.Changed = true
			if store.NextChart > #charts then
				store.Importing, store.NextChart = nil, nil
				store.Imported = id
			end
			if changed then MESSAGEMAN:Broadcast("OnlineScoresChanged") end
		end,
	}
end

return Def.Actor{
	OnCommand=function(self) self:sleep(1):queuecommand("Update") end,
	UpdateCommand=function(self)
		local wait = seconds_between_requests
		if not waiting then
			local player, store, id = FindPlayer()
			if player and not charts then
				AddCharts()
				wait = 0.03
			elseif player then
				if #charts == 0 then store.Imported = id else Request(player, store, id) end
			end
		end
		self:sleep(wait):queuecommand("Update")
	end,
	OffCommand=function(self)
		self:stoptweening()
		for player in ivalues(GAMESTATE:GetHumanPlayers()) do SaveOnlineScores(player) end
	end,
}
