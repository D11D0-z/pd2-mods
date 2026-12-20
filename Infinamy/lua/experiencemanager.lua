Hooks:PostHook(ExperienceManager, "load", "Infinamy_ExperienceManager_load", function(self)
	tweak_data.infamy:fill_ranks(Application:digest_value(self._global.rank, false))
end)

Hooks:PreHook(ExperienceManager, "set_current_rank", "Infinamy_ExperienceManager_set_current_rank", function(self, value)
	tweak_data.infamy:fill_ranks(value)
end)

local Infinamy_ExperienceManager_rank_icon = ExperienceManager.rank_icon
function ExperienceManager:rank_icon(rank)
	return Infinamy_ExperienceManager_rank_icon(self, math.min(Infinamy.HIGHEST_INF, rank))
end

local Infinamy_ExperienceManager_rank_icon_color = ExperienceManager.rank_icon_color
function ExperienceManager:rank_icon_color(rank)
	return Infinamy_ExperienceManager_rank_icon_color(self, math.min(Infinamy.HIGHEST_INF, rank))
end
