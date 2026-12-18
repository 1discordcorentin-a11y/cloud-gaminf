-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_core/windows/cl_commands.lua
MutinyWindows = MutinyWindows or {}

local pipCommands = {
	["!pip"] = true,
	["/pip"] = true,
	["!minimise"] = true,
	["!minimize"] = true,
}

local zoomCommands = {
	["!zoom"] = true,
	["/zoom"] = true,
}

local function Toggle()
	MutinyWindows.TogglePiP()
end

local function ToggleZoom()
	MutinyWindows.ToggleZoom()
end

hook.Add("OnPlayerChat", "MutinyWindows.ChatCommand", function(ply, text)
	if ply ~= LocalPlayer() then return end

	local command = string.lower(string.Trim(text or ""))

	if pipCommands[command] then
		timer.Simple(0, Toggle)
		return true
	end

	if zoomCommands[command] then
		timer.Simple(0, ToggleZoom)
		return true
	end
end)

concommand.Add("mutiny_pip", Toggle, nil, "Shrink the open menu into a corner window, or bring it back.")

concommand.Add("+mutiny_pip", Toggle)

concommand.Add("-mutiny_pip", function() end)

concommand.Add("mutiny_zoom", function(_, _, args)
	MutinyWindows.ToggleZoom(args and tonumber(args[1]) or nil)
end, nil, "Resize the open menu so everything stays visible, or bring it back to full size.")

concommand.Add("+mutiny_zoom", ToggleZoom)

concommand.Add("-mutiny_zoom", function() end)

concommand.Add("mutiny_window_reset", function()
	for i = #MutinyWindows.Zoomed, 1, -1 do
		MutinyWindows.ExitZoom(MutinyWindows.Zoomed[i])
	end

	MutinyWindows.Saved = {}
	MutinyWindows.SaveSizes()
	chat.AddText(Color(88, 209, 187), "MUTINY", color_white, " | Every menu will open at its default size again.")
end, nil, "Forget every remembered menu size and position.")

