if RequiredScript == "lib/units/enemies/cop/copbase" then
    if CopBase and CopBase.set_visibility_state and not CopBase._urd_hooked then
        CopBase._urd_hooked = true
        local set_visibility_state = CopBase.set_visibility_state

        function CopBase:set_visibility_state(stage, ...)
            local result = set_visibility_state(self, stage, ...)
            local unit = self._unit
            if not stage and alive(unit) then
                local enemies = managers.enemy and managers.enemy:all_enemies()
                if enemies and enemies[unit:key()] then
                    unit:set_visible(true)
                end
            end
            return result
        end
    end
elseif RequiredScript == "lib/setups/gamesetup" then
    ModKit.every("render-distance", 0.5, function()
        for _, data in pairs(managers.enemy:all_enemies()) do
            if alive(data.unit) then
                data.unit:set_visible(true)
            end
        end
    end, "game")
end
