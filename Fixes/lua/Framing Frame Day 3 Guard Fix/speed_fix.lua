local FM = FixesMerge

if not FM.once(FM, "ff3_speed") then
	return
end

local LEVEL = "framing_frame_3"

local FAST_LINKS = {
	[100683] = { [100407] = 0 },
	[100293] = { [100590] = 0 },
	[100698] = { [100593] = 0 },
	[100593] = { [100699] = 0 },
	[100755] = { [100756] = 0 },
	[100750] = { [100841] = 0, [100756] = 0 },
	[100757] = { [100758] = 0 }
}

local COKE_DONE = 100740
local COKE_START = 101004
local COKE_THROW_AREA = 101009
local AFTER_COKE = { 100755, 100758, 104156 }
local RUN_ONCE = { [100755] = true, [100758] = true, [104156] = true }

FM.element_delays(LEVEL, FAST_LINKS)

local function wrap(element, after)
	local orig = element.on_executed

	element.on_executed = function(s, instigator, ...)
		local enabled = s._values.enabled
		local r = orig(s, instigator, ...)

		if enabled then
			local ok, err = pcall(after, s, instigator)

			if not ok then
				log("[FF3SpeedFix] error: " .. tostring(err))
			end
		end

		return r
	end
end

local function patch_level(mm)
	local elements = {}
	local scripts = mm._scripts

	for _, script in pairs(scripts) do
		for id, element in pairs(script._elements or {}) do
			elements[id] = element
		end
	end

	if not elements[COKE_DONE] then
		return false
	end

	for id in pairs(RUN_ONCE) do
		local element = elements[id]

		if element then
			local orig = element.on_executed

			element.on_executed = function(s, ...)
				if s._ff3s_ran then
					return
				end

				if s._values.enabled then
					s._ff3s_ran = true
				end

				return orig(s, ...)
			end
		end
	end

	wrap(elements[COKE_DONE], function(_, instigator)
		for _, id in ipairs(AFTER_COKE) do
			local element = elements[id]

			if element then
				element:on_executed(instigator)
			end
		end

		log("[FF3SpeedFix] all coke placed: vault computer and escape started")
	end)

	if elements[COKE_START] and elements[COKE_THROW_AREA] then
		wrap(elements[COKE_START], function()
			local player = managers.player and managers.player:player_unit()

			elements[COKE_THROW_AREA]:on_executed(alive(player) and player or nil)
			log("[FF3SpeedFix] coke drop started")
		end)
	end

	log("[FF3SpeedFix] patched day 3 mission")

	return true
end

FM.on_mission_ready(LEVEL, function(mm)
	if Network:is_server() then
		return patch_level(mm)
	end
end)
