-- oink.industries
-- lua source: addons/mutiny/lua/coinflip/networking/client.lua

local IsValid = IsValid
local pairs = pairs

net.Receive("Coinflip.Create", function(len)
	local id = net.ReadUInt(24)
	local author = net.ReadEntity()
	local money = net.ReadUInt(32)
	local currency = net.ReadString()

	Coinflip.Games[id] = {
		author = author,
		bet = money,
		currency = currency
	}

	hook.Run("Coinflip.Created", id)
end)

net.Receive("Coinflip.Remove", function(len)
	local id = net.ReadUInt(24)

	Coinflip.Games[id] = nil

	hook.Run("Coinflip.Removed", id)
end)

net.Receive("Coinflip.Join", function(len)
	local id = net.ReadUInt(24)
	local winner = net.ReadEntity()
	local rnd = net.ReadFloat()

	hook.Run("Coinflip.Join", id, winner, rnd)
	Coinflip.Games[id] = nil
	hook.Run("Coinflip.Removed", id)
end)

net.Receive("Coinflip.Join.Error", function(len)
	local str = net.ReadString()

	UnifiedGambling.Notify(str, "error", 5)

	hook.Run("Coinflip.Join.Error", str)
end)

net.Receive("Coinflip.PlayerJoined", function(len)
	local id = net.ReadUInt(24)
	local challenger = net.ReadEntity()
	local winner = net.ReadEntity()
	local rnd = net.ReadFloat()

	hook.Run("Coinflip.PlayerJoined", id, challenger, winner, rnd)
	Coinflip.Games[id] = nil
	hook.Run("Coinflip.Removed", id)
end)

hook.Add("Coinflip.Join", "Coinflip", function(id, winner, time)
	Coinflip:CreateGame(id, LocalPlayer(), winner, time)
end)

hook.Add("Coinflip.PlayerJoined", "Coinflip", function(id, challenger, winner, time)
	Coinflip:CreateGame(id, challenger, winner, time)
end)

function Coinflip:CreateGame(id, challenger, winner, time)
	local tbl = Coinflip.Games[id]
	if (!tbl) then return end
	if (hook.Run("Coinflip.ShowFlip", id, challenger, winner, time) == true) then return end

	local frame = vgui.Create("Coinflip.Games.Flip")
	frame:SetInfo({
		author = tbl.author,
		challenger = challenger,
		winner = winner,
		time = time,
		money = tbl.bet * 2,
		currency = tbl.currency
	})
end

local function Menu()
	if UnifiedGambling and UnifiedGambling.OpenMenu then
		UnifiedGambling.OpenMenu("coinflip")
		return
	end

	if (IsValid(Coinflip.Frame)) then return end

	local frame = vgui.Create("Coinflip.Frame")
  local width = math.min(ScrW(), 960)
  local height = math.min(ScrH(), 720)
  frame:SetSize(width, height)
  frame:Center()
  frame:MakePopup()
  frame:SetTitle(Coinflip.Config.MenuTitle)
end

net.Receive("Coinflip.Menu", Menu)
concommand.Add("xenin_coinflip", Menu)

hook.Add("Coinflip.Created", "F4Return", function()
    timer.Simple(0.1, function()
        for k, v in pairs(vgui.GetWorldPanel():GetChildren()) do
            if v.ClassName == "Coinflip.Frame" then
                if not IsValid(v.BackToF4) then
                    v.BackToF4 = v:Add("XeninUI.ButtonV2")
                    v.BackToF4:SetPos(10, v:GetTall() - 50)
                    v.BackToF4:SetSize(100, 35)
                    v.BackToF4:SetText("Back to F4")
                    v.BackToF4:SetRoundness(6)
                    v.BackToF4:SetSolidColor(XeninUI.Theme.Primary)
                    v.BackToF4.DoClick = function()
                        v:Remove()
                        if F4Menu and F4Menu.OpenMenu then
                            F4Menu:OpenMenu()
                            if IsValid(F4Menu.Frame) then
                                F4Menu.Frame:SetVisible(true)
                            end
                        end
                    end
                end
            end
        end
    end)
end)

