local _init = CopActionHurt.init
function CopActionHurt:init(action_desc, common_data)
    local unit = common_data.unit
    if not alive(unit) then
        return
    end
    local base = unit.base and unit:base()
    if not base then
        return
    end
    return _init(self, action_desc, common_data)
end
