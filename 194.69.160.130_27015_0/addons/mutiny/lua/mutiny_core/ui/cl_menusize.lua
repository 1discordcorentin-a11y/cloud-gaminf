-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_core/ui/cl_menusize.lua
MutinyUI = MutinyUI or {}

local UI = MutinyUI

local ScrW, ScrH = ScrW, ScrH
local math_Round, math_Clamp, math_min, math_max = math.Round, math.Clamp, math.min, math.max

local scaleH, scaleK = 0, 1

function UI.MenuScale()
	local h = ScrH()
	if h ~= scaleH then
		local k = h / 1080
		scaleH, scaleK = h, k <= 1 and math_max(k, 0.85) or 1 + 0.5 * (k - 1) ^ 1.83
	end
	return scaleK
end

local MenuScale = UI.MenuScale

function UI.M(v)
	return math_Round(v * MenuScale())
end

local M = UI.M

local fontNames, fontsMade = {}, {}

function UI.MenuFont(n, max, min)
	local size = math_Clamp(math_Round(n * MenuScale()), min or 12, max or 100)
	local name = fontNames[size]
	if not name then
		name = "JobCreator:" .. size
		fontNames[size] = name
	end
	if not fontsMade[size] then
		fontsMade[size] = true
		XeninUI:CreateFont(name, size)
	end
	return name
end

function UI.MenuFrame(baseW, baseH)
	local sw, sh = ScrW(), ScrH()
	local k = MenuScale()
	local widen = math_Clamp(sw * 9 / (sh * 16), 1, 21 / 16)
	return math_min(math_max(1, sw - 32), M(baseW * widen)), math_min(math_max(1, sh - 32), M(baseH)), k
end

local MENU_BUTTON = { kinds = UI.Kinds, menu = true }

function UI.MenuButton(parent, label, kind, onClick)
	return UI.Button(parent, label, kind, onClick, MENU_BUTTON)
end

