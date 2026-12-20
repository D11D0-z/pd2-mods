local G = VHUDPlus.settings.GADGETS
local script = RequiredScript:lower()
local overrides = not G.DISABLE_OVERRIDES_TWEAKS

local mvec_set, mvec_set_static, mvec_mul = mvector3.set, mvector3.set_static, mvector3.multiply
local DEFAULT_ALPHA = { dot = 1, glow = 0.02, beam = 0.15 }

local function effect_settings(data, enabled)
	return enabled and data.rainbow.enabled and { frequency = data.rainbow.frequency } or false,
		data.pulse.enabled and { min = data.pulse.min, max = data.pulse.max, frequency = data.pulse.frequency } or false
end

local function rgb(t)
	return Vector3(t.r, t.g, t.b)
end

if overrides and script == "lib/units/weapons/weapongadgetbase" then
	WeaponGadgetBase.SPAWNED_UNITS = { laser = {}, flashlight = {} }
	WeaponGadgetBase.THEME_SETTINGS = { laser = G.laser, flashlight = G.flashlight }

	function WeaponGadgetBase.update_theme_setting(gadget, theme, feature, setting, value)
		WeaponGadgetBase.THEME_SETTINGS[gadget][theme][feature][setting] = value
		for _, unit in pairs(WeaponGadgetBase.SPAWNED_UNITS[gadget]) do
			unit:base():refresh_themes()
		end
	end

	local init = WeaponGadgetBase.init
	function WeaponGadgetBase:init(...)
		init(self, ...)
		self.GADGET_TYPE = self.GADGET_TYPE or "unknown"
		local spawned = WeaponGadgetBase.SPAWNED_UNITS[self.GADGET_TYPE]
		if spawned then
			spawned[self._unit:key()] = self._unit
		end
	end

	local destroy = WeaponGadgetBase.destroy
	function WeaponGadgetBase:destroy(...)
		local spawned = WeaponGadgetBase.SPAWNED_UNITS[self.GADGET_TYPE]
		if spawned then
			spawned[self._unit:key()] = nil
		end
		destroy(self, ...)
	end

	function WeaponGadgetBase:set_owner_unit(owner)
		if alive(owner) then
			if managers.criminals:character_data_by_unit(owner) then
				self:_set_theme("team")
			elseif owner == managers.player:player_unit() then
				self:_set_theme("player")
			end
		end
	end

	function WeaponGadgetBase:refresh_themes() end
	function WeaponGadgetBase:_set_theme() end
	function WeaponGadgetBase:_modify_color() end

	function WeaponGadgetBase:get_theme(theme)
		local themes = self._themes
		if themes then
			return theme and themes[theme] or not theme and (self._theme_type and themes[self._theme_type] or themes.default) or nil
		end
	end

	function WeaponGadgetBase:_update_effects(data, t)
		if not data then
			return
		end
		local color, intensity
		if data.rainbow then
			local r = t * 360 * data.rainbow.frequency
			color = self._vhp_rainbow or Vector3()
			self._vhp_rainbow = color
			mvec_set_static(color, (1 + math.sin(r)) / 2, (1 + math.sin(r + 120)) / 2, (1 + math.sin(r + 240)) / 2)
		end
		if data.pulse then
			intensity = math.lerp(data.pulse.min, data.pulse.max, 0.5 + 0.5 * math.sin(t * 180 * data.pulse.frequency))
		end
		if color or intensity then
			self:_modify_color(color, intensity)
		end
	end

