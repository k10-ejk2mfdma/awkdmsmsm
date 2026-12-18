local LPH_NO_VIRTUALIZE = LPH_NO_VIRTUALIZE or function(...) return ... end
local RenderESP = (function()
local m_floor = math.floor
local m_min = math.min
local m_max = math.max
local m_abs = math.abs
local m_clamp = math.clamp
local v2_new = Vector2.new
local c3_rgb = Color3.fromRGB
local os_clock = os.clock
local s_format = string.format
local rawWtvp = Camera and Camera.WorldToViewportPoint or nil
local function wtvp(cam, worldPos)
    cam = cam or Camera or Workspace.CurrentCamera
    rawWtvp = rawWtvp or cam.WorldToViewportPoint
    local sp, onScreen = rawWtvp(cam, worldPos)
    if sp.Z > 0 and Nexara.IsStretchActive and Nexara.IsStretchActive() then
        local vp = cam.ViewportSize
        local cy = vp.Y * 0.5
        local upMag = cam.CFrame.UpVector.Magnitude
        local sy = sp.Y
        if upMag >= 0.999 then
            local amt = m_clamp(tonumber(Config.StretchedAmount) or 133, 100, 200)
            sy = cy + (sy - cy) * (100 / amt)
        end
        local vis = (sp.X >= 0 and sp.X <= vp.X and sy >= 0 and sy <= vp.Y)
        return Vector3.new(sp.X, sy, sp.Z), vis
    end
    return sp, onScreen
end
getAttr = getAttr or game.GetAttribute
local ffc = game.FindFirstChild
local ffcWhichIsA = game.FindFirstChildWhichIsA
local isA = game.IsA
local lastTextUpdateTime = 0
local seenGens = {}
local seenPallets = {}
local seenWindows = {}
local seenGates = {}
local seenTraps = {}
local seenZombies = {}
local lastBearTrapScanTime = 0
local lastBearTrapMapScanTime = 0
local cachedBearTraps = nil
local lastZombieScanTime = 0
local lastZombieMapScanTime = 0
local cachedZombies = nil
local wasInLobby = false
local lastPalletSortTime = 0
local cachedPalletEntries = {}
local function sortPalletByDist(a, b) return a.Dist < b.Dist end
local lastPalletCheckTime = 0
local cachedDroppingHRPPos = nil
local lastHighlightCleanTime = 0
local lastTopSkillUpdateTime = 0
local cachedTopKillerSkillStr = nil
local cachedTopKillerSkillData = nil
local prevFbState = nil
local prevNoFogState = nil
local lastFullbrightCheck = 0
local prevStretchDrawText = false
local menuPos = nil
local menuSize = nil
local IsInMenu = LPH_NO_VIRTUALIZE(function(sx, sy)
    if not menuPos or not menuSize then return false end
    return sx >= (menuPos.X - 20) and sx <= (menuPos.X + menuSize.X + 20) and sy >= (menuPos.Y - 45) and sy <= (menuPos.Y + menuSize.Y + 20)
end)
local function isRootInView(rootScreen, onScreen)
    if not rootScreen or rootScreen.Z <= 0 then return false end
    if not onScreen then
        local vp = Camera and Camera.ViewportSize
        if not vp or rootScreen.X < -180 or rootScreen.X > (vp.X + 180) or rootScreen.Y < -220 or rootScreen.Y > (vp.Y + 220) then
            return false
        end
    end
    return not IsInMenu(rootScreen.X, rootScreen.Y)
end
local function GetOrCreateObjDrawing(map, key, textSize)
    local txt = map[key]
    if not txt then
        txt = Nexara._Skel.SafeDrawingNew("Text")
        txt.Size = textSize or 13
        txt.Center = true
        txt.Outline = true
        txt.OutlineColor = c3_rgb(0, 0, 0)
        map[key] = txt
    end
    return txt
end
local function DrawWorldText(txt, worldPos, textStr, col, alpha, pxYOffset, vAlign)
    if not txt then return end
    if not worldPos or not textStr or textStr == "" or not alpha or alpha <= 0.01 then
        if txt.Visible then txt.Visible = false end
        return
    end
    local sp, onScreen = wtvp(Camera, worldPos)
    if onScreen and sp.Z > 0 and not IsInMenu(sp.X, sp.Y) then
        if txt.Text ~= textStr then txt.Text = textStr end
        if col and txt.Color ~= col then txt.Color = col end
        txt.Transparency = alpha
        local textH = (txt.TextBounds and txt.TextBounds.Y > 0) and txt.TextBounds.Y or (txt.Size or 12)
        local baseY = (vAlign == "top") and (sp.Y - textH) or ((vAlign == "bottom") and sp.Y or (sp.Y - textH * 0.5))
        txt.Position = v2_new(m_floor(sp.X), m_floor(baseY + (pxYOffset or 0)))
        if not txt.Visible then txt.Visible = true end
    elseif txt.Visible then
        txt.Visible = false
    end
end
local function SyncStretchTextMode(useDraw)
    if useDraw then
        for _, m in ipairs({GenBillboards, PalletBillboards, WindowBillboards, GateBillboards, TrapBillboards}) do
            for _, bb in pairs(m) do
                if bb and bb.Enabled then bb.Enabled = false end
            end
        end
        for _, esp in pairs(ESP_Objects) do
            if esp.Billboard and esp.Billboard.Enabled then esp.Billboard.Enabled = false end
            if esp.BottomBillboard and esp.BottomBillboard.Enabled then esp.BottomBillboard.Enabled = false end
        end
    else
        for _, m in ipairs({GenDrawings, PalletDrawings, WindowDrawings, GateDrawings, TrapDrawings}) do
            for _, txt in pairs(m) do
                if txt and txt.Visible then txt.Visible = false end
            end
        end
        for _, esp in pairs(ESP_Objects) do
            if esp.TopText and esp.TopText.Visible then esp.TopText.Visible = false end
            if esp.BottomText and esp.BottomText.Visible then esp.BottomText.Visible = false end
            if esp.PerkText and esp.PerkText.Visible then esp.PerkText.Visible = false end
            if esp.StretchIconWrap and esp.StretchIconWrap.Visible then esp.StretchIconWrap.Visible = false end
        end
    end
end
local ESP_Alpha = setmetatable({}, { __mode = "k" })
local function CleanMatchObjects()
    if _PruneDeadDrawings then pcall(_PruneDeadDrawings) end
    for k in pairs(ESP_Alpha) do
        if typeof(k) == "Instance" then
            ESP_Alpha[k] = nil
        end
    end
    for _, txt in pairs(GenDrawings) do pcall(_P.R, txt) end
    table.clear(GenDrawings)
    for _, bb in pairs(GenBillboards) do pcall(_P.D, bb) end
    table.clear(GenBillboards)
    for _, hl in pairs(GenAuras) do pcall(_P.D, hl) end
    table.clear(GenAuras)
    for _, txt in pairs(PalletDrawings) do pcall(_P.R, txt) end
    table.clear(PalletDrawings)
    for _, bb in pairs(PalletBillboards) do pcall(_P.D, bb) end
    table.clear(PalletBillboards)
    for _, hl in pairs(PalletAuras) do pcall(_P.D, hl) end
    table.clear(PalletAuras)
    for _, txt in pairs(WindowDrawings) do pcall(_P.R, txt) end
    table.clear(WindowDrawings)
    for _, bb in pairs(WindowBillboards) do pcall(_P.D, bb) end
    table.clear(WindowBillboards)
    for _, hl in pairs(WindowAuras) do pcall(_P.D, hl) end
    table.clear(WindowAuras)
    for _, bha in pairs(WindowAdornments) do pcall(_P.D, bha) end
    table.clear(WindowAdornments)
    for _, txt in pairs(GateDrawings) do pcall(_P.R, txt) end
    table.clear(GateDrawings)
    for _, bb in pairs(GateBillboards) do pcall(_P.D, bb) end
    table.clear(GateBillboards)
    for _, txt in pairs(TrapDrawings) do pcall(_P.R, txt) end
    table.clear(TrapDrawings)
    for _, bb in pairs(TrapBillboards) do pcall(_P.D, bb) end
    table.clear(TrapBillboards)
    for _, hl in pairs(TrapAuras) do pcall(_P.D, hl) end
    table.clear(TrapAuras)
    for _, txt in pairs(ZombieDrawings) do pcall(_P.R, txt) end
    table.clear(ZombieDrawings)
    for _, bb in pairs(ZombieBillboards) do pcall(_P.D, bb) end
    table.clear(ZombieBillboards)
    for _, hl in pairs(ZombieAuras) do pcall(_P.D, hl) end
    table.clear(ZombieAuras)
    table.clear(CachedGenerators)
    table.clear(CachedPallets)
    table.clear(CachedWindows)
    table.clear(CachedGates)
    table.clear(cachedPalletEntries)
    cachedBearTraps = nil
    cachedZombies = nil
    lastBearTrapScanTime = 0
    lastBearTrapMapScanTime = 0
    lastZombieScanTime = 0
    lastZombieMapScanTime = 0
end
Nexara._CleanMatchForTeleport = CleanMatchObjects
local lastRenderClock = os_clock()
local FADE_SPEED = 4.2
local anyAlphaAnimating = false
local espIsMobile = false
local lastMobileEspClock = 0
local mobileGenOrder = {}
local function sortGenByDist(a, b)
    return (a.CachedDist or 99999) < (b.CachedDist or 99999)
end
local stepAlpha = LPH_NO_VIRTUALIZE(function(key, isEnabled, dt)
    if espIsMobile then
        local t = isEnabled and 1 or 0
        ESP_Alpha[key] = t
        return t
    end
    local cur = ESP_Alpha[key]
    if not isEnabled then
        if not cur or cur <= 0 then return 0 end
        cur = m_max(0, cur - dt * FADE_SPEED)
        if cur <= 0.001 then
            ESP_Alpha[key] = 0
            return 0
        end
        anyAlphaAnimating = true
        ESP_Alpha[key] = cur
        return cur
    end
    if cur and cur >= 1 then return 1 end
    cur = m_min(1, (cur or 0) + dt * FADE_SPEED)
    if cur >= 0.999 then
        ESP_Alpha[key] = 1
        return 1
    end
    anyAlphaAnimating = true
    ESP_Alpha[key] = cur
    return cur
end)
local wasAllHidden = false
local cachedInLobby = nil
local cachedInCutscene = nil
local hasSuppressedHighlights = false
local function DisconnectMatchHighlightHooks() end
Nexara.DisconnectMatchHighlightHooks = DisconnectMatchHighlightHooks
RestoreSuppressedHighlights = function()
    hasSuppressedHighlights = false
end

local function HasActiveGameHighlight(target, altTarget)
    local function checkObj(obj)
        if not obj or not obj.Parent then return false end
        for _, ch in ipairs(obj:GetChildren()) do
            if isA(ch, "Highlight") and ch.Enabled and ch.Name ~= "AuraMute" and not ch.Name:find("^Nexara_") then
                if ch.FillTransparency < 0.99 or ch.OutlineTransparency < 0.99 then
                    return true
                end
            end
        end
        return false
    end
    return checkObj(target) or (altTarget ~= nil and altTarget ~= target and checkObj(altTarget))
end

local hasPendingEspSpawns = false
local _cachedIsMobileDevice = (_G.Nexara_IsMobileDevice and _G.Nexara_IsMobileDevice() == true) or false
local function readMainFrameRect(mf)
    if mf.Visible then
        return true, mf.AbsolutePosition, mf.AbsoluteSize
    end
    return false
end
local RenderESPCore = LPH_NO_VIRTUALIZE(function(dtArg)
        local nowClock = os_clock()
        espIsMobile = (Config.PlatformMode == "Mobile") or _cachedIsMobileDevice
        local isTextTick = (nowClock - lastTextUpdateTime >= (espIsMobile and 0.22 or 0.10))
        if isTextTick then lastTextUpdateTime = nowClock end
        local espSpawnBudget = espIsMobile and 2 or 8
        local retryEspSpawns = hasPendingEspSpawns
        hasPendingEspSpawns = false
        local doCleanHighlights = false
        if not espIsMobile and (nowClock - lastHighlightCleanTime > 5.0) then
            lastHighlightCleanTime = nowClock
            doCleanHighlights = true
        end
        local dt = m_clamp(type(dtArg) == "number" and dtArg or (nowClock - lastRenderClock), 0.001, 0.1)
        lastRenderClock = nowClock
        Camera = Workspace.CurrentCamera or Camera
        if not ScriptRunning or not Camera or (LocalPlayer and LocalPlayer:GetAttribute("RankedReturning") == true) then return end
        if isTextTick or cachedInLobby == nil then
            cachedInLobby = IsInLobby()
            cachedInCutscene = IsCutsceneActive()
            if Nexara.SyncOptionalRenderSteps then
                Nexara.SyncOptionalRenderSteps(cachedInLobby)
            end
        end
        local inLobby = cachedInLobby
        local inCutscene = cachedInCutscene
        if inLobby and wasInLobby and wasAllHidden and not isTextTick and not _G._NexaraLightingChildDirty
           and not Config.StretchedEnabled and not Config.CustomFOVEnabled
           and not (Config.Cosmetic_ChinaHat or Config.Cosmetic_Halo or Config.Cosmetic_Horns or Config.Cosmetic_Wings or Config.Cosmetic_MagicCircle or Config.Cosmetic_OrbitOrbs or Config.Cosmetic_JumpWave or Config.Cosmetic_WalkWave or Config.Cosmetic_HandTrail or Config.Cosmetic_Korblox or Config.Cosmetic_Headless or Config.Cosmetic_BodyAura or Config.Cosmetic_ForceFieldBody)
           and not (Nexara.HasActiveCosmetics or Nexara._cosmeticsStepped)
           and not (Nexara._WorldFastFx or (Config.WorldCustom_Weather and Config.WorldCustom_Weather ~= "None") or Config.WorldCustom_Lightning or Config.WorldCustom_Lantern) then
            if Window and Window.Visible and not espIsMobile and not mouseUnlockBound and UpdateMouseUnlockBinding then
                UpdateMouseUnlockBinding()
            end
            return
        end
        local allPlayers = CachedActivePlayers
        if Window and Window.Visible then
            if not espIsMobile and not mouseUnlockBound and UpdateMouseUnlockBinding then
                UpdateMouseUnlockBinding()
            end
        elseif not inLobby and not espIsMobile then
            if UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
                if UserInputService.MouseBehavior ~= Enum.MouseBehavior.LockCenter then
                    UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
                    UserInputService.MouseIconEnabled = false
                end
            end
        end
        if Config.CustomFOVEnabled and not inCutscene and Camera.CameraType ~= Enum.CameraType.Scriptable then
            if Camera.FieldOfView ~= Config.FOV then
                Camera.FieldOfView = Config.FOV
            end
        end
        if Config.StretchedEnabled and Nexara.ApplyCameraStretch then Nexara.ApplyCameraStretch() end
        if TofCombat and TofCombat.StepAimbotAndFOV and (not inLobby or not TofCombat._lobbyDrawingsCleared) then
            TofCombat.StepAimbotAndFOV(dt)
        end
        local wantNoFog = (Config.NoFog == true or Config.RemoveFog == true)
        local fbTurnedOff = (prevFbState == true and not Config.Fullbright)
        local nfTurnedOff = (prevNoFogState == true and not wantNoFog)
        local lightingDirty = (_G._NexaraLightingChildDirty == true) or (prevFbState ~= Config.Fullbright) or (prevNoFogState ~= wantNoFog) or (Nexara._lastSyncedPresetId ~= Config.SelectedWorldPreset)
        if lightingDirty or (nowClock - lastFullbrightCheck) >= (espIsMobile and 0.60 or 0.25) then
            _G._NexaraLightingChildDirty = false
            lastFullbrightCheck = nowClock
            prevFbState = Config.Fullbright
            prevNoFogState = wantNoFog
            if Config.SelectedWorldPreset then
                if Nexara._lastSyncedPresetId ~= Config.SelectedWorldPreset then
                    ApplyWorldPresetEffects(Config.SelectedWorldPreset)
                end
                ApplyWorldPreset(Config.SelectedWorldPreset, true)
            elseif Nexara._lastSyncedPresetId ~= nil or fbTurnedOff or nfTurnedOff then
                if Nexara._lastSyncedPresetId ~= nil then
                    ApplyWorldPresetEffects(nil)
                end
                RestoreOriginalLighting()
            end
            if ApplyWorldCustomNow then
                ApplyWorldCustomNow(lightingDirty and "reapply_sync" or nowClock, true)
            end
            if Config.Fullbright and not Config.WorldCustom_Lighting then
                ApplyFullbrightNow()
            end
            if wantNoFog and not Config.WorldCustom_Fog then
                ApplyNoFogNow()
            end
        elseif ApplyWorldCustomNow and (Nexara._WorldFastFx or (Config.WorldCustom_Weather and Config.WorldCustom_Weather ~= "None") or Config.WorldCustom_Lightning or Config.WorldCustom_Lantern) then
            ApplyWorldCustomNow(nowClock, false)
        end
        if Config.CustomRedStain and not inLobby then
            ApplyCustomRedStainNow(nowClock)
        end
        if isTextTick and (Config.StreamerMode or Config.AvatarCopy_BlurName) and not inCutscene and StreamerManager and StreamerManager.Step then
            pcall(StreamerManager.Step)
        end
        if inLobby and not wasInLobby then
            wasInLobby = true
            HideAllESP()
            table.clear(PlayerItemCooldowns)
            table.clear(PlayerItemCache)
            table.clear(DroppedPallets)
            table.clear(BrokenPallets)
            table.clear(BlockedWindows)
            table.clear(BlockedWindowPositions)
            lastPalletSortTime = 0
            if Nexara.SyncOptionalRenderSteps then pcall(Nexara.SyncOptionalRenderSteps, true) end

            task.defer(function()
                if not ScriptRunning then return end
                CleanMatchObjects()
                if Nexara.CleanupMatchWorldHooks then pcall(Nexara.CleanupMatchWorldHooks) end
                if Nexara.DisconnectMapDescConn then pcall(Nexara.DisconnectMapDescConn) end
                if Nexara.SyncNoKillerCollision then pcall(Nexara.SyncNoKillerCollision, true) end
                if hasSuppressedHighlights then pcall(RestoreSuppressedHighlights) end
                if DisconnectMatchHighlightHooks then pcall(DisconnectMatchHighlightHooks) end
                if SanitizeCamera then pcall(SanitizeCamera) end
                if ResetKillerSkillStates then pcall(ResetKillerSkillStates) end
                if AutoParry and AutoParry.CleanupMatch then pcall(AutoParry.CleanupMatch) end
                if TofCombat and TofCombat.CleanupMatch then pcall(TofCombat.CleanupMatch) end
                if _PruneDeadDrawings then pcall(_PruneDeadDrawings) end
            end)
        elseif not inLobby then
            if wasInLobby then
                wasInLobby = false
                if ResetKillerSkillStates then pcall(ResetKillerSkillStates) end
                table.clear(PlayerItemCooldowns)
                if AutoParry and AutoParry.ResetForNewSpawn then
                    task.defer(function()
                        if ScriptRunning and AutoParry and AutoParry.ResetForNewSpawn then
                            pcall(AutoParry.ResetForNewSpawn)
                        end
                    end)
                end
                if SanitizeCamera then pcall(SanitizeCamera) end
                if Nexara and Nexara.SyncWorldContainers and (Config.WorldCustom_SmoothWorld or Config.WorldCustom_NoParticles) then
                    local delayWorld = espIsMobile and 3.8 or 2.0
                    task.delay(delayWorld, function()
                        if ScriptRunning and Nexara.IsInLobby and not Nexara.IsInLobby() then
                            Nexara.SyncWorldContainers(true)
                        end
                    end)
                end
            end
        end
        if isTextTick and hasSuppressedHighlights then
            RestoreSuppressedHighlights()
        end
        if isTextTick and Nexara.SyncNoKillerCollision and (Config.NoKillerCollision == true or Nexara._NoKillerColActive) then
            Nexara.SyncNoKillerCollision(false)
        end
        if not inCutscene and (Config.Cosmetic_ChinaHat or Config.Cosmetic_Halo or Config.Cosmetic_Horns or Config.Cosmetic_Wings or Config.Cosmetic_MagicCircle or Config.Cosmetic_OrbitOrbs or Config.Cosmetic_JumpWave or Config.Cosmetic_WalkWave or Config.Cosmetic_HandTrail or Config.Cosmetic_Korblox or Config.Cosmetic_Headless or Config.Cosmetic_BodyAura or Config.Cosmetic_ForceFieldBody) then
            if Nexara.StepCosmetics then Nexara.StepCosmetics(nowClock, dt) end
        elseif (Nexara.HasActiveCosmetics or Nexara._cosmeticsStepped) and Nexara.HideCosmetics then
            Nexara._cosmeticsStepped = false
            Nexara.HideCosmetics()
        end
        local isLoadingOrIntro = inCutscene and (LocalPlayer:GetAttribute("isspectating") ~= true)
        if inLobby or isLoadingOrIntro then
            if not wasAllHidden then
                HideAllESP()
                wasAllHidden = true
            end
            return
        end
        if wasAllHidden then
            wasAllHidden = false
            if #CachedGenerators == 0 and UpdateBackgroundCache then
                task.spawn(UpdateBackgroundCache)
            end
        end
        anyAlphaAnimating = false
        local killerMasterOn = (Config.ESP_KillerEnabled == true)
        local aKillerMaster = stepAlpha("KillerMaster", killerMasterOn, dt)
        local aKillerSkel   = stepAlpha("KillerSkel",   killerMasterOn and (Config.ESP_KillerSkeleton == true), dt)
        local aKillerChams  = stepAlpha("KillerChams",  killerMasterOn and (Config.ESP_KillerChams == true), dt)
        local aKillerNames  = stepAlpha("KillerNames",  killerMasterOn and (Config.ESP_KillerNames == true or Config.ESP_KillerDistance == true), dt)
        local aKillerKName  = stepAlpha("KillerKName",  killerMasterOn and (Config.ESP_NameKiller == true), dt)
        local aKillerStatus = stepAlpha("KillerStatus", killerMasterOn and (Config.ESP_KillerStatus == true), dt)
        local aKillerPerks  = stepAlpha("KillerPerks",  killerMasterOn and (Config.ESP_KillerPerks == true), dt)
        local aKillerSkills = stepAlpha("KillerSkills", Config.ESP_KillerSkills == true, dt)
        local survMasterOn  = (Config.ESP_SurvivorEnabled == true)
        local aSurvMaster   = stepAlpha("SurvMaster",   survMasterOn, dt)
        local aSurvBoxes    = stepAlpha("SurvBoxes",    survMasterOn and (Config.ESP_SurvivorBoxes == true), dt)
        local aSurvSkel     = stepAlpha("SurvSkel",     survMasterOn and (Config.ESP_SurvivorSkeleton == true), dt)
        local aSurvChams    = stepAlpha("SurvChams",    (survMasterOn or (inLobby and Config.ESP_LobbyEnabled == true)) and (Config.ESP_SurvivorChams == true), dt)
        local aSurvNames    = stepAlpha("SurvNames",    survMasterOn and (Config.ESP_SurvivorNames == true or Config.ESP_SurvivorDistance == true), dt)
        local aSurvStatus   = stepAlpha("SurvStatus",   survMasterOn and (Config.ESP_SurvivorStatus == true), dt)
        local aSurvSkills   = stepAlpha("SurvSkills",   survMasterOn and (Config.ESP_SurvivorSkills == true), dt)
        local aSurvItemIcon = stepAlpha("SurvItemIcon", survMasterOn and (Config.ESP_SurvivorItemIcon == true), dt)
        local aSurvPerks    = stepAlpha("SurvPerks",    survMasterOn and (Config.ESP_SurvivorPerks == true), dt)
        local aGenESP       = stepAlpha("GenESP",       Config.ESP_Generators == true, dt)
        local aGenChams     = stepAlpha("GenChams",     Config.ESP_GenChams == true, dt)
        local aPalletAura   = stepAlpha("PalletAura",   Config.ESP_PalletAura == true, dt)
        local aPalletESP    = stepAlpha("PalletESP",    Config.ESP_Pallets == true, dt)
        local aWindowAura   = stepAlpha("WindowAura",   Config.ESP_WindowAura == true, dt)
        local aWindowESP    = stepAlpha("WindowESP",    Config.ESP_Windows == true, dt)
        local aExitGates    = stepAlpha("ExitGates",    Config.ESP_ExitGates == true, dt)
        local aBearTraps    = stepAlpha("BearTraps",    Config.ESP_BearTraps == true, dt)
        local aZombies      = stepAlpha("Zombies",      Config.ESP_Zombies == true, dt)
        local anyKillerESP = (aKillerMaster > 0.01 or aKillerSkel > 0.01 or aKillerChams > 0.01 or aKillerNames > 0.01 or aKillerKName > 0.01 or aKillerStatus > 0.01 or aKillerPerks > 0.01 or aKillerSkills > 0.01)
        local anySurvESP   = inLobby and (Config.ESP_LobbyEnabled ~= false) or (aSurvMaster > 0.01 or aSurvBoxes > 0.01 or aSurvSkel > 0.01 or aSurvChams > 0.01 or aSurvNames > 0.01 or aSurvStatus > 0.01 or aSurvSkills > 0.01 or aSurvItemIcon > 0.01 or aSurvPerks > 0.01)
        local anyObjESP    = (aGenESP > 0.01 or aGenChams > 0.01 or aPalletAura > 0.01 or aPalletESP > 0.01 or aWindowAura > 0.01 or aWindowESP > 0.01 or aExitGates > 0.01 or aBearTraps > 0.01 or aZombies > 0.01)
        if not anyKillerESP and not anySurvESP and not anyObjESP then
            if not wasAllHidden then
                HideAllESP()
                wasAllHidden = true
            end
            return
        end
        local myRoot = GetRoot(LocalPlayer)
        local camPos = Camera.CFrame.Position
        local myPos = myRoot and myRoot.Position or camPos
        local mainFrame = Window and (Window.MainFrame or Window.Main)
        menuPos = nil
        menuSize = nil
        if Window and Window.Visible and mainFrame then
            local okM, isVis, aPos, aSize = pcall(readMainFrameRect, mainFrame)
            if okM and isVis then
                menuPos = aPos
                menuSize = aSize
            end
        end
        local amIKiller = (not inLobby) and (CurrentKillerPlayer == LocalPlayer or IsKiller(LocalPlayer))
        if amIKiller and CurrentKillerPlayer ~= LocalPlayer then CurrentKillerPlayer = LocalPlayer end
        local skelMaxDist = tonumber(Config.SkeletonMaxDistance) or 180
        local isMobDev = espIsMobile
        local useDrawText = (not isMobDev) and not (Nexara._Skel and Nexara._Skel.DrawingProbeFailed) and (typeof(Drawing) == "table" or typeof(Drawing) == "function") and ((Nexara.IsStretchActive and Nexara.IsStretchActive()) == true)
        if useDrawText ~= prevStretchDrawText then
            prevStretchDrawText = useDrawText
            isTextTick = true
            SyncStretchTextMode(useDrawText)
        end
        local effKTextAny = math.max(aKillerNames, aKillerKName, aKillerStatus, aKillerPerks)
        local effSTextAny = math.max(aSurvNames, aSurvStatus, aSurvSkills, aSurvItemIcon, aSurvPerks)
        local is3DTick = isTextTick or anyAlphaAnimating or retryEspSpawns
        local function canSpawnEsp()
            if espSpawnBudget > 0 then
                espSpawnBudget = espSpawnBudget - 1
                return true
            end
            hasPendingEspSpawns = true
            return false
        end
        local function drawStretchSurvIcon(esp, btmWorld, hasBtmText, alpha)
            local want = alpha > 0.01 and esp.CachedItemIcon ~= nil
            if not want then
                if esp.StretchIconWrap and esp.StretchIconWrap.Visible then esp.StretchIconWrap.Visible = false end
                return
            end
            local sp, onScreen = wtvp(Camera, btmWorld)
            if not onScreen or sp.Z <= 0 or IsInMenu(sp.X, sp.Y) then
                if esp.StretchIconWrap and esp.StretchIconWrap.Visible then esp.StretchIconWrap.Visible = false end
                return
            end
            local wrap = esp.StretchIconWrap
            if not wrap or not wrap.Parent then
                local sg = Nexara._Skel and Nexara._Skel.EnsureOverlayGui and Nexara._Skel.EnsureOverlayGui()
                if not sg then return end
                wrap = Instance.new("Frame")
                wrap.Name = "Nexara_StretchItemIcon"
                wrap.Size = UDim2.fromOffset(26, 26)
                wrap.AnchorPoint = Vector2.new(0.5, 0)
                wrap.BackgroundColor3 = Color3.fromRGB(16, 19, 28)
                wrap.BorderSizePixel = 0
                wrap.Parent = sg
                local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 6); c.Parent = wrap
                local st = Instance.new("UIStroke"); st.Thickness = 1.3; st.Parent = wrap
                local img = Instance.new("ImageLabel")
                img.Size = UDim2.fromOffset(20, 20)
                img.Position = UDim2.new(0.5, -10, 0.5, -10)
                img.BackgroundTransparency = 1
                img.ScaleType = Enum.ScaleType.Fit
                img.Parent = wrap
                esp.StretchIconWrap = wrap
                esp.StretchIconImg = img
                esp.StretchIconStroke = st
            end
            local yOff = hasBtmText and 17 or 2
            local guiOx, guiOy = 0, 0
            local sk = Nexara._Skel
            if sk and sk.IsAlive and sk.IsAlive(sk.OverlayGui) then
                local sgPos = sk.OverlayGui.AbsolutePosition
                local nowIns = os_clock()
                if not sk._insetCachedAt or (nowIns - sk._insetCachedAt) >= 0.5 then
                    sk._insetCachedAt = nowIns
                    local okI, insetTL = pcall(_GuiService.GetGuiInset, _GuiService)
                    sk._insetX = (okI and insetTL) and insetTL.X or 0
                    sk._insetY = (okI and insetTL) and insetTL.Y or 0
                end
                guiOx = sgPos.X + (sk._insetX or 0)
                guiOy = sgPos.Y + (sk._insetY or 0)
            end
            wrap.Position = UDim2.fromOffset(m_floor(sp.X - guiOx), m_floor(sp.Y - guiOy + yOff))
            wrap.BackgroundTransparency = 1 - (0.78 * alpha)
            if esp.StretchIconImg then
                if esp.StretchIconImg.Image ~= esp.CachedItemIcon then esp.StretchIconImg.Image = esp.CachedItemIcon end
                esp.StretchIconImg.ImageTransparency = 1 - alpha
            end
            if esp.StretchIconStroke then
                local sCol = esp.CachedItemOnCD and Color3.fromRGB(255, 130, 60) or Color3.fromRGB(140, 215, 255)
                if esp.StretchIconStroke.Color ~= sCol then esp.StretchIconStroke.Color = sCol end
                esp.StretchIconStroke.Transparency = 1 - (0.85 * alpha)
            end
            if not wrap.Visible then wrap.Visible = true end
        end
        local function hidePlayerBox(esp)
            if esp.BoxOutline.Visible then esp.BoxOutline.Visible = false end
            if esp.Box.Visible then esp.Box.Visible = false end
            if esp.GuiBox and esp.GuiBox.Visible then esp.GuiBox.Visible = false end
        end
        local function drawPlayerBox(esp, boxX, boxY, boxWidth, boxHeight, col, boxAlpha)
            local useGuiBox = (Nexara._Skel and (Nexara._Skel.DisableDrawing or Nexara._Skel.UseGui)) == true
            if useGuiBox then
                if esp.BoxOutline.Visible then esp.BoxOutline.Visible = false end
                if esp.Box.Visible then esp.Box.Visible = false end
                local sk = Nexara._Skel
                local gBox = esp.GuiBox
                if (not gBox or not gBox.Parent) and sk and sk.EnsureOverlayGui then
                    local sg = sk.EnsureOverlayGui()
                    if sg then
                        gBox = Instance.new("Frame")
                        gBox.Name = "Nexara_GuiBox"
                        gBox.BackgroundTransparency = 1
                        gBox.BorderSizePixel = 0
                        gBox.Parent = sg
                        local st = Instance.new("UIStroke")
                        st.Thickness = 1.5
                        st.Parent = gBox
                        esp.GuiBox = gBox
                        esp.GuiBoxStroke = st
                    end
                end
                if gBox and gBox.Parent then
                    local guiOx, guiOy = 0, 0
                    if sk and sk.IsAlive and sk.IsAlive(sk.OverlayGui) then
                        local sgPos = sk.OverlayGui.AbsolutePosition
                        local nowIns = os_clock()
                        if not sk._insetCachedAt or (nowIns - sk._insetCachedAt) >= 0.5 then
                            sk._insetCachedAt = nowIns
                            local okI, insetTL = pcall(_GuiService.GetGuiInset, _GuiService)
                            sk._insetX = (okI and insetTL) and insetTL.X or 0
                            sk._insetY = (okI and insetTL) and insetTL.Y or 0
                        end
                        guiOx = sgPos.X + (sk._insetX or 0)
                        guiOy = sgPos.Y + (sk._insetY or 0)
                    end
                    gBox.Position = UDim2.fromOffset(boxX - guiOx, boxY - guiOy)
                    gBox.Size = UDim2.fromOffset(boxWidth, boxHeight)
                    if esp.GuiBoxStroke then
                        esp.GuiBoxStroke.Color = col
                        esp.GuiBoxStroke.Transparency = 1 - boxAlpha
                    end
                    if not gBox.Visible then gBox.Visible = true end
                end
            else
                if esp.GuiBox and esp.GuiBox.Visible then esp.GuiBox.Visible = false end
                local boxPos = v2_new(boxX, boxY)
                local boxSize = v2_new(boxWidth, boxHeight)
                esp.BoxOutline.Size = boxSize
                esp.BoxOutline.Position = boxPos
                esp.BoxOutline.Transparency = boxAlpha
                if not esp.BoxOutline.Visible then esp.BoxOutline.Visible = true end
                esp.Box.Size = boxSize
                esp.Box.Position = boxPos
                esp.Box.Color = col
                esp.Box.Transparency = boxAlpha
                if not esp.Box.Visible then esp.Box.Visible = true end
            end
        end
        local anyPlayer2D = (aKillerSkel > 0.01) or (inLobby and (Config.ESP_LobbyEnabled ~= false)) or (not inLobby and (aSurvBoxes > 0.01 or aSurvSkel > 0.01)) or (useDrawText and not inLobby and (effKTextAny > 0.01 or effSTextAny > 0.01))
        if is3DTick or anyPlayer2D then
        for _, player in ipairs(allPlayers) do
            if player ~= LocalPlayer then
                local esp = ESP_Objects[player] or CreatePlayerESP(player)
                local char = player.Character
                if not is3DTick and esp.LastRenderedChar == char and not esp.IsHidden then
                    local rig = char and GetCharRigCache(char)
                    local root = rig and rig.Root
                    local hum = rig and rig.Humanoid
                    if not char or not root or not rig or (hum and hum.Health <= 0) then
                        hidePlayerESP(esp)
                    else
                        local rootPos = root.Position
                        local dist = (myPos - rootPos).Magnitude
                        local isK = esp.LastIsKiller == true
                        local want2D = (isK and not inLobby and ((aKillerSkel > 0.01) or (useDrawText and effKTextAny > 0.01)))
                            or (inLobby and (Config.ESP_LobbyEnabled ~= false) or (not isK and not inLobby and (aSurvBoxes > 0.01 or aSurvSkel > 0.01 or (useDrawText and effSTextAny > 0.01))))
                        if not want2D then
                            HidePlayer2DESP(esp)
                        else
                            local rootScreen, onScreen = wtvp(Camera, rootPos)
                            local inFov = isRootInView(rootScreen, onScreen)
                            if not inFov then
                                HidePlayer2DESP(esp)
                            else
                                esp.Is2DAllHidden = false
                                if useDrawText and not inLobby then
                                    local headPart = rig.Head
                                    local topWorld = headPart and (headPart.Position + Vector3.new(0, 0.55, 0)) or (rootPos + Vector3.new(0, 1.75, 0))
                                    local btmWorld = rootPos + Vector3.new(0, -3.05, 0)
                                    if isK then
                                        DrawWorldText(esp.TopText, topWorld, esp.CachedTopText, esp.CachedTopCol, aKillerNames, -2, "top")
                                        DrawWorldText(esp.BottomText, btmWorld, esp.CachedBtmText, esp.CachedBtmCol, math.max(aKillerKName, aKillerStatus), 2, "bottom")
                                        DrawWorldText(esp.PerkText, btmWorld, esp.CachedPerkText, c3_rgb(255, 200, 50), aKillerPerks, esp.CachedBtmText and 15 or 2, "bottom")
                                        if esp.StretchIconWrap and esp.StretchIconWrap.Visible then esp.StretchIconWrap.Visible = false end
                                    else
                                        local isCarriedFast = (getAttr(char, "IsCarried") == true) or (getAttr(char, "Carried") == true)
                                        if not isCarriedFast then
                                            DrawWorldText(esp.TopText, topWorld, esp.CachedTopText, esp.CachedTopCol, aSurvNames, -2, "top")
                                            DrawWorldText(esp.BottomText, btmWorld, esp.CachedBtmText, esp.CachedBtmCol, math.max(aSurvStatus, aSurvSkills, aSurvPerks), 2, "bottom")
                                            if esp.PerkText.Visible then esp.PerkText.Visible = false end
                                            drawStretchSurvIcon(esp, btmWorld, esp.CachedBtmText ~= nil, aSurvItemIcon)
                                        else
                                            if esp.TopText.Visible then esp.TopText.Visible = false end
                                            if esp.BottomText.Visible then esp.BottomText.Visible = false end
                                            if esp.PerkText.Visible then esp.PerkText.Visible = false end
                                            if esp.StretchIconWrap and esp.StretchIconWrap.Visible then esp.StretchIconWrap.Visible = false end
                                        end
                                    end
                                end
                                if isK and not inLobby then
                                    if aKillerSkel > 0.01 and dist <= skelMaxDist then
                                        UpdateSkeleton(char, esp.Skeleton, Config.Color_KillerSkeleton or Color3.fromRGB(240, 60, 160), Config.KillerSkeletonThickness or 1.3, aKillerSkel, rig, dist)
                                        esp.SkeletonVisible = true
                                    else
                                        HideSkeleton(esp)
                                    end
                                else
                                    if aSurvSkel > 0.01 and dist <= skelMaxDist then
                                        UpdateSkeleton(char, esp.Skeleton, Config.Color_SurvivorSkeleton or Color3.fromRGB(80, 255, 160), Config.SurvivorSkeletonThickness or 1.3, aSurvSkel, rig, dist)
                                        esp.SkeletonVisible = true
                                    else
                                        HideSkeleton(esp)
                                    end
                                    local boxAlpha = inLobby and (Config.ESP_LobbyBoxes ~= false and 1 or 0) or aSurvBoxes
                                    if boxAlpha > 0.01 then
                                        local head = rig.Head
                                        local headPos = head and head.Position or (rootPos + Vector3.new(0, 2.5, 0))
                                        local topWorld = headPos + Vector3.new(0, (rig.HeadSize and rig.HeadSize.Y * 0.5 or 0.6) + 0.35, 0)
                                        local hipHeight = (hum and hum.HipHeight > 0) and hum.HipHeight or 2.0
                                        local btmWorld = Vector3.new(rootPos.X, rootPos.Y - ((rig.TorsoSize and rig.TorsoSize.Y or 2.0) * 0.5 + hipHeight + 0.1), rootPos.Z)
                                        local topScreen = wtvp(Camera, topWorld)
                                        local btmScreen = wtvp(Camera, btmWorld)
                                        if topScreen.Z > 0 and btmScreen.Z > 0 then
                                            local col = inLobby and c3_rgb(0, 210, 255) or (Config.Color_SurvivorBox or c3_rgb(80, 255, 120))
                                            local rawHeight = m_abs(btmScreen.Y - topScreen.Y)
                                            local boxHeight = m_floor(m_max(12, rawHeight))
                                            local boxWidth = m_floor(m_max(6, boxHeight * 0.55))
                                            local boxX = m_floor(rootScreen.X - boxWidth * 0.5)
                                            local boxY = m_floor(m_min(topScreen.Y, btmScreen.Y))
                                            drawPlayerBox(esp, boxX, boxY, boxWidth, boxHeight, col, boxAlpha)
                                        else
                                            hidePlayerBox(esp)
                                        end
                                    else
                                        hidePlayerBox(esp)
                                    end
                                end
                            end
                        end
                    end
                else
                local rig = char and GetCharRigCache(char)
                local root = rig and rig.Root
                local data = CachedPlayerData[player]
                local hum = rig and rig.Humanoid
                local isDead = (not char or not root) or (hum and hum.Health <= 0) or IsPlayerDead(player)
                local isLobbyPlr = (not inLobby) and (IsPlayerInLobby(player) or (root and (myPos - root.Position).Magnitude > 850)) or false
                local shouldHide = isDead or isLobbyPlr or (inLobby and not Config.ESP_LobbyEnabled)
                if shouldHide or not char or not root or not rig then
                    esp.LastRenderedChar = nil
                    hidePlayerESP(esp)
                else
                    esp.IsHidden = false
                    esp.LastRenderedChar = char
                    local rootPos = root.Position
                    local dist = (myPos - rootPos).Magnitude
                    local isK = not inLobby and (not amIKiller) and (
                        (CurrentKillerPlayer == player)
                        or (data and data.IsKiller)
                        or IsKiller(player)
                        or (player.Team and player.Team.Name == "Killer")
                        or (char and (char:GetAttribute("MorphedKiller") ~= nil or char:GetAttribute("Butcher") == true or char:GetAttribute("Killer") == true or char:GetAttribute("isKiller") == true or char:FindFirstChild("Lookscriptkiller") ~= nil))
                    )
                    esp.LastIsKiller = isK
                    if isK and CurrentKillerPlayer ~= player then
                        CurrentKillerPlayer = player
                    end
                    local anySurvText = false
                    if isK and not inLobby then
                        esp.CachedItemIcon = nil
                        esp.CachedItemOnCD = false
                        if esp.BottomBillboardIconWrap and esp.BottomBillboardIconWrap.Visible then
                            esp.BottomBillboardIconWrap.Visible = false
                        end
                        local effKChams = aKillerChams
                        local kFillPct = math.clamp(tonumber(Config.KillerChamsFill) or 0, 0, 100) / 100
                        if isTextTick or esp.GameAuraActive == nil then
                            esp.GameAuraActive = (effKChams > 0.01) and HasActiveGameHighlight(char) or false
                        end
                        if effKChams > 0.01 and not esp.GameAuraActive then
                            local hl = esp.Chams
                            if not hl or not hl.Parent or isTextTick or esp.LastChamsAlpha ~= effKChams or esp.LastChamsFill ~= kFillPct or not hl.Enabled then
                                local aCol = Config.Color_KillerChams or Color3.fromRGB(255, 60, 60)
                                local targetFillTrans = 1 - (effKChams * kFillPct)
                                if not hl or not hl.Parent then
                                    if canSpawnEsp() then
                                        hl = Instance.new("Highlight")
                                        hl.Name = "Nexara_PlayerChams"
                                        hl.FillColor = aCol
                                        hl.OutlineColor = aCol
                                        hl.FillTransparency = targetFillTrans
                                        hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                                        hl.Adornee = char
                                        pcall(function() hl.Parent = GetChamsContainer() end)
                                        esp.Chams = hl
                                    end
                                else
                                    if hl.Adornee ~= char then hl.Adornee = char end
                                    if hl.FillColor ~= aCol or hl.OutlineColor ~= aCol then
                                        hl.FillColor = aCol
                                        hl.OutlineColor = aCol
                                    end
                                    if hl.DepthMode ~= Enum.HighlightDepthMode.AlwaysOnTop then hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop end
                                end
                                if hl then
                                    if math.abs(hl.FillTransparency - targetFillTrans) > 0.005 then
                                        hl.FillTransparency = targetFillTrans
                                    end
                                    if esp.LastChamsAlpha ~= effKChams or esp.LastChamsFill ~= kFillPct or isTextTick then
                                        esp.LastChamsAlpha = effKChams
                                        esp.LastChamsFill = kFillPct
                                        hl.OutlineTransparency = 1 - effKChams
                                    end
                                    if not hl.Enabled then hl.Enabled = true end
                                    esp.LastChamsEnabled = true
                                end
                            end
                        elseif esp.Chams and esp.LastChamsEnabled ~= false then
                            esp.LastChamsEnabled = false
                            esp.LastChamsAlpha = nil
                            esp.LastChamsFill = nil
                            esp.Chams.Enabled = false
                            esp.Chams.Adornee = nil
                        end
                        local effKText = math.max(aKillerNames, aKillerKName, aKillerStatus, aKillerPerks)
                        if effKText > 0.01 then
                            local headPart = rig.Head or root
                            local targetOffset = (headPart == rig.Head) and Vector3.new(0, 0.55, 0) or Vector3.new(0, 1.75, 0)
                            local btmPart = root or rig.Head
                            local btmOffset = Vector3.new(0, -3.05, 0)
                            if isTextTick or esp.LastKillerTextAlpha ~= effKText or esp.CachedTopText == nil then
                                esp.LastKillerTextAlpha = effKText
                                local floorDist = m_floor(dist)
                                local kType = (char and (getAttr(char, "MorphedKiller") or getAttr(char, "SelectedKiller")))
                                    or getAttr(player, "SelectedKiller")
                                    or (data and data.KillerType)
                                    or "Killer"
                                local pName = data and data.DisplayName or player.DisplayName or player.Name
                                local showName = (Config.ESP_KillerNames == true)
                                local showDist = (Config.ESP_KillerDistance == true)
                                local col = (showDist and not showName and Config.Color_KillerDistance) or Config.Color_KillerNames or Color3.fromRGB(255, 60, 60)
                                if aKillerNames > 0.01 then
                                    local topTitle = (showName and showDist) and (pName .. " [" .. floorDist .. "m]") or (showName and pName or (floorDist .. "m"))
                                    esp.CachedTopText = topTitle
                                    esp.CachedTopCol = col
                                else
                                    esp.CachedTopText = nil
                                end
                                local btmTitleParts = {}
                                if aKillerKName > 0.01 then table.insert(btmTitleParts, kType) end
                                if Config.ESP_KillerStatus == true then
                                    if getAttr(char, "IsCarrying") == true or getAttr(char, "Carrying") == true then
                                        table.insert(btmTitleParts, "[CARRYING]")
                                    end
                                    if getAttr(char, "IsStunned") == true then
                                        table.insert(btmTitleParts, "[STUNNED]")
                                    end
                                end
                                if #btmTitleParts > 0 then
                                    esp.CachedBtmText = table.concat(btmTitleParts, " ")
                                    esp.CachedBtmCol = (aKillerKName > 0.01 and (Config.Color_NameKiller or Config.Color_KillerNames)) or (Config.ESP_KillerStatus and Config.Color_KillerStatus) or col
                                else
                                    esp.CachedBtmText = nil
                                end
                                if aKillerPerks > 0.01 and data and data.PerksFormatted and #data.PerksFormatted > 0 then
                                    esp.CachedPerkText = "Perks: " .. data.PerksFormatted
                                else
                                    esp.CachedPerkText = nil
                                end
                            end
                            if useDrawText then
                                esp.Is2DAllHidden = false
                                if esp.Billboard and esp.Billboard.Enabled then esp.Billboard.Enabled = false end
                                if esp.BottomBillboard and esp.BottomBillboard.Enabled then esp.BottomBillboard.Enabled = false end
                                if esp.StretchIconWrap and esp.StretchIconWrap.Visible then esp.StretchIconWrap.Visible = false end
                                DrawWorldText(esp.TopText, headPart.Position + targetOffset, esp.CachedTopText, esp.CachedTopCol, aKillerNames, -2, "top")
                                DrawWorldText(esp.BottomText, btmPart.Position + btmOffset, esp.CachedBtmText, esp.CachedBtmCol, math.max(aKillerKName, aKillerStatus), 2, "bottom")
                                DrawWorldText(esp.PerkText, btmPart.Position + btmOffset, esp.CachedPerkText, c3_rgb(255, 200, 50), aKillerPerks, esp.CachedBtmText and 15 or 2, "bottom")
                            else
                                if esp.TopText.Visible then esp.TopText.Visible = false end
                                if esp.BottomText.Visible then esp.BottomText.Visible = false end
                                if esp.PerkText.Visible then esp.PerkText.Visible = false end
                                if esp.StretchIconWrap and esp.StretchIconWrap.Visible then esp.StretchIconWrap.Visible = false end
                                local bb = esp.Billboard
                                if not bb or not bb.Parent then
                                    bb = Instance.new("BillboardGui")
                                    bb.Name = "Nexara_KillerBB"
                                    bb.Size = UDim2.new(0, 220, 0, 16)
                                    bb.SizeOffset = Vector2.new(0, 0.5)
                                    bb.AlwaysOnTop = true
                                    bb.StudsOffset = Vector3.zero
                                    bb.StudsOffsetWorldSpace = targetOffset
                                    bb.Adornee = headPart
                                    bb.ResetOnSpawn = false
                                    local lbl = Instance.new("TextLabel")
                                    lbl.Name = "Title"
                                    lbl.Size = UDim2.new(1, 0, 1, 0)
                                    lbl.BackgroundTransparency = 1
                                    lbl.Font = Enum.Font.GothamBold
                                    lbl.TextSize = 11
                                    lbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
                                    lbl.TextStrokeTransparency = 0
                                    lbl.Parent = bb
                                    pcall(function() bb.Parent = GetBillboardContainer() end)
                                    esp.Billboard = bb
                                    esp.BillboardLabel = lbl
                                    esp.BillboardSubLabel = nil
                                elseif bb.Adornee ~= headPart then
                                    bb.Adornee = headPart
                                    bb.StudsOffset = Vector3.zero
                                    bb.StudsOffsetWorldSpace = targetOffset
                                    bb.SizeOffset = Vector2.new(0, 0.5)
                                end
                                if not bb.Enabled then bb.Enabled = true end
                                local btmBB = esp.BottomBillboard
                                local hasBtm = (esp.CachedBtmText ~= nil and esp.CachedBtmText ~= "")
                                local hasPerk = (esp.CachedPerkText ~= nil and esp.CachedPerkText ~= "")
                                local wantBtmH = (hasBtm and hasPerk) and 28 or 16
                                if not btmBB or not btmBB.Parent then
                                    btmBB = Instance.new("BillboardGui")
                                    btmBB.Name = "Nexara_KillerBtmBB"
                                    btmBB.Size = UDim2.new(0, 240, 0, wantBtmH)
                                    btmBB.SizeOffset = Vector2.new(0, -0.5)
                                    btmBB.AlwaysOnTop = true
                                    btmBB.StudsOffset = Vector3.zero
                                    btmBB.StudsOffsetWorldSpace = btmOffset
                                    btmBB.Adornee = btmPart
                                    btmBB.ResetOnSpawn = false
                                    local bLbl = Instance.new("TextLabel")
                                    bLbl.Name = "Title"
                                    bLbl.Size = UDim2.new(1, 0, 0, 14)
                                    bLbl.Position = UDim2.new(0, 0, 0, 1)
                                    bLbl.BackgroundTransparency = 1
                                    bLbl.Font = Enum.Font.GothamBold
                                    bLbl.TextSize = 11
                                    bLbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
                                    bLbl.TextStrokeTransparency = 0
                                    bLbl.Parent = btmBB
                                    local bSubLbl = Instance.new("TextLabel")
                                    bSubLbl.Name = "Sub"
                                    bSubLbl.Size = UDim2.new(1, 0, 0, 12)
                                    bSubLbl.Position = UDim2.new(0, 0, 0, 14)
                                    bSubLbl.BackgroundTransparency = 1
                                    bSubLbl.Font = Enum.Font.GothamBold
                                    bSubLbl.TextSize = 10
                                    bSubLbl.TextColor3 = Color3.fromRGB(255, 200, 50)
                                    bSubLbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
                                    bSubLbl.TextStrokeTransparency = 0
                                    bSubLbl.Visible = false
                                    bSubLbl.Parent = btmBB
                                    pcall(function() btmBB.Parent = GetBillboardContainer() end)
                                    esp.BottomBillboard = btmBB
                                    esp.BottomBillboardLabel = bLbl
                                    esp.BottomBillboardSubLabel = bSubLbl
                                elseif btmBB.Adornee ~= btmPart then
                                    btmBB.Adornee = btmPart
                                    btmBB.StudsOffset = Vector3.zero
                                    btmBB.StudsOffsetWorldSpace = btmOffset
                                    btmBB.SizeOffset = Vector2.new(0, -0.5)
                                end
                                if btmBB.Size ~= UDim2.new(0, 240, 0, wantBtmH) then
                                    btmBB.Size = UDim2.new(0, 240, 0, wantBtmH)
                                end
                                if esp.BottomBillboardSubLabel then
                                    local subPos = hasBtm and UDim2.new(0, 0, 0, 14) or UDim2.new(0, 0, 0, 1)
                                    if esp.BottomBillboardSubLabel.Position ~= subPos then esp.BottomBillboardSubLabel.Position = subPos end
                                end
                                if esp.BottomBillboardIconWrap and esp.BottomBillboardIconWrap.Visible then
                                    esp.BottomBillboardIconWrap.Visible = false
                                end
                                if not btmBB.Enabled then btmBB.Enabled = true end
                                if esp.CachedTopText and esp.BillboardLabel then
                                    if esp.BillboardLabel.Text ~= esp.CachedTopText then esp.BillboardLabel.Text = esp.CachedTopText end
                                    if esp.BillboardLabel.TextColor3 ~= esp.CachedTopCol then esp.BillboardLabel.TextColor3 = esp.CachedTopCol end
                                    esp.BillboardLabel.TextTransparency = 1 - aKillerNames
                                    esp.BillboardLabel.TextStrokeTransparency = 1 - aKillerNames
                                    if not esp.BillboardLabel.Visible then esp.BillboardLabel.Visible = true end
                                elseif esp.BillboardLabel and esp.BillboardLabel.Visible then
                                    esp.BillboardLabel.Visible = false
                                end
                                if esp.CachedBtmText and esp.BottomBillboardLabel then
                                    local btmAlpha = math.max(aKillerKName, aKillerStatus)
                                    if esp.BottomBillboardLabel.Text ~= esp.CachedBtmText then esp.BottomBillboardLabel.Text = esp.CachedBtmText end
                                    if esp.BottomBillboardLabel.TextColor3 ~= esp.CachedBtmCol then esp.BottomBillboardLabel.TextColor3 = esp.CachedBtmCol end
                                    esp.BottomBillboardLabel.TextTransparency = 1 - btmAlpha
                                    esp.BottomBillboardLabel.TextStrokeTransparency = 1 - btmAlpha
                                    if not esp.BottomBillboardLabel.Visible then esp.BottomBillboardLabel.Visible = true end
                                elseif esp.BottomBillboardLabel and esp.BottomBillboardLabel.Visible then
                                    esp.BottomBillboardLabel.Visible = false
                                end
                                if esp.CachedPerkText and esp.BottomBillboardSubLabel then
                                    if esp.BottomBillboardSubLabel.Text ~= esp.CachedPerkText then esp.BottomBillboardSubLabel.Text = esp.CachedPerkText end
                                    esp.BottomBillboardSubLabel.TextTransparency = 1 - aKillerPerks
                                    esp.BottomBillboardSubLabel.TextStrokeTransparency = 1 - aKillerPerks
                                    if not esp.BottomBillboardSubLabel.Visible then esp.BottomBillboardSubLabel.Visible = true end
                                elseif esp.BottomBillboardSubLabel and esp.BottomBillboardSubLabel.Visible then
                                    esp.BottomBillboardSubLabel.Visible = false
                                end
                            end
                        else
                            esp.CachedTopText = nil
                            esp.CachedBtmText = nil
                            esp.CachedPerkText = nil
                            if esp.Billboard and esp.Billboard.Enabled then esp.Billboard.Enabled = false end
                            if esp.BottomBillboard and esp.BottomBillboard.Enabled then esp.BottomBillboard.Enabled = false end
                            if esp.TopText.Visible then esp.TopText.Visible = false end
                            if esp.BottomText.Visible then esp.BottomText.Visible = false end
                            if esp.StretchIconWrap and esp.StretchIconWrap.Visible then esp.StretchIconWrap.Visible = false end
                            if esp.PerkText.Visible then esp.PerkText.Visible = false end
                        end
                    else
                        local sChamsAlpha = (inLobby and (Config.ESP_LobbyEnabled ~= false and aSurvChams or 0) or ((not isLobbyPlr and not isDead) and aSurvChams or 0))
                        local effSChams = sChamsAlpha
                        local sFillPct = math.clamp(tonumber(Config.SurvivorChamsFill) or 0, 0, 100) / 100
                        if isTextTick or esp.GameAuraActive == nil then
                            esp.GameAuraActive = (not inLobby) and (effSChams > 0.01) and HasActiveGameHighlight(char) or false
                        end
                        if effSChams > 0.01 and not esp.GameAuraActive then
                            local hl = esp.Chams
                            if not hl or not hl.Parent or isTextTick or esp.LastChamsAlpha ~= effSChams or esp.LastChamsFill ~= sFillPct or not hl.Enabled then
                                local aCol
                                if Config.ESP_SurvivorChamsLockColor == true then
                                    aCol = Config.Color_SurvivorChams or Color3.fromRGB(255, 255, 255)
                                else
                                    local isSurvivorDownOrHooked = not inLobby and (
                                        (hum and hum.Health <= 50)
                                        or getAttr(char, "Knocked") == true
                                        or getAttr(char, "Down") == true
                                        or getAttr(char, "IsDown") == true
                                        or getAttr(char, "IsHooked") == true
                                        or getAttr(char, "IsCarried") == true
                                        or getAttr(char, "Carried") == true
                                        or CachedCollectionService:HasTag(char, "Knocked")
                                    )
                                    local isSurvivorInjured = not inLobby and (
                                        (hum and hum.Health < 99)
                                        or getAttr(char, "Injured") == true
                                    )
                                    aCol = inLobby and Color3.fromRGB(0, 210, 255)
                                              or (isSurvivorDownOrHooked and Color3.fromRGB(255, 55, 55))
                                              or (isSurvivorInjured and Color3.fromRGB(255, 215, 0))
                                              or (Config.Color_SurvivorChams or Color3.fromRGB(255, 255, 255))
                                end
                                local targetFillTrans = 1 - (effSChams * sFillPct)
                                if not hl or not hl.Parent then
                                    if canSpawnEsp() then
                                        hl = Instance.new("Highlight")
                                        hl.Name = "Nexara_PlayerChams"
                                        hl.FillColor = aCol
                                        hl.OutlineColor = aCol
                                        hl.FillTransparency = targetFillTrans
                                        hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                                        hl.Adornee = char
                                        pcall(function() hl.Parent = GetChamsContainer() end)
                                        esp.Chams = hl
                                    end
                                else
                                    if hl.Adornee ~= char then hl.Adornee = char end
                                    if hl.FillColor ~= aCol or hl.OutlineColor ~= aCol then
                                        hl.FillColor = aCol
                                        hl.OutlineColor = aCol
                                    end
                                    if hl.DepthMode ~= Enum.HighlightDepthMode.AlwaysOnTop then hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop end
                                end
                                if hl then
                                    if math.abs(hl.FillTransparency - targetFillTrans) > 0.005 then
                                        hl.FillTransparency = targetFillTrans
                                    end
                                    if esp.LastChamsAlpha ~= effSChams or esp.LastChamsFill ~= sFillPct or isTextTick then
                                        esp.LastChamsAlpha = effSChams
                                        esp.LastChamsFill = sFillPct
                                        hl.OutlineTransparency = 1 - effSChams
                                    end
                                    if not hl.Enabled then hl.Enabled = true end
                                    esp.LastChamsEnabled = true
                                end
                            end
                        elseif esp.Chams and esp.LastChamsEnabled ~= false then
                            esp.LastChamsEnabled = false
                            esp.LastChamsAlpha = nil
                            esp.LastChamsFill = nil
                            esp.Chams.Enabled = false
                            esp.Chams.Adornee = nil
                        end
                        local isCarriedNow = (getAttr(char, "IsCarried") == true) or (getAttr(char, "Carried") == true)
                        local effSText = math.max(aSurvNames, aSurvStatus, aSurvSkills, aSurvItemIcon, aSurvPerks)
                        anySurvText = not inLobby and not isLobbyPlr and not isDead and not isCarriedNow and (effSText > 0.01)
                        if anySurvText then
                            local headPart = rig.Head or root
                            local targetOffset = (headPart == rig.Head) and Vector3.new(0, 0.55, 0) or Vector3.new(0, 1.75, 0)
                            local btmPart = root or rig.Head
                            local btmOffset = Vector3.new(0, -3.05, 0)
                            if isTextTick or esp.LastSurvTextAlpha ~= effSText or esp.CachedTopText == nil then
                                esp.LastSurvTextAlpha = effSText
                                if aSurvNames > 0.01 then
                                    local floorDist = m_floor(dist)
                                    local pName = data and data.DisplayName or player.DisplayName
                                    local showName = (Config.ESP_SurvivorNames == true)
                                    local showDist = (Config.ESP_SurvivorDistance == true)
                                    esp.CachedTopText = (showName and showDist) and (pName .. " [" .. floorDist .. "m]") or (showName and pName or (floorDist .. "m"))
                                    esp.CachedTopCol = (showDist and not showName and Config.Color_SurvivorDistance) or Config.Color_SurvivorNames or Color3.fromRGB(80, 255, 120)
                                else
                                    esp.CachedTopText = nil
                                end
                                local subTags = {}
                                local subColor = Color3.fromRGB(255, 200, 50)
                                if aSurvStatus > 0.01 then
                                    local isHooked = (getAttr(char, "IsHooked") == true)
                                    local isDown = not isHooked and (
                                        (hum and hum.Health <= 50)
                                        or (getAttr(char, "Knocked") == true)
                                        or (getAttr(char, "Down") == true)
                                        or (getAttr(char, "IsDown") == true)
                                        or (getAttr(char, "IsCarried") == true)
                                        or (getAttr(char, "Carried") == true)
                                        or CachedCollectionService:HasTag(char, "Knocked")
                                    )
                                    if isHooked then
                                        table.insert(subTags, "[HOOKED]")
                                        subColor = Color3.fromRGB(255, 60, 60)
                                    elseif isDown then
                                        table.insert(subTags, "[DOWN]")
                                        subColor = Color3.fromRGB(255, 60, 60)
                                    elseif (hum and hum.Health < 99) or getAttr(char, "Injured") == true then
                                        table.insert(subTags, "[Injured]")
                                        subColor = Color3.fromRGB(255, 215, 0)
                                    end
                                end
                                if aSurvSkills > 0.01 and data and data.ItemName then
                                    local liveCD = GetItemCooldown(player, data.ItemName)
                                    if liveCD > 0 then
                                        table.insert(subTags, data.ItemName .. " (CD " .. liveCD .. "s)")
                                    else
                                        table.insert(subTags, data.ItemName .. " (Ready)")
                                    end
                                end
                                if aSurvItemIcon > 0.01 and data and data.ItemName then
                                    esp.CachedItemIcon = GetItemIcon(data.ItemName)
                                    esp.CachedItemOnCD = (GetItemCooldown(player, data.ItemName) > 0)
                                else
                                    esp.CachedItemIcon = nil
                                    esp.CachedItemOnCD = false
                                end
                                if aSurvPerks > 0.01 and data and data.PerksFormatted and #data.PerksFormatted > 0 then
                                    table.insert(subTags, data.PerksFormatted)
                                end
                                if #subTags > 0 then
                                    esp.CachedBtmText = table.concat(subTags, " | ")
                                    esp.CachedBtmCol = subColor
                                else
                                    esp.CachedBtmText = nil
                                end
                            end
                            local function syncSurvBtmIcon(btmBB, hasBtmText)
                                local wantIcon = (aSurvItemIcon > 0.01) and (esp.CachedItemIcon ~= nil)
                                local wrap = esp.BottomBillboardIconWrap
                                local img = esp.BottomBillboardIconImg
                                local stroke = esp.BottomBillboardIconStroke
                                if wantIcon and wrap and img then
                                    local yOff = hasBtmText and 18 or 2
                                    local wantPos = UDim2.new(0.5, -14, 0, yOff)
                                    if wrap.Position ~= wantPos then wrap.Position = wantPos end
                                    if img.Image ~= esp.CachedItemIcon then img.Image = esp.CachedItemIcon end
                                    img.ImageTransparency = 1 - aSurvItemIcon
                                    wrap.BackgroundTransparency = 1 - (0.78 * aSurvItemIcon)
                                    if stroke then
                                        local sCol = esp.CachedItemOnCD and Color3.fromRGB(255, 130, 60) or Color3.fromRGB(140, 215, 255)
                                        if stroke.Color ~= sCol then stroke.Color = sCol end
                                        stroke.Transparency = 1 - (0.85 * aSurvItemIcon)
                                    end
                                    if not wrap.Visible then wrap.Visible = true end
                                elseif wrap and wrap.Visible then
                                    wrap.Visible = false
                                end
                                if btmBB then
                                    local wantH = (hasBtmText and wantIcon) and 48 or (wantIcon and 32 or 16)
                                    local wantSz = UDim2.new(0, 240, 0, wantH)
                                    if btmBB.Size ~= wantSz then btmBB.Size = wantSz end
                                end
                                return wantIcon
                            end
                            local function ensureSurvBtmBB()
                                local btmBB = esp.BottomBillboard
                                if not btmBB or not btmBB.Parent or not esp.BottomBillboardIconWrap or not esp.BottomBillboardIconWrap.Parent then
                                    if btmBB and btmBB.Parent then pcall(_P.D, btmBB) end
                                    btmBB = Instance.new("BillboardGui")
                                    btmBB.Name = "Nexara_SurvBtmBB"
                                    btmBB.Size = UDim2.new(0, 240, 0, 16)
                                    btmBB.SizeOffset = Vector2.new(0, -0.5)
                                    btmBB.AlwaysOnTop = true
                                    btmBB.StudsOffset = Vector3.zero
                                    btmBB.StudsOffsetWorldSpace = btmOffset
                                    btmBB.Adornee = btmPart
                                    btmBB.ResetOnSpawn = false
                                    local bLbl = Instance.new("TextLabel")
                                    bLbl.Name = "Title"
                                    bLbl.Size = UDim2.new(1, 0, 0, 14)
                                    bLbl.Position = UDim2.new(0, 0, 0, 1)
                                    bLbl.BackgroundTransparency = 1
                                    bLbl.Font = Enum.Font.GothamBold
                                    bLbl.TextSize = 11
                                    bLbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
                                    bLbl.TextStrokeTransparency = 0
                                    bLbl.Parent = btmBB
                                    local bSubLbl = Instance.new("TextLabel")
                                    bSubLbl.Name = "Sub"
                                    bSubLbl.Size = UDim2.new(1, 0, 0, 12)
                                    bSubLbl.Position = UDim2.new(0, 0, 0, 14)
                                    bSubLbl.BackgroundTransparency = 1
                                    bSubLbl.Font = Enum.Font.GothamBold
                                    bSubLbl.TextSize = 10
                                    bSubLbl.TextColor3 = Color3.fromRGB(255, 200, 50)
                                    bSubLbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
                                    bSubLbl.TextStrokeTransparency = 0
                                    bSubLbl.Visible = false
                                    bSubLbl.Parent = btmBB
                                    local iWrap = Instance.new("Frame")
                                    iWrap.Name = "ItemIconWrap"
                                    iWrap.Size = UDim2.fromOffset(28, 28)
                                    iWrap.Position = UDim2.new(0.5, -14, 0, 18)
                                    iWrap.BackgroundColor3 = Color3.fromRGB(16, 19, 28)
                                    iWrap.BackgroundTransparency = 0.22
                                    iWrap.BorderSizePixel = 0
                                    iWrap.Visible = false
                                    iWrap.Parent = btmBB
                                    local iCorner = Instance.new("UICorner")
                                    iCorner.CornerRadius = UDim.new(0, 6)
                                    iCorner.Parent = iWrap
                                    local iStroke = Instance.new("UIStroke")
                                    iStroke.Color = Color3.fromRGB(140, 215, 255)
                                    iStroke.Thickness = 1.3
                                    iStroke.Transparency = 0.15
                                    iStroke.Parent = iWrap
                                    local iImg = Instance.new("ImageLabel")
                                    iImg.Name = "Icon"
                                    iImg.Size = UDim2.fromOffset(22, 22)
                                    iImg.Position = UDim2.new(0.5, -11, 0.5, -11)
                                    iImg.BackgroundTransparency = 1
                                    iImg.ScaleType = Enum.ScaleType.Fit
                                    iImg.Parent = iWrap
                                    pcall(function() btmBB.Parent = GetBillboardContainer() end)
                                    esp.BottomBillboard = btmBB
                                    esp.BottomBillboardLabel = bLbl
                                    esp.BottomBillboardSubLabel = bSubLbl
                                    esp.BottomBillboardIconWrap = iWrap
                                    esp.BottomBillboardIconImg = iImg
                                    esp.BottomBillboardIconStroke = iStroke
                                elseif btmBB.Adornee ~= btmPart then
                                    btmBB.Adornee = btmPart
                                    btmBB.StudsOffset = Vector3.zero
                                    btmBB.StudsOffsetWorldSpace = btmOffset
                                    btmBB.SizeOffset = Vector2.new(0, -0.5)
                                end
                                return btmBB
                            end
                            if useDrawText then
                                esp.Is2DAllHidden = false
                                if esp.Billboard and esp.Billboard.Enabled then esp.Billboard.Enabled = false end
                                if esp.BottomBillboard and esp.BottomBillboard.Enabled then esp.BottomBillboard.Enabled = false end
                                DrawWorldText(esp.TopText, headPart.Position + targetOffset, esp.CachedTopText, esp.CachedTopCol, aSurvNames, -2, "top")
                                DrawWorldText(esp.BottomText, btmPart.Position + btmOffset, esp.CachedBtmText, esp.CachedBtmCol, math.max(aSurvStatus, aSurvSkills, aSurvPerks), 2, "bottom")
                                if esp.PerkText.Visible then esp.PerkText.Visible = false end
                                drawStretchSurvIcon(esp, btmPart.Position + btmOffset, esp.CachedBtmText ~= nil, aSurvItemIcon)
                            else
                                if esp.TopText.Visible then esp.TopText.Visible = false end
                                if esp.BottomText.Visible then esp.BottomText.Visible = false end
                                if esp.PerkText.Visible then esp.PerkText.Visible = false end
                                if esp.StretchIconWrap and esp.StretchIconWrap.Visible then esp.StretchIconWrap.Visible = false end
                                local bb = esp.Billboard
                                if not bb or not bb.Parent then
                                    bb = Instance.new("BillboardGui")
                                    bb.Name = "Nexara_SurvBB"
                                    bb.Size = UDim2.new(0, 220, 0, 16)
                                    bb.SizeOffset = Vector2.new(0, 0.5)
                                    bb.AlwaysOnTop = true
                                    bb.StudsOffset = Vector3.zero
                                    bb.StudsOffsetWorldSpace = targetOffset
                                    bb.Adornee = headPart
                                    bb.ResetOnSpawn = false
                                    local lbl = Instance.new("TextLabel")
                                    lbl.Name = "Title"
                                    lbl.Size = UDim2.new(1, 0, 1, 0)
                                    lbl.BackgroundTransparency = 1
                                    lbl.Font = Enum.Font.GothamBold
                                    lbl.TextSize = 11
                                    lbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
                                    lbl.TextStrokeTransparency = 0
                                    lbl.Parent = bb
                                    pcall(function() bb.Parent = GetBillboardContainer() end)
                                    esp.Billboard = bb
                                    esp.BillboardLabel = lbl
                                    esp.BillboardSubLabel = nil
                                elseif bb.Adornee ~= headPart then
                                    bb.Adornee = headPart
                                    bb.StudsOffset = Vector3.zero
                                    bb.StudsOffsetWorldSpace = targetOffset
                                    bb.SizeOffset = Vector2.new(0, 0.5)
                                end
                                if not bb.Enabled then bb.Enabled = true end
                                local wantBtmAny = (esp.CachedBtmText ~= nil) or (aSurvItemIcon > 0.01 and esp.CachedItemIcon ~= nil)
                                if wantBtmAny then
                                    local btmBB = ensureSurvBtmBB()
                                    if not btmBB.Enabled then btmBB.Enabled = true end
                                    if esp.CachedBtmText and esp.BottomBillboardLabel then
                                        if esp.BottomBillboardLabel.Text ~= esp.CachedBtmText then esp.BottomBillboardLabel.Text = esp.CachedBtmText end
                                        if esp.BottomBillboardLabel.TextColor3 ~= esp.CachedBtmCol then esp.BottomBillboardLabel.TextColor3 = esp.CachedBtmCol end
                                        local effSubAlpha = math.max(aSurvStatus, aSurvSkills, aSurvPerks)
                                        esp.BottomBillboardLabel.TextTransparency = 1 - effSubAlpha
                                        esp.BottomBillboardLabel.TextStrokeTransparency = 1 - effSubAlpha
                                        if not esp.BottomBillboardLabel.Visible then esp.BottomBillboardLabel.Visible = true end
                                    elseif esp.BottomBillboardLabel and esp.BottomBillboardLabel.Visible then
                                        esp.BottomBillboardLabel.Visible = false
                                        esp.BottomBillboardLabel.Text = ""
                                    end
                                    syncSurvBtmIcon(btmBB, esp.CachedBtmText ~= nil)
                                    if esp.BottomBillboardSubLabel and esp.BottomBillboardSubLabel.Visible then
                                        esp.BottomBillboardSubLabel.Visible = false
                                    end
                                elseif esp.BottomBillboard and esp.BottomBillboard.Enabled then
                                    esp.BottomBillboard.Enabled = false
                                end
                                if esp.CachedTopText and esp.BillboardLabel then
                                    if esp.BillboardLabel.Text ~= esp.CachedTopText then esp.BillboardLabel.Text = esp.CachedTopText end
                                    if esp.BillboardLabel.TextColor3 ~= esp.CachedTopCol then esp.BillboardLabel.TextColor3 = esp.CachedTopCol end
                                    esp.BillboardLabel.TextTransparency = 1 - aSurvNames
                                    esp.BillboardLabel.TextStrokeTransparency = 1 - aSurvNames
                                    if not esp.BillboardLabel.Visible then esp.BillboardLabel.Visible = true end
                                elseif esp.BillboardLabel and esp.BillboardLabel.Visible then
                                    esp.BillboardLabel.Visible = false
                                    esp.BillboardLabel.Text = ""
                                end
                            end
                        else
                            esp.CachedTopText = nil
                            esp.CachedBtmText = nil
                            esp.CachedItemIcon = nil
                            esp.CachedItemOnCD = false
                            if esp.Billboard and esp.Billboard.Enabled then esp.Billboard.Enabled = false end
                            if esp.BottomBillboard and esp.BottomBillboard.Enabled then esp.BottomBillboard.Enabled = false end
                            if esp.TopText.Visible then esp.TopText.Visible = false end
                            if esp.BottomText.Visible then esp.BottomText.Visible = false end
                            if esp.StretchIconWrap and esp.StretchIconWrap.Visible then esp.StretchIconWrap.Visible = false end
                            if esp.PerkText.Visible then esp.PerkText.Visible = false end
                        end
                    end
                    local want2D = (isK and not inLobby and ((aKillerSkel > 0.01) or (useDrawText and effKTextAny > 0.01)))
                        or (inLobby and (Config.ESP_LobbyEnabled ~= false) or (not isK and not inLobby and ((aSurvBoxes > 0.01 or aSurvSkel > 0.01 or (useDrawText and anySurvText)) and not isLobbyPlr and not isDead)))
                    if not want2D then
                        HidePlayer2DESP(esp)
                    else
                        local rootScreen, onScreen = wtvp(Camera, rootPos)
                        local inFov = isRootInView(rootScreen, onScreen)
                        if not inFov then
                            HidePlayer2DESP(esp)
                        else
                            esp.IsHidden = false
                            esp.Is2DAllHidden = false
                            local _currentX = m_floor(rootScreen.X)
                            local _currentY = 0
                            local head = rig.Head
                            local headPos = head and head.Position or (rootPos + Vector3.new(0, 2.5, 0))
                            local topWorld = headPos + Vector3.new(0, (rig.HeadSize and rig.HeadSize.Y * 0.5 or 0.6) + 0.35, 0)
                            local hipHeight = (hum and hum.HipHeight > 0) and hum.HipHeight or 2.0
                            local btmWorld = Vector3.new(rootPos.X, rootPos.Y - ((rig.TorsoSize and rig.TorsoSize.Y or 2.0) * 0.5 + hipHeight + 0.1), rootPos.Z)
                            local topScreen = wtvp(Camera, topWorld)
                            local btmScreen = wtvp(Camera, btmWorld)
                        if isK and not inLobby then
                            if aKillerMaster > 0.01 or aKillerSkel > 0.01 or aKillerNames > 0.01 or aKillerPerks > 0.01 or (useDrawText and effKTextAny > 0.01) then
                                hidePlayerBox(esp)
                                local _topY = (topScreen.Z > 0 and topScreen.Y > 0) and math.floor(topScreen.Y - 14) or math.floor(rootScreen.Y - 28)
                                local _btmY = math.floor(btmScreen.Y + 2)
                                if aKillerSkel > 0.01 and dist <= skelMaxDist then
                                    UpdateSkeleton(char, esp.Skeleton, Config.Color_KillerSkeleton or Color3.fromRGB(240, 60, 160), Config.KillerSkeletonThickness or 1.3, aKillerSkel, rig, dist)
                                    esp.SkeletonVisible = true
                                else
                                    HideSkeleton(esp)
                                end
                                if not useDrawText then
                                    if esp.TopText.Visible then esp.TopText.Visible = false end
                                    if esp.BottomText.Visible then esp.BottomText.Visible = false end
                                    if esp.PerkText.Visible then esp.PerkText.Visible = false end
                                end
                                if esp.SkillText.Visible then esp.SkillText.Visible = false end
                            else
                                HidePlayer2DESP(esp)
                            end
                        else
                            local allowESP = inLobby and (Config.ESP_LobbyEnabled ~= false) or (not inLobby and (aSurvMaster > 0.01 or aSurvBoxes > 0.01 or aSurvSkel > 0.01 or aSurvNames > 0.01 or aSurvStatus > 0.01 or aSurvSkills > 0.01 or aSurvItemIcon > 0.01 or aSurvPerks > 0.01) and not isLobbyPlr and not isDead)
                            if allowESP then
                                if aSurvSkel > 0.01 and dist <= skelMaxDist then
                                    UpdateSkeleton(char, esp.Skeleton, Config.Color_SurvivorSkeleton or Color3.fromRGB(80, 255, 160), Config.SurvivorSkeletonThickness or 1.3, aSurvSkel, rig, dist)
                                    esp.SkeletonVisible = true
                                else
                                    HideSkeleton(esp)
                                end
                                if topScreen.Z > 0 and btmScreen.Z > 0 then
                                    local col = inLobby and c3_rgb(0, 210, 255) or (Config.Color_SurvivorBox or c3_rgb(80, 255, 120))
                                    local rawHeight = m_abs(btmScreen.Y - topScreen.Y)
                                    local boxHeight = m_floor(m_max(12, rawHeight))
                                    local boxWidth = m_floor(m_max(6, boxHeight * 0.55))
                                    local boxX = m_floor(rootScreen.X - boxWidth * 0.5)
                                    local boxY = m_floor(m_min(topScreen.Y, btmScreen.Y))
                                    local boxAlpha = inLobby and (Config.ESP_LobbyBoxes ~= false and 1 or 0) or aSurvBoxes
                                    if boxAlpha > 0.01 then
                                        drawPlayerBox(esp, boxX, boxY, boxWidth, boxHeight, col, boxAlpha)
                                    else
                                        hidePlayerBox(esp)
                                    end
                                    if not useDrawText then
                                        if esp.TopText.Visible then esp.TopText.Visible = false end
                                        if esp.BottomText.Visible then esp.BottomText.Visible = false end
                                        if esp.PerkText.Visible then esp.PerkText.Visible = false end
                                    end
                                    if esp.SkillText.Visible then esp.SkillText.Visible = false end
                                elseif not useDrawText then
                                    HidePlayer2DESP(esp)
                                else
                                    hidePlayerBox(esp)
                                end
                            else
                                HidePlayer2DESP(esp)
                            end
                        end
                    end
                    end
                end
                end
            end
        end
        end
    local activeKillerSkillStr = cachedTopKillerSkillStr
    local activeKillerSkillData = cachedTopKillerSkillData
    if aKillerSkills > 0.01 and not inCutscene and (not inLobby or Config.ESP_LobbyEnabled) then
        if nowClock - lastTopSkillUpdateTime > 0.05 then
            lastTopSkillUpdateTime = nowClock
            activeKillerSkillStr = nil
            activeKillerSkillData = nil
            if IsKiller(LocalPlayer) and not IsPlayerDead(LocalPlayer) then
                activeKillerSkillStr, activeKillerSkillData = GetPlayerSkillInfo(LocalPlayer)
            else
                local kp = CurrentKillerPlayer
                if not kp or IsPlayerDead(kp) or not IsKiller(kp) then
                    kp = nil
                    CurrentKillerPlayer = nil
                    for _, p in ipairs(allPlayers) do
                        if p ~= LocalPlayer and IsKiller(p) and not IsPlayerDead(p) then
                            kp = p
                            CurrentKillerPlayer = p
                            break
                        end
                    end
                end
                if kp and IsKiller(kp) and not IsPlayerDead(kp) then
                    activeKillerSkillStr, activeKillerSkillData = GetPlayerSkillInfo(kp)
                end
            end
            if activeKillerSkillStr and type(activeKillerSkillStr) == "string" and #activeKillerSkillStr > 0 then
                if activeKillerSkillStr:find("^Skill:") then
                    activeKillerSkillStr = activeKillerSkillStr:gsub("^Skill:%s*", "[SKILL] ")
                elseif not activeKillerSkillStr:find("^%[SKILL%]") then
                    activeKillerSkillStr = "[SKILL] " .. activeKillerSkillStr
                end
                activeKillerSkillStr = activeKillerSkillStr:gsub("%s*|%s*CHASING", ""):gsub("%[CHASING%]", "")
            end
            cachedTopKillerSkillStr = activeKillerSkillStr
            cachedTopKillerSkillData = activeKillerSkillData
        end
    else
        activeKillerSkillStr = nil
        activeKillerSkillData = nil
    end
    local vpSize = Camera.ViewportSize
    local vpWidth = vpSize.X
    local vpHeight = vpSize.Y
    local showTopSkill = (aKillerSkills > 0.01) and (not amIKiller) and activeKillerSkillStr and type(activeKillerSkillStr) == "string" and #activeKillerSkillStr > 0 and not inCutscene and (not inLobby or Config.ESP_LobbyEnabled)
    if showTopSkill then
        if TopKillerSkillHUD and activeKillerSkillData then
            if TopKillerSkillText.Visible then
                TopKillerSkillText.Visible = false
                TopKillerSkillText.Text = ""
            end
            local hud = TopKillerSkillHUD
            local customCol = Config.Color_KillerSkills
            local useCustomCol = customCol and customCol ~= c3_rgb(80, 220, 255)
            local fillCol = useCustomCol and customCol or c3_rgb(82, 84, 92)
            local strokeCol = useCustomCol and customCol or c3_rgb(52, 54, 62)

            local mobMul = (vpWidth > 0 and vpWidth < 500) and 0.85 or 1.0
            hud.Scale.Scale = m_clamp((Config.TopKillerSkillSize or 16) / 16, 0.75, 2.0) * mobMul

            if (not hud.IsDragging) and Config.TopKillerSkillPosX and Config.TopKillerSkillPosY then
                hud.UserDragged = true
                local skSz = hud.Container.AbsoluteSize
                local clampedX = m_clamp(Config.TopKillerSkillPosX, 4, m_max(4, vpWidth - m_max(180, skSz.X) - 4))
                local clampedY = m_clamp(Config.TopKillerSkillPosY, 4, m_max(4, vpHeight - m_max(60, skSz.Y) - 4))
                hud.Container.Position = UDim2.fromOffset(clampedX, clampedY)
            elseif not hud.IsDragging then
                hud.Container.Position = UDim2.new(1, -212, 0, 12)
            end

            if hud.KillerNameLbl.Text ~= activeKillerSkillData.KillerName then
                hud.KillerNameLbl.Text = activeKillerSkillData.KillerName
            end
            if hud.HeaderStateLbl.Text ~= activeKillerSkillData.HeaderState then
                hud.HeaderStateLbl.Text = activeKillerSkillData.HeaderState
            end
            hud.HeaderStateLbl.TextColor3 = (activeKillerSkillData.HeaderState == "STUNNED" and c3_rgb(255, 110, 110))
                or (activeKillerSkillData.HeaderState == "CARRYING" and c3_rgb(255, 200, 90))
                or c3_rgb(242, 242, 248)

            local invA = 1 - aKillerSkills
            hud.HeaderPill.BackgroundTransparency = 1 - (0.8 * aKillerSkills)
            hud.HeaderStroke.Color = strokeCol
            hud.HeaderStroke.Transparency = 1 - (0.58 * aKillerSkills)
            hud.KillerNameLbl.TextTransparency = invA
            hud.HeaderStateLbl.TextTransparency = invA

            local skills = activeKillerSkillData.Skills or {}
            for i = 1, 2 do
                local p = hud.Pills[i]
                local sd = skills[i]
                if sd then
                    if p.NameLbl.Text ~= sd.Name then p.NameLbl.Text = sd.Name end
                    if p.ValLbl.Text ~= sd.Val then p.ValLbl.Text = sd.Val end
                    local prog = m_clamp(sd.Progress or 0, 0, 1)
                    if prog > 0.02 then
                        p.FillBar.Size = UDim2.new(prog, 0, 1, 0)
                        p.FillBar.BackgroundColor3 = fillCol
                        p.FillBar.BackgroundTransparency = 1 - (0.78 * aKillerSkills)
                        if not p.FillBar.Visible then p.FillBar.Visible = true end
                    elseif p.FillBar.Visible then
                        p.FillBar.Visible = false
                    end
                    p.Pill.BackgroundTransparency = 1 - (0.8 * aKillerSkills)
                    p.Stroke.Color = strokeCol
                    p.Stroke.Transparency = 1 - (0.58 * aKillerSkills)
                    p.NameLbl.TextTransparency = invA
                    p.ValLbl.TextTransparency = invA
                    if not p.Pill.Visible then p.Pill.Visible = true end
                elseif p.Pill.Visible then
                    p.Pill.Visible = false
                end
            end
            if not hud.Container.Visible then hud.Container.Visible = true end
        elseif not (Nexara._Skel and Nexara._Skel.DisableDrawing) then
            if TopKillerSkillText.Text ~= activeKillerSkillStr then TopKillerSkillText.Text = activeKillerSkillStr end
            TopKillerSkillText.Position = v2_new(vpWidth - 114, Config.TopKillerSkillYOffset or 72)
            TopKillerSkillText.Color = Config.Color_KillerSkills or Color3.fromRGB(80, 220, 255)
            TopKillerSkillText.Size = Config.TopKillerSkillSize or 16
            TopKillerSkillText.Transparency = aKillerSkills
            if not TopKillerSkillText.Visible then TopKillerSkillText.Visible = true end
        end
    elseif TopKillerSkillText.Visible or (TopKillerSkillHUD and TopKillerSkillHUD.Container.Visible) then
        TopKillerSkillText.Visible = false
        TopKillerSkillText.Text = ""
        if TopKillerSkillHUD then
            TopKillerSkillHUD.Container.Visible = false
        end
    end
    if isTextTick then table.clear(seenGens) end
    if not inLobby and (is3DTick or useDrawText) and (aGenESP > 0.01 or aGenChams > 0.01) then
        local chamsFolder = is3DTick and GetChamsContainer() or nil
        local activeGenHighlights = 0
        local maxGenHighlights = espIsMobile and 5 or 99
        local genIter = CachedGenerators
        if espIsMobile and aGenChams > 0.01 and #CachedGenerators > maxGenHighlights then
            table.clear(mobileGenOrder)
            for i = 1, #CachedGenerators do
                local gi = CachedGenerators[i]
                local gPart = gi.Part
                gi.CachedDist = (gPart and gPart.Parent) and (myPos - gPart.Position).Magnitude or 99999
                mobileGenOrder[i] = gi
            end
            table.sort(mobileGenOrder, sortGenByDist)
            genIter = mobileGenOrder
        end
        for _, item in ipairs(genIter) do
            local gen = item.Model
            local root = item.Part
            if gen and gen.Parent and (not root or not root.Parent) then
                root = ffc(gen, "RootPart") or gen.PrimaryPart or ffcWhichIsA(gen, "BasePart")
                item.Part = root
            end
            if gen and gen.Parent and root and root.Parent then
                if isTextTick or item.CachedProg == nil then
                    item.CachedProg = tonumber(getAttr(gen, "RepairProgress")) or 0
                    item.CachedRepairers = tonumber(getAttr(gen, "PlayersRepairingCount")) or 0
                    if not item.GenTarget or not item.GenTarget.Parent then
                        item.GenTarget = ffc(gen, "GeneratorBody") or gen
                    end
                end
                local prog = item.CachedProg
                if prog < 100 then
                    if isTextTick then seenGens[gen] = true end
                    local repairers = item.CachedRepairers or 0
                    if is3DTick then
                        if aGenChams > 0.01 and activeGenHighlights < maxGenHighlights then
                            local genTarget = item.GenTarget or gen
                            if isTextTick or item.GameAuraActive == nil then
                                item.GameAuraActive = HasActiveGameHighlight(gen, genTarget)
                            end
                            if item.GameAuraActive then
                                if GenAuras[gen] and (item.LastChamsEnabled ~= false or GenAuras[gen].Enabled) then
                                    item.LastChamsEnabled = false
                                    item.LastChamsAlpha = nil
                                    GenAuras[gen].Enabled = false
                                    GenAuras[gen].Adornee = nil
                                end
                            else
                            activeGenHighlights = activeGenHighlights + 1
                            local hl = GenAuras[gen]
                            if not hl or not hl.Parent or isTextTick or item.LastChamsAlpha ~= aGenChams or not hl.Enabled then
                                local cCol = (repairers > 0 and Color3.fromRGB(255, 215, 0))
                                          or (Config.Color_GenChams or Config.Color_Generators or Color3.fromRGB(0, 240, 255))
                                if not hl or not hl.Parent then
                                    if canSpawnEsp() then
                                        hl = Instance.new("Highlight")
                                        hl.Name = "Nexara_GenAura"
                                        hl.FillColor = cCol
                                        hl.OutlineColor = cCol
                                        hl.FillTransparency = 1
                                        hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                                        hl.Adornee = genTarget
                                        pcall(function() hl.Parent = chamsFolder end)
                                        GenAuras[gen] = hl
                                    end
                                else
                                    if hl.Adornee ~= genTarget then hl.Adornee = genTarget end
                                    if hl.FillColor ~= cCol or hl.OutlineColor ~= cCol then
                                        hl.FillColor = cCol
                                        hl.OutlineColor = cCol
                                    end
                                    if hl.DepthMode ~= Enum.HighlightDepthMode.AlwaysOnTop then hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop end
                                end
                                if hl then
                                    if hl.FillTransparency ~= 1 then hl.FillTransparency = 1 end
                                    if item.LastChamsAlpha ~= aGenChams or isTextTick then
                                        item.LastChamsAlpha = aGenChams
                                        hl.OutlineTransparency = 1 - aGenChams
                                    end
                                    if not hl.Enabled then hl.Enabled = true end
                                    item.LastChamsEnabled = true
                                end
                            end
                            end
                        elseif GenAuras[gen] and (item.LastChamsEnabled ~= false or GenAuras[gen].Enabled) then
                            item.LastChamsEnabled = false
                            item.LastChamsAlpha = nil
                            GenAuras[gen].Enabled = false
                            GenAuras[gen].Adornee = nil
                        end
                    end
                    local allowGenText = (aGenESP > 0.01)
                    if allowGenText then
                        if isTextTick or item.CachedGenText == nil then
                            local dist = m_floor((myPos - root.Position).Magnitude)
                            local showName = (Config.ESP_GenName == true)
                            local showDist = (Config.ESP_GenDistance == true) or (Config.ESP_GenDistance == nil)
                            local showProg = (Config.ESP_GenProgress == true)
                            local parts = {}
                            if showName then table.insert(parts, "Generator") end
                            if showProg then table.insert(parts, s_format("[%d%%]", m_floor(prog))) end
                            if showDist then table.insert(parts, s_format("%dm", dist)) end
                            local label = table.concat(parts, " ")
                            if repairers > 0 and #parts > 0 then label = label .. " (Repairing)" end
                            item.CachedGenText = label
                            item.CachedGenCol = (repairers > 0 and c3_rgb(255, 215, 0))
                                      or (Config.Color_Generators or c3_rgb(0, 240, 255))
                        end
                        if useDrawText then
                            item.LastTextAlpha = nil
                            if GenBillboards[gen] and GenBillboards[gen].Enabled then GenBillboards[gen].Enabled = false end
                            DrawWorldText(GetOrCreateObjDrawing(GenDrawings, gen, 12), root.Position + Vector3.new(0, 1.15, 0), item.CachedGenText, item.CachedGenCol, aGenESP, 0)
                        else
                            local bb = GenBillboards[gen]
                            if not bb or not bb.Parent then
                                bb = Instance.new("BillboardGui")
                                bb.Name = "Nexara_GenBB"
                                bb.Size = UDim2.new(0, 250, 0, 16)
                                bb.AlwaysOnTop = true
                                bb.StudsOffset = Vector3.zero
                                bb.StudsOffsetWorldSpace = Vector3.new(0, 1.15, 0)
                                bb.Adornee = root
                                local lbl = Instance.new("TextLabel")
                                lbl.Name = "Label"
                                lbl.Size = UDim2.new(1, 0, 1, 0)
                                lbl.BackgroundTransparency = 1
                                lbl.Font = Enum.Font.Ubuntu
                                lbl.TextSize = 13
                                lbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
                                lbl.TextStrokeTransparency = 1 - (0.85 * aGenESP)
                                lbl.TextTransparency = 1 - aGenESP
                                lbl.Parent = bb
                                pcall(function() bb.Parent = GetBillboardContainer() end)
                                GenBillboards[gen] = bb
                                item.BillboardLabel = lbl
                                item.LastTextAlpha = nil
                            elseif bb.Adornee ~= root then
                                bb.Adornee = root
                                bb.StudsOffset = Vector3.zero
                                bb.StudsOffsetWorldSpace = Vector3.new(0, 1.15, 0)
                            end
                            local lbl = item.BillboardLabel or ffc(bb, "Label")
                            item.BillboardLabel = lbl
                            if lbl then
                                if isTextTick or lbl.Text == "" then
                                    if lbl.Text ~= item.CachedGenText then lbl.Text = item.CachedGenText end
                                    if lbl.TextColor3 ~= item.CachedGenCol then lbl.TextColor3 = item.CachedGenCol end
                                end
                                if item.LastTextAlpha ~= aGenESP then
                                    item.LastTextAlpha = aGenESP
                                    lbl.TextTransparency = 1 - aGenESP
                                    lbl.TextStrokeTransparency = 1 - (0.85 * aGenESP)
                                end
                            end
                            if bb and not bb.Enabled then bb.Enabled = true end
                            if GenDrawings[gen] and GenDrawings[gen].Visible then GenDrawings[gen].Visible = false end
                        end
                    else
                        item.LastTextAlpha = nil
                        if GenDrawings[gen] and GenDrawings[gen].Visible then GenDrawings[gen].Visible = false end
                        if GenBillboards[gen] and GenBillboards[gen].Enabled then GenBillboards[gen].Enabled = false end
                    end
                elseif GenDrawings[gen] and GenDrawings[gen].Visible then
                    GenDrawings[gen].Visible = false
                end
            end
        end
    end
    if not inLobby and (isTextTick or aGenESP <= 0.01 or aGenChams <= 0.01) then
        if aGenESP <= 0.01 or isTextTick then
            for gen, txt in pairs(GenDrawings) do
                if aGenESP <= 0.01 or (isTextTick and not seenGens[gen]) then
                    if txt.Visible then txt.Visible = false end
                    if isTextTick and gen and gen.Parent and (tonumber(getAttr(gen, "RepairProgress")) or 0) >= 100 then
                        pcall(_P.R, txt)
                        GenDrawings[gen] = nil
                    end
                end
            end
            for gen, bb in pairs(GenBillboards) do
                if aGenESP <= 0.01 or (isTextTick and not seenGens[gen]) then
                    if bb.Enabled then bb.Enabled = false end
                    if isTextTick and gen and gen.Parent and (tonumber(getAttr(gen, "RepairProgress")) or 0) >= 100 then
                        pcall(_P.D, bb)
                        GenBillboards[gen] = nil
                    end
                end
            end
        end
        if aGenChams <= 0.01 or isTextTick then
            for gen, hl in pairs(GenAuras) do
                if aGenChams <= 0.01 or (isTextTick and not seenGens[gen]) then
                    if hl.Enabled then hl.Enabled = false end
                    if isTextTick and gen and gen.Parent and (tonumber(getAttr(gen, "RepairProgress")) or 0) >= 100 then
                        pcall(_P.D, hl)
                        GenAuras[gen] = nil
                    end
                end
            end
        end
    end
    local palMaxDist = tonumber(Config.PalletMaxDist) or 250
    local palDistChanged = (Nexara._lastPalMaxDist ~= palMaxDist)
    Nexara._lastPalMaxDist = palMaxDist
    if isTextTick then table.clear(seenPallets) end
    if not inLobby and (is3DTick or useDrawText or palDistChanged) and (aPalletESP > 0.01 or aPalletAura > 0.01) then
        local chamsFolder = (is3DTick or palDistChanged) and GetChamsContainer() or nil
        if is3DTick then
            local nowTime = nowClock
            if nowTime - lastPalletCheckTime > 0.12 then
                lastPalletCheckTime = nowTime
                local kp = CurrentKillerPlayer
                if kp and kp.Character then
                    local kChar = kp.Character
                    local isBreaking = getAttr(kChar, "isBreakingPallet") == true
                                    or getAttr(kChar, "isBreaking") == true
                    if isBreaking then
                        local kRoot = ffc(kChar, "HumanoidRootPart")
                        if kRoot then
                            local kPos = kRoot.Position
                            for _, item in ipairs(CachedPallets) do
                                local pModel = item.Model
                                local pRoot = item.Part
                                if pModel and pRoot and pRoot.Parent and (pRoot.Position - kPos).Magnitude < 10 then
                                    MarkPalletBroken(pModel)
                                end
                            end
                        end
                    end
                end
                cachedDroppingHRPPos = nil
                for _, p in ipairs(CachedActivePlayers) do
                    local c = p.Character
                    if c and (getAttr(c, "isDroppingPallet") == true or getAttr(c, "IsDroppingPallet") == true) then
                        local r = ffc(c, "HumanoidRootPart")
                        if r then cachedDroppingHRPPos = r.Position; break end
                    end
                end
            end
            if (nowTime - lastPalletSortTime > (espIsMobile and 0.60 or 0.30)) or (#cachedPalletEntries == 0) then
                lastPalletSortTime = nowTime
                local validCount = 0
                for _, item in ipairs(CachedPallets) do
                    local pallet = item.Model
                    local root = item.Part
                    if pallet and pallet.Parent then
                        if not root or not root.Parent then
                            local intact = ffc(pallet, "Intact")
                            root = (intact and ffc(intact, "Pallet")) or ffc(pallet, "PrimaryPartPallet") or pallet.PrimaryPart or ffcWhichIsA(pallet, "BasePart")
                            item.Part = root
                        end
                        if IsPalletBroken(pallet, root) then
                            MarkPalletBroken(pallet)
                        elseif root and root.Parent then
                            local dist = (myPos - root.Position).Magnitude
                            validCount = validCount + 1
                            local entry = cachedPalletEntries[validCount]
                            if not entry then
                                entry = { Item = item, Dist = dist }
                                cachedPalletEntries[validCount] = entry
                            else
                                entry.Item = item
                                entry.Dist = dist
                            end
                        end
                    end
                end
                for i = #cachedPalletEntries, validCount + 1, -1 do
                    cachedPalletEntries[i] = nil
                end
                table.sort(cachedPalletEntries, sortPalletByDist)
            end
        end
        local activePalletHighlights = 0
        local palFillPct = math.clamp(tonumber(Config.PalletChamsFill) or 0, 0, 100) / 100
        for _, entry in ipairs(cachedPalletEntries) do
            local item = entry.Item
            local pallet = item.Model
            local root = item.Part
            if pallet and pallet.Parent and root and root.Parent and not BrokenPallets[pallet] then
                local rPos = root.Position
                local dist = entry.Dist
                if isTextTick or palDistChanged then
                    dist = (myPos - rPos).Magnitude
                    entry.Dist = dist
                    if dist <= palMaxDist then
                        seenPallets[pallet] = true
                    end
                end
                if is3DTick or palDistChanged then
                    if aPalletAura > 0.01 and activePalletHighlights < (espIsMobile and 5 or 16) and dist <= palMaxDist then
                        activePalletHighlights = activePalletHighlights + 1
                        local targetAdornee = item.PalletWood or root or pallet
                        local hl = PalletAuras[pallet]
                        if not hl or not hl.Parent or isTextTick or item.LastChamsAlpha ~= aPalletAura or item.LastChamsFill ~= palFillPct or not hl.Enabled then
                            local aCol = Config.Color_PalletAura or Color3.fromRGB(255, 205, 90)
                            local targetFillTrans = 1 - (aPalletAura * palFillPct)
                            if not hl or not hl.Parent then
                                if canSpawnEsp() then
                                    hl = Instance.new("Highlight")
                                    hl.Name = "Nexara_PalletAura"
                                    hl.FillColor = aCol
                                    hl.OutlineColor = aCol
                                    hl.FillTransparency = targetFillTrans
                                    hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                                    hl.Adornee = targetAdornee
                                    pcall(function() hl.Parent = chamsFolder end)
                                    PalletAuras[pallet] = hl
                                end
                            else
                                if hl.Adornee ~= targetAdornee then hl.Adornee = targetAdornee end
                                if hl.FillColor ~= aCol or hl.OutlineColor ~= aCol then
                                    hl.FillColor = aCol
                                    hl.OutlineColor = aCol
                                end
                                if hl.DepthMode ~= Enum.HighlightDepthMode.AlwaysOnTop then hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop end
                            end
                            if hl then
                                if math.abs(hl.FillTransparency - targetFillTrans) > 0.005 then
                                    hl.FillTransparency = targetFillTrans
                                end
                                if item.LastChamsAlpha ~= aPalletAura or item.LastChamsFill ~= palFillPct or isTextTick then
                                    item.LastChamsAlpha = aPalletAura
                                    item.LastChamsFill = palFillPct
                                    hl.OutlineTransparency = 1 - aPalletAura
                                end
                                if not hl.Enabled then hl.Enabled = true end
                                item.LastChamsEnabled = true
                            end
                        end
                    elseif PalletAuras[pallet] and (item.LastChamsEnabled ~= false or PalletAuras[pallet].Enabled) then
                        item.LastChamsEnabled = false
                        item.LastChamsAlpha = nil
                        item.LastChamsFill = nil
                        PalletAuras[pallet].Enabled = false
                    end
                end
                if aPalletESP > 0.01 and dist <= palMaxDist then
                    if isTextTick or item.CachedPalletText == nil then
                        local isDropped = IsPalletDropped(pallet, root)
                        local droppingHRPPos = cachedDroppingHRPPos
                        local isDropping = droppingHRPPos and ((droppingHRPPos - rPos).Magnitude < 7) or false
                        local mDist = m_floor(dist)
                        local showName = (Config.ESP_PalletNames == true) or (Config.ESP_PalletNames == nil and Config.ESP_Pallets == true)
                        local showDist = (Config.ESP_PalletDistance == true) or (Config.ESP_PalletDistance == nil and Config.ESP_Pallets == true)
                        local parts = {}
                        if showName then
                            local nameStr = isDropping and "Pallet Dropping"
                                       or isDropped and "Pallet [Dropped]"
                                       or "Pallet"
                            table.insert(parts, nameStr)
                        end
                        if showDist then
                            table.insert(parts, mDist .. "m")
                        end
                        item.CachedPalletText = table.concat(parts, " ")
                        item.CachedPalletCol = isDropping and c3_rgb(255, 80, 80)
                                  or isDropped and c3_rgb(255, 140, 40)
                                  or (Config.Color_PalletNames or c3_rgb(255, 180, 50))
                    end
                    if useDrawText then
                        item.LastTextAlpha = nil
                        if PalletBillboards[pallet] and PalletBillboards[pallet].Enabled then
                            PalletBillboards[pallet].Enabled = false
                        end
                        DrawWorldText(GetOrCreateObjDrawing(PalletDrawings, pallet, 12), rPos + Vector3.new(0, 0.75, 0), item.CachedPalletText, item.CachedPalletCol, aPalletESP, 0)
                    else
                        local bb = PalletBillboards[pallet]
                        if not bb or not bb.Parent then
                            bb = Instance.new("BillboardGui")
                            bb.Name = "Nexara_PalletBB"
                            bb.Size = UDim2.new(0, 220, 0, 16)
                            bb.AlwaysOnTop = true
                            bb.StudsOffset = Vector3.zero
                            bb.StudsOffsetWorldSpace = Vector3.new(0, 0.75, 0)
                            bb.Adornee = root
                            local lbl = Instance.new("TextLabel")
                            lbl.Name = "Label"
                            lbl.Size = UDim2.new(1, 0, 1, 0)
                            lbl.BackgroundTransparency = 1
                            lbl.Font = Enum.Font.Ubuntu
                            lbl.TextSize = 12
                            lbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
                            lbl.TextStrokeTransparency = 1 - (0.85 * aPalletESP)
                            lbl.TextTransparency = 1 - aPalletESP
                            lbl.Parent = bb
                            pcall(function() bb.Parent = GetBillboardContainer() end)
                            PalletBillboards[pallet] = bb
                            item.BillboardLabel = lbl
                            item.LastTextAlpha = nil
                        elseif bb.Adornee ~= root then
                            bb.Adornee = root
                            bb.StudsOffset = Vector3.zero
                            bb.StudsOffsetWorldSpace = Vector3.new(0, 0.75, 0)
                        end
                        local lbl = item.BillboardLabel or ffc(bb, "Label")
                        item.BillboardLabel = lbl
                        if lbl then
                            if isTextTick or lbl.Text == "" then
                                if lbl.Text ~= item.CachedPalletText then lbl.Text = item.CachedPalletText end
                                if lbl.TextColor3 ~= item.CachedPalletCol then lbl.TextColor3 = item.CachedPalletCol end
                            end
                            if item.LastTextAlpha ~= aPalletESP then
                                item.LastTextAlpha = aPalletESP
                                lbl.TextTransparency = 1 - aPalletESP
                                lbl.TextStrokeTransparency = 1 - (0.85 * aPalletESP)
                            end
                        end
                        if bb and not bb.Enabled then bb.Enabled = true end
                        if PalletDrawings[pallet] and PalletDrawings[pallet].Visible then
                            PalletDrawings[pallet].Visible = false
                        end
                    end
                else
                    item.LastTextAlpha = nil
                    if PalletDrawings[pallet] and PalletDrawings[pallet].Visible then
                        PalletDrawings[pallet].Visible = false
                    end
                    if PalletBillboards[pallet] and PalletBillboards[pallet].Enabled then
                        PalletBillboards[pallet].Enabled = false
                    end
                end
            elseif PalletDrawings[pallet] and PalletDrawings[pallet].Visible then
                PalletDrawings[pallet].Visible = false
            end
        end
    end
    if not inLobby and (isTextTick or aPalletAura <= 0.01 or aPalletESP <= 0.01) then
        if aPalletAura <= 0.01 or isTextTick then
            for pallet, hl in pairs(PalletAuras) do
                local isBrk = BrokenPallets[pallet] == true
                if isBrk or not pallet or not pallet.Parent then
                    pcall(_P.D, hl)
                    PalletAuras[pallet] = nil
                elseif aPalletAura <= 0.01 or (isTextTick and not seenPallets[pallet]) then
                    if hl.Enabled then hl.Enabled = false end
                end
            end
        end
        if aPalletESP <= 0.01 or isTextTick then
            for pallet, txt in pairs(PalletDrawings) do
                local isBrk = BrokenPallets[pallet] == true
                if aPalletESP <= 0.01 or isBrk or (isTextTick and not seenPallets[pallet]) then
                    if txt.Visible then txt.Visible = false end
                    if isBrk then
                        pcall(_P.R, txt)
                        PalletDrawings[pallet] = nil
                    end
                end
            end
            for pallet, bb in pairs(PalletBillboards) do
                local isBrk = BrokenPallets[pallet] == true
                if isBrk or not pallet or not pallet.Parent then
                    pcall(_P.D, bb)
                    PalletBillboards[pallet] = nil
                elseif aPalletESP <= 0.01 or (isTextTick and not seenPallets[pallet]) then
                    if bb.Enabled then bb.Enabled = false end
                end
            end
        end
    end
    local winMaxDist = tonumber(Config.WindowMaxDist) or 250
    local winDistChanged = (Nexara._lastWinMaxDist ~= winMaxDist)
    Nexara._lastWinMaxDist = winMaxDist
    if isTextTick then table.clear(seenWindows) end
    if not inLobby and (is3DTick or useDrawText or winDistChanged) and (aWindowESP > 0.01 or aWindowAura > 0.01) then
        local wAuraCol = Config.Color_WindowAura or Color3.fromRGB(0, 210, 255)
        local wGlowCol = wAuraCol:Lerp(Color3.new(1, 1, 1), 0.35)
        for _, item in ipairs(CachedWindows) do
            local win = item.Model or item.Part
            local root = item.Part
            local ledge = item.VaultLedge or root
            if isTextTick and win and win.Parent and (not ledge or not ledge.Parent) and isA(win, "Model") then
                ledge = ffc(win, "Bottom") or ffc(win, "Ledge") or ffc(win, "VaultTrigger") or ffcWhichIsA(win, "BasePart")
                root = ledge
                item.Part = ledge
                item.VaultLedge = ledge
                item.CachedSillSize = nil
            end
            if win and win.Parent and ledge and ledge.Parent then
                local dist = item.CachedDist
                if isTextTick or winDistChanged or not dist then
                    dist = (myPos - (item.CachedWorldPos or root.Position)).Magnitude
                    item.CachedDist = dist
                end
                if dist <= winMaxDist then
                    if isTextTick then seenWindows[win] = true end
                    if not item.CachedSillSize then
                        local sillType = item.SillType or "Auto"
                        local lSize = ledge.Size
                        local offsetY = ((sillType == "Trigger" or sillType == "InvisWall") and lSize.Y >= 4.5) and (-(lSize.Y - 2.8) / 2) or 0
                        item.CachedOffsetY = offsetY
                        if ledge.Name == "Bottom" then
                            item.CachedSillSize = lSize
                            item.CachedSillOffset = CFrame.new(0, 0, 0)
                        else
                            local rawW = m_max(lSize.X, lSize.Z)
                            local rawT = m_min(lSize.X, lSize.Z)
                            local width = m_clamp(rawW, 3.8, 6.0)
                            local thickness = m_clamp(rawT, 0.8, 2.0)
                            local height = (lSize.Y >= 1.2 and lSize.Y <= 4.0) and lSize.Y or 2.8
                            item.CachedSillSize = (lSize.X >= lSize.Z) and Vector3.new(width, height, thickness) or Vector3.new(thickness, height, width)
                            item.CachedSillOffset = CFrame.new(0, offsetY, 0)
                        end
                        item.CachedGlowSize = item.CachedSillSize + Vector3.new(0.12, 0.12, 0.12)
                        item.CachedWorldPos = ledge.CFrame:PointToWorldSpace(Vector3.new(0, offsetY, 0))
                    end
                    if isTextTick or item.CachedBlocked == nil then
                        local isBlocked, blockTimeLeft = GetWindowBlockTime(win, root, ledge)
                        item.CachedBlocked = isBlocked
                        item.CachedBlockTime = blockTimeLeft
                    end
                    local isBlocked = item.CachedBlocked
                    local blockTimeLeft = item.CachedBlockTime or 0
                    if is3DTick then
                        if aWindowAura > 0.01 then
                            local bha = WindowAdornments[win]
                            local glow = WindowAuras[win]
                            if not bha or not bha.Parent or not glow or not glow.Parent or isTextTick or item.LastAuraAlpha ~= aWindowAura or not bha.Visible or not glow.Visible then
                                local sillSize = item.CachedSillSize
                                local glowSize = item.CachedGlowSize
                                local sillOffset = item.CachedSillOffset
                                local activeBoxColor = isBlocked and Color3.fromRGB(255, 50, 50) or wAuraCol
                                local activeGlowColor = isBlocked and Color3.fromRGB(255, 100, 100) or wGlowCol
                                if not bha or not bha.Parent or not isA(bha, "BoxHandleAdornment") then
                                    if canSpawnEsp() then
                                        bha = Instance.new("BoxHandleAdornment")
                                        bha.Name = "Nexara_WindowBox"
                                        bha.AlwaysOnTop = true
                                        bha.ZIndex = 8
                                        bha.Adornee = ledge
                                        bha.Size = sillSize
                                        bha.CFrame = sillOffset
                                        bha.Color3 = activeBoxColor
                                        bha.Transparency = 1 - (0.45 * aWindowAura)
                                        bha.Parent = ledge
                                        WindowAdornments[win] = bha
                                    else
                                        bha = nil
                                    end
                                else
                                    if bha.Adornee ~= ledge then bha.Adornee = ledge end
                                    if bha.Color3 ~= activeBoxColor then bha.Color3 = activeBoxColor end
                                    if not bha.AlwaysOnTop then bha.AlwaysOnTop = true end
                                end
                                if not glow or not glow.Parent or not isA(glow, "BoxHandleAdornment") then
                                    if canSpawnEsp() then
                                        if glow and isA(glow, "Highlight") then
                                            pcall(_P.D, glow)
                                        end
                                        glow = Instance.new("BoxHandleAdornment")
                                        glow.Name = "Nexara_WindowGlow"
                                        glow.AlwaysOnTop = true
                                        glow.ZIndex = 7
                                        glow.Adornee = ledge
                                        glow.Size = glowSize
                                        glow.CFrame = sillOffset
                                        glow.Color3 = activeGlowColor
                                        glow.Transparency = 1 - (0.28 * aWindowAura)
                                        glow.Parent = ledge
                                        WindowAuras[win] = glow
                                    else
                                        glow = nil
                                    end
                                else
                                    if glow.Adornee ~= ledge then glow.Adornee = ledge end
                                    if glow.Color3 ~= activeGlowColor then glow.Color3 = activeGlowColor end
                                    if not glow.AlwaysOnTop then glow.AlwaysOnTop = true end
                                end
                                if bha and glow then
                                    if item.LastAuraAlpha ~= aWindowAura then
                                        item.LastAuraAlpha = aWindowAura
                                        bha.Transparency = 1 - (0.45 * aWindowAura)
                                        glow.Transparency = 1 - (0.28 * aWindowAura)
                                    end
                                    if not bha.Visible then bha.Visible = true end
                                    if not glow.Visible then glow.Visible = true end
                                    item.LastAuraVisible = true
                                end
                            end
                        elseif item.LastAuraVisible ~= false then
                            item.LastAuraVisible = false
                            item.LastAuraAlpha = nil
                            if WindowAdornments[win] and WindowAdornments[win].Visible then WindowAdornments[win].Visible = false end
                            if WindowAuras[win] and WindowAuras[win].Visible then WindowAuras[win].Visible = false end
                        end
                    end
                    if aWindowESP > 0.01 then
                        if isTextTick or item.CachedWinText == nil then
                            local showName = (Config.ESP_WindowNames == true) or (Config.ESP_WindowNames == nil and Config.ESP_Windows == true)
                            local showDist = (Config.ESP_WindowDistance == true) or (Config.ESP_WindowDistance == nil and Config.ESP_Windows == true)
                            local parts = {}
                            if showName then
                                table.insert(parts, isBlocked and s_format("Vault [BLOCKED %ds]", m_max(1, math.ceil(blockTimeLeft))) or "Vault")
                            end
                            if showDist then
                                table.insert(parts, m_floor(dist) .. "m")
                            end
                            item.CachedWinText = table.concat(parts, " ")
                            item.CachedWinCol = isBlocked and c3_rgb(255, 60, 60) or (Config.Color_WindowNames or c3_rgb(80, 210, 255))
                        end
                        if useDrawText then
                            item.LastTextAlpha = nil
                            if WindowBillboards[win] and WindowBillboards[win].Enabled then
                                WindowBillboards[win].Enabled = false
                            end
                            DrawWorldText(GetOrCreateObjDrawing(WindowDrawings, win, 12), ledge.Position + Vector3.new(0, item.CachedOffsetY or 0, 0), item.CachedWinText, item.CachedWinCol, aWindowESP, 0)
                        else
                            local bb = WindowBillboards[win]
                            if not bb or not bb.Parent then
                                bb = Instance.new("BillboardGui")
                                bb.Name = "Nexara_WindowBB"
                                bb.Size = UDim2.new(0, 220, 0, 16)
                                bb.AlwaysOnTop = true
                                bb.StudsOffset = Vector3.zero
                                bb.StudsOffsetWorldSpace = Vector3.new(0, item.CachedOffsetY or 0, 0)
                                bb.Adornee = ledge
                                local lbl = Instance.new("TextLabel")
                                lbl.Name = "Label"
                                lbl.Size = UDim2.new(1, 0, 1, 0)
                                lbl.BackgroundTransparency = 1
                                lbl.Font = Enum.Font.Ubuntu
                                lbl.TextSize = 12
                                lbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
                                lbl.TextStrokeTransparency = 1 - (0.85 * aWindowESP)
                                lbl.TextTransparency = 1 - aWindowESP
                                lbl.Parent = bb
                                pcall(function() bb.Parent = GetBillboardContainer() end)
                                WindowBillboards[win] = bb
                                item.BillboardLabel = lbl
                                item.LastTextAlpha = nil
                            elseif bb.Adornee ~= ledge then
                                bb.Adornee = ledge
                                bb.StudsOffset = Vector3.zero
                                bb.StudsOffsetWorldSpace = Vector3.new(0, item.CachedOffsetY or 0, 0)
                            end
                            local lbl = item.BillboardLabel or ffc(bb, "Label")
                            item.BillboardLabel = lbl
                            if lbl then
                                if isTextTick or lbl.Text == "" then
                                    if lbl.Text ~= item.CachedWinText then lbl.Text = item.CachedWinText end
                                    if lbl.TextColor3 ~= item.CachedWinCol then lbl.TextColor3 = item.CachedWinCol end
                                end
                                if item.LastTextAlpha ~= aWindowESP then
                                    item.LastTextAlpha = aWindowESP
                                    lbl.TextTransparency = 1 - aWindowESP
                                    lbl.TextStrokeTransparency = 1 - (0.85 * aWindowESP)
                                end
                            end
                            if bb and not bb.Enabled then bb.Enabled = true end
                            if WindowDrawings[win] and WindowDrawings[win].Visible then
                                WindowDrawings[win].Visible = false
                            end
                        end
                    else
                        item.LastTextAlpha = nil
                        if WindowDrawings[win] and WindowDrawings[win].Visible then
                            WindowDrawings[win].Visible = false
                        end
                        if WindowBillboards[win] and WindowBillboards[win].Enabled then
                            WindowBillboards[win].Enabled = false
                        end
                    end
                else
                    item.LastAuraVisible = false
                    item.LastAuraAlpha = nil
                    item.LastTextAlpha = nil
                    if WindowAdornments[win] and WindowAdornments[win].Visible then WindowAdornments[win].Visible = false end
                    if WindowAuras[win] and WindowAuras[win].Visible then WindowAuras[win].Visible = false end
                    if WindowBillboards[win] and WindowBillboards[win].Enabled then WindowBillboards[win].Enabled = false end
                    if WindowDrawings[win] and WindowDrawings[win].Visible then WindowDrawings[win].Visible = false end
                end
            end
        end
    end
    if not inLobby and (isTextTick or aWindowAura <= 0.01 or aWindowESP <= 0.01) then
        if aWindowAura <= 0.01 or isTextTick then
            for win, glow in pairs(WindowAuras) do
                if (aWindowAura <= 0.01 or (isTextTick and not seenWindows[win])) and glow.Visible then
                    glow.Visible = false
                end
            end
            for win, bha in pairs(WindowAdornments) do
                if (aWindowAura <= 0.01 or (isTextTick and not seenWindows[win])) and bha.Visible then
                    bha.Visible = false
                end
            end
        end
        if aWindowESP <= 0.01 or isTextTick then
            for win, txt in pairs(WindowDrawings) do
                if (aWindowESP <= 0.01 or (isTextTick and not seenWindows[win])) and txt.Visible then
                    txt.Visible = false
                end
            end
            for win, bb in pairs(WindowBillboards) do
                if not win or not win.Parent then
                    pcall(_P.D, bb)
                    WindowBillboards[win] = nil
                elseif aWindowESP <= 0.01 or (isTextTick and not seenWindows[win]) then
                    if bb.Enabled then bb.Enabled = false end
                end
            end
        end
    end
    if isTextTick then table.clear(seenGates) end
    if not inLobby and (is3DTick or useDrawText) and aExitGates > 0.01 then
        for idx, item in ipairs(CachedGates) do
            local gate = item.Model
            local root = item.Part
            if gate and gate.Parent and root and root.Parent then
                if isTextTick then seenGates[gate] = true end
                if isTextTick or item.CachedGateText == nil then
                    local dist = m_floor((myPos - root.Position).Magnitude)
                    local showName = (Config.ESP_ExitGateNames == true) or (Config.ESP_ExitGateNames == nil and Config.ESP_ExitGates == true)
                    local showDist = (Config.ESP_ExitGateDistance == true) or (Config.ESP_ExitGateDistance == nil and Config.ESP_ExitGates == true)
                    local parts = {}
                    if showName then table.insert(parts, s_format("Exit Gate #%d", idx)) end
                    if showDist then table.insert(parts, s_format("(%dm)", dist)) end
                    item.CachedGateText = table.concat(parts, " ")
                    item.CachedGateCol = Config.Color_ExitGates or c3_rgb(50, 255, 120)
                end
                if useDrawText then
                    item.LastGateAlpha = nil
                    if GateBillboards[gate] and GateBillboards[gate].Enabled then GateBillboards[gate].Enabled = false end
                    DrawWorldText(GetOrCreateObjDrawing(GateDrawings, gate, 12), root.Position + Vector3.new(0, 1.5, 0), item.CachedGateText, item.CachedGateCol, aExitGates, 0)
                else
                    if GateDrawings[gate] and GateDrawings[gate].Visible then GateDrawings[gate].Visible = false end
                    local bb = GateBillboards[gate]
                    if not bb or not bb.Parent then
                        bb = Instance.new("BillboardGui")
                        bb.Name = "Nexara_GateBB"
                        bb.Size = UDim2.new(0, 240, 0, 16)
                        bb.AlwaysOnTop = true
                        bb.StudsOffset = Vector3.zero
                        bb.StudsOffsetWorldSpace = Vector3.new(0, 1.5, 0)
                        bb.Adornee = root
                        bb.ResetOnSpawn = false
                        local lbl = Instance.new("TextLabel")
                        lbl.Name = "Label"
                        lbl.Size = UDim2.new(1, 0, 1, 0)
                        lbl.BackgroundTransparency = 1
                        lbl.Font = Enum.Font.GothamBold
                        lbl.TextSize = 13
                        lbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
                        lbl.TextStrokeTransparency = 0
                        lbl.Parent = bb
                        pcall(function() bb.Parent = GetBillboardContainer() end)
                        GateBillboards[gate] = bb
                        item.LastGateAlpha = nil
                    elseif bb.Adornee ~= root then
                        bb.Adornee = root
                        bb.StudsOffset = Vector3.zero
                        bb.StudsOffsetWorldSpace = Vector3.new(0, 1.5, 0)
                    end
                    if not bb.Enabled then bb.Enabled = true end
                    if isTextTick or item.LastGateAlpha ~= aExitGates then
                        item.LastGateAlpha = aExitGates
                        local lbl = ffc(bb, "Label")
                        if lbl then
                            if lbl.Text ~= item.CachedGateText then lbl.Text = item.CachedGateText end
                            if lbl.TextColor3 ~= item.CachedGateCol then lbl.TextColor3 = item.CachedGateCol end
                            lbl.TextTransparency = 1 - aExitGates
                            lbl.TextStrokeTransparency = 1 - aExitGates
                        end
                    end
                end
            end
        end
    end
    if not inLobby and (isTextTick or aExitGates <= 0.01) then
        for gate, bb in pairs(GateBillboards) do
            if (aExitGates <= 0.01 or (isTextTick and not seenGates[gate])) and bb.Enabled then
                bb.Enabled = false
            end
        end
        for gate, txt in pairs(GateDrawings) do
            if (aExitGates <= 0.01 or (isTextTick and not seenGates[gate])) and txt.Visible then txt.Visible = false end
        end
    end
    if isTextTick then table.clear(seenTraps) end
    if not inLobby and (is3DTick or useDrawText) and aBearTraps > 0.01 then
        local chamsFolder = is3DTick and GetChamsContainer() or nil
        if is3DTick and ((nowClock - lastBearTrapScanTime > 0.5) or not cachedBearTraps) then
            lastBearTrapScanTime = nowClock
            local list = {}
            local seen = {}
            local kChar = CurrentKillerPlayer and CurrentKillerPlayer.Character
            local function addTrapEntry(t)
                if not t or not t.Parent or seen[t] then return end
                if kChar and t:IsDescendantOf(kChar) then return end
                local r = isA(t, "Model") and (ffc(t, "Cube") or t.PrimaryPart or ffcWhichIsA(t, "BasePart")) or (isA(t, "BasePart") and t)
                if r and r.Parent then
                    seen[t] = true
                    table.insert(list, {
                        Trap = t,
                        Root = r,
                        Armed = getAttr(t, "Armed") ~= false
                    })
                end
            end
            for _, t in ipairs(CachedCollectionService:GetTagged("BearTrap")) do
                addTrapEntry(t)
            end

            if #list == 0 and _P.HasQD and (nowClock - lastBearTrapMapScanTime) >= 4.0 then
                local mapFolder = ffc(Workspace, "Map")
                if mapFolder then
                    lastBearTrapMapScanTime = nowClock
                    for _, ch in ipairs(_P.Q(mapFolder, "Model#BearTrap, BasePart#BearTrap")) do
                        if ch.Name == "BearTrap" then
                            addTrapEntry(ch)
                        end
                    end
                end
            end
            cachedBearTraps = list
        end
        local maxDist = Config.BearTrapMaxDist or 1000
        for _, entry in ipairs(cachedBearTraps or {}) do
            local trap = entry.Trap
            local root = entry.Root
            if trap and trap.Parent and root and root.Parent then
                if isTextTick then seenTraps[trap] = true end
                local trapPos = root.Position
                local dist = m_floor((myPos - trapPos).Magnitude)
                if isTextTick or entry.CachedIsArmed == nil then
                    entry.CachedIsArmed = (getAttr(trap, "Armed") == true) and (getAttr(trap, "Triggered") ~= true) and (getAttr(trap, "Disarmed") ~= true) and (getAttr(trap, "Disarm") ~= true) and (getAttr(trap, "Disabled") ~= true) and (getAttr(trap, "ButcherCarriedTrap") ~= true)
                end
                local tAlpha = stepAlpha(trap, entry.CachedIsArmed and (dist <= maxDist), dt) * aBearTraps
                if tAlpha <= 0.01 then
                    if TrapAuras[trap] and TrapAuras[trap].Enabled then TrapAuras[trap].Enabled = false end
                    if TrapBillboards[trap] and TrapBillboards[trap].Enabled then TrapBillboards[trap].Enabled = false end
                    if TrapDrawings[trap] and TrapDrawings[trap].Visible then TrapDrawings[trap].Visible = false end
                    entry.LastAlpha = 0
                    entry.LastTextAlpha = 0
                else
                    local tCol = Config.Color_BearTraps or Color3.fromRGB(255, 65, 65)
                    local showTrapChams = (Config.ESP_BearTrapChams == true) or (Config.ESP_BearTrapChams == nil and Config.ESP_BearTraps == true)
                    local showTrapName = (Config.ESP_BearTrapNames == true) or (Config.ESP_BearTrapNames == nil and Config.ESP_BearTraps == true)
                    local showTrapDist = (Config.ESP_BearTrapDistance == true) or (Config.ESP_BearTrapDistance == nil and Config.ESP_BearTraps == true)
                    if is3DTick then
                        if showTrapChams then
                            if isTextTick or entry.LastAlpha ~= tAlpha then
                                entry.LastAlpha = tAlpha
                                local hl = TrapAuras[trap]
                                if not hl or not hl.Parent then
                                    if canSpawnEsp() then
                                        hl = Instance.new("Highlight")
                                        hl.Name = "Nexara_TrapAura"
                                        hl.FillColor = tCol
                                        hl.OutlineColor = tCol
                                        hl.FillTransparency = 1
                                        hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                                        hl.Adornee = trap
                                        pcall(function() hl.Parent = chamsFolder end)
                                        TrapAuras[trap] = hl
                                    end
                                else
                                    if hl.Adornee ~= trap then hl.Adornee = trap end
                                    if hl.FillColor ~= tCol or hl.OutlineColor ~= tCol then
                                        hl.FillColor = tCol
                                        hl.OutlineColor = tCol
                                    end
                                end
                                if hl then
                                    if hl.FillTransparency ~= 1 then hl.FillTransparency = 1 end
                                    hl.OutlineTransparency = 1 - tAlpha
                                    if not hl.Enabled then hl.Enabled = true end
                                else
                                    entry.LastAlpha = nil
                                end
                            end
                        elseif TrapAuras[trap] and TrapAuras[trap].Enabled then
                            TrapAuras[trap].Enabled = false
                        end
                    end
                    if showTrapName or showTrapDist then
                        if isTextTick or entry.CachedTrapText == nil then
                            local parts = {}
                            if showTrapName then table.insert(parts, "[BEAR TRAP]") end
                            if showTrapDist then table.insert(parts, s_format("(%dm)", dist)) end
                            entry.CachedTrapText = table.concat(parts, " ")
                            entry.CachedTrapCol = tCol
                        end
                        if useDrawText then
                            entry.LastTextAlpha = nil
                            if TrapBillboards[trap] and TrapBillboards[trap].Enabled then
                                TrapBillboards[trap].Enabled = false
                            end
                            DrawWorldText(GetOrCreateObjDrawing(TrapDrawings, trap, 12), trapPos + Vector3.new(0, 0.65, 0), entry.CachedTrapText, entry.CachedTrapCol or tCol, tAlpha, 0)
                        else
                            if TrapDrawings[trap] and TrapDrawings[trap].Visible then TrapDrawings[trap].Visible = false end
                            local bb = TrapBillboards[trap]
                            if not bb or not bb.Parent then
                                bb = Instance.new("BillboardGui")
                                bb.Name = "Nexara_TrapBB"
                                bb.Size = UDim2.new(0, 220, 0, 16)
                                bb.AlwaysOnTop = true
                                bb.StudsOffset = Vector3.zero
                                bb.StudsOffsetWorldSpace = Vector3.new(0, 0.65, 0)
                                bb.Adornee = trap
                                bb.ResetOnSpawn = false
                                local lbl = Instance.new("TextLabel")
                                lbl.Name = "Label"
                                lbl.Size = UDim2.new(1, 0, 1, 0)
                                lbl.BackgroundTransparency = 1
                                lbl.Font = Enum.Font.GothamBold
                                lbl.TextSize = 12
                                lbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
                                lbl.TextStrokeTransparency = 0
                                lbl.Parent = bb
                                pcall(function() bb.Parent = GetBillboardContainer() end)
                                TrapBillboards[trap] = bb
                                entry.LastTextAlpha = nil
                            elseif bb.Adornee ~= trap then
                                bb.Adornee = trap
                                bb.StudsOffset = Vector3.zero
                                bb.StudsOffsetWorldSpace = Vector3.new(0, 0.65, 0)
                            end
                            if not bb.Enabled then bb.Enabled = true end
                            if isTextTick or entry.LastTextAlpha ~= tAlpha then
                                entry.LastTextAlpha = tAlpha
                                local lbl = ffc(bb, "Label")
                                if lbl then
                                    if lbl.Text ~= entry.CachedTrapText then lbl.Text = entry.CachedTrapText end
                                    if lbl.TextColor3 ~= (entry.CachedTrapCol or tCol) then lbl.TextColor3 = entry.CachedTrapCol or tCol end
                                    lbl.TextTransparency = 1 - tAlpha
                                    lbl.TextStrokeTransparency = 1 - tAlpha
                                end
                            end
                        end
                    else
                        if TrapBillboards[trap] and TrapBillboards[trap].Enabled then
                            TrapBillboards[trap].Enabled = false
                        end
                        if TrapDrawings[trap] and TrapDrawings[trap].Visible then
                            TrapDrawings[trap].Visible = false
                        end
                    end
                end
            elseif TrapDrawings[trap] and TrapDrawings[trap].Visible then
                TrapDrawings[trap].Visible = false
            end
        end
    end
    if not inLobby and (isTextTick or aBearTraps <= 0.01) then
        for trap, txt in pairs(TrapDrawings) do
            if (aBearTraps <= 0.01 or (isTextTick and not seenTraps[trap])) and txt.Visible then txt.Visible = false end
        end
        for trap, hl in pairs(TrapAuras) do
            if aBearTraps <= 0.01 or (isTextTick and not seenTraps[trap]) then
                if hl.Enabled then hl.Enabled = false end
                if not trap or not trap.Parent then
                    pcall(_P.D, hl)
                    TrapAuras[trap] = nil
                    ESP_Alpha[trap] = nil
                end
            end
        end
        for trap, bb in pairs(TrapBillboards) do
            if aBearTraps <= 0.01 or (isTextTick and not seenTraps[trap]) then
                if bb.Enabled then bb.Enabled = false end
                if not trap or not trap.Parent then
                    pcall(_P.D, bb)
                    TrapBillboards[trap] = nil
                    ESP_Alpha[trap] = nil
                end
            end
        end
    end
    if isTextTick then table.clear(seenZombies) end
    if not inLobby and aZombies > 0.01 then
        local chamsFolder = GetChamsContainer()
        if (nowClock - lastZombieScanTime > 0.35) or not cachedZombies then
            lastZombieScanTime = nowClock
            local list = {}
            local seen = {}
            local function addZombieEntry(z)
                if not z or not z.Parent or seen[z] or not isA(z, "Model") then return end
                if Players:GetPlayerFromCharacter(z) then return end
                local is049 = CachedCollectionService:HasTag(z, "049-2") or getAttr(z, "CorpseCreated0492") == true or getAttr(z, "SpawnDelay") ~= nil
                if not is049 then return end
                local hum = ffcWhichIsA(z, "Humanoid")
                if not hum or hum.Health <= 0 then return end
                local r = ffc(z, "HumanoidRootPart") or ffc(z, "Torso") or z.PrimaryPart or ffcWhichIsA(z, "BasePart")
                if r and r.Parent then
                    seen[z] = true
                    table.insert(list, {
                        Model = z,
                        Root = r,
                        Humanoid = hum
                    })
                end
            end
            for _, z in ipairs(CachedCollectionService:GetTagged("049-2")) do
                addZombieEntry(z)
            end
            for _, z in ipairs(CachedCollectionService:GetTagged("FootstepCharacter")) do
                addZombieEntry(z)
            end
            if #list == 0 and _P.HasQD and (nowClock - lastZombieMapScanTime) >= 4.0 then
                local mapFolder = ffc(Workspace, "Map")
                if mapFolder then
                    lastZombieMapScanTime = nowClock
                    for _, hum in ipairs(_P.Q(mapFolder, "Humanoid")) do
                        if isA(hum, "Humanoid") and hum.Parent and isA(hum.Parent, "Model") then
                            addZombieEntry(hum.Parent)
                        end
                    end
                end
            end
            cachedZombies = list
        end
        local maxDist = Config.ZombieMaxDist or 1000
        for _, entry in ipairs(cachedZombies or {}) do
            local zModel = entry.Model
            local root = entry.Root
            local hum = entry.Humanoid
            if zModel and zModel.Parent and root and root.Parent and hum and hum.Health > 0 then
                if isTextTick then seenZombies[zModel] = true end
                local zPos = root.Position
                local dist = m_floor((myPos - zPos).Magnitude)
                local isRagdolled = (getAttr(zModel, "Ragdolled") == true) and not CachedCollectionService:HasTag(zModel, "049-2")
                local isZombieStunned = (getAttr(zModel, "IsStunned") == true) or (getAttr(zModel, "Stunned") == true)
                if isRagdolled then
                    local hl = ZombieAuras[zModel]
                    if hl and hl.Enabled then hl.Enabled = false end
                    local txt = ZombieDrawings[zModel]
                    if txt and txt.Visible then txt.Visible = false end
                else
                    local zCol = isZombieStunned and Color3.fromRGB(150, 155, 175) or (Config.Color_Zombies or Color3.fromRGB(165, 90, 255))
                    local showZChams = (Config.ESP_ZombieChams == true) or (Config.ESP_ZombieChams == nil and Config.ESP_Zombies == true)
                    local showZName = (Config.ESP_ZombieNames == true) or (Config.ESP_ZombieNames == nil and Config.ESP_Zombies == true)
                    local showZDist = (Config.ESP_ZombieDistance == true) or (Config.ESP_ZombieDistance == nil and Config.ESP_Zombies == true)
                if isTextTick or entry.LastAlpha ~= aZombies then
                    entry.LastAlpha = aZombies
                    local hl = ZombieAuras[zModel]
                    if dist <= maxDist and showZChams then
                        if not hl or not hl.Parent then
                            if canSpawnEsp() then
                                hl = Instance.new("Highlight")
                                hl.Name = "Nexara_ZombieAura"
                                hl.FillColor = zCol
                                hl.OutlineColor = zCol
                                hl.FillTransparency = 1
                                hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                                hl.Adornee = zModel
                                pcall(function() hl.Parent = chamsFolder end)
                                ZombieAuras[zModel] = hl
                            end
                        else
                            if hl.Adornee ~= zModel then hl.Adornee = zModel end
                            if hl.FillColor ~= zCol or hl.OutlineColor ~= zCol then
                                hl.FillColor = zCol
                                hl.OutlineColor = zCol
                            end
                        end
                        if hl then
                            if hl.FillTransparency ~= 1 then hl.FillTransparency = 1 end
                            hl.OutlineTransparency = 1 - aZombies
                            if not hl.Enabled then hl.Enabled = true end
                        else
                            entry.LastAlpha = nil
                        end
                    elseif hl and hl.Enabled then
                        hl.Enabled = false
                    end
                end
                local txt = ZombieDrawings[zModel]
                if not txt then
                    txt = Nexara._Skel.SafeDrawingNew("Text")
                    txt.Size = 13
                    txt.Center = true
                    txt.Outline = true
                    txt.OutlineColor = Color3.fromRGB(0, 0, 0)
                    ZombieDrawings[zModel] = txt
                end
                if dist <= maxDist and (showZName or showZDist) then
                    local zHead = ffc(zModel, "Head")
                    local zAnchor = (zHead and isA(zHead, "BasePart")) and (zHead.Position + Vector3.new(0, 0.55, 0)) or (zPos + Vector3.new(0, 1.75, 0))
                    local sPos, onScreen = wtvp(Camera, zAnchor)
                    if onScreen and sPos.Z > 0 and not IsInMenu(sPos.X, sPos.Y) then
                        if isTextTick or txt.Text == "" then
                            local parts = {}
                            if showZName then table.insert(parts, isZombieStunned and "[ZOMBIE - STUNNED]" or (isRagdolled and "[ZOMBIE - RISING]" or "[ZOMBIE]")) end
                            if showZDist then table.insert(parts, s_format("(%dm)", dist)) end
                            local zText = table.concat(parts, " ")
                            if txt.Text ~= zText then txt.Text = zText end
                            if txt.Color ~= zCol then txt.Color = zCol end
                        end
                        local textH = (txt.TextBounds and txt.TextBounds.Y > 0) and txt.TextBounds.Y or (txt.Size or 12)
                        txt.Position = v2_new(m_floor(sPos.X), m_floor(sPos.Y - textH - 2))
                        txt.Transparency = aZombies
                        if not txt.Visible then txt.Visible = true end
                    elseif txt.Visible then
                        txt.Visible = false
                    end
                elseif txt.Visible then
                    txt.Visible = false
                end
                end
            end
        end
    end
    if not inLobby and (isTextTick or aZombies <= 0.01) then
        for zModel, txt in pairs(ZombieDrawings) do
            if (aZombies <= 0.01 or (isTextTick and not seenZombies[zModel])) and txt.Visible then txt.Visible = false end
        end
        for zModel, hl in pairs(ZombieAuras) do
            if aZombies <= 0.01 or (isTextTick and not seenZombies[zModel]) then
                if hl.Enabled then hl.Enabled = false end
                if not zModel or not zModel.Parent then
                    pcall(_P.D, hl)
                    ZombieAuras[zModel] = nil
                end
            end
        end
    end
end)
return LPH_NO_VIRTUALIZE(function(dtArg)
    pcall(RenderESPCore, dtArg)
end)
end)()
return RenderESP
