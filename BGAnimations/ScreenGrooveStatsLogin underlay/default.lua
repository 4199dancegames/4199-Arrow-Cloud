local qrcodeSize = 168
local qrModulePath = THEME:GetPathB("", "_modules/QR Code/SL-QRCode.lua")
local uuid = CRYPTMAN:GenerateRandomUUID():gsub("-", ""):upper()
local ws = nil

local String = function(name) return THEME:GetString("ScreenSelectProfile", name) end

-- What's happening with each player's USB drive while we're here.
--  tried, reading, failed: whether we've read it
--  asking, yes, asked_at:  the question about saving the QR login to it
--  saving, result:         what became of that
local usb = { [PLAYER_1]={}, [PLAYER_2]={} }
-- Who scanned their QR code on this screen.
local scanned = {}

local HasUSB = function(player)
  return PROFILEMAN:IsPersistentProfile(player) and PROFILEMAN:ProfileWasLoadedFromMemoryCard(player)
end

-- Reading and saving freeze the game briefly, so they wait for a message to be drawn first.
local Busy = function()
  for u in ivalues({usb[PLAYER_1], usb[PLAYER_2]}) do
    if u.reading or u.saving then return true end
  end
  return false
end

local Asking = function()
  return usb[PLAYER_1].asking or usb[PLAYER_2].asking
end

local Refresh = function() MESSAGEMAN:Broadcast("RefreshLogin") end

-- Ask whether to save the QR login, but only if there's a USB without one.
local MaybeAsk = function(player)
  local pn = ToEnumShortString(player)
  local u = usb[player]
  if u.asked_at or not SL[pn].QRLogin or SL[pn].HasOwnApiKey or not HasUSB(player) then return end
  u.asking, u.yes, u.asked_at = true, true, GetTimeSinceStart()
  -- Make sure there's time to read the question.
  if PREFSMAN:GetPreference("MenuTimer") then
    local timer = SCREENMAN:GetTopScreen():GetChild("Timer")
    if timer:GetSeconds() < 15 then timer:SetSeconds(15):start() end
  end
end

local Answer = function(player, yes)
  local u = usb[player]
  local login = SL[ToEnumShortString(player)].QRLogin
  u.asking = false
  if yes and login then
    login.SaveToProfile = true
    u.saving = true
    MESSAGEMAN:Broadcast("SaveUSB")
  else
    u.result = "NotSavedToUSB"
  end
  Refresh()
end

local ResetGrooveStatsSettings = function(pn)
  -- Leave a profile's own login alone.  (The title screen resets everything anyway.)
  if PROFILEMAN:IsPersistentProfile("PlayerNumber_"..pn) then return end
  SL[pn].ApiKey = ""
  SL[pn].GrooveStatsUsername = ""
  SL[pn].IsPadPlayer = false
  SL[pn].QRLogin = nil
  if SL[pn].ArrowCloudLink then
    SL[pn].ArrowCloudApiKey = ""
    SL[pn].ArrowCloudLink = false
  end
end

ws = NETWORK:WebSocket{
  url="ws://qrlogin.groovestats.com:3000",
  pingInterval=15,
  automaticReconnect=true,
  onMessage=function(msg)
    local msgType = ToEnumShortString(msg.type)
    if msgType == "Open" then
      local data = {
        event = "uuid",
        data = {
          uuid = uuid,
        }
      }

      -- Send the UUID to the server so it can track the machine.
      ws:Send(JsonEncode(data))
    elseif msgType == "Message" then
      local resp = JsonDecode(msg.data)

      if resp.event == "apiKey" then
        local data = resp.data
        if data.uuid == uuid then
          local apiKey = data.apiKey
          local username = data.username
          local side = data.side
          local pn = (side == 1) and "P1" or "P2"
          local player = (side == 1) and PLAYER_1 or PLAYER_2

          -- A login on the player's USB is used instead of a scanned one.
          if SL[pn].HasOwnApiKey and HasUSB(player) then return end

          SL[pn].ApiKey = apiKey
          SL[pn].GrooveStatsUsername = username
          -- If they're QR code logging in, let's assume they're a pad player.
          SL[pn].IsPadPlayer = true
          -- Local and USB profiles can load after this screen, which resets SL[pn].
          -- Remember the login so that LoadProfileCustom() can put it back.
          SL[pn].QRLogin = {
            ApiKey = apiKey,
            Username = username,
            PlayerOptions = data.playerOptions,
          }
          if not SL[pn].HasOwnOptions then
            ApplyQRPlayerOptions(player, data.playerOptions)
          end
          ApplyArrowCloudLink(player)
          MESSAGEMAN:Broadcast("SetCreditsText", {pn=pn, username=username})
          scanned[player] = username
          -- Local profiles always keep the login.  For a USB, ask first.
          if PROFILEMAN:IsPersistentProfile(player) and not HasUSB(player) and not IsQRProfile(player) then
            WriteGrooveStatsIni(player)
          end
          MaybeAsk(player)
          Refresh()
        end
      end
    end
  end,
}

