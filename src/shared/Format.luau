local Format = {}

local SUFFIXES = { "", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc" }

-- 1234 -> "1.23K", 5600000 -> "5.6M"
function Format.Number(value: number): string
	local n = tonumber(value) or 0
	if n < 1000 then
		return tostring(math.floor(n))
	end
	local index = 1
	while n >= 1000 and index < #SUFFIXES do
		n /= 1000
		index += 1
	end
	local text
	if n < 10 then
		text = string.format("%.2f", n)
	elseif n < 100 then
		text = string.format("%.1f", n)
	else
		text = tostring(math.floor(n))
	end
	if string.find(text, ".", 1, true) then
		text = (string.gsub(text, "0+$", ""))
		text = (string.gsub(text, "%.$", ""))
	end
	return text .. SUFFIXES[index]
end

function Format.Multiplier(value: number): string
	if value >= 1000 then
		return "x" .. Format.Number(value)
	end
	local text = string.format("%.1f", value)
	text = (string.gsub(text, "%.0$", ""))
	return "x" .. text
end

return Format
