-- Gives players who log in with a GrooveStats QR code a profile on this machine, so that they get
-- the same features as players with a USB drive: grades, lamps, folder stats, favorites, etc.
--
-- There's nothing to choose.  The profile is found from a SHA-256 of their GrooveStats API key, and
-- loads when they leave ScreenGrooveStatsLogin.  A USB drive is always used instead, if there is one.
--
-- The engine only looks for local profiles when it starts, so blank ones are kept ready and handed
-- out to new players.  If there are none left, the player simply plays without a profile.
--
-- Each profile is a folder named /Save/LocalProfiles/QR<number>/.  "QR Player.txt" in there says
-- whose it is.  API keys are never saved in these profiles.

local root = "/Save/LocalProfiles/"
local marker = "QR Player.txt"
local num_spare = 50

local ReadFile = function(path)
	local f = RageFileUtil.CreateRageFile()
	local text
	if f:Open(path, 1) then
		text = f:Read()
		f:Close()
	end
	f:destroy()
	return text
end

local WriteFile = function(path, text)
	local f = RageFileUtil.CreateRageFile()
	local ok = f:Open(path, 2)
	if ok then
		f:Write(text)
		f:Close()
	end
	f:destroy()
	return ok
end

-- owners[fingerprint] = profile ID, and a list of the IDs that are still blank
local owners, spare

local ReadProfiles = function()
	owners, spare = {}, {}
	local ids = PROFILEMAN:GetLocalProfileIDs()
	table.sort(ids)
	for id in ivalues(ids) do
		if id:match("^QR%d+$") then
			-- Don't look at which other files there are.  Casual mode makes the engine save every
			-- local profile, including the blank ones.
			local text = ReadFile(root .. id .. "/" .. marker)
			if text == nil then
				spare[#spare+1] = id
			elseif text:match("^%x+$") and #text == 64 then
				owners[text] = owners[text] or id
			end
			-- (if it's damaged, it belongs to someone, but there's no telling who)
		end
	end
end

-- Called when the game starts.  New blank profiles can be used from the next start.
PrepareQRProfiles = function()
	ReadProfiles()
	local highest = 0
	for name in ivalues(FILEMAN:GetDirListing(root .. "QR*", true, false)) do
		local number = tonumber(name:match("^QR(%d+)$") or "")
		if number then
			highest = math.max(highest, number)
		end
	end
	for i=1, num_spare - #spare do
		local id = ("QR%04d"):format(highest + i)
		WriteFile(root .. id .. "/Editable.ini", ("[Editable]\nDisplayName=%s\nLastUsedHighScoreName=\n"):format(id))
	end
end

local GetProfileID = function(player)
	local fingerprint = GrooveStatsFingerprint(player)
	if not fingerprint then return nil end
	if not owners then ReadProfiles() end
	if owners[fingerprint] then return owners[fingerprint] end

	local id = table.remove(spare, 1)
	if not id then return nil end
	local path = root .. id .. "/" .. marker
	WriteFile(path, fingerprint)
	-- Without this, the player's scores would be lost, so don't use it unless it was really saved.
	if ReadFile(path) ~= fingerprint then return nil end
	owners[fingerprint] = id
	return id
end

-- -----------------------------------------------------------------------

-- Whether the player is using one of these profiles
IsQRProfile = function(player)
	if not PROFILEMAN:IsPersistentProfile(player) or PROFILEMAN:ProfileWasLoadedFromMemoryCard(player) then return false end
	local dir = PROFILEMAN:GetProfileDir(player == PLAYER_1 and "ProfileSlot_Player1" or "ProfileSlot_Player2")
	return dir:match("/LocalProfiles/QR%d+/$") ~= nil
end

-- Load the profiles of everyone who scanned a QR code and doesn't have a USB drive.
LoadQRProfiles = function()
	local old = {}
	for player in ivalues(GAMESTATE:GetHumanPlayers()) do
		if SL[ToEnumShortString(player)].QRLogin and not PROFILEMAN:IsPersistentProfile(player) then
			local id = GetProfileID(player)
			if id then
				local pref = "DefaultLocalProfileID" .. ToEnumShortString(player)
				old[player] = { pref=pref, value=PREFSMAN:GetPreference(pref) }
				PREFSMAN:SetPreference(pref, id)
			end
		end
	end
	if next(old) == nil then return end

	-- This tries the USB drive first.
	GAMESTATE:LoadProfiles()

	for player, o in pairs(old) do
		PREFSMAN:SetPreference(o.pref, o.value)
		local login = SL[ToEnumShortString(player)].QRLogin
		if login and IsQRProfile(player) then
			PROFILEMAN:GetProfile(player):SetDisplayName(login.Username or "")
			-- The engine has just replaced the player's options with those it saved.
			-- GrooveStats may have newer ones.
			ApplyQRPlayerOptions(player, login.PlayerOptions)
			LoadOnlineScores(player)
		end
	end
end
