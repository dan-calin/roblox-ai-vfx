-- Lists what an effect costs and what can go wrong with it. Run it in Studio, for example with
-- execute_luau, while the effect plays or is frozen. It changes nothing.
-- Set WHERE to the model or folder of the effect. Effects of VfxKit are named "Vfx" and are found.
-- In the whole workspace parts are not checked, because the map is made of parts.
local WHERE = workspace:FindFirstChild("Vfx") or workspace

local notes, particles, count = {}, 0, { ParticleEmitter = 0, Beam = 0, Trail = 0, PointLight = 0, BasePart = 0, Highlight = 0 }
local function note(item, text)
	if #notes < 40 then table.insert(notes, "- " .. item:GetFullName() .. ": " .. text) end
end
local function biggest(sequence)
	local most = 0
	for _, k in sequence.Keypoints do most = math.max(most, k.Value + k.Envelope) end
	return most
end

for _, d in WHERE:GetDescendants() do
	if d:IsA("ParticleEmitter") then
		count.ParticleEmitter += 1
		local alive = if d.Enabled then d.Rate * d.Lifetime.Max else 0
		particles += alive
		if d.Enabled and d.Rate > 100 then note(d, `Rate {d.Rate}: phones stop at 100 a second, computers at 400`) end
		if alive > 60 and biggest(d.Size) > 6 then note(d, `about {math.floor(alive)} large sprites at once, that fills the screen many times over`) end
		if d.LightEmission > 0.5 and d.LightInfluence > 0.5 then note(d, "a glow with LightInfluence 1 is dark at night, use 0") end
		if d.Texture == "" then note(d, "no texture") end
	elseif d:IsA("Beam") then
		count.Beam += 1
		if not d.Attachment0 or not d.Attachment1 then note(d, "an attachment is missing, it cannot be seen") end
	elseif d:IsA("Trail") then
		count.Trail += 1
	elseif d:IsA("Highlight") then
		count.Highlight += 1
	elseif d:IsA("Light") then
		count.PointLight += 1
		if d.Shadows then note(d, "Shadows is on, turn it off for effects") end
	elseif d:IsA("BasePart") and WHERE ~= workspace then
		count.BasePart += 1
		if not d.Anchored then note(d, "not anchored") end
		if d.CanCollide or d.CanQuery or d.CanTouch then note(d, "can be touched: turn CanCollide, CanTouch and CanQuery off") end
	end
end
if count.Highlight > 255 then table.insert(notes, "- more than 255 Highlights, the rest is not drawn") end

return `Checked {WHERE:GetFullName()}. Emitters {count.ParticleEmitter}, beams {count.Beam}, trails {count.Trail}, lights {count.PointLight}, parts {count.BasePart}, highlights {count.Highlight}\n`
	.. `About {math.floor(particles)} particles alive at once from streams. Bursts from Emit() are not in this number.\n`
	.. (if #notes == 0 then "Nothing to fix." else table.concat(notes, "\n"))
