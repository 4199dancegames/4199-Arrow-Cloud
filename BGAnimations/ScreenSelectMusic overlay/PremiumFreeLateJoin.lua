-- In Premium Free, a second player who joins at song select pays the same price as the first.
-- The engine only charges one credit for joining, so ignore Start on the empty side until there
-- are enough coins for the whole price, then take the rest once that player has joined.

if PremiumFreeExtraToJoin() == 0 or GAMESTATE:GetNumSidesJoined() ~= 1 then return end

local joined = GAMESTATE:GetMasterPlayerNumber()
local empty = OtherPlayer[joined]
local done = false
local af

local Update = function()
	if done then return end
	local screen = SCREENMAN:GetTopScreen()
	-- not while something else is on top, like text entry
	if not screen or screen:GetName() ~= "ScreenSelectMusic" then return end

	-- Menus that open here block both sides, so otherwise do what is done for the other player.
	local block = PremiumFreeCoinsMissingToJoin() > 0 or SCREENMAN:get_input_redirected(joined)
	if SCREENMAN:get_input_redirected(empty) ~= block then
		SCREENMAN:set_input_redirected(empty, block)
	end
end

local input = function(event)
	if done or event.PlayerNumber ~= empty or event.GameButton ~= "Start" or event.type ~= "InputEventType_FirstPress" then return false end
	if SCREENMAN:get_input_redirected(joined) or SCREENMAN:GetTopScreen():IsTransitioning() or not GAMESTATE:PlayersCanJoin() then return false end

	local missing = PremiumFreeCoinsMissingToJoin()
	if missing > 0 then
		af:GetChild("Invalid"):play()
		SM(THEME:GetString("ScreenSelectPremiumFree", "JoinNeedsMore"):format(FormatCoins(missing, true)))
	end
	return false
end

return Def.ActorFrame{
	InitCommand=function(self)
		af = self
		self:SetUpdateFunction(Update)
	end,
	OnCommand=function(self) SCREENMAN:GetTopScreen():AddInputCallback(input) end,
	PlayerJoinedMessageCommand=function(self, params)
		if done or params.Player ~= empty then return end
		done = true
		GAMESTATE:InsertCoin(-math.min(PremiumFreeExtraToJoin(), GAMESTATE:GetCoins()))
	end,

	LoadActor( THEME:GetPathS("Common", "invalid") )..{ Name="Invalid", IsAction=true, SupportPan=false },
}
