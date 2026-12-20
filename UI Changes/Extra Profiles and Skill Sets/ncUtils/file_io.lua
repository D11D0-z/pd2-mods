ncUtils.FileIO = {}

function ncUtils.FileIO:normalize(path)
	path = path:gsub("\\", "/")
	path = path:gsub("/+", "/")
	path = path:gsub("/+$", "")
	return path
end

function ncUtils.FileIO:_is_valid(path)

	if path == "" or path == "/" or path:match("^/") then
		return false
	end

	return true
end

function ncUtils.FileIO:_can_mutate(path)

	if ncUtils.devmode then
		return true
	end

	if path == "." then
		return false
	end

	if path:find(":", 1, true) then
		return false
	end

	local has_target = false
	for part in path:gmatch("[^/]+") do
		if part == ".." then
			return false
		elseif part ~= "." then
			has_target = true
		end
	end
	if not has_target then
		return false
	end

	return true
end

function ncUtils.FileIO:file_exists(path)
	path = self:normalize(path)
	if not self:_is_valid(path) then
		return nil
	end

	return file.FileExists(path)
end

function ncUtils.FileIO:folder_exists(path)
	path = self:normalize(path)
	if not self:_is_valid(path) then
		return nil
	end

	return file.DirectoryExists(path)
end

function ncUtils.FileIO:path_exists(path)
	path = self:normalize(path)
	if not self:_is_valid(path) then
		return nil
	end

	return file.FileExists(path) or file.DirectoryExists(path)
end

function ncUtils.FileIO:get_files(path)
	path = self:normalize(path)
	if not self:_is_valid(path) then
		return nil
	end

	if not file.DirectoryExists(path) then
		return nil
	end

	return file.GetFiles(path)
end

function ncUtils.FileIO:get_folders(path)
	path = self:normalize(path)
	if not self:_is_valid(path) then
		return nil
	end

	if not file.DirectoryExists(path) then
		return nil
	end

	return file.GetDirectories(path)
end

function ncUtils.FileIO:_get_parent_directory(path)
	return path:match("^(.*)/[^/]+$")
end

function ncUtils.FileIO:_create_parent_directory(path)
	local parent = self:_get_parent_directory(path)
	if not parent or parent == "." or file.DirectoryExists(parent) then
		return true
	end

	return self:create_folder(parent)
end

function ncUtils.FileIO:create_folder(path)
	path = self:normalize(path)
	if not self:_is_valid(path) then
		return false
	end

	if not self:_can_mutate(path) then
		log("[ncUtils] FileIO:create_folder() mutation path not permitted: " .. path)
		return false
	end

	if file.FileExists(path) or file.DirectoryExists(path) then
		return false
	end

	if not self:_create_parent_directory(path) then
		return false
	end

	return file.CreateDirectory(path)
end

function ncUtils.FileIO:create_file(path)
	path = self:normalize(path)
	if not self:_is_valid(path) then
		return false
	end

	if not self:_can_mutate(path) then
		log("[ncUtils] FileIO:create_file() mutation path not permitted: " .. path)
		return false
	end

	if file.FileExists(path) or file.DirectoryExists(path) then
		return false
	end

	if not self:_create_parent_directory(path) then
		return false
	end

	local file = io.open(path, "w")
	if file then
		return file:close() ~= nil
	end

	return false
end

function ncUtils.FileIO:delete_file(path, ikwid)
	if ikwid ~= true then
		return false
	end

	path = self:normalize(path)
	if not self:_is_valid(path) then
		return false
	end

	if not self:_can_mutate(path) then
		log("[ncUtils] FileIO:delete_file() mutation path not permitted: " .. path)
		return false
	end

	if not file.FileExists(path) then
		return false
	end

	return os.remove(path) ~= nil
end

function ncUtils.FileIO:delete_folder(path, ikwid)
	if ikwid ~= true then
		return false
	end

	path = self:normalize(path)
	if not self:_is_valid(path) then
		return false
	end

	if not self:_can_mutate(path) then
		log("[ncUtils] FileIO:delete_folder() mutation path not permitted: " .. path)
		return false
	end

	if not file.DirectoryExists(path) then
		return false
	end

	return self:_delete_folder(path)
end

