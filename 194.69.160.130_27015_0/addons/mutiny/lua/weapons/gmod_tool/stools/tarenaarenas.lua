-- oink.industries
-- lua source: addons/mutiny/lua/weapons/gmod_tool/stools/tarenaarenas.lua
TOOL.Category = "tasid"
TOOL.Name = "Save Arena"

local allowedEnts = {
	["prop_physics"] = true,
}

function TOOL:LeftClick(tr)
	local ent = tr.Entity
	if not allowedEnts[ent:GetClass()] then return false end
	if CLIENT then return true end

	local ply = self:GetOwner()

	tarena.SelectProp(ply, ent)

	return true
end

function TOOL:RightClick(tr)
	local ent = tr.Entity
	if CLIENT then return true end

	local ply = self:GetOwner()

	tarena.SelectPosition(ply, ply:GetEyeTrace().HitPos)

	return true
end

function TOOL:Reload(tr)
	return true
end

function TOOL.BuildCPanel(panel)
	panel:ClearControls()

	tarena.tool = tarena.tool or {}

	local holder = vgui.Create("DCollapsibleCategory")
	holder:SetLabel("Create Arena")
	holder:DoExpansion(true)

	panel:AddItem(holder)

	local holdercontent = vgui.Create( "DPanelList" )
	holdercontent:SetAutoSize( true )
	holdercontent:SetDrawBackground( false )
	holder:SetContents(holdercontent)

	local dpanel = vgui.Create("DPanel")
	dpanel:SetText("")
	dpanel:SetTall(550)

	local txt = vgui.Create("DLabel", dpanel)
	txt:SetColor(Color(40, 40, 40))
	txt:SetFont("tarena18b")
	txt:SetText("Arena Name")
	txt:DockMargin(5, 5, 5, 0)
	txt:Dock(TOP)

	tarena.tool.arenaname = vgui.Create("DTextEntry", dpanel)
	tarena.tool.arenaname:Dock(TOP)
	tarena.tool.arenaname:DockMargin(5, 5, 5, 0)
	tarena.tool.arenaname:SetTall(30)
	tarena.tool.arenaname:SetFont("tarena16")

	local txt = vgui.Create("DLabel", dpanel)
	txt:SetColor(Color(40, 40, 40))
	txt:SetFont("tarena18b")
	txt:SetText("Maximum Players")
	txt:DockMargin(5, 5, 5, 0)
	txt:Dock(TOP)

	tarena.tool.arenamax = vgui.Create("DTextEntry", dpanel)
	tarena.tool.arenamax:Dock(TOP)
	tarena.tool.arenamax:DockMargin(5, 5, 5, 0)
	tarena.tool.arenamax:SetNumeric(true)
	tarena.tool.arenamax:SetTall(30)
	tarena.tool.arenamax:SetFont("tarena16")

	local txt = vgui.Create("DLabel", dpanel)
	txt:SetColor(Color(40, 40, 40))
	txt:SetFont("tarena18b")
	txt:SetText("Selected Props")
	txt:DockMargin(5, 5, 5, 0)
	txt:Dock(TOP)

	local txt = vgui.Create("DLabel", dpanel)
	txt:SetColor(Color(255, 50, 50))
	txt:SetFont("tarena14")
	txt:SetText("Double click to remove")
	txt:DockMargin(5, 0, 5, 0)
	txt:Dock(TOP)

	tarena.tool.propsselected = vgui.Create("DListView", dpanel)
	tarena.tool.propsselected:SetMultiSelect(false)
	tarena.tool.propsselected:SetTall(120)
	tarena.tool.propsselected:SetHeaderHeight(0)
	tarena.tool.propsselected:DockMargin(5, 5, 5, 0)
	tarena.tool.propsselected:AddColumn("Props")
	tarena.tool.propsselected:Dock(TOP)
	function tarena.tool.propsselected:DoDoubleClick(lineid, line)
		local pos = line:GetValue(1)

		local ent = LocalPlayer().tarenatool["props"][lineid]

		ent:SetColor(ent.oldcolor)
		ent:SetMaterial(ent.oldmaterial)

		LocalPlayer().tarenatool.props[lineid] = nil
		self:RemoveLine(lineid)

		net.Start("tarena_tool_prop")
			net.WriteInt(lineid, 8)
		net.SendToServer()
	end

	local txt = vgui.Create("DLabel", dpanel)
	txt:SetColor(Color(40, 40, 40))
	txt:SetFont("tarena18b")
	txt:SetText("Selected Positions")
	txt:DockMargin(5, 5, 5, 0)
	txt:Dock(TOP)

	local txt = vgui.Create("DLabel", dpanel)
	txt:SetColor(Color(255, 50, 50))
	txt:SetFont("tarena14")
	txt:SetText("Double click to remove")
	txt:DockMargin(5, 0, 5, 0)
	txt:Dock(TOP)

	tarena.tool.posselected = vgui.Create("DListView", dpanel)
	tarena.tool.posselected:SetMultiSelect(false)
	tarena.tool.posselected:SetTall(120)
	tarena.tool.posselected:SetHeaderHeight(0)
	tarena.tool.posselected:Dock(TOP)
	tarena.tool.posselected:DockMargin(5, 5, 5, 0)
	tarena.tool.posselected:AddColumn("Positions")
	function tarena.tool.posselected:DoDoubleClick(lineid, line)
		local pos = line:GetValue(1)

		LocalPlayer().tarenatool.positions[lineid] = nil
		self:RemoveLine(lineid)

		net.Start("tarena_tool_position")
			net.WriteInt(lineid, 8)
		net.SendToServer()
	end

	local btn = vgui.Create("DButton", dpanel)
	btn:SetText("Save Arena")
	btn:Dock(TOP)
	btn:DockMargin(5, 5, 5, 0)
	btn.DoClick = function()
		net.Start("tarena_savearena")
			net.WriteString(tarena.tool.arenaname:GetValue())
			net.WriteInt(tarena.tool.arenamax:GetValue(), 32)
		net.SendToServer()
	end
	btn.OldPaint = btn.Paint
	btn.Paint = function(s, w, h)
		btn.OldPaint(s, w, h)
		draw.RoundedBox(0, 0, 0, w, h, Color(0, 50, 200, 40))
	end

	local btn = vgui.Create("DButton", dpanel)
	btn:SetText("Deselect All Props")
	btn:Dock(TOP)
	btn:DockMargin(5, 5, 5, 0)
	btn.DoClick = function()
		tarena.tool.propsselected:Clear()

		if LocalPlayer().tarenatool and LocalPlayer().tarenatool.props and #LocalPlayer().tarenatool.props > 0 then
			for k, v in pairs(LocalPlayer().tarenatool.props) do
				if IsValid(v) then
					v:SetColor(v.oldcolor)
					v:SetMaterial(v.oldmaterial)
				end
			end
		end

		LocalPlayer().tarenatool.props = {}

		MutinyChat.AddText("Arena", Color(255, 50, 50), "tArena: ", Color(255, 255, 255), "All selected props have been deselected!")

		net.Start("tarena_tool_prop")
			net.WriteInt(0, 8)
		net.SendToServer()
	end
	btn.OldPaint = btn.Paint
	btn.Paint = function(s, w, h)
		btn.OldPaint(s, w, h)
		draw.RoundedBox(0, 0, 0, w, h, Color(255, 50, 50, 30))
	end

	local btn = vgui.Create("DButton", dpanel)
	btn:SetText("Deselect All Positions")
	btn:Dock(TOP)
	btn:DockMargin(5, 5, 5, 0)
	btn.DoClick = function()
		tarena.tool.posselected:Clear()

		MutinyChat.AddText("Arena", Color(255, 50, 50), "tArena: ", Color(255, 255, 255), "All selected positions have been deselected!")

		net.Start("tarena_tool_position")
			net.WriteInt(0, 8)
		net.SendToServer()
	end
	btn.OldPaint = btn.Paint
	btn.Paint = function(s, w, h)
		btn.OldPaint(s, w, h)
		draw.RoundedBox(0, 0, 0, w, h, Color(255, 50, 50, 30))
	end

	holdercontent:AddItem(dpanel)
end

if CLIENT then
	language.Add("tool.tarenaarenas.name", "Arena Saving Tool")
	language.Add("tool.tarenaarenas.desc", "Permanently save arenas")
	language.Add("tool.tarenaarenas.0", "Left Click = Select Prop | Right Click = Select Spawn Position")
end
if CLIENT then
	TOOL.AddToMenu = false
end
