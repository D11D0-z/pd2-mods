function isHost()
	if not Network then return false end
	return not Network:is_client()
end

local function say(text, color)
	managers.chat:_receive_message(1, "Overdrill Activator", text, color)
end

local DIFFICULTIES = { overkill_290 = true, sm_wish = true }

_toggleOverdrill = not _toggleOverdrill
if not _toggleOverdrill then
	say("Manual activation disabled", Color.red)
	return
end

local on_red2 = managers.job:current_level_id() == "red2"
local stealth = on_red2 and managers.groupai:state():whisper_mode()
if on_red2 and stealth and isHost() then
	say("Can not be activated during stealth!", Color.yellow)
elseif on_red2 and not stealth and DIFFICULTIES[Global.game_settings.difficulty] and isHost() then
	for _, script in pairs(managers.mission:scripts()) do
		for _, element in pairs(script:elements()) do
			for _, trigger in pairs(element:values().trigger_list or {}) do
				if trigger.notify_unit_sequence == "light_on" then
					element:on_executed()
					say("Overdrill activated.", tweak_data.system_chat_color)
					return
				end
			end
		end
	end
else
	say("Play Deathwish or above", Color.red)
end
