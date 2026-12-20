local level = Global.level_data and Global.level_data.level_id or ""

local heist_xp = {
  branchbank = 400,
  jewelry_store = 400,
  firestarter_1 = 300,
  firestarter_3 = 500,
  watchdogs_1 = 200,
  alex_2 = 300,
  alex_3 = 500,
  welcome_to_the_jungle_1 = 400,
  welcome_to_the_jungle_1_night = 400,
  mallcrasher = 500,
  ukrainian_job = 600,
  four_stores = 1000,
  kenaz = 500,
  pex = 800,
  short1 = 1000,
  short2 = 1000,
  escape_cafe = 300,
  escape_cafe_day = 300,
  escape_garage = 300,
  escape_overpass = 300,
  escape_park = 300,
  escape_park_day = 300,
  escape_street = 300,
}
local bag_spec_xp = {
  dinner = { din_pig = 1000 },
  family = { money = 1000 },
  flat = { toothbrush = 1000 },
  framing_frame_3 = { old_wine = 1000 },
}
local bag_limit_xp = {
  kosugi = { limit = 16, xp = 500 },
  mia_2 = { limit = 10, xp = 1000 },
  chas = { limit = 14, xp = 1000 },
}
local small_loot_xp = {
  gen_atm = 250,
  slot_machine_payout = 250,
  spawn_bucket_of_money = 250,
  ring_band = 50,
  federali_medal = 50,
  money_bundle = 20,
  diamondheist_vault_bust = 20,
  diamondheist_vault_diamond = 20,
  diamondheist_big_diamond = 20,
  mus_small_artifact = 20,
  vault_loot_chest = 20,
  vault_loot_diamond_chest = 20,
  vault_loot_banknotes = 20,
  vault_loot_silver = 20,
  vault_loot_diamond_collection = 20,
  vault_loot_trophy = 20,
  vault_loot_gold = 20,
  vault_loot_cash = 20,
  vault_loot_coins = 20,
  vault_loot_ring = 20,
  vault_loot_jewels = 20,
}
local last_timestamp = 0

local function current_level_id()
  local job = managers.job
  local level_id = job and job.current_level_id and job:current_level_id()

  return level_id or (Global.level_data and Global.level_data.level_id) or level
end

local function award(xp)

  if xp and xp > 0 and managers.experience then
    managers.experience:mission_xp_award(xp)
  end
end

if LootManager and not LootManager._addlootxp_hooked then
  LootManager._addlootxp_hooked = true

  Hooks:PostHook(LootManager, "sync_secure_loot", "AddLootXP_LM_sync_secure_loot", function(self, carry_id, multiplier_level, silent, peer_id)
    local level_id = current_level_id()
    local is_small_loot = tweak_data.carry.small_loot and tweak_data.carry.small_loot[carry_id] or not tweak_data.carry[carry_id]

    if not is_small_loot then
      local add_xp = heist_xp[level_id] or bag_spec_xp[level_id] and bag_spec_xp[level_id][carry_id] or 0

      if bag_limit_xp[level_id] then
        local secured = self:get_secured_mandatory_bags_amount() + self:get_secured_bonus_bags_amount()
        add_xp = secured > bag_limit_xp[level_id].limit and bag_limit_xp[level_id].xp or add_xp
      end

      award(add_xp)
    else
      local add_xp = small_loot_xp[carry_id] or 0
      local session = managers.network and managers.network:session()
      local my_id = session and session:local_peer() and session:local_peer():id()
      local cur_time = TimerManager:game():time()

      if Network:is_client() and peer_id == my_id and last_timestamp == cur_time then
        add_xp = 0
      end

      last_timestamp = cur_time
      award(add_xp)
    end
  end)
end
