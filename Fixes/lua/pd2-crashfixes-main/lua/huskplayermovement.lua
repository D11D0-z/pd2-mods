local _update = HuskPlayerMovement.update
function HuskPlayerMovement:update(...)
    if type(self) ~= "table" then
        return
    end
    return _update(self, ...)
end
