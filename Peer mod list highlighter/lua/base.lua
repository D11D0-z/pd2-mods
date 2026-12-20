if not PeerModListHighlights then
	_G.PeerModListHighlights = {}
end

PeerModListHighlights.savepath = SavePath .. 'PMLH_save.txt'
PeerModListHighlights.modpath = ModPath

PeerModListHighlights.settings = {
	include_mod_folder_player_menu = false,
	include_mod_folder_crimenet = true,
	include_mod_folder_join = false,
	profile_button = true,
	join_mods = true,
	Glistcolour1 = 0,
	Glistcolour2 = 255,
	Glistcolour3 = 100,
	Ylistcolour1 = 225,
	Ylistcolour2 = 200,
	Ylistcolour3 = 20,
	Rlistcolour1 = 200,
	Rlistcolour2 = 0,
	Rlistcolour3 = 0,

	menuDefaultColour = "default",
	crimenetDefaultColour = Color(0.8, 0.8, 0.8),
	joinListDefaultColour = Color(1, 1, 1, 1),

}

function PeerModListHighlights:loadlistcolours()
	PeerModListHighlights.greencolour = Color( 255, PeerModListHighlights.settings.Glistcolour1, PeerModListHighlights.settings.Glistcolour2, PeerModListHighlights.settings.Glistcolour3 ) / 255
	PeerModListHighlights.yellowcolour = Color( 255, PeerModListHighlights.settings.Ylistcolour1, PeerModListHighlights.settings.Ylistcolour2, PeerModListHighlights.settings.Ylistcolour3 ) / 255
	PeerModListHighlights.redcolour = Color( 255, PeerModListHighlights.settings.Rlistcolour1, PeerModListHighlights.settings.Rlistcolour2, PeerModListHighlights.settings.Rlistcolour3 ) / 255
end

function PeerModListHighlights:Save_listconfig()
    local file = io.open(SavePath .. 'PMLH_save_listsconfig.txt', 'w+')
    if file then
        file:write(json.encode(PeerModListHighlights.settings))
        file:close()
    end
end

function PeerModListHighlights:Load_listconfig()
    local file = io.open(SavePath .. 'PMLH_save_listsconfig.txt', 'r')
    if file then
        for k, v in pairs(json.decode(file:read('*all')) or {}) do
            PeerModListHighlights.settings[k] = v
        end
        file:close()
    end
end

PeerModListHighlights:Load_listconfig()
PeerModListHighlights:Save_listconfig()
PeerModListHighlights:loadlistcolours()

PeerModListHighlights.lists ={
	greenlist = {
		"SUPERBLT",
		"BEARDLIB"
	},
	yellowlist = {
		"NEWBIES GO BACK TO OVERKILL"
	},
	redlist = {
		"SILENT ASSASSIN"
	}
}

function PeerModListHighlights:save()
    local file = io.open(PeerModListHighlights.savepath, 'w+')
    if file then
        file:write(json.encode(PeerModListHighlights.lists))
        file:close()
    end
end

function PeerModListHighlights:load()
    local file = io.open(PeerModListHighlights.savepath, 'r')
    if file then
        for k, v in pairs(json.decode(file:read('*all')) or {}) do
            PeerModListHighlights.lists[k] = v
        end
        file:close()
    end
end

PeerModListHighlights.load()
PeerModListHighlights:save()

local PMLH_List_1 = PeerModListHighlights.lists.greenlist
local PMLH_List_2 = PeerModListHighlights.lists.yellowlist
local PMLH_List_3 = PeerModListHighlights.lists.redlist

function PeerModListHighlights:isModInGreen(text)
	return table.contains(PMLH_List_1, string.upper(text))
end

function PeerModListHighlights:isModInYellow(text)
	return table.contains(PMLH_List_2, string.upper(text))
end

function PeerModListHighlights:isModInRed(text)
	return table.contains(PMLH_List_3, string.upper(text))
end

function PeerModListHighlights:addModToList_1(local_pmlh_mod_name)
    local file = io.open(SavePath .. 'PMLH_save.txt', 'w+')
    if file then

		if not self:isModInGreen(local_pmlh_mod_name) then

			if self:isModInYellow(local_pmlh_mod_name) then
				table.delete(PMLH_List_2, string.upper(local_pmlh_mod_name))
			end

			if self:isModInRed(local_pmlh_mod_name) then
				table.delete(PMLH_List_3, string.upper(local_pmlh_mod_name))
			end

			table.insert(PMLH_List_1, string.upper(local_pmlh_mod_name))
			file:write(json.encode(self.lists))
			file:close()

		else

			table.delete(PMLH_List_1, string.upper(local_pmlh_mod_name))
			file:write(json.encode(self.lists))
			file:close()
		end
    end
end

function PeerModListHighlights:addModToList_2(local_pmlh_mod_name)
    local file = io.open(SavePath .. 'PMLH_save.txt', 'w+')
    if file then
		if not self:isModInYellow(local_pmlh_mod_name) then
			if self:isModInGreen(local_pmlh_mod_name) then
				table.delete(PMLH_List_1, string.upper(local_pmlh_mod_name))
			end
			if self:isModInRed(local_pmlh_mod_name) then
				table.delete(PMLH_List_3, string.upper(local_pmlh_mod_name))
			end
			table.insert(PMLH_List_2, string.upper(local_pmlh_mod_name))
			file:write(json.encode(self.lists))
			file:close()
		else
			table.delete(PMLH_List_2, string.upper(local_pmlh_mod_name))
			file:write(json.encode(self.lists))
			file:close()
		end
    end
end

function PeerModListHighlights:addModToList_3(local_pmlh_mod_name)
    local file = io.open(SavePath .. 'PMLH_save.txt', 'w+')
    if file then
		if not self:isModInRed(local_pmlh_mod_name) then
			if self:isModInYellow(local_pmlh_mod_name) then
				table.delete(PMLH_List_2, string.upper(local_pmlh_mod_name))
			end
			if self:isModInGreen(local_pmlh_mod_name) then
				table.delete(PMLH_List_1, string.upper(local_pmlh_mod_name))
			end
			table.insert(PMLH_List_3, string.upper(local_pmlh_mod_name))
			file:write(json.encode(self.lists))
			file:close()
		else
			table.delete(PMLH_List_3, string.upper(local_pmlh_mod_name))
			file:write(json.encode(self.lists))
			file:close()
		end
    end
end
