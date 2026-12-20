local BB = _G.BigBankDepositPatternHighlighter
local config = BB.shared.config
local util = BB.shared.util

local WALL_UNIT_KEYS = config.game_ids.WALL_UNIT_KEYS
local is_alive = util.is_alive

function BB:OnCensusUnit(unit)
	if not is_alive(unit) then
		return
	end

	if WALL_UNIT_KEYS[unit:name():key()] then
		local known = self.deposit_walls[unit:key()]
		self:RegisterPotentialDepositWall(unit)

		if not known and self.deposit_walls[unit:key()] then
			for _, box in pairs(self.deposit_boxes) do
				if not box.wall then
					self:RegisterDepositBox(box.unit, box.interaction)
				end
			end
		end
	end

	local interaction = unit.interaction and unit:interaction()

	if interaction and self:IsDepositInteraction(unit, interaction) then
		self:RegisterDepositBox(unit, interaction)
	end

	if self.ObserveCarryUnit then
		self:ObserveCarryUnit(unit)
	end
end

function BB:WatchWorld()
	if self.census_watching then
		return
	end

	self.census_watching = true

	ModKit.on_unit("BigBankDepositPatternHighlighter", function(unit)
		BB:OnCensusUnit(unit)
	end)

	local ext = rawget(_G, "BaseInteractionExt")

	if ext and not ext.bbbph_watched then
		ext.bbbph_watched = true

		local function changed(interaction)
			if BB.census_watching and BB:IsBigBank() then
				BB:OnCensusUnit(interaction._unit)
			end
		end

		Hooks:PostHook(ext, "set_tweak_data", "BBBPH_interaction_tweak", changed)
		Hooks:PostHook(ext, "set_active", "BBBPH_interaction_active", changed)
	end
end
