local transitioning_out = false
local menuTimerEnabled = PREFSMAN:GetPreference("MenuTimer")

-- When the MenuTimer runs out on a pack, the engine moves to a random song and tries to start
-- it before that song has become the current one.  It refuses, and is then stuck: the wheel is
-- locked, the timer is at 0, and nothing tells it to try again.  So if we're still here shortly
-- after the timer ran out, send the "time's up" message again.
local time_at_zero = 0

-- If nothing is open, the engine picks from every song there is.  So just before time runs out on
-- a pack, open it, which makes the engine pick from that pack.  That doesn't work for a folder (a
-- series of packs), and would close the folder that a pack is in, so for those, go to a random
-- song here instead.  Returns false if there was none.
local SelectRandomSong = function(topscreen, wheel, is_wanted)
	local stepstype = GAMESTATE:GetCurrentStyle():GetStepsType()
	local preferred, others = {}, {}
	for song in ivalues(SONGMAN:GetAllSongs()) do
		local group = SONGMAN:GetGroup(song)
		if group and is_wanted(group) and song:HasStepsType(stepstype) then
			local has_all = true
			for player in ivalues(GAMESTATE:GetHumanPlayers()) do
				local difficulty = GAMESTATE:GetPreferredDifficulty(player)
				if difficulty and difficulty ~= "Difficulty_Edit"
				and not song:HasStepsTypeAndDifficulty(stepstype, difficulty) then
					has_all = false
				end
			end
			table.insert(has_all and preferred or others, song)
		end
	end
	for songs in ivalues({preferred, others}) do
		while #songs > 0 do
			-- This fails for songs that aren't on the wheel, e.g. ones that are too long.
			if wheel:SelectSong(table.remove(songs, math.random(#songs))) then
				topscreen:PostScreenMessage("SM_SongChanged", 0)
				return true
			end
		end
	end
	return false
end

local prepared = false
local PrepareTimeout = function(topscreen)
	if topscreen:GetChild("Timer"):GetSeconds() > 0.1 then
		prepared = false
		return
	end
	if prepared or GAMESTATE:IsCourseMode() or topscreen:IsTransitioning() then return end
	prepared = true

	local wheel = topscreen:GetMusicWheel()
	if wheel.HasSongs and not wheel:HasSongs() then return end
	local selected, section = wheel:GetSelectedType(), wheel:GetSelectedSection()
	if selected == "WheelItemDataType_ParentSection" then
		SelectRandomSong(topscreen, wheel, function(group) return group:GetSeries() == section end)
	elseif selected == "WheelItemDataType_Section" and GAMESTATE:GetExpandedSectionName() ~= section then
		if GAMESTATE:GetSortOrder() == "SortOrder_Series"
		and SelectRandomSong(topscreen, wheel, function(group)
			return group:GetGroupName() == section and group:GetSeries() ~= ""
		end) then return end
		wheel:SetOpenSection(section)
	end
end

local RetryTimeout = function(topscreen, dt)
	if topscreen:GetChild("Timer"):GetSeconds() > 0 or topscreen:IsTransitioning() then
		time_at_zero = 0
		return
	end

	time_at_zero = time_at_zero + dt
	if time_at_zero < 0.25 then return end
	time_at_zero = 0

	local wheel = topscreen:GetMusicWheel()
	if not GAMESTATE:GetCurrentSong() and not GAMESTATE:GetCurrentCourse() then
		-- The engine crashes if it has to pick from nothing.
		if GAMESTATE:IsCourseMode() or (wheel.HasSongs and not wheel:HasSongs()) then return end

		-- In these sorts the engine always reopens the last section, whether or not the random
		-- song is in it.  Open that section first so that it picks from there.
		local sort = GAMESTATE:GetSortOrder()
		if sort == "SortOrder_Meter" or sort == "SortOrder_Preferred" then
			wheel:SetOpenSection(wheel:GetSelectedSection())
		end
	end

	-- This is handled later in this same update, so a player can't press Start in between.
	topscreen:PostScreenMessage("SM_MenuTimer", 0)
end

local Update = function(self, dt)
	if transitioning_out then return end

	-- if the MenuTimer is being used, save the current number of seconds remaining
	-- before transitioning to the next screen. In this manner, we can reinstate this
	-- value if the player opts to return to ScreenSelectMusic from ScreenPlayerOptions.

	-- ScreenSelectMusic might not be the top screen if another screen was
	-- pushed on top, for example, the ScreenPrompt exit confirmation. The timer
	-- and music wheel exist only on ScreenSelectMusic so there's nothing to do
	-- in that case.
	local topscreen = SCREENMAN:GetTopScreen()
	if topscreen:GetName() ~= 'ScreenSelectMusic' and
		topscreen:GetName() ~= 'ScreenSelectCourse' then
		return
	end

	if menuTimerEnabled then
		SL.Global.MenuTimer.ScreenSelectMusic = topscreen:GetChild("Timer"):GetSeconds()
		PrepareTimeout(topscreen)
		RetryTimeout(topscreen, dt)
	end
	SL.Global.WheelLocked = topscreen:GetMusicWheel():IsLocked()
end

return Def.ActorFrame{
	InitCommand=function(self)
		self:SetUpdateFunction(Update)
	end,
	ShowPressStartForOptionsCommand=function(self)
		transitioning_out = true
	end,
	-- Retrying after a song has been started would crash the game.
	OffCommand=function(self) transitioning_out = true end,
	CancelCommand=function(self) transitioning_out = true end,
}