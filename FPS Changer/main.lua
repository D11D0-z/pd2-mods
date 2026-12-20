local current_fps = managers.user:get_setting("fps_cap")
if "30" == tostring(current_fps) then
	managers.user:set_setting("fps_cap", 300, false)
else
	managers.user:set_setting("fps_cap", 30, false)
end