local finished = false
-- When each player's QR code appeared.  Start is ignored briefly after that, so that a
-- double press on the title screen (or while joining here) doesn't skip the code.
local shown_at = {}
local min_time_shown = 1

local Finish = function()
  local screen = SCREENMAN:GetTopScreen()
  if finished or screen:IsTransitioning() or Busy() then return end
  finished = true
  LoadQRProfiles()
  screen:StartTransitioningScreen("SM_GoToNextScreen")
end

-- Whether someone could join now, using the same rules as ScreenSelectProfile.
local CanJoin = function()
  local style = ThemePrefs.Get("PreferredStyle")
  -- PreferredStyle only applies outside of Pay mode; see SL-Branches.lua
  if GAMESTATE:GetCoinMode() ~= "CoinMode_Pay" and (style == "single" or style == "double") then
    return false
  end
  return GAMESTATE:EnoughCreditsToJoin()
end

local Join = function(player)
  -- Get the cost first, since joining can change it.
  local coins = GAMESTATE:GetCoinsNeededToJoin()
  GAMESTATE:JoinPlayer(player)
  if not GAMESTATE:IsHumanPlayer(player) then return false end
  if coins > 0 then GAMESTATE:InsertCoin(-coins) end

  shown_at[player] = GetTimeSinceStart()
  -- Give the new player the full amount of time to scan their code.
  -- (start it too, because it pauses itself on reaching 0)
  if PREFSMAN:GetPreference("MenuTimer") then
    SCREENMAN:GetTopScreen():GetChild("Timer"):SetSeconds(SL.Global.MenuTimer.ScreenGrooveStatsLogin):start()
  end
  return true
end

local InputHandler = function(event)
  if not event.PlayerNumber or not event.button then return false end
  if event.type ~= "InputEventType_FirstPress" then return false end
  if finished or SCREENMAN:GetTopScreen():IsTransitioning() then return false end
  if Busy() then return false end

  local u = usb[event.PlayerNumber]
  if u.asking then
    local button = event.GameButton
    if button == "MenuLeft" or button == "MenuRight" then
      local yes = button == "MenuLeft"
      if yes ~= u.yes then
        u.yes = yes
        MESSAGEMAN:Broadcast("LoginChoiceChanged")
        Refresh()
      end
    -- Don't let a press that was meant for something else answer the question.
    elseif GetTimeSinceStart() - u.asked_at < 1 then
      return false
    elseif button == "Start" then
      MESSAGEMAN:Broadcast("LoginAnswered")
      Answer(event.PlayerNumber, u.yes)
    elseif button == "Back" then
      Answer(event.PlayerNumber, false)
    end
    return false
  end

  if event.GameButton == "Back" then
    finished = true
    SCREENMAN:GetTopScreen():Cancel()

  elseif event.GameButton == "Start" then
    local player = event.PlayerNumber
    if not GAMESTATE:IsHumanPlayer(player) then
      if CanJoin() and Join(player) then
        MESSAGEMAN:Broadcast("QRLoginJoined")
      else
        MESSAGEMAN:Broadcast("QRLoginJoinRefused")
      end
    elseif not Asking() and shown_at[player] and GetTimeSinceStart() - shown_at[player] > min_time_shown then
      Finish()
    end
  end
  return false
end

