local _play_transition = MenuComponentManager.play_transition
function MenuComponentManager:play_transition(...)
    if not self._fullscreen_ws then
        return
    end
    return _play_transition(self, ...)
end
