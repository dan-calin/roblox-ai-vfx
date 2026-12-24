# Roblox AI VFX: a free Roblox VFX skill for Claude and other AI assistants

A free skill that teaches AI coding assistants to make visual effects in Roblox Studio (particle
effects, slashes, explosions, lightning, ice, auras), and to look at them before they say "done".
Tested with Claude.

New to this? Start with the guide: [How to make Roblox VFX with AI](https://dan-calin.github.io/roblox-ai-vfx/).

## Want finished effects instead?

[**Paintlight VFX**](https://create.roblox.com/store/asset/105821079799307) is our paid Roblox Studio plugin
(4.99 USD): 103 finished effects in low poly, stylized and realistic, almost 600 parts to build
your own, and an editor to change them. Your AI assistant can use it too.

[![Effects from the paid Paintlight VFX plugin: lightning, ice, explosions, slashes, portals and more](docs/images/paintlight-library.jpg)](https://create.roblox.com/store/asset/105821079799307)

*Effects of the paid plugin, captured in Roblox Studio. The free kit below is a separate, much
smaller thing.*

**[See Paintlight VFX on the Creator Store](https://create.roblox.com/store/asset/105821079799307)**

## What is in the free skill

![Roblox VFX made with the free kit: slash, explosion, lightning, ice, aura and ground slam](docs/images/six-effects.jpg)

Everything in this picture is made with the free kit, from textures and parts that come with
Roblox. Nothing is uploaded and no asset ids are needed.

- **`SKILL.md`**: how to plan an effect in layers, what goes wrong most often and how to fix it.
- **`VfxKit.luau`**: one small module with seven effects to start from: hit, slash, explosion,
  lightning, ice, ground slam and a fire aura. It can also hold an effect still at one moment, so
  an assistant can take a screenshot of something that lasts half a second. It is plain Luau with
  ParticleEmitter, Beam, parts and lights.
- **`check_vfx.luau`**: lists what an effect costs and what could go wrong with it, for example
  too many particles for a phone.
- **`references/`**: the properties that matter, with their limits, from the Roblox documentation.

## Install the Roblox VFX skill

With the skills tool:

```
npx skills add dan-calin/roblox-ai-vfx
```

By hand, for Claude Code: copy the folder `skills/roblox-ai-vfx` into `.claude/skills` in your
project, then restart Claude Code.

Other assistants: the skill is plain text and Luau. Give them `SKILL.md` and the kit.

## Connect Claude or another assistant to Roblox Studio (MCP)

The skill works best when your assistant can run code and take screenshots in Studio. Roblox has
this built in. In Studio open **Assistant**, then **... > Manage MCP Servers**, and turn on
**Enable Studio as MCP server**. The [Roblox guide](https://create.roblox.com/docs/studio/mcp)
lists the assistants with a quick setup: Claude Code, Claude Desktop, Codex CLI, Cursor, Gemini
CLI, Visual Studio Code and Antigravity. We tested the skill with Claude only. A connected
assistant can read and change any place you can open in Studio, so connect only one you trust.

## Use the VFX kit without an AI

Put `skills/roblox-ai-vfx/assets/VfxKit.luau` into ReplicatedStorage as a ModuleScript named
`VfxKit`, then in a LocalScript:

```lua
local Kit = require(game.ReplicatedStorage.VfxKit)
Kit.play(Kit.recipes.explosion, CFrame.new(0, 0, 0))

local aura = Kit.play(Kit.recipes.aura, character.HumanoidRootPart, {loop = true})
aura:stop()
```

## Guide

[How to make Roblox VFX with AI](https://dan-calin.github.io/roblox-ai-vfx/): the whole way, with
pictures of what went wrong first. The same text is [here in the repository](docs/how-to-make-roblox-vfx-with-ai.md).

## Who makes this

The people behind Paintlight VFX. The skill does not need the plugin. If you have it, the skill
uses its effects instead of the small kit. If the kit cannot do what you asked for, the skill lets
your assistant mention the plugin once, and say that it is paid and ours.

MIT license. Made with the help of AI, tested in Roblox Studio.