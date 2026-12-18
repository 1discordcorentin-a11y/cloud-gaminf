-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_casino/christmascasino/cl_web.lua
local document=include("mutiny_casino/christmascasino/cl_document.lua")
local function unit()
    local wallet=UnifiedGambling.Wallet
    return wallet and wallet.Mode and wallet.Mode(LocalPlayer())=="credits" and 2 or 1
end
local function balance(cur)
    if cur==1 then return tonumber(LocalPlayer():getDarkRPVar("money")) or 0 end
    return tonumber(UnifiedGambling.Wallet.Balance(LocalPlayer())) or 0
end
local freeScript=[[(function(){if(window.__giftFreeV2)return;window.__giftFreeV2=1;var rt=function(){var f=document.querySelector('iframe'),w=f&&f.contentWindow,d=w&&w.document;return d&&d.body?{w:w,d:d}:null;};var shown=function(e){return !!e&&e.getBoundingClientRect().width>0;};var bet=function(d){var fb=d.getElementById('FeatureBuyAmountValue'),e=shown(fb)?fb:d.getElementById('BetAmountValue');if(!e)return NaN;var v=parseFloat(String(e.textContent).replace(/[^0-9.]/g,''));return isNaN(v)?NaN:Math.round(v);};var setBet=function(r,v){var H=r.w.hacksawCasino,ch=H&&H.PubSub&&H.PubSub.getChannel&&H.PubSub.getChannel('ui');if(!ch)return false;ch.publish('changeBetLevel',{action:'fromvalue',value:String(v)+'00'});return true;};var stepBet=function(r,cur,v){var d=r.d,m=shown(d.getElementById('FeatureBuyAmountValue')),b=d.getElementById((m?'FeatureBuyAmount':'BetAmount')+(cur<v?'Increase':'Decrease'));if(!b)return;var a={bubbles:true,cancelable:true,view:r.w,button:0,buttons:1};b.dispatchEvent(new r.w.MouseEvent('mousedown',a));a.buttons=0;b.dispatchEvent(new r.w.MouseEvent('mouseup',a));};var idle=function(d){var e=d.getElementById('hacksaw-casino');return !!e&&e.getAttribute('data-state')==='idle';};var mask=function(e){var v=window.__giftFreeWallet;if(!e||typeof v!=='number')return;var t=e.textContent,m=t.match(/\d[\d,]*(\.\d+)?/);if(!m)return;var s=v.toFixed(m[1]?m[1].length-1:0).replace(/\B(?=(\d{3})+(?!\d))/g,','),n=t.replace(m[0],s);if(n!==t)e.textContent=n;};var watch=function(r){var b=r.d.getElementById('BalanceValue');if(b&&!b.__giftFreeWatch){b.__giftFreeWatch=new r.w.MutationObserver(function(){mask(b);});b.__giftFreeWatch.observe(b,{childList:true,characterData:true,subtree:true});}mask(b);return b;};window.__giftFreeUnmask=function(){clearTimeout(window.__giftFreeMaskTimer);window.__giftFreeMaskTimer=setTimeout(function(){window.__giftFreeWallet=null;},2500);};var veil=function(d,on){var s=d.getElementById('GiftFreeVeil');if(on&&!s&&d.head){s=d.createElement('style');s.id='GiftFreeVeil';s.textContent='#FeatureBuyConfirmBody{visibility:hidden!important}';d.head.appendChild(s);}else if(!on&&s&&s.parentNode)s.parentNode.removeChild(s);};var tap=function(d,q){var e=d.querySelector(q);if(!e)return false;var b=e.getBoundingClientRect();if(e.disabled||b.width<=0||b.height<=0)return false;e.click();return true;};window.__giftFreeGo=function(target,mode){var r=rt();if(!r)return;var d=r.d,prev=bet(d),bv=d.getElementById('BalanceValue'),bn=bv?parseFloat(String(bv.textContent).replace(/[^0-9.]/g,'')):NaN;window.__giftFreePrev=isNaN(prev)||prev===target?null:prev;clearTimeout(window.__giftFreeMaskTimer);window.__giftFreeWallet=isNaN(bn)?null:bn;watch(r);veil(d,true);clearInterval(window.__giftFreeTimer);var n=0,step=0;window.__giftFreeTimer=setInterval(function(){try{n++;if(n>300){clearInterval(window.__giftFreeTimer);window.__giftFreeWallet=null;veil(d,false);if(window.MutinyXmas&&MutinyXmas.freeFailed)MutinyXmas.freeFailed();return;}if(step===0){var cur=bet(d);if(cur===target){step=1;return;}if(isNaN(cur))return;if(n<40){if(n%6===1)setBet(r,target);}else stepBet(r,cur,target);return;}if(step===1){if(tap(d,'button[data-feature-buy-id-cta="'+mode+'"]'))step=2;else if(n%10===0)tap(d,'#FeatureBuyToggle');return;}if(tap(d,'#FeatureBuyConfirmButton')){clearInterval(window.__giftFreeTimer);setTimeout(function(){veil(d,false);},500);}}catch(_){}},40);};window.__giftFreeRestore=function(target){clearInterval(window.__giftFreeTimer);clearTimeout(window.__giftFreeMaskTimer);window.__giftFreeWallet=null;var prev=window.__giftFreePrev;window.__giftFreePrev=null;var r=rt();if(!r)return;veil(r.d,false);if(!prev)return;var n=0,t=setInterval(function(){try{n++;if(n>1500){clearInterval(t);return;}if(!idle(r.d))return;var cur=bet(r.d);if(isNaN(cur))return;if(cur!==target){clearInterval(t);return;}if(n%5===1)setBet(r,prev);}catch(_){}},200);};setInterval(function(){try{var r=rt();if(!r)return;var d=r.d;if(typeof window.__giftFreeWallet==='number')watch(r);var o=d.getElementById('GiftFreeBonusOffer'),body=d.getElementById('FeatureBuyBody'),amt=d.getElementById('FeatureBuyAmountHolder');if(!o&&body&&amt&&d.head){var s=d.createElement('style');s.textContent='#GiftFreeBonusOffer{width:800px;max-width:95%;margin:0 auto 14px;padding:12px 16px;border-radius:5px;background:rgba(255,255,255,.95);color:#2d2d2d;display:flex;align-items:center;justify-content:space-between;text-align:left;font-family:inherit}#GiftFreeBonusOffer[hidden]{display:none}#GiftFreeBonusOffer strong{display:block;font-size:19px;line-height:1.3}#GiftFreeBonusOffer span{display:block;font-size:16px;line-height:1.5;color:#474747}#GiftFreeBonusClaim{flex-shrink:0;margin-left:18px;padding:10px 14px;border-radius:4px;background:#2d2d2d;color:#fff;font-family:inherit;font-size:16px;font-weight:700;cursor:pointer;border:0}';d.head.appendChild(s);o=d.createElement('div');o.id='GiftFreeBonusOffer';o.hidden=true;o.innerHTML='<div><strong id="GiftFreeBonusTitle"></strong><span id="GiftFreeBonusText"></span></div><button id="GiftFreeBonusClaim" type="button">Play free bonus</button>';body.insertBefore(o,amt);d.getElementById('GiftFreeBonusClaim').addEventListener('click',function(e){e.preventDefault();e.stopPropagation();window.__giftFreeAvail=false;o.hidden=true;if(window.MutinyXmas&&MutinyXmas.freeStart)MutinyXmas.freeStart();});}if(o){o.hidden=!window.__giftFreeAvail;var ti=d.getElementById('GiftFreeBonusTitle'),tx=d.getElementById('GiftFreeBonusText'),a=window.__giftFreeTitle||'',v=(window.__giftFreeValue||'')+' free';if(ti&&ti.textContent!==a)ti.textContent=a;if(tx&&tx.textContent!==v)tx.textContent=v;}}catch(_){}},300);}());]]

