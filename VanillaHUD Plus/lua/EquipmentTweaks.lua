local script = RequiredScript:lower()
local E = VHUDPlus.settings.EQUIPMENT

local function stealth()
	return managers.groupai:state():whisper_mode()
end

if script == "lib/units/weapons/sentrygunweapon" then
	local function post_init_id(self)
		return "Sentry_post_init_" .. tostring(self._unit:key())
	end

	local init = SentryGunWeapon.init
	function SentryGunWeapon:init(...)
		init(self, ...)
		if tweak_data.blackmarket.deployables[self._unit:base():get_type()] then
			managers.enemy:add_delayed_clbk(post_init_id(self), callback(self, self, "post_init"), Application:time() + 0.1)
		end
	end

	function SentryGunWeapon:post_init()
		local owned = self._unit:base():is_owner()
		self._laser_align = self._unit:get_object(Idstring("fire"))
		self:set_laser_enabled(owned and "player_sentry" or "team_sentry")
		if not (owned and E.SENTRY_AUTO_AP and managers.player:has_category_upgrade("sentry_gun", "ap_bullets")) then
			return
		end
		if alive(self._fire_mode_unit) and alive(self._unit) then
			local interaction = self._fire_mode_unit:interaction()
			if interaction and interaction:can_interact(managers.player:player_unit()) then
				self:_set_fire_mode(true)
				self._unit:network():send("sentrygun_sync_armor_piercing", self._use_armor_piercing)
				self._unit:event_listener():call("on_switch_fire_mode", self._use_armor_piercing)
			end
		end
	end

	local destroy = SentryGunWeapon.destroy
	function SentryGunWeapon:destroy(...)
		managers.enemy:remove_delayed_clbk(post_init_id(self))
		destroy(self, ...)
	end

elseif script == "lib/units/equipment/ecm_jammer/ecmjammerbase" then
	local function listener_id(self)
		return "ECMContour_whisper_mode_listener" .. tostring(self._unit:key())
	end

	local contour_interaction = ECMJammerBase.contour_interaction

	local setup = ECMJammerBase.setup
	function ECMJammerBase:setup(...)
		setup(self, ...)
		if E.ECM_FEEDBACK_STEALTH_DISABLED and stealth() then
			local owner, player = self:owner(), managers.player:player_unit()
			if alive(owner) and alive(player) and owner:key() == player:key() then
				managers.gameinfo:register_listener(listener_id(self), "whisper_mode", "change", callback(self, self, "_whisper_mode_change"))
			end
		end
	end

	function ECMJammerBase:contour_interaction(...)
		if not (E.ECM_FEEDBACK_STEALTH_DISABLED and stealth()) then
			contour_interaction(self, ...)
		end
	end

	local destroy = ECMJammerBase.destroy
	function ECMJammerBase:destroy(...)
		managers.gameinfo:unregister_listener(listener_id(self), "whisper_mode", "change")
		destroy(self, ...)
	end

	function ECMJammerBase:_whisper_mode_change(event, key, status)
		if not status then
			contour_interaction(self)
		end
	end

elseif script == "lib/units/interactions/interactionext" then
	local interact_start = BaseInteractionExt.interact_start
	function BaseInteractionExt:interact_start(player, data, ...)
		local t = Application:time()
		if E.SHAPED_CHARGE_STEALTH_DISABLED and self._tweak_data.required_deployable == "trip_mine" and stealth()
				and t - (self._last_shaped_charge_t or 0) >= E.SHAPED_CHARGE_TIMEOUT then
			self._last_shaped_charge_t = t
			return false
		end
		if E.KEYCARD_DOORS_DISABLED and self.tweak_data == "hold_close_keycard"
				and t - (self._last_hold_close_keycard_t or 0) >= E.KEYCARD_DOORS_TIMEOUT then
			self._last_hold_close_keycard_t = t
			return false
		end
		return interact_start(self, player, data, ...)
	end

	for _, name in ipairs({ "can_interact", "can_select" }) do
		local original = ECMJammerInteractionExt[name]
		ECMJammerInteractionExt[name] = function(self, ...)
			if E.ECM_FEEDBACK_STEALTH_DISABLED and stealth() then
				return false
			end
			return original(self, ...)
		end
	end
end
