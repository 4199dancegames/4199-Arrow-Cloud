-- MusicWheel:HasSongs() only counts songs, so it's always false in course mode.
local AnythingToPlay = function(wheel)
	if not GAMESTATE:IsCourseMode() then return wheel:HasSongs() end

	local steps_type = GAMESTATE:GetCurrentStyle():GetStepsType()
	for course in ivalues(SONGMAN:GetAllCourses(PREFSMAN:GetPreference("AutogenGroupCourses"))) do
		if course:GetCourseType() == "CourseType_Nonstop" and course:IsPlayableIn(steps_type) then
			return true
		end
	end
	return false
end

local af = Def.ActorFrame{
	-- GameplayReloadCheck is a kludgy global variable used in ScreenGameplay in.lua to check
	-- if ScreenGameplay is being entered "properly" or being reloaded by a scripted mod-chart.
	-- If we're here in SelectMusic, set GameplayReloadCheck to false, signifying that the next
	-- time ScreenGameplay loads, it should have a properly animated entrance.
	InitCommand=function(self)
		SL.Global.GameplayReloadCheck = false
		generateFavoritesForMusicWheel()
		
		-- reset song start time here in case player force-escaped
		start_time = -1

		-- While other SM versions don't need this, Outfox resets the
		-- the music rate to 1 between songs, but we want to be using
		-- the preselected music rate.
		local songOptions = GAMESTATE:GetSongOptionsObject("ModsLevel_Preferred")
		songOptions:MusicRate(SL.Global.ActiveModifiers.MusicRate)

		self:queuecommand("CheckAnythingToPlay")
	end,

	-- The game crashes when the MenuTimer runs out here if there is nothing to select
	-- (e.g. Marathon was chosen, but no courses are playable), so leave before then.
	CheckAnythingToPlayCommand=function(self)
		if PREFSMAN:GetPreference("EventMode") or GAMESTATE:GetCoinMode() == "CoinMode_Home" then
			return
		end

		local screen = SCREENMAN:GetTopScreen()
		local wheel = screen and screen.GetMusicWheel and screen:GetMusicWheel()

		if not wheel then
			self:sleep(0.1):queuecommand("CheckAnythingToPlay")
			return
		end

		-- HasSongs() was added in ITGmania 1.4.0.
		if not wheel.HasSongs or AnythingToPlay(wheel) then
			return
		end

		-- If nothing has been played yet, this goes to the title screen.
		screen:SetNextScreenName(Branch.SSMCancel())
		screen:StartTransitioningScreen("SM_GoToNextScreen")
	end,

	-- In Premium Free the engine hides songs that no longer fit in the time left.  It decides
	-- that when a sort is first opened, so a new sort can turn out to be empty.  Go back to
	-- sorting by pack then, and only leave if there is nothing to play there either.
	SortOrderChangedMessageCommand=function(self)
		if PremiumFreeActive() then self:queuecommand("CheckSortNotEmpty") end
	end,
	CheckSortNotEmptyCommand=function(self)
		local screen = SCREENMAN:GetTopScreen()
		local wheel = screen and screen.GetMusicWheel and screen:GetMusicWheel()
		if not wheel or not wheel.HasSongs or wheel:HasSongs() or screen:IsTransitioning() then return end

		if GAMESTATE:GetSortOrder() == "SortOrder_Group" then
			self:playcommand("CheckAnythingToPlay")
		else
			-- the wheel refuses to change while it's still moving, so keep trying
			wheel:ChangeSort("SortOrder_Group")
			self:sleep(0.2):queuecommand("CheckSortNotEmpty")
		end
	end,

	PlayerProfileSetMessageCommand=function(self, params)
		if not PROFILEMAN:IsPersistentProfile(params.Player) then
			LoadGuest(params.Player)
		end
		generateFavoritesForMusicWheel()
		ApplyMods(params.Player)
	end,

	PlayerJoinedMessageCommand=function(self, params)
		if not PROFILEMAN:IsPersistentProfile(params.Player) then
			LoadGuest(params.Player)
		end
		ApplyMods(params.Player)
	end,
	CodeMessageCommand=function(self, params)
		if params.Name == "Favorite1" or params.Name == "Favorite2" then
			addOrRemoveFavorite(params.PlayerNumber)
		elseif params.Name == "EscapeFromEventMode" then
			SCREENMAN:GetTopScreen():Cancel()
		end
	end,
	ReloadScreenForMemoryCardsMessageCommand=function(self, params)
		-- Wait some time for the profile screen to finish transitioning
		-- before reloading the screen.
		self:sleep(0.10):queuecommand("Reload")
	end,
	ReloadCommand=function(self)
		SCREENMAN:GetTopScreen():SetNextScreenName("ScreenReloadSSM")
		SCREENMAN:GetTopScreen():StartTransitioningScreen("SM_GoToNextScreen")
	end,
	-- ---------------------------------------------------
	--  first, load files that contain no visual elements, just code that needs to run

	-- MenuTimer code for preserving SSM's timer value when going 
	-- from SSM to a different screen and back to SSM (i.e. returning from PlayerOptions).
	LoadActor("./PreserveMenuTimer.lua"),
	-- Apply player modifiers from profile
	LoadActor("./PlayerModifiers.lua"),
	-- the price for a second player who joins during Premium Free
	LoadActor("./PremiumFreeLateJoin.lua"),
	LoadActor("./ImportScores.lua"),

	-- allow stepcharts from multiple styles (single, double, routine) to coexist
	-- in the same music wheel
	LoadActor("./AutoSetStyle.lua"),
	-- ---------------------------------------------------
	-- next, load visual elements; the order of these matters
	-- i.e. content in PerPlayer/Over needs to draw on top of content from PerPlayer/Under

	-- make the MusicWheel appear to cascade down; this should draw underneath P2's PaneDisplay
	LoadActor("./MusicWheelAnimation.lua"),

	-- number of steps, jumps, holds, etc., and high scores associated with the current stepchart
	LoadActor("./PaneDisplay.lua"),

	-- elements we need two of (one for each player) that draw underneath the StepsDisplayList
	-- this includes the stepartist boxes, the density graph, and the cursors.
	LoadActor("./PerPlayer/default.lua"),
	-- The grid for the difficulty picker (normal) or CourseContentsList (CourseMode)
	LoadActor("./StepsDisplayList/default.lua"),

	-- Song's Musical Artist, BPM, Duration
	LoadActor("./SongDescription/SongDescription.lua"),

	-- Banner Art
	LoadActor("./Banner.lua"),

	-- ---------------------------------------------------
	-- finally, load the overlay used for sorting the MusicWheel (and more), hidden by default
	LoadActor("./SortMenu/default.lua"),
	-- a Test Input overlay can (maybe) be accessed from the SortMenu
	LoadActor("./TestInput.lua"),

	-- The GrooveStats leaderboard that can (maybe) be accessed from the SortMenu
	-- This is only added in "dance" mode and if the service is available.
	LoadActor("./Leaderboard.lua"),

	-- The Arrow Cloud leaderboard (accessed from SortMenu)
	LoadActor("./ACLeaderboard.lua"),

	LoadActor("./SongSearch/default.lua"),
}

return af
