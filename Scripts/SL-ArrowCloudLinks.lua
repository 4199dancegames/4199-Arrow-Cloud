-- Remembers which Arrow Cloud account belongs to which GrooveStats account on this machine,
-- so that logging in to GrooveStats can log a player in to Arrow Cloud too.
--
-- The file maps a SHA-256 of the GrooveStats API key to an Arrow Cloud API key.  It lives in
-- the Save folder so that it isn't part of the theme.  The Arrow Cloud keys are readable!
--
-- SL[pn].ArrowCloudLink is true while SL[pn].ArrowCloudApiKey came from here rather than from
-- the player's own profile.

local path = "/Save/ArrowCloudLinks.json"
local backup_path = "/Save/ArrowCloudLinks.bak.json"

local ReadFile = function(p)
	if not FILEMAN:DoesFileExist(p) then return nil end
	local f = RageFileUtil:CreateRageFile()
	local text
	if f:Open(p, 1) then
		text = f:Read()
		f:Close()
	end
	f:destroy()
	return text
end

local WriteFile = function(p, text)
	local f = RageFileUtil:CreateRageFile()
	local ok = f:Open(p, 2)
	if ok then
		f:Write(text)
		f:Close()
	end
	f:destroy()
	return ok
end

local Decode = function(text)
	if not text or text == "" then return nil end
	local ok, data = pcall(JsonDecode, text)
	if ok and type(data) == "table" and type(data.Links) == "table" then return data.Links end
	return nil
end

-- If the file is damaged (e.g. the power went out while saving), use the backup.
local LoadLinks = function()
	return Decode(ReadFile(path)) or Decode(ReadFile(backup_path)) or {}
end

local SaveLinks = function(links)
	local old = ReadFile(path)
	if Decode(old) then WriteFile(backup_path, old) end
	return WriteFile(path, JsonEncode({Links=links}))
end

-- Identifies a player who's logged in to GrooveStats without storing their key
GrooveStatsFingerprint = function(player)
	local key = SL[ToEnumShortString(player)].ApiKey
	if not key or key == "" then return nil end
	return (BinaryToHex(CRYPTMAN:SHA256String(key)))
end
local Fingerprint = GrooveStatsFingerprint

-- -----------------------------------------------------------------------

GetArrowCloudLink = function(player)
	local id = Fingerprint(player)
	local key = id and LoadLinks()[id]
	if type(key) ~= "string" or key == "" then return nil end
	return key
end

SaveArrowCloudLink = function(player, ac_key)
	local id = Fingerprint(player)
	if not id or not ac_key or ac_key == "" then return false end
	local links = LoadLinks()
	links[id] = ac_key
	return SaveLinks(links)
end

-- Log the player in with their saved link.  A key from their own profile always wins.
ApplyArrowCloudLink = function(player)
	local pn = ToEnumShortString(player)
	if SL[pn].ArrowCloudApiKey ~= "" then return false end
	local key = GetArrowCloudLink(player)
	if not key then return false end
	SL[pn].ArrowCloudApiKey = key
	SL[pn].ArrowCloudLink = true
	return true
end

-- Forget the saved link, and log the player out if that's what they were logged in with.
RemoveArrowCloudLink = function(player)
	local pn = ToEnumShortString(player)
	local id = Fingerprint(player)
	if id then
		local links = LoadLinks()
		if links[id] then
			links[id] = nil
			SaveLinks(links)
			-- Don't leave the key behind in the backup.
			WriteFile(backup_path, JsonEncode({Links=links}))
		end
	end
	if SL[pn].ArrowCloudLink then
		SL[pn].ArrowCloudApiKey = ""
		SL[pn].ArrowCloudLink = false
	end
end
