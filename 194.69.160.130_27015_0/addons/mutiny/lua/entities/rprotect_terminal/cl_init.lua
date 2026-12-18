-- oink.industries
-- lua source: addons/mutiny/lua/entities/rprotect_terminal/cl_init.lua

include( "shared.lua" )
include( "sh_config.lua" )

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local EntGetClass = EntMeta.GetClass
local VecDistToSqr = VecMeta.DistToSqr
local IsValid = IsValid
local LocalPlayer = LocalPlayer
local pairs = pairs
local ipairs = ipairs
local FrameNumber = FrameNumber

local mat = CreateMaterial( "rprotect_terminal_viewmat", "UnlitGeneric", { } )
local viewWidth, viewHeight = 512, 300
local inrt = false
local cachePos = Vector( 6.1, -27.9, 35.3 )
local cacheAng = Angle( 0, 90, 90 )
local rts = {}
local colRed = Color( 255, 0, 0, 255 )
local colWhite = Color( 255, 255, 255, 255 )
local colBlack = Color( 0, 0, 0, 255 )
local camOffsetPos = Vector( 5, 0, 0 )
local camOffsetAng = Angle( 0, 0, 0 )
local farCullDistSqr = 3000 * 3000
local lpPosCache, lpPosFrame

local function addListSpacer( list, height, vmargins, color )
	vmargins = vmargins or 0

	local spacer = vgui.Create( "DPanel", list )
		spacer:SetTall( height + (vmargins * 2) )

	if color then
		spacer.Paint = function( self, w, h )
			surface.SetDrawColor( color )
			surface.DrawRect( 0, vmargins, w, height )
		end
	else
		spacer.Paint = nil
	end

	list:Add( spacer )
end

net.Receive( "rprotect_terminal_settings", function( len )
	local ent = net.ReadEntity()

	if !IsValid( ent ) then return end

	local owner = ent:Getowning_ent()
	local isOwner = LocalPlayer() == owner
	local nonOwnerEdit = false
	local feed

	if isOwner then
		nonOwnerEdit = net.ReadBool()
	end

	local frame = vgui.Create( "DFrame" )
		frame:SetTitle( "Terminal Settings" )
		frame:SetSize( 256, 512 )
		frame:Center()
		frame:MakePopup()

	local scroll = vgui.Create( "DScrollPanel", frame )
		scroll:SetPadding( 5 )
		scroll:SetPos( 5, 30 )
		scroll:SetSize( frame:GetWide() - 10, frame:GetTall() - 35 )

	local list = vgui.Create( "DListLayout", scroll )

	scroll.OldPerformLayout = scroll.PerformLayout
	scroll.PerformLayout = function( ... )
		list:SetWide( scroll:InnerWidth() - (scroll:GetVBar():IsVisible() and 2 or 0) )

		scroll.OldPerformLayout( ... )
	end

	local cbAllowEdit

	if isOwner then
		cbAllowEdit = vgui.Create( "DCheckBoxLabel", list )
			cbAllowEdit:SetText( "Allow others to edit" )
			cbAllowEdit:SetChecked( nonOwnerEdit )
			cbAllowEdit:SizeToContents()

		list:Add( cbAllowEdit )

		addListSpacer( list, 2, 4, Color( 255, 255, 255, 100 ) )
	end

	local lblCam = vgui.Create( "DLabel", list )
		lblCam:SetText( "Cameras" )
		lblCam:SizeToContents()

		list:Add( lblCam )

	local cams = {}

	for _, cam in pairs( ents.FindByClass( "rprotect_camera*" ) ) do
		if cam:Getowning_ent() == owner then
			table.insert( cams, cam )
		end
	end

	table.sort( cams, function( c1, c2 )
		local c1n = c1:GetDeviceName()
		local c2n = c2:GetDeviceName()

		return (#c1n < #c2n) or ((#c1n == #c2n) and (c1n < c2n))
	end )

	for _, cam in ipairs( cams ) do
		addListSpacer( list, 4, 0 )

		local pnl = vgui.Create( "DPanel" )
			pnl:SetTall( 35 )
			pnl.Paint = function( self, w, h )
				surface.SetDrawColor( 75, 75, 75, 255 )
				surface.DrawRect( 0, 0, w, h )
			end

		local lblName = vgui.Create( "DLabel", pnl )
			lblName:SetText( cam:GetDeviceName() )
			lblName:SizeToContents()

		local btnSet = vgui.Create( "DButton", pnl )
			btnSet:SetText( "Set Feed" )
			btnSet:SetSize( 75, 20 )
			btnSet.DoClick = function()
				feed = cam

				frame:Remove()
			end

		pnl.PerformLayout = function()
			lblName:CenterVertical( 0.5 )
			lblName:AlignLeft( 5 )

			btnSet:CenterVertical( 0.5 )
			btnSet:AlignRight( 5 )
		end

		list:Add( pnl )
	end

	frame.OnRemove = function()
		if !feed and (!isOwner or nonOwnerEdit == cbAllowEdit:GetChecked()) then return end

		net.Start( "rprotect_terminal_settings" )
			net.WriteEntity( ent )

			if isOwner then
				net.WriteBool( cbAllowEdit:GetChecked() )
			end

			net.WriteBool( feed != nil )

			if feed then
				net.WriteEntity( feed )
			end
		net.SendToServer()
	end
end )

local CachedTerminals = {}

local function CacheTerminals()
    CachedTerminals = ents.FindByClass("rprotect_terminal")
end

hook.Add("InitPostEntity", "rprotect_cache_terminals_on_join", function()
    CacheTerminals()
end)

hook.Add("OnEntityCreated", "rprotect_update_terminals_cache", function(ent)
    if EntGetClass(ent) == "rprotect_terminal" then
        table.insert(CachedTerminals, ent)
    end
end)

hook.Add("EntityRemoved", "rprotect_remove_terminal_from_cache", function(ent)
    if EntGetClass(ent) == "rprotect_terminal" then
        for i = #CachedTerminals, 1, -1 do
            if CachedTerminals[i] == ent then
                table.remove(CachedTerminals, i)
                break
            end
        end
    end
end)

hook.Add("PreRender", "rprotect_terminal_drawrts", function()
    if inrt then return end

    inrt = true

    for _, term in pairs(CachedTerminals) do
        if IsValid(term) and term:GetNeedsRT() then
            local rtdata = rts[term]

            if not rtdata then
                for t, data in pairs(rts) do
                    if (SysTime() - data.lastUse) >= 0.5 then
                        rts[term] = rts[t]
                        rts[t] = nil

                        break
                    end
                end

                rts[term] = rts[term] or {
                    rt = GetRenderTarget(
                        "rprotect_termview_" .. table.Count(rts),
                        512, 512
                    )
                }

                rtdata = rts[term]
            end

            term:RenderToRT(rtdata.rt)

            rtdata.lastUse = SysTime()
        end
    end

    inrt = false
end)

hook.Add( "ShouldDrawLocalPlayer", "rprotect_terminal_nodrawlp", function()
	if inrt then return true end
end )

function ENT:Draw()
	self.BaseClass.Draw( self )

	local drawDistSqr = self.drawDistSqr
	if !drawDistSqr then
		drawDistSqr = self.DrawDistance * self.DrawDistance
		self.drawDistSqr = drawDistSqr
	end

	local fn = FrameNumber()
	local lpPos = lpPosCache
	if lpPosFrame != fn then
		lpPos = EntGetPos(LocalPlayer())
		lpPosCache = lpPos
		lpPosFrame = fn
	end

	local distSqr = VecDistToSqr( lpPos, EntGetPos(self) )
	if distSqr > farCullDistSqr and distSqr > drawDistSqr then return end

	local pos = self:LocalToWorld( cachePos )
	local ang = self:LocalToWorldAngles( cacheAng )
	local scale = 0.109

	cam.Start3D2D( pos, ang, scale )

		surface.SetDrawColor( 0, 0, 0, 255 )
		surface.DrawRect( 0, 0, viewWidth, viewHeight )

		if !inrt and distSqr <= drawDistSqr then
			local feed = self:GetCamera()

			if self.canDrawRT then
				local rt = self.rt
				if self.uvCacheRT != rt then
					self.uvCacheRT = rt
					self.uvCacheU = math.min( viewWidth / rt:GetMappingWidth(), 1 )
					self.uvCacheV = math.min( viewHeight / rt:GetMappingHeight(), 1 )
				end

				mat:SetTexture( "$basetexture", rt )

				surface.SetDrawColor( 255, 255, 255, 255 )
				surface.SetMaterial( mat )
				surface.DrawTexturedRectUV(
					0, 0, viewWidth, viewHeight,
					0, 0,
					self.uvCacheU,
					self.uvCacheV
				)
			else
				draw.SimpleText(
					(IsValid( feed ) and feed.Damageable and feed:GetHP() <= 0)
						and "No Signal"
						or  "No Feed",
					"Trebuchet24",
					viewWidth / 2, viewHeight / 2,
					colRed,
					TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER
				)
			end

			self.needsRT = IsValid( feed ) and (!feed.Damageable or feed:GetHP() > 0)
		end

	cam.End3D2D()

end

function ENT:GetNeedsRT()
	local ret = self.needsRT

	self.needsRT = false
	self.canDrawRT = ret

	return ret
end

do

	local random = math.random
	local drawRect = surface.DrawRect

	function ENT:DrawStatic( alpha )
		if alpha <= 0 then return end

		local x, y = 0, 0

		local xl, xh = 2, 12
		local yl, yh = 2, 6

		local w, h

		surface.SetDrawColor( 0, 0, 0, alpha )
		drawRect( 0, 0, viewWidth, viewHeight )

		surface.SetDrawColor( 150, 150, 150, alpha )

		while y < viewHeight do
			h = random( yl, yh )
			h = (h <= (viewHeight - y)) and h or (viewHeight - y)

			while x < viewWidth do
				w = random( xl, xh )
				w = (w <= (viewWidth - x)) and w or (viewWidth - x)

				if (w % 2) == 0 then
					drawRect( x, y, w, h )
				end

				x = x + w
			end

			x = 0
			y = y + h
		end
	end
end

function ENT:RenderToRT( rt )
	self.lastUpdate = self.lastUpdate or 0

	if self.FrameRate == 0 or (SysTime() - self.lastUpdate) >= (1 / self.FrameRate) then
		local feed = self:GetCamera()

		if !IsValid( feed ) then return end

		local salpha = 0

		if feed.Damageable then
			local hfrac = math.Clamp( feed:GetHP() / feed.StartingHealth, 0, 1 )
			local threshold = 0.8

			if hfrac < threshold then
				salpha = math.sin( ((threshold - hfrac) / threshold) * (math.pi / 2) ) * 0.75
				salpha = salpha * 255
			end
		end

		render.PushRenderTarget(
			rt,
			0, 0,
			viewWidth, viewHeight
		)
			render.ClearDepth()
			render.Clear( 0, 0, 0, 0 )

			cam.Start2D()

				render.RenderView( {
					origin = feed:LocalToWorld( camOffsetPos ),
					angles = feed:LocalToWorldAngles( camOffsetAng ),
					x = 0, y = 0,
					w = viewWidth, h = viewHeight,
					fov = self.FOV,

					dopostprocess = false,
					drawhud = false,
					drawmonitors = false,
					drawviewmodel = false
				} )

				if self.ShowStatic then
					self:DrawStatic( salpha )
				end

				surface.SetDrawColor( 255, 255, 255, 255 )
				surface.DrawOutlinedRect(
					viewWidth / 4, viewHeight / 4,
					viewWidth / 2, viewHeight / 2
				)

				surface.DrawCircle(
					viewWidth / 2, viewHeight / 2,
					viewHeight / 24,
					colWhite
				)

				draw.SimpleText(
					"REC",
					"Trebuchet24",
					viewWidth - 10, 5,
					colRed,
					TEXT_ALIGN_RIGHT, TEXT_ALIGN_BOTTOM
				)

				draw.SimpleTextOutlined(
					feed:GetDeviceName(),
					"Trebuchet24",
					10, 5,
					colWhite,
					TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM,
					1, colBlack
				)

			cam.End2D()

		render.PopRenderTarget()

		self.rt = rt
		self.lastUpdate = SysTime()
	end
end

function ENT:GetTip()

end

