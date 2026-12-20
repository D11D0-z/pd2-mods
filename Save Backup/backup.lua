if _G.SaveBackup then
	return
end

if not rawget(_G, "ModKit") then
	dofile("mods/Fixes/lua/Mod Kit/kit.lua")
end

local SB = {
	INTERVAL = 3600,
	KEEP = 20,
	CHECK_EVERY = 60,
	STEAM_BASE_HI = 76561197,
	STEAM_BASE_LO = 960265728
}
_G.SaveBackup = SB

local function log_msg(text)
	if log then
		log("[SaveBackup] " .. tostring(text))
	end
end

local function slash(path)
	path = path:gsub("\\", "/")
	return path:sub(-1) == "/" and path or (path .. "/")
end

function SB.backup_root()
	local local_app = os.getenv("LOCALAPPDATA")
	return local_app and (slash(local_app) .. "PAYDAY 2/save_backups/") or nil
end

function SB.account_id()
	local ok, sid = pcall(function()
		return Steam:userid()
	end)

	sid = ok and tostring(sid or "") or ""

	if not sid:match("^%d+$") or #sid < 10 then
		return nil
	end

	local hi, lo = tonumber(sid:sub(1, -10)), tonumber(sid:sub(-9))

	return string.format("%.0f", (hi - SB.STEAM_BASE_HI) * 1e9 + (lo - SB.STEAM_BASE_LO))
end

function SB.save_dir()
	local id = SB.account_id()
	local dir = id and ("../../../userdata/" .. id .. "/218620/remote/")

	if dir and file.DirectoryExists(dir) then
		return dir
	end
end

local function read_all(path)
	local f = io.open(path, "rb")

	if not f then
		return nil
	end

	local data = f:read("*all")
	f:close()

	return data
end

function SB.is_safe_target(path)
	local root = SB.backup_root()

	if type(path) ~= "string" or not root then
		return false
	end

	local p = path:gsub("\\", "/"):lower()
	local r = root:gsub("\\", "/"):lower()

	if p:sub(1, #r) ~= r or p:find("..", 1, true) or p:find("/userdata/", 1, true) or p:find("/payday 2/saves/", 1, true) then
		return false
	end

	local name = p:match("([^/]+)$")

	if p:sub(-1) ~= "/" and name and name:match("^save%d+%.sav$") then
		return p:match("^" .. r:gsub("%p", "%%%0") .. "%d%d%d%d%-%d%d%-%d%d_%d%d%-%d%d%-%d%d/save%d+%.sav$") ~= nil
	end

	return true
end

local function guard(path, action)
	if SB.is_safe_target(path) then
		return true
	end

	log_msg("refused to " .. action .. " outside the backup folder: " .. tostring(path))

	return false
end

local function make_dir(path)
	if guard(path, "create a folder") then
		file.CreateDirectory(path)
	end
end

local function write_all(path, data)
	if not guard(path, "write") then
		return false
	end

	local f = io.open(path, "wb")

	if not f then
		return false
	end

	f:write(data)
	f:close()

	return true
end

function SB.last_backup_time(root)
	local text = read_all(root .. "last_backup.txt")
	return tonumber(text or "") or 0
end

function SB.prune(root)
	local dirs = file.GetDirectories(root) or {}
	local backups = {}

	for _, name in pairs(dirs) do
		if name:match("^%d%d%d%d%-%d%d%-%d%d_%d%d%-%d%d%-%d%d$") then
			backups[#backups + 1] = name
		end
	end

	table.sort(backups)

	for i = 1, #backups - SB.KEEP do
		local dir = root .. backups[i] .. "/"

		if guard(dir, "delete") then
			io.remove_directory_and_files(dir)
		end
	end
end

function SB.backup()
	local root = SB.backup_root()
	local src = SB.save_dir()

	if not (root and src) then
		return false, "save folder or LOCALAPPDATA not found"
	end

	if not file.DirectoryExists(root) then
		make_dir(root)
	end

	local name = os.date("%Y-%m-%d_%H-%M-%S")
	local dest = root .. name .. "/"
	local copied = 0

	for _, f in pairs(file.GetFiles(src) or {}) do
		if f:match("^save%d+%.sav$") then
			local data = read_all(src .. f)

			if data and #data > 0 and data == read_all(src .. f) then
				if copied == 0 then
					make_dir(dest)
				end

				if write_all(dest .. f, data) then
					copied = copied + 1
				end
			end
		end
	end

	if copied == 0 then
		return false, "no save files copied"
	end

	write_all(root .. "last_backup.txt", tostring(os.time()))
	SB.prune(root)
	log_msg(string.format("backed up %d save files to %s", copied, dest))

	return true
end


local function tick()
	local now = os.time()
	local root = SB.backup_root()

	if not root or now - SB.last_backup_time(root) < SB.INTERVAL then
		return
	end

	local ok, done, err = pcall(SB.backup)

	if (not ok or not done) and not SB._failed_logged then
		SB._failed_logged = true
		log_msg("backup failed: " .. tostring(ok and err or done))
	end
end

ModKit.every("SaveBackup", SB.CHECK_EVERY, tick)
