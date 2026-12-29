local qrcodeSize = 168
local qrModulePath = THEME:GetPathB("", "_modules/QR Code/SL-QRCode.lua")
local uuid = CRYPTMAN:GenerateRandomUUID():gsub("-", ""):upper()
local ws = nil

local ResetGrooveStatsSettings = function(pn)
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

          if data.playerOptions then
            SetPlayerOptionsJsonFromGroovestats(player, data.playerOptions)
          end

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
          ApplyArrowCloudLink(player)
          MESSAGEMAN:Broadcast("SetCreditsText", {pn=pn, username=username})
          MESSAGEMAN:Broadcast("HideQr", {pn=pn, username=username})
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
  if finished or screen:IsTransitioning() then return end
  finished = true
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
    elseif shown_at[player] and GetTimeSinceStart() - shown_at[player] > min_time_shown then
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
  -- Move on when the MenuTimer runs out.
  ListenCommand=function(self)
    if finished then return end
    if SCREENMAN:GetTopScreen():GetChild("Timer"):GetSeconds() <= 0 then
      Finish()
    else
      self:sleep(0.25):queuecommand("Listen")
    end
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

local boxWidth = 200
local boxHeight = 200
local border = 2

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
      Text=SL[pn].ApiKey and THEME:GetString("ScreenSelectProfile", "ProfileConnected") or "",
      InitCommand=function(self)
        if ThemePrefs.RainbowMode then
          self:diffuse(Color.Black)
        end
      end,
      HideQrMessageCommand=function(self, params)
        if params.pn == pn then
          WriteGrooveStatsIni(player)
          self:settext(params.username .. '\nLogged in!' .. (SL[pn].ArrowCloudLink and '\n\n+ Arrow Cloud' or ''))
        end
      end,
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
      HideQrMessageCommand=function(self, params)
        if params.pn == pn then
          self:visible(false)
        end
      end
    }
  end

  af[#af+1] = childAf
end

return af
