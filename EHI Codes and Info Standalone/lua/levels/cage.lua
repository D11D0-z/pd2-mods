local EHI = EHI_CAI
local trackers = {}
local names = {
    [Idstring("g_name_01")] = "Bob Rogers",
    [Idstring("g_name_02")] = "David Meizler",
    [Idstring("g_name_03")] = "Steven Jordan",
    [Idstring("g_name_04")] = "Karen T. Hanley",
    [Idstring("g_name_05")] = "Edward Black",
    [Idstring("g_name_06")] = "Cynthia Lopez",
    [Idstring("g_name_07")] = "Franci Collins",
    [Idstring("g_name_08")] = "Donald Alexander",
    [Idstring("g_name_09")] = "Michael Disarro",
    [Idstring("g_name_10")] = "Amy Herman",
    [Idstring("g_name_11")] = "Matthew Putnick",
    [Idstring("g_name_12")] = "Brandon Martinez",
    [Idstring("g_name_13")] = "David Buono",
    [Idstring("g_name_14")] = "Mary Brown",
    [Idstring("g_name_15")] = "Carson Daniels",
    [Idstring("g_name_16")] = "Marc Bailey",
    [Idstring("g_name_17")] = "Carolyn Worster",
}
trackers[100222] = EHI:AddCustomCode(function(self)
    local whiteboard = managers.worlddefinition:get_unit(101889)
    if not whiteboard then
        return
    end
    for object, name in pairs(names) do
        if whiteboard:get_object(object):visibility() then
            self._code:AddTracker({
                id = "EmployeeName",
                name = name,
                icons = { "wp_hack" },
                double_size = true,
                class = "EHINameTracker"
            })
            break
        end
    end
end)
trackers[100216] = { id = "EmployeeName", special_function = EHI.SpecialFunctions.RemoveTracker }

EHI.Mission:ParseMissionTriggers(trackers)
