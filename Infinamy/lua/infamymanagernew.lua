local Infinamy_InfamyManager_get_infamy_card_id_and_rect = InfamyManager.get_infamy_card_id_and_rect

function InfamyManager:get_infamy_card_id_and_rect(...)
	local tmp_max_rank = tweak_data.infamy.ranks
	tweak_data.infamy.ranks = Infinamy.HIGHEST_INF
	local texture_id, texture_rect = Infinamy_InfamyManager_get_infamy_card_id_and_rect(self, ...)
	tweak_data.infamy.ranks = tmp_max_rank
	return texture_id, texture_rect
end