elseif overrides and script == "lib/units/weapons/weaponlaser" then
	local function refresh_themes(self)
		local default = self._custom_color or Vector3(tweak_data.custom_colors.defaults.laser:unpack())
		for theme, data in pairs(WeaponGadgetBase.THEME_SETTINGS.laser or {}) do
			local beam = data.beam.enabled and rgb(data.beam) or default
			local rainbow, pulse = effect_settings(data, data.beam.enabled)
			self._themes[theme] = {
				light = data.dot.match_beam and beam or rgb(data.dot),
				glow = data.glow.match_beam and beam or rgb(data.glow),
				brush = beam,
				alpha = { dot = data.dot.a, glow = data.glow.a, beam = data.beam.a },
				rainbow = rainbow,
				pulse = pulse,
			}
		end
		self._current_intensity = 1
		self:_set_theme(self._theme_type)
	end

	local function compute_colors(self, light, glow, brush)
		local theme = self._themes[self._theme_type] or self._themes.default
		local alpha = theme and theme.alpha or DEFAULT_ALPHA
		local intensity = self._current_intensity or 1
		mvec_set(self._light_color, light or theme.light)
		mvec_mul(self._light_color, 10 * alpha.dot * intensity)
		mvec_set(self._light_glow_color, glow or theme.glow)
		mvec_mul(self._light_glow_color, 10 * alpha.glow * intensity)
		brush = brush or theme.brush
		self._brush_color = Color(alpha.beam * intensity, brush.x, brush.y, brush.z)
	end

	local function patch_laser(class, theme_type, apply)
		local init = class.init
		function class:init(...)
			init(self, ...)
			self._theme_type = theme_type
			self:refresh_themes()
		end

		local update = class.update
		function class:update(unit, t, dt, ...)
			update(self, unit, t, dt, ...)
			self:_update_effects(self._themes[self._theme_type], t, dt)
		end

		function class:set_color(color)
			self._custom_color = Vector3(color:unpack())
			self:refresh_themes()
		end

		function class:color()
			local theme = self._themes[self._theme_type] or self._themes.default
			if theme and theme.brush then
				return Color(theme.brush:unpack())
			end
			return self._custom_color or tweak_data.custom_colors.defaults.laser
		end

		function class:set_color_by_theme(type)
			self._theme_type = type
			self:_set_colors()
		end

		class.refresh_themes = refresh_themes

		function class:_set_theme(theme_id)
			self:set_color_by_theme(theme_id)
		end

		function class:_modify_color(color, intensity)
			self._current_intensity = intensity or self._current_intensity
			self:_set_colors(color, color, color)
		end

		function class:_set_colors(light, glow, brush)
			compute_colors(self, light, glow, brush)
			apply(self)
		end
	end

	patch_laser(WeaponLaser, "player", function(self)
		self._light:set_color(self._light_color)
		self._light_glow:set_color(self._light_glow_color)
		self._brush:set_color(self._brush_color)
	end)

	patch_laser(WeaponMultiLaser, "default", function(self)
		for _, light in ipairs(self._lights) do
			light:set_color(self._light_color)
		end
		for _, glow in ipairs(self._light_glows) do
			glow:set_color(self._light_glow_color)
		end
		self._brush:set_color(self._brush_color)
	end)

elseif overrides and script == "lib/units/weapons/weaponflashlight" then
	local set_color = WeaponFlashLight.set_color
	WeaponFlashLight._themes = {}

	local init = WeaponFlashLight.init
	function WeaponFlashLight:init(...)
		init(self, ...)
		self._theme_type = "player"
		self._intensity_modifier = 1
		self:refresh_themes()
	end

	local update = WeaponFlashLight.update
	function WeaponFlashLight:update(unit, t, dt, ...)
		update(self, unit, t, dt, ...)
		if not self:is_haunted() then
			self:_update_effects(self._themes[self._theme_type], t, dt)
		end
	end

	function WeaponFlashLight:set_color(color)
		if not self:is_haunted() then
			self._custom_color = Vector3(color:unpack())
			self:refresh_themes()
		end
	end

	function WeaponFlashLight:color()
		local theme = self._themes[self._theme_type]
		if theme and theme.light then
			return Color(theme.light:unpack())
		end
	end

	function WeaponFlashLight:set_owner_unit(owner, is_akimbo)
		self._intensity_modifier = is_akimbo and 0.5 or 1
		self.super.set_owner_unit(self, owner, is_akimbo)
	end

	function WeaponFlashLight:refresh_themes()
		local default = self._custom_color or Vector3(tweak_data.custom_colors.defaults.flashlight:unpack())
		for theme, data in pairs(WeaponGadgetBase.THEME_SETTINGS.flashlight or {}) do
			local rainbow, pulse = effect_settings(data, data.light.enabled)
			self._themes[theme] = {
				brightness = data.light.brightness,
				light = data.light.enabled and rgb(data.light) or default,
				angle = data.light.angle,
				range = data.light.range * 100,
				rainbow = rainbow,
				pulse = pulse,
			}
		end
		self._current_intensity = 1
		self:_set_theme(self._theme_type)
	end

	function WeaponFlashLight:_set_theme(theme_id)
		self._theme_type = theme_id
		local theme = not self:is_haunted() and self._themes[theme_id]
		if theme then
			self:_set_colors(theme.light)
			self._light:set_spot_angle_end(theme.angle)
			self._light:set_far_range(theme.range)
		end
	end

	function WeaponFlashLight:_modify_color(color, intensity)
		self._current_intensity = intensity or self._current_intensity
		self:_set_colors(color)
	end

	function WeaponFlashLight:_set_colors(light)
		local theme = self._themes[self._theme_type]
		light = light or theme and theme.light
		if light then
			local scale = (theme and theme.brightness or 1) * (self._current_intensity or 1) * (self._intensity_modifier or 1)
			set_color(self, Color(light.x, light.y, light.z) * scale)
		end
	end

