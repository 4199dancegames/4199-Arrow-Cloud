-- Remembers the options of players who log in with a GrooveStats QR code and have no USB drive.
--
-- GrooveStats can store options too, but only the ones on its own list, and only along with a
-- score that it accepts.  So this machine keeps all of them in a file for each player in the
-- Save folder.  The file is named after a SHA-256 of the GrooveStats API key and doesn't
-- contain the key itself.
--
-- Players can also change their options on another machine.  "Seen" lists the options that
-- GrooveStats could have for the player because of this machine.  If it sends anything else,
-- that's newer, and replaces what's in the file.

local theme_name = THEME:GetThemeDisplayName()
local max_seen = 10

local GetPath = function(player)
	local id = GrooveStatsFingerprint(player)
	return id and ("/Save/QR Players/" .. id .. ".ini") or nil
end

-- Identifies a set of options from GrooveStats, no matter which order they're in
local GetOptionsId = function(json)
	if type(json) ~= "string" or json == "" then return nil end
	local ok, options = pcall(JsonDecode, json)
	if not ok or type(options) ~= "table" then return nil end
	local list = {}
	for k,v in pairs(options) do
		if type(v) == "number" then v = ("%.4f"):format(v) end
		list[#list+1] = tostring(k) .. "=" .. tostring(v)
	end
	table.sort(list)
	-- The prefix keeps IniFile from reading it as a number.
	return "id" .. BinaryToHex(CRYPTMAN:SHA256String(table.concat(list, ","))):sub(1, 32)
end

local Load = function(player)
	local path = GetPath(player)
	if not path or not FILEMAN:DoesFileExist(path) then return nil end
	local ok, contents = pcall(IniFile.ReadFile, path)
	local options = ok and type(contents) == "table" and contents[theme_name]
	if type(options) ~= "table" or next(options) == nil then return nil end
	return options, type(contents.GrooveStats) == "table" and tostring(contents.GrooveStats.Seen or "") or ""
end

local AddSeen = function(pn, id)
	if not id then return end
	local seen = SL[pn].QRLogin.Seen
	if seen[#seen] == id then return end
	seen[#seen+1] = id
	if #seen > max_seen then table.remove(seen, 1) end
end

-- -----------------------------------------------------------------------

-- Use the options of a player who just logged in.  json is what GrooveStats has, if anything.
ApplyQRPlayerOptions = function(player, json)
	local pn = ToEnumShortString(player)
	local options, seen = Load(player)
	local id = GetOptionsId(json)

	SL[pn].QRLogin.Seen = {}
	AddSeen(pn, id)

	if not options then
		SetPlayerOptionsJsonFromGroovestats(player, json)
		return
	end

	ApplySavedModifiers(player, options)

	if id and not seen:find(id, 1, true) then
		-- This replaces the engine's options, so put back those that GrooveStats doesn't have.
		local po = GAMESTATE:GetPlayerState(player):GetPlayerOptions("ModsLevel_Preferred")
		local noteskin, flip = po:NoteSkin(), po:Flip()
		SetPlayerOptionsJsonFromGroovestats(player, json)
		po = GAMESTATE:GetPlayerState(player):GetPlayerOptions("ModsLevel_Preferred")
		if JsonDecode(json).NoteSkin == nil then po:NoteSkin(noteskin) end
		po:Flip(flip)
		SL[pn].PlayerOptionsString = GAMESTATE:GetPlayerState(player):GetPlayerOptionsString("ModsLevel_Preferred")
	end
end

-- Called at the start of every song
SaveQRPlayerOptions = function(player)
	local pn = ToEnumShortString(player)
	local login = SL[pn].QRLogin
	-- Anyone with a profile of their own has their options saved there.
	if not login or (PROFILEMAN:IsPersistentProfile(player) and not IsQRProfile(player)) or SL.Global.GameMode == "Casual" then return end
	local path = GetPath(player)
	if not path then return end

	login.Seen = login.Seen or {}
	AddSeen(pn, GetOptionsId(GetPlayerOptionsJsonForGrooveStats(player)))
	IniFile.WriteFile(path, {
		[theme_name] = GetSavableModifiers(player),
		GrooveStats = { Seen = table.concat(login.Seen, " ") },
	})
end
