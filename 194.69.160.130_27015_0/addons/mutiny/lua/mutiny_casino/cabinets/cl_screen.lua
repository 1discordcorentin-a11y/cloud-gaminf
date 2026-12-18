-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_casino/cabinets/cl_screen.lua
MutinyCabinets.Screen = {}
local M = MutinyCabinets.Screen
M.Angle = Angle(0, 90, 90)

function M.Project(cab, origin, direction)
    local screen = MutinyCabinets.Config.Screen
    local pos = cab:LocalToWorld(screen.pos)
    local ang = cab:LocalToWorldAngles(M.Angle)
    local normal = ang:Up()
    if (origin - pos):Dot(normal) <= 0 or direction:Dot(normal) >= -0.0001 then return end
    local hit = util.IntersectRayWithPlane(origin, direction, pos, normal)
    if not hit then return end
    local offset, scale = hit - pos, screen.w / screen.res[1]
    return offset:Dot(ang:Forward()) / scale, offset:Dot(ang:Right()) / scale
end

function M.Contains(x, y, rect)
    return x ~= nil and y ~= nil and x >= rect.x and y >= rect.y
        and x < rect.x + rect.w and y < rect.y + rect.h
end

M.Bridge = [=[
(function () {
    if (window.MutinyCabinetPointerVersion === 5) return;
    window.MutinyCabinetPointerVersion = 5;
    var over = null, pressed = null;
    function editable(target) {
        return target && target.tagName === 'INPUT' && /^(text|number)$/.test(target.type)
            && !target.disabled && !target.readOnly;
    }
    function keypad(input) {
        var previous = document.getElementById('MutinyCabinetKeypad');
        if (previous) previous.remove();
        var shade = document.createElement('div');
        shade.id = 'MutinyCabinetKeypad';
        shade.style.cssText = 'position:fixed;left:0;top:0;right:0;bottom:0;z-index:2147483647;background:rgba(0,0,0,.55);display:flex;align-items:center;justify-content:center';
        var box = document.createElement('div');
        box.style.cssText = 'width:294px;padding:16px;background:#292929;border:1px solid #3d3d3d;border-radius:6px;color:#dcdcdc;font:500 20px "Montserrat Medium",Montserrat,Arial,sans-serif;box-sizing:border-box';
        box.style.transform = 'scale(' + Math.min(innerWidth / 960, innerHeight / 540) + ')';
        var title = document.createElement('div');
        title.textContent = /loss/i.test(input.id) ? 'Loss limit' : 'Win limit';
        var display = document.createElement('div');
        var value = input.value || '';
        var fresh = true;
        display.style.cssText = 'background:#1e1e1e;border-radius:4px;padding:12px;margin:16px 0;text-align:right;min-height:24px;overflow:hidden;font-variant-numeric:tabular-nums';
        display.textContent = value || '0';
        var keys = document.createElement('div');
        keys.style.cssText = 'display:grid;grid-template-columns:repeat(3,1fr);gap:6px';
        ['7','8','9','4','5','6','1','2','3','.','0','Del','Clear','Cancel','Done'].forEach(function (key) {
            var button = document.createElement('button');
            button.textContent = key;
            button.type = 'button';
            var base = key === 'Done' ? '#4a4a4a' : '#343434';
            button.style.cssText = 'all:initial;box-sizing:border-box;text-align:center;padding:12px 0;cursor:pointer;background:'+
                base+';color:#dcdcdc;border-radius:4px;font:500 18px "Montserrat Medium",Montserrat,Arial,sans-serif';
            button.addEventListener('mouseenter', function () { button.style.background = '#565656'; });
            button.addEventListener('mouseleave', function () { button.style.background = base; });
            button.addEventListener('click', function (event) {
                event.stopPropagation();
                if (key === 'Cancel') { shade.remove(); return; }
                if (key === 'Done') {
                    input.value = value;
                    input.dispatchEvent(new Event('input', {bubbles:true}));
                    input.dispatchEvent(new Event('change', {bubbles:true}));
                    shade.remove();
                    return;
                }
                if (key === 'Clear') value = '';
                else if (key === 'Del') value = value.slice(0,-1);
                else {
                    if (fresh) value = '';
                    if (key !== '.' || value.indexOf('.') < 0)
                        value = (value + key).slice(0, input.maxLength > 0 ? input.maxLength : 14);
                }
                fresh = false;
                display.textContent = value || '0';
            });
            keys.appendChild(button);
        });
        box.appendChild(title); box.appendChild(display); box.appendChild(keys);
        shade.appendChild(box);
        document.body.appendChild(shade);
    }
    function framePoint(frame, x, y) {
        var rect = frame.getBoundingClientRect();
        if (!rect.width || !rect.height) throw new Error('Frame has no viewport');
        return [(x - rect.left) * frame.offsetWidth / rect.width - frame.clientLeft,
            (y - rect.top) * frame.offsetHeight / rect.height - frame.clientTop];
    }
    function send(target, type, x, y, buttons, related) {
        if (!target) return;
        var view = target.ownerDocument ? target.ownerDocument.defaultView : window;
        try {
            var frames = [];
            for (var current = view; current && current !== window; current = current.parent) {
                var frame = current.frameElement;
                if (!frame) break;
                frames.unshift(frame);
            }
            for (var i = 0; i < frames.length; i++) {
                var point = framePoint(frames[i], x, y);
                x = point[0]; y = point[1];
            }
        } catch (ignore) { return; }
        var options = {bubbles: type !== 'mouseenter' && type !== 'mouseleave',
            cancelable: true, view: view, clientX: x, clientY: y,
            button: 0, buttons: buttons, detail: type === 'click' ? 1 : 0,
            relatedTarget: related || null};
        if (type.indexOf('mouse') === 0 && view.PointerEvent) {
            var pointerOptions = Object.assign({}, options, {pointerId:1,pointerType:'mouse',isPrimary:true});
            target.dispatchEvent(new view.PointerEvent(type.replace('mouse','pointer'), pointerOptions));
        }
        target.dispatchEvent(new view.MouseEvent(type, options));
    }
    function targetAt(x, y) {
        var doc = document, target = null;
        try {
            for (var depth = 0; depth < 8; depth++) {
                target = doc.elementFromPoint(x, y);
                if (!target || target.tagName !== 'IFRAME' || !target.contentDocument) break;
                var point = framePoint(target, x, y);
                x = point[0]; y = point[1];
                doc = target.contentDocument;
            }
        } catch (ignore) { return null; }
        return target;
    }
    function hover(target, x, y, buttons) {
        if (target === over) return;
        send(over, 'mouseout', x, y, buttons, target);
        send(over, 'mouseleave', x, y, buttons, target);
        send(target, 'mouseover', x, y, buttons, over);
        send(target, 'mouseenter', x, y, buttons, over);
        over = target;
    }
    window.MutinyCabinetPointer = function (kind, x, y) {
        if (kind === 'cancel') {
            send(pressed || document, 'mouseup', -1, -1, 0);
            pressed = null;
            hover(null, -1, -1, 0);
            window.dispatchEvent(new Event('blur'));
            return;
        }
        var target = x >= 0 && y >= 0 && x < innerWidth && y < innerHeight
            ? targetAt(x, y) : null;
        hover(target, x, y, pressed ? 1 : 0);
        if (kind === 'move') {
            send(target || document, 'mousemove', x, y, pressed ? 1 : 0);
        } else if (kind === 'down') {
            pressed = target;
            send(target, 'mousedown', x, y, 1);
        } else if (kind === 'up') {
            var down = pressed;
            pressed = null;
            send(target || document, 'mouseup', x, y, 0);
            if (down && target === down && down.isConnected) {
                if (editable(down)) keypad(down);
                else send(down, 'click', x, y, 0);
            }
        }
    };
}());
]=]

function M.Pointer(html, kind, x, y)
    if not IsValid(html) or html:IsLoading() then return end
    if kind ~= "move" and kind ~= "down" and kind ~= "up" and kind ~= "cancel" then return end
    if x and y and x >= 0 and y >= 0 and html.GetWide and html.GetTall then
        local screen = MutinyCabinets.Config.Screen
        x, y = x * html:GetWide() / screen.res[1], y * html:GetTall() / screen.res[2]
    end
    local call = string.format("window.MutinyCabinetPointer('%s',%.3f,%.3f);", kind, x or -1, y or -1)
    local now = RealTime()
    if kind ~= "move" or now >= (html.MutinyPointerBridgeAt or 0) then
        html.MutinyPointerBridgeAt = now + 1
        html:Call(M.Bridge .. "\n" .. call)
    else
        html:Call("if(window.MutinyCabinetPointer)" .. call)
    end
end

function M.DisablePanelInput(panel)
    panel:SetMouseInputEnabled(false)
    panel:SetKeyboardInputEnabled(false)
    for _, child in ipairs(panel:GetChildren()) do M.DisablePanelInput(child) end
end

