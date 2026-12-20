if rawget(_G, "RecentPlayers") then
	return
end

if not rawget(_G, "ModKit") then
	dofile("mods/Fixes/lua/Mod Kit/kit.lua")
end

local RP = {
	MAX = 100,
	file = SavePath .. "recent_players.json",
	list = {}
}
_G.RecentPlayers = RP

function RP.log(text)
	log("[RecentPlayers] " .. text)
end

function RP.load()
	local data = ModKit.read_json(RP.file)

	if data and type(data.players) == "table" then
		local list = {}

		for _, p in ipairs(data.players) do
			if type(p) == "table" and p.id ~= nil and p.name ~= nil then
				list[#list + 1] = p
			end
		end

		RP.list = list
	end
end

function RP.save()
	ModKit.write_json(RP.file, { players = RP.list })
end

function RP.identifier(peer)
	if IS_PC then
		local id = peer:account_id()
		return id ~= nil and id ~= "" and tostring(id) or nil
	end

	return peer:name()
end

local function current_heist()
	local job = managers.job and managers.job:current_job_id()

	if job then
		return job
	end

	return Global.level_data and Global.level_data.level_id or nil
end

function RP.find(id)
	for i, p in ipairs(RP.list) do
		if p.id == id then
			return i, p
		end
	end
end

function RP.seen(peer, joined)
	local ok, id = pcall(RP.identifier, peer)

	if not ok or not id then
		return
	end

	local index, entry = RP.find(id)

	if index then
		table.remove(RP.list, index)
	else
		entry = { id = id, count = 0 }
	end

	entry.name = tostring(peer:name() or entry.name or id)

	local old_index, old = RP.find(RP.name_key(entry.name))

	if old_index then
		table.remove(RP.list, old_index)
		entry.count = (entry.count or 0) + (tonumber(old.count) or 0)
	end
	entry.platform = peer.account_type_str and peer:account_type_str() or entry.platform
	entry.time = os.time()

	local heist_ok, heist = pcall(current_heist)

	if heist_ok and heist then
		entry.heist = heist
	end

	if joined then
		entry.count = (entry.count or 0) + 1
	end

	table.insert(RP.list, 1, entry)

	for i = #RP.list, RP.MAX + 1, -1 do
		RP.list[i] = nil
	end

	RP.save()
end

function RP.ago(time)
	local s = os.time() - (tonumber(time) or 0)

	if s < 60 then
		return "just now"
	elseif s < 3600 then
		return math.floor(s / 60) .. " min ago"
	elseif s < 86400 then
		return math.floor(s / 3600) .. " h ago"
	end

	return math.floor(s / 86400) .. " d ago"
end

function RP.heist_name(heist)
	if not heist then
		return nil
	end

	local job = tweak_data.narrative and tweak_data.narrative.jobs and tweak_data.narrative.jobs[heist]
	local name_id = job and job.name_id

	if not name_id then
		local level = tweak_data.levels and tweak_data.levels[heist]
		name_id = level and level.name_id
	end

	if name_id and managers.localization:exists(name_id) then
		return managers.localization:text(name_id)
	end

	return tostring(heist)
end

function RP.name_key(name)
	return "name:" .. tostring(name)
end

RP.load()
