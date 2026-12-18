-- oink.industries
-- lua source: addons/mutiny/lua/yaws/ui/elements/cl_three_grid.lua
-- MIT License

-- Copyright (c) 2018-2021 three bow technologies and industries ltd gmbh

-- to use, copy, modify, merge, publish, distribute, sublicense, and/or sell

-- The above copyright notice and this permission notice shall be included in all

-- AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER

local PANEL = {}

AccessorFunc(PANEL, "horizontalMargin", "HorizontalMargin", FORCE_NUMBER)
AccessorFunc(PANEL, "verticalMargin", "VerticalMargin", FORCE_NUMBER)
AccessorFunc(PANEL, "columns", "Columns", FORCE_NUMBER)

function PANEL:Init()
	self:SetHorizontalMargin(0)
	self:SetVerticalMargin(0)

	self.Rows = {}
	self.Cells = {}
end

function PANEL:AddCell(pnl)
	local cols = self:GetColumns()
	local idx = math.floor(#self.Cells/cols)+1
	self.Rows[idx] = self.Rows[idx] || self:CreateRow()

	local margin = self:GetHorizontalMargin()

	pnl:SetParent(self.Rows[idx])

	pnl:Dock(LEFT)
	pnl:DockMargin(0, 0, #self.Rows[idx].Items+1 < cols && self:GetHorizontalMargin() || 0, 0)
	pnl:SetWide((self:GetWide() - margin * (cols - 1)) / cols)

	table.insert(self.Rows[idx].Items, pnl)
	table.insert(self.Cells, pnl)
	self:CalculateRowHeight(self.Rows[idx])

    self:InvalidateLayout()
end

function PANEL:CreateRow()
	local row = self:Add("DPanel")

	row.Paint = nil
	row.Items = {}
	return row
end

function PANEL:CalculateRowHeight(row)
	local height = 0

	for k, v in pairs(row.Items) do
		height = math.max(height, v:GetTall())
	end

	row:SetTall(height)
end

function PANEL:Skip()
	local cell = vgui.Create("DPanel")
	cell.Paint = nil
	self:AddCell(cell)
    self:InvalidateLayout()
end

function PANEL:Clear()
	for _, row in pairs(self.Rows) do
		for _, cell in pairs(row.Items) do
			cell:Remove()
		end
		row:Remove()
	end

	self.Cells, self.Rows = {}, {}
    self:InvalidateLayout()
end

function PANEL:PerformLayout(w, h)
	self:PrePerformLayout(w, h)

    for _,row in pairs(self.Rows) do
        row:Dock(TOP)
	    row:DockMargin(0, 0, 0, self:GetVerticalMargin())

		for _,cell in pairs(row.Items) do
            local cols = self:GetColumns()

            local margin = self:GetHorizontalMargin()

			cell:Dock(LEFT)

			if(_ % 3 == 1) then
				cell:DockMargin(
					0,
					0,
					margin,
					0
				)
			elseif(_ % 3 == 2) then
				cell:DockMargin(
					0,
					0,
					0,
					0
				)
			else
				cell:DockMargin(
					margin,
					0,
					0,
					0
				)
			end
            cell:SetWide((self:GetWide() - (margin * (cols - 1))) / cols)
        end
    end

	self:PostPerformLayout(w, h)
end
function PANEL:PrePerformLayout(w, h) end
function PANEL:PostPerformLayout(w, h) end

PANEL.OnRemove = PANEL.Clear

vgui.Register("yaws.grid", PANEL, "yaws.scroll")

