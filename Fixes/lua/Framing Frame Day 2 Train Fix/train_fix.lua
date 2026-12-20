local FM = FixesMerge

if not FM.once(FM, "ff2_train") then
	return
end


local LEVEL = "framing_frame_2"
local TRAIN_AREA = 101727
local FAST_AREAS = { [101764] = 0.1 }
local BAG_AREA = 101714
local BAG_COUNT = 101724
local BAG_TOTAL = 103634
local BAG_CHECK = 103635
local PLACE_OBJECTIVE = "e_framing_frame_stage2_mission2"
local PAINTING = "painting"
local REST_TIME = 2
local SETTLE_TIME = 4
local bags = { next_t = 0, rest = {}, done = {} }
local HELI_SPEED = 2
local HELI_ELEMENT = 103709
local HELI_UNIT = 103707
local HELI_MAX_TIME = 18 / HELI_SPEED + 0.5
local heli = {}

local function on_level()
	return FM.level_id() == LEVEL
end

local FAST_LINKS = {
	[101636] = { [103430] = 0 },
	[101923] = { [101723] = 0 },
	[101725] = { [101726] = 0 },
	[101726] = { [103635] = 0 },
	[103635] = { [101648] = 0, [101741] = 0 },
	[100957] = { [101472] = 0.1 },
	[101472] = { [101477] = 0 },
	[103709] = { [103708] = 18 / HELI_SPEED, [101038] = 21 / HELI_SPEED, [103753] = 24 / HELI_SPEED },
	[103712] = { [101761] = 25 / HELI_SPEED }
}

local RUN_ONCE = {
	[101713] = true,
	[101761] = true,
	[103753] = true
}

local GATES = {
	{
		need = { "exec:101707" },
		run = { 101713 }
	},
	{
		need = { "exec:103708" },
		run = { 103753, 101761 }
	}
}

local fired = {}

local function gate_event(element, key)
	if fired[key] then
		return
	end

	fired[key] = true

	for _, gate in ipairs(GATES) do
		if not gate.done then
			local ready = true

			for _, need in ipairs(gate.need) do
				if not fired[need] then
					ready = false
					break
				end
			end

			if ready then
				gate.done = true

				for _, id in ipairs(gate.run) do
					local target = element:get_mission_element(id)

					if target then
						log("[FFTrainFix] early start of mission element " .. tostring(id) .. " (" .. key .. ")")
						target:on_executed(managers.player:player_unit())
					end
				end
			end
		end
	end
end

local WATCH = {}

for _, gate in ipairs(GATES) do
	for _, need in ipairs(gate.need) do
		local kind, id = need:match("^(.-):(%d+)$")
		WATCH[tonumber(id)] = kind
	end
end

local function patch_instance(self)
	local id = self._id

	if RUN_ONCE[id] then
		local orig = self.on_executed

		self.on_executed = function(s, ...)
			if s._fftf_ran then
				return
			end

			if s._values.enabled then
				s._fftf_ran = true
			end

			return orig(s, ...)
		end
	end

	local kind = WATCH[id]

	if kind == "sound_end" then
		local orig = self.sound_ended

		self.sound_ended = function(s, ...)
			local was_playing = s._playing_sound
			local r = orig(s, ...)

			if was_playing then
				gate_event(s, "sound_end:" .. id)
			end

			return r
		end
	elseif kind == "dialog_end" then
		self._values.execute_on_executed_when_done = true

		local orig = self._done_callback

		self._done_callback = function(s, ...)
			local r = orig and orig(s, ...)

			gate_event(s, "dialog_end:" .. id)

			return r
		end
	elseif kind == "exec" then
		local orig = self.on_executed

		self.on_executed = function(s, ...)
			local enabled = s._values.enabled
			local r = orig(s, ...)

			if enabled then
				gate_event(s, "exec:" .. id)
			end

			return r
		end
	end
end

local function patch_level(mm)
	local patched = 0

	for _, script in pairs(mm._scripts) do
		for id, element in pairs(script._elements or {}) do
			if (RUN_ONCE[id] or WATCH[id]) and not rawget(element, "_fftf_patched") then
				element._fftf_patched = true
				patch_instance(element)
				patched = patched + 1
			end

			if id == HELI_ELEMENT and not rawget(element, "_fftf_heli") then
				element._fftf_heli = true

				local orig = element.on_executed

				element.on_executed = function(s, ...)
					local enabled = s._values.enabled
					local r = orig(s, ...)

					if enabled then
						heli.start_t = TimerManager:game():time()
						ModKit.every("FFTrainFix_heli", 0, heli.tick, "game")
						log("[FFTrainFix] trade helicopter flying in at " .. HELI_SPEED .. "x speed")
					end

					return r
				end
			end
		end
	end

	log("[FFTrainFix] patched " .. patched .. " mission elements")

	return true
end

FM.on_mission_ready(LEVEL, function(mm)
	if Network:is_server() then
		return patch_level(mm)
	end
end)

