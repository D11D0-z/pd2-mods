local id = ModPath .. "\t" .. RequiredScript

local _add_occlusion = _OcclusionManager.add_occlusion
function _OcclusionManager:add_occlusion(unit)
    if not alive(unit) then
        return
    end

    local objects = unit:get_objects_by_type(self._model_ids)
    for k, v in pairs(objects or {}) do
        if type(v) ~= "userdata" then
            log(id..string.format(" [%s] %s isn't userdata", tostring(k), tostring(v)))
            return
        end
    end
    return _add_occlusion(self, unit)
end