elseif overrides and script == "lib/units/weapons/raycastweaponbase" then
	local setup = RaycastWeaponBase.setup
	function RaycastWeaponBase:setup(...)
		setup(self, ...)
		self:_update_gadget_owner(self._gadgets or self._has_gadget)
	end

	function RaycastWeaponBase:_update_gadget_owner(gadgets)
		if type(gadgets) ~= "table" then
			return
		end
		for _, id in ipairs(gadgets) do
			local part = self._parts[id]
			local base = part and alive(part.unit) and part.unit:base()
			if base and base.set_owner_unit then
				base:set_owner_unit(self._setup.user_unit, self.AKIMBO)
			end
		end
	end

elseif overrides and script == "lib/units/weapons/newnpcraycastweaponbase" then
	local setup = NewNPCRaycastWeaponBase.setup
	function NewNPCRaycastWeaponBase:setup(...)
		setup(self, ...)
		self:_update_gadget_owner(managers.weapon_factory:get_parts_from_weapon_by_type_or_perk("gadget", self._factory_id, self._blueprint))
	end

elseif overrides and script == "lib/units/weapons/npcraycastweaponbase" then
	local set_laser_enabled = NPCRaycastWeaponBase.set_laser_enabled
	function NPCRaycastWeaponBase:set_laser_enabled(...)
		set_laser_enabled(self, ...)
		if alive(self._laser_unit) then
			self._laser_unit:base():set_owner_unit(self._setup.user_unit, self.AKIMBO)
		end
	end

elseif overrides and script == "lib/units/weapons/sentrygunweapon" then
	local set_laser_state = SentryGunWeapon._set_laser_state
	function SentryGunWeapon:_set_laser_state(...)
		set_laser_state(self, ...)
		if alive(self._laser_unit) then
			self._laser_unit:base():set_owner_unit(self._unit, false)
		end
	end
end

local function lasers_on(self)
	if not G.LASER_AUTO_ON then
		return
	end
	for i, selection in ipairs(self._unit:inventory():available_selections()) do
		if selection.unit then
			selection.unit:base():set_gadget_on(i, true)
		end
	end
end

if script == "lib/units/weapons/newraycastweaponbase" then
	local on_enabled = NewRaycastWeaponBase.on_enabled
	function NewRaycastWeaponBase:on_enabled(...)
		on_enabled(self, ...)
		if not self._init_laser_state and self._assembly_complete then
			self:on_equip(managers.player:player_unit())
			self._init_laser_state = true
		end
	end

	local on_equip = NewRaycastWeaponBase.on_equip
	function NewRaycastWeaponBase:on_equip(user_unit, ...)
		if not self._init_laser_state and self._assembly_complete then
			self:_setup_laser(user_unit)
			self._init_laser_state = true
		end
		return on_equip(self, user_unit, ...)
	end

	function NewRaycastWeaponBase:_setup_laser()
		if self:is_npc() or not G.LASER_AUTO_ON or not self:has_gadget() then
			return
		end
		local laser = WeaponLaser.GADGET_TYPE or "laser"
		for i, part_id in ipairs(self._gadgets) do
			local part = self._parts[part_id]
			local base = part and part.unit and part.unit:base()
			if base and base.GADGET_TYPE == laser then
				self._last_gadget_idx = i
			end
		end
	end

elseif script == "lib/units/beings/player/states/playermaskoff" then
	local enter = PlayerMaskOff._enter
	function PlayerMaskOff:_enter(...)
		enter(self, ...)
		lasers_on(self)
	end

elseif script == "lib/units/beings/player/states/playerdriving" then
	for _, name in ipairs({ "_enter", "exit" }) do
		local original = PlayerDriving[name]
		PlayerDriving[name] = function(self, ...)
			original(self, ...)
			lasers_on(self)
		end
	end
end
