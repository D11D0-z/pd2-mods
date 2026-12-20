if rawget(_G, "StutterLoadTimes") then
	return
end

local file = io.open("mods/saves/stutter_profiler.json", "r")
local text = file and file:read("*a") or ""

if file then
	file:close()
end

if not text:find('"load_timer"%s*:%s*true') or not (BLT and BLT.RunHookFile) then
	return
end

local clock = os.clock
local LT = { mods = {}, scripts = {}, stack = {}, t0 = clock() }
_G.StutterLoadTimes = LT

local run = BLT.RunHookFile

function BLT:RunHookFile(path, hook_data)
	local frame = { child = 0 }
	local stack = LT.stack
	local start = clock()

	stack[#stack + 1] = frame
	run(self, path, hook_data)
	stack[#stack] = nil

	LT.last_end = clock()
	local total = clock() - start
	local own = total - frame.child
	local parent = stack[#stack]
	local mod = hook_data.mod and hook_data.mod:GetName() or "?"
	local key = mod .. " | " .. tostring(hook_data.script)
	local m = LT.mods[mod] or { ms = 0, n = 0 }
	local s = LT.scripts[key] or 0

	if parent then
		parent.child = parent.child + total
	end

	m.ms = m.ms + own * 1000
	m.n = m.n + 1
	LT.mods[mod] = m
	LT.scripts[key] = s + own * 1000
end

local function sorted(map, value)
	local list = {}

	for name, v in pairs(map) do
		list[#list + 1] = { name = name, ms = value(v), v = v }
	end

	table.sort(list, function(a, b)
		return a.ms > b.ms
	end)

	return list
end

function LT.report()
	local SP = rawget(_G, "StutterProfiler")
	local out = io.open((SP and SP.REPORT_DIR or "mods/logs/stutter_profiler/") .. "load_times.txt", "a")

	if not out then
		return
	end

	local mods = sorted(LT.mods, function(v) return v.ms end)
	local scripts = sorted(LT.scripts, function(v) return v end)
	local total = 0

	for _, m in ipairs(mods) do
		total = total + m.ms
	end

	out:write(string.format("=== %s: hook scripts %.0f ms in %d mods ===\n", os.date("%Y-%m-%d %H:%M:%S"), total, #mods))
	out:write(string.format("first hook to last hook: %.0f ms; first hook to first update: %.0f ms\n", ((LT.last_end or LT.t0) - LT.t0) * 1000, (clock() - LT.t0) * 1000))
	out:write("per mod (own time, nested requires excluded):\n")

	for _, m in ipairs(mods) do
		out:write(string.format("  %8.1f ms  %s (%d scripts)\n", m.ms, m.name, m.v.n))
	end

	out:write("slowest scripts:\n")

	for i = 1, math.min(15, #scripts) do
		out:write(string.format("  %8.1f ms  %s\n", scripts[i].ms, scripts[i].name))
	end

	out:write("\n")
	out:close()

	if SP and SP.log then
		local top = {}

		for i = 1, math.min(5, #mods) do
			top[#top + 1] = string.format("%s %.0f ms", mods[i].name, mods[i].ms)
		end

		SP.log(string.format("load timer: mod hooks %.0f ms; slowest: %s (full list: %sload_times.txt)", total, table.concat(top, ", "), SP.REPORT_DIR))
	end
end
