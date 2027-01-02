# 4199 Arrow Cloud

A modified version of the [Arrow Cloud](https://github.com/Arrow-Cloud/theme) theme for ITGmania.

**This theme is modified specifically for use at CHQ Arcade.** It's set up for a public cabinet that runs in coin mode, where players log in with a USB drive or a QR code. The changes are made for that setup and may not suit home use or other arcades. It's a personal build, not an official release, and isn't affiliated with Arrow Cloud.

## Features

What this version adds to Arrow Cloud:

### Logging in

 * **QR login for everyone.** Players can log in to GrooveStats and Arrow Cloud with their phone. No USB drive or saved profile is needed
 * **A profile without a USB.** Players who scan get their scores, lamps, folder stats, favorites, name and options back every time they play on this cabinet
 * **One scan for both.** Players can link their Arrow Cloud account to their GrooveStats login. After that, scanning the GrooveStats code on this machine logs them in to both
 * **USB drives on the login screen.** A USB with a GrooveStats key logs its player in without scanning. If it has no key, players can save their login to it
 * **Two players.** Each player gets their own QR code, and a second player can join on the login screen

### Premium Free

Play as many songs as fit in a time limit, instead of a set number of songs.

 * **Three lengths to choose from:** 2 coins for 8 minutes, 3 for 14 or 4 for 21. The operator can change the prices and minutes
 * **Quick restart.** Hold Start during a song to quit it or restart it from the beginning
 * **One final song** if time runs out at song select
 * **Your own word for a coin:** coin, swipe, token or $

### Made for a public cabinet

 * **The continue screen always appears** after a normal or Marathon game. Players can insert coins there to keep playing
 * **Menu timers always move the game on.** Several screens used to get stuck when time ran out
 * **Clearer two-player golf scores,** in the middle of the screen when the density graph is at the top, and always behind the arrows
 * **A tidier doubles screen,** without the parts that don't fit
 * **Named Background Filter levels,** from Dark to Darkestest (fully black)

## Good to know

 * It's based on the [20261026 build](https://assets.arrowcloud.dance/theme/ArrowCloudTheme%2020261026.zip) from arrowcloud.dance and is tested on the ITGmania 1.4.0 beta. That build is newer than the source in Arrow Cloud's repo, so it has its own commit here. Our changes sit on top of it, at the top of the commit list
 * Premium Free needs ITGmania 1.4.0 and is off by default. Its settings are in the operator menu, under **Arcade Options**. Prices are for each player and are only charged in Pay mode
 * To log in to Arrow Cloud, press Left + Right at song select and choose **Login / Re-link**. Guests scan once per game, unless they link their accounts
 * New QR profiles are made when the game starts, so the first start after installing only prepares them. They work from the second start on. Back up the `Save` folder to keep players' scores safe
 * Account links are kept in `Save/ArrowCloudLinks.json`. The Arrow Cloud keys in it are readable, so don't share that file

## Changelog

Changes are listed on the day they were added, oldest first.

### 2026-12-28

 * Started from Arrow Cloud's 20261026 build
 * GrooveStats QR login
    * Appears on the first credit after starting the game
    * Moves on when the menu timer runs out
    * A second player can join on this screen if there are enough credits, and gets their own QR code
    * The login is kept when a local or USB profile loads after it
    * A quick double press of Start doesn't skip the code
 * Arrow Cloud login works for guests
    * Players without a profile can use **Login / Re-link** in the sort menu
    * A guest's key is only kept in memory and is cleared when their game ends. If the internet drops, their unsent score is lost
    * Players with a USB or local profile still have their key saved to it
 * Arrow Cloud accounts can be linked to GrooveStats accounts
    * After logging in to Arrow Cloud, players who scanned the GrooveStats QR code are asked whether to link the two
    * From then on, logging in to GrooveStats on this machine logs them in to Arrow Cloud too
    * **Unlink** in the sort menu forgets the link
    * An Arrow Cloud key on a USB or local profile is used instead of the link
 * The play mode screen moves on when the menu timer runs out, instead of getting stuck
 * Song select starts a random song when the menu timer runs out on a pack, instead of getting stuck
 * Marathon mode returns to the title screen when no courses are installed, instead of crashing
 * A profile whose settings file is missing this theme's section no longer causes an error

### 2026-12-29

 * USB drives are read on the GrooveStats login screen
    * Players whose USB has a GrooveStats key are logged in without scanning
    * After scanning, players whose USB has no key are asked whether to save the login to it. An existing key is never replaced
    * GrooveStats and Arrow Cloud keys that were put on a USB before it had a game profile are no longer erased
 * Arrow Cloud login screen
    * The song wheel ignores all input while it's open
    * Start closes it, and closing it no longer leaves song select locked
    * The login status text is larger
    * Choosing whether to link accounts plays the menu sound
 * **Unlink** is split into **Unlink P1** and **Unlink P2**
 * Modifiers menu
    * **Background Filter** has named levels, like Simply Love: Off, Dark, Darker, Darkest and Darkestest (fully black)
    * **NoteField Offset X** and **NoteField Offset Y** moved to the advanced modifiers page
    * **Spacing** moved to the uncommon modifiers page
 * The Monochrome error bar has its backing again when the Background Filter is off

### 2026-12-30

 * Premium Free, ported from [Simply Love's beta](https://github.com/Simply-Love/Simply-Love-SM5) (by dando92)
    * It's chosen on the same screen as Marathon. The time left is shown at the top of song select, and if it runs out there, players still get one final song
    * Players choose one of three lengths, each with its own price. The credit already paid counts towards it, and more coins can be inserted on that screen
    * If the menu timer runs out while choosing, no extra coins are taken
    * The prices and minutes are set in **Arcade Options**
    * Song select leaves out "Final Stage" and "Counts as 2 rounds" in this mode
    * A sort with no songs in it goes back to the pack list
 * The continue screen always appears after a normal or Marathon game, if continues are allowed
    * It used to be skipped when there weren't enough credits left, and always after Marathon
    * It shows what's missing, and players can insert coins there. If its timer runs out, the game ends and no coins are taken
    * There is no continue after Premium Free
 * Results screens
    * No longer stay dark if the menu timer ran out while Arrow Cloud's results picture was open
    * A results picture that arrives late is ignored. It used to lock the inputs at song select and could leave the song wheel scrolling
 * In two-player golf, the scores and strokes are in the middle of the screen when the density graph is at the top, instead of over the graph
 * Fixed script errors when changing the graph on the results screen in doubles or Marathon, failing at certain points in a Marathon, and pressing left or right on the start icon in Casual

### 2026-12-31

 * Premium Free prices
    * Prices are a number of coins instead of dollars. **Coin Name** in Arcade Options sets what a coin is called on screen: coin, swipe, token or $
    * A second player who joins at song select pays the same price as the first
    * The menu music keeps playing on the price screen, and the confirm sound is no longer cut off
    * **Go Back** has a box around it
    * The minutes are shown above the price, in larger text
    * An option that's already paid for says "0 more coins"
    * The chosen option shrinks away and the others fade out, like on the style select screen. This and the confirm sound now also happen when the menu timer runs out
 * Quick restart in Premium Free
    * Holding Start during a song opens a window with **Quit song** and **Restart from beginning**. If nobody chooses within 10 seconds, the song ends
    * The clock keeps running. The window isn't shown once time is up, or if the song no longer fits in the time left
    * **Premium Free Quick Restart** in Arcade Options turns it off
 * Golf scores
    * Smaller in two-player games, so that long scores don't touch
    * Only a player whose density graph is at the top gets their score in the middle
    * Arrows are drawn on top of the golf score, strokes and par
 * Doubles
    * The pack banner, chart description, step statistics extra and peak NPS/eBPM are left out, since there's no room for them
    * The judgment counts and times are further from a vertical life bar, and the event text is higher
 * When the menu timer runs out on a pack at song select, the random song comes from that pack instead of from every pack. For a folder of packs, it comes from one of the packs in it
 * The golf par shows on the song wheel straight away, also when returning from the results screen
 * Subtractive scoring
    * It's remembered by GrooveStats for players who log in with a QR code
    * With the default color, it's white for the ITG score and blue for the EX score, like the scores elsewhere
 * The cabinet's small, regular lag spikes came from ITGmania looking for new controllers every 500 frames. The theme can't change that, so the cabinet uses [its own build of ITGmania](https://github.com/4199dancegames/itgmania/tree/chq-arcade) without that check

### 2027-01-01

 * Players who log in with a QR code get a profile on this cabinet, which loads by itself when they scan
    * Their grades, lamps, folder stats, ITL scores, favorites, name entry, last song and options are kept for next time
    * A USB drive is always used instead, if there is one
    * The profiles are in `Save/LocalProfiles`, in folders that start with QR. They never contain API keys
 * Online scores for QR players on the song wheel, in folder stats and as their personal best
    * Arrow Cloud scores arrive in bulk after logging in, for players who have linked their accounts
    * GrooveStats scores are added as players browse, and are remembered
    * Full combos are worked out from the judgments in each score
 * The QR login screen now says "Logged in via USB" when a USB drive has a GrooveStats login
 * Fixed a crash when a player changed to Casual with a hard song highlighted, and then let the timer run out
 * **Subtractive scoring** is now three choices under Mini Indicator: **Subtractive ITG** (white), **Subtractive EX** (blue) and **Subtractive H.EX** (pink)
    * They work whichever score is displayed, and always keep their own color
 * QR players get all of their options back the next time they play, including the ones GrooveStats can't store
    * They're kept in `Save/QR Players`, without any API keys
    * If the player has changed their options on another machine since, the ones that GrooveStats stores are taken from there
 * ITL points, EX score and rank show on the song wheel as soon as a score arrives from GrooveStats. They used to stay blank until you scrolled away and back

## About the original theme

The rest of this readme comes from Arrow Cloud.

# Arrow Cloud Theme

An ITGmania theme. This is a fork of a fork: [Simply Love](https://github.com/Simply-Love/Simply-Love-SM5) →
[Zmod](https://github.com/zarzob/Simply-Love-SM5) (Zarzob/Zankoku's quality-of-life fork of Simply Love) →
**Arrow Cloud** (this repo), which layers the [Arrow Cloud](https://arrowcloud.dance) online-score service on top
of Zmod.

Only for ITGmania. Use the `itgmania-release` branch.

## What Arrow Cloud adds

Arrow Cloud is this fork's own cloud leaderboard/login service (the product, at arrowcloud.dance; the API at
api.arrowcloud.dance). Everything below is specific to this fork and lives mainly in `Modules/ArrowCloud.lua`
(~3,400 lines) and `Scripts/SL-Helpers-ArrowCloud.lua`, hooked into the theme via the `Modules/` system described
in `Modules/README.md`.

### Login

Login is device-code style, done from Select Music rather than a dedicated login screen:

- A modal ("ACLoginModal") walks each joined player through checking their saved API key
  (`Save/[profile]/ArrowCloud.ini`) against `/auth-check`, or starting a fresh device-login flow
  (`/device-login/start` → poll `/device-login/poll`) that renders a QR code for the player to scan and approve
  on their phone.
- Retry/backoff is built in (`self.backoffs = {3, 5, 8}`) for players whose check fails or times out.
- A compact "✔ Arrow Cloud" / "❌ Arrow Cloud" connection indicator sits top-right on the Title Menu
  (`moduleRegistration["ScreenTitleMenu"]`), doing an unauthenticated hit against the API root so operators can
  tell at a glance whether the machine can reach the service. If the host isn't allowed
  (`HttpAllowHosts` in `Preferences.ini`), it surfaces that directly: `Add "*.arrowcloud.dance" to HttpAllowHosts`.

### Cloud leaderboards

- `BGAnimations/ScreenSelectMusic overlay/ACLeaderboard.lua` — a leaderboard overlay reachable from the Sort Menu
  (`ArrowCloud → ACLeaderboard`, alongside the existing GrooveStats entry), fetching
  `GET /v1/chart/{hash}/leaderboards`. Modeled after Simply Love's own `Leaderboard.lua` but talks to the Arrow
  Cloud API directly rather than through GrooveStats' request plumbing. Score entries are color-coded by type
  (white = ITG, blue = EX, pink = H.EX) with self/rival highlighting.
- The Select Music scorebox (`PerPlayer/Scorebox.lua`) fires an independent Arrow Cloud request
  (`willDoArrowCloud`) alongside — not instead of — the existing GrooveStats request, gated on a valid
  `ArrowCloudApiKey` and chart hash. The box appears as soon as *either* service responds (it doesn't wait for
  both), and rotates through whichever leaderboard types actually have data (GrooveStats ITG/EX, RPG/ITL event
  boards, Arrow Cloud ITG/EX/HardEX) in the order they genuinely became available — tracked via an
  append-only `styleOrder` list that response handlers only ever add to, never overwrite, so a slow GrooveStats
  response can't yank the display away from Arrow Cloud data that's already showing. GrooveStats is typically
  much slower to respond than Arrow Cloud; while it's still in flight the GrooveStats logo keeps its loading
  glow rather than settling as if it had come back empty.
- Linking a fresh Arrow Cloud account (via the QR/device-login flow) immediately refreshes the in-memory API
  key and re-checks the scorebox, so a newly-linked profile doesn't need a song reselect or profile reload
  before its leaderboard shows up.

### Score submission

Hooked into `ScreenEvaluationStage` (regular songs) and `ScreenEvaluationNonstop` (fixed, non-autogen,
non-endless courses only):

- `ArrowCloud.isEligible(player, opts)` runs the same category of sanity checks GrooveStats does before allowing
  a submission — game is `dance`, style isn't `solo`, not course mode (unless explicitly overridden for the
  Nonstop path), `GameMode == "ITG"`, `LifeDifficultyScale <= 1`, music rate between 0.10x–10.00x, no
  note-removal/note-addition mods active, fail type is Immediate/ImmediateContinue, human player (or an
  `allowAutoplay` testing override), and `MinTNSToScoreNotes` no more permissive than W3 — each check reported
  individually (`{ id, desc, pass }`) rather than as a single pass/fail.
- On success, `POST /v1/chart/{hash}/play` submits the score; per-player submission state renders inline on the
  Evaluation screen (`ACSubmitP1`/`ACSubmitP2` text, `ACErrorP1`/`ACErrorP2` for failures).
- The engine appears to only actually dispatch one HTTP request at a time, and GrooveStats' own submission
  request (`AutoSubmitScore.lua`) fires from `OnCommand` — earlier than Arrow Cloud's, which fires from the
  module system's `ModuleCommand`. Since GrooveStats can take 10+ seconds while Arrow Cloud is normally
  near-instant, `AutoSubmitScore.lua` deliberately defers its own request dispatch by half a second
  (`self:sleep(0.5):queuecommand("SendGrooveStatsRequest")`) so Arrow Cloud's request always gets to go first.
- **Offline queueing**: a failed submission is appended to a per-profile JSONL file (one JSON object per line,
  capped at 50 entries) and retried automatically next time a score is submitted successfully — entries are
  processed from the front of the file one at a time, since each successful removal shifts the remaining line
  indices. A small pending-count badge (`ACPendingP1`/`ACPendingP2`) shows how many scores are queued, with a
  "(FULL)" suffix at capacity.
- **Result images**: a `200` response body may include a `resultImages` array of image URLs (usually just one —
  e.g. a pack-leaderboard placement card). When present, each image is downloaded via
  `NETWORK:HttpRequest{ downloadFile = ... }` into the engine's `/Downloads/` sandbox as
  `ArrowCloud_<P1|P2>_Result<n>.<ext>`, overwriting whatever was saved for that slot on the previous submission,
  then shown in a dismissible modal (`createACResultImageDialogActor`) with left/right paging when there's more
  than one image. A `204` response has no body and shows nothing. P1 and P2 each get their own independent
  dialog instance (`P1ACDialog`/`P2ACDialog`), positioned on that player's half of the screen in versus mode —
  one player dismissing their dialog doesn't affect the other's.

### Hard EX Score

An Arrow Cloud-original scoring display (not from Zmod or mainline Simply Love): `PerPlayer/ScoreHardEx.lua`, plus
marquee behavior in the Evaluation screen's `JudgmentLabels.lua`/`JudgmentNumbers.lua` that alternates between the
normal ITG/EX score and a pink "H.EX" (Hard EX) score when both `ShowExScore` and `ShowHardEXScore` player options
are enabled.

### Operator/player-facing config

- `SL.ArrowCloud` (`Scripts/SL_Init.lua`) holds the live config — `Enabled`, `BaseURL`
  (`https://api.arrowcloud.dance`), `RequestTimeout`, and a local `LogPath` for response logging. It's explicitly
  preserved across `InitializeSimplyLove()` re-inits (see the comment in `SL_Init.lua`) — a bare `SL = {...}`
  reassignment there would silently drop it.
- `[ScreenArrowCloudOptions]` in `metrics.ini` exposes a `HideGrooveStats` operator/player preference (defined in
  `Scripts/99 SL-ThemePrefs.lua`) for players who want the GrooveStats UI out of the way in favor of Arrow Cloud.
- Dropping `Other/GrooveStats_UAT.txt` still redirects *GrooveStats* traffic to a local mock — that mechanism is
  inherited from upstream and doesn't affect Arrow Cloud's own requests, which always go to `SL.ArrowCloud.BaseURL`.

### API surface used by this theme

| Endpoint | Purpose |
|---|---|
| `GET /auth-check` | Validate a saved API key |
| `POST /device-login/start` | Begin a QR/device-code login |
| `POST /device-login/poll` | Poll for login approval |
| `GET /v1/chart/{hash}/leaderboards` | Fetch a chart's Arrow Cloud leaderboard |
| `POST /v1/chart/{hash}/play` | Submit a score |
| `GET /` | Unauthenticated health check (Title Menu connection indicator) |

`example-leaderboards-response.json` and `example-submission-response.json` (repo root) are captured example
payloads for the leaderboards and submission endpoints, useful when working on the parsing/rendering code without
hitting the live API.

## Inherited from Zmod / Simply Love

This fork carries forward Zmod's quality-of-life feature set on top of mainline Simply Love — event-specific
(ITL/SRPG) leaderboards and progress panes, GrooveStats-integrated Scorebox and Step Statistics, Hard/held-miss
judgment support, per-foot/per-arrow scatterplots, configurable theme fonts, BoogieStats integration, ghost data,
ITGmania's Online Lobbies (multiplayer), Routine/Couples mode, NoteSkin Variants, and more. See
`Modules/README.md` for how third-party/isolated screen hooks like Arrow Cloud's plug in without editing core
theme files, and `CLAUDE.md` for repository layout and the local dev/test workflow.

# Credits

Zmod (the base this fork builds on) is worked on by Zarzob and Zankoku. Contact them on Discord at `zarzob` or
`zankoku`, or via [Zarzob's Discord server](https://discord.gg/zarzob).

## Additional Contributors

  * sorae
  * MegaSphere
  * @florczakraf
  * @HURG-IIDX
