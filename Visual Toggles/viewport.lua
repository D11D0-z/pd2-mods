local G = _G

dofile(G.ModPath .. "core.lua")

local VT = G.VisualToggles
local NS, SKY = VT.shadows, VT.sky

SKY.set_global()

if G.RequiredScript == "core/lib/managers/viewport/coreviewportmanager" then
	core:module("CoreViewportManager")

	if ViewportManager._vt_hooked then
		return
	end

	ViewportManager._vt_hooked = true

	local orig_init = ViewportManager.init

	function ViewportManager:init(...)
		orig_init(self, ...)
		SKY.set_global()
	end

	local orig_end_frame = ViewportManager.end_frame

	function ViewportManager:end_frame(...)
		local settings_applied = self._render_settings_change_map ~= nil

		orig_end_frame(self, ...)

		if settings_applied or not NS.swept then
			NS.swept = true
			NS.apply_all(self, settings_applied)
		end
	end

	return
end

core:module("CoreScriptViewport")

if _ScriptViewport._vt_hooked then
	return
end

_ScriptViewport._vt_hooked = true

local orig_init = _ScriptViewport.init

function _ScriptViewport:init(...)
	orig_init(self, ...)
	SKY.update(self)
	NS.apply(self)
end

local orig_set = _ScriptViewport.set_render_params

function _ScriptViewport:set_render_params(...)
	orig_set(self, ...)
	SKY.update(self)
end

local orig_replace_engine_vp = _ScriptViewport.replace_engine_vp

if orig_replace_engine_vp then
	function _ScriptViewport:replace_engine_vp(...)
		orig_replace_engine_vp(self, ...)

		self._ns_done = nil

		NS.apply(self)
	end
end
