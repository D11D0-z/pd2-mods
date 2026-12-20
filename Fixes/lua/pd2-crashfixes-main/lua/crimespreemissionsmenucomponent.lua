local __get_mission_category = CrimeSpreeMissionButton._get_mission_category
function CrimeSpreeMissionButton:_get_mission_category(mission)
    if not mission or type(mission.add) ~= "number" then
        return "short"
    end
    return __get_mission_category(self, mission)
end