local af = Def.ActorFrame{
  InitCommand=function(self) self:Center() end,
  OnCommand=function(self)
    for player in ivalues(GAMESTATE:GetHumanPlayers()) do
      shown_at[player] = GetTimeSinceStart()
    end
    SCREENMAN:GetTopScreen():AddInputCallback(InputHandler)
    if PREFSMAN:GetPreference("MenuTimer") then
      self:queuecommand("Listen")
    end
  end,
  -- Move on when the MenuTimer runs out.  Not answering the question means no.
  ListenCommand=function(self)
    if finished then return end
    if SCREENMAN:GetTopScreen():GetChild("Timer"):GetSeconds() <= 0 then
      for player in ivalues(PlayerNumber) do
        if usb[player].asking then Answer(player, false) end
      end
      Finish()
    end
    -- (Finish() waits while a USB is being used)
    if not finished then self:sleep(0.25):queuecommand("Listen") end
  end,
  CancelCommand=function(self)
    ResetGrooveStatsSettings("P1")
    ResetGrooveStatsSettings("P2")
    ws:Close()
  end,
  OffCommand=function(self)
    ws:Close()
  end,

  LoadFont("Common Normal")..{
    Text=THEME:GetString("ScreenSelectProfile", "LoginInstructions"),
    InitCommand=function(self)
      self:y(-150)
      if ThemePrefs.Get("RainbowMode") then
        self:diffuse(Color.Black)
      end
    end,
  },
  LoadFont("Common Normal")..{
    Text=THEME:GetString("ScreenSelectProfile", "VisitWebsite"),
    InitCommand=function(self)
      self:y(-120)
      if ThemePrefs.Get("RainbowMode") then
        self:diffuse(Color.Black)
      end
    end,
  },

  LoadFont("Common Bold")..{
    Text=THEME:GetString("ScreenEvaluation", "PressStartToContinue"),
    InitCommand=function(self)
      self:zoom(0.55):y(150):shadowlength(1)
    end,
  },
}

af[#af+1] = LoadActor(THEME:GetPathS("Common", "start"))..{
  IsAction=true,
  QRLoginJoinedMessageCommand=function(self) self:play() end,
}
af[#af+1] = LoadActor(THEME:GetPathS("Common", "invalid"))..{
  IsAction=true,
  QRLoginJoinRefusedMessageCommand=function(self) self:play() end,
}

af[#af+1] = LoadActor(THEME:GetPathS("ScreenSelectMaster", "change"))..{
  IsAction=true,
  LoginChoiceChangedMessageCommand=function(self) self:play() end,
}
af[#af+1] = LoadActor(THEME:GetPathS("Common", "start"))..{
  IsAction=true,
  LoginAnsweredMessageCommand=function(self) self:play() end,
}

-- Read USB drives as they become ready.  ScreenProfileLoad would do it later, and still does
-- for any that we miss here.
af[#af+1] = Def.Actor{
  OnCommand=function(self) self:queuecommand("Watch") end,
  WatchCommand=function(self)
    if finished then return end
    local found = false
    for player in ivalues(GAMESTATE:GetHumanPlayers()) do
      local u = usb[player]
      local ready = MEMCARDMAN:GetCardState(player) == "MemoryCardState_ready"
      if ready and not u.tried and not PROFILEMAN:IsPersistentProfile(player) then
        u.tried, u.reading, found = true, true, true
      elseif u.failed and not ready then
        -- It was taken out, so try again if it comes back.
        u.tried, u.failed = false, false
        Refresh()
      end
    end
    if found then
      Refresh()
      self:sleep(0.1):queuecommand("Read")
    else
      self:sleep(0.2):queuecommand("Watch")
    end
  end,
  ReadCommand=function(self)
    GAMESTATE:LoadProfiles()
    for player in ivalues(PlayerNumber) do
      local u = usb[player]
      if u.reading then
        u.reading = false
        u.failed = not HasUSB(player)
        MaybeAsk(player)
      end
    end
    Refresh()
    self:queuecommand("Watch")
  end,
}

af[#af+1] = Def.Actor{
  SaveUSBMessageCommand=function(self) self:stoptweening():sleep(0.1):queuecommand("Save") end,
  SaveCommand=function(self)
    GAMESTATE:SaveProfiles()
    for player in ivalues(PlayerNumber) do
      local u = usb[player]
      if u.saving then
        local pn = ToEnumShortString(player)
        u.saving = false
        -- See SaveQRLogin() in SL-PlayerProfiles.lua
        if SL[pn].HasOwnApiKey then
          u.result = "SavedToUSB"
        elseif SL[pn].QRLogin and not SL[pn].QRLogin.SaveToProfile then
          u.result = "USBAlreadyHasLogin"
        else
          u.result = "CouldNotSaveToUSB"
        end
      end
    end
    Refresh()
  end,
}

local boxWidth = 200
local boxHeight = 200
local border = 2

