local json10 = rawget(_G, "json10")

if not json10 or json10._fast_decode then
	return
end

local find, sub, byte, char, concat, floor, tonumber, match = string.find, string.sub, string.byte, string.char, table.concat, math.floor, tonumber, string.match

local ESCAPES = { t = "\t", f = "\f", r = "\r", n = "\n", b = "\b" }

local failed = false

local function skip_ws(s, i)
	return find(s, "[^ \n\r\t]", i) or #s + 1
end

local function unicode(n)
	if n < 0x80 then
		return char(n % 0x80)
	elseif n < 0x800 then
		return char(0xC0 + floor(n / 64) % 0x20, 0x80 + n % 0x40)
	end

	return char(0xE0 + floor(n / 4096) % 0x10, 0x80 + floor(n / 64) % 0x40, 0x80 + n % 0x40)
end

local function fail()
	failed = true
	return nil, nil
end

local function decode_string(s, i)
	local j = i + 1
	local parts

	while true do
		local k = find(s, '["\\]', j)

		if not k then
			return fail()
		end

		if byte(s, k) == 34 then
			local piece = sub(s, j, k - 1)

			if parts then
				parts[#parts + 1] = piece
				piece = concat(parts)
			end

			return piece, k + 1
		end

		parts = parts or {}
		parts[#parts + 1] = sub(s, j, k - 1)

		local c = sub(s, k + 1, k + 1)

		if c == "u" then
			local n = tonumber(sub(s, k + 2, k + 5), 16)

			if not n then
				return fail()
			end

			parts[#parts + 1] = unicode(n)
			j = k + 6
		elseif c == "" then
			return fail()
		else
			parts[#parts + 1] = ESCAPES[c] or c
			j = k + 2
		end
	end
end

local decode_value

function decode_value(s, i)
	i = skip_ws(s, i)

	local c = byte(s, i)

	if c == 123 then
		local obj = {}
		i = skip_ws(s, i + 1)

		if byte(s, i) == 125 then
			return obj, i + 1
		end

		while true do
			if byte(s, i) ~= 34 then
				return fail()
			end

			local key, value
			key, i = decode_string(s, i)

			if failed then
				return nil, nil
			end

			i = skip_ws(s, i)

			if byte(s, i) ~= 58 then
				return fail()
			end

			value, i = decode_value(s, i + 1)

			if failed then
				return nil, nil
			end

			obj[key] = value
			i = skip_ws(s, i)

			local d = byte(s, i)

			if d == 125 then
				return obj, i + 1
			elseif d ~= 44 then
				return fail()
			end

			i = skip_ws(s, i + 1)
		end
	elseif c == 91 then
		local arr, n = {}, 0
		i = skip_ws(s, i + 1)

		if byte(s, i) == 93 then
			return arr, i + 1
		end

		while true do
			local v
			v, i = decode_value(s, i)

			if failed then
				return nil, nil
			end

			if v ~= nil then
				n = n + 1
				arr[n] = v
			end

			i = skip_ws(s, i)

			local d = byte(s, i)

			if d == 93 then
				return arr, i + 1
			elseif d ~= 44 then
				return fail()
			end

			i = i + 1
		end
	elseif c == 34 then
		return decode_string(s, i)
	elseif sub(s, i, i + 3) == "true" then
		return true, i + 4
	elseif sub(s, i, i + 4) == "false" then
		return false, i + 5
	elseif sub(s, i, i + 3) == "null" then
		return nil, i + 4
	end

	local num = match(s, "^-?%d+%.?%d*[eE]?[-+]?%d*", i)
	local value = num and tonumber(num)

	if not value then
		return fail()
	end

	return value, i + #num
end

local orig_decode = json10.decode

json10._fast_decode = true
json10._slow_decode = orig_decode

json10.decode = function(s, start_pos)
	if start_pos ~= nil or type(s) ~= "string" or s == "" then
		return orig_decode(s, start_pos)
	end

	failed = false

	local ok, value, pos = pcall(decode_value, s, 1)

	if ok and not failed then
		return value, pos
	end

	failed = false

	return orig_decode(s)
end
