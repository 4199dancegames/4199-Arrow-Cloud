local transitioning_out = false
local menuTimerEnabled = PREFSMAN:GetPreference("MenuTimer")

-- When the MenuTimer runs out on a pack, the engine moves to a random song and tries to start
-- it before that song has become the current one.  It refuses, and is then stuck: the wheel is
-- locked, the timer is at 0, and nothing tells it to try again.  So if we're still here shortly
-- after the timer ran out, send the "time's up" message again.
local time_at_zero = 0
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