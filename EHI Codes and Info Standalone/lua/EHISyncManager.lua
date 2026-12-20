local EHI = EHI_CAI

local EHISyncManager = {}
if EHI.IsClient then
    EHISyncManager._load_sync = CallbackEventHandler:new()
    EHISyncManager._full_sync = CallbackEventHandler:new()
end

function EHISyncManager:init_finalize()
    if self._load_sync then
        managers.network:add_event_listener("EHISyncDropIn", "on_set_dropin", function()
            self._is_dropin = true
            managers.network:remove_event_listener("EHISyncDropIn")
        end)
    end
end

function EHISyncManager:AddLoadSyncFunction(f)
    if self._load_sync then
        self._load_sync:add(f)
    end
end

function EHISyncManager:AddFullSyncFunction(f)
    if self._full_sync then
        self._full_sync:add(f)
    end
end

function EHISyncManager:load()
    if self._is_dropin then
        self._load_sync:dispatch()
    else
        self._full_sync:dispatch()
    end
    self._full_sync:clear()
    self._full_sync = nil
    self._load_sync:clear()
    self._load_sync = nil
end

return EHISyncManager
