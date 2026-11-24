# Absurd Assignments

An original Roblox party game. A towering stone judge called **The Assessor**
(and its earnest robot assistant **Pip**) hands contestants a scroll with a
ridiculous assignment. Everyone does the thing, the results are measured, and
places earn **Merits**. After four assignments the contestant with the most
Merits is crowned **Champion of Absurdity**.

The whole map is generated from code, so there are no uploaded assets to
manage.

## Running it

The project uses [Rojo](https://rojo.space) (7.x).

**Live sync into Studio**

1. Install the Rojo plugin in Roblox Studio.
2. From this folder run `rojo serve`.
3. Open a new Baseplate in Studio, click *Connect* in the Rojo plugin, then press *Play*.

**Build a place file**

```sh
rojo build -o AbsurdAssignments.rbxl
```

Open `AbsurdAssignments.rbxl` in Studio. Delete the default Baseplate if you
started from a template; the lobby builds itself at the origin.

To keep lifetime **Wins**, publish the place and turn on
*Game Settings → Security → Enable Studio Access to API Services*. Without it
the game still runs; wins just aren't saved.

`Config.MinPlayers` is `1`, so you can test solo. For a live server, raise it
to `2` or more in `src/shared/Config.luau`.

## How an episode plays

1. **Intermission** (20s) in the Hall of Assessment.
2. The Assessor greets everyone with an insult.
3. Four assignments are drawn at random. For each one:
   - contestants are teleported to a freshly built arena and held still while the scroll is read (8s),
   - 3, 2, 1, GO,
   - the assignment runs until time's up or everyone has finished,
   - Pip measures, places are ranked, and Merits are handed out: **10 / 7 / 5 / 3**, then 1 for anyone else who finished,
   - sometimes the Assessor gives a random **whim bonus** (+2) for no good reason.
4. The contestant(s) with the most Merits win, get a crown, and +1 lifetime Win.

## The assignments

| Assignment | What you do | Winner |
| --- | --- | --- |
| **The Internal Clock** | Step on the golden plate when exactly *N* seconds have passed. There's no timer on screen, and you only get one step. | Smallest error |
| **Floor Claim** | Every tile you stand on turns your colour, and other players can steal them. | Most tiles |
| **Duck Census** | Collect rubber ducks (+1). Golden ducks are worth +5. Ducks with eyebrows are frauds (−3). | Most points |
| **Tower of Nonsense** | Lift your crates (E), carry them, and drop them (F or the DROP button) to stack them on your pad. To build higher you have to climb your own tower. | Tallest tower |
| **Long-Distance Gong** | Equip the squishy tomato and click to throw it at a gong. Aim gets wobblier the further away you stand, and throws from the red zone don't count. | Longest hit |
| **Fragile Cargo** | Carry an egg across an obstacle course. Falling too fast, the spinning bar or the goo breaks it and sends you back. There's a tempting shortcut. | Fastest delivery |

## Project layout

```
src/
  shared/              ReplicatedStorage.Shared
    Config.luau        all the tunables
    Net.luau           GameEvent (server->client) and TaskAction (client->server) remotes
    Quips.luau         everything The Assessor says
  server/              ServerScriptService.Server
    init.server.luau   entry point
    RoundManager.luau  intermission -> episode -> results -> champion loop
    WorldBuilder.luau  lobby, host, assistant, crown
    PlayerData.luau    leaderstats + DataStore for Wins
    ArenaKit.luau      part/label/teleport helpers
    Tasks/             one ModuleScript per assignment
  client/
    init.client.luau   all UI (status bar, scroll, results, toasts) and task input
```

## Adding an assignment

Drop a new ModuleScript into `src/server/Tasks/`. It's picked up automatically.
The interface is documented at the top of `RoundManager.luau`. In short:

```lua
local Task = {
	Id = "MyTask", Title = "My Task", Brief = "What the scroll says.",
	Duration = 60, HigherIsBetter = true,
}
function Task.Format(value) return value .. " things" end
function Task.new(ctx)
	-- build parts into ctx.folder around ctx.origin; ctx.setSpawn(player, cframe)
	local self = {}
	function self:Start() end
	function self:Stop() end
	function self:GetScores() return {} end -- { [Player]: number }, missing = did not finish
	return self
end
return Task
```

Optional hooks: `IsComplete`, `GetNote`, `OnAction` (receives `TaskAction`
remotes from the client), and `OnRespawn`.

## Originality

This is its own game in the "silly challenges judged by a grumpy host" party
genre. The name, the host (The Assessor), the assistant (Pip), the Merits
scoring, the scrolls, every assignment and every line of dialogue were written
for this project. It doesn't use the name, logo, people, catchphrases, set
design or format details of any existing TV show or game. If you extend it,
keep it that way: don't name it after, or style it on, an existing show.
