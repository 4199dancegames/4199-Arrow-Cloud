# 4199 Arrow Cloud

A modified version of the [Arrow Cloud](https://github.com/Arrow-Cloud/theme) theme for ITGmania.

**This theme is modified specifically for use at CHQ Arcade.** It's set up for a public cabinet that runs in coin mode, where players log in with a USB drive or a QR code. The changes are made for that setup and may not suit home use or other arcades. It's a personal build, not an official release, and isn't affiliated with Arrow Cloud.

It's based on the [20261026 build](https://assets.arrowcloud.dance/theme/ArrowCloudTheme%2020261026.zip) from arrowcloud.dance and is tested on the ITGmania 1.4.0 beta. That build is newer than the source in Arrow Cloud's repo, so it has its own commit here. Our changes sit on top of it, at the top of the commit list.

## Changelog

Everything that differs from the original Arrow Cloud theme:

 * GrooveStats QR login
    * Appears on the first credit after starting the game
    * Moves on when the menu timer runs out
    * A second player can join on this screen if there are enough credits, and gets their own QR code
    * The login is kept when a local or USB profile loads after it
    * A quick double press of Start doesn't skip the code
    * USB drives are read on this screen. Players whose USB has a GrooveStats key are logged in without scanning
    * After scanning, players whose USB has no key are asked whether to save the login to it. An existing key is never replaced
    * GrooveStats and Arrow Cloud keys that were put on a USB before it had a game profile are no longer erased
 * Arrow Cloud login works for guests
    * Players without a profile can use **Login / Re-link** in the sort menu (Left + Right at song select)
    * A guest's key is only kept in memory and is cleared when their game ends, so they scan once per game
    * Players with a USB or local profile still have their key saved to it
    * If the internet drops, a guest's unsent score is lost
    * Start closes the login screen, and the song wheel ignores all input while it's open
    * The login status text is larger
 * Arrow Cloud accounts can be linked to GrooveStats accounts
    * After logging in to Arrow Cloud, players who scanned the GrooveStats QR code are asked whether to link the two
    * From then on, logging in to GrooveStats on this machine logs them in to Arrow Cloud too
    * **Unlink P1** and **Unlink P2** in the sort menu forget that player's link and log them out
    * An Arrow Cloud key on a USB or local profile is used instead of the link
    * Links are kept in `Save/ArrowCloudLinks.json`. The Arrow Cloud keys in it are readable, so don't share that file
 * Premium Free: play as many songs as fit in a time limit
    * Ported from [Simply Love's beta](https://github.com/Simply-Love/Simply-Love-SM5) (by dando92). It's off by default, and needs ITGmania 1.4.0
    * It's chosen on the same screen as Marathon. The time left is shown at the top of song select, and if it runs out there, players still get one final song
    * Players then choose one of three lengths: 2 coins for 8 minutes, 3 for 14 or 4 for 21. The credit already paid counts towards the price, and more coins can be inserted on that screen
    * The prices and minutes are set in the operator menu, under **Arcade Options**. Prices are a number of coins for each player, and are only charged in Pay mode
    * **Coin Name**, in the same menu, sets what a coin is called on screen: coin, swipe, token or $
    * A second player who joins at song select pays the same price as the first
    * If the menu timer runs out while choosing, no extra coins are taken
    * Holding Start during a song shows a window with **Quit song** and **Restart from beginning**. The clock keeps running, and it isn't offered once time is up or if the song no longer fits. If nobody chooses within 10 seconds, the song ends. **Premium Free Quick Restart** in Arcade Options turns this off
    * Song select leaves out "Final Stage" and "Counts as 2 rounds" in this mode
 * Fixed script errors when changing the graph on the results screen in doubles or Marathon, failing at certain points in a Marathon, and pressing left or right on the start icon in Casual
 * The continue screen always appears after a normal or Marathon game, if continues are allowed
    * It used to be skipped when there weren't enough credits left, and always after Marathon
    * It shows how many coins are missing, and players can insert them there. If its timer runs out, the game ends and no coins are taken
    * There is no continue after Premium Free
 * The play mode screen moves on when the menu timer runs out, instead of getting stuck
 * Song select starts a random song when the menu timer runs out on a pack, instead of getting stuck
 * Marathon mode returns to the title screen when no courses are installed, instead of crashing
 * A profile whose settings file is missing this theme's section no longer causes an error
 * Modifiers menu
    * **Background Filter** has named levels, like Simply Love: Off, Dark, Darker, Darkest and Darkestest (fully black)
    * **NoteField Offset X** and **NoteField Offset Y** are on the advanced modifiers page
    * **Spacing** is on the uncommon modifiers page
 * Results screens
    * No longer stay dark if the menu timer ran out while Arrow Cloud's results picture was open
    * A results picture that arrives late is ignored. It used to lock the inputs at song select and could leave the song wheel scrolling
 * Golf scores
    * In two-player games, players with the density graph at the top get their golf score and strokes in the middle of the screen, instead of over the graph
    * Arrows are drawn on top of the golf score, strokes and par
 * Doubles
    * The pack banner, chart description, step statistics extra and peak NPS/eBPM are left out, since there's no room for them
    * The judgment counts and times are further from a vertical life bar, and the event text is higher
 * The Monochrome error bar has its backing again when the Background Filter is off

Normal readme below.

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
