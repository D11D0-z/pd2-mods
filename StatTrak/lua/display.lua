dofile(ModPath .. 'lua/core.lua')

-- Optional speed-up: rebuild the counter as soon as a gun is built or
-- changed. The 0.25 s scan in core.lua finds guns without these hooks, so a
-- function that doesn't exist yet when this file runs is skipped quietly.
local ST = StatTrak
if not NewRaycastWeaponBase then return end
ST._weapon_hooks = ST._weapon_hooks or {}

local function check(self)
	ST:check_weapon(self)
end

local function hook(kind, name, f)
	if ST._weapon_hooks[name] or not rawget(NewRaycastWeaponBase, name) then return end
	ST._weapon_hooks[name] = true
	if kind == 'post' then
		Hooks:PostHook(NewRaycastWeaponBase, name, 'StatTrak_' .. name, f)
	else
		Hooks:PreHook(NewRaycastWeaponBase, name, 'StatTrak_' .. name, f)
	end
end

for _, name in ipairs({ 'clbk_assembly_complete', 'setup', 'change_blueprint', 'change_part', 'remove_part', 'remove_part_by_type' }) do
	hook('post', name, check)
end

hook('pre', 'pre_destroy', function(self)
	ST:remove_display(self)
end)