-- One of the two answers to the question about saving the login
local Choice = function(player, yes, text, x)
  return Def.ActorFrame{
    InitCommand=function(self) self:xy(x, 74) end,
    RefreshLoginMessageCommand=function(self)
      local selected = (usb[player].yes == yes)
      self:GetChild("Background"):diffuse(selected and Color.White or color("#333340"))
      self:GetChild("Text"):diffuse(selected and Color.Black or color("#aaaaaa"))
    end,
    Def.Quad{ Name="Background", InitCommand=function(self) self:zoomto(80, 28) end },
    LoadFont("Common Bold")..{ Name="Text", Text=text, InitCommand=function(self) self:zoom(0.45) end },
  }
end

-- Make a box for both players, since the second one can join while we're here.
for player in ivalues(PlayerNumber) do
  local pn = ToEnumShortString(player)

  local childAf = Def.ActorFrame{
    InitCommand=function(self)
      self:x(200 * (player == PLAYER_1 and -1 or 1) ):y(15)
      self:visible(GAMESTATE:IsHumanPlayer(player))
    end,
    PlayerJoinedMessageCommand=function(self, params)
      if params.Player == player then self:visible(true) end
    end,

    -- White box for the border
    Def.Quad {
      InitCommand=function(self) self:zoomto(boxWidth, boxHeight):diffuse(Color.White) end,
    },

    -- Smaller black box for the main body
    Def.Quad {
      InitCommand=function(self) self:zoomto(boxWidth - border, boxHeight - border):diffuse(Color.Black) end,
    },

    LoadFont("Common Normal")..{
      Text=String("ProfileConnected"),
      InitCommand=function(self)
        if ThemePrefs.RainbowMode then
          self:diffuse(Color.Black)
        end
      end,
      RefreshLoginMessageCommand=function(self)
        local u = usb[player]
        local text = String("ProfileConnected")
        if u.reading then
          text = String("ReadingUSB")
        elseif u.saving then
          text = String("SavingToUSB")
        elseif scanned[player] then
          text = scanned[player] .. "\nLogged in!"
        elseif HasUSB(player) and SL[pn].HasOwnApiKey then
          text = SL[pn].GrooveStatsUsername .. "\n" .. String("LoggedInFromUSB")
        end
        if (scanned[player] or HasUSB(player)) and not (u.reading or u.saving) and SL[pn].ArrowCloudApiKey ~= "" then
          text = text .. "\n\n+ Arrow Cloud"
        end
        self:settext(text):visible(not u.asking):y(u.result and -28 or 0)
      end,
    },

    -- Whether the login was saved to the USB
    LoadFont("Common Normal")..{
      InitCommand=function(self) self:y(62):zoom(1.1):maxwidth(170) end,
      RefreshLoginMessageCommand=function(self)
        local result = usb[player].result
        self:settext(result and String(result) or "")
        self:diffuse(result == "SavedToUSB" and color("#33ff33") or result == "CouldNotSaveToUSB" and color("#ff6666") or Color.White)
      end,
    },

    LoadFont("Common Normal")..{
      InitCommand=function(self) self:y(112):zoom(0.8) end,
      RefreshLoginMessageCommand=function(self)
        self:settext(usb[player].failed and String("CouldNotReadUSB") or "")
      end,
    },

    Def.ActorFrame{
      InitCommand=function(self) self:visible(false) end,
      RefreshLoginMessageCommand=function(self)
        self:visible(usb[player].asking or false)
      end,
      LoadFont("Common Normal")..{
        Text=String("SaveToUSB"),
        InitCommand=function(self) self:y(-60):wrapwidthpixels(180) end,
      },
      LoadFont("Common Normal")..{
        Text=String("SaveToUSBExplanation"),
        InitCommand=function(self) self:y(12):zoom(0.72):wrapwidthpixels(250):diffuse(0.8, 0.8, 0.8, 1) end,
      },
      Choice(player, true, "YES", -46),
      Choice(player, false, "NO", 46),
    },
  }

  -- Display a QR code to fetch the API keu if we always want to display the
  -- screen, or if the player doesn't already have an API key saved.
  if ThemePrefs.Get("QRLogin") == "Always" or SL[pn].ApiKey == "" then
    local side = (player == PLAYER_1) and 1 or 2
    local url = ("https://www.groovestats.com/qrlogin.php?UUID=%s&SIDE=%d"):format(uuid, side)

    childAf[#childAf+1] = LoadActor( qrModulePath , {url, qrcodeSize} )..{
      Name="QRCode",
      InitCommand=function(self) self:xy(-84, -84) end,
      RefreshLoginMessageCommand=function(self)
        local u = usb[player]
        self:visible(not (scanned[player] or u.reading or (HasUSB(player) and SL[pn].HasOwnApiKey)))
      end
    }
  end

  af[#af+1] = childAf
end

return af
