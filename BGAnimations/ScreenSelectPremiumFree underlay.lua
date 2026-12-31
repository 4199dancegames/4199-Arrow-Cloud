-- Choose how long to play in Premium Free.  See 07 SL-PremiumFree.lua for the prices.

local options, credits_paid = PremiumFreeOptions()
local Str = function(name) return THEME:GetString("ScreenSelectPremiumFree", name) end
local GO_BACK = #options + 1
local index = 1
local finished = false
local af, input

local Affordable = function(option)
	return option.Extra == 0 or GAMESTATE:GetCoins() >= option.Extra
end

-- chosen is the index of the item to animate, or nil if nothing was chosen
local Leave = function(next_screen, chosen)
	finished = true
	af:GetChild("Start"):play()
	af:playcommand("Leave", { Chosen=chosen })
	local topscreen = SCREENMAN:GetTopScreen()
	topscreen:SetNextScreenName(next_screen)
	topscreen:StartTransitioningScreen("SM_GoToNextScreen")
end

local Choose = function()
	if index == GO_BACK then
		Leave("ScreenSelectPlayMode2", GO_BACK)
	elseif StartPremiumFree(options[index]) then
		af:playcommand("Refresh")
		Leave("ScreenProfileLoad", index)
	else
		af:GetChild("Invalid"):play()
	end
end

input = function(event)
	if finished or not event.PlayerNumber or not event.button then return false end
	if event.type ~= "InputEventType_FirstPress" or not GAMESTATE:IsHumanPlayer(event.PlayerNumber) then return false end
	if SCREENMAN:GetTopScreen():IsTransitioning() then return false end

	if event.GameButton == "MenuLeft" or event.GameButton == "MenuRight" then
		local dir = event.GameButton == "MenuRight" and 1 or -1
		index = (index - 1 + dir) % GO_BACK + 1
		af:GetChild("Change"):play()
		af:playcommand("Refresh")
	elseif event.GameButton == "Start" then
		Choose()
	elseif event.GameButton == "Back" then
		Leave("ScreenSelectPlayMode2", GO_BACK)
	end
	return false
end

-- Never take more coins just because time ran out.  Use the highlighted option if it's already
-- paid for, or else the longest one that is.  If there is none, play a regular game.
local TimeUp = function()
	local choice = options[index] and options[index].Extra == 0 and index
	if not choice then
		for i,option in ipairs(options) do
			if option.Extra == 0 and (not choice or option.Minutes > options[choice].Minutes) then choice = i end
		end
	end
	if choice then
		index = choice
		StartPremiumFree(options[choice])
		af:playcommand("Refresh")
	end
	Leave("ScreenProfileLoad", choice)
end

local font = ThemePrefs.Get("ThemeFont")
local card_w, card_h, gap = SL_WideScale(170, 200), 190, SL_WideScale(15, 24)

local t = Def.ActorFrame{
	InitCommand=function(self) af = self end,
	OnCommand=function(self)
		SCREENMAN:GetTopScreen():AddInputCallback(input)
		self:playcommand("Refresh")
		if PREFSMAN:GetPreference("MenuTimer") then self:queuecommand("Listen") end
	end,
	-- ScreenWithMenuElements doesn't leave by itself when its timer runs out
	ListenCommand=function(self)
		if finished then return end
		if SCREENMAN:GetTopScreen():GetChild("Timer"):GetSeconds() <= 0 then
			TimeUp()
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

	LoadFont(font.." Normal")..{
		Text=Str("Question"),
		InitCommand=function(self) self:xy(_screen.cx, 90):zoom(1.4):shadowlength(1) end,
		LeaveCommand=function(self) self:sleep(0.1):smooth(0.2):diffusealpha(0) end,
	},
}

