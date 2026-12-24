# How to make Roblox VFX with AI

Can AI make good VFX for a Roblox game? Yes, if it can see what it made. AI assistants write
Roblox scripts well. Their visual effects are often weaker, for a simple reason: an effect is
something you look at, and the assistant never looked. This guide shows how to change that, step
by step. You need Roblox Studio and an assistant that can run code in it. We used Claude. Nothing
has to be uploaded.

![Roblox VFX made with AI: slash, explosion, lightning, ice, aura and ground slam](images/six-effects.jpg)

These six use only textures and parts that come with Roblox. They are in the
[free skill](../README.md) that goes with this guide.

<!-- offer -->

**Want finished effects instead?** [Paintlight VFX](https://create.roblox.com/store/asset/105821079799307)
is our paid Roblox Studio plugin (4.99 USD): 103 finished effects in low poly, stylized and
realistic, almost 600 parts to build your own, and an editor to change them. Your AI assistant can
use it too.

[See it on the Creator Store](https://create.roblox.com/store/asset/105821079799307)

![Effects from the paid Paintlight VFX plugin: lightning, ice, explosions, slashes, portals and more](images/paintlight-library.jpg)

*Effects of the paid plugin, not of the free kit.*

<!-- /offer -->

## 1. Connect Claude or another AI to Roblox Studio

Roblox Studio has a built-in MCP server. MCP is the way an assistant uses other programs. In
Studio open **Assistant**, then **... > Manage MCP Servers**, and turn on **Enable Studio as MCP
server**. Under **Assistant Settings > MCP Servers** there is a **Quick connect** list. It supports
Claude Code, Claude Desktop, Codex CLI, Cursor, Gemini CLI, Visual Studio Code and Antigravity.
Restart the assistant afterwards. The [Roblox guide](https://create.roblox.com/docs/studio/mcp)
has the details.

Two of its tools matter here: `execute_luau` runs code, `screen_capture` takes a picture of the
viewport.

A connected assistant can read and change any place you can open in Studio, not only the one that
is open now. Work in a copy, and connect only an assistant you trust.

## 2. Ask for layers, not for "an explosion"

"Make an explosion" often gives one or two emitters. What looks good is several small things at
slightly different times:

| Layer | What it does | How long |
|---|---|---|
| Flash | says "now" | 0.1 to 0.2 s |
| Main shape | the one large thing you remember | 0.3 to 0.8 s |
| Sparks | speed and direction | 0.2 to 0.8 s |
| Solid pieces | weight: rocks, shards | 1 to 1.6 s |
| Smoke | what is left | 1 to 2 s |
| Light | puts the effect into the world | 0.3 to 0.6 s |

A request that works:

> Make a poison hit for my sword. One bright green star for 0.2 seconds, about 18 fast sparks
> with drag, a few soft green clouds that stay a little longer, and a short light. No uploaded
> textures. It is for a phone game, so keep it small.

## 3. Use the particle textures that come with Roblox

An assistant that needs a picture may invent an asset id. The result is an empty square or
somebody else's picture. Studio brings its own particle textures, and every player has them:

- `rbxasset://textures/particles/explosion01_implosion_main.dds`: soft round light
- `rbxasset://textures/particles/explosion01_core_main.dds`: a cloud of flame
- `rbxasset://textures/particles/smoke_main.dds`: soft smoke in any color
- `rbxasset://textures/particles/sparkles_main.dds`: a star

The soft round light does most of the work. Stretched, it is a spark. Large and short, it is a
flash. Along a Beam, it is the glow of a lightning bolt.

## 4. Make it look at its own work

This step is easy to skip. An effect lasts half a second, so a screenshot
usually shows nothing. The trick is to stop time. `ParticleEmitter.TimeScale = 0` holds the
particles where they are. The kit in the skill does that for a whole effect:

```lua
local Kit = require(game.ReplicatedStorage.VfxKit)
local still = Kit.freeze(Kit.recipes.explosion, CFrame.new(0, 0, 0), 0.2)
-- take the screenshot, then:
still:destroy()
```

Ask for three moments (0.05, 0.15 and 0.5 seconds) and three places: the player's camera, the
side and above.

Here is what we saw when we did this with our own first versions:

![First tries on the left, fixed versions on the right](images/first-try-and-fixed.jpg)

The code on the left had no errors. Both mistakes are obvious in a picture and invisible in a
script. The most common ones:

- **Everything is white.** Additive layers add up. Use `LightEmission` below 0.9 and `Brightness`
  1 to 2 on large sprites.
- **A straight line at the floor.** The flat picture cuts through the ground. Raise it, or bring it
  nearer to the camera with `ZOffset`.
- **Sparks lie across their path.** With `VelocityParallel`, streaks need a negative `Squash`.
- **It disappears from the side.** Add something solid. Rock, ice and metal should be parts or
  meshes, not pictures.
- **It is gone by day.** Additive light needs something darker behind it. Check at noon and at
  midnight.
- **Stripes or beads along a Beam.** Hard ribbons on top of each other show as stripes, a round
  texture on every piece shows as beads. Use only the middle strip of the texture.

Is this step really needed? We gave two requests to Claude, "a heavy ground slam" and "a void
that sucks everything in and then blows up", and did not let it see Studio. Pictures 1 and 3 were
made with an early version of our skill, 2 and 4 without it. All four scripts ran without errors
the first time:

![Four first drafts that nobody had looked at](images/first-drafts.jpg)

And all four have a fault that you find in seconds: pale dots around the crater (1), brown dirt
that hangs in the air in arcs (2), a cloud cut off straight at the floor (3), a middle that is
plain white (4). It was one try each, so it is not a benchmark, and the drafts with the skill were
not clearly better than those without. What the code cannot tell you, the picture does.

## 5. Play the effect on the client

Let the server decide that something was hit and let every client draw the effect. An effect made
on the server arrives late and costs network traffic.

```lua
-- Server
ReplicatedStorage.PlayVfx:FireAllClients("explosion", hitPosition)

-- LocalScript
local Kit = require(ReplicatedStorage:WaitForChild("VfxKit"))
ReplicatedStorage:WaitForChild("PlayVfx").OnClientEvent:Connect(function(name, position)
	local recipe = Kit.recipes[name]
	if recipe then Kit.play(recipe, CFrame.new(position)) end
end)
```

## 6. Keep Roblox particle effects light enough for phones

Roblox stops one emitter at 400 particles per second on a computer and at 100 on a phone
([documentation](https://create.roblox.com/docs/effects/particle-emitters)). Large transparent
pictures on top of each other cost more than many small sparks. Bursts with `Emit()` are easier to
plan than streams, and one clear effect at a time looks better than four.

## When building from scratch is not enough

Seven recipes and five textures go a long way, but they are not a library. Our plugin
[Paintlight VFX](https://create.roblox.com/store/asset/105821079799307) (paid, 4.99 USD) has 103
effects with their own textures and 3D models. It contains no AI, but it has a script API, so your
assistant can search it, tune an effect and save it for your game. The skill in this repository
uses it when it is there and works without it when it is not.

## Questions

**Can AI make Roblox VFX without uploading anything?** Yes. The effects in the first picture use
only textures, parts and lights that come with Roblox.

**Is there a free Roblox VFX skill for Claude?** Yes, [the one in this repository](../README.md).
It is under the MIT license and has seven effects to start from.

**Does it work with other AI assistants?** The skill is plain text and Luau, so any assistant that
can read files can use it. We tested it with Claude only.

**Do I need to know how to script?** Not for a first effect. To play it at the right moment in your
game you need a few lines, and step 5 has them.

**Why does my AI effect look flat or white?** Usually it is one emitter with default settings, or
too many bright layers on top of each other. Steps 2 and 4 show how to fix both.

---

Written with the help of AI. Every effect shown here ran in Roblox Studio, and the pictures are
from there. We have not measured the kit on a real phone yet.
