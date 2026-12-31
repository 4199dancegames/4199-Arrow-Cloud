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
-- the operator menu, under Arcade Options.  Money is in cents, to avoid rounding errors.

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
--   Price   = the price for each credit that was paid (i.e. usually for each player)
--   Extra   = how many more coins it takes, for everyone together
-- Price is nil and Extra is 0 when the machine isn't in Pay mode.
PremiumFreeOptions = function()
	local pay = GAMESTATE:GetCoinMode() == "CoinMode_Pay"
	local coin_value = ThemePrefs.Get("PremiumFreeCoinValue")
	local coins_per_credit = PREFSMAN:GetPreference("CoinsPerCredit")
	local options = {}

	for i=1,3 do
		local option = { Minutes=ThemePrefs.Get("PremiumFreeMinutes"..i), Extra=0 }
		if pay then
			-- A price that isn't a whole number of coins is rounded up, and nothing can cost
			-- less than the credit that has already been paid.
			local coins = math.max(math.ceil(ThemePrefs.Get("PremiumFreePrice"..i) / coin_value), coins_per_credit)
			option.Price = coins * coin_value
			option.Extra = (coins - coins_per_credit) * CreditsForCurrentPlayers()
		end
		options[i] = option
	end
	return options, CreditsForCurrentPlayers()
end

PremiumFreeFormatMoney = function(cents)
	if cents % 100 == 0 then return ("$%d"):format(cents/100) end
	return ("$%.2f"):format(cents/100)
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
	return true
end
