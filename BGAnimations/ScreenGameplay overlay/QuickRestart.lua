-- Premium Free: when players quit a song early by holding Start, let them choose between quitting
-- and playing it again from the beginning.
--
-- This is part of the "out" and "failed" transitions, because the engine starts one of those
-- (the second one if everybody had already failed) after stopping the song.  A transition only
-- finishes once nothing in it is tweening, so a sleeping actor makes the engine wait for an
-- answer.  Quitting (or no answer) then lets the engine carry on to the results as usual.
-- Restarting backs out of the song instead, so nothing is saved, and loads the same screen again.  That's also
-- how the restart shortcut in event mode works.
--
-- The frame that this is in gets a "QuickRestartAsk" command if there's a question, and
-- "QuickRestartNo" once they choose to quit.
-- ------------------------------------------------------

local seconds_to_answer = 10

local asking, restart, asked_at = false, false, 0
local af
local screen_name = Var "LoadingScreen"

local ShouldAsk = function()
	if not PremiumFreeActive() or PremiumFreeExpired() then return false end
	if GAMESTATE:IsCourseMode() or not STATSMAN:GetCurStageStats():GaveUp() then return false end

	-- Only if the song could still be picked from the wheel.  This follows the engine's rule
	-- (IsSongAllowedByPremiumFree() in GameState.cpp).
	local song = GAMESTATE:GetCurrentSong()
	local grace = clamp(PREFSMAN:GetPreference("PremiumFreeSongGraceSeconds") or 150, 60, 240)
	return song ~= nil and song:MusicLengthSeconds() <= GAMESTATE:GetPremiumFreeSecondsLeft() + grace
end

local Answer = function(play_again)
	if not asking then return end
	asking = false
	SL.Global.InputHandler = nil

	if play_again then
		-- makes "ScreenGameplay in" show the restart count instead of the full intro
		SL.Global.GameplayReloadCheck = true
		SCREENMAN:GetTopScreen():SetPrevScreenName(screen_name):begin_backing_out()
	else
		af:GetParent():playcommand("QuickRestartNo")
	end
end

-- This is called by ScreenSystemLayer overlay.lua.  While it returns true, the engine doesn't get
-- the players' input (it would still judge arrows).
local InputHandler = function(event)
	-- in case something else closed the screen, like the operator menu
	local screen = SCREENMAN:GetTopScreen()
	if not asking or not screen or screen:GetName() ~= screen_name then
		asking = false
		SL.Global.InputHandler = nil
		return false
	end

	local button = event.GameButton
	if not event.PlayerNumber or button == "Operator" or button == "Coin" then return false end
	if event.type ~= "InputEventType_FirstPress" or not GAMESTATE:IsHumanPlayer(event.PlayerNumber) then return true end

	if button == "MenuLeft" or button == "MenuRight" then
		if restart ~= (button == "MenuRight") then
			restart = not restart
			af:GetChild("Change"):play()
			af:playcommand("Refresh")
		end
	-- Don't let a press that was meant for something else answer the question.
	elseif GetTimeSinceStart() - asked_at < 0.5 then
		return true
	elseif button == "Start" then
		af:GetChild("Start"):play()
		Answer(restart)
	elseif button == "Back" then
		Answer(false)
	end
	return true
end

local w, h, header_h = 460, 156, 38
local accent = GetCurrentColor(true)

