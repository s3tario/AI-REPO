# Taskgames

A Roblox party game in the "ridiculous tasks, grumpy judge" genre, set at **the Taskman's house**: a Cape Cod home in small-town America. Contestants play four tasks on their own at the house or off site, all on camera. Then, live in the TV studio (the big red barn), they play the **prize task**, watch everyone's tapes person by person while **the Taskman** awards 5, 4, 3, 2 or 1 points, and finish with a **live final task** on stage. The Taskman's assistant **Pip** keeps watch. Most points wins the crown.

- **174 field tasks** across 18 mechanics, **100 prize tasks** ("bring in the best...", each with a secret board of answers worth 1 to 100) and **6 live final tasks** (see [TASKS.md](TASKS.md), which contains spoilers)
- Some cards have a **clue on the back** (flip the card), some have **notes hidden** under tables, behind the sofa, in the mailbox and so on, and most have **no clues at all**. The card always states the full rules.
- **Wardrobe:** every contestant is put in one of 20 game-designed outfits each episode, on a standard body, so no player avatar (giant bundles, huge accessories, odd animations) can glitch a task. Everyone keeps their own name.
- Any player can volunteer to be the Taskman or Pip. Otherwise an **AI judge** steps in.
- **Parties and private games** with friends; GOLD/STAR leaders can choose roles and tasks.
- **Leaderboards:** lifetime stats, global top-10s (task wins, game wins, points, notes found), a house record and top 10 for every measured task, personal bests, and Wall of Fame boards in the world.
- **Five passes** (VIP, Season Pass, GOLD, STAR, Custom Outfit) and an **Envelope** shop. None affect scoring.
- **Replays:** every field task is filmed. In the studio each contestant's run is replayed with a TV camera, letterbox bars and a REPLAY bug, one person at a time.
- **Real avatars:** the Taskman is a regular Roblox avatar (grey suit, bow tie, mustache) on a leather-and-gold throne, Pip is a human assistant with glasses and a clipboard, and the 20 wardrobe outfits are real catalog clothes and hair.
- **Seats:** tufted wingback armchairs; **GOLD/STAR** owners get a **golden throne**; the **No.1 player on the MOST GAME WINS board** sits in a replica of the Taskman's throne.
- **Higher-quality materials and props:** free PBR material packs (realistic grass, brick, wood, plaster, asphalt, marble) and detailed models for the duck, trophy, gnome, cone, teapot, barrel, crate, watermelon and bucket load at runtime (see [Assets](#assets-textures-and-models)).
- **Decorated house:** real wallpaper in the hall, living room, dining room and study (aligned around windows and doors, with painted wainscoting), gilt-framed public-domain landscapes and Cape Cod lighthouses under brass picture lights, Persian rugs, an antique world map, a kitchen chalkboard, a painted portrait of the Taskman, and a rippling flag out front (`src/server/World/Decor.luau`).
- **Menus in a TV-studio style:** dark felt panels with film grain, brass hairlines and corner brackets, Oswald broadcast headings, oxblood buttons, typewritten task cards on real paper with a wax seal, handwritten notes, a broadcast-style status strip, and a lower third for the Taskman (`src/client/UI/Theme.luau`).
- The world is built in code with Future lighting, golden-hour color grading, bloom, sun rays, glowing light motes and a color-cycling studio light show.
- **Transition screens** cover every teleport: a sunburst episode intro, a color-coded wipe for each task, red "back to the studio" blinds, a time's-up flash with camera shake, and a confetti champion card (`src/client/UI/Transitions.luau`).

## Running it

### Easiest: open the place file

1. Download **`Taskgames.rbxlx`** from this folder. On GitHub, open the file and press the download button.
2. Double-click it, or in Roblox Studio use **File > Open from File**.
3. In the Explorer, select **Lighting** and set **Technology** to **Future**. Optionally, select **Workspace > Terrain** and tick **Decoration** for grass blades.
4. Press **Play**. The house, grounds and studio build themselves when the game starts. They aren't visible in edit mode, only once you press Play.
5. Save it to Roblox with **File > Publish to Roblox**.

After changing code in `src/`, rebuild the file with `python3 tools/build_rbxlx.py`.

### For developers: Rojo live sync

The project also works with [Rojo](https://rojo.space) 7.x (this applies Lighting and Terrain settings automatically):

```sh
rojo serve                                   # live-sync into Studio (Rojo plugin > Connect)
rojo build -o Taskgames.rbxl                 # or build a binary place file
```

Start from an empty Baseplate and delete the default baseplate. `Config.MinContestants = 1`, so you can play solo in Studio. In Studio every gamepass counts as owned (`Config.StudioOwnsAllPasses`), so you can test everything. Use Studio's multi-client test (Test > Clients and Servers) to try the roles properly.

### Before publishing

1. **Gamepasses:** in the Creator Dashboard (your experience > Monetization > Passes), create the five passes listed under [Gamepasses](#gamepasses) at the listed prices. Paste their IDs into `Config.GamePasses` in `src/shared/Config.luau`. A pass left at 0 simply shows "not set up yet".
2. **Game Settings > Security:** turn on *Enable Studio Access to API Services*. Wins are saved with DataStores, and party settings travel with MemoryStore.
3. **Private games** use `TeleportService:ReserveServer`, which only works in a published place. In Studio, starting a party game runs the private episode in the current server instead.
4. Raise `Config.MinContestants` to 2 or more for public servers.

## How an episode works

1. **The lobby is the TV studio.** Players arrive at the back of the studio audience, by the Wall of Fame boards. A 25-second intermission follows.
2. **Casting.** The Taskman and Pip are chosen from players who switched on *Volunteer* in the TASKGAMES menu. Anyone else competes (up to 5; extras watch from the audience). If nobody volunteers, the **AI Taskman** and **AI Pip** take over. Wardrobe puts each contestant in an outfit.
3. **Four field tasks, played solo.** For each one:
   - Contestants are placed around a small table with the **task card** on it, at the house or an off-site area (back field, pond, orchard...). They have 12 seconds to read it before the countdown. **FLIP CARD** shows the back.
   - Contestants play **by themselves**: they can't bump into each other and everyone else fades to a faint ghost. Every run is **filmed**.
   - Hidden notes can be found by looking in the right place ("Look" prompt). A found note can give a tip, a bonus point, the ability to carry more, a score multiplier, or time off.
   - Nobody is told how they did yet. The footage goes to the Taskman.
4. **The prize task, live in the studio.** The Taskman reads out what everyone was asked to "bring in" (for example *"Bring in the best thing to find on a beach."*). Each contestant types what they brought (40 seconds, one answer). Items are revealed seat by seat on the big screen and looked up on the Taskman's secret board: every listed answer is worth 1 to 100. Spelling, plurals and "a/the/my" don't matter; anything not on the board is worth nothing. Highest value wins 5 points. The top of the board is revealed afterwards. 100 questions are in `src/server/PrizeQuestions.luau`.
5. **The tapes.** For each field task: the card is shown again, then **each contestant's replay plays, one person at a time**, followed by their result or entry (drawing, build, writing). After everyone has been shown, the Taskman rates them all.
   - A human Taskman gets a panel with the measured results (or the entries), the AI's suggested points and any flags from Pip. They can change any score from 0 to 5 and type a verdict. If they don't submit within 90 seconds, the AI's suggestions stand. With an AI Taskman, points are awarded automatically.
   - The results screen reveals what was on the back of the card and what the hidden note said.
6. **The live final task** on the studio stage, in front of everyone (a timing button, a sweet jar guess, a quiz or a written answer; `src/server/LiveTasks.luau`), judged on the spot.
7. The contestant with the most points is crowned (the crown stays until the next champion) and gets +1 lifetime Win.

Timings are in `src/shared/Config.luau` (`TasksPerEpisode`, `PrizeSeconds`, `PrizeRevealSeconds`, `ReplaySeconds`...).

### Roles

| Role | How you get it | What you can do |
| --- | --- | --- |
| Taskman | Volunteer in the menu (free), or chosen by a Custom Game leader | Watch any contestant, shout lines (text-filtered), set every score, give the verdict |
| Pip | Volunteer in the menu (free), or chosen by a Custom Game leader | Watch any contestant, flag rule-breakers (the Taskman sees the flags when judging) |
| Contestant | Everyone else (up to 5) | Do the tasks |

### Gamepasses

| Pass | Price | What it does |
| --- | --- | --- |
| VIP | R$400 | Choose your studio seat, custom seat color, 5,000 Envelopes (once), 👑 crown tag in chat |
| Season Pass | R$250 | This season's cool chairs (porch rocker, striped lawn chair, hay bale, beanbag) and cosmetics (propeller beanie, rainbow trail, Golden Pip). Kept after the season ends |
| GOLD PASS | R$1,000 | Everything in VIP, a golden throne in the studio, GOLD tag in chat, gold name |
| STAR PASS | R$5,000 | Everything in GOLD, STAR tag in chat, and unlocks everything forever: every shop item, every season, Custom Outfit, Custom Games |
| Custom Outfit | R$200 | Wear your own avatar's clothes instead of the wardrobe outfit (still on the standard body) |

Passes stack: STAR includes GOLD, GOLD includes VIP, and STAR also includes the Season Pass and Custom Outfit. The prices in `Config.PassInfo` are only for display; set the real prices on the Creator Dashboard.

**Envelopes** are the in-game currency. You earn them by playing (10 per point, +25 per task win, +15 per hidden note, +50 per episode, +200 per episode win; amounts in `Config.EnvelopeRewards`) and spend them in the **SHOP** tab on hats, trails, the Mini Pip pet and the leather recliner. Season items come only with the Season Pass. To start a new season, change `Config.Season` and add items tagged with the new season id.

**Roles** (`Config.Perks`): volunteering as Taskman or Pip is free. Choosing roles and tasks for a private party game needs GOLD (or STAR).

### Wardrobe

There are no characters: everyone plays as themselves. What wardrobe does is dress contestants so avatars behave the same in every task. Each episode, each contestant gets a different outfit from `src/server/Systems/Wardrobe.luau` (Sunday Best, Weekend Plaid, Gig Night, Beach Day, Garden Club, Ranch Hand, White Tie and 13 more).

Dressing replaces the whole avatar description:

- **Standard blocky body and proportions,** so there are no giant, tiny or oddly shaped bodies that clip through props or doorways.
- **No player accessories, layered clothing, emotes or animation packs.**
- **The outfit's catalog shirt, pants, hair and accessories.** Every item is checked by the tests.
- **The player's own skin tone and classic face are kept.**

A "Tonight's contestants" card shows the line-up and each outfit. At the end of the episode everyone gets their own avatar back. Custom Outfit owners keep their own clothes, but still play on the standard body.

## Leaderboards and records

Open the menu's **STATS** tab:

- **My Stats:** game wins, task wins, lifetime points, tasks played, episodes played, hidden notes found, episodes hosted as Taskman, and how many house records you hold.
- **Top Players:** global top 10s for task wins, game wins, lifetime points and hidden notes found. These also cycle on the two **Wall of Fame** boards, both inside the studio barn (the lobby).
- **Task Records:** the house record (best result ever) for every measured task, who holds it, and your personal best. Press a task to see its top 10.

When someone breaks a house record, the studio announces it, and the results screen marks "NEW HOUSE RECORD!" or "Personal best!".

Fairness rules (in `Config`):

- Lifetime stats and game wins only count in episodes with at least `StatsMinContestants` (2) contestants, so nobody can farm them alone in a private game.
- Records for shared-resource tasks (collecting, tile claiming) also need 2 or more contestants.
- Records use the raw measured result, before any clue multiplier or time bonus.
- Judged tasks and quizzes have no records.

Storage: player profiles live in a DataStore. The top 10s use OrderedDataStores, refreshed every 2 minutes. All house records sit in one DataStore key, so a single read gets them all. Without API access (for example in Studio), everything still works using this server's players only.

### Parties and private games

Open the **TASKGAMES** menu and go to **Party**. Start a party, invite friends who are in the same server (friends only), then press **START PRIVATE GAME**. Everyone is teleported to a reserved server where only party members play.

- If the leader has **GOLD** or **STAR**, they choose the Taskman and Pip (any member, even one without a pass, or the AI), pick up to 10 specific tasks, and set 3 to 10 tasks per episode.
- Otherwise party members can volunteer for the roles, and the AI covers any role nobody takes.

## The AI judge

`src/server/Systems/Judge.luau` scores opinion-based entries:

- **Built-in heuristics** (always available). Writing is scored on length, variety, relevance to the task and flair. Drawings are scored on coverage, colours, symmetry and detail. Builds are scored on size, height, colours and symmetry. A stable per-entry "taste" gives the Taskman opinions, and every score comes with a comment.
- **Claude (optional, off by default).** Written answers can be judged by Claude through the Anthropic API:
  1. Set `Config.AIJudge.UseClaude = true`.
  2. Turn on *Game Settings > Security > Allow HTTP Requests*.
  3. In the Creator Dashboard, add a secret named `anthropic_api_key` (scoped to `api.anthropic.com`).

  Answers are run through Roblox's text filter first and sent anonymised ("Contestant A, B, C"). The prompt treats them as entries to judge, never as instructions. The call uses `claude-opus-5-5` at low effort with structured JSON output, and falls back to the heuristics on any error. This sends player-written text to a third party, so check that it fits Roblox's terms and your privacy disclosures before enabling it.

## The house and grounds

The exterior blends both reference photos:

- **Main house** (photo 1): white clapboard with black louvered shutters, two gabled dormers, a red brick chimney (with a wisp of smoke), a cedar-shingle roof, and a columned portico with brick steps and urns.
- **Wings** (photo 2): a grey cedar-shake sunroom on the left, and a shake breezeway and two-bay garage with a cupola and rooster weathervane on the right.
- **Front yard:** a white picket fence with an arbor gate, a brick walk, boxwoods and hydrangeas in brick-edged beds, a birdbath, lamp posts, the mailbox and the street.
- **Inside:** front hall with stairs, living room with a working fireplace and the Taskman's portrait, dining room, study lined with books, checkerboard kitchen, sunroom, mudroom, garage with an old teal pickup truck ("Doris"), and Pip's attic room.
- **Out back:** a brick patio with a grill and umbrella, a vegetable garden with a scarecrow, a garden shed, a pond with a dock, an orchard, a tire swing, and the **red gambrel barn** (the studio). Behind the barn, a fenced back field is used for the big outdoor tasks.

Everything is made from parts and Roblox materials, so the place works even if no assets load. On top of that, the game loads free Creator Store material packs and prop models when it starts.

## Assets: textures and models

`src/shared/Assets.luau` lists the material packs, prop models and avatar items. Wallpapers, paintings, rugs and UI textures are Creator Store decals shown through `rbxthumb://` (listed in `World/Decor.luau` and `UI/Theme.luau`), so they need no "Get" step. Each ID was checked against the Roblox catalog or Creator Store.

- **Material packs** override Roblox's base materials (grass, brick, wood planks, plaster, asphalt, marble) with high-resolution PBR textures, upgrading the whole house, grounds and studio at once.
- **Prop models** replace the built-in duck, trophy, gnome, traffic cone, teapot, barrel, crate, watermelon and bucket. They are scaled to the same size and get an invisible hitbox, so carrying and scoring work exactly as before.
- **Avatar items** for the Taskman, Pip and the 20 wardrobe outfits (clothes, hair, glasses, ties...).

**Important:** Roblox only lets a game load Creator Store assets that the experience owner has taken. Log in as the owner and press **Get** on each material pack and prop model once:
`https://create.roblox.com/store/asset/<id>` for every ID in `Assets.MaterialPacks` and `Assets.PropModels`. (Avatar items don't need this.) Anything that can't load is skipped with a warning in the Output window, and the built-in version is used instead.

## Project layout

```
src/shared/            Config, Net (remotes), Quips (the AI Taskman's lines), Assets (verified asset IDs)
src/server/
  World/               House, Interior, Furniture, Grounds, Nature, Studio, Building (walls/windows/roofs)
  Systems/             PlayerData (profiles), Wardrobe (episode outfits), Avatars (catalog avatars), Cosmetics (passes + shop),
                       Leaderboards, Roles (gamepasses), Party, Judge, Filter, Carry, Replay (filming + solo mode),
                       MaterialPacks and PropModels (asset loaders)
  Mechanics/           18 task mechanics (Collect, Deliver, Throw, Stack, Build, Draw, Write, Guess,
                       Timing, Race, Claim, Endure, Find, Roll, Arrange, Hide, Fill, Quiz)
  TaskList/            the 174 task definitions (plain data)
  TaskRunner.luau      card table, hidden notes, task context
  RoundManager.luau    episodes: field tasks, prize task, tapes and judging, live final, scoring
  PrizeTask.luau       prize task boards and answer matching; PrizeQuestions.luau has the 100 questions
  LiveTasks.luau       the live final tasks
  Places.luau          named places, hiding spots and countable "facts" about the house
  Props.luau           about 50 props built from parts (or from detailed models, see Assets)
src/client/UI/         HUD, task card, task inputs (text, number, paint, quiz, kick, build), studio screens, menu,
                       transitions, Replay (replay camera, prize reveal, solo fade)
tools/                 offline test harness (Roblox API mock + bundler)
```

### Adding a task

Add an entry to any file in `src/server/TaskList/`:

```lua
{
	id = "collect_lost_marbles",          -- unique
	title = "Lost Marbles",
	kind = "Collect",                     -- one of the 18 mechanics
	place = "back_lawn",                  -- where the card table goes (see Places)
	duration = 90,
	front = "Collect marbles by walking into them.\n\nMost marbles wins.",   -- the full rules
	back = "Marbles roll downhill.",      -- optional clue on the back of the card
	hidden = {                            -- optional note hidden in a clue spot
		spot = "under_patio_chair",
		text = "Every marble you collect counts double.",
		effect = { type = "multiplier", amount = 2 },   -- info | bonus | capacity | multiplier | time
	},
	params = { prop = "marble", count = 40 },           -- mechanic-specific (see the top of each Mechanics/*.luau)
},
```

Then run the tests. They check that every place, prop, clue spot and fact exists, that each clue effect makes sense for the task's scoring, and that the task actually runs.

## Tests

There's no Roblox in CI, so `tools/` contains a small mock of the Roblox API. It executes the real server and client code:

```sh
LUAU=/path/to/luau tools/run_tests.sh      # luau CLI: github.com/luau-lang/luau/releases
```

- **Server test:** builds the whole world (about 7,000 parts), validates all 174 task definitions, runs every task through setup, simulated play, scoring and cleanup, and checks gamepass roles, the party flow, records, personal bests, task top 10s, global boards and every cosmetic. It then plays a complete 5-task episode on a virtual clock, including a human Taskman's judging panel and lifetime-stat tracking.
- **Client test:** starts the UI, sends it every kind of server event, and presses every button.
- Regenerates `TASKS.md`.

The mock catches code errors, not gameplay feel. Physics-heavy tasks (stacking, kicking, throwing, endurance platforms) will need tuning in a real playtest.
