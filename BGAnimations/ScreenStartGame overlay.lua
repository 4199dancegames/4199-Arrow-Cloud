-- A pass-through screen between the title screens and the first "real" screen of a game.
-- See the comment above [ScreenStartGame] in metrics.ini for why it exists.
--
-- If we're still waiting to hear whether GrooveStats is available, hold here briefly,
-- because Branch.AfterSelectProfile() needs the answer to offer QR login.
-- The limit is measured from when the request was sent, so there's no wait at all if
-- the reply has already arrived, and an unreachable server can't hold up the game.
local max_wait = 5

local ShouldWait = function()
	local sent_at = SL.GrooveStats.SessionRequestTime
	return sent_at ~= nil
		and not SL.GrooveStats.IsConnected
		and ThemePrefs.Get("EnableGrooveStats")
		and ThemePrefs.Get("QRLogin") ~= "Never"
		and GetTimeSinceStart() - sent_at < max_wait
end

return Def.Actor{
	InitCommand=function(self) self:queuecommand("Continue") end,
	ContinueCommand=function(self)
		if ShouldWait() then
			self:sleep(0.1):queuecommand("Continue")
		else
			SCREENMAN:GetTopScreen():StartTransitioningScreen("SM_GoToNextScreen")
		end
	end
}