local Choice = function(is_restart, x)
	local name = is_restart and "QuickRestart" or "QuickRestartQuit"

	return Def.ActorFrame{
		InitCommand=function(self) self:xy(x, header_h/2) end,
		-- the selected one is slightly larger
		RefreshCommand=function(self)
			self:stoptweening():decelerate(0.1):zoom(restart == is_restart and 1.03 or 0.97)
		end,

		-- border
		Def.Quad{
			InitCommand=function(self) self:zoomto(210, 86) end,
			RefreshCommand=function(self) self:diffuse(restart == is_restart and Color.White or color("#3c464e")) end
		},
		Def.Quad{
			InitCommand=function(self) self:zoomto(206, 82) end,
			RefreshCommand=function(self)
				if restart == is_restart then
					self:diffuse(accent):diffusebottomedge({accent[1]*0.7, accent[2]*0.7, accent[3]*0.7, 1})
				else
					self:diffuse(color("#20272c"))
				end
			end
		},
		LoadFont("Common Normal")..{
			Text=THEME:GetString("ScreenGameplay", name),
			InitCommand=function(self) self:y(-10):zoom(1.2):maxwidth(190/1.2) end,
			RefreshCommand=function(self) self:diffuse(restart == is_restart and Color.Black or color("#8f9aa1")) end
		},
		LoadFont("Common Normal")..{
			Text=THEME:GetString("ScreenGameplay", name.."Info"),
			InitCommand=function(self) self:y(17):zoom(0.75):maxwidth(190/0.75) end,
			RefreshCommand=function(self) self:diffuse(restart == is_restart and Color.Black or color("#8f9aa1")) end
		}
	}
end

return Def.ActorFrame{
	InitCommand=function(self)
		af = self
		self:visible(false)
	end,
	StartTransitioningCommand=function(self)
		if not ShouldAsk() then return end

		asking, restart, asked_at = true, false, GetTimeSinceStart()
		SL.Global.InputHandler = InputHandler
		self:visible(true):playcommand("Refresh")
		self:GetParent():playcommand("QuickRestartAsk")
	end,
	QuickRestartNoCommand=function(self) self:visible(false) end,

	-- This keeps the transition from finishing.  It outlasts the question by far, since the
	-- transition mustn't finish while the song is being restarted either.
	Def.Actor{
		QuickRestartAskCommand=function(self) self:sleep(3600) end,
		QuickRestartNoCommand=function(self) self:stoptweening() end
	},

	Def.Quad{
		InitCommand=function(self) self:FullScreen():diffuse(0,0,0,0.6) end
	},

	Def.ActorFrame{
		InitCommand=function(self) self:Center() end,
		QuickRestartAskCommand=function(self) self:zoom(0.9):decelerate(0.15):zoom(1) end,

		-- border and background
		Def.Quad{
			InitCommand=function(self) self:zoomto(w+4, h+4):diffuse(accent) end
		},
		Def.Quad{
			InitCommand=function(self) self:zoomto(w, h):diffuse(color("#0b0f12")) end
		},
		-- title bar
		Def.Quad{
			InitCommand=function(self)
				self:valign(0):y(-h/2):zoomto(w, header_h):diffuse(color("#2a333a")):diffusebottomedge(color("#171d21"))
			end
		},
		Def.Quad{
			InitCommand=function(self) self:y(-h/2 + header_h):zoomto(w, 2):diffuse(accent) end
		},
		LoadFont("Common Bold")..{
			Text=THEME:GetString("ScreenGameplay", "QuickRestartTitle"),
			InitCommand=function(self) self:y(-h/2 + header_h/2):zoom(0.5):maxwidth(320/0.5):shadowlength(1) end
		},

		Choice(false, -112),
		Choice(true, 112),

		-- countdown, which looks like the usual menu timer (see [MenuTimer] in metrics.ini)
		LoadFont("MenuTimer numbers")..{
			InitCommand=function(self) self:halign(1):xy(w/2 - 10, -h/2 + header_h/2 - 3):zoom(WideScale(0.3, 0.365)) end,
			QuickRestartAskCommand=function(self)
				self.seconds = seconds_to_answer
				self:playcommand("Count")
			end,
			CountCommand=function(self)
				if not asking then return end
				self:settext(self.seconds)
				if self.seconds <= 0 then
					Answer(false)
					return
				end
				self.seconds = self.seconds - 1
				self:sleep(1):queuecommand("Count")
			end,
			QuickRestartNoCommand=function(self) self:stoptweening() end
		}
	},

	LoadActor(THEME:GetPathS("ScreenSelectMaster", "change"))..{ Name="Change", IsAction=true },
	LoadActor(THEME:GetPathS("Common", "start"))..{ Name="Start", IsAction=true }
}