return function(c)
    local class="UnifiedGambling.Game."..c.net
    local pageURL=document.urls[c.gameId]
    local build=util.CRC(pageURL).."/11"
    local registered=vgui.GetControlTable(class)
    if registered and registered.ChristmasWebBuild==build then return end
    local active,config
    local serial=math.floor(SysTime()*1000)%2147483648
    local PANEL={ChristmasWebBuild=build}
    local hasFree=c.freeBonusMode~=nil and c.freeBonusBet~=nil
    local offer={available=false,mode=c.freeBonusMode,bet=c.freeBonusBet,value=0}
    for _,m in ipairs(c.modes) do if m.id==c.freeBonusMode then offer.value=c.freeBonusBet*m.cost end end
    local function visible(panel)
        if panel.switchedAway then return false end
        if IsValid(panel.dhtml) and not panel.dhtml:IsVisible() then return false end
        while IsValid(panel) do
            if not panel:IsVisible() or panel.MutinyShrunk==true then return false end
            panel=panel:GetParent()
        end
        return true
    end
    local function freeValue()
        local value=offer.value or 0
        return DarkRP and DarkRP.formatMoney and DarkRP.formatMoney(value) or "$"..string.Comma(value)
    end
    function PANEL:SyncVisibility()
        if not self.booted or not IsValid(self.dhtml) then return end
        local showing=visible(self)
        if self.wasVisible==showing then return end
        self.wasVisible=showing
        self.dhtml:RunJavascript("if(window.MutinyDocument)MutinyDocument.visibility("..tostring(showing)..")")
        if not showing then self:Finish() end
    end
    function PANEL:Call(method,value)
        if IsValid(self.dhtml) then self.dhtml:Call("if(window.MutinyDocument)MutinyDocument."..method.."("..(value or "")..")") end
    end
    function PANEL:Configure()
        if not self.booted or not config then return end
        if not self.shown then self.pageLevels=config.levels end
        self:Call("configure",util.TableToJSON({unit=self.unit,balance=self.balance or balance(self.unit),levels=config.levels,modes=config.modes,enabled=config.enabled==true}))
    end
    function PANEL:SyncOffer()
        if not hasFree or not IsValid(self.dhtml) or not self.shown then return end
        local show=offer.available and not offer.used and not self.freeBonus and not self.pending and config and config.enabled and true or false
        local value=freeValue()
        if self.offerShown==show and self.offerValue==value then return end
        self.offerShown,self.offerValue=show,value
        self.dhtml:Call(freeScript.."window.__giftFreeAvail="..tostring(show)..";window.__giftFreeTitle="..string.format("%q","Your free "..c.freeTitle.." bonus")..";window.__giftFreeValue="..string.format("%q",value)..";")
    end
    function PANEL:StartFreeBonus(reloaded)
        if not hasFree or self.freeBonus or self.pending or not offer.available or offer.used or not config or not config.enabled then return end
        if self.unit~=1 or unit()~=1 then
            UnifiedGambling.Notify("Switch the casino to cash to play your free bonus.","generic",4)
            self.offerShown=nil self:SyncOffer()
            return
        end
        if self.pageLevels and table.HasValue(self.pageLevels,offer.bet) then
            self.freeBonus={started=RealTime()}
            self.dhtml:Call(freeScript.."window.__giftFreeAvail=false;window.__giftFreeGo("..string.format("%.0f",offer.bet)..","..string.format("%q",offer.mode)..");")
            return
        end
        if reloaded or not table.HasValue(config.levels,offer.bet) then
            UnifiedGambling.Notify("Your free bonus could not be prepared. Please try again shortly.","error",4)
            self.offerShown=nil self:SyncOffer()
            return
        end
        self.freeBonus={started=RealTime(),reload=true}
        self:StartDocument()
    end
    function PANEL:EndFreeBonus()
        if not self.freeBonus then return end
        self.freeBonus=nil
        if IsValid(self.dhtml) then self.dhtml:Call(freeScript.."window.__giftFreeRestore("..string.format("%.0f",offer.bet or 0)..");") end
        self.offerShown=nil
        self:SyncOffer()
    end
    function PANEL:Finish()
        if not self.pending or not self.got then return end
        net.Start(c.net..".finish") net.WriteUInt(self.pending,32) net.SendToServer()
        local win=self.roundWin or 0
        local free=self.freeRound
        self.balance,self.pending,self.got,self.freeRound=self.final,nil,false,nil
        if win>0 then UnifiedGambling.Notify("Won "..UnifiedGambling.Wallet.Format(win,self.unit==2 and "credits" or "cash").."!","success",4) end
        if free then self:EndFreeBonus() else self:SyncOffer() end
    end
    function PANEL:ShowRoundError(reason)
        self:Call("result",util.TableToJSON({error=reason}))
        UnifiedGambling.Notify(reason,"error",4)
        if self.freeBonus then self:EndFreeBonus() else self:SyncOffer() end
    end
    function PANEL:Wager(bet,mode)
        if self.pending then return end
        if not self.shown or not config or not config.enabled or not visible(self) then self:Call("result",util.TableToJSON({error="Wager unavailable"})) return end
        if not isnumber(mode) or mode~=math.floor(mode) or not config.modes[mode+1] or not table.HasValue(config.levels,bet) then return end
        if unit()~=self.unit then self:ShowRoundError("Your wallet changed. Reopen the game.") return end
        local free=self.freeBonus~=nil and offer.available and bet==offer.bet and config.modes[mode+1].id==offer.mode and self.unit==1
        serial=serial%4294967295+1
        self.pending,self.mode,self.sent,self.got,self.freeRound=serial,mode,RealTime(),false,free or nil
        net.Start(c.net..(free and ".claimfree" or ".play"))
        net.WriteUInt(mode,8) net.WriteDouble(bet) net.WriteUInt(serial,32) net.WriteUInt(self.unit,2)
        net.WriteData(config.digest,64) net.SendToServer()
        self:SyncOffer()
    end
    function PANEL:StartDocument()
        local html=self.dhtml
        self.booted,self.shown,self.loaded,self.balance,self.lastWebError=false,false,false,nil,nil
        self.wasVisible,self.pageLevels,self.offerShown=nil,nil,nil
        self.unit=unit()
        local function bind()
            html:AddFunction("MutinyXmas","boot",function()
                if not IsValid(self) or self.booted then return end
                self.booted=true
                self:SyncVisibility()
                self:Configure()
            end)
            html:AddFunction("MutinyXmas","progress",function(done,total)
                if not IsValid(self) or not isnumber(done) or not isnumber(total) or total<=0 then return end
                if done>=total then
                    self.loaded=true
                    MutinyWebLoadingHost.Stage(html,"prepare")
                else
                    MutinyWebLoadingHost.Stage(html,"load",math.Clamp(done/total,0,1))
                end
            end)
            html:AddFunction("MutinyXmas","play",function(b,m) if IsValid(self) then self:Wager(b,m) end end)
            html:AddFunction("MutinyXmas","finish",function(id) if IsValid(self) and self.pending==id then self:Finish() end end)
            html:AddFunction("MutinyXmas","shown",function()
                if not IsValid(self) then return end
                local first=not self.shown
                self.shown,self.loaded=true,true
                MutinyWebLoadingHost.Ready(html)
                if first then
                    self.offerShown=nil
                    self:SyncOffer()
                    if self.freeBonus and self.freeBonus.reload then
                        self.freeBonus=nil
                        self:StartFreeBonus(true)
                    end
                end
            end)
            html:AddFunction("MutinyXmas","error",function(message)
                if not IsValid(self) then return end
                self.lastWebError=string.sub(tostring(message),1,240)
                if not self.shown then MutinyWebLoadingHost.Fail(html,self.lastWebError) end
            end)
            html:AddFunction("MutinyXmas","freeStart",function() if IsValid(self) then self:StartFreeBonus() end end)
            html:AddFunction("MutinyXmas","freeFailed",function()
                if IsValid(self) and self.freeBonus and not self.pending then self:EndFreeBonus() end
            end)
            html:AddFunction("MutinyXmas","frames",function(n,median,p95,worst,source)
                if not IsValid(self) or not isnumber(n) or not isnumber(median) or not isnumber(p95) or not isnumber(worst) then return end
                source=source=="game" and "game" or "browser"
                self.webFrames={n=n,median=median,p95=p95,worst=worst,source=source}
                if self.printFrames then
                    self.printFrames=false
                    print(string.format("[%s] %d %s frames, median %.2f ms, 95th percentile %.2f ms, worst %.2f ms",c.title,n,source,median,p95,worst))
                end
            end)
        end
        html.OnDocumentReady=function() bind() html:Call("if(window.MutinyDocument&&MutinyDocument.hello)MutinyDocument.hello()") end
        bind()
        self.MutinyLoadingGameId=c.gameId
        local state=MutinyWebLoadingHost.Attach(self,html)
        if state then state.custom=true end
        html:OpenURL(pageURL)
        net.Start(c.net..".ready") net.SendToServer()
    end
    function PANEL:Init()
        active=self
        self.webInstalled=true
        self.webBuildOnOpen=build
        self.dhtml=self:Add("DHTML")
        self.dhtml:Dock(FILL)
        self.dhtml:SetAllowLua(false)
        self:StartDocument()
    end
    function PANEL:Think()
        local now=RealTime()
        if self.pending then
            if self.got and now-(self.keep or self.sent)>8 then
                self.keep=now
                net.Start(c.net..".keepalive") net.WriteUInt(self.pending,32) net.SendToServer()
            elseif not self.got and now-self.sent>15 then
                self.pending=nil self.freeRound=nil self:ShowRoundError("Round response timed out")
            end
        elseif self.unit~=unit() then
            self.freeBonus=nil
            self:StartDocument()
        end
    end
    function PANEL:OnSwitchedFrom()
        self.switchedAway=true
        self:SyncVisibility()
    end
    function PANEL:OnSwitchedTo()
        self.switchedAway=false
        self:SyncVisibility()
    end
    PANEL.OnShrunk=PANEL.SyncVisibility
    PANEL.OnRestored=PANEL.SyncVisibility
    function PANEL:OnRemove()
        self:Finish()
        if active==self then active=nil end
    end
    vgui.Register(class,PANEL,"DPanel")
    hook.Add("Think","ChristmasCasino.Visibility."..c.gameId,function()
        if IsValid(active) then active:SyncVisibility() end
    end)
    concommand.Remove(c.gameId.."_frame_times")
    concommand.Add(c.gameId.."_frame_times",function()
        if IsValid(active) and active.shown then active.printFrames=true active:Call("measure") end
    end)
    net.Receive(c.net..".config",function()
        local cfg={enabled=net.ReadBool(),reason=net.ReadString(),protocol=net.ReadString(),digest=net.ReadString(),top=net.ReadDouble(),unit=net.ReadUInt(16),modes={},levels={}}
        for i=1,net.ReadUInt(8) do cfg.modes[i]={id=net.ReadString(),cost=net.ReadUInt(16)} end
        for i=1,net.ReadUInt(8) do cfg.levels[i]=net.ReadDouble() end
        local freeMode,freeBet,freeHeld=net.ReadString(),net.ReadDouble(),net.ReadBool()
        cfg.enabled=cfg.enabled and cfg.protocol==c.protocol and #cfg.digest==64 and #cfg.modes==#c.modes
        for i,m in ipairs(cfg.modes) do cfg.enabled=cfg.enabled and m.id==c.modes[i].id and m.cost==c.modes[i].cost end
        config=cfg
        if hasFree and freeMode==c.freeBonusMode and freeBet==c.freeBonusBet then
            offer.mode,offer.bet=freeMode,freeBet
            if freeHeld then offer.available=true end
        end
        if IsValid(active) then active:Configure() active:SyncOffer() end
    end)
    net.Receive(c.net..".free",function()
        local available,mode,bet,value=net.ReadBool(),net.ReadString(),net.ReadDouble(),net.ReadDouble()
        if not hasFree or mode~=c.freeBonusMode or bet~=c.freeBonusBet then return end
        local gained=available and not offer.available
        offer.available,offer.mode,offer.bet,offer.value=available,mode,bet,value
        if available then offer.used=nil end
        if IsValid(active) then
            if gained and active.booted then net.Start(c.net..".ready") net.SendToServer() end
            active:SyncOffer()
        end
    end)
    net.Receive(c.net..".result",function()
        local ok,id=net.ReadBool(),net.ReadUInt(32)
        if not IsValid(active) or active.pending~=id or active.got then return end
        if not ok then active.pending=nil active.freeRound=nil active:ShowRoundError(net.ReadString()) return end
        local mode,cur,free=net.ReadUInt(8),net.ReadUInt(2),net.ReadBool()
        local bet,cost,charged,win,after,final=net.ReadDouble(),net.ReadDouble(),net.ReadDouble(),net.ReadDouble(),net.ReadDouble(),net.ReadDouble()
        local n=net.ReadUInt(16)
        local raw=util.Decompress(net.ReadData(n),c.maxRoundBytes+c.maxResponseBytes)
        local p=raw and util.JSONToTable(raw)
        if not p or not p.round or p.id~=id or p.bet~=bet or p.cost~=cost or p.win~=win or after+win~=final or mode~=active.mode or cur~=active.unit or free~=(active.freeRound==true) or charged~=(free and 0 or cost) then
            net.Start(c.net..".finish") net.WriteUInt(id,32) net.SendToServer()
            active.pending=nil active.freeRound=nil active:ShowRoundError("Invalid round response") return
        end
        if free then offer.used=true end
        active.got,active.balance,active.final,active.roundWin=true,after,final,win
        active:Call("result",raw)
        if free and IsValid(active.dhtml) then active.dhtml:Call(freeScript.."window.__giftFreeUnmask();") end
        if not visible(active) then active:Finish() end
    end)
    net.Receive(c.net..".settled",function()
        local id,cur,value=net.ReadUInt(32),net.ReadUInt(2),net.ReadDouble()
        if IsValid(active) and cur==active.unit and not active.pending then active.balance=value active:Configure() end
    end)
end

