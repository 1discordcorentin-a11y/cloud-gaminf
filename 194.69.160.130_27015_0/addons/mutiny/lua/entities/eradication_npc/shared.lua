-- oink.industries
-- lua source: addons/mutiny/lua/entities/eradication_npc/shared.lua

    AddCSLuaFile()

    ENT.Base = "base_ai"
    ENT.Type = "ai"

    ENT.Category		= "ted.lua"
    ENT.Spawnable		= false

    ENT.PrintName		= "Purge Store"
    ENT.Author			= "ted.lua"
    ENT.Purpose			= ""
    ENT.Instructions	= ""

    if CLIENT then

        local background = Color( 22, 22, 22, 255 )
        local outline = Color( 0, 0, 0 )

        local v = Vector()
        function ENT:Draw(flags)
            local ply = LocalPlayer()
            local flash = Color( 164 + math.abs( math.sin( CurTime() * 2 ) * 91 ), 30, 30, 220 )
            v.z = math.sin( CurTime() ) * 50
    	    if ply:GetPos():Distance( self:GetPos() ) < 500 then
        		  local ang = self:GetAngles()
        		  ang:RotateAroundAxis(self:GetAngles():Right(), 90)
        		  ang:RotateAroundAxis(self:GetAngles():Forward(), 90)
        		  cam.Start3D2D(self:GetPos() + ang:Up(), Angle(0, ply:EyeAngles().y - 90, 90), 0.1)
            		  Eradication.DrawRect( v.x - 250, ( v.z / 2 ) - 880, 500, 110, background )
            		  Eradication.DrawOutline( v.x - 250, ( v.z / 2 ) - 880, 500, 110, 4, outline )
            		  local mat = MutinyNPCIcons.Get( "npc_purge" )
					if mat then
						surface.SetFont( "Eradication.Font.70" )
						local tw, th = surface.GetTextSize( "Purge Store" )
						local tx = -10 + ( th + 10 ) * 0.5
						surface.SetDrawColor( 255, 255, 255, flash.a )
						surface.SetMaterial( mat )
						surface.DrawTexturedRect( tx - tw * 0.5 - th - 10, ( v.z / 2 ) - 865, th, th )
						Eradication.DrawText( "Purge Store", "Eradication.Font.70", tx, ( v.z / 2 ) - 865, flash )
					else
						Eradication.DrawText( "Purge Store", "Eradication.Font.70", -10, ( v.z / 2 ) - 865, flash )
					end
        		  cam.End3D2D()
    	    end
    	    self:DrawModel(flags)
    	end
    else
        function ENT:Initialize()
            self:SetHullType( HULL_HUMAN )
            self:SetUseType( SIMPLE_USE )
            self:SetHullSizeNormal()
            self:SetNPCState(NPC_STATE_SCRIPT)
            self:SetSolid( SOLID_BBOX)
            self:SetMaxYawSpeed(90)
            self:SetCollisionGroup( COLLISION_GROUP_NONE )

            local phys = self:GetPhysicsObject()
            if phys:IsValid() then phys:Wake() end
        end

        function ENT:AcceptInput( name, activator, caller )
            if not activator:IsPlayer() then return end
            if activator:GetPos():Distance( self:GetPos() ) > 80 then return end
            net.Start( "Eradication.Send.Store" )
                net.WriteInt( Eradication.GetPoints( activator, false ), 32 )
                net.WriteTable( Eradication.StoreItems )
            net.Send( activator )
        end
    end
