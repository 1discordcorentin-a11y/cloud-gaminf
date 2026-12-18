-- oink.industries
-- lua source: addons/mutiny/lua/perfectcasino/core/sh_chip.lua

PerfectCasino.Chips.Types = {1, 5, 10, 25, 50, 100, 250, 500, 1000, 2000, 5000, 25000, 50000, 100000, 250000, 500000, 1000000}

function PerfectCasino.Chips:GetFromNumber(num)
	local total = num
	local chips = {}
	local chipCount = 0

	for i = #PerfectCasino.Chips.Types, 1, -1 do
		if chipCount >= 3 then
			break
		end

		local chip = PerfectCasino.Chips.Types[i]

		local chipQty = math.floor(total / chip)

		if chipCount + chipQty > 3 then
			chipQty = 3 - chipCount
		end

		if chipQty > 0 then
			chips[i - 1] = chipQty
			chipCount = chipCount + chipQty
			total = total - (chipQty * chip)
		end
	end

	return chips
end

