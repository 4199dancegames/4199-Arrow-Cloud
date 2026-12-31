local choice_wheel = setmetatable({}, sick_wheel_mt)
local choices = { THEME:GetString("OptionTitles", "Yes"), THEME:GetString("OptionTitles", "No") }

local finished = false

-- how many coins it takes for everyone to play another game
local CoinsNeeded = function()
	if GAMESTATE:GetCoinMode() ~= "CoinMode_Pay" then return 0 end
	return PREFSMAN:GetPreference("CoinsPerCredit") * CreditsForCurrentPlayers()
end

local CoinsMissing = function()
	local needed = CoinsNeeded()
	if needed == 0 then return 0 end
	return math.max(0, needed - GAMESTATE:GetCoins())
end

local Leave = function()
	finished = true
	SCREENMAN:GetTopScreen():StartTransitioningScreen("SM_GoToNextScreen")
end

-- this handles user input
local function input(event)
	if finished or not event.PlayerNumber or not event.button then
		return false
	end

	if event.type == "InputEventType_FirstPress" then
		local topscreen = SCREENMAN:GetTopScreen()
		local underlay = topscreen:GetChild("Underlay")

		-- someone who isn't playing can join later, at song select
		if topscreen:IsTransitioning() or not GAMESTATE:IsHumanPlayer(event.PlayerNumber) then
			return false
		end

		if event.GameButton == "MenuRight" then
			choice_wheel:scroll_by_amount(1)
			underlay:GetChild("change_sound"):play()

		elseif event.GameButton == "MenuLeft" then
			choice_wheel:scroll_by_amount(-1)
			underlay:GetChild("change_sound"):play()

		elseif event.GameButton == "Start" then
			local choice = choice_wheel:get_actor_item_at_focus_pos().info
			if choice == THEME:GetString("OptionTitles", "Yes") then

				if CoinsMissing() > 0 then
					underlay:GetChild("invalid_sound"):play()
					return false
				end

				for pn in ivalues(GAMESTATE:GetHumanPlayers()) do
					for i=1, PREFSMAN:GetPreference("SongsPerPlay") do
						GAMESTATE:AddStageToPlayer(pn)
					end
				end

				SL.Global.Stages.Remaining = PREFSMAN:GetPreference("SongsPerPlay")
				SL.Global.ContinuesRemaining = SL.Global.ContinuesRemaining - 1
				-- stay in the same mode: songs, or courses in Marathon
				SL.Global.ScreenAfter.PlayAgain = SelectMusicOrCourse()

				-- do this last, because it updates the text on this screen
				finished = true
				if CoinsNeeded() > 0 then GAMESTATE:InsertCoin(-CoinsNeeded()) end
			end

			underlay:GetChild("start_sound"):play()
			Leave()

		elseif event.GameButton == "Back" then
			Leave()
		end
	end

	return false
end

-- the metatable for an item in the wheel
local wheel_item_mt = {
	__index = {
		create_actors = function(self, name)
			self.name=name

			local af = Def.ActorFrame{

				InitCommand=function(subself)
					self.container = subself
				end
			}

			af[#af+1] = LoadFont(ThemePrefs.Get("ThemeFont") .. " Bold")..{
				InitCommand=function(subself)
					self.text= subself
					subself:diffusealpha(0)
				end,
				OnCommand=function(subself)
					if subself:GetText() == THEME:GetString("OptionTitles", "No") then
						subself:x(100)
					else
						subself:x(-100)
					end
					subself:linear(0.15)
					subself:diffusealpha(1)

				end
			}

			return af
		end,

		transform = function(self, item_index, num_items, has_focus)
			self.container:finishtweening()

			if has_focus then
				self.container:accelerate(0.15)
				self.container:zoom(1)
				self.container:diffuse( GetCurrentColor() )
				self.container:glow(color("1,1,1,0.5"))
			else
				self.container:glow(color("1,1,1,0"))
				self.container:accelerate(0.15)
				self.container:zoom(0.8)
				self.container:diffuse(color("#888888"))
				self.container:glow(color("1,1,1,0"))
			end

		end,

		set = function(self, info)
			self.info= info
			if not info then return end
			self.text:settext(THEME:GetString("OptionTitles", info))
		end
	}
}

local t = Def.ActorFrame{
	InitCommand=function(self)
		-- reset this now, otherwise it might still be set to SSM from a previous continue
		-- and we don't want that if a timeout occurs
		SL.Global.ScreenAfter.PlayAgain = Branch.AfterLastSet()

		choice_wheel:set_info_set(choices, 1)
		self:queuecommand("Capture")
	end,
	CaptureCommand=function(self)
		SCREENMAN:GetTopScreen():AddInputCallback(input)
	end,

	-- I'm not sure why the built-in MenuTimer doesn't force a transition to the next
	-- screen when it runs out of time, but... it doesn't.  So listen for time remaining
	-- here and force a screen transition when time runs out.
	OnCommand=function(self)
		if PREFSMAN:GetPreference("MenuTimer") then
			self:queuecommand("Listen")
		end
	end,
	ListenCommand=function(self)
		if finished then return end
		if SCREENMAN:GetTopScreen():GetChild("Timer"):GetSeconds() <= 0 then
			Leave()
		else
			self:sleep(0.1):queuecommand("Listen")
		end
	end,
	CoinModeChangedMessageCommand=function(self) self:playcommand("CoinsChanged") end,
	CoinsChangedMessageCommand=function(self)
		if finished then return end
		self:playcommand("Refresh")
		-- leave some time to choose after paying
		local topscreen = SCREENMAN:GetTopScreen()
		local timer = topscreen and topscreen:GetChild("Timer")
		if timer and timer:GetSeconds() > 0 and timer:GetSeconds() < 10 then timer:SetSeconds(10) end
	end,

	-- slightly darken the entire screen
	Def.Quad { InitCommand=function(self) self:FullScreen():diffuse(0,0,0,0.6) end },

	LoadFont(ThemePrefs.Get("ThemeFont") .. " Bold")..{
		Text=THEME:GetString("ScreenPlayAgain", "Continue"),
		InitCommand=function(self) self:xy(_screen.cx, _screen.cy-30) end,
	},

	-- what it takes to continue
	LoadFont(ThemePrefs.Get("ThemeFont") .. " Normal")..{
		InitCommand=function(self) self:xy(_screen.cx, _screen.cy+8):shadowlength(1):zoom(1.2):playcommand("Refresh") end,
		RefreshCommand=function(self)
			if CoinsNeeded() == 0 then self:settext("") return end

			local missing = CoinsMissing()
			if missing == 0 then
				local credits = CreditsForCurrentPlayers()
				self:settext( THEME:GetString("ScreenPlayAgain", credits == 1 and "UsesCredit" or "UsesCredits"):format(credits) )
				self:diffuse(color("#5CE087"))
			else
				self:settext( THEME:GetString("ScreenPlayAgain", missing == 1 and "InsertCoin" or "InsertCoins"):format(missing) )
				self:diffuse(color("#FFB13D"))
			end
		end,
	},

	choice_wheel:create_actors( "sort_wheel", #choices, wheel_item_mt, _screen.cx, _screen.cy+50 ),

}

t[#t+1] = LoadActor( THEME:GetPathS("ScreenSelectMaster", "change") )..{ Name="change_sound", IsAction=true, SupportPan = false }
t[#t+1] = LoadActor( THEME:GetPathS("Common", "invalid") )..{ Name="invalid_sound", IsAction=true, SupportPan = false }
t[#t+1] = LoadActor( THEME:GetPathS("common", "start") )..{ Name="start_sound", IsAction=true, SupportPan = false }

return t