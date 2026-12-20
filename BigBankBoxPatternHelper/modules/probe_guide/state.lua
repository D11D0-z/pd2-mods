local BB = _G.BigBankDepositPatternHighlighter
local ctx = BB.shared.probe_guide

local PATTERNS = ctx.PATTERNS or {}
local PROBE_GUIDE_MAX_BAG_SLOTS = ctx.PROBE_GUIDE_MAX_BAG_SLOTS or 5
local PROBE_GUIDE_INITIAL_SLOT_COUNT = ctx.PROBE_GUIDE_INITIAL_SLOT_COUNT or 2
local PROBE_GUIDE_MIN_BAG_SLOTS = ctx.PROBE_GUIDE_MIN_BAG_SLOTS or 3
local PROBE_GUIDE_MODE = ctx.PROBE_GUIDE_MODE
local PROBE_GUIDE_NEXT_SLOT_COUNT = ctx.PROBE_GUIDE_NEXT_SLOT_COUNT or 1
local PROBE_GUIDE_OPENED_ONLY_SLOT_ORDER = ctx.PROBE_GUIDE_OPENED_ONLY_SLOT_ORDER or {14, 10}
local PROBE_GUIDE_SLOT_PRIORITY = ctx.PROBE_GUIDE_SLOT_PRIORITY or {}

local PATTERN_ORDERS = {}
local PATTERN_SLOT_INDEX = {}
local PATTERN_SLOT_LOOKUP = {}

for order, pattern in pairs(PATTERNS) do
	PATTERN_ORDERS[#PATTERN_ORDERS + 1] = order
	PATTERN_SLOT_INDEX[order] = {}
	PATTERN_SLOT_LOOKUP[order] = {}

	for index, slot in ipairs(pattern) do
		PATTERN_SLOT_INDEX[order][slot] = index
		PATTERN_SLOT_LOOKUP[order][slot] = true
	end
end

table.sort(PATTERN_ORDERS)

local PROBE_GUIDE_START_SLOTS = ctx.PROBE_GUIDE_START_SLOTS or {}
local START_SLOT_SET = {}
local START_SLOT_PATTERN = {}

for _, slot in ipairs(PROBE_GUIDE_START_SLOTS) do
	local owner

	for _, order in ipairs(PATTERN_ORDERS) do
		local index = PATTERN_SLOT_INDEX[order][slot]

		if index and index <= PROBE_GUIDE_MIN_BAG_SLOTS then
			owner = owner == nil and order or false
		end
	end

	START_SLOT_SET[slot] = true
	START_SLOT_PATTERN[slot] = owner or nil
end

local function slot_priority(slot)
	return PROBE_GUIDE_SLOT_PRIORITY[slot] or 999
end

local function slot_order_less(a, b)
	local a_priority = slot_priority(a)
	local b_priority = slot_priority(b)

	if a_priority ~= b_priority then
		return a_priority < b_priority
	end

	return a < b
end

local VARIANTS = {}
local VARIANT_LOOT = {}

for _, order in ipairs(PATTERN_ORDERS) do
	local pattern = PATTERNS[order] or {}
	local max_bag_count = math.min(PROBE_GUIDE_MAX_BAG_SLOTS, #pattern)

	for bag_count = PROBE_GUIDE_MIN_BAG_SLOTS, max_bag_count do
		local index = #VARIANTS + 1
		local loot = {}

		for slot_index = 1, bag_count do
			loot[pattern[slot_index]] = true
		end

		VARIANTS[index] = { bag_count = bag_count, bit = 2 ^ (index - 1), index = index, pattern = order }
		VARIANT_LOOT[index] = loot
	end
end

local SOLVER_SLOTS = {}

do
	local seen = {}

	for _, order in ipairs(PATTERN_ORDERS) do
		for _, slot in ipairs(PATTERNS[order] or {}) do
			if not seen[slot] then
				seen[slot] = true
				SOLVER_SLOTS[#SOLVER_SLOTS + 1] = slot
			end
		end
	end

	table.sort(SOLVER_SLOTS, slot_order_less)
end

local function variant_slot_has_loot(variant, slot)
	local index_by_slot = PATTERN_SLOT_INDEX[variant.pattern]
	local index = index_by_slot and index_by_slot[slot]
	return index ~= nil and index <= variant.bag_count
end

local function variant_possible(variant, loot_slots, empty_slots)
	for slot in pairs(loot_slots or {}) do
		if not variant_slot_has_loot(variant, slot) then
			return false
		end
	end

	for slot in pairs(empty_slots or {}) do
		if variant_slot_has_loot(variant, slot) then
			return false
		end
	end

	return true
end

local function candidate_variants_from(loot_slots, empty_slots)
	local variants = {}

	for _, variant in ipairs(VARIANTS) do
		if variant_possible(variant, loot_slots, empty_slots) then
			variants[#variants + 1] = variant
		end
	end

	return variants
end

local function candidate_variants(evidence)
	return candidate_variants_from(evidence.loot_slots, evidence.empty_slots)
end

local function pattern_consistent(order, evidence)
	for _, variant in ipairs(VARIANTS) do
		if variant.pattern == order and variant_possible(variant, evidence.loot_slots, evidence.empty_slots) then
			return true
		end
	end

	return false
end

local function unique_candidate_patterns(candidates)
	local patterns = {}
	local seen = {}

	for _, candidate in ipairs(candidates or {}) do
		local pattern = candidate.pattern or candidate

		if not seen[pattern] then
			seen[pattern] = true
			patterns[#patterns + 1] = pattern
		end
	end

	return patterns
end

local function single_pattern(candidates)
	local first = candidates[1] and candidates[1].pattern

	for index = 2, #candidates do
		if candidates[index].pattern ~= first then
			return false
		end
	end

	return true
end

local function sorted_candidate_slots(candidates, unavailable_slots)
	local slots = {}

	for _, slot in ipairs(SOLVER_SLOTS) do
		if not (unavailable_slots and unavailable_slots[slot]) then
			for _, candidate in ipairs(candidates) do
				if PATTERN_SLOT_LOOKUP[candidate.pattern][slot] then
					slots[#slots + 1] = slot
					break
				end
			end
		end
	end

	return slots
end

local ZERO_SCORE = { expected = 0, worst = 0 }
local MAX_SCORE_CACHES = 8
local score_caches = {}
local score_cache_count = 0

local function unavailable_key(unavailable_slots)
	local slots = {}

	for slot in pairs(unavailable_slots or {}) do
		slots[#slots + 1] = slot
	end

	table.sort(slots)

	return table.concat(slots, ",")
end

local function score_cache_for(unavailable_slots)
	local key = unavailable_key(unavailable_slots)
	local cache = score_caches[key]

	if not cache then
		if score_cache_count >= MAX_SCORE_CACHES then
			score_caches = {}
			score_cache_count = 0
		end

		cache = {}
		score_caches[key] = cache
		score_cache_count = score_cache_count + 1
	end

	return cache
end

function BB:ClearProbeGuideSolverCache()
end

local band = bit and bit.band

if not band then

	band = function(a, b)
		local result, value = 0, 1

		while a > 0 and b > 0 do
			if a % 2 == 1 and b % 2 == 1 then
				result = result + value
			end

			a = (a - a % 2) / 2
			b = (b - b % 2) / 2
			value = value * 2
		end

		return result
	end
end

local VARIANT_BITS = {}
local SLOT_LOOT_MASK = {}
local PATTERN_MASKS = {}

do
	local bit_value = 1

	for index, variant in ipairs(VARIANTS) do
		variant.bit = bit_value
		VARIANT_BITS[index] = bit_value

		PATTERN_MASKS[variant.pattern] = (PATTERN_MASKS[variant.pattern] or 0) + bit_value

		for slot in pairs(VARIANT_LOOT[index]) do
			SLOT_LOOT_MASK[slot] = (SLOT_LOOT_MASK[slot] or 0) + bit_value
		end

		bit_value = bit_value * 2
	end
end

local function candidates_mask(candidates)
	local mask = 0

	for index = 1, #candidates do
		mask = mask + candidates[index].bit
	end

	return mask
end

local function mask_count(mask)
	local count = 0

	for index = 1, #VARIANT_BITS do
		if band(mask, VARIANT_BITS[index]) ~= 0 then
			count = count + 1
		end
	end

	return count
end

local function mask_single_pattern(mask)
	for _, pattern_mask in pairs(PATTERN_MASKS) do
		if band(mask, pattern_mask) == mask then
			return true
		end
	end

	return false
end

local best_score

local function split_score(mask, count, slot, available_slots, cache)
	local loot_mask = band(mask, SLOT_LOOT_MASK[slot] or 0)

	if loot_mask == 0 or loot_mask == mask then
		return nil
	end

	local empty_mask = mask - loot_mask
	local loot_count = mask_count(loot_mask)
	local empty_count = count - loot_count
	local loot_expected, loot_worst = best_score(loot_mask, loot_count, available_slots, cache)
	local empty_expected, empty_worst = best_score(empty_mask, empty_count, available_slots, cache)

	return 1 + (loot_count / count) * loot_expected + (empty_count / count) * empty_expected,
		1 + math.max(loot_worst, empty_worst)
end

best_score = function(mask, count, available_slots, cache)
	if mask_single_pattern(mask) then
		return 0, 0
	end

	local cached = cache[mask]

	if cached then
		return cached[1], cached[2], cached[3]
	end

	local best_expected, best_worst, best_slot

	for index = 1, #available_slots do
		local slot = available_slots[index]
		local expected, worst = split_score(mask, count, slot, available_slots, cache)

		if expected and (not best_worst
			or worst < best_worst
			or (worst == best_worst and expected < best_expected)) then
			best_expected, best_worst, best_slot = expected, worst, slot
		end
	end

	best_expected, best_worst = best_expected or 0, best_worst or 0
	cache[mask] = { best_expected, best_worst, best_slot }

	return best_expected, best_worst, best_slot
end

local function candidate_slot_scores(candidates, unavailable_slots)
	local scores = {}
	local mask = candidates_mask(candidates)
	local count = #candidates

	local restricted_slots = {}

	local cache = score_cache_for(restricted_slots)
	local available_slots = {}
	local cache_slots = cache.available_slots

	if not cache_slots then
		cache_slots = {}

		for _, slot in ipairs(SOLVER_SLOTS) do
			if not restricted_slots[slot] then
				cache_slots[#cache_slots + 1] = slot
			end
		end

		cache.available_slots = cache_slots
	end

	for _, slot in ipairs(SOLVER_SLOTS) do
		if not unavailable_slots[slot] then
			available_slots[#available_slots + 1] = slot
		end
	end

	for _, slot in ipairs(available_slots) do
		local expected, worst = split_score(mask, count, slot, cache_slots, cache)

		if expected then
			scores[#scores + 1] = { expected = expected, slot = slot, worst = worst }
		end
	end

	table.sort(scores, function(a, b)
		if a.worst ~= b.worst then
			return a.worst < b.worst
		end

		if a.expected ~= b.expected then
			return a.expected < b.expected
		end

		return slot_order_less(a.slot, b.slot)
	end)

	return scores
end

local function scores_tied(a, b)
	return a and b
		and a.worst == b.worst
		and math.abs(a.expected - b.expected) < 0.000001
end

local function tied_display_count(scores, base_count)
	local count = math.min(base_count or 1, #scores)
	local reference = scores[1]

	while scores[count + 1] and reference and scores_tied(scores[count + 1], reference) do
		count = count + 1
	end

	return count
end

local function any_slot(table_by_slot)
	for _ in pairs(table_by_slot or {}) do
		return true
	end

	return false
end

local function has_outcome_evidence(evidence)
	return any_slot(evidence.loot_slots) or any_slot(evidence.empty_slots)
end

local function opened_only_primary_count(unavailable_slots)
	local count = 0
	local seen = {}

	for _, slot in ipairs(PROBE_GUIDE_OPENED_ONLY_SLOT_ORDER) do
		if not seen[slot] and not (unavailable_slots and unavailable_slots[slot]) then
			count = count + 1
			seen[slot] = true
		end
	end

	return count
end

local function opened_only_next_slots(candidates, unavailable_slots)
	local slots = {}
	local seen = {}

	for _, slot in ipairs(PROBE_GUIDE_OPENED_ONLY_SLOT_ORDER) do
		if not seen[slot] and not (unavailable_slots and unavailable_slots[slot]) then
			slots[#slots + 1] = slot
			seen[slot] = true
		end
	end

	for _, slot in ipairs(sorted_candidate_slots(candidates, unavailable_slots)) do
		if not seen[slot] then
			slots[#slots + 1] = slot
			seen[slot] = true
		end
	end

	return slots
end

local function unavailable_opened_slots(evidence)
	local slots = {}

	for slot in pairs(evidence.opened_slots or {}) do
		slots[slot] = true
	end

	for slot in pairs(evidence.empty_slots or {}) do
		slots[slot] = true
	end

	for slot in pairs(evidence.loot_slots or {}) do
		slots[slot] = true
	end

	return slots
end

local function build_slot_state(slots, candidates, display_slot_count)
	local slot_by_slot = {}

	for _, slot in ipairs(slots) do
		slot_by_slot[slot] = true
	end

	return {
		candidates = unique_candidate_patterns(candidates),
		display_slot_count = display_slot_count or #slots,
		slot = slots[1],
		slot_by_slot = slot_by_slot,
		slots = slots
	}
end

local function start_slot_state(evidence, candidate_patterns, candidates, unavailable_slots)
	if not next(START_SLOT_SET) or any_slot(evidence.loot_slots) then
		return nil
	end

	for slot in pairs(unavailable_slots) do
		if not START_SLOT_SET[slot] then
			return nil
		end
	end

	local possible = {}

	for _, order in ipairs(candidate_patterns) do
		possible[order] = true
	end

	local slots, slot_patterns = {}, {}

	for _, slot in ipairs(PROBE_GUIDE_START_SLOTS) do
		local order = START_SLOT_PATTERN[slot]

		if not unavailable_slots[slot] and (not order or possible[order]) then
			slots[#slots + 1] = slot
			slot_patterns[slot] = order
		end
	end

	if #slots == 0 then
		return nil
	end

	local state = build_slot_state(slots, candidates, #slots)
	state.slot_patterns = slot_patterns

	return state
end

local function build_pattern_state(order, locked)
	return { candidates = {order}, locked = locked == true, pattern = order }
end

local function clear_resolved_pattern(wall, evidence)
	evidence.resolved_pattern_order = nil
	wall.resolved_probe_pattern_order = nil
end

local function fallback_candidates(self, wall, evidence)
	local best_mismatches
	local candidates = {}

	for _, variant in ipairs(VARIANTS) do
		local mismatches = 0

		for slot in pairs(evidence.loot_slots or {}) do
			if not variant_slot_has_loot(variant, slot) then
				mismatches = mismatches + 1
			end
		end

		for slot in pairs(evidence.empty_slots or {}) do
			if variant_slot_has_loot(variant, slot) then
				mismatches = mismatches + 1
			end
		end

		if not best_mismatches or mismatches < best_mismatches then
			best_mismatches = mismatches
			candidates = { variant }
		elseif mismatches == best_mismatches then
			candidates[#candidates + 1] = variant
		end
	end

	if self.LogOnce then
		self:LogOnce("probe_guide_contradiction_" .. tostring(wall.key) .. "_" .. tostring(self.probe_guide_state_version), "Probe guide evidence fits no pattern on wall " .. tostring(wall.key) .. "; using best-fitting patterns (" .. tostring(best_mismatches) .. " conflicting records)", "warn")
	end

	return candidates, true
end

function BB:ProbeGuideSlotOutcome(wall, slot)
	local evidence = self:UseProbeGuideEvidence(wall)

	if not evidence or not slot then
		return nil
	end

	if evidence.loot_slots[slot] then
		return "loot"
	end

	if evidence.empty_slots[slot] then
		return "empty"
	end
end

function BB:ProbeGuideCandidatePatterns(wall)
	if not PROBE_GUIDE_MODE or not wall then
		return nil
	end

	local evidence = self:UseProbeGuideEvidence(wall)

	if not evidence then
		return nil
	end

	return unique_candidate_patterns(candidate_variants(evidence))
end

function BB:ProbeGuideStateIncludesSlot(state, slot)
	if not state or not slot then
		return false
	end

	return state.slot == slot or (state.slot_by_slot and state.slot_by_slot[slot]) == true
end

function BB:ProbeGuideState(wall)
	if not PROBE_GUIDE_MODE or not wall then
		return nil
	end

	local evidence = self:UseProbeGuideEvidence(wall)

	if not evidence then
		return nil
	end

	local state_version = self.probe_guide_state_version or 0

	if evidence.slot_state and evidence.slot_state_version == state_version then
		return evidence.slot_state
	end

	local function remember(state)
		evidence.slot_state = state
		evidence.slot_state_version = state_version

		return state
	end

	local resolved_pattern = wall.resolved_probe_pattern_order or evidence.resolved_pattern_order

	if resolved_pattern and PATTERNS[resolved_pattern] then

		if pattern_consistent(resolved_pattern, evidence) then
			return remember(build_pattern_state(resolved_pattern, true))
		end

		clear_resolved_pattern(wall, evidence)

		if self.LogOnce then
			self:LogOnce("probe_guide_unlock_" .. tostring(wall.key) .. "_" .. tostring(resolved_pattern) .. "_" .. tostring(state_version), "Probe guide dropped pattern " .. tostring(resolved_pattern) .. " on wall " .. tostring(wall.key) .. ": new evidence contradicts it", "warn")
		end
	end

	local candidates = candidate_variants(evidence)
	local contradicted = false

	if #candidates == 0 then
		candidates, contradicted = fallback_candidates(self, wall, evidence)
	end

	local candidate_patterns = unique_candidate_patterns(candidates)

	if #candidates == 0 then
		return remember(nil)
	end

	local unavailable_slots = unavailable_opened_slots(evidence)

	if #candidate_patterns == 1 then
		local pattern = candidate_patterns[1]

		local loot_in_pattern = false

		for slot in pairs(evidence.loot_slots or {}) do
			if PATTERN_SLOT_LOOKUP[pattern][slot] then
				loot_in_pattern = true
				break
			end
		end

		if loot_in_pattern and not contradicted then
			evidence.resolved_pattern_order = pattern
			wall.resolved_probe_pattern_order = pattern

			return remember(build_pattern_state(pattern, false))
		end

		local confirm_slots = {}

		for index, slot in ipairs(PATTERNS[pattern] or {}) do
			if index <= PROBE_GUIDE_MIN_BAG_SLOTS and not unavailable_slots[slot] then
				confirm_slots[#confirm_slots + 1] = slot
			end
		end

		if #confirm_slots == 0 and contradicted then

			for _, slot in ipairs(PATTERNS[pattern] or {}) do
				if not unavailable_slots[slot] then
					confirm_slots[#confirm_slots + 1] = slot
				end
			end
		end

		if #confirm_slots == 0 then

			return remember(build_pattern_state(pattern, false))
		end

		return remember(build_slot_state(confirm_slots, candidates, 1))
	end

	local start_state = not contradicted and start_slot_state(evidence, candidate_patterns, candidates, unavailable_slots)

	if start_state then
		return remember(start_state)
	end

	local slot_count = PROBE_GUIDE_NEXT_SLOT_COUNT

	if not any_slot(evidence.opened_slots) and not any_slot(evidence.loot_slots) and not any_slot(evidence.empty_slots) then
		slot_count = PROBE_GUIDE_INITIAL_SLOT_COUNT
	end

	local slots = {}

	if any_slot(evidence.opened_slots) and not has_outcome_evidence(evidence) then
		slots = opened_only_next_slots(candidates, unavailable_slots)
		slot_count = math.max(slot_count, opened_only_primary_count(unavailable_slots))
	else
		local scores = candidate_slot_scores(candidates, unavailable_slots)
		slot_count = tied_display_count(scores, slot_count)

		for _, score in ipairs(scores) do
			slots[#slots + 1] = score.slot
		end
	end

	if #slots == 0 then

		slots = sorted_candidate_slots(candidates, unavailable_slots)
		slot_count = #slots
	end

	if #slots == 0 then
		return remember(nil)
	end

	return remember(build_slot_state(slots, candidates, slot_count))
end

pcall(candidate_slot_scores, candidate_variants_from(nil, nil), {})
