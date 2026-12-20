local CLI = rawget(_G, "CivilianLogicIdle")

if not CLI or not FixesMerge.once(CLI, "fd_priority") then
	return
end

local REACT_IDLE = AIAttentionObject.REACT_IDLE

function CLI._get_priority_attention(data, attention_objects)
	local best_target, best_target_priority, best_target_reaction

	for u_key, attention_data in pairs(attention_objects) do
		if not attention_data.identified then
		elseif attention_data.pause_expire_t then
			if data.t > attention_data.pause_expire_t and (not attention_data.settings.attract_chance or math.random() < attention_data.settings.attract_chance) then
				attention_data.pause_expire_t = nil
			end
		elseif attention_data.stare_expire_t and data.t > attention_data.stare_expire_t then
			if attention_data.settings.pause then
				attention_data.stare_expire_t = nil
			end
		else
			local reaction = attention_data.settings.reaction
			local distance = attention_data.dis

			if reaction and (not best_target_reaction or reaction >= best_target_reaction) and not (distance < 150 and reaction == REACT_IDLE) then
				if data.current_attention and data.current_attention.u_key == u_key then
					distance = distance * 0.8
				end

				if not best_target or reaction > best_target_reaction or distance < best_target_priority then
					best_target = attention_data
					best_target_reaction = reaction
					best_target_priority = distance
				end
			end
		end
	end

	return best_target, best_target_reaction
end
