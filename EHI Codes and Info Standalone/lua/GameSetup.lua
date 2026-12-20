local EHI = EHI_CAI
if EHI:CheckLoadHook("GameSetup") then
    return
end
local redirect =
{
    sahv2 = "sah",
    ["Auction Edit"] = "sah",
    ["Auction Heist No Rain"] = "sah",
    ["Auction Edit Rain"] = "sah",
    fexbetterspawns = "fex"
}
local level_id = Global.game_settings.level_id
local level = redirect[level_id] or level_id
redirect = nil
local file = io.open(string.format("%s%s%s.lua", EHI.LuaPath, "levels/", level))
if not file then
    return
end

managers.ehi_sync = blt.vm.dofile(EHI.LuaPath .. "EHISyncManager.lua")
managers.ehi_code = blt.vm.dofile(EHI.LuaPath .. "EHICodeManager.lua")
EHI.Mission = blt.vm.dofile(EHI.LuaPath .. "EHIMissionElementTrigger.lua")
EHI.Trigger = EHIMissionElementTrigger:__post_init()

Hooks:PostHook(GameSetup, "init_managers", "EHI_CAI_GameSetup_init_managers", function(_, managers, ...)
    managers.ehi_code:post_init()
end)

Hooks:PostHook(GameSetup, "init_finalize", "EHI_CAI_GameSetup_init_finalize", function(...)
    managers.ehi_sync:init_finalize()
    managers.ehi_code:init_finalize()
    EHI.Mission:init_finalize()

    loadstring(file:read("*a"))()
    file:close()
    EHI.Mission:InitElements()
end)

Hooks:PostHook(GameSetup, "load", "EHI_CAI_GameSetup_load_Post", function(...)
    managers.ehi_sync:load()
    EHI.Mission:load()
end)

function HUDManager:GetStoredWaypointData(id)
    return self._hud.stored_waypoints[id]
end

function HUDManager:AddEHIWaypoint(id, params)
    self:add_waypoint(id, params)
    return self:get_waypoint_data(id)
end

function HUDManager:AddWaypointSoft(id, data)
    self._hud.stored_waypoints[id] = data
end

if EHI:GetOption("show_waypoints") then
    Hooks:PostHook(HUDManager, "_setup_player_info_hud_pd2", "EHI_CAI_HUDManager_setup_player_info_hud_pd2", function(self, ...)
        managers.ehi_code:SetPlayerHUD(self:script(PlayerBase.PLAYER_INFO_HUD_PD2).panel)
    end)
end

Hooks:PostHook(HUDManager, "set_disabled", "EHI_CAI_HUDManager_set_disabled", function(...)
    managers.ehi_code:HUDVisibilityChanged(false)
end)

Hooks:PostHook(HUDManager, "set_enabled", "EHI_CAI_HUDManager_set_enabled", function(...)
    managers.ehi_code:HUDVisibilityChanged(true)
end)

Hooks:PreHook(HUDManager, "destroy", "EHI_CAI_HUDManager_destroy", function(...)
    managers.ehi_code:destroy()
end)

if _G.IS_VR and EHI:GetOption("show_trackers") then
    Hooks:PostHook(HUDManagerVR, "_init_tablet_gui", "EHI_CAI_HUDManagerVR__init_tablet_gui", function(self, ...)
        local main_panel = self._tablet_ws:panel()
        local ehi_main = main_panel:panel({
            name = "ehi_cai_page",
            x = main_panel:w() * 2
        })
        ehi_main:bitmap({
            name = "bg",
            layer = -2,
            texture = "guis/dlcs/vr/textures/pd2/pad_bg_l",
            w = main_panel:w(),
            h = main_panel:h()
        })
        for _, panel in ipairs(self._page_panels) do
            if panel:name() == "right_page" then

                panel:child("bg"):set_image("guis/dlcs/vr/textures/pd2/pad_bg")
                break
            end
        end
        table.insert(self._page_panels, ehi_main)
        self._pages.right.right = "ehi_cai"
        self._pages.ehi_cai = { left = "right" }
        managers.ehi_code:SetVRPanel(ehi_main)
    end)
