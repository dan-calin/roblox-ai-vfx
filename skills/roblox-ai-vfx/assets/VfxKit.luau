--[[ VfxKit: small, readable effects from built-in Roblox textures. MIT license.
Put it in ReplicatedStorage as a ModuleScript named VfxKit and play effects on the client.

    local Kit = require(game.ReplicatedStorage.VfxKit)
    Kit.play(Kit.recipes.explosion, CFrame.new(hit.Position))            -- once, cleans itself up
    local aura = Kit.play(Kit.recipes.aura, root, {loop = true})         -- follows a part
    aura:stop()                                                          -- fades out
    local still = Kit.freeze(Kit.recipes.explosion, CFrame.new(0,0,0), 0.2)  -- hold one moment to look at it
    still:destroy()

An effect is a list of layers. Every layer has a kind (its first entry) and "at", its
start in seconds. Positions are studs from the origin of the effect: right, up, back. ]]
local RunService = game:GetService("RunService")
local Kit = {}

-- Pictures that every Studio and every player already has. No upload, no asset id.
Kit.textures = {
	glow = "explosion01_implosion_main.dds", -- soft round light. With squash it is a streak
	fire = "explosion01_core_main.dds", -- a cloud of flame, already orange: tint it with light colors
	smoke = "smoke_main.dds", -- soft grey cloud, takes any color
	wisps = "fire_main.dds", -- torn flame threads
	star = "sparkles_main.dds", -- star with eight points
}

local function hex(c): Color3
	return if typeof(c) == "Color3" then c else Color3.fromHex(c)
