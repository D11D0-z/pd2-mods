local Sync = BeardLib and BeardLib.Utils and BeardLib.Utils.Sync

if not Sync or type(Sync.CompactOutfit) ~= "function" or Sync._bosf_hooked then
	return
end

Sync._bosf_hooked = true

local MAX_LEN = (NetworkHelper and NetworkHelper._max_message_len) or 255

local function message_len(s)
	local consts = BeardLib.Constants and BeardLib.Constants.Sync or {}
	local prefix = (NetworkHelper and NetworkHelper.AllPeers or "GNAP") .. "/" .. tostring(consts.SendOutfit or "BCO") .. "/"

	return #prefix + #s + 1 + #tostring(consts.OutfitVersion or "1.0")
end

local orig_compact = Sync.CompactOutfit

function Sync:CompactOutfit(...)
	local s = orig_compact(self, ...)

	if type(s) ~= "string" or message_len(s) <= MAX_LEN then
		return s
	end

	local ok, short = pcall(function()
		local bm = managers.blackmarket

		return bm:_outfit_string_mask()
			.. " " .. tostring(bm:equipped_armor_skin())
			.. " ! ! ! !"
			.. " " .. tostring(bm:equipped_melee_weapon())
			.. " ! !"
			.. " " .. tostring(bm:equipped_player_style())
			.. " " .. tostring(bm:equipped_suit_variation())
			.. " " .. tostring(bm:equipped_glove_id())
	end)

	if ok and type(short) == "string" then
		return short
	end

	return s
end