local function speed_up_heli(t, dt)
	if not heli.start_t then
		return
	end

	if t > heli.start_t + HELI_MAX_TIME then
		heli.start_t = nil
		return
	end

	local unit = managers.worlddefinition and managers.worlddefinition:get_unit(HELI_UNIT)

	if not alive(unit) then
		return
	end

	local playing = false

	for _, group in ipairs(unit:anim_groups() or {}) do
		if unit:anim_is_playing(group) then
			playing = true
			unit:anim_set_time(group, math.min(unit:anim_time(group) + dt * (HELI_SPEED - 1), unit:anim_length(group)))
		end
	end

	if not playing and t > heli.start_t + 1 then
		heli.start_t = nil
	end
end

function heli.tick(t, dt)
	if not heli.start_t or not on_level() then
		return false
	end

	local ok, err = pcall(speed_up_heli, t, dt)

	if not ok then
		heli.start_t = nil
		log("[FFTrainFix] heli speed-up error: " .. tostring(err))
		return false
	end
end

FM.element_delays(LEVEL, FAST_LINKS)

local orig_init = ElementAreaTrigger.init

function ElementAreaTrigger:init(...)
	orig_init(self, ...)

	if not on_level() then
		return
	end

	if self._id == TRAIN_AREA then
		self._fftf_train = true
	elseif self._id == BAG_AREA then
		self._fftf_bags = true
	end

	local interval = FAST_AREAS[self._id]
	if interval and self._values.interval and self._values.interval > interval then
		self._values.interval = interval
	end
end

local function all_humans_inside(self)
	local state = managers.groupai and managers.groupai:state()
	if not state then
		return nil
	end

	local count, first = 0, nil
	for _, data in pairs(state:all_player_criminals()) do
		local unit = data.unit
		if alive(unit) and unit:movement() then
			if not self:_is_inside(unit:movement():m_pos()) or not self:_check_instigator_rules(unit) then
				return nil
			end
			count = count + 1
			first = first or unit
		end
	end

	return count > 0 and first or nil
end

local function counter_value(element, id)
	local counter = element:get_mission_element(id)
	return counter and counter.counter_value and counter:counter_value()
end

local function carrying_painting()
	local all = managers.player:get_all_synced_carry() or {}

	for _, carry in pairs(all) do
		if type(carry) == "table" and carry.carry_id == PAINTING then
			return true
		end
	end

	return false
end

local function check_bags(self, t)
	local train = self:get_mission_element(TRAIN_AREA)
	local loose = 0

	for _, unit in ipairs(World:find_units_quick("all", 14)) do
		local carry = unit:carry_data()

		if carry and carry:carry_id() == PAINTING then
			loose = loose + 1

			local key = unit:key()
			local pos = unit:position()

			if not bags.done[key] and train and train:is_inside(pos) and not self:is_inside(pos) and not carry:is_linked_to_unit() then
				local rest = bags.rest[key]

				if rest and mvector3.distance_sq(rest.pos, pos) < 25 then
					if t - rest.t >= REST_TIME then
						bags.done[key] = true
						log("[FFTrainFix] painting bag resting in the train outside the table area, counting it")
						self:on_executed(unit)
					end
				else
					bags.rest[key] = { pos = mvector3.copy(pos), t = t }
				end
			end
		end
	end

	local placed, total = counter_value(self, BAG_COUNT), counter_value(self, BAG_TOTAL)

	if bags.forced or loose > 0 or not placed or not total or placed < 1 or placed == total or carrying_painting() or not managers.objectives:objective_is_active(PLACE_OBJECTIVE) then
		bags.settle_t = nil
		return
	end

	bags.settle_t = bags.settle_t or t + SETTLE_TIME

	if t >= bags.settle_t then
		bags.forced = true
		log("[FFTrainFix] all paintings placed but counted " .. tostring(placed) .. "/" .. tostring(total) .. ", continuing the trade")
		self:get_mission_element(BAG_COUNT):counter_operation_set(total)

		local check = self:get_mission_element(BAG_CHECK)

		if check then
			local player = managers.player:player_unit()
			check:on_executed(alive(player) and player or nil)
		end
	end
end

local orig_update_area = ElementAreaTrigger.update_area

function ElementAreaTrigger:update_area(...)
	orig_update_area(self, ...)

	if not Network:is_server() or not self._values.enabled then
		return
	end

	if self._fftf_bags then
		local t = Application:time()

		if t >= bags.next_t then
			bags.next_t = t + 0.5

			local ok, err = pcall(check_bags, self, t)

			if not ok and not bags.error_logged then
				bags.error_logged = true
				log("[FFTrainFix] bag check error: " .. tostring(err))
			end
		end

		return
	end

	if not self._fftf_train then
		return
	end

	local ok, unit = pcall(all_humans_inside, self)
	if ok and unit then
		log("[FFTrainFix] all players in train, completing objective")
		local player = managers.player:player_unit()
		self:on_executed(alive(player) and player or unit)
	end
end
