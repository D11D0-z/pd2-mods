dofile(ModPath .. "core.lua")

local VT = VisualToggles

if VT.lights_state then
	return
end

local NL = { DISCOVER_INTERVAL = 10, ENFORCE_INTERVAL = 0.5, UNITS_PER_FRAME = 300 }
VT.lights_state = NL

local ids_light = Idstring("light")
local ids_bloom = Idstring("bloom_combine_post_processor")
local ids_bloom_empty = Idstring("bloom_combine_empty")
local ids_bloom_combine = Idstring("bloom_combine")
local WORLD = "World"

local checked = {}
local lit_units, lit_lights, lit_n = {}, {}, 0
local switched = setmetatable({}, { __mode = "k" })
local queue, queue_i, queue_n
local next_discover, next_enforce, turned_off = 0, 0, 0

local function switch_off(lights)
	for i = 1, #lights do
		local light = lights[i]

		if light:enable() then
			light:set_enable(false)
			switched[light] = true
			turned_off = turned_off + 1
		end
	end
end

local function check_unit(unit)
	if not alive(unit) then
		return
	end

	local key = unit:key()

	if checked[key] then
		return
	end

	checked[key] = true

	local base = unit:base()

	if type(base) == "table" and (base.GADGET_TYPE ~= nil or base._flashlight_data ~= nil or base._recoil_kick ~= nil) then
		return
	end

	local lights = unit:get_objects_by_type(ids_light)

	if lights and #lights > 0 then
		lit_n = lit_n + 1
		lit_units[lit_n], lit_lights[lit_n] = unit, lights
		switch_off(lights)
	end
end

local function set_bloom(effect)
	for _, svp in ipairs(VT.viewports()) do
		local vp = svp and svp.vp and svp:vp()

		if vp and alive(vp) and vp:get_post_processor_effect_name(WORLD, ids_bloom) ~= effect then
			vp:set_post_processor_effect(WORLD, ids_bloom, effect)
		end
	end
end

local function enforce()
	set_bloom(ids_bloom_empty)

	local i = 1

	while i <= lit_n do
		if alive(lit_units[i]) then
			switch_off(lit_lights[i])
			i = i + 1
		else
			lit_units[i], lit_lights[i] = lit_units[lit_n], lit_lights[lit_n]
			lit_units[lit_n], lit_lights[lit_n] = nil, nil
			lit_n = lit_n - 1
		end
	end
end

local function restore()
	set_bloom(ids_bloom_combine)

	for i = 1, lit_n do
		if alive(lit_units[i]) then
			local lights = lit_lights[i]

			for j = 1, #lights do
				local light = lights[j]

				if switched[light] then
					switched[light] = nil
					light:set_enable(true)
				end
			end
		end
	end
end

local function update(t)
	if queue then
		local last = math.min(queue_n, queue_i + NL.UNITS_PER_FRAME - 1)

		for i = queue_i, last do
			check_unit(queue[i])
		end

		queue_i = last + 1

		if queue_i > queue_n then
			queue = nil

			if not NL.logged then
				NL.logged = true
				VT.log(string.format("light-only unit types removed at load: %d; lights switched off: %d (on %d units)", VT.removed_light_types or 0, turned_off, lit_n))
			end
		end
	elseif t >= next_discover then
		next_discover = t + NL.DISCOVER_INTERVAL
		queue, queue_i = World:find_units_quick("all"), 1
		queue_n = #queue
	end

	if t >= next_enforce then
		next_enforce = t + NL.ENFORCE_INTERVAL
		enforce()
	end
end

VT.on_change("lights", function(on)
	if on then
		next_discover, next_enforce = 0, 0
	elseif World and managers.player then
		restore()
	end
end)

local runner

local function run(t)
	while true do
		update(t)
		t = coroutine.yield()
	end
end

ModKit.every("VisualToggles_Lights", 0, function()
	if NL.failed or not (VT.settings.lights and World and managers.player) then
		return
	end

	runner = runner or coroutine.create(run)
	local ok, err = coroutine.resume(runner, Application:time())

	if not ok then
		NL.failed = true
		VT.log("error: " .. tostring(err))
	end
end, "game")
