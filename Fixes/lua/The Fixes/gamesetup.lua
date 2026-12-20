TheFixesPreventer = TheFixesPreventer or {}
if not TheFixesPreventer.heist_fixes_everything then
	local path = (TheFixes and TheFixes.ModPath or ModPath) .. "levels/"
	for _, name in ipairs(file.GetFiles(path) or {}) do
		local level = name:match("^(.+)%.lua$")
		if level then
			FixesMerge.level_patch(level, {
				name = "The Fixes " .. level,
				setup = function()
					dofile(path .. name)
				end
			})
		end
	end
end