function ncUtils.FileIO:_delete_folder(path)
	local result = true

	local files = file.GetFiles(path)
	for _, file in ipairs(files) do
		local file_path = path .. "/" .. file
		result = (os.remove(file_path) ~= nil) and result
	end

	local dirs = file.GetDirectories(path)
	for _, dir in ipairs(dirs) do
		result = self:_delete_folder(path .. "/" .. dir) and result
	end

	return file.RemoveDirectory(path) and result
end

function ncUtils.FileIO:copy_file(old_path, new_path)
	old_path = self:normalize(old_path)
	new_path = self:normalize(new_path)

	if not self:_is_valid(old_path) or not self:_is_valid(new_path) then
		return false
	end

	if not self:_can_mutate(new_path) then
		log("[ncUtils] FileIO:copy_file() mutation path not permitted: " .. new_path)
		return false
	end

	if not file.FileExists(old_path) then
		return false
	end

	if file.FileExists(new_path) or file.DirectoryExists(new_path) then
		return false
	end

	local source_file = io.open(old_path, "rb")
	if not source_file then
		return false
	end
	local source_data = source_file:read("*all")
	if not source_file:close() or source_data == nil then
		return false
	end

	if not self:_create_parent_directory(new_path) then
		return false
	end

	local destination_file = io.open(new_path, "wb")
	if not destination_file then
		return false
	end

	local success = destination_file:write(source_data)
	local closed = destination_file:close()
	return success ~= nil and closed ~= nil
end

function ncUtils.FileIO:move_file(old_path, new_path)
	old_path = self:normalize(old_path)
	new_path = self:normalize(new_path)

	if not self:_is_valid(old_path) or not self:_is_valid(new_path) then
		return false
	end

	if not self:_can_mutate(old_path) then
		log("[ncUtils] FileIO:move_file() mutation path not permitted: " .. old_path)
		return false
	end

	if not self:_can_mutate(new_path) then
		log("[ncUtils] FileIO:move_file() mutation path not permitted: " .. new_path)
		return false
	end

	if not file.FileExists(old_path) then
		return false
	end

	if file.FileExists(new_path) or file.DirectoryExists(new_path) then
		return false
	end

	if not self:_create_parent_directory(new_path) then
		return false
	end

	return os.rename(old_path, new_path) ~= nil
end

function ncUtils.FileIO:move_folder(old_path, new_path)
	old_path = self:normalize(old_path)
	new_path = self:normalize(new_path)

	if not self:_is_valid(old_path) or not self:_is_valid(new_path) then
		return false
	end

	if not self:_can_mutate(old_path) then
		log("[ncUtils] FileIO:move_folder() mutation path not permitted: " .. old_path)
		return false
	end

	if not self:_can_mutate(new_path) then
		log("[ncUtils] FileIO:move_folder() mutation path not permitted: " .. new_path)
		return false
	end

	if not file.DirectoryExists(old_path) then
		return false
	end

	if file.FileExists(new_path) or file.DirectoryExists(new_path) then
		return false
	end

	if not self:_create_parent_directory(new_path) then
		return false
	end

	return file.MoveDirectory(old_path, new_path)
end

function ncUtils.FileIO:save_json(path, data, overwrite)
	path = self:normalize(path)
	if not self:_is_valid(path) then
		return false
	end

	if not self:_can_mutate(path) then
		log("[ncUtils] FileIO:save_json() mutation path not permitted: " .. path)
		return false
	end

	if type(data) ~= "table" then
		log(string.format("[ncUtils] FileIO:save_json() expected table, got %s: %s", type(data), path))
		return false
	end

	if file.DirectoryExists(path) then
		return false
	end

	if overwrite ~= true and file.FileExists(path) then
		return false
	end

	local encode_ok, encoded_data = pcall(json.encode, data)
	if not encode_ok or not encoded_data then
		return false
	end

	if not self:_create_parent_directory(path) then
		return false
	end

	local file = io.open(path, "w")
	if not file then
		return false
	end

	local success = file:write(encoded_data)
	return file:close() ~= nil and success ~= nil
end

function ncUtils.FileIO:load_json(path)
	path = self:normalize(path)
	if not self:_is_valid(path) then
		return nil
	end

	local file = io.open(path, "r")
	if not file then
		return nil
	end

	local contents = file:read("*all")
	if not file:close() or contents == nil then
		return nil
	end

	local data = json.decode(contents)

	if data ~= nil and type(data) ~= "table" then
		log(string.format("[ncUtils] FileIO:load_json() expected decoded table, got %s: %s", type(data), path))
		return nil
	end

	return data
end