for i,option in ipairs(options) do
	t[#t+1] = Def.ActorFrame{
		InitCommand=function(self)
			self:xy(_screen.cx + (i-2)*(card_w+gap), _screen.cy)
		end,
		RefreshCommand=function(self)
			self:stoptweening():linear(0.1):zoom(i==index and 1.06 or 0.94)
		end,
		-- the same animations as on ScreenSelectStyle
		LeaveCommand=function(self, params)
			if params.Chosen == i then
				self:finishtweening():bouncebegin(0.415):zoom(0)
			else
				self:finishtweening():sleep(0.1):smooth(0.2):diffusealpha(0)
			end
		end,

		-- border and background
		Def.Quad{
			InitCommand=function(self) self:zoomto(card_w+6, card_h+6) end,
			RefreshCommand=function(self) self:diffuse(i==index and Color.White or color("#444444")) end,
		},
		Def.Quad{ InitCommand=function(self) self:zoomto(card_w, card_h):diffuse(color("#111111")) end },

		LoadFont(font.." Bold")..{
			Text=Str("Minutes"):format(option.Minutes),
			InitCommand=function(self) self:y(option.Price and -48 or 0):zoom(0.75):maxwidth(card_w/0.95) end,
			RefreshCommand=function(self)
				self:diffuse(not Affordable(option) and color("#777777") or i==index and GetCurrentColor(true) or Color.White)
			end,
		},
		LoadFont(font.." Normal")..{
			Text=(option.Price and credits_paid == 2 and GAMESTATE:GetNumSidesJoined() == 2) and Str("Each") or "",
			InitCommand=function(self) self:y(26):diffuse(color("#AAAAAA")) end,
		},
		LoadFont(font.." Normal")..{
			Text=option.Price and FormatCoins(option.Price) or "",
			InitCommand=function(self) self:zoom(1.6):maxwidth(card_w/1.7) end,
			RefreshCommand=function(self) self:diffuse(Affordable(option) and Color.White or color("#777777")) end,
		},
		LoadFont(font.." Normal")..{
			InitCommand=function(self) self:y(64):maxwidth(card_w-12) end,
			RefreshCommand=function(self)
				-- once an option has been chosen, its coins are gone, so leave the text as it was
				if finished or GAMESTATE:IsPremiumFreeActive() or not option.Price then return end
				if option.Extra == 0 then
					self:settext(FormatCoins(0, true)):diffuse(color("#5CE087"))
				elseif Affordable(option) then
					self:settext(Str("UsesMore"):format(FormatCoins(option.Extra, true))):diffuse(color("#5CE087"))
				else
					local missing = option.Extra - GAMESTATE:GetCoins()
					self:settext(Str("NeedsMore"):format(FormatCoins(missing, true))):diffuse(color("#FFB13D"))
				end
			end,
		},
	}
end

t[#t+1] = Def.ActorFrame{
	InitCommand=function(self) self:xy(_screen.cx, _screen.cy + card_h/2 + 45) end,
	RefreshCommand=function(self)
		self:stoptweening():linear(0.1):zoom(index==GO_BACK and 1.06 or 0.94)
	end,
	-- the same animations as on ScreenSelectStyle
	LeaveCommand=function(self, params)
		if params.Chosen == GO_BACK then
			self:finishtweening():bouncebegin(0.415):zoom(0)
		else
			self:finishtweening():sleep(0.1):smooth(0.2):diffusealpha(0)
		end
	end,

	-- border and background
	Def.Quad{
		InitCommand=function(self) self:zoomto(146, 38) end,
		RefreshCommand=function(self) self:diffuse(index==GO_BACK and Color.White or color("#444444")) end,
	},
	Def.Quad{ InitCommand=function(self) self:zoomto(140, 32):diffuse(color("#111111")) end },

	LoadFont(font.." Normal")..{
		Text=Str("GoBack"),
		InitCommand=function(self) self:zoom(1.2):maxwidth(105) end,
		RefreshCommand=function(self) self:diffuse(index==GO_BACK and GetCurrentColor(true) or Color.White) end,
	},
}

t[#t+1] = LoadActor( THEME:GetPathS("ScreenSelectMaster", "change") )..{ Name="Change", IsAction=true, SupportPan=false }
t[#t+1] = LoadActor( THEME:GetPathS("common", "start") )..{ Name="Start", IsAction=true, SupportPan=false }
t[#t+1] = LoadActor( THEME:GetPathS("Common", "invalid") )..{ Name="Invalid", IsAction=true, SupportPan=false }

return t
