if _G.IS_VR or ChallengesManagerRes or not VHUDPlus.settings.EQUIPMENT.ENABLE_BURSTMODE
		or Global.load_level == true and Global.game_settings.level_id == "modders_devmap" then
	return
end

local script = RequiredScript
local IDS_SINGLE, IDS_AUTO, IDS_BURST = Idstring("single"), Idstring("auto"), Idstring("burst")
local DEFAULT_SHELL = "effects/payday2/particles/weapons/shells/shell_556"

local function cycle_toggable(self, skip_post_event)
	local modes = self._toggable_fire_modes
	local index = table.index_of(modes, self._fire_mode)
	if index <= 0 then
		return false
	end
	index = index % #modes + 1
	self._fire_mode = modes[index]
	if not skip_post_event then
		self._sound_fire:post_event(index % 2 == 0 and "wp_auto_switch_on" or "wp_auto_switch_off")
	end
	local data = self._fire_mode_data[self._fire_mode:key()]
	self:change_fire_effect(data and (self._silencer and data.muzzleflash_silenced or data.muzzleflash))
	self:change_trail_effect(data and data.trail_effect)
	self:call_on_digital_gui("set_firemode", self:fire_mode())
	self:update_firemode_gui_ammo()
	return true
end

local NEXT_MODE = { [IDS_SINGLE:key()] = IDS_BURST, [IDS_BURST:key()] = IDS_AUTO }

local function cycle_default(self, skip_post_event)
	local next_mode = NEXT_MODE[self._fire_mode:key()] or IDS_SINGLE
	self._fire_mode = next_mode
	if not skip_post_event then
		self._sound_fire:post_event(next_mode == IDS_SINGLE and "wp_auto_switch_off" or "wp_auto_switch_on")
	end
	return true
end

local function toggle_alt_fire(self, skip_post_event)
	local alt = self._alt_fire_data
	self._alt_fire_active = not self._alt_fire_active
	if alt.shell_ejection then
		self._shell_ejection_effect = Idstring(self._alt_fire_active and alt.shell_ejection or self:weapon_tweak_data().shell_ejection or DEFAULT_SHELL)
		self._shell_ejection_effect_table = { effect = self._shell_ejection_effect, parent = self._obj_shell_ejection }
	end
	if not skip_post_event then
		self._sound_fire:post_event(self._alt_fire_active and "wp_auto_switch_on" or "wp_auto_switch_off")
	end
	self:update_damage()
	return true
end

local function add_burst_mode(class)
	local init = class.init
	function class:init(unit)
		init(self, unit)
		local fire_mode_data = self:weapon_tweak_data().fire_mode_data
		local modes = self._toggable_fire_modes
		if modes and fire_mode_data and fire_mode_data.toggable and not table.contains(modes, IDS_BURST) then
			modes[#modes + 1] = IDS_BURST
		end
	end

	local toggle_firemode = Hooks:GetFunction(class, "toggle_firemode")
	Hooks:OverrideFunction(class, "toggle_firemode", function(self, skip_post_event, ...)
		if not self._locked_fire_mode and self:can_toggle_firemode() then
			if self._toggable_fire_modes then
				return cycle_toggable(self, skip_post_event)
			end
			return cycle_default(self, skip_post_event)
		elseif self._alt_fire_data then
			return toggle_alt_fire(self, skip_post_event)
		end
		return toggle_firemode(self, skip_post_event, ...)
	end)
end

if script == "lib/units/weapons/newraycastweaponbase" then
	add_burst_mode(NewRaycastWeaponBase)

elseif script == "lib/units/weapons/akimboweaponbase" then
	add_burst_mode(AkimboWeaponBase)

elseif script == "lib/managers/hudmanagerpd2" then
	HUDManager._USE_BURST_MODE = true
	HUDManager.set_teammate_weapon_firemode_burst = HUDManager.set_teammate_weapon_firemode_burst or function(self, id)
		self._teammate_panels[HUDManager.PLAYER_PANEL]:set_weapon_firemode_burst(id)
	end

elseif script == "lib/managers/hud/hudteammate" then
	HUDTeammate.set_weapon_firemode_burst = HUDTeammate.set_weapon_firemode_burst or function(self, id)
		local panel = self._player_panel:child("weapons_panel"):child(id == 1 and "secondary_weapon_panel" or "primary_weapon_panel")
		local selection = panel:child("weapon_selection")
		if alive(selection) then
			local single, auto = selection:child("firemode_single"), selection:child("firemode_auto")
			if alive(single) and alive(auto) then
				single:show()
				auto:show()
			end
		end
	end
end