end

Hooks:PostHook(GroupAIStateBase, "init", "EHI_CAI_GroupAIStateBase_init", function(self, ...)
    if self._queue_police_upd_task then
        self:add_listener("EHI_CAI_EnemyWeaponsHot", "enemy_weapons_hot", function()
            EHI:RunOnAlarmCallbacks()
            self:remove_listener("EHI_CAI_EnemyWeaponsHot")
        end)
    end
end)

Hooks:PostHook(GroupAIStateBase, "load", "EHI_CAI_GroupAIStateBase_load", function(self, ...)
    if self._queue_police_upd_task and self._enemy_weapons_hot then
        EHI:RunOnAlarmCallbacks()
        self:remove_listener("EHI_CAI_EnemyWeaponsHot")
    end
end)

Hooks:PostHook(IngameWaitingForPlayersState, "at_exit", "EHI_CAI_IngameWaitingForPlayersState", function(self, next_state, ...)
    if game_state_machine:verify_game_state(GameStateFilters.any_ingame_playing, next_state:name()) then
        managers.ehi_code:HUDVisibilityChanged(not Global.hud_disabled)
    end
end)

Hooks:PreHook(PrePlanningManager, "on_execute_preplanning", "EHI_CAI_PrePlanningManager_on_execute_preplanning", function(self, ...)
    if self:has_current_level_preplanning() then
        self._ehi_preplan_reserved = deep_clone(self._reserved_mission_elements)
        local winners = self:get_current_majority_votes()
        if winners then
            local preplan_voted = {}
            for _, data in pairs(winners) do
                local type, index = unpack(data)
                if type and index then
                    local element_id = self:get_mission_element_id(type, index)
                    if element_id then
                        preplan_voted[element_id] = true
                    end
                end
            end
            self._ehi_preplan_voted = preplan_voted
        end
    end
end)

function PrePlanningManager:IsAssetBought(asset_id)
    if not asset_id then
        return false
    elseif self._finished_preplan then
        local voted = self._finished_preplan[1]
        for _, assets in pairs(voted or {}) do
            if assets[asset_id] then
                return true
            end
        end
        local reserved = self._finished_preplan[2]
        for _, assets in pairs(reserved or {}) do
            if assets[asset_id] then
                return true
            end
        end
    elseif self._ehi_preplan_reserved and self._ehi_preplan_reserved[asset_id] then
        return true
    elseif self._ehi_preplan_voted and self._ehi_preplan_voted[asset_id] then
        return true
    end
    return false
end

local DisabledUnits = EHI._cache.DisabledUnits
Hooks:PostHook(ElementDisableUnit, "on_executed", "EHI_CAI_ElementDisableUnit_on_executed", function(self, ...)
    if not self._values.enabled then
        return
    end
    for _, unit in ipairs(self._units) do
        if alive(unit) then
            DisabledUnits[unit:unit_data().unit_id] = true
        end
    end
end)

Hooks:PostHook(ElementEnableUnit, "on_executed", "EHI_CAI_ElementEnableUnit_on_executed", function(self, ...)
    if not self._values.enabled then
        return
    end
    for _, unit in ipairs(self._units) do
        if alive(unit) then
            DisabledUnits[unit:unit_data().unit_id] = nil
        end
    end
end)

Hooks:PreHook(GamePlayCentralManager, "load", "EHI_CAI_GamePlayCentralManager_load", function(self, data, ...)
    EHI._cache.DisabledUnits = nil
    EHI._cache.DisabledUnits = {}
    DisabledUnits = EHI._cache.DisabledUnits
    local state = data.GamePlayCentralManager
    if state.mission_disabled_units then
        for id, _ in pairs(state.mission_disabled_units) do
            DisabledUnits[id] = true
        end
    end
end)

function GamePlayCentralManager:IsMissionUnitDisabled(id)
    return DisabledUnits[id]
end

function GamePlayCentralManager:IsMissionUnitEnabled(id)
    return not self:IsMissionUnitDisabled(id)
end
