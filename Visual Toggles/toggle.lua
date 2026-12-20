local VT = rawget(_G, "VisualToggles")

if not VT then
	return
end

VT.set("fullbright", not VT.settings.fullbright)

if managers and managers.hud and managers.hud.show_hint then
	managers.hud:show_hint({ text = "Fullbright " .. (VT.settings.fullbright and "ON" or "OFF") })
end
