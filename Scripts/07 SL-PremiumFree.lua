-- -----------------------------------------------------------------------
-- Premium Free: play as many songs as fit in a time limit.
-- The engine keeps the time (ITGmania 1.4.0 and newer).

PremiumFreeAvailable = function()
	return GAMESTATE.IsPremiumFreeActive ~= nil and ThemePrefs.Get("PremiumFreeAvailable") and SL.Global.GameMode ~= "Casual" and not PREFSMAN:GetPreference("EventMode") and GAMESTATE:GetCoinMode() ~= "CoinMode_Home"
end

PremiumFreeActive = function()
	return PremiumFreeAvailable() and GAMESTATE:IsPremiumFreeActive()
end

PremiumFreeExpired = function()
	return PremiumFreeActive() and GAMESTATE:IsPremiumFreeExpired()
end

PremiumFreeSecondsLeft = function()
	if not PremiumFreeActive() then return 0 end

	return math.max(0, math.ceil(GAMESTATE:GetPremiumFreeSecondsLeft()))
end

-- -----------------------------------------------------------------------
-- ScreenSelectPremiumFree offers three lengths of time at three prices.  They are set in
-- the operator menu, under Arcade Options.  Prices are in coins, whatever those are called.

-- How many credits it takes for the current players to play in the current style.  This is
-- also used by ScreenPlayAgain.  It follows the engine's own rules
-- (GetCreditsRequiredToPlayStyle() in GameCommand.cpp).
CreditsForCurrentPlayers = function()
	if GAMESTATE:GetPremium() == "Premium_2PlayersFor1Credit" then return 1 end
	if GAMESTATE:GetNumSidesJoined() == 2 then return 2 end

	local style = GAMESTATE:GetCurrentStyle()
	if style and style:GetStyleType() == "StyleType_OnePlayerTwoSides" and GAMESTATE:GetPremium() == "Premium_Off" then
		return 2
	end
	return 1
end

-- Returns a table for each option:
--   Minutes = how long it lasts
--   Price   = the price in coins for each credit that was paid (i.e. usually for each player)
--   Extra   = how many more coins it takes, for everyone together
-- Price is nil and Extra is 0 when the machine isn't in Pay mode.
PremiumFreeOptions = function()
	local pay = GAMESTATE:GetCoinMode() == "CoinMode_Pay"
	local coins_per_credit = PREFSMAN:GetPreference("CoinsPerCredit")
	local options = {}

	for i=1,3 do
		local option = { Minutes=ThemePrefs.Get("PremiumFreeMinutes"..i), Extra=0 }
		if pay then
			-- Nothing can cost less than the credit that has already been paid.
			option.Price = math.max(ThemePrefs.Get("PremiumFreePrice"..i), coins_per_credit)
			option.Extra = (option.Price - coins_per_credit) * CreditsForCurrentPlayers()
		end
		options[i] = option
	end
	return options, CreditsForCurrentPlayers()
end

-- What a coin is called on this machine is set in the operator menu: "1 coin", "1 swipe", "$1"...
-- With more=true, this returns "1 more coin", "1 more swipe", "$1 more"...
FormatCoins = function(amount, more, currency)
	currency = currency or ThemePrefs.Get("CoinName")
	local name = currency .. ((amount == 1 or currency == "Dollar") and "" or "s") .. (more and "More" or "")
	return THEME:GetString("CoinNames", name):format(amount)
end

-- Takes the extra coins and starts Premium Free.  Returns false, without taking anything,
-- if there aren't enough coins.
StartPremiumFree = function(option)
	if GAMESTATE:IsPremiumFreeActive() then return false end
	if option.Extra > 0 and GAMESTATE:GetCoins() < option.Extra then return false end

	-- The engine only reads the length from this preference at the moment it starts.
	local minutes = PREFSMAN:GetPreference("PremiumFreeMinutes")
	PREFSMAN:SetPreference("PremiumFreeMinutes", option.Minutes)
	GAMESTATE:ApplyGameCommand("premiumfree")
	PREFSMAN:SetPreference("PremiumFreeMinutes", minutes)

	if not GAMESTATE:IsPremiumFreeActive() then return false end
	if option.Extra > 0 then GAMESTATE:InsertCoin(-option.Extra) end

	-- what a second player has to pay on top of a credit to join later
	SL.Global.PremiumFreeExtraToJoin = 0
	if option.Price and GAMESTATE:GetPremium() ~= "Premium_2PlayersFor1Credit" then
		SL.Global.PremiumFreeExtraToJoin = option.Price - PREFSMAN:GetPreference("CoinsPerCredit")
	end
	return true
end

-- -----------------------------------------------------------------------
-- Joining at song select.  The engine only charges one credit for that, so
-- ScreenSelectMusic overlay/PremiumFreeLateJoin.lua takes care of the rest of the price.

PremiumFreeExtraToJoin = function()
	if not PremiumFreeActive() or GAMESTATE:GetCoinMode() ~= "CoinMode_Pay" then return 0 end
	return SL.Global.PremiumFreeExtraToJoin or 0
end

PremiumFreeCoinsMissingToJoin = function()
	local extra = PremiumFreeExtraToJoin()
	if extra == 0 then return 0 end
	return math.max(0, PREFSMAN:GetPreference("CoinsPerCredit") + extra - GAMESTATE:GetCoins())
end
