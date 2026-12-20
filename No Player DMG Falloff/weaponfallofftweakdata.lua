local KEEP_RANGE_BONUSES = true

local function no_penalty(multiplier)
	if type(multiplier) ~= "number" then
		return 1
	end

	if KEEP_RANGE_BONUSES then
		return math.max(multiplier, 1)
	end

	return 1
end

if WeaponFalloffTemplate and not WeaponFalloffTemplate._no_player_falloff_hooked then
	WeaponFalloffTemplate._no_player_falloff_hooked = true

	local setup_original = WeaponFalloffTemplate.setup_weapon_falloff_templates

	function WeaponFalloffTemplate.setup_weapon_falloff_templates(...)
		local templates = setup_original(...)

		if type(templates) == "table" then
			for _, template in pairs(templates) do
				if type(template) == "table" then
					template.near_multiplier = no_penalty(template.near_multiplier)
					template.far_multiplier = no_penalty(template.far_multiplier)
				end
			end
		end

		return templates
	end
end
