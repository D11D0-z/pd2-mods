if core then
	core:module("CoreEvent")
end

local _add = CallbackHandler.add
function CallbackHandler:add(f, interval, times)
	if type(interval) ~= "number" then
		interval = 5
	end
	return _add(self, f, interval, times)
end