end
local function colors(c): ColorSequence
	if type(c) ~= "table" then return ColorSequence.new(hex(c)) end
	if #c == 1 then return ColorSequence.new(hex(c[1])) end
	local keys = {}
	for i, v in c do table.insert(keys, ColorSequenceKeypoint.new((i - 1) / (#c - 1), hex(v))) end
	return ColorSequence.new(keys)
end
local function curve(c, scale: number?): NumberSequence
	local k = scale or 1
	if type(c) == "number" then return NumberSequence.new(c * k) end
	local keys = {}
	for _, v in c do table.insert(keys, NumberSequenceKeypoint.new(v[1], v[2] * k, (v[3] or 0) * k)) end
	return NumberSequence.new(keys)
end
local function range(r, scale: number?): NumberRange
	local k = scale or 1
	return if type(r) == "number" then NumberRange.new(r * k) else NumberRange.new(r[1] * k, r[2] * k)
end
local function part(run, size: Vector3, at: CFrame, look: any?): BasePart
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	p.Size, p.CFrame, p.Transparency = size, at, 1
	for k, v in look or {} do (p :: any)[k] = v end
	p.Parent = run.model
	return p
end
local function ease(u: number): number
	return 1 - (1 - math.clamp(u, 0, 1)) ^ 3
end

-- Every kind gets the layer and the running effect. It returns a function that is called
-- every frame with the age of the layer, and the seconds after which the layer is over.
local kinds = {}

-- Particles. "count" is one burst, "rate" is a stream that lasts "lasts" seconds. With "inward" they
-- start on the outside of a sphere as large as "area" and fly to its middle. With "along" they roll
-- away along the ground to all sides.
-- "z" brings them nearer to the camera. Without it large pictures come forward a little by
-- themselves, so that the floor does not cut them with a straight line.
function kinds.particles(l, run)
	local s = run.scale
	local area = (l.area or Vector3.new(0.2, 0.2, 0.2)) * s
	local host = part(run, Vector3.new(math.max(area.X, 0.05), math.max(area.Y, 0.05), math.max(area.Z, 0.05)), run.place(l.pos))
	local e = Instance.new("ParticleEmitter")
	e.Texture = if (l.tex or "glow"):find("://") then l.tex else "rbxasset://textures/particles/" .. Kit.textures[l.tex or "glow"]
	e.Color, e.Size, e.Transparency = colors(l.color or "#ffffff"), curve(l.size or 1, s), curve(l.alpha or { { 0, 0 }, { 0.7, 0.2 }, { 1, 1 } })
	e.Lifetime, e.Speed = range(l.life or 0.5), range(l.speed or 0, s)
	e.SpreadAngle = if type(l.spread) == "table" then Vector2.new(l.spread[1], l.spread[2]) else Vector2.new(l.spread or 180, l.spread or 180)
	e.Drag, e.Acceleration = l.drag or 0, Vector3.new(0, (l.gravity or 0) * s, 0)
	e.LightEmission, e.LightInfluence, e.Brightness = l.glow or 0, l.lit or 0, l.bright or 1
	e.Rotation, e.RotSpeed = if l.face == "velocity" or l.upright then NumberRange.new(0) else NumberRange.new(0, 360), range(l.spin or 0)
	local largest = 0
	for _, k in e.Size.Keypoints do largest = math.max(largest, k.Value) end
	e.Squash, e.ZOffset = curve(l.squash or 0), if l.z then l.z * s else largest * 0.35
	e.Orientation = if l.face == "velocity" then Enum.ParticleOrientation.VelocityParallel else Enum.ParticleOrientation.FacingCamera
	e.EmissionDirection = Enum.NormalId.Top
	if l.shape then e.Shape = (Enum.ParticleEmitterShape :: any)[l.shape] end
	if l.edge or l.inward then e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface end
	if l.inward then
		e.Shape, e.ShapeInOut, e.SpreadAngle = Enum.ParticleEmitterShape.Sphere, Enum.ParticleEmitterShapeInOut.Inward, Vector2.zero
	end
	-- Tested from above: this order of the two angles spreads evenly, the other one goes two ways only.
	if l.along then e.EmissionDirection, e.SpreadAngle = Enum.NormalId.Front, Vector2.new(5, 180) end
	e.LockedToPart, e.Rate, e.Enabled, e.TimeScale = l.locked == true, l.rate or 0, false, run.speed
	e.Parent = host
	table.insert(run.emitters, e)
	local longest, fired = e.Lifetime.Max, false
	local lasts = if l.rate then (if run.loop then math.huge else l.lasts or 0.5) else 0
	return function(age)
		if run.part then host.CFrame = run.place(l.pos) end
		if not fired then
			fired = true
			if l.count then e:Emit(l.count) end
		end
		if l.rate then e.Enabled = age < lasts and not run.ending and not run.frozen end
	end, lasts + longest
end

-- Solid pieces of rock, ice or metal that fly, fall and land. Real parts: they look right from every side.
function kinds.debris(l, run)
	local s, list, life = run.scale, {}, l.life or 1.2
	local floor = run.place(Vector3.new(0, l.floor or 0, 0)).Y
	for i = 1, l.count or 8 do
		local size = run.random:NextNumber(l.size and l.size[1] or 0.4, l.size and l.size[2] or 1) * s
		local turn = (i + run.random:NextNumber(-0.3, 0.3)) / (l.count or 8) * math.pi * 2
		local out, up = run.random:NextNumber(0.5, 1) * (l.speed or 18) * s, run.random:NextNumber(0.5, 1) * (l.up or 26) * s
		local tint = if type(l.color) == "table" then l.color[(i - 1) % #l.color + 1] else l.color or "#6b5a4a"
		local p = part(run, Vector3.new(size, size * run.random:NextNumber(0.6, 1), size * run.random:NextNumber(0.6, 1.1)), run.place(l.pos), { Color = hex(tint), Material = l.material or Enum.Material.Slate, Transparency = 0, CastShadow = true })
		if i % 2 == 0 then (p :: any).Shape = Enum.PartType.Wedge end
		table.insert(list, { p = p, size = p.Size, from = p.Position, v = Vector3.new(math.cos(turn) * out, up, math.sin(turn) * out), spin = run.random:NextUnitVector() * run.random:NextNumber(4, 11) })
	end
	local g = (l.gravity or 75) * s
	return function(age)
		local fade = 1 - math.clamp((age - life * 0.75) / (life * 0.25), 0, 1)
		for _, d in list do
			-- When it lands is solved, not simulated: the same moment always looks the same.
			local land = (d.v.Y + math.sqrt(math.max(0, d.v.Y ^ 2 + 2 * g * (d.from.Y - floor - d.size.Y * 0.3)))) / g
			local t = math.min(age, land)
			d.p.CFrame = CFrame.new(d.from + d.v * t - Vector3.new(0, g * t * t / 2, 0)) * CFrame.fromEulerAnglesXYZ(d.spin.X * t, d.spin.Y * t, d.spin.Z * t)
			d.p.Size = d.size * math.max(fade, 0.02)
			d.p.Transparency = if fade <= 0 then 1 else 0
		end
	end, life
end

-- Solid spikes that shoot out of the ground: ice, crystal, stone. Tall in the middle, leaning out.
function kinds.spikes(l, run)
	local s, list, count = run.scale, {}, l.count or 11
	local grow, hold, sink = l.grow or 0.14, l.hold or 0.8, l.sink or 0.3
	for i = 1, count do
		local far = ((i - 1) / math.max(1, count - 1)) ^ 0.7
		local turn = i * 2.4 + run.random:NextNumber(-0.3, 0.3)
		local height = (l.height or 7) * (1 - far * 0.62) * run.random:NextNumber(0.85, 1.1) * s
		local wide = (l.width or 1.5) * (1 - far * 0.35) * s
		local foot = run.place(Vector3.new(math.cos(turn) * far * (l.radius or 3.4), 0, math.sin(turn) * far * (l.radius or 3.4)))
		local lean = foot * CFrame.Angles(0, -turn, 0) * CFrame.Angles(0, 0, -math.rad(far * (l.lean or 34)))
		local tint = if type(l.color) == "table" then l.color[(i - 1) % #l.color + 1] else l.color or "#a8e4ff"
		-- Four corner wedges make one pointed crystal.
		local sides = {}
		for q = 0, 3 do
			local w = Instance.new("CornerWedgePart")
			w.Anchored, w.CanCollide, w.CanTouch, w.CanQuery = true, false, false, false
			w.Color, w.Material, w.Transparency, w.Reflectance = hex(tint), l.material or Enum.Material.Glass, l.clear or 0.12, l.shine or 0.08
			w.Parent = run.model
			sides[q + 1] = w
		end
		table.insert(list, { sides = sides, base = lean, h = height, w = wide, wait = far * 0.09 })
	end
	return function(age)
		for _, d in list do
			local up = ease((age - d.wait) / grow) * (1 - math.clamp((age - grow - hold) / sink, 0, 1) ^ 2)
			local h, w = math.max(0.05, d.h * up), d.w * (0.4 + 0.6 * up) / 2
			for q, p in d.sides do
				p.Size = Vector3.new(w, h, w)
				p.CFrame = d.base * CFrame.Angles(0, (q - 1) * math.pi / 2, 0) * CFrame.new(-w / 2, h / 2, w / 2)
				if up <= 0.01 then p.Transparency = 1 else p.Transparency = l.clear or 0.12 end
			end
		end
	end, grow + hold + sink + 0.1
end

-- The ground breaks: plates of the floor tip up around the middle, with cracks running out.
-- They take the color and material of the floor that is there.
function kinds.crater(l, run)
	local s, radius, list, cracks = run.scale, (l.radius or 4.5) * run.scale, {}, {}
	local grow, hold, sink = l.grow or 0.12, l.hold or 1.1, l.sink or 0.5
	local look = { Color = hex(l.color or "#6b6660"), Material = l.material or Enum.Material.Slate, Transparency = 0, CastShadow = true }
	local under = RaycastParams.new()
	under.FilterDescendantsInstances = { run.model }
	local floor = workspace:Raycast(run.place(Vector3.new(0, 2, 0)).Position, Vector3.new(0, -8 * s, 0), under)
	if floor and floor.Instance:IsA("BasePart") and not l.color then look.Color, look.Material = floor.Instance.Color, floor.Material end
	local dirt = { Color = hex(l.dirt or "#4a3a2e"), Material = Enum.Material.Slate, Transparency = 0 }
	for ring = 1, 2 do
		local count = if ring == 1 then 7 else 10
		local far = radius * (if ring == 1 then 0.55 else 1)
		for i = 1, count do
			local turn = (i + ring * 0.5 + run.random:NextNumber(-0.18, 0.18)) / count * math.pi * 2
			local wide = 2 * math.pi * far / count * run.random:NextNumber(0.85, 1.15)
			local long, thick = radius * run.random:NextNumber(0.42, 0.62), radius * 0.13
			local size = Vector3.new(wide, thick, long)
			table.insert(list, {
				top = part(run, size, run.origin, look), low = part(run, Vector3.new(wide * 0.92, thick * 1.6, long * 0.94), run.origin, dirt),
				foot = run.place() * CFrame.Angles(0, turn, 0) * CFrame.new(0, 0, -far), long = long, thick = thick, wait = (ring - 1) * 0.035,
				tip = math.rad((if ring == 1 then 24 else 42) * run.random:NextNumber(0.75, 1.25)), roll = math.rad(run.random:NextNumber(-9, 9)),
			})
		end
	end
	for i = 1, l.cracks or 7 do
		local at, turn = run.place() * CFrame.Angles(0, i / (l.cracks or 7) * math.pi * 2 + run.random:NextNumber(-0.3, 0.3), 0) * CFrame.new(0, 0.03 * s, -radius * 1.1), 0
		for k = 1, 3 do
			local long = radius * run.random:NextNumber(0.22, 0.42)
			at *= CFrame.Angles(0, run.random:NextNumber(-0.6, 0.6), 0)
			local p = part(run, Vector3.new(radius * 0.05 * (4 - k) / 2, 0.06 * s, long), at * CFrame.new(0, 0, -long / 2), { Color = Color3.fromRGB(28, 22, 18), Material = Enum.Material.Slate })
			at *= CFrame.new(0, 0, -long)
			table.insert(cracks, { p = p, at = k * 0.03 })
		end
	end
	return function(age)
		local down = math.clamp((age - grow - hold) / sink, 0, 1) ^ 2
		for _, d in list do
			local u = math.max(0, age - d.wait) / grow
			-- A little too far, then back: that is what makes it feel heavy.
			local up = if u < 1 then ease(u) * 1.18 else 1 + 0.18 * math.exp(-(u - 1) * 2.2)
			local at = d.foot * CFrame.new(0, -down * d.long - 0.1 * s, 0) * CFrame.Angles(d.tip * up, 0, d.roll * up)
			d.top.CFrame = at * CFrame.new(0, 0, -d.long / 2)
			d.low.CFrame = at * CFrame.new(0, -d.thick * 1.2, -d.long / 2)
		end
		for _, c in cracks do c.p.Transparency = if age < c.at then 1 else down end
	end, grow + hold + sink
end

-- Soft edges for a beam: only the middle strip of the round glow picture, so it is as bright all
-- along. The whole picture on every piece would look like a row of beads.
local function strip(b: Beam)
	b.Texture, b.TextureMode, b.TextureLength, b.TextureSpeed = "rbxasset://textures/particles/" .. Kit.textures.glow, Enum.TextureMode.Stretch, 0.06, 0
	b:SetTextureOffset(0.47)
end
-- A beam forgets its offset when it is switched off, so it is set again when it comes back.
local function show(b: Beam, on: boolean, soft: boolean)
	if b.Enabled == on then return end
	b.Enabled = on
	if on and soft then b:SetTextureOffset(0.47) end
end

-- A blade of light that sweeps along an arc: sharp and white on the outer edge, deep color inside.
-- A second, upright ribbon keeps it visible when you look at it from the side.
function kinds.slash(l, run)
	local s, steps = run.scale, 24
	local radius, arc, wide = (l.radius or 5) * s, math.rad(l.arc or 210), (l.width or 2.6) * s
	local sweep, fade = l.sweep or 0.13, l.fade or 0.2
	local c = l.color or { "#eafaff", "#4fc6ff", "#1450d8" }
	local turn = CFrame.Angles(math.rad(l.pitch or 0), 0, math.rad(l.tilt or 0))
	local host = part(run, Vector3.one * 0.05, run.place(l.pos) * turn)
	local light, mid, deep = hex(c[1]), hex(c[2] or c[1]), hex(c[3] or c[2] or c[1])
	local ribbons = {}
	-- share of the width, color, strength, additive, upright. All but the white edge are soft, so the
	-- colors run into each other. Hard ribbons on top of each other would look like stripes.
	for _, r in {
		{ 1, deep, 0.95, 0.25, false }, { 0.66, deep:Lerp(mid, 0.6), 0.95, 0.5, false }, { 0.38, mid:Lerp(light, 0.35), 1, 0.8, false },
		{ 0.1, light, 1, 1, false }, { 0.24, mid:Lerp(light, 0.3), 0.9, 0.9, true },
	} do
		local soft = r[1] > 0.1
		local points, beams = {}, {}
		for i = 0, steps do
			points[i] = Instance.new("Attachment")
			points[i].Parent = host
		end
		for i = 1, steps do
			local b = Instance.new("Beam")
			b.Attachment0, b.Attachment1, b.Segments, b.FaceCamera = points[i - 1], points[i], 1, false
			b.Color, b.LightEmission, b.LightInfluence, b.Brightness = ColorSequence.new(r[2]), r[4], 0, l.bright or 1.5
			if soft then strip(b) end
			b.Parent = host
			beams[i] = b
		end
		table.insert(ribbons, { points = points, beams = beams, share = r[1], alpha = r[3], upright = r[5], soft = soft })
	end
	return function(age)
		if run.part then host.CFrame = run.place(l.pos) * turn end
		local head, gone = ease(age / sweep), math.clamp((age - sweep) / fade, 0, 1)
		-- The tail follows the head, so the blade gets shorter while it fades.
		local tail = gone ^ 1.5 * 0.75
		for _, r in ribbons do
			local widths = {}
			for i = 0, steps do
				local u = math.clamp((i / steps - tail) / math.max(head - tail, 0.01), 0, 1)
				local w = wide * r.share * math.sin(math.pi * u ^ 1.5) * (1 - gone * 0.7)
				widths[i] = w
				local a = arc / 2 - arc * i / steps
				local out = if r.upright then radius - w * 0.3 else radius - w / 2
				r.points[i].CFrame = CFrame.new(math.sin(a) * out, 0, -math.cos(a) * out) * CFrame.Angles(0, -a, 0) * (if r.upright then CFrame.Angles(math.pi / 2, 0, 0) else CFrame.identity)
			end
			for i, b in r.beams do
				-- The bright part of the glow picture is less than half as wide as the picture.
				local more = if r.soft then 2.2 else 1
				b.Width0, b.Width1 = widths[i - 1] * more, widths[i] * more
				show(b, widths[i - 1] + widths[i] > 0.01, r.soft)
				b.Transparency = NumberSequence.new(1 - r.alpha * (1 - gone))
			end
		end
	end, sweep + fade
end
-- A beam with soft edges. Both ends fade, so that neighbors blend.
local function softBeam(from: Attachment, to: Attachment, color, alpha: number, bright: number): Beam
	local b = Instance.new("Beam")
	b.Attachment0, b.Attachment1, b.FaceCamera, b.Segments = from, to, true, 10
	strip(b)
	b.Color, b.Transparency, b.LightEmission, b.LightInfluence, b.Brightness = colors(color), curve({ { 0, 1 }, { 0.3, 1 - alpha }, { 0.7, 1 - alpha }, { 1, 1 } }), 1, 0, bright
	b.Parent = from.Parent
	return b
end

-- Lightning from one point to another: a solid white core in a soft colored glow. New path every 0.05 s.
function kinds.bolt(l, run)
	local s, life = run.scale, l.life or 0.28
	local a, b = run.place(l.from or Vector3.new(0, 40, 0)).Position, run.place(l.to or Vector3.zero).Position
	local branches, width = l.branches or 6, (l.width or 0.45) * s
	local host = part(run, Vector3.one * 0.05, CFrame.new())
	local pieces, last = {}, -1
	local function piece(i: number)
		if not pieces[i] then
			local from, to = Instance.new("Attachment"), Instance.new("Attachment")
			from.Parent, to.Parent = host, host
			pieces[i] = { core = part(run, Vector3.one, run.origin, { Material = Enum.Material.Neon, Color = hex(l.core or "#f2f8ff") }), from = from, to = to, glow = softBeam(from, to, l.color or "#4f8dff", 0.9, 2.5) }
		end
		return pieces[i]
	end
	-- Halving the line again and again gives large bends with small ones in them, as real lightning has.
	local function path(from: Vector3, to: Vector3, times: number, sway: number)
		local points = { from, to }
		for _ = 1, times do
			local finer = { points[1] }
			for i = 2, #points do
				local p, q = points[i - 1], points[i]
				local side = (q - p):Cross(run.random:NextUnitVector())
				table.insert(finer, (p + q) / 2 + (if side.Magnitude > 0.01 then side.Unit else Vector3.xAxis) * (q - p).Magnitude * run.random:NextNumber(0.3, 1) * sway)
				table.insert(finer, q)
			end
			points = finer
		end
		return points
	end
	return function(age)
		local thin = 1 - math.clamp(age / life, 0, 1) ^ 2
		if math.floor(age / 0.05) == last then return end
		last = math.floor(age / 0.05)
		local n = 0
		local function draw(points, wide: number, tail: number)
			for i = 2, #points do
				n += 1
				local p, q, d = points[i - 1], points[i], piece(n)
				local w = wide * (1 - (i - 1) / #points * tail) * thin
				d.core.Size, d.core.CFrame = Vector3.new(w, w, (q - p).Magnitude + w * 0.7), CFrame.lookAt((p + q) / 2, q)
				d.core.Transparency = if w < 0.02 then 1 else 0
				-- Longer than the core, so that the faded ends of two neighbors add up to one even glow.
				local more = (q - p) * 0.21
				d.from.WorldPosition, d.to.WorldPosition = p - more, q + more
				d.glow.Width0, d.glow.Width1 = w * 15, w * 15
				show(d.glow, w >= 0.02, true)
			end
		end
		local main = path(a, b, 4, 0.17)
		draw(main, width, 0.2)
		for _ = 1, branches do
			local from = main[run.random:NextInteger(3, #main - 3)]
			local out = run.random:NextUnitVector() * Vector3.new(1, 0, 1)
			draw(path(from, from + (b - a) * run.random:NextNumber(0.08, 0.2) + out * (b - a).Magnitude * 0.22, 3, 0.2), width * 0.45, 0.8)
		end
		for i = n + 1, #pieces do
			pieces[i].core.Transparency = 1
			show(pieces[i].glow, false, true)
		end
	end, life
end
-- Light on the things around the effect. Without it an effect looks pasted on. "rise" lets it grow first.
function kinds.light(l, run)
	local host = part(run, Vector3.one * 0.05, run.place(l.pos))
	local p = Instance.new("PointLight")
	p.Color, p.Range, p.Shadows, p.Brightness = hex(l.color or "#ffffff"), math.min(60, (l.range or 20) * run.scale), false, 0
	p.Parent = host
	local life = l.life or 0.4
	return function(age)
		if run.part then host.CFrame = run.place(l.pos) end
		p.Brightness = (l.bright or 5) * (if run.loop and not run.ending then 1 + 0.12 * math.sin(age * 9) else (if l.rise and age < l.rise then age / l.rise else (1 - math.clamp((age - (l.rise or 0)) / life, 0, 1)) ^ 1.5))
	end, if run.loop then math.huge else (l.rise or 0) + life
end

-- Your own kind: Kit.kinds.name = function(layer, run) ... return function(age) ... end, seconds end
-- Put what you make into run.model, place it with run.place(position), use run.scale for sizes and
-- run.random for chance. Draw from "age" alone, then Kit.freeze and slow motion work with it too.
Kit.kinds = kinds

local Run = {}
Run.__index = Run
function Run.destroy(self)
	if self.beat then self.beat:Disconnect() end
	self.beat = nil
	self.model:Destroy()
end
-- Ends a loop: nothing new appears, what is there fades by itself.
function Run.stop(self)
	if self.ending then return end
	self.ending, self.stopAt = true, self.clock
end

local function start(effect, target, options, holdAt: number?)
	local o = options or {}
	local model = Instance.new("Model")
	model.Name = "Vfx"
	local run = setmetatable({
		model = model, emitters = {}, clock = 0, layers = {}, loop = o.loop == true, ending = false, frozen = false,
		scale = o.scale or 1, speed = math.clamp(o.speed or 1, 0.02, 1), random = Random.new(o.seed or (if holdAt then 7 else nil)),
		part = if typeof(target) == "Instance" then target else nil,
		origin = if typeof(target) == "Instance" then target.CFrame elseif typeof(target) == "Vector3" then CFrame.new(target) else target,
	}, Run) :: any
	function run.place(pos: Vector3?): CFrame
		local base = if run.part then run.part.CFrame else run.origin
		return base * CFrame.new((pos or Vector3.zero) * run.scale)
	end
	model.Parent = o.parent or workspace
	for _, l in effect do table.insert(run.layers, { spec = l }) end
	run.beat = RunService.Heartbeat:Connect(function(dt)
		if run.frozen then return end
		if run.part and not run.part.Parent then return run:destroy() end
		run.clock += dt * run.speed
		if holdAt and run.clock >= holdAt then run.clock = holdAt end
		local alive = false
		for _, l in run.layers do
			local age = run.clock - (l.spec.at or 0)
			if age < 0 then alive = true continue end
			if not l.draw and not l.over then l.draw, l.ends = kinds[l.spec[1]](l.spec, run) end
			if l.over then continue end
			local over = if run.ending and run.loop then run.clock - run.stopAt > 2 else age > l.ends
			if over and not holdAt then l.over = true else alive = true end
			l.draw(age)
		end
		if holdAt and run.clock >= holdAt then
			run.frozen = true
			for _, e in run.emitters do e.TimeScale = 0 end
		elseif not alive then
			run:destroy()
		end
	end)
	return run
end

--- Plays an effect. target: CFrame, Vector3 or a part to follow.
--- options: scale, speed (0.02 to 1, slow motion), loop, seed, parent.
function Kit.play(effect, target, options)
	return start(effect, target, options, nil)
end
--- Plays up to one moment and holds it there, so that you can look at it from every side.
function Kit.freeze(effect, target, seconds: number, options)
	return start(effect, target, options, seconds)
end

-- Seven effects to start from. Copy one, change the colors and one large layer, and it is yours.
-- The order of the layers is the order of the story: what the eye sees first, the hit, what is left.
Kit.recipes = {
	hit = {
		{ "particles", at = 0, tex = "glow", count = 1, life = 0.14, size = { { 0, 2 }, { 0.3, 4.5 }, { 1, 0 } }, color = { "#fff0c8", "#ff9a2e" }, glow = 0.8, bright = 1.2, z = 2 },
		{ "particles", at = 0, tex = "star", count = 1, life = 0.18, size = { { 0, 4 }, { 0.3, 9 }, { 1, 1 } }, color = { "#fff6dc", "#ff9a2e" }, glow = 0.8, bright = 1.4, z = 2.5 },
		{ "particles", at = 0, tex = "glow", count = 18, life = { 0.18, 0.38 }, speed = { 26, 66 }, drag = 5, face = "velocity", squash = -2.4, size = { { 0, 1.7 }, { 1, 0.1 } }, color = { "#fff6d8", "#ff9a2e", "#ff4d14" }, glow = 0.8, bright = 2 },
		{ "particles", at = 0.03, tex = "smoke", count = 7, life = { 0.35, 0.6 }, speed = { 5, 11 }, drag = 4, size = { { 0, 1.4 }, { 1, 4 } }, alpha = { { 0, 0.65 }, { 1, 1 } }, color = "#a8937c", spin = 40 },
		{ "light", at = 0, color = "#ffb066", bright = 2.5, range = 16, life = 0.25 },
	},
	slash = {
		{ "slash", at = 0, radius = 5.6, arc = 220, width = 4, tilt = 24, color = { "#f2fcff", "#3fb4ff", "#1238c8" } },
		{ "particles", at = 0.06, tex = "glow", count = 12, life = { 0.18, 0.38 }, speed = { 6, 20 }, spread = { 70, 70 }, drag = 4, area = Vector3.new(9, 0.5, 4), pos = Vector3.new(0, 0, -4), face = "velocity", squash = -2.2, size = { { 0, 0.6 }, { 1, 0 } }, color = { "#ffffff", "#7fd6ff", "#2a62ff" }, glow = 0.8, bright = 2 },
		{ "light", at = 0, pos = Vector3.new(0, 0, -4), color = "#5cc4ff", bright = 2, range = 18, life = 0.3 },
	},
	explosion = {
		{ "particles", at = 0, pos = Vector3.new(0, 5, 0), tex = "glow", count = 1, life = 0.13, size = { { 0, 5 }, { 0.4, 13 }, { 1, 7 } }, color = { "#fff1cc", "#ff9d3a" }, glow = 0.9, bright = 1.6, z = 7 },
		{ "particles", at = 0.03, pos = Vector3.new(0, 3, 0), tex = "smoke", count = 18, life = { 1, 1.7 }, speed = { 10, 26 }, spread = { 85, 85 }, drag = 3.5, gravity = 4, size = { { 0, 3 }, { 0.25, 7 }, { 1, 11 } }, alpha = { { 0, 1 }, { 0.12, 0.2 }, { 0.5, 0.45 }, { 1, 1 } }, color = { "#6a4430", "#453a36", "#5f5753" }, spin = 25, z = 1 },
		{ "particles", at = 0, pos = Vector3.new(0, 2.5, 0), tex = "fire", count = 28, life = { 0.35, 0.8 }, speed = { 12, 38 }, spread = { 88, 88 }, drag = 5, gravity = 8, size = { { 0, 3 }, { 0.3, 7.5 }, { 1, 4.5 } }, alpha = { { 0, 0 }, { 0.5, 0.1 }, { 1, 1 } }, color = { "#fff3c4", "#ffb65c", "#d8501e" }, glow = 0.35, bright = 3, spin = 60, z = 3 },
		{ "particles", at = 0, pos = Vector3.new(0, 2, 0), tex = "glow", count = 26, life = { 0.35, 0.85 }, speed = { 45, 95 }, spread = { 80, 80 }, drag = 3, gravity = -50, face = "velocity", squash = -2.4, size = { { 0, 1.7 }, { 1, 0 } }, color = { "#fff6d8", "#ffa63a", "#ff4d14" }, glow = 0.8, bright = 2.5 },
		{ "debris", at = 0, pos = Vector3.new(0, 1, 0), count = 12, size = { 0.5, 1.5 }, speed = 24, up = 38, color = { "#5b4a3e", "#7a6654", "#463a33" }, life = 1.6 },
		{ "light", at = 0, pos = Vector3.new(0, 5, 0), color = "#ff9a3c", bright = 4, range = 40, life = 0.6 },
	},
	lightning = {
		{ "bolt", at = 0, from = Vector3.new(5, 48, 4), to = Vector3.zero, width = 0.5, life = 0.32, color = "#3f7dff" },
		{ "particles", at = 0, pos = Vector3.new(0, 4, 0), tex = "glow", count = 1, life = 0.26, size = { { 0, 5 }, { 0.2, 9 }, { 1, 2 } }, color = { "#8fb8ff", "#2f6fff" }, glow = 0.8, bright = 1.2, z = 7 },
		{ "particles", at = 0, pos = Vector3.new(0, 4, 0), tex = "star", count = 2, life = 0.2, size = { { 0, 5 }, { 0.3, 11 }, { 1, 3 } }, color = { "#e6f0ff", "#4f8dff" }, glow = 0.8, bright = 1, z = 7.5 },
		{ "particles", at = 0, pos = Vector3.new(0, 0.8, 0), tex = "glow", count = 28, life = { 0.2, 0.5 }, speed = { 24, 66 }, spread = { 78, 78 }, drag = 4, gravity = -40, face = "velocity", squash = -2.4, size = { { 0, 1.5 }, { 1, 0 } }, color = { "#ffffff", "#8fc4ff", "#2f5fff" }, glow = 0.9, bright = 2.5 },
		{ "debris", at = 0, pos = Vector3.new(0, 0.5, 0), count = 9, size = { 0.4, 1 }, speed = 13, up = 24, color = { "#3c4250", "#59616f" }, life = 1.2 },
		{ "particles", at = 0.05, pos = Vector3.new(0, 1.5, 0), tex = "smoke", count = 9, life = { 0.7, 1.2 }, speed = { 5, 13 }, spread = { 80, 80 }, drag = 3, size = { { 0, 2 }, { 1, 6.5 } }, alpha = { { 0, 0.45 }, { 1, 1 } }, color = "#7c8798", spin = 20, z = 1 },
		{ "light", at = 0, pos = Vector3.new(0, 6, 0), color = "#7fb0ff", bright = 4, range = 45, life = 0.4 },
	},
	ice = {
		{ "spikes", at = 0, count = 14, height = 9, width = 2, radius = 4.2, color = { "#6cc8f5", "#b8ecff", "#4aa3e6" } },
		{ "particles", at = 0, pos = Vector3.new(0, 2.5, 0), tex = "glow", count = 1, life = 0.2, size = { { 0, 5 }, { 0.3, 12 }, { 1, 5 } }, color = { "#e8f9ff", "#4fb4ff" }, glow = 0.8, bright = 1.2, z = -3 },
		{ "debris", at = 0.03, pos = Vector3.new(0, 1, 0), count = 14, size = { 0.25, 0.7 }, speed = 16, up = 26, color = { "#c4f0ff", "#7fcff5" }, material = Enum.Material.Glass, life = 1.1 },
		{ "particles", at = 0.04, pos = Vector3.new(0, 1.6, 0), tex = "smoke", count = 14, life = { 0.8, 1.4 }, speed = { 7, 16 }, spread = { 86, 86 }, drag = 3, gravity = -5, size = { { 0, 2 }, { 1, 6 } }, alpha = { { 0, 0.5 }, { 1, 1 } }, color = "#dff4ff", spin = 15, z = 1 },
		{ "light", at = 0, pos = Vector3.new(0, 7, 0), color = "#8fdcff", bright = 1.8, range = 26, life = 0.7 },
	},
	slam = {
		{ "crater", at = 0, radius = 5 },
		{ "particles", at = 0, pos = Vector3.new(0, 2, 0), tex = "star", count = 1, life = 0.14, size = { { 0, 5 }, { 0.3, 12 }, { 1, 2 } }, color = { "#fff6e0", "#ffc27a" }, glow = 0.8, bright = 1.2, z = 6 },
		{ "particles", at = 0.02, pos = Vector3.new(0, 1.2, 0), tex = "smoke", count = 44, life = { 0.7, 1.4 }, speed = { 20, 38 }, along = true, drag = 3.5, gravity = 2, area = Vector3.new(5, 0.6, 5), size = { { 0, 1.5 }, { 0.3, 3.4 }, { 1, 5.5 } }, alpha = { { 0, 0.25 }, { 0.5, 0.6 }, { 1, 1 } }, color = { "#cbb9a0", "#a8977f" }, lit = 0.6, spin = 20 },
		{ "particles", at = 0, pos = Vector3.new(0, 1, 0), tex = "smoke", count = 18, life = { 0.35, 0.7 }, speed = { 30, 62 }, spread = { 34, 34 }, drag = 3, gravity = -70, face = "velocity", squash = -2, size = { { 0, 2 }, { 1, 0.6 } }, alpha = { { 0, 0 }, { 0.6, 0.2 }, { 1, 1 } }, color = "#5b4838", lit = 0.6 },
		{ "debris", at = 0, pos = Vector3.new(0, 1, 0), count = 14, size = { 0.5, 1.7 }, speed = 16, up = 40, gravity = 90, color = { "#5b4a3e", "#6f6a64", "#463a33" }, life = 1.7 },
		{ "light", at = 0, pos = Vector3.new(0, 4, 0), color = "#ffd29a", bright = 3.5, range = 26, life = 0.35 },
	},
	aura = { -- Play it with {loop = true} on the HumanoidRootPart.
		{ "particles", at = 0, pos = Vector3.new(0, -1.6, 0), tex = "fire", rate = 38, lasts = 2, life = { 0.45, 0.85 }, speed = { 6, 12 }, spread = { 9, 9 }, area = Vector3.new(3.2, 0.4, 3.2), size = { { 0, 1.4 }, { 0.3, 3.4 }, { 1, 0.5 } }, alpha = { { 0, 1 }, { 0.18, 0.15 }, { 0.6, 0.35 }, { 1, 1 } }, color = { "#fff0c0", "#ffae4d", "#e84a16" }, glow = 0.45, bright = 3, spin = 50, z = -1 },
		{ "particles", at = 0, pos = Vector3.new(0, -1, 0), tex = "wisps", rate = 9, lasts = 2, life = { 0.4, 0.7 }, speed = { 8, 13 }, spread = { 6, 6 }, area = Vector3.new(2.6, 0.4, 2.6), size = { { 0, 2 }, { 0.4, 4 }, { 1, 2 } }, alpha = { { 0, 1 }, { 0.3, 0.4 }, { 1, 1 } }, color = { "#ffe6a8", "#ff7a24" }, glow = 0.8, bright = 3, spin = 30 },
		{ "particles", at = 0, pos = Vector3.new(0, -1.5, 0), tex = "glow", rate = 14, lasts = 2, life = { 0.7, 1.3 }, speed = { 6, 13 }, spread = { 14, 14 }, area = Vector3.new(4, 0.6, 4), size = { { 0, 0.4 }, { 1, 0 } }, color = { "#fff6d8", "#ff9a2e" }, glow = 0.9, bright = 3 },
		{ "light", at = 0, color = "#ff9a3c", bright = 1.4, range = 14 },
	},
}

return Kit
