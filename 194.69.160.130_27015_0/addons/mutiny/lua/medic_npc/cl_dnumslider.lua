-- oink.industries
-- lua source: addons/mutiny/lua/medic_npc/cl_dnumslider.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

local PANEL = {};

function PANEL:Init()
	self.Increment = 1;
	self.Slider.Color = Color( 0, 0, 0, 0 );
	self.Slider.OutlineColor = Color( 0, 0, 0, 0 );
	self.Slider.NotchColor = Color( 255, 255, 255, 85 );

	self.Slider.OnCursorMoved = function( _slider, _x, _y )
		if ( !_slider.Dragging && !_slider.Knob.Depressed ) then return; end;

		local _slider_increment = 1 / ( self:GetRange() / self:GetIncrement() );

		local _w, _h = _slider:GetSize();
		local _knob_w, _knob_h = _slider.Knob:GetSize();

		if ( _slider.m_bTrappedInside ) then
			_x = _x - _knob_w * 0.5;
			_y = _y - _knob_h * 0.5;
			_w = _w - _knob_w;
			_h = _h - _knob_h;
		end

		_x = math.Clamp( _x, 0, _w ) / _w;
		_y = math.Clamp( _y, 0, _h ) / _h;

		_x = math.Clamp( math.Round( _x / _slider_increment ) * _slider_increment, 0, 1 );
		_y = math.Clamp( math.Round( _y / _slider_increment ) * _slider_increment, 0, 1 );

		if ( _slider.m_iLockX ) then
			_x = _slider.m_iLockX;
		end;

		if ( _slider.m_iLockY ) then
			_y = _slider.m_iLockY;
		end;

		_x, _y = _slider:TranslateValues( _x, _y );

		_slider:SetSlideX( _x );
		_slider:SetSlideY( _y );

		_slider:InvalidateLayout();
	end;

	self.Slider.SetColor = function( _slider, _color )
		_slider.Color = _color;
	end;

	self.Slider.SetOutlineColor = function( _slider, _color )
		_slider.OutlineColor = _color;
	end;

	self.Slider.SetNotchColor = function( _slider, _color )
		_slider.NotchColor = _color;
	end;

	self.Slider.Paint = function( _slider, _w, _h )

		surface.SetDrawColor( _slider.OutlineColor );
		surface.DrawOutlinedRect( 1, 0, _w-2, _h );
		draw.RoundedBox( 0, 1, 0, _w-2, _h, _slider.Color );

		draw.RoundedBox( 0, 7, _h - 5, _w - 14, 1, _slider.NotchColor );

		local _range = self:GetRange();
		for i = 0, _range, self:GetIncrement() do
			draw.RoundedBox( 0, 7 + ( i * ( ( _w - 15 ) / _range ) ), 5, 1, _h-10, _slider.NotchColor );
		end;
	end;
end;

function PANEL:GetIncrement()
	return self.Increment || 1;
end;

function PANEL:SetIncrement( _value )

	_value = math.Clamp( tonumber( _value ) || 1, 1, self:GetRange() );

	if ( self:GetIncrement() == _value ) then return; end;

	self.Increment = _value;
end;

function PANEL:SetTextColor( _color )
	self.TextArea:SetTextColor( _color );
end;

function PANEL:SetFont( _font )
	self.TextArea:SetFont( _font );
end;

vgui.Register( "Carm.DNumSlider", PANEL, "DNumSlider" );
