local LPH_NO_VIRTUALIZE = LPH_NO_VIRTUALIZE or function(...) return ... end
;(function()

    local veilGui, veilHudCard, veilHudScale, veilHudStroke, veilHudHdr, veilHudStatusLbl, veilHudCount, veilHudVpf
    local veilVpfSpear, veilVpfWall, veilVpfWallEdge, veilVpfAura
    local veilWarnWrap, veilWarnAccent, veilWarnLbl
    local veilImpactDot, veilWallDot, veilWarnOriginDot
    local veilLines = {}
    local veilWarnGlowSegs = {}
    local veilWarnCoreSegs = {}
    local veilRingSegs = {}
    local veilInnerRingSegs = {}
    local veilBars = {}
    local veilHudVisTarget = false
    local veilHudFadeTok = 0
    local veilHudFadeTweens = {}
    local veilPreviewUntil = 0
    local veilPreviewStart = 0
    local veilChargeStartClock = nil
    local veilRayParams = nil

    local VEIL_GRAV = Vector3.new(0, -98.0999984741211, 0)
    local MAX_TRAJ_SEGS = 28
    local WARN_RAY_SEGS = 18
    local RING_SEGS = 18
    local INNER_RING_SEGS = 12
    local COL_IDLE = Color3.fromRGB(110, 116, 134)
    local COL_STAGE1 = Color3.fromRGB(115, 220, 255)
    local COL_STAGE2 = Color3.fromRGB(245, 190, 92)
    local COL_STAGE3 = Color3.fromRGB(245, 88, 128)
    local COL_DANGER = Color3.fromRGB(245, 72, 92)

    local function populateVeilSpearViewport(vpf)
        for _, c in ipairs(vpf:GetChildren()) do c:Destroy() end
        veilVpfSpear, veilVpfWall, veilVpfWallEdge, veilVpfAura = nil, nil, nil, nil

        local cam = Instance.new("Camera")
        cam.FieldOfView = 34
        cam.CFrame = CFrame.lookAt(Vector3.new(0.35, 0.25, 7.6), Vector3.new(0.35, 0, 0))
        cam.Parent = vpf
        vpf.CurrentCamera = cam

        local wm = Instance.new("WorldModel")
        wm.Parent = vpf

        local spearPart = nil
        pcall(function()
            local mods = ReplicatedStorage:FindFirstChild("Modules")
            local spec = mods and mods:FindFirstChild("Spectate")
            local dresser = spec and spec:FindFirstChild("KillerSkinDresser")
            local weps = dresser and dresser:FindFirstChild("VeilPreviewWeapons")
            local def = weps and weps:FindFirstChild("DefaultSkin")
            local spModel = def and def:FindFirstChild("Spear")
            local srcMesh = spModel and spModel:FindFirstChild("Spear", true)
            if srcMesh and srcMesh:IsA("BasePart") then
                local clone = srcMesh:Clone()
                for _, ch in ipairs(clone:GetChildren()) do
                    if ch:IsA("JointInstance") or ch:IsA("WeldConstraint") or ch:IsA("Script") or ch:IsA("LocalScript") then
                        ch:Destroy()
                    end
                end
                clone.Anchored = true
                clone.CanCollide = false
                clone.CanQuery = false
                clone.CanTouch = false
                clone.Transparency = 0
                clone.CFrame = CFrame.new(-0.35, 0, 0) * CFrame.Angles(0, 0, -math.rad(90))
                clone.Parent = wm
                spearPart = clone
            end
        end)
        if not spearPart then
            local fallback = Instance.new("Part")
            fallback.Size = Vector3.new(0.22, 6.8, 0.22)
            fallback.Material = Enum.Material.Metal
            fallback.Color = Color3.fromRGB(200, 210, 225)
            fallback.Anchored = true
            fallback.CFrame = CFrame.new(-0.35, 0, 0) * CFrame.Angles(0, 0, -math.rad(90))
            fallback.Parent = wm
            spearPart = fallback
        end
        veilVpfSpear = spearPart

        local aura = Instance.new("Part")
        aura.Shape = Enum.PartType.Ball
        aura.Size = Vector3.new(1.1, 1.1, 1.1)
        aura.Material = Enum.Material.Neon
        aura.Color = COL_STAGE2
        aura.Transparency = 1
        aura.Anchored = true
        aura.CFrame = CFrame.new(2.75, 0, 0)
        aura.Parent = wm
        veilVpfAura = aura

        local wall = Instance.new("Part")
        wall.Size = Vector3.new(0.22, 2.55, 2.3)
        wall.Material = Enum.Material.ForceField
        wall.Color = COL_STAGE3
        wall.Transparency = 1
        wall.Anchored = true
        wall.CFrame = CFrame.new(4.15, 0, 0) * CFrame.Angles(0, math.rad(-14), 0)
        wall.Parent = wm
        veilVpfWall = wall

        local wallEdge = Instance.new("Part")
        wallEdge.Size = Vector3.new(0.08, 2.55, 0.14)
        wallEdge.Material = Enum.Material.Neon
        wallEdge.Color = COL_STAGE3
        wallEdge.Transparency = 1
        wallEdge.Anchored = true
        wallEdge.CFrame = CFrame.new(4.02, 0, 1.12) * CFrame.Angles(0, math.rad(-14), 0)
        wallEdge.Parent = wm
        veilVpfWallEdge = wallEdge
    end

    local function ensureVeilAssistUI()
        if veilGui and veilGui.Parent and veilHudCard and veilHudCard.Parent then return true end
        local ok = pcall(function()
            local parentGui = safeGetHui()
            local existing = parentGui:FindFirstChild("Nexara_VeilAssistGui")
            if existing then existing:Destroy() end

            local sg = Instance.new("ScreenGui")
            sg.Name = "Nexara_VeilAssistGui"
            sg.AutoLocalize = false
            sg.ResetOnSpawn = false
            sg.IgnoreGuiInset = true
            sg.DisplayOrder = 94
            sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
            sg.Parent = parentGui
            veilGui = sg

            table.clear(veilLines)
            for i = 1, MAX_TRAJ_SEGS do
                local ln = Instance.new("Frame")
                ln.Name = "VeilSeg_" .. i
                ln.AnchorPoint = Vector2.new(0.5, 0.5)
                ln.BorderSizePixel = 0
                ln.Visible = false
                ln.ZIndex = 20
                ln.Parent = sg
                Instance.new("UICorner", ln).CornerRadius = UDim.new(1, 0)
                veilLines[i] = ln
            end

            table.clear(veilWarnGlowSegs)
            table.clear(veilWarnCoreSegs)
            for i = 1, WARN_RAY_SEGS do
                local gl = Instance.new("Frame")
                gl.Name = "VeilWarnGlow_" .. i
                gl.AnchorPoint = Vector2.new(0.5, 0.5)
                gl.BorderSizePixel = 0
                gl.Visible = false
                gl.ZIndex = 23
                gl.Parent = sg
                Instance.new("UICorner", gl).CornerRadius = UDim.new(1, 0)
                veilWarnGlowSegs[i] = gl

                local cr = Instance.new("Frame")
                cr.Name = "VeilWarnCore_" .. i
                cr.AnchorPoint = Vector2.new(0.5, 0.5)
                cr.BorderSizePixel = 0
                cr.Visible = false
                cr.ZIndex = 24
                cr.Parent = sg
                Instance.new("UICorner", cr).CornerRadius = UDim.new(1, 0)
                veilWarnCoreSegs[i] = cr
            end

            table.clear(veilRingSegs)
            for i = 1, RING_SEGS do
                local rg = Instance.new("Frame")
                rg.Name = "VeilRing_" .. i
                rg.AnchorPoint = Vector2.new(0.5, 0.5)
                rg.BorderSizePixel = 0
                rg.Visible = false
                rg.ZIndex = 21
                rg.Parent = sg
                Instance.new("UICorner", rg).CornerRadius = UDim.new(1, 0)
                veilRingSegs[i] = rg
            end

            table.clear(veilInnerRingSegs)
            for i = 1, INNER_RING_SEGS do
                local ig = Instance.new("Frame")
                ig.Name = "VeilInnerRing_" .. i
                ig.AnchorPoint = Vector2.new(0.5, 0.5)
                ig.BorderSizePixel = 0
                ig.Visible = false
                ig.ZIndex = 21
                ig.Parent = sg
                Instance.new("UICorner", ig).CornerRadius = UDim.new(1, 0)
                veilInnerRingSegs[i] = ig
            end

            local function makeMarkerRing(name, sz)
                local f = Instance.new("Frame")
                f.Name = name
                f.AnchorPoint = Vector2.new(0.5, 0.5)
                f.Size = UDim2.fromOffset(sz, sz)
                f.BackgroundTransparency = 0.72
                f.BorderSizePixel = 0
                f.Visible = false
                f.ZIndex = 22
                f.Parent = sg
                Instance.new("UICorner", f).CornerRadius = UDim.new(1, 0)
                local st = Instance.new("UIStroke", f)
                st.Thickness = 1.6
                return f, st
            end
            veilImpactDot = select(1, makeMarkerRing("VeilImpactDot", 10))
            veilWallDot = select(1, makeMarkerRing("VeilWallDot", 12))
            veilWarnOriginDot = select(1, makeMarkerRing("VeilWarnOriginDot", 14))
            veilWarnOriginDot.ZIndex = 25
            veilWallDot.Rotation = 45
            local wCorner = veilWallDot:FindFirstChildOfClass("UICorner")
            if wCorner then wCorner.CornerRadius = UDim.new(0, 2) end

            local warnIsCanvas = not (_G.Nexara_IsMobileDevice and _G.Nexara_IsMobileDevice() == true)
            local warnWrap = Instance.new(warnIsCanvas and "CanvasGroup" or "Frame")
            warnWrap.Name = "VeilTargetWarn"
            warnWrap.AnchorPoint = Vector2.new(0.5, 0.5)
            warnWrap.Position = UDim2.new(0.5, 0, 0.34, 0)
            warnWrap.Size = UDim2.fromOffset(224, 26)
            warnWrap.BackgroundColor3 = Color3.fromRGB(12, 13, 18)
            warnWrap.BackgroundTransparency = 0.28
            if warnIsCanvas then warnWrap.GroupTransparency = 1 end
            warnWrap.BorderSizePixel = 0
            warnWrap.Visible = false
            warnWrap.ZIndex = 35
            warnWrap.Parent = sg
            Instance.new("UICorner", warnWrap).CornerRadius = UDim.new(0, 4)

            local wAccent = Instance.new("Frame", warnWrap)
            wAccent.Size = UDim2.new(0, 2, 1, -8)
            wAccent.Position = UDim2.new(0, 7, 0.5, 0)
            wAccent.AnchorPoint = Vector2.new(0, 0.5)
            wAccent.BackgroundColor3 = COL_DANGER
            wAccent.BorderSizePixel = 0
            Instance.new("UICorner", wAccent).CornerRadius = UDim.new(1, 0)

            local wLbl = Instance.new("TextLabel", warnWrap)
            wLbl.Size = UDim2.new(1, -20, 1, 0)
            wLbl.Position = UDim2.fromOffset(15, 0)
            wLbl.BackgroundTransparency = 1
            wLbl.Font = Enum.Font.GothamMedium
            wLbl.TextSize = 11.5
            wLbl.TextColor3 = Color3.fromRGB(242, 244, 250)
            wLbl.TextXAlignment = Enum.TextXAlignment.Left
            wLbl.Text = "VEIL AIMING"
            wLbl.ZIndex = 36
            veilWarnWrap, veilWarnAccent, veilWarnLbl = warnWrap, wAccent, wLbl

            local isMobVeil = (Config.PlatformMode == "Mobile") or (_G.Nexara_IsMobileDevice and _G.Nexara_IsMobileDevice() == true)
            local card = Instance.new("Frame")
            card.Name = "VeilStatusCard"
            card.AnchorPoint = isMobVeil and Vector2.new(1, 0) or Vector2.new(1, 0.5)
            card.Position = isMobVeil and UDim2.new(1, -16, 0, 56) or UDim2.new(1, -22, 0.5, -20)
            card.Size = UDim2.fromOffset(232, 90)
            card.BackgroundColor3 = Color3.fromRGB(13, 14, 19)
            card.BackgroundTransparency = 1
            card.BorderSizePixel = 0
            card.Visible = false
            card.Active = true
            card.ZIndex = 30
            card.Parent = sg
            Instance.new("UICorner", card).CornerRadius = UDim.new(0, 7)
            local cStroke = Instance.new("UIStroke", card)
            cStroke.Color = Color3.fromRGB(255, 255, 255)
            cStroke.Transparency = 1
            cStroke.Thickness = 1
            local cScale = Instance.new("UIScale", card)
            cScale.Scale = (math.clamp(tonumber(Config.Alert_VeilStatusScale) or 100, 50, 150) / 100) * (isMobVeil and 0.78 or 1.0)
            veilHudCard, veilHudScale, veilHudStroke = card, cScale, cStroke

            local dragging, dragInput, dragStart, startPos = false, nil, nil, nil
            card.InputBegan:Connect(function(inp)
                if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                    dragging = true
                    dragInput = (inp.UserInputType == Enum.UserInputType.Touch) and inp or nil
                    dragStart = inp.Position
                    startPos = card.Position
                    inp.Changed:Connect(function()
                        if inp.UserInputState == Enum.UserInputState.End or inp.UserInputState == Enum.UserInputState.Cancel then
                            dragging = false
                            dragInput = nil
                        end
                    end)
                end
            end)
            card.InputChanged:Connect(function(inp)
                if inp.UserInputType == Enum.UserInputType.MouseMovement then
                    dragInput = inp
                end
            end)
            table.insert(ScriptConnections, UserInputService.InputChanged:Connect(function(inp)
                if not dragging or not card or not card.Parent then return end
                if inp.UserInputType == Enum.UserInputType.Touch then
                    if dragInput and inp ~= dragInput then return end
                elseif inp.UserInputType ~= Enum.UserInputType.MouseMovement then
                    return
                end
                local d = inp.Position - dragStart
                card.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
            end))
            table.insert(ScriptConnections, UserInputService.InputEnded:Connect(function(inp)
                if not dragging then return end
                if inp.UserInputType == Enum.UserInputType.Touch then
                    if dragInput and inp ~= dragInput then return end
                elseif inp.UserInputType ~= Enum.UserInputType.MouseButton1 then
                    return
                end
                dragging = false
                dragInput = nil
            end))

            local hdr = Instance.new("TextLabel", card)
            hdr.Position = UDim2.fromOffset(10, 6)
            hdr.Size = UDim2.fromOffset(48, 15)
            hdr.BackgroundTransparency = 1
            hdr.Font = Enum.Font.GothamMedium
            hdr.TextSize = 11
            hdr.TextColor3 = Color3.fromRGB(232, 236, 245)
            hdr.TextTransparency = 1
            hdr.TextXAlignment = Enum.TextXAlignment.Left
            hdr.Text = "Veil"
            veilHudHdr = hdr

            local cntLbl = Instance.new("TextLabel", card)
            cntLbl.Position = UDim2.fromOffset(38, 6)
            cntLbl.Size = UDim2.fromOffset(36, 15)
            cntLbl.BackgroundTransparency = 1
            cntLbl.Font = Enum.Font.Gotham
            cntLbl.TextSize = 10.5
            cntLbl.TextColor3 = Color3.fromRGB(130, 138, 158)
            cntLbl.TextXAlignment = Enum.TextXAlignment.Left
            cntLbl.Text = "2/2"
            veilHudCount = cntLbl

            local stLbl = Instance.new("TextLabel", card)
            stLbl.AnchorPoint = Vector2.new(1, 0)
            stLbl.Position = UDim2.new(1, -10, 0, 6)
            stLbl.Size = UDim2.fromOffset(110, 15)
            stLbl.BackgroundTransparency = 1
            stLbl.Font = Enum.Font.GothamMedium
            stLbl.TextSize = 10.5
            stLbl.TextColor3 = COL_IDLE
            stLbl.TextXAlignment = Enum.TextXAlignment.Right
            stLbl.Text = "Idle"
            veilHudStatusLbl = stLbl

            local vpf = Instance.new("ViewportFrame", card)
            vpf.Name = "SpearViewport"
            vpf.Position = UDim2.fromOffset(8, 22)
            vpf.Size = UDim2.new(1, -16, 0, 44)
            vpf.BackgroundTransparency = 1
            vpf.BorderSizePixel = 0
            vpf.Ambient = Color3.fromRGB(220, 228, 245)
            vpf.LightColor = Color3.fromRGB(255, 255, 255)
            vpf.LightDirection = Vector3.new(0.15, -0.35, -1)
            vpf.ZIndex = 31
            populateVeilSpearViewport(vpf)
            veilHudVpf = vpf

            table.clear(veilBars)
            local stageDefs = {
                { label = "Spear",  col = COL_STAGE1 },
                { label = "Charge", col = COL_STAGE2 },
                { label = "Pierce", col = COL_STAGE3 },
            }
            for idx, sd in ipairs(stageDefs) do
                local barBg = Instance.new("Frame", card)
                barBg.Position = UDim2.new(0, 10 + (idx - 1) * 72, 1, -18)
                barBg.Size = UDim2.fromOffset(68, 2)
                barBg.BackgroundColor3 = Color3.fromRGB(42, 46, 58)
                barBg.BorderSizePixel = 0
                Instance.new("UICorner", barBg).CornerRadius = UDim.new(1, 0)

                local barFill = Instance.new("Frame", barBg)
                barFill.Size = UDim2.new(0, 0, 1, 0)
                barFill.BackgroundColor3 = sd.col
                barFill.BorderSizePixel = 0
                Instance.new("UICorner", barFill).CornerRadius = UDim.new(1, 0)

                local sTxt = Instance.new("TextLabel", card)
                sTxt.Position = UDim2.new(0, 10 + (idx - 1) * 72, 1, -14)
                sTxt.Size = UDim2.fromOffset(68, 12)
                sTxt.BackgroundTransparency = 1
                sTxt.Font = Enum.Font.Gotham
                sTxt.TextSize = 9
                sTxt.TextColor3 = COL_IDLE
                sTxt.Text = sd.label

                veilBars[idx] = { bg = barBg, fill = barFill, txt = sTxt, col = sd.col }
            end
        end)
        return ok and veilGui ~= nil
    end

    local function getVeilHudBaseScale()
        local isMob = (Config.PlatformMode == "Mobile") or (_G.Nexara_IsMobileDevice and _G.Nexara_IsMobileDevice() == true)
        return (math.clamp(tonumber(Config.Alert_VeilStatusScale) or 100, 50, 150) / 100) * (isMob and 0.78 or 1.0)
    end

    local function fadeVeilCard(show)
        if not veilHudCard or not veilHudCard.Parent then return end
        local want = (show == true)
        if veilHudVisTarget == want and (want == veilHudCard.Visible or not want) then return end
        veilHudVisTarget = want
        veilHudFadeTok = veilHudFadeTok + 1
        local myTok = veilHudFadeTok
        for _, tw in ipairs(veilHudFadeTweens) do pcall(function() tw:Cancel() end) end
        table.clear(veilHudFadeTweens)
        local baseSc = getVeilHudBaseScale()
        local ti = want and TweenInfo.new(0.22, Enum.EasingStyle.Quart, Enum.EasingDirection.Out) or TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
        local function tw(inst, props)
            if not inst then return end
            local t = TweenService:Create(inst, ti, props)
            table.insert(veilHudFadeTweens, t)
            t:Play()
        end
        if want then
            if not veilHudCard.Visible then
                veilHudCard.BackgroundTransparency = 1
                if veilHudScale then veilHudScale.Scale = baseSc * 0.90 end
            end
            veilHudCard.Visible = true
            tw(veilHudCard, { BackgroundTransparency = 0.14 })
            if veilHudScale then
                local st = TweenService:Create(veilHudScale, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = baseSc })
                table.insert(veilHudFadeTweens, st); st:Play()
            end
            tw(veilHudHdr, { TextTransparency = 0 })
            tw(veilHudCount, { TextTransparency = 0 })
            tw(veilHudStatusLbl, { TextTransparency = 0 })
            for _, b in ipairs(veilBars) do
                tw(b.bg, { BackgroundTransparency = 0 })
                tw(b.txt, { TextTransparency = 0 })
            end
            task.delay(0.23, function()
                if veilHudFadeTok == myTok then table.clear(veilHudFadeTweens) end
            end)
        else
            if not veilHudCard.Visible then return end
            tw(veilHudCard, { BackgroundTransparency = 1 })
            if veilHudStroke then tw(veilHudStroke, { Transparency = 1 }) end
            if veilHudScale then tw(veilHudScale, { Scale = baseSc * 0.90 }) end
            if veilHudVpf then tw(veilHudVpf, { ImageTransparency = 1 }) end
            tw(veilHudHdr, { TextTransparency = 1 })
            tw(veilHudCount, { TextTransparency = 1 })
            tw(veilHudStatusLbl, { TextTransparency = 1 })
            for _, b in ipairs(veilBars) do
                tw(b.bg, { BackgroundTransparency = 1 })
                tw(b.fill, { BackgroundTransparency = 1 })
                tw(b.txt, { TextTransparency = 1 })
            end
            task.delay(0.19, function()
                if veilHudFadeTok == myTok and not veilHudVisTarget and veilHudCard and veilHudCard.Parent then
                    veilHudCard.Visible = false
                end
            end)
        end
    end

    local veilFadeState = {}
    local function fadeVeilCanvas(cg, show)
        if not cg or not cg.Parent then return end
        local st = veilFadeState[cg]
        if not st then st = { want = false, tok = 0, tw = nil }; veilFadeState[cg] = st end
        local want = (show == true)
        if st.want == want and (want == cg.Visible or not want) then return end
        st.want = want
        st.tok = st.tok + 1
        local myTok = st.tok
        if st.tw then pcall(function() st.tw:Cancel() end); st.tw = nil end
        local isCg = cg:IsA("CanvasGroup")
        if want then
            cg.Visible = true
            if isCg then
                st.tw = TweenService:Create(cg, TweenInfo.new(0.22, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), { GroupTransparency = 0 })
                st.tw:Play()
            end
        else
            if not isCg then cg.Visible = false; return end
            if not cg.Visible then cg.GroupTransparency = 1; return end
            st.tw = TweenService:Create(cg, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { GroupTransparency = 1 })
            st.tw:Play()
            task.delay(0.19, function()
                if st.tok == myTok and not st.want and cg and cg.Parent then
                    cg.Visible = false
                end
            end)
        end
    end

    local veilWasShown = false
    local hideTrajectoryDrawings = LPH_NO_VIRTUALIZE(function()
        if not veilWasShown then return end
        veilWasShown = false
        for i = 1, #veilLines do
            if veilLines[i] and veilLines[i].Visible then veilLines[i].Visible = false end
        end
        for i = 1, #veilWarnGlowSegs do
            if veilWarnGlowSegs[i] and veilWarnGlowSegs[i].Visible then veilWarnGlowSegs[i].Visible = false end
        end
        for i = 1, #veilWarnCoreSegs do
            if veilWarnCoreSegs[i] and veilWarnCoreSegs[i].Visible then veilWarnCoreSegs[i].Visible = false end
        end
        for i = 1, #veilRingSegs do
            if veilRingSegs[i] and veilRingSegs[i].Visible then veilRingSegs[i].Visible = false end
        end
        for i = 1, #veilInnerRingSegs do
            if veilInnerRingSegs[i] and veilInnerRingSegs[i].Visible then veilInnerRingSegs[i].Visible = false end
        end
        if veilImpactDot and veilImpactDot.Visible then veilImpactDot.Visible = false end
        if veilWallDot and veilWallDot.Visible then veilWallDot.Visible = false end
        if veilWarnOriginDot and veilWarnOriginDot.Visible then veilWarnOriginDot.Visible = false end
        if veilWarnWrap then fadeVeilCanvas(veilWarnWrap, false) end
    end)

    local findActiveVeilState = LPH_NO_VIRTUALIZE(function()
        local kChars = (AutoParry and AutoParry.GetKillerCharacters and AutoParry.GetKillerCharacters()) or {}
        local veilChar = nil
        for _, kc in ipairs(kChars) do
            if kc and kc.Parent and kc ~= LocalPlayer.Character then
                local kp = Players:GetPlayerFromCharacter(kc)
                local kAttr = (kp and kp:GetAttribute("SelectedKiller")) or kc:GetAttribute("SelectedKiller")
                if kAttr == "Veil" or kc:GetAttribute("Veil") == true or kc:FindFirstChild("spearmanager") or kc:FindFirstChild("Spear1") or kc:FindFirstChild("Spear2") or kc:GetAttribute("spearmode") ~= nil then
                    veilChar = kc
                    break
                end
            end
        end
        if not veilChar then return nil end

        local hrp = veilChar:FindFirstChild("HumanoidRootPart")
        if not hrp then return nil end
        local isAiming = (veilChar:GetAttribute("spearmode") == true)
        local isHoldingThrow = false
        local isFullyCharged = (veilChar:GetAttribute("EmpoweredSpear") ~= nil and veilChar:GetAttribute("EmpoweredSpear") ~= false)

        local hum = veilChar:FindFirstChildOfClass("Humanoid")
        local animator = hum and hum:FindFirstChildOfClass("Animator")
        local tracks = {}
        if animator then
            pcall(function()
                for _, t in ipairs(animator:GetPlayingAnimationTracks()) do table.insert(tracks, t) end
            end)
        end
        if hum and #tracks == 0 then
            pcall(function()
                for _, t in ipairs(hum:GetPlayingAnimationTracks()) do table.insert(tracks, t) end
            end)
        end
        for _, track in ipairs(tracks) do
            local aName = (track.Animation and track.Animation.Name or ""):lower()
            local aId = (track.Animation and track.Animation.AnimationId or ""):lower()
            if aId:find("138045669415653", 1, true) or aId:find("137688077908355", 1, true) or aName:find("spearlunge.*op") or aName:find("1op", 1, true) or aName:find("2op", 1, true) then
                isFullyCharged = true
                break
            elseif aId:find("92098503722633", 1, true) or aId:find("84093948968516", 1, true) or aName:find("spearlunge", 1, true) then
                isHoldingThrow = true
            end
        end
        if not isFullyCharged then
            for _, spName in ipairs({ "Spear1", "Spear2" }) do
                local sp = veilChar:FindFirstChild(spName)
                local hb = sp and sp:FindFirstChild("Hitbox")
                if hb then
                    for _, pe in ipairs(hb:GetChildren()) do
                        if pe:IsA("ParticleEmitter") and pe.Enabled then
                            isFullyCharged = true
                            break
                        end
                    end
                end
                if isFullyCharged then break end
            end
        end

        local spears = tonumber(veilChar:GetAttribute("Spears"))
        if spears == nil then
            local c = 0
            if veilChar:FindFirstChild("Spear1") then c = c + 1 end
            if veilChar:FindFirstChild("Spear2") then c = c + 1 end
            spears = c > 0 and c or 2
        end

        local activeSpear = nil
        local srvNow = workspace:GetServerTimeNow()
        if AutoParry and AutoParry.VeilSpears then
            for k, s in pairs(AutoParry.VeilSpears) do
                if not s or not s.source or not s.source.Parent or (srvNow - (s.launchTime or srvNow)) > 4.2 then
                    AutoParry.VeilSpears[k] = nil
                elseif s.source == veilChar then
                    activeSpear = s
                    if s.piercing then isFullyCharged = true end
                    break
                end
            end
        end

        local stage = 0
        if isFullyCharged and (isAiming or isHoldingThrow or activeSpear ~= nil) then
            stage = 3
        elseif isHoldingThrow then
            stage = 2
        elseif isAiming or activeSpear ~= nil then
            stage = 1
        end

        local snap = (AutoParry and AutoParry.GetKillerServerState) and AutoParry.GetKillerServerState(veilChar, hrp) or nil
        local hrpLook = (snap and snap.look and snap.look.Magnitude > 0.05) and snap.look.Unit or hrp.CFrame.LookVector
        local head = veilChar:FindFirstChild("Head")
        local aimDir = hrpLook
        if head and head:IsA("BasePart") then
            local hLook = head.CFrame.LookVector
            local hFlat = Vector3.new(hLook.X, 0, hLook.Z)
            local rFlat = Vector3.new(hrpLook.X, 0, hrpLook.Z)
            if hFlat.Magnitude > 0.05 and rFlat.Magnitude > 0.05 and hFlat.Unit:Dot(rFlat.Unit) > 0.55 then
                aimDir = Vector3.new(hrpLook.X, math.clamp(hLook.Y, -0.55, 0.55), hrpLook.Z).Unit
            end
        end
        local originPos = hrp.Position + Vector3.new(0, 1.45, 0) + aimDir * 1.4
        for _, spName in ipairs({ "Spear1", "Spear2" }) do
            local sp = veilChar:FindFirstChild(spName)
            local hb = sp and (sp:FindFirstChild("Hitbox") or (sp:IsA("BasePart") and sp) or (sp:IsA("Model") and sp.PrimaryPart))
            if hb and hb:IsA("BasePart") and hb.Transparency < 0.95 then
                originPos = hb.Position
                break
            end
        end

        return {
            char = veilChar,
            hrp = hrp,
            stage = stage,
            spears = math.clamp(math.floor(spears), 0, 2),
            isPiercing = (stage == 3) or (activeSpear ~= nil and activeSpear.piercing == true),
            activeSpear = activeSpear,
            origin = originPos,
            aimDir = aimDir,
        }
    end)

    local veilRayExcl = {}
    local veilRayFilterClock = 0
    local veilRayBaseCount = 0
    local function refreshVeilRayFilter(nowClk, veilChar, myChar)
        if not veilRayParams then
            veilRayParams = RaycastParams.new()
            veilRayParams.FilterType = Enum.RaycastFilterType.Exclude
            veilRayParams.IgnoreWater = true
        end
        if (nowClk - veilRayFilterClock) >= 0.50 or veilRayBaseCount == 0 then
            veilRayFilterClock = nowClk
            table.clear(veilRayExcl)
            if veilChar then table.insert(veilRayExcl, veilChar) end
            if myChar then table.insert(veilRayExcl, myChar) end
            for _, p in ipairs(Players:GetPlayers()) do
                local ch = p.Character
                if ch and ch ~= veilChar and ch ~= myChar then
                    table.insert(veilRayExcl, ch)
                end
            end
            veilRayBaseCount = #veilRayExcl
            veilRayParams.FilterDescendantsInstances = veilRayExcl
        elseif #veilRayExcl > veilRayBaseCount then
            for i = #veilRayExcl, veilRayBaseCount + 1, -1 do
                veilRayExcl[i] = nil
            end
            veilRayParams.FilterDescendantsInstances = veilRayExcl
        end
    end

    local raycastSolidWall = LPH_NO_VIRTUALIZE(function(p0, p1)
        local delta = p1 - p0
        if delta.Magnitude < 0.05 then return nil end
        local cur = p0
        for _ = 1, 3 do
            local hit = Workspace:Raycast(cur, p1 - cur, veilRayParams)
            if not hit or not hit.Instance then return nil end
            local inst = hit.Instance
            local ign = (inst.Name == "Plant") or (inst ~= Workspace.Terrain and inst.Transparency >= 0.05 and not CollectionService:HasTag(inst, "TrueInvis"))
            if not ign then
                return hit.Position, hit.Normal
            end
            table.insert(veilRayExcl, inst)
            veilRayParams.FilterDescendantsInstances = veilRayExcl
            cur = hit.Position + delta.Unit * 0.02
            if (p1 - cur):Dot(delta) <= 0 then return nil end
        end
        return nil
    end)

    local projectSegmentTo2D = LPH_NO_VIRTUALIZE(function(cam, p0, p1)
        local cf = cam.CFrame
        local lp0 = cf:PointToObjectSpace(p0)
        local lp1 = cf:PointToObjectSpace(p1)

        if lp0.Z >= -0.2 and lp1.Z >= -0.2 then return nil, nil end
        local w0, w1 = p0, p1
        if lp0.Z > -0.2 then
            local alpha = (-0.2 - lp0.Z) / (lp1.Z - lp0.Z)
            w0 = cf:PointToWorldSpace(lp0:Lerp(lp1, alpha))
        elseif lp1.Z > -0.2 then
            local alpha = (-0.2 - lp0.Z) / (lp1.Z - lp0.Z)
            w1 = cf:PointToWorldSpace(lp0:Lerp(lp1, alpha))
        end
        local s0 = cam:WorldToViewportPoint(w0)
        local s1 = cam:WorldToViewportPoint(w1)
        return Vector2.new(s0.X, s0.Y), Vector2.new(s1.X, s1.Y)
    end)

    local draw3DRing = LPH_NO_VIRTUALIZE(function(pool, center, normal, radius, thickness, color, trans, cam)
        local n = (normal and normal.Magnitude > 0.05) and normal.Unit or Vector3.yAxis
        local ref = (math.abs(n.Y) < 0.92) and Vector3.yAxis or Vector3.xAxis
        local rAxis = n:Cross(ref).Unit
        local fAxis = n:Cross(rAxis).Unit
        local count = #pool
        local liftCenter = center + n * 0.08
        local prevPt = liftCenter + rAxis * radius
        for i = 1, count do
            local ang = (i / count) * (math.pi * 2)
            local nextPt = liftCenter + (rAxis * math.cos(ang) + fAxis * math.sin(ang)) * radius
            local a2, b2 = projectSegmentTo2D(cam, prevPt, nextPt)
            local seg = pool[i]
            if a2 and b2 then
                local dx, dy = b2.X - a2.X, b2.Y - a2.Y
                local len = math.sqrt(dx * dx + dy * dy)
                if len >= 0.8 then
                    seg.Size = UDim2.fromOffset(len + 1.5, thickness)
                    seg.Position = UDim2.fromOffset((a2.X + b2.X) * 0.5, (a2.Y + b2.Y) * 0.5)
                    seg.Rotation = math.deg(math.atan2(dy, dx))
                    seg.BackgroundColor3 = color
                    seg.BackgroundTransparency = trans
                    seg.Visible = true
                else
                    seg.Visible = false
                end
            else
                seg.Visible = false
            end
            prevPt = nextPt
        end
    end)

    local trajPts = {}
    local renderVeilTrajectory = LPH_NO_VIRTUALIZE(function(ori, vel, tStart, tDur, isPiercing, veilChar, myChar, myHrp, cam, nowClk)
        veilWasShown = true
        refreshVeilRayFilter(nowClk, veilChar, myChar)
        local g = (AutoParry and AutoParry.SpearMathMod and typeof(AutoParry.SpearMathMod.Gravity) == "Vector3" and AutoParry.SpearMathMod.Gravity) or VEIL_GRAV
        local steps = MAX_TRAJ_SEGS
        local dt = tDur / steps
        table.clear(trajPts)
        local pts = trajPts
        local wallCrossPt = nil
        local endPt = nil
        local endNormal = Vector3.yAxis
        local isAimedAtMe = false
        local hitT, hitPt = nil, nil
        local myPos = myHrp and myHrp.Position or nil

        local prevT = tStart
        local prevP = ori + vel * tStart + g * (0.5 * tStart * tStart)
        pts[1] = prevP
        for s = 1, steps do
            local curT = tStart + dt * s
            local curP = ori + vel * curT + g * (0.5 * curT * curT)
            local wallHit, wallNorm = raycastSolidWall(prevP, curP)
            if wallHit then
                local isFloor = (wallNorm ~= nil and wallNorm.Y >= 0.60)
                if (not isPiercing) or isFloor then
                    table.insert(pts, wallHit)
                    endPt = wallHit
                    endNormal = wallNorm or Vector3.yAxis
                    break
                elseif not wallCrossPt then
                    wallCrossPt = wallHit
                end
            end
            if myPos and not isAimedAtMe then
                local seg = curP - prevP
                local segSq = seg.X * seg.X + seg.Z * seg.Z
                local frac = (segSq > 1e-5) and math.clamp(((myPos.X - prevP.X) * seg.X + (myPos.Z - prevP.Z) * seg.Z) / segSq, 0, 1) or 0
                local cPt = prevP + seg * frac
                local dXZ = Vector3.new(cPt.X - myPos.X, 0, cPt.Z - myPos.Z).Magnitude
                if dXZ <= 4.0 and math.abs(cPt.Y - myPos.Y) <= 3.6 then
                    isAimedAtMe = true
                    hitT = prevT + (curT - prevT) * frac
                    hitPt = cPt
                end
            end
            table.insert(pts, curP)
            endPt = curP
            prevP = curP
            prevT = curT
        end

        local pulse = 0.5 + 0.5 * math.sin(nowClk * 10)
        local baseCol = isPiercing and COL_STAGE3 or (isAimedAtMe and COL_DANGER or (Config.Color_VeilTrajectory or COL_STAGE3))
        local accentCol = baseCol:Lerp(Color3.fromRGB(255, 220, 232), 0.35 * pulse)
        local thick = (isPiercing or isAimedAtMe) and 2.6 or 2.0

        local used = 0
        for i = 1, #pts - 1 do
            if i > MAX_TRAJ_SEGS then break end
            local a2, b2 = projectSegmentTo2D(cam, pts[i], pts[i + 1])
            local ln = veilLines[i]
            if a2 and b2 then
                local dx, dy = b2.X - a2.X, b2.Y - a2.Y
                local len = math.sqrt(dx * dx + dy * dy)
                if len >= 1 then
                    local fade = math.clamp((i - 1) / math.max(1, #pts - 1), 0, 1)
                    ln.Size = UDim2.fromOffset(len + 1.5, thick)
                    ln.Position = UDim2.fromOffset((a2.X + b2.X) * 0.5, (a2.Y + b2.Y) * 0.5)
                    ln.Rotation = math.deg(math.atan2(dy, dx))
                    ln.BackgroundColor3 = accentCol
                    ln.BackgroundTransparency = math.clamp(0.06 + fade * 0.36 - (isAimedAtMe and pulse * 0.06 or 0), 0.02, 0.65)
                    ln.Visible = true
                    used = i
                else
                    ln.Visible = false
                end
            else
                ln.Visible = false
            end
        end
        for i = used + 1, MAX_TRAJ_SEGS do
            if veilLines[i] then veilLines[i].Visible = false end
        end

        if endPt then
            local outerRad = isPiercing and 2.85 or 2.45
            local wavePhase = (nowClk * 1.35) % 1
            local innerRad = 0.55 + (outerRad - 0.55) * wavePhase
            draw3DRing(veilRingSegs, endPt, endNormal, outerRad, 2.2, accentCol, 0.12 + 0.14 * (1 - pulse), cam)
            draw3DRing(veilInnerRingSegs, endPt, endNormal, innerRad, 1.5, baseCol:Lerp(Color3.new(1, 1, 1), 0.45), 0.18 + 0.72 * wavePhase, cam)
            if veilImpactDot then
                local ep, onScr = cam:WorldToViewportPoint(endPt + endNormal * 0.08)
                if onScr and ep.Z > 0.2 then
                    veilImpactDot.Position = UDim2.fromOffset(ep.X, ep.Y)
                    veilImpactDot.BackgroundColor3 = accentCol
                    local st = veilImpactDot:FindFirstChildOfClass("UIStroke")
                    if st then st.Color = Color3.fromRGB(255, 225, 236) end
                    veilImpactDot.Visible = true
                else
                    veilImpactDot.Visible = false
                end
            end
        else
            for i = 1, #veilRingSegs do veilRingSegs[i].Visible = false end
            for i = 1, #veilInnerRingSegs do veilInnerRingSegs[i].Visible = false end
            if veilImpactDot then veilImpactDot.Visible = false end
        end

        if wallCrossPt and isPiercing and veilWallDot then
            local wp, onScr = cam:WorldToViewportPoint(wallCrossPt)
            if onScr and wp.Z > 0.2 then
                veilWallDot.Position = UDim2.fromOffset(wp.X, wp.Y)
                veilWallDot.BackgroundColor3 = COL_STAGE3
                local st = veilWallDot:FindFirstChildOfClass("UIStroke")
                if st then st.Color = Color3.fromRGB(255, 220, 232) end
                veilWallDot.Visible = true
            else
                veilWallDot.Visible = false
            end
        elseif veilWallDot then
            veilWallDot.Visible = false
        end

        if isAimedAtMe and myPos and hitT and hitPt then
            local torso = myChar and (myChar:FindFirstChild("UpperTorso") or myChar:FindFirstChild("Torso"))
            local playerAnchor = (torso and torso:IsA("BasePart")) and torso.Position or (myPos + Vector3.new(0, 0.55, 0))
            local anchorDelta = playerAnchor - hitPt
            local warnBase = isPiercing and COL_STAGE3 or COL_DANGER
            local prevW = playerAnchor
            for i = 1, WARN_RAY_SEGS do
                local u = i / WARN_RAY_SEGS
                local tSample = hitT + (tStart - hitT) * u
                local arcP = ori + vel * tSample + g * (0.5 * tSample * tSample)
                local w = (1 - u) * (1 - u)
                local nextW = arcP + anchorDelta * w
                local a2, b2 = projectSegmentTo2D(cam, prevW, nextW)
                local gl = veilWarnGlowSegs[i]
                local cr = veilWarnCoreSegs[i]
                if a2 and b2 and gl and cr then
                    local dx, dy = b2.X - a2.X, b2.Y - a2.Y
                    local len = math.sqrt(dx * dx + dy * dy)
                    if len >= 0.8 then
                        local cx, cy = (a2.X + b2.X) * 0.5, (a2.Y + b2.Y) * 0.5
                        local rot = math.deg(math.atan2(dy, dx))
                        local wave = 0.5 + 0.5 * math.sin(nowClk * 14 - u * 7.5)
                        gl.Size = UDim2.fromOffset(len + 3.0, 7.2 + 2.4 * pulse)
                        gl.Position = UDim2.fromOffset(cx, cy)
                        gl.Rotation = rot
                        gl.BackgroundColor3 = warnBase
                        gl.BackgroundTransparency = math.clamp(0.54 + u * 0.28 - 0.12 * wave, 0.35, 0.90)
                        gl.Visible = true

                        cr.Size = UDim2.fromOffset(len + 1.8, 2.8 + 0.9 * wave)
                        cr.Position = UDim2.fromOffset(cx, cy)
                        cr.Rotation = rot
                        cr.BackgroundColor3 = warnBase:Lerp(Color3.fromRGB(255, 240, 246), 0.42 + 0.48 * wave)
                        cr.BackgroundTransparency = math.clamp(0.02 + u * 0.20, 0.02, 0.40)
                        cr.Visible = true
                    else
                        gl.Visible = false
                        cr.Visible = false
                    end
                else
                    if gl then gl.Visible = false end
                    if cr then cr.Visible = false end
                end
                prevW = nextW
            end
            if veilWarnOriginDot then
                local op, onScr = cam:WorldToViewportPoint(playerAnchor)
                if onScr and op.Z > 0.2 then
                    local sz = math.floor(12 + 4 * pulse + 0.5)
                    veilWarnOriginDot.Size = UDim2.fromOffset(sz, sz)
                    veilWarnOriginDot.Position = UDim2.fromOffset(op.X, op.Y)
                    veilWarnOriginDot.BackgroundColor3 = warnBase:Lerp(Color3.new(1, 1, 1), 0.35)
                    veilWarnOriginDot.BackgroundTransparency = 0.28 + 0.25 * (1 - pulse)
                    local st = veilWarnOriginDot:FindFirstChildOfClass("UIStroke")
                    if st then st.Color = Color3.fromRGB(255, 232, 240); st.Thickness = 2.0 end
                    veilWarnOriginDot.Visible = true
                else
                    veilWarnOriginDot.Visible = false
                end
            end
        else
            for i = 1, #veilWarnGlowSegs do
                if veilWarnGlowSegs[i] and veilWarnGlowSegs[i].Visible then veilWarnGlowSegs[i].Visible = false end
            end
            for i = 1, #veilWarnCoreSegs do
                if veilWarnCoreSegs[i] and veilWarnCoreSegs[i].Visible then veilWarnCoreSegs[i].Visible = false end
            end
            if veilWarnOriginDot and veilWarnOriginDot.Visible then veilWarnOriginDot.Visible = false end
        end

        return isAimedAtMe
    end)

    local updateVeilHudVisuals = LPH_NO_VIRTUALIZE(function(stage, spears, isAimedAtMe, isPreview, nowClk)
        if not veilHudCard then return end
        fadeVeilCard(true)
        if veilHudScale and veilHudScale.Parent and #veilHudFadeTweens == 0 then
            veilHudScale.Scale = getVeilHudBaseScale()
        end
        local lang = Config.UI_Language or "EN"
        local pulse = 0.5 + 0.5 * math.sin(nowClk * 8.5)
        local activeCol = (stage == 3 and COL_STAGE3) or (stage == 2 and COL_STAGE2) or (stage == 1 and COL_STAGE1) or COL_IDLE

        veilHudCount.Text = tostring(spears) .. "/2"
        if stage == 3 then
            veilHudStatusLbl.Text = (lang == "TH" and "ทะลุกำแพง") or (lang == "RU" and "Пробитие стен") or (lang == "PT" and "Perfurar parede") or (lang == "ES" and "Atraviesa muros") or "Wall Pierce"
        elseif stage == 2 then
            veilHudStatusLbl.Text = (lang == "TH" and "กำลังชาร์จ") or (lang == "RU" and "Зарядка") or (lang == "PT" and "Carregando") or (lang == "ES" and "Cargando") or "Charging"
        elseif stage == 1 then
            veilHudStatusLbl.Text = (lang == "TH" and "ถือหอก") or (lang == "RU" and "Удержание") or (lang == "PT" and "Segurando") or (lang == "ES" and "Sosteniendo") or "Holding"
        else
            veilHudStatusLbl.Text = (lang == "TH" and "ปกติ") or (lang == "RU" and "Ожидание") or (lang == "PT" and "Ocioso") or (lang == "ES" and "Inactivo") or "Idle"
        end
        veilHudStatusLbl.TextColor3 = activeCol
        if veilHudStroke then
            veilHudStroke.Color = isAimedAtMe and COL_DANGER or Color3.fromRGB(255, 255, 255)
            veilHudStroke.Transparency = isAimedAtMe and (0.35 + 0.35 * (1 - pulse)) or 0.88
        end

        if veilHudVpf then
            veilHudVpf.ImageTransparency = (stage == 0) and 0.45 or 0.0
            if stage == 3 then
                veilHudVpf.Ambient = Color3.fromRGB(255, 195, 215)
                veilHudVpf.LightColor = Color3.fromRGB(255, 220, 235)
            elseif stage == 2 then
                veilHudVpf.Ambient = Color3.fromRGB(255, 230, 185)
                veilHudVpf.LightColor = Color3.fromRGB(255, 245, 205)
            elseif stage == 1 then
                veilHudVpf.Ambient = Color3.fromRGB(215, 240, 255)
                veilHudVpf.LightColor = Color3.fromRGB(245, 252, 255)
            else
                veilHudVpf.Ambient = Color3.fromRGB(165, 172, 190)
                veilHudVpf.LightColor = Color3.fromRGB(205, 212, 230)
            end
        end
        if veilVpfSpear then
            local xShift = (stage == 3 and (0.05 + 0.16 * pulse)) or (stage == 2 and (-0.45 + math.sin(nowClk * 34) * 0.05)) or (stage == 1 and -0.15 or -0.35)
            local yJit = (stage == 2) and (math.cos(nowClk * 41) * 0.03) or (math.sin(nowClk * 2.4) * 0.04)
            local spin = (stage >= 1) and (math.rad(12) + math.sin(nowClk * 2.2) * math.rad(14)) or math.rad(10)
            veilVpfSpear.CFrame = CFrame.new(xShift, yJit, 0) * CFrame.Angles(spin, 0, -math.rad(90))
        end
        if veilVpfAura then
            if stage == 2 then
                local sc = 0.85 + 0.35 * pulse
                veilVpfAura.Color = COL_STAGE2
                veilVpfAura.Size = Vector3.new(sc, sc, sc)
                veilVpfAura.Transparency = 0.58 + (1 - pulse) * 0.24
                veilVpfAura.CFrame = CFrame.new(2.55, 0, 0)
            elseif stage == 3 then
                local sc = 1.05 + 0.35 * pulse
                veilVpfAura.Color = COL_STAGE3
                veilVpfAura.Size = Vector3.new(sc, sc, sc)
                veilVpfAura.Transparency = 0.50 + (1 - pulse) * 0.22
                veilVpfAura.CFrame = CFrame.new(3.1, 0, 0)
            else
                veilVpfAura.Transparency = 1
            end
        end
        if veilVpfWall and veilVpfWallEdge then
            if stage == 3 then
                veilVpfWall.Transparency = 0.32 + (1 - pulse) * 0.18
                veilVpfWallEdge.Transparency = 0.18 + (1 - pulse) * 0.28
            else
                veilVpfWall.Transparency = 1
                veilVpfWallEdge.Transparency = 1
            end
        end

        for idx, bar in ipairs(veilBars) do
            local active = (stage >= idx) and (stage > 0)
            local isCurrent = (stage == idx)
            bar.fill.Size = active and UDim2.new(1, 0, 1, 0) or UDim2.new(0, 0, 1, 0)
            bar.fill.BackgroundTransparency = isCurrent and 0 or (active and 0.45 or 1)
            bar.txt.TextColor3 = isCurrent and Color3.fromRGB(238, 242, 250) or (active and bar.col:Lerp(COL_IDLE, 0.4) or COL_IDLE)
        end
    end)

    local setVeilWarning = LPH_NO_VIRTUALIZE(function(visible, isPiercing, distM, isPreview, nowClk)
        if not veilWarnWrap then return end
        fadeVeilCanvas(veilWarnWrap, visible)
        if not visible then return end
        local lang = Config.UI_Language or "EN"
        local suffix = isPreview and " (Preview)" or ""
        if isPiercing then
            local lbl = (lang == "TH" and "Veil ทะลุกำแพง") or (lang == "RU" and "Veil Пробитие") or (lang == "PT" and "Veil Perfurar") or (lang == "ES" and "Veil Atraviesa") or "Veil Wall-Pierce"
            veilWarnLbl.Text = lbl .. "  ·  " .. distM .. "m" .. suffix
            veilWarnAccent.BackgroundColor3 = COL_STAGE3
        else
            local lbl = (lang == "TH" and "Veil กำลังเล็ง") or (lang == "RU" and "Veil Целится") or (lang == "PT" and "Veil Mirando") or (lang == "ES" and "Veil Apuntando") or "Veil Aiming"
            veilWarnLbl.Text = lbl .. "  ·  " .. distM .. "m" .. suffix
            veilWarnAccent.BackgroundColor3 = COL_DANGER
        end
        local p = 0.5 + 0.5 * math.sin(nowClk * 10)
        veilWarnAccent.BackgroundTransparency = 0.05 + 0.55 * (1 - p)
    end)

    local stepVeilSurvivorAssist = LPH_NO_VIRTUALIZE(function()
        if not ScriptRunning then return end
        local nowClk = os.clock()
        local inPreview = (nowClk < veilPreviewUntil)
        local wantTraj = (Config.ESP_VeilTrajectory == true)
        local wantHud = (Config.Alert_VeilStatusHUD == true)

        if (not inPreview) and ((not wantTraj and not wantHud) or IsInLobby() or IsCutsceneActive() or IsKiller(LocalPlayer)) then
            hideTrajectoryDrawings()
            if veilHudCard then fadeVeilCard(false) end
            return
        end

        if not ensureVeilAssistUI() then return end
        local cam = Workspace.CurrentCamera
        local myChar = LocalPlayer.Character
        local myHrp = myChar and myChar:FindFirstChild("HumanoidRootPart")
        if not cam then
            hideTrajectoryDrawings()
            return
        end

        if inPreview then
            local elapsed = nowClk - veilPreviewStart
            local stage = (elapsed < 2.6) and 1 or ((elapsed < 5.2) and 2 or 3)
            local isPiercing = (stage == 3)
            local isAimed = (stage == 3)
            updateVeilHudVisuals(stage, 2, isAimed, true, nowClk)
            if myHrp then
                local fwd = Vector3.new(cam.CFrame.LookVector.X, 0, cam.CFrame.LookVector.Z)
                fwd = (fwd.Magnitude > 0.05) and fwd.Unit or Vector3.new(0, 0, -1)
                local right = Vector3.new(-fwd.Z, 0, fwd.X)

                local sampleOri = myHrp.Position + fwd * 28 + right * 7 + Vector3.new(0, 4.5, 0)
                local landTarget = (stage == 3) and (myHrp.Position + Vector3.new(0, 0.4, 0)) or (myHrp.Position + fwd * 6 + Vector3.new(0, -1.5, 0))
                local flightT = (stage == 3 and 0.62) or (stage == 2 and 0.72 or 0.82)
                local initVel = (landTarget - sampleOri - VEIL_GRAV * (0.5 * flightT * flightT)) / flightT
                renderVeilTrajectory(sampleOri, initVel, 0, flightT + 0.15, isPiercing, nil, myChar, myHrp, cam, nowClk)
            end
            setVeilWarning(isAimed, true, 24, true, nowClk)
            return
        end

        local vState = findActiveVeilState()
        if not vState then
            veilChargeStartClock = nil
            hideTrajectoryDrawings()
            if veilHudCard then fadeVeilCard(false) end
            return
        end

        if vState.stage >= 2 then
            if not veilChargeStartClock then veilChargeStartClock = nowClk end
        else
            veilChargeStartClock = nil
        end

        local isAimedAtMe = false
        if wantTraj and (vState.activeSpear ~= nil or vState.stage >= 1) then
            if vState.activeSpear then
                local sp = vState.activeSpear
                local tNow = math.max(0, workspace:GetServerTimeNow() - (sp.launchTime or workspace:GetServerTimeNow()))
                isAimedAtMe = renderVeilTrajectory(sp.origin, sp.vel, tNow, 2.1, sp.piercing, vState.char, myChar, myHrp, cam, nowClk)
            else
                local chargeRatio = veilChargeStartClock and math.clamp((nowClk - veilChargeStartClock) / 1.25, 0, 1) or 0
                local estSpeed = (vState.stage == 3 and 155) or (vState.stage == 2 and (100 + 48 * chargeRatio) or 92)
                isAimedAtMe = renderVeilTrajectory(vState.origin, vState.aimDir * estSpeed, 0, 1.95, vState.isPiercing, vState.char, myChar, myHrp, cam, nowClk)
            end
            local distM = myHrp and math.floor((vState.hrp.Position - myHrp.Position).Magnitude + 0.5) or 0
            setVeilWarning(isAimedAtMe, vState.isPiercing, distM, false, nowClk)
        else
            hideTrajectoryDrawings()
        end

        if wantHud then
            updateVeilHudVisuals(vState.stage, vState.spears, isAimedAtMe, false, nowClk)
        elseif veilHudCard then
            fadeVeilCard(false)
        end
    end)

    Nexara._stepVeilSurvivorAssist = stepVeilSurvivorAssist
    Nexara._hideVeilSurvivorAssist = function()
        veilChargeStartClock = nil
        hideTrajectoryDrawings()
        if veilHudCard then fadeVeilCard(false) end
    end
    Nexara._isVeilPreviewActive = function()
        return os.clock() < veilPreviewUntil
    end

    _G.Nexara_SyncVeilHudScale = function()
        if veilHudScale and veilHudScale.Parent then
            veilHudScale.Scale = getVeilHudBaseScale()
        end
    end
    _G.Nexara_PreviewVeilAssist = function(durSec)
        local dur = math.clamp(tonumber(durSec) or 9.0, 1.0, 20.0)
        veilPreviewStart = os.clock()
        veilPreviewUntil = veilPreviewStart + dur
        if Nexara.SyncOptionalRenderSteps then
            pcall(Nexara.SyncOptionalRenderSteps, IsInLobby())
        end
    end
    _G.Nexara_DestroyVeilAssist = function()
        veilPreviewUntil = 0
        if veilGui then pcall(_P.D, veilGui); veilGui = nil end
        veilHudCard = nil
        veilHudScale = nil
        veilWarnWrap = nil
        veilWarnOriginDot = nil
        table.clear(veilLines)
        table.clear(veilWarnGlowSegs)
        table.clear(veilWarnCoreSegs)
        table.clear(veilRingSegs)
        table.clear(veilInnerRingSegs)
    end
end)()
;(function()

    local rngGui = nil
    local corePool = {}
    local glowPool = {}
    local MAX_SEGS = 44
    local rngRayParams = nil

    local function ensureRngGui()
        if rngGui and rngGui.Parent then return true end
        local ok = pcall(function()
            local parentGui = safeGetHui()
            local old = parentGui:FindFirstChild("Nexara_KillerRangeGui")
            if old then old:Destroy() end
            local sg = Instance.new("ScreenGui")
            sg.Name = "Nexara_KillerRangeGui"
            sg.AutoLocalize = false
            sg.ResetOnSpawn = false
            sg.IgnoreGuiInset = true
            sg.DisplayOrder = 93
            sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
            sg.Parent = parentGui
            rngGui = sg
            table.clear(corePool)
            table.clear(glowPool)
            for i = 1, MAX_SEGS do
                local g = Instance.new("Frame")
                g.Name = "RngGlow_" .. i
                g.AnchorPoint = Vector2.new(0.5, 0.5)
                g.BorderSizePixel = 0
                g.Visible = false
                g.ZIndex = 18
                g.Parent = sg
                Instance.new("UICorner", g).CornerRadius = UDim.new(1, 0)
                glowPool[i] = g

                local f = Instance.new("Frame")
                f.Name = "RngSeg_" .. i
                f.AnchorPoint = Vector2.new(0.5, 0.5)
                f.BorderSizePixel = 0
                f.Visible = false
                f.ZIndex = 19
                f.Parent = sg
                Instance.new("UICorner", f).CornerRadius = UDim.new(1, 0)
                corePool[i] = f
            end
        end)
        return ok and rngGui ~= nil
    end

    local rngWasShown = false
    local hideAllRng = LPH_NO_VIRTUALIZE(function()
        if not rngWasShown then return end
        rngWasShown = false
        for i = 1, #corePool do
            if corePool[i] and corePool[i].Visible then corePool[i].Visible = false end
            if glowPool[i] and glowPool[i].Visible then glowPool[i].Visible = false end
        end
    end)

    local projectSeg = LPH_NO_VIRTUALIZE(function(cam, p0, p1)
        local cf = cam.CFrame
        local lp0 = cf:PointToObjectSpace(p0)
        local lp1 = cf:PointToObjectSpace(p1)
        if lp0.Z >= -0.2 and lp1.Z >= -0.2 then return nil, nil end
        local w0, w1 = p0, p1
        if lp0.Z > -0.2 then
            w0 = cf:PointToWorldSpace(lp0:Lerp(lp1, (-0.2 - lp0.Z) / (lp1.Z - lp0.Z)))
        elseif lp1.Z > -0.2 then
            w1 = cf:PointToWorldSpace(lp0:Lerp(lp1, (-0.2 - lp0.Z) / (lp1.Z - lp0.Z)))
        end
        local s0 = cam:WorldToViewportPoint(w0)
        local s1 = cam:WorldToViewportPoint(w1)
        return Vector2.new(s0.X, s0.Y), Vector2.new(s1.X, s1.Y)
    end)

    local rngExcl = {}
    local rngFilterClock = 0
    local cachedGroundY, cachedGroundClk, cachedGroundPos = nil, 0, nil
    local sampleGroundY = LPH_NO_VIRTUALIZE(function(hrpPos, kHum, kChar, nowClk)
        if cachedGroundY and cachedGroundPos and (nowClk - cachedGroundClk) < 0.08 and (hrpPos - cachedGroundPos).Magnitude < 0.45 then
            return cachedGroundY
        end
        local fallbackY = hrpPos.Y - ((kHum and kHum.HipHeight or 2.0) + 0.95)
        if not rngRayParams then
            rngRayParams = RaycastParams.new()
            rngRayParams.FilterType = Enum.RaycastFilterType.Exclude
            rngRayParams.IgnoreWater = true
        end
        if (nowClk - rngFilterClock) >= 0.50 or #rngExcl == 0 then
            rngFilterClock = nowClk
            table.clear(rngExcl)
            for _, p in ipairs(Players:GetPlayers()) do
                if p.Character then table.insert(rngExcl, p.Character) end
            end
            if kChar then table.insert(rngExcl, kChar) end
            rngRayParams.FilterDescendantsInstances = rngExcl
        end
        local hit = Workspace:Raycast(hrpPos + Vector3.new(0, 0.5, 0), Vector3.new(0, -10, 0), rngRayParams)
        cachedGroundY = (hit and hit.Position.Y or fallbackY) + 0.08
        cachedGroundClk = nowClk
        cachedGroundPos = hrpPos
        return cachedGroundY
    end)

    local findKillerForRange = LPH_NO_VIRTUALIZE(function()
        if CurrentKillerPlayer and CurrentKillerPlayer.Parent and CurrentKillerPlayer.Character then
            local c = CurrentKillerPlayer.Character
            local h = c:FindFirstChild("HumanoidRootPart")
            if h then return CurrentKillerPlayer, c, h end
        end
        for _, p in ipairs(Players:GetPlayers()) do
            if IsKiller(p) and p.Character then
                local h = p.Character:FindFirstChild("HumanoidRootPart")
                if h then return p, p.Character, h end
            end
        end
        return nil, nil, nil
    end)

    local RNG_HALF_ANG = math.rad(50)
    local RNG_SIDE_ANGLES = { -RNG_HALF_ANG, RNG_HALF_ANG }
    local RNG_COS_DANGER = math.cos(RNG_HALF_ANG + math.rad(6))
    local rngUsed = 0
    local drawLine3D = LPH_NO_VIRTUALIZE(function(cam, p0, p1, segThick, segCol, segTrans, useGlow, baseCol)
        if rngUsed >= MAX_SEGS then return end
        local a2, b2 = projectSeg(cam, p0, p1)
        if not (a2 and b2) then return end
        local dx, dy = b2.X - a2.X, b2.Y - a2.Y
        local len = math.sqrt(dx * dx + dy * dy)
        if len < 1.0 then return end
        rngUsed = rngUsed + 1
        local cx, cy = (a2.X + b2.X) * 0.5, (a2.Y + b2.Y) * 0.5
        local rot = math.deg(math.atan2(dy, dx))
        local f = corePool[rngUsed]
        f.Size = UDim2.fromOffset(len + 1.2, segThick)
        f.Position = UDim2.fromOffset(cx, cy)
        f.Rotation = rot
        f.BackgroundColor3 = segCol
        f.BackgroundTransparency = segTrans
        f.Visible = true
        local g = glowPool[rngUsed]
        if useGlow and g then
            g.Size = UDim2.fromOffset(len + 3.0, segThick * 2.7)
            g.Position = UDim2.fromOffset(cx, cy)
            g.Rotation = rot
            g.BackgroundColor3 = baseCol
            g.BackgroundTransparency = math.clamp(segTrans + 0.48, 0.45, 0.94)
            g.Visible = true
        elseif g and g.Visible then
            g.Visible = false
        end
    end)

    local stepKillerAttackRange = LPH_NO_VIRTUALIZE(function()
        if not ScriptRunning then return end
        if Config.ESP_KillerAttackRange ~= true or IsInLobby() or IsCutsceneActive() or IsKiller(LocalPlayer) then
            if rngGui then hideAllRng() end
            return
        end
        local cam = Workspace.CurrentCamera
        if not cam then hideAllRng(); return end
        local kPlr, kChar, kHrp = findKillerForRange()
        if not (kChar and kHrp) then
            if rngGui then hideAllRng() end
            return
        end
        local kPos = kHrp.Position
        local camCF = cam.CFrame
        if (kPos - camCF.Position).Magnitude > 95 or camCF:PointToObjectSpace(kPos).Z > 16 then
            if rngGui then hideAllRng() end
            return
        end
        local kHum = kChar:FindFirstChildOfClass("Humanoid")
        if not kHum or kHum.Health <= 0 then
            if rngGui then hideAllRng() end
            return
        end
        if not ensureRngGui() then return end
        rngWasShown = true
        local nowClk = os.clock()

        local snap = (AutoParry and AutoParry.GetKillerServerState) and AutoParry.GetKillerServerState(kChar, kHrp) or nil
        local rawLook = (snap and snap.look and snap.look.Magnitude > 0.05) and snap.look or kHrp.CFrame.LookVector
        local fwd = Vector3.new(rawLook.X, 0, rawLook.Z)
        if fwd.Magnitude < 0.05 then fwd = Vector3.new(0, 0, -1) else fwd = fwd.Unit end
        local right = Vector3.new(-fwd.Z, 0, fwd.X)

        local standR = (AutoParry and AutoParry.GetStandingBladeReach and AutoParry.GetStandingBladeReach(kChar)) or 5.15
        local lungeMult = math.clamp(tonumber(kChar:GetAttribute("lungeboost")) or 1, 0.7, 2.0)
        local outerR = ((AutoParry and AutoParry.GetMaxLungeReach and AutoParry.GetMaxLungeReach(kChar)) or (standR + 3.40)) * lungeMult
        local halfAng = RNG_HALF_ANG

        local gy = sampleGroundY(kPos, kHum, kChar, nowClk)
        local origin = Vector3.new(kPos.X, gy, kPos.Z)

        local inDanger = false
        local myChar = LocalPlayer and LocalPlayer.Character
        local myHrp = myChar and myChar:FindFirstChild("HumanoidRootPart")
        if myHrp and kPlr ~= LocalPlayer then
            local toMe = Vector3.new(myHrp.Position.X - origin.X, 0, myHrp.Position.Z - origin.Z)
            local d = toMe.Magnitude
            if d > 0.1 and d <= (outerR + 0.5) and math.abs(myHrp.Position.Y - kPos.Y) <= 7.0 then
                if (toMe / d):Dot(fwd) >= RNG_COS_DANGER then
                    inDanger = true
                end
            end
        end

        local style = tostring(Config.KillerAttackRange_Style or "Dashed")
        local isDashed = (style == "Dashed")
        local isNeon = (style == "Neon")
        local baseCol = (typeof(Config.Color_KillerAttackRange) == "Color3") and Config.Color_KillerAttackRange or Color3.fromRGB(255, 65, 95)
        local baseThick = math.clamp(tonumber(Config.KillerAttackRange_Thickness) or 2.5, 1, 6)
        local baseAlpha = math.clamp((tonumber(Config.KillerAttackRange_Opacity) or 85) / 100, 0.1, 1.0)
        local pulse = inDanger and (0.5 + 0.5 * math.sin(nowClk * 11)) or 0
        local thick = baseThick * (inDanger and (1.08 + 0.16 * pulse) or 1.0)
        local coreTrans = math.clamp(1 - baseAlpha * (inDanger and (0.95 + 0.05 * pulse) or 1.0), 0.02, 0.92)
        local coreCol = isNeon and baseCol:Lerp(Color3.new(1, 1, 1), 0.45) or baseCol

        rngUsed = 0

        local edgeN = isDashed and 5 or 1
        for sIdx = 1, 2 do
            local sideAng = RNG_SIDE_ANGLES[sIdx]
            local dirS = fwd * math.cos(sideAng) + right * math.sin(sideAng)
            if isDashed then
                for k = 0, edgeN - 1 do
                    local d0 = (k / edgeN) * outerR
                    local d1 = ((k + 0.62) / edgeN) * outerR
                    drawLine3D(cam, origin + dirS * d0, origin + dirS * d1, thick, coreCol, coreTrans, isNeon, baseCol)
                end
            else
                drawLine3D(cam, origin, origin + dirS * outerR, thick, coreCol, coreTrans, isNeon, baseCol)
            end
        end

        local arcN = isDashed and 10 or 14
        for k = 0, arcN - 1 do
            local a0 = -halfAng + (2 * halfAng) * (k / arcN)
            local a1 = -halfAng + (2 * halfAng) * ((k + (isDashed and 0.62 or 1.0)) / arcN)
            drawLine3D(cam, origin + (fwd * math.cos(a0) + right * math.sin(a0)) * outerR, origin + (fwd * math.cos(a1) + right * math.sin(a1)) * outerR, thick, coreCol, coreTrans, isNeon, baseCol)
        end

        local innerN = isDashed and 6 or 8
        local innerTrans = math.clamp(coreTrans + 0.36, 0.25, 0.92)
        local innerThick = math.max(1.0, thick * 0.72)
        for k = 0, innerN - 1 do
            local a0 = -halfAng + (2 * halfAng) * (k / innerN)
            local a1 = -halfAng + (2 * halfAng) * ((k + (isDashed and 0.55 or 1.0)) / innerN)
            drawLine3D(cam, origin + (fwd * math.cos(a0) + right * math.sin(a0)) * standR, origin + (fwd * math.cos(a1) + right * math.sin(a1)) * standR, innerThick, coreCol, innerTrans, false, baseCol)
        end

        for i = rngUsed + 1, MAX_SEGS do
            if corePool[i] and corePool[i].Visible then corePool[i].Visible = false end
            if glowPool[i] and glowPool[i].Visible then glowPool[i].Visible = false end
        end
    end)

    Nexara._stepKillerAttackRange = stepKillerAttackRange
    Nexara._hideKillerAttackRange = hideAllRng
    _G.Nexara_DestroyKillerAttackRange = function()
        if rngGui then pcall(_P.D, rngGui); rngGui = nil end
        table.clear(corePool)
        table.clear(glowPool)
    end
end)()
local RestoreSuppressedHighlights
local function restoreGlobalNamecallHook(forceRestore)
    pcall(function()
        if _G.Nexara_VD_SetNamecallActive then _G.Nexara_VD_SetNamecallActive(false) end
        local genv = (type(getgenv) == "function" and getgenv()) or _G
        if genv then
            genv._Nexara_VD_NamecallActive = false
            genv._Nexara_VD_NamecallDispatcher = nil
        end
        if genv and genv._Nexara_VD_GlobalOrigNamecall and (forceRestore == true or IS_SAFE_EXEC_MODE or not genv._Nexara_VD_GlobalNamecallV11) then
            local restored = false
            if type(_G._Nexara_VD_RestoreNamecallRaw) == "function" then
                restored = _G._Nexara_VD_RestoreNamecallRaw(genv._Nexara_VD_GlobalNamecallMode, genv._Nexara_VD_GlobalOrigNamecall)
            end
            if restored then
                genv._Nexara_VD_GlobalOrigNamecall = nil
                genv._Nexara_VD_GlobalNamecallWrapper = nil
                genv._Nexara_VD_GlobalNamecallInstalled = nil
                genv._Nexara_VD_GlobalNamecallMode = nil
                genv._Nexara_VD_GlobalNamecallV3 = nil
                genv._Nexara_VD_GlobalNamecallV4 = nil
                genv._Nexara_VD_GlobalNamecallV5 = nil
                genv._Nexara_VD_GlobalNamecallV6 = nil
                genv._Nexara_VD_GlobalNamecallV7 = nil
                genv._Nexara_VD_GlobalNamecallV8 = nil
                genv._Nexara_VD_GlobalNamecallV9 = nil
                genv._Nexara_VD_GlobalNamecallV10 = nil
                genv._Nexara_VD_GlobalNamecallV11 = nil
                if type(_G.Nexara_VD_ResetNamecallInstalled) == "function" then
                    pcall(_G.Nexara_VD_ResetNamecallInstalled)
                end
            end
        end
    end)
end
local _unloadInProgress = false
local function UnloadScript(isTeleport)
    if _unloadInProgress then return end
    _unloadInProgress = true
    local tpTeardown = (isTeleport == true)
    if _G.Nexara_FlushAutoSave then pcall(_G.Nexara_FlushAutoSave) end
    ScriptRunning = false
    Nexara._ScriptRunning = false
    restoreGlobalNamecallHook(tpTeardown or (_G.Nexara_IsMobileDevice and _G.Nexara_IsMobileDevice() == true))
    Config.AlwaysFastVault = false
    Config.AutoCrouch_Abyss = false
    Config.AutoDodge_Veil = false
    Config.Surv_FakeBackLook = false
    Config.Surv_Moonwalk = false
    Config.Surv_AntiFallSlow = false
    Config.Surv_DeadHard = false
    Config.Surv_FlashlightLock = false
    Config.RiotShield_RotEnabled = false
    Config.RiotShield_AimEnabled = false
    Config.RiotShield_AutoTP = false
    pcall(RunService.UnbindFromRenderStep, RunService, "Nexara_RiotShieldPre")
    pcall(RunService.UnbindFromRenderStep, RunService, "Nexara_RiotShieldPost")
    pcall(RunService.UnbindFromRenderStep, RunService, "Nexara_DesyncPreRender")
    pcall(RunService.UnbindFromRenderStep, RunService, "Nexara_FakeLagPreRender")
    pcall(RunService.UnbindFromRenderStep, RunService, "Nexara_VeilAssist")
    pcall(RunService.UnbindFromRenderStep, RunService, "Nexara_AttackRange")
    if Nexara and Nexara.RiotShield and Nexara.RiotShield.Cleanup then pcall(Nexara.RiotShield.Cleanup) end
    if AutoParry and AutoParry.StopDeadHard then pcall(AutoParry.StopDeadHard) end
    if AutoParry and AutoParry.DestroyDeadHardButton then pcall(AutoParry.DestroyDeadHardButton) end
    if Nexara and Nexara.CleanupKillerMusic then pcall(Nexara.CleanupKillerMusic) end
    Config.Killer_LungeLock = false
    Config.Killer_FastVault = false
    Config.Killer_BrutalStrength = false
    Config.Killer_Excitement = false
    Config.Killer_SpeedEnabled = false
    Config.Killer_AntiBlind = false
    Config.Killer_AntiStunPallet = false
    Config.Abyss_AimLock = false
    Config.Surv_VaultSpeedEnabled = false
    Config.Surv_QuickRecovery = false
    Config.Surv_PerfectLanding = false
    Config.Surv_Flowstate = false
    Config.Surv_SnakeStep = false
    Config.Surv_Hyperactive = false
    Config.Surv_ConstSpeedEnabled = false
    Config.Surv_NoTurnSlow = false
    Config.Surv_WalkWhileKnocked = false
    Config.Surv_Desync = false
    _G.Nexara_DesyncActive = false
    if Nexara and Nexara.SyncDesync then pcall(Nexara.SyncDesync) end
    Config.FakeLag_Enabled = false
    _G.Nexara_FakeLagActive = false
    _G.Nexara_FakeLagChoking = false
    _G.Nexara_FakeLagDelayedCF = nil
    if Nexara and Nexara.SyncFakeLag then pcall(Nexara.SyncFakeLag) end
    Config.Invisible = false
    _G.Nexara_InvisActive = false
    if Nexara and Nexara.SyncInvisible then pcall(Nexara.SyncInvisible) end
    if Nexara and Nexara.SyncKillerFastVault then pcall(Nexara.SyncKillerFastVault) end
    if Nexara and Nexara.SyncKillerBrutalStrength then pcall(Nexara.SyncKillerBrutalStrength) end
    if Nexara and Nexara.SyncKillerExcitement then pcall(Nexara.SyncKillerExcitement) end
    if Nexara and Nexara.SyncKillerSpeedBoost then pcall(Nexara.SyncKillerSpeedBoost) end
    if Nexara and Nexara.SyncKillerAntiBlind then pcall(Nexara.SyncKillerAntiBlind) end
    if Nexara and Nexara.SyncKillerAntiStunPallet then pcall(Nexara.SyncKillerAntiStunPallet) end
    if Nexara and Nexara.SyncSurvVaultSpeed then pcall(Nexara.SyncSurvVaultSpeed) end
    if Nexara and Nexara.StopQuickRecovery then pcall(Nexara.StopQuickRecovery) end
    if Nexara and Nexara.SyncConstSpeed then pcall(Nexara.SyncConstSpeed) end
    if Nexara and Nexara.SyncNoTurnSlow then pcall(Nexara.SyncNoTurnSlow) end
    if Nexara and Nexara.SyncWalkWhileKnocked then pcall(Nexara.SyncWalkWhileKnocked) end
    if Nexara and Nexara.SyncPerfectLanding then pcall(Nexara.SyncPerfectLanding) end
    if Nexara and Nexara.SyncFlowstate then pcall(Nexara.SyncFlowstate) end
    if Nexara and Nexara.SyncSnakeStep then pcall(Nexara.SyncSnakeStep) end
    if Nexara and Nexara.SyncHyperactive then pcall(Nexara.SyncHyperactive) end
    if TofCombat and TofCombat.ClearFlashlightLock then pcall(TofCombat.ClearFlashlightLock) end
    _G.__Nexara_AlwaysFastVault = false
    _G.Nexara_StopAbyssAutoCrouch = nil
    _G.Nexara_StopVeilAutoDodge = nil
    if AutoParry and AutoParry.StopAbyssAutoCrouch then pcall(AutoParry.StopAbyssAutoCrouch) end
    if AutoParry and AutoParry.StopVeilAutoDodge then pcall(AutoParry.StopVeilAutoDodge) end
    if AutoParry and AutoParry.StopSurvFakeLook then pcall(AutoParry.StopSurvFakeLook) end
    if AutoParry and AutoParry.StopSurvMoonwalk then pcall(AutoParry.StopSurvMoonwalk) end
    if AutoParry and AutoParry.SyncAntiFallSlow then pcall(AutoParry.SyncAntiFallSlow) end
    _G.Nexara_UpdateKeybindsHUD = nil

    if not tpTeardown then
        if StreamerManager and StreamerManager.SetEnabled then pcall(StreamerManager.SetEnabled, false) end
        if StreamerManager and StreamerManager.SetBlurName then pcall(StreamerManager.SetBlurName, false) end
        if Nexara and Nexara.AvatarManager and Nexara.AvatarManager.Cleanup then pcall(Nexara.AvatarManager.Cleanup) end
        if Nexara and Nexara.CleanupKillerSkins then pcall(Nexara.CleanupKillerSkins) end
    if Nexara and Nexara.CleanupKillerAutoFarm then pcall(Nexara.CleanupKillerAutoFarm) end
    end
    _G.Nexara_AvatarManager = nil
    _G.Nexara_SetBlurName = nil
    _G.Nexara_SetPlatformMode = nil
    _G.Nexara_SetPlatformMode_InvisHooked = nil
    if AutoParry and AutoParry.Cleanup then pcall(AutoParry.Cleanup) end
    if CleanupPlayerCooldownHooks then pcall(CleanupPlayerCooldownHooks) end
    if clearMatchResultsConns then pcall(clearMatchResultsConns) end
    if RestoreSuppressedHighlights then pcall(RestoreSuppressedHighlights) end
    pcall(RunService.UnbindFromRenderStep, RunService, "NexaraESP_Render")
    Config.CustomCam_Enabled = false
    pcall(RunService.UnbindFromRenderStep, RunService, "Nexara_StretchRestore")
    pcall(RunService.UnbindFromRenderStep, RunService, "Nexara_CustomCamRestore")
    pcall(RunService.UnbindFromRenderStep, RunService, "Nexara_CustomCamApply")
    pcall(RunService.UnbindFromRenderStep, RunService, "Nexara_MouseUnlock")
    pcall(RunService.UnbindFromRenderStep, RunService, "Nexara_AutoSkillCheck")
    if Nexara.RestoreCameraStretch then pcall(Nexara.RestoreCameraStretch) end
    if Nexara.ResetCustomCamera then pcall(Nexara.ResetCustomCamera) end
    if modalUnlockBtn then
        pcall(_P.D, modalUnlockBtn)
    end
    if CameraHooks then
        pcall(function()
            if CameraHooks.SyncMenuCursorState then CameraHooks.SyncMenuCursorState(false) end
            if CameraHooks.cameraUtils and CameraHooks.cameraUtils._nexara_hooked then
                if CameraHooks.origSetMouseBehavior then CameraHooks.cameraUtils.setMouseBehaviorOverride = CameraHooks.origSetMouseBehavior end
                if CameraHooks.origRestoreMouseBehavior then CameraHooks.cameraUtils.restoreMouseBehavior = CameraHooks.origRestoreMouseBehavior end
                if CameraHooks.origSetMouseIcon then CameraHooks.cameraUtils.setMouseIconOverride = CameraHooks.origSetMouseIcon end
                if CameraHooks.origRestoreMouseIcon then CameraHooks.cameraUtils.restoreMouseIcon = CameraHooks.origRestoreMouseIcon end
                CameraHooks.cameraUtils._nexara_orig_set = nil
                CameraHooks.cameraUtils._nexara_orig_restore = nil
                CameraHooks.cameraUtils._nexara_orig_icon = nil
                CameraHooks.cameraUtils._nexara_orig_restore_icon = nil
                CameraHooks.cameraUtils._nexara_hooked = nil
            end
            if CameraHooks.cameraInput and CameraHooks.cameraInput._nexara_hooked then
                if CameraHooks.origGetRotation then CameraHooks.cameraInput.getRotation = CameraHooks.origGetRotation end
                CameraHooks.cameraInput._nexara_orig_rot = nil
                CameraHooks.cameraInput._nexara_hooked = nil
            end
            if CameraHooks.modalGui then CameraHooks.modalGui:Destroy() end
        end)
    end
    for _, conn in ipairs(ScriptConnections) do
        pcall(_P.X, conn)
    end
    table.clear(ScriptConnections)
    for _, esp in pairs(ESP_Objects) do
        pcall(_P.R, esp)
    end
    table.clear(ESP_Objects)

    if not (Nexara._Skel and Nexara._Skel.DisableDrawing) and typeof(cleardrawcache) == "function" then
        pcall(cleardrawcache)
    end
    for _, m in ipairs({GenDrawings, PalletDrawings, WindowDrawings, GateDrawings, TrapDrawings, ZombieDrawings}) do
        ClearDrawingsMap(m)
    end
    pcall(_P.R, TopKillerSkillText)
    pcall(_P.D, TopKillerSkillGui)
    if _G.Nexara_DestroyKillerReveal then pcall(_G.Nexara_DestroyKillerReveal) end
    if _G.Nexara_DestroyStaffWarn then pcall(_G.Nexara_DestroyStaffWarn) end
    if _G.Nexara_DestroyVeilAssist then pcall(_G.Nexara_DestroyVeilAssist) end
    if _G.Nexara_DestroyKillerAttackRange then pcall(_G.Nexara_DestroyKillerAttackRange) end
    for _, m in ipairs({GenBillboards, PalletBillboards, WindowBillboards, GateBillboards, TrapBillboards, ZombieBillboards, GenAuras, PalletAuras, WindowAuras, WindowAdornments, TrapAuras, ZombieAuras}) do
        for _, o in pairs(m) do pcall(_P.D, o) end
        table.clear(m)
    end
    if ChamsContainer then
        pcall(_P.D, ChamsContainer)
        ChamsContainer = nil
    end
    if BillboardContainer then
        pcall(_P.D, BillboardContainer)
        BillboardContainer = nil
    end
    if Nexara._Skel and Nexara._Skel.OverlayGui then
        pcall(_P.D, Nexara._Skel.OverlayGui)
        Nexara._Skel.OverlayGui = nil
    end
    pcall(function()
        restoreGlobalNamecallHook(tpTeardown or (_G.Nexara_IsMobileDevice and _G.Nexara_IsMobileDevice() == true))
        if _G.__Nexara_HookedSurvVault and type(_G.__Nexara_HookedSurvVault._nexaraOrigEvaluate) == "function" then
            pcall(function()
                _G.__Nexara_HookedSurvVault.evaluate = _G.__Nexara_HookedSurvVault._nexaraOrigEvaluate
                _G.__Nexara_HookedSurvVault._nexaraHooked = nil
            end)
            _G.__Nexara_HookedSurvVault = nil
        end
        if TofCombat and TofCombat.Cleanup then TofCombat.Cleanup() end
        if AutoParry and AutoParry.CleanupMatch then AutoParry.CleanupMatch() end
        if Nexara and Nexara.CleanupMatchWorldHooks then pcall(Nexara.CleanupMatchWorldHooks) end
        if Nexara and Nexara.DisconnectMatchHighlightHooks then pcall(Nexara.DisconnectMatchHighlightHooks) end
        if Nexara and Nexara.DisconnectMapDescConn then pcall(Nexara.DisconnectMapDescConn) end
        if Nexara and Nexara.SyncNoKillerCollision then pcall(Nexara.SyncNoKillerCollision, true) end
        _G.Nexara_SyncNoKillerCollision = nil
        if not tpTeardown and Nexara and Nexara.CleanupCosmetics then Nexara.CleanupCosmetics() end
    end)
    pcall(function()
        local function purgeContainer(root)
            if not root then return end
            for _, c in ipairs(root:GetChildren()) do
                if (c:IsA("Highlight") or c:IsA("BillboardGui") or c:IsA("Folder") or (c:IsA("ScreenGui") and c.Name == "Nexara_SkeletonOverlayGui")) and (c.Name:find("Nexara") or c.Name:find("Aura")) then
                    pcall(_P.D, c)
                end
            end
        end
        pcall(function() purgeContainer(game:GetService("CoreGui")) end)
        if gethui then pcall(function() purgeContainer(gethui()) end) end
        pcall(function() purgeContainer(LocalPlayer and LocalPlayer:FindFirstChildOfClass("PlayerGui")) end)
    end)
    if not tpTeardown then
        pcall(function()
            Config.CustomRedStain = false
            ApplyCustomRedStainNow()
            if ResetWorldCustomNow then ResetWorldCustomNow(true) end
            RestoreOriginalLighting()
        end)
    end
    pcall(function()
        if not tpTeardown then
            local cam = Workspace.CurrentCamera or Camera
            if cam then cam.FieldOfView = 70 end
            local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
            if hum then hum.CameraOffset = Vector3.zero end
        end

        local fMod = fovCtrl
        if not fMod and not tpTeardown and not IS_SAFE_EXEC_MODE then
            local rs = game:GetService("ReplicatedStorage")
            local modFolder = rs and rs:FindFirstChild("Modules")
            local fovMod = modFolder and modFolder:FindFirstChild("FOVController")
            fMod = _P.Req(fovMod)
        end
        if fMod and fMod._nexara_orig_Set then
            fMod.Set = fMod._nexara_orig_Set
            fMod.Release = fMod._nexara_orig_Release
            fMod.IsOverrideActive = fMod._nexara_orig_IsOverrideActive
            fMod.IsTweening = fMod._nexara_orig_IsTweening
            fMod._nexara_orig_Set = nil
            fMod._nexara_orig_Release = nil
            fMod._nexara_orig_IsOverrideActive = nil
            fMod._nexara_orig_IsTweening = nil
        end
    end)
    if not tpTeardown then
        pcall(function()
            local isMobilePlat = (Config.PlatformMode == "Mobile") or (_G.Nexara_IsMobileDevice and _G.Nexara_IsMobileDevice() == true)
            if not isMobilePlat then
                if not IsInLobby() then
                    UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
                    UserInputService.MouseIconEnabled = false
                else
                    UserInputService.MouseBehavior = Enum.MouseBehavior.Default
                    UserInputService.MouseIconEnabled = true
                end
            end
        end)
    end
    pcall(function()
        if type(_G.Nexara_CustomUI_Cleanup) == "function" then
            pcall(_G.Nexara_CustomUI_Cleanup)
            _G.Nexara_CustomUI_Cleanup = nil
        end
        if _G.Nexara_VD_KeybindsHUD then
            pcall(_P.DK, _G, "Nexara_VD_KeybindsHUD")
            _G.Nexara_VD_KeybindsHUD = nil
        end
        if _G.Nexara_VD_SpectatorHUD then
            pcall(_P.DK, _G, "Nexara_VD_SpectatorHUD")
            _G.Nexara_VD_SpectatorHUD = nil
        end
        _G.Nexara_SetSpectatorListVisible = nil
        if Window then
            Window.Visible = false
            Window.UnlockMouse = false
            if Window.Gui then Window.Gui:Destroy() end
        end
        if _G.Nexara_CurrentWindow then
            _G.Nexara_CurrentWindow.Visible = false
            _G.Nexara_CurrentWindow.UnlockMouse = false
            if _G.Nexara_CurrentWindow.Gui then _G.Nexara_CurrentWindow.Gui:Destroy() end
            _G.Nexara_CurrentWindow = nil
        end
        if _G.Nexara_VD_AutoParry and type(_G.Nexara_VD_AutoParry.Cleanup) == "function" then
            pcall(_G.Nexara_VD_AutoParry.Cleanup)
        end
        if _G.Nexara_CurrentInstance and _G.Nexara_CurrentInstance.Connections then
            for _, conn in ipairs(_G.Nexara_CurrentInstance.Connections) do
                pcall(_P.X, conn)
            end
            table.clear(_G.Nexara_CurrentInstance.Connections)
            _G.Nexara_CurrentInstance = nil
        end
        local function clean(p)
            if not p then return end
            for _, c in ipairs(p:GetChildren()) do
                if c.Name:find("NexaraStudio") or c.Name:find("Nexara") then
                    c:Destroy()
                end
            end
        end
        pcall(function() clean(game:GetService("CoreGui")) end)
        if gethui then pcall(function() clean(gethui()) end) end
        local lp = game:GetService("Players").LocalPlayer
        if lp and lp:FindFirstChild("PlayerGui") then pcall(clean, lp.PlayerGui) end
    end)
    _G.Nexara_VD_Cleanup = nil
    _G.Nexara_VD_Unload = nil
    print("[Nexara] Violence District unloaded successfully.")
end
_G.Nexara_VD_Cleanup = UnloadScript
_G.Nexara_VD_Unload = UnloadScript
_G.Nexara_Unload = UnloadScript

local PerkIconCache = {}
local function GetPerkIcon(perkName, desiredTier)
    if not perkName or perkName == "" or perkName == "---" then return nil end
    local tierStr = tostring(desiredTier or 3)
    local cacheKey = perkName .. "_" .. tierStr
    if PerkIconCache[cacheKey] then return PerkIconCache[cacheKey] end

    local clean = perkName:lower():gsub("%s+", ""):gsub("[^%a]", "")
    local rs = game:GetService("ReplicatedStorage")
    local tiersToCheck = { tierStr }
    for _, t in ipairs({"3", "2", "1"}) do
        if t ~= tierStr then table.insert(tiersToCheck, t) end
    end

    if rs:FindFirstChild("Perks") then
        for _, pFolder in ipairs(rs.Perks:GetChildren()) do
            local pClean = pFolder.Name:lower():gsub("%s+", ""):gsub("[^%a]", "")
            if pClean == clean then
                for _, tier in ipairs(tiersToCheck) do
                    local tObj = pFolder:FindFirstChild(tier)
                    if tObj and (tObj:IsA("ImageLabel") or tObj:IsA("ImageButton")) and tObj.Image ~= "" then
                        PerkIconCache[cacheKey] = tObj.Image
                        return tObj.Image
                    end
                end
            end
        end
    end

    if rs:FindFirstChild("Killers") then
        for _, kFolder in ipairs(rs.Killers:GetChildren()) do
            local kPerks = kFolder:FindFirstChild("Perks")
            if kPerks then
                for _, pFolder in ipairs(kPerks:GetChildren()) do
                    local pClean = pFolder.Name:lower():gsub("%s+", ""):gsub("[^%a]", "")
                    if pClean == clean then
                        for _, tier in ipairs(tiersToCheck) do
                            local tObj = pFolder:FindFirstChild(tier)
                            if tObj and (tObj:IsA("ImageLabel") or tObj:IsA("ImageButton")) and tObj.Image ~= "" then
                                PerkIconCache[cacheKey] = tObj.Image
                                return tObj.Image
                            end
                        end
                        for _, c in ipairs(pFolder:GetChildren()) do
                            if (c:IsA("ImageLabel") or c:IsA("ImageButton")) and c.Image ~= "" then
                                PerkIconCache[cacheKey] = c.Image
                                return c.Image
                            end
                        end
                    end
                end
            end
        end
    end

    return nil
end

local ItemIconCache = {}
local function GetItemIcon(itemName)
    if not itemName or itemName == "" or itemName == "No Item" or itemName == "None" then return nil end
    if ItemIconCache[itemName] then return ItemIconCache[itemName] end
    if ItemIcons[itemName] then
        ItemIconCache[itemName] = ItemIcons[itemName]
        return ItemIcons[itemName]
    end

    local rs = game:GetService("ReplicatedStorage")
    if rs:FindFirstChild("Items") then
        local itLower = itemName:lower()
        for _, it in ipairs(rs.Items:GetChildren()) do
            local nLower = it.Name:lower()
            if nLower == itLower or itLower:find(nLower) or nLower:find(itLower) then
                if it:IsA("Decal") and it.Texture ~= "" then
                    ItemIconCache[itemName] = it.Texture
                    return it.Texture
                end
                local defObj = it:FindFirstChild("Default", true)
                if defObj then
                    if defObj:IsA("Decal") and defObj.Texture ~= "" then
                        ItemIconCache[itemName] = defObj.Texture
                        return defObj.Texture
                    elseif (defObj:IsA("ImageLabel") or defObj:IsA("ImageButton")) and defObj.Image ~= "" then
                        ItemIconCache[itemName] = defObj.Image
                        return defObj.Image
                    end
                end
                for _, c in ipairs(_P.Q(it, "Decal, ImageLabel, ImageButton")) do
                    if c:IsA("Decal") and c.Texture ~= "" and not c.Texture:find("18720210000") then
                        ItemIconCache[itemName] = c.Texture
                        return c.Texture
                    elseif (c:IsA("ImageLabel") or c:IsA("ImageButton")) and c.Image ~= "" and not c.Image:find("Placeholder") and not c.Image:find("18720210000") then
                        ItemIconCache[itemName] = c.Image
                        return c.Image
                    end
                end
            end
        end
    end

    return nil
end

local function ResolveKillerType(player)
    if not player then return "Killer" end
    local char = player.Character
    if char then
        local morph = tostring(char:GetAttribute("MorphedKiller") or ""):lower()
        if morph ~= "" and morph ~= "nil" and morph ~= "none" then
            local map = {
                cure = "Cure", veil = "Veil", masked = "Masked", stalker = "Stalker",
                killer = "Killer", hidden = "Hidden", abysswalker = "Abysswalker", slasher = "Slasher",
                butcher = "Butcher"
            }
            if map[morph] then return map[morph] end
            for k, v in pairs(map) do
                if morph:find(k, 1, true) then return v end
            end
        end
        if char:FindFirstChild("Flask") or char:FindFirstChild("Curetool") or char:GetAttribute("corpsecharge") then
            return "Cure"
        elseif char:FindFirstChild("spearmanager") or char:FindFirstChild("Spear1") or char:FindFirstChild("Spear2") or char:GetAttribute("Spears") or char:GetAttribute("spearmode") then
            return "Veil"
        elseif char:GetAttribute("StalkerStage2Remaining") ~= nil or char:GetAttribute("Stage") ~= nil or char:GetAttribute("StalkStage") ~= nil or char:FindFirstChild("Chainsaw") or char:FindFirstChild("Stalker") then
            return "Stalker"
        elseif char:FindFirstChild("Katana") or char:FindFirstChild("Sword") or char:FindFirstChild("pamela") or char:GetAttribute("Pursuit") ~= nil or char:GetAttribute("LakeMist") ~= nil then
            return "Slasher"
        elseif char:FindFirstChild("Beartrap") or char:FindFirstChild("BearTrap") or char:GetAttribute("Butcher") == true or char:GetAttribute("PlacingTrap") ~= nil or char:GetAttribute("ChainThrows") ~= nil or char:GetAttribute("Beartraps") ~= nil then
            return "Butcher"
        elseif char:FindFirstChild("Abysswalker") or char:FindFirstChild("Wave") then
            return "Abysswalker"
        elseif char:FindFirstChild("Knide") or char:FindFirstChild("Knife") or char:GetAttribute("preparem2") then
            return "Hidden"
        elseif char:GetAttribute("Mask") or char:GetAttribute("MaskExpired") or char:GetAttribute("Masked") == true then
            return "Masked"
        end
    end
    local kAttr = player:GetAttribute("SelectedKiller") or (char and char:GetAttribute("SelectedKiller"))
    if kAttr and type(kAttr) == "string" and kAttr ~= "" then
        local clean = kAttr:lower():gsub("%s+", ""):gsub("[^%a]", "")
        if clean:sub(1, 3) == "the" and #clean > 3 then clean = clean:sub(4) end
        local map = {
            cure = "Cure", veil = "Veil", masked = "Masked", stalker = "Stalker",
            killer = "Killer", hidden = "Hidden", abysswalker = "Abysswalker", slasher = "Slasher",
            butcher = "Butcher"
        }
        if map[clean] then return map[clean] end
        return kAttr
    end
    return "Killer"
end

local function GetRosterItemDisplay(plr, isK)
    local rawInfo, isReady = nil, nil
    pcall(function()
        rawInfo, isReady = GetPlayerSkillInfo(plr)
    end)
    if isK then
        local kType = plr:GetAttribute("SelectedKiller") or "The Killer"
        local pwr = kType .. " Power"
        local det = "Ready"
        if rawInfo then
            local clean = rawInfo:gsub("^%[SKILL%]%s*", "")
            pwr = clean
            det = "Active"
        end
        return pwr, det, Color3.fromRGB(255, 100, 120)
    else
        local char = plr.Character
        local bp = plr:FindFirstChild("Backpack")
        local item = plr:GetAttribute("EquippedItem") or (char and char:GetAttribute("EquippedItem"))
            or plr:GetAttribute("SelectedItem") or (char and char:GetAttribute("SelectedItem"))
            or plr:GetAttribute("Item") or (char and char:GetAttribute("Item"))

        local function scanContainer(container)
            if not container then return nil end
            for _, c in ipairs(container:GetChildren()) do
                if c:IsA("Model") or c:IsA("Tool") then
                    local nm = c.Name
                    if ItemIcons[nm] or nm == "Parrying Dagger" or nm == "Adrenaline Shot" or nm == "Flashlight" or nm == "Holy Water" or nm == "Riot Shield" or nm == "Gate" or nm == "WaxBound Candle" or nm == "Shadow Clone" or nm == "Twist of Fate" or nm:find("Syringe") or nm:find("Medkit") or nm == "Bandage" or nm == "Motion Tracker" then
                        return nm
                    end
                end
            end
            for _, c in ipairs(container:GetChildren()) do
                if c:IsA("Tool") and not c.Name:lower():find("fist") and not c.Name:lower():find("camera") and not c.Name:lower():find("phone") then
                    return c.Name
                end
            end
            return nil
        end

        if not item or item == "" or item == "None" then
            item = scanContainer(char) or scanContainer(bp)
        end

        if not item or item == "" or item == "None" then
            local ev = plr:FindFirstChild("EquippedItem") or (char and char:FindFirstChild("EquippedItem"))
                or plr:FindFirstChild("Item") or (char and char:FindFirstChild("Item"))
            if ev and (ev:IsA("StringValue") or ev:IsA("ObjectValue")) and ev.Value then
                item = typeof(ev.Value) == "Instance" and ev.Value.Name or tostring(ev.Value)
            end
        end

        if item and item ~= "" and item ~= "None" then
            PlayerItemCache[plr] = item
        elseif not IsInLobby() and PlayerItemCache[plr] then
            item = PlayerItemCache[plr]
        end

        if not item or item == "" or item == "None" then
            return "No Item", "---", (Window and Window.Theme and (Window.Theme.TextMuted or Window.Theme.SubText)) or Color3.fromRGB(140, 140, 155)
        end

        local det = "Ready"
        local col = Color3.fromRGB(80, 255, 120)
        if rawInfo then
            local clean = rawInfo:gsub("^%[ITEM%]%s*", "")
            det = clean
            if isReady == false then
                col = Color3.fromRGB(255, 80, 80)
            elseif isReady == true then
                col = Color3.fromRGB(80, 255, 120)
            else
                col = Color3.fromRGB(255, 195, 60)
            end
        end
        return item, det, col
    end
end

if not IS_SAFE_EXEC_MODE then
    pcall(function()
        if setthreadidentity then setthreadidentity(8)
        elseif setidentity then setidentity(8) end
    end)
end

local KeybindsHUD = {}
;(function()
    pcall(function()
        if _G.Nexara_VD_KeybindsHUD then
            _G.Nexara_VD_KeybindsHUD:Destroy()
            _G.Nexara_VD_KeybindsHUD = nil
        end
    end)

    local hudIsCanvas = not (_G.Nexara_IsMobileDevice and _G.Nexara_IsMobileDevice() == true)
    local hudFrame = Instance.new(hudIsCanvas and "CanvasGroup" or "Frame")
    hudFrame.Name = "Nexara_KeybindsHUD"
    hudFrame.Size = UDim2.fromOffset(185, 0)
    hudFrame.AutomaticSize = Enum.AutomaticSize.Y
    if Config.KeybindsPosX and Config.KeybindsPosY then
        hudFrame.Position = UDim2.fromOffset(Config.KeybindsPosX, Config.KeybindsPosY)
    else
        hudFrame.Position = UDim2.new(0, 24, 0, 280)
    end
    hudFrame.Active = true
    hudFrame.BackgroundColor3 = Color3.fromRGB(16, 17, 22)
    hudFrame.BackgroundTransparency = 0.12
    hudFrame.BorderSizePixel = 0
    hudFrame.ZIndex = 60
    hudFrame.Parent = Window.Gui or safeGetHui()
    _G.Nexara_VD_KeybindsHUD = hudFrame

    local uiScale = Instance.new("UIScale")
    uiScale.Name = "HUDScale"
    uiScale.Scale = 1.0
    uiScale.Parent = hudFrame

    local hudCorner = Instance.new("UICorner")
    hudCorner.CornerRadius = UDim.new(0, 8)
    hudCorner.Parent = hudFrame

    local hudStroke = Instance.new("UIStroke")
    hudStroke.Color = Color3.fromRGB(38, 40, 52)
    hudStroke.Thickness = 1
    hudStroke.Parent = hudFrame

    local header = Instance.new("Frame")
    header.Name = "Header"
    header.Size = UDim2.new(1, 0, 0, 28)
    header.BackgroundTransparency = 1
    header.ZIndex = 61
    header.Parent = hudFrame

    local headerIcon = Instance.new("ImageLabel")
    headerIcon.Name = "Icon"
    headerIcon.Size = UDim2.fromOffset(14, 14)
    headerIcon.Position = UDim2.fromOffset(10, 7)
    headerIcon.AnchorPoint = Vector2.new(0, 0)
    headerIcon.BackgroundTransparency = 1
    headerIcon.Image = "rbxassetid://10709791437"
    headerIcon.Rotation = 90
    headerIcon.ImageColor3 = Window.Theme.Accent or Color3.fromRGB(245, 245, 250)
    headerIcon.ZIndex = 62
    headerIcon.Parent = header
    Window:RegisterAccent(headerIcon, "ImageColor3")

    local headerTitle = Instance.new("TextLabel")
    headerTitle.Name = "Title"
    headerTitle.Size = UDim2.new(1, -34, 1, 0)
    headerTitle.Position = UDim2.fromOffset(30, 0)
    headerTitle.BackgroundTransparency = 1
    headerTitle.Text = "Keybinds"
    headerTitle.TextColor3 = Window.Theme.Text or Color3.fromRGB(245, 245, 250)
    headerTitle.TextSize = 12
    headerTitle.TextXAlignment = Enum.TextXAlignment.Left
    headerTitle.FontFace = Font.fromEnum(Enum.Font.GothamBold)
    headerTitle.ZIndex = 62
    headerTitle.Parent = header

    local listContainer = Instance.new("Frame")
    listContainer.Name = "List"
    listContainer.Size = UDim2.new(1, 0, 0, 0)
    listContainer.Position = UDim2.fromOffset(0, 28)
    listContainer.AutomaticSize = Enum.AutomaticSize.Y
    listContainer.BackgroundTransparency = 1
    listContainer.ZIndex = 61
    listContainer.Parent = hudFrame

    local listPadding = Instance.new("UIPadding")
    listPadding.PaddingLeft = UDim.new(0, 10)
    listPadding.PaddingRight = UDim.new(0, 10)
    listPadding.PaddingBottom = UDim.new(0, 8)
    listPadding.PaddingTop = UDim.new(0, 2)
    listPadding.Parent = listContainer

    local listLayout = Instance.new("UIListLayout")
    listLayout.Padding = UDim.new(0, 4)
    listLayout.SortOrder = Enum.SortOrder.LayoutOrder
    listLayout.Parent = listContainer

    local dragging = false
    local dragMouse = false
    local dragInput, dragStart, startPos
    local function endDrag()
        if not dragging then return end
        dragging = false
        dragMouse = false
        if _G.Nexara_ScheduleAutoSave then
            pcall(_G.Nexara_ScheduleAutoSave)
        end
    end
    hudFrame.InputBegan:Connect(function(input)
        if (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) and not Config.LockGUI then
            dragging = true
            dragMouse = (input.UserInputType == Enum.UserInputType.MouseButton1)
            dragInput = input
            dragStart = input.Position
            startPos = hudFrame.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    endDrag()
                end
            end)
        end
    end)
    hudFrame.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            dragInput = input
        end
    end)
    table.insert(ScriptConnections, UserInputService.InputChanged:Connect(function(input)
        if not dragging then return end
        if (dragMouse and input.UserInputType == Enum.UserInputType.MouseMovement) or (input == dragInput) then
            local delta = input.Position - dragStart
            local curCam = Workspace.CurrentCamera or Camera
            local vp = (curCam and curCam.ViewportSize) or Vector2.new(1280, 720)
            local absSz = hudFrame.AbsoluteSize
            local baseX = math.floor(vp.X * startPos.X.Scale + 0.5) + startPos.X.Offset
            local baseY = math.floor(vp.Y * startPos.Y.Scale + 0.5) + startPos.Y.Offset
            local newX = math.clamp(baseX + delta.X, 4, math.max(4, vp.X - math.max(120, absSz.X) - 4))
            local newY = math.clamp(baseY + delta.Y, 4, math.max(4, vp.Y - math.max(40, absSz.Y) - 4))
            hudFrame.Position = UDim2.fromOffset(newX, newY)
            Config.KeybindsPosX = newX
            Config.KeybindsPosY = newY
        end
    end))
    table.insert(ScriptConnections, UserInputService.InputEnded:Connect(function(input)
        if dragging and ((dragMouse and input.UserInputType == Enum.UserInputType.MouseButton1) or input == dragInput or input.UserInputType == Enum.UserInputType.Touch) then
            endDrag()
        end
    end))

    local function fmtHudKey(rawKey)
        local n = rawKey
        if typeof(rawKey) == "EnumItem" then
            n = rawKey.Name
        end
        if not n or n == "" then return "None" end
        if n == "MouseButton3" or n == "Middle Click" then return "MB3" end
        return tostring(n)
    end
    local entries = {
        {
            Id = "Menu",
            Name = "Menu",
            GetKey = function() return fmtHudKey(Window.ToggleKey or Config.MenuToggleKey or "RightControl") end,
            IsActive = function() return Window.Visible == true end,
            IsVisible = function() return true end,
            LayoutOrder = 1,
        },
        {
            Id = "Aimbot",
            Name = "Aimbot",
            GetKey = function() return fmtHudKey(Config.Tof_AimKeyName or Config.Tof_AimKeyCode or "None") end,
            IsActive = function() return Config.Tof_Aimbot == true end,
            IsVisible = function()
                local kn = fmtHudKey(Config.Tof_AimKeyName or Config.Tof_AimKeyCode)
                return kn ~= "None" and not (TofCombat.IsLocalVeil and TofCombat.IsLocalVeil())
            end,
            LayoutOrder = 2,
        },
        {
            Id = "VeilAimbot",
            Name = "Veil Aimbot",
            GetKey = function() return fmtHudKey(Config.Veil_AimKeyName or Config.Veil_AimKeyCode or "None") end,
            IsActive = function() return Config.Veil_Aimbot == true end,
            IsVisible = function()
                local kn = fmtHudKey(Config.Veil_AimKeyName or Config.Veil_AimKeyCode)
                return kn ~= "None" and ((TofCombat.IsLocalVeil and TofCombat.IsLocalVeil()) or IsInLobby())
            end,
            LayoutOrder = 2,
        },
        {
            Id = "AutoParry",
            Name = "Auto Parry",
            GetKey = function() return fmtHudKey(Config.AutoParry_KeyName or Config.AutoParry_KeyCode or "None") end,
            IsActive = function() return Config.AutoParry_Enabled == true end,
            IsVisible = function()
                local kn = fmtHudKey(Config.AutoParry_KeyName or Config.AutoParry_KeyCode)
                return kn ~= "None"
            end,
            LayoutOrder = 3,
        },
        {
            Id = "SurvFakeLook",
            Name = "Backwards Look",
            GetKey = function() return fmtHudKey(Config.Surv_FakeBackLookKeyName or Config.Surv_FakeBackLookKeyCode or "None") end,
            IsActive = function() return Config.Surv_FakeBackLook == true end,
            IsVisible = function()
                local kn = fmtHudKey(Config.Surv_FakeBackLookKeyName or Config.Surv_FakeBackLookKeyCode)
                return kn ~= "None" and not IsKiller(LocalPlayer)
            end,
            LayoutOrder = 4,
        },
        {
            Id = "SurvDeadHard",
            Name = "Dead Hard",
            GetKey = function() return fmtHudKey(Config.Surv_DeadHardKeyName or Config.Surv_DeadHardKeyCode or "None") end,
            IsActive = function() return Config.Surv_DeadHard == true end,
            IsVisible = function()
                local kn = fmtHudKey(Config.Surv_DeadHardKeyName or Config.Surv_DeadHardKeyCode)
                return Config.Surv_DeadHard == true and kn ~= "None" and not IsKiller(LocalPlayer)
            end,
            LayoutOrder = 5,
        },
        {
            Id = "SurvMoonwalk",
            Name = "Moonwalk",
            GetKey = function() return fmtHudKey(Config.Surv_MoonwalkKeyName or Config.Surv_MoonwalkKeyCode or "None") end,
            IsActive = function() return Config.Surv_Moonwalk == true end,
            IsVisible = function()
                local kn = fmtHudKey(Config.Surv_MoonwalkKeyName or Config.Surv_MoonwalkKeyCode)
                return kn ~= "None" and not IsKiller(LocalPlayer)
            end,
            LayoutOrder = 6,
        },
        {
            Id = "AlwaysFastVault",
            Name = "Fast Vault",
            GetKey = function() return fmtHudKey(Config.AlwaysFastVaultKeyName or Config.AlwaysFastVaultKeyCode or "None") end,
            IsActive = function() return Config.AlwaysFastVault == true end,
            IsVisible = function()
                local kn = fmtHudKey(Config.AlwaysFastVaultKeyName or Config.AlwaysFastVaultKeyCode)
                return kn ~= "None" and not IsKiller(LocalPlayer)
            end,
            LayoutOrder = 7,
        },
        {
            Id = "SurvDesync",
            Name = "Desync",
            GetKey = function() return fmtHudKey(Config.Surv_DesyncKeyName or Config.Surv_DesyncKeyCode or "None") end,
            IsActive = function() return Config.Surv_Desync == true end,
            IsVisible = function()
                local kn = fmtHudKey(Config.Surv_DesyncKeyName or Config.Surv_DesyncKeyCode)
                return kn ~= "None"
            end,
            LayoutOrder = 8,
        },
        {
            Id = "Invisible",
            Name = "Invisible",
            GetKey = function() return fmtHudKey(Config.Invisible_KeyName or Config.Invisible_KeyCode or "None") end,
            IsActive = function() return Config.Invisible == true end,
            IsVisible = function()
                local kn = fmtHudKey(Config.Invisible_KeyName or Config.Invisible_KeyCode)
                return kn ~= "None"
            end,
            LayoutOrder = 9,
        },
        {
            Id = "FakeLag",
            Name = "Fake Lag",
            GetKey = function() return fmtHudKey(Config.FakeLag_KeyName or Config.FakeLag_KeyCode or "None") end,
            IsActive = function() return Config.FakeLag_Enabled == true end,
            IsVisible = function()
                local kn = fmtHudKey(Config.FakeLag_KeyName or Config.FakeLag_KeyCode)
                return kn ~= "None"
            end,
            LayoutOrder = 10,
        },

    }

    local renderedRows = {}

    local function updateRows()
        if not dragging and Config.KeybindsPosX and Config.KeybindsPosY then
            local curCam = Workspace.CurrentCamera or Camera
            local vp = (curCam and curCam.ViewportSize) or Vector2.new(1280, 720)
            local absSz = hudFrame.AbsoluteSize
            local cx = math.clamp(Config.KeybindsPosX, 4, math.max(4, vp.X - math.max(120, absSz.X) - 4))
            local cy = math.clamp(Config.KeybindsPosY, 4, math.max(4, vp.Y - math.max(40, absSz.Y) - 4))
            local wantPos = UDim2.fromOffset(cx, cy)
            if hudFrame.Position ~= wantPos then
                hudFrame.Position = wantPos
            end
        end
        if TopKillerSkillHUD and (not TopKillerSkillHUD.IsDragging) and TopKillerSkillHUD.Container and Config.TopKillerSkillPosX and Config.TopKillerSkillPosY then
            TopKillerSkillHUD.UserDragged = true
            local curCam = Workspace.CurrentCamera or Camera
            local vp = (curCam and curCam.ViewportSize) or Vector2.new(1280, 720)
            local skSz = TopKillerSkillHUD.Container.AbsoluteSize
            local wantSkillPos = UDim2.fromOffset(math.clamp(Config.TopKillerSkillPosX, 4, math.max(4, vp.X - math.max(180, skSz.X) - 4)), math.clamp(Config.TopKillerSkillPosY, 4, math.max(4, vp.Y - math.max(60, skSz.Y) - 4)))
            if TopKillerSkillHUD.Container.Position ~= wantSkillPos then
                TopKillerSkillHUD.Container.Position = wantSkillPos
            end
        end
        for _, entry in ipairs(entries) do
            local visible = entry.IsVisible()
            local rId = entry.Id or entry.Name or "Row"
            local row = renderedRows[rId]

            if visible then
                if not row then
                    row = {}
                    local rowFrame = Instance.new("Frame")
                    rowFrame.Name = "Row_" .. rId
                    rowFrame.Size = UDim2.new(1, 0, 0, 18)
                    rowFrame.BackgroundTransparency = 1
                    rowFrame.LayoutOrder = entry.LayoutOrder or 1
                    rowFrame.ZIndex = 62
                    rowFrame.Parent = listContainer

                    local nameLbl = Instance.new("TextLabel")
                    nameLbl.Name = "Name"
                    nameLbl.Size = UDim2.new(1, -78, 1, 0)
                    nameLbl.BackgroundTransparency = 1
                    nameLbl.Text = entry.Name
                    nameLbl.TextColor3 = Color3.fromRGB(115, 115, 125)
                    nameLbl.TextSize = 11
                    nameLbl.TextXAlignment = Enum.TextXAlignment.Left
                    nameLbl.FontFace = GetPreferredFont()
                    nameLbl.ZIndex = 63
                    nameLbl.Parent = rowFrame

                    local keyLbl = Instance.new("TextLabel")
                    keyLbl.Name = "Key"
                    keyLbl.Size = UDim2.new(0, 74, 1, 0)
                    keyLbl.Position = UDim2.new(1, -74, 0, 0)
                    keyLbl.BackgroundTransparency = 1
                    keyLbl.Text = "[" .. entry.GetKey() .. "]"
                    keyLbl.TextColor3 = Color3.fromRGB(100, 100, 110)
                    keyLbl.TextSize = 11
                    keyLbl.TextXAlignment = Enum.TextXAlignment.Right
                    keyLbl.FontFace = GetPreferredFont()
                    keyLbl.ZIndex = 63
                    keyLbl.Parent = rowFrame

                    if entry.OnClick then
                        local clickBtn = Instance.new("TextButton")
                        clickBtn.Size = UDim2.new(1, 0, 1, 0)
                        clickBtn.BackgroundTransparency = 1
                        clickBtn.Text = ""
                        clickBtn.ZIndex = 64
                        clickBtn.Parent = rowFrame
                        clickBtn.MouseButton1Click:Connect(entry.OnClick)
                    end
                    row.Frame = rowFrame
                    row.NameLabel = nameLbl
                    row.KeyLabel = keyLbl
                    row.WasActive = nil
                    renderedRows[rId] = row
                end

                row.Frame.Visible = true
                local keyText = "[" .. entry.GetKey() .. "]"
                if row.KeyLabel.Text ~= keyText then
                    row.KeyLabel.Text = keyText
                end

                local active = entry.IsActive()
                if row.WasActive ~= active then
                    row.WasActive = active
                    local targetColor = active and Color3.fromRGB(245, 245, 255) or Color3.fromRGB(115, 115, 125)
                    local targetKeyColor = active and (Window.Theme.Accent or Color3.fromRGB(245, 245, 255)) or Color3.fromRGB(100, 100, 110)
                    TweenService:Create(row.NameLabel, TweenInfo.new(0.24, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                        TextColor3 = targetColor
                    }):Play()
                    TweenService:Create(row.KeyLabel, TweenInfo.new(0.24, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                        TextColor3 = targetKeyColor
                    }):Play()
                end
            elseif row then
                row.Frame.Visible = false
            end
        end
    end

    KeybindsHUD.Frame = hudFrame
    KeybindsHUD.Scale = uiScale
    KeybindsHUD.Update = updateRows
    _G.Nexara_UpdateKeybindsHUD = updateRows

    local isAutoMobile = _G.Nexara_IsMobileDevice()
    if isAutoMobile or Config.PlatformMode == "Mobile" then
        Config.ShowKeybindsList = false
    end
    local isVisible = (Config.ShowKeybindsList ~= false)
    local currentFadeTween = nil
    local currentScaleTween = nil
    local animToken = 0

    local function playFadeIn()
        animToken = animToken + 1
        if currentFadeTween then currentFadeTween:Cancel(); currentFadeTween = nil end
        if currentScaleTween then currentScaleTween:Cancel(); currentScaleTween = nil end

        updateRows()
        if not hudFrame.Visible or (hudIsCanvas and hudFrame.GroupTransparency >= 0.95) then
            if hudIsCanvas then hudFrame.GroupTransparency = 1 end
            uiScale.Scale = 0.90
        end
        hudFrame.Visible = true
        if hudIsCanvas then
            currentFadeTween = TweenService:Create(hudFrame, TweenInfo.new(0.24, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
                GroupTransparency = 0
            })
            currentFadeTween:Play()
        end
        currentScaleTween = TweenService:Create(uiScale, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
            Scale = 1.0
        })
        currentScaleTween:Play()
    end

    local function playFadeOut()
        animToken = animToken + 1
        local myTok = animToken
        if currentFadeTween then currentFadeTween:Cancel(); currentFadeTween = nil end
        if currentScaleTween then currentScaleTween:Cancel(); currentScaleTween = nil end

        if not hudFrame.Visible then
            if hudIsCanvas then hudFrame.GroupTransparency = 1 end
            uiScale.Scale = 0.90
            return
        end
        if hudIsCanvas then
            currentFadeTween = TweenService:Create(hudFrame, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
                GroupTransparency = 1
            })
            currentFadeTween:Play()
        end
        currentScaleTween = TweenService:Create(uiScale, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
            Scale = 0.90
        })
        currentScaleTween:Play()
        task.delay(0.19, function()
            if animToken == myTok and hudFrame and hudFrame.Parent then
                hudFrame.Visible = false
            end
        end)
    end

    if isVisible then
        hudFrame.Visible = true
        if hudIsCanvas then hudFrame.GroupTransparency = 0 end
        uiScale.Scale = 1.0
        updateRows()
    else
        hudFrame.Visible = false
        if hudIsCanvas then hudFrame.GroupTransparency = 1 end
        uiScale.Scale = 1.0
    end

    KeybindsHUD.SetVisible = function(vis)
        if vis then
            playFadeIn()
        else
            playFadeOut()
        end
    end

    local lastUpdateClock = 0
    table.insert(ScriptConnections, RunService.Heartbeat:Connect(LPH_NO_VIRTUALIZE(function()
        if Config.PlatformMode == "Mobile" or not hudFrame or not hudFrame.Visible then return end
        local now = os.clock()
        if (now - lastUpdateClock) > 0.08 and (not hudIsCanvas or hudFrame.GroupTransparency < 0.9) then
            lastUpdateClock = now
            updateRows()
        end
    end)))
end)()

Nexara.SpectatorHUD = {}
;(function()
    pcall(function()
        if _G.Nexara_VD_SpectatorHUD then
            _G.Nexara_VD_SpectatorHUD:Destroy()
            _G.Nexara_VD_SpectatorHUD = nil
        end
    end)

    local hudIsCanvas = not (_G.Nexara_IsMobileDevice and _G.Nexara_IsMobileDevice() == true)
    local hudFrame = Instance.new(hudIsCanvas and "CanvasGroup" or "Frame")
    hudFrame.Name = "Nexara_SpectatorHUD"
    hudFrame.Size = UDim2.fromOffset(195, 0)
    hudFrame.AutomaticSize = Enum.AutomaticSize.Y
    if Config.SpectatorListPosX and Config.SpectatorListPosY then
        hudFrame.Position = UDim2.fromOffset(Config.SpectatorListPosX, Config.SpectatorListPosY)
    else
        hudFrame.Position = UDim2.new(0, 24, 0, 145)
    end
    hudFrame.Active = true
    hudFrame.BackgroundColor3 = Color3.fromRGB(16, 17, 22)
    hudFrame.BackgroundTransparency = 0.12
    hudFrame.BorderSizePixel = 0
    hudFrame.ZIndex = 60
    hudFrame.Visible = (Config.ShowSpectatorList == true)
    hudFrame.Parent = Window.Gui or safeGetHui()
    _G.Nexara_VD_SpectatorHUD = hudFrame
    Nexara.SpectatorHUD.Frame = hudFrame

    local hudCorner = Instance.new("UICorner")
    hudCorner.CornerRadius = UDim.new(0, 8)
    hudCorner.Parent = hudFrame

    local hudStroke = Instance.new("UIStroke")
    hudStroke.Color = Color3.fromRGB(38, 40, 52)
    hudStroke.Thickness = 1
    hudStroke.Parent = hudFrame

    local header = Instance.new("Frame")
    header.Name = "Header"
    header.Size = UDim2.new(1, 0, 0, 28)
    header.BackgroundTransparency = 1
    header.ZIndex = 61
    header.Parent = hudFrame

    local headerIcon = Instance.new("ImageLabel")
    headerIcon.Name = "Icon"
    headerIcon.Size = UDim2.fromOffset(14, 14)
    headerIcon.Position = UDim2.fromOffset(10, 7)
    headerIcon.BackgroundTransparency = 1
    headerIcon.Image = "rbxassetid://10723346959"
    headerIcon.ImageColor3 = (Window.Theme and Window.Theme.Accent) or Color3.fromRGB(245, 245, 250)
    headerIcon.ZIndex = 62
    headerIcon.Parent = header

    local headerTitle = Instance.new("TextLabel")
    headerTitle.Name = "Title"
    headerTitle.Size = UDim2.new(1, -34, 1, 0)
    headerTitle.Position = UDim2.fromOffset(30, 0)
    headerTitle.BackgroundTransparency = 1
    headerTitle.Text = "Spectators (0)"
    headerTitle.TextColor3 = (Window.Theme and Window.Theme.Text) or Color3.fromRGB(245, 245, 250)
    headerTitle.TextSize = 12
    headerTitle.TextXAlignment = Enum.TextXAlignment.Left
    headerTitle.FontFace = Font.fromEnum(Enum.Font.GothamBold)
    headerTitle.ZIndex = 62
    headerTitle.Parent = header

    local listContainer = Instance.new("Frame")
    listContainer.Name = "List"
    listContainer.Size = UDim2.new(1, 0, 0, 0)
    listContainer.Position = UDim2.fromOffset(0, 28)
    listContainer.AutomaticSize = Enum.AutomaticSize.Y
    listContainer.BackgroundTransparency = 1
    listContainer.ZIndex = 61
    listContainer.Parent = hudFrame

    local listPadding = Instance.new("UIPadding")
    listPadding.PaddingLeft = UDim.new(0, 10)
    listPadding.PaddingRight = UDim.new(0, 10)
    listPadding.PaddingBottom = UDim.new(0, 8)
    listPadding.PaddingTop = UDim.new(0, 2)
    listPadding.Parent = listContainer

    local listLayout = Instance.new("UIListLayout")
    listLayout.Padding = UDim.new(0, 4)
    listLayout.SortOrder = Enum.SortOrder.LayoutOrder
    listLayout.Parent = listContainer

    local dragging, dragMouse = false, false
    local dragInput, dragStart, startPos
    local function endDrag()
        if not dragging then return end
        dragging = false
        dragMouse = false
        if _G.Nexara_ScheduleAutoSave then pcall(_G.Nexara_ScheduleAutoSave) end
    end
    hudFrame.InputBegan:Connect(function(input)
        if (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) and not Config.LockGUI then
            dragging = true
            dragMouse = (input.UserInputType == Enum.UserInputType.MouseButton1)
            dragInput = input
            dragStart = input.Position
            startPos = hudFrame.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then endDrag() end
            end)
        end
    end)
    hudFrame.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            dragInput = input
        end
    end)
    table.insert(ScriptConnections, UserInputService.InputChanged:Connect(function(input)
        if not dragging then return end
        if (dragMouse and input.UserInputType == Enum.UserInputType.MouseMovement) or (input == dragInput) then
            local delta = input.Position - dragStart
            local curCam = Workspace.CurrentCamera or Camera
            local vp = (curCam and curCam.ViewportSize) or Vector2.new(1280, 720)
            local absSz = hudFrame.AbsoluteSize
            local baseX = math.floor(vp.X * startPos.X.Scale + 0.5) + startPos.X.Offset
            local baseY = math.floor(vp.Y * startPos.Y.Scale + 0.5) + startPos.Y.Offset
            local newX = math.clamp(baseX + delta.X, 4, math.max(4, vp.X - math.max(120, absSz.X) - 4))
            local newY = math.clamp(baseY + delta.Y, 4, math.max(4, vp.Y - math.max(40, absSz.Y) - 4))
            hudFrame.Position = UDim2.fromOffset(newX, newY)
            Config.SpectatorListPosX = newX
            Config.SpectatorListPosY = newY
        end
    end))
    table.insert(ScriptConnections, UserInputService.InputEnded:Connect(function(input)
        if dragging and ((dragMouse and input.UserInputType == Enum.UserInputType.MouseButton1) or input == dragInput or input.UserInputType == Enum.UserInputType.Touch) then
            endDrag()
        end
    end))

    local STROKE_IDLE = Color3.fromRGB(38, 40, 52)
    local STROKE_ALERT = Color3.fromRGB(235, 165, 65)
    local TAG_SPEC = Color3.fromRGB(255, 185, 70)
    local TAG_DEAD = Color3.fromRGB(240, 105, 105)
    local TAG_OUT = Color3.fromRGB(115, 220, 145)
    local lastSig = nil

    local function clearRows()
        for _, ch in ipairs(listContainer:GetChildren()) do
            if ch:IsA("Frame") or ch:IsA("TextLabel") then ch:Destroy() end
        end
    end

    local function addEmptyRow(msg)
        local lbl = Instance.new("TextLabel")
        lbl.Name = "Empty"
        lbl.Size = UDim2.new(1, 0, 0, 16)
        lbl.BackgroundTransparency = 1
        lbl.Text = msg
        lbl.TextColor3 = Color3.fromRGB(130, 134, 150)
        lbl.TextSize = 11
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.FontFace = Font.fromEnum(Enum.Font.Gotham)
        lbl.ZIndex = 62
        lbl.Parent = listContainer
    end

    local function updateRows()
        if not hudFrame or not hudFrame.Parent then return end
        if not dragging and Config.SpectatorListPosX and Config.SpectatorListPosY then
            local curCam = Workspace.CurrentCamera or Camera
            local vp = (curCam and curCam.ViewportSize) or Vector2.new(1280, 720)
            local absSz = hudFrame.AbsoluteSize
            local cx = math.clamp(Config.SpectatorListPosX, 4, math.max(4, vp.X - math.max(120, absSz.X) - 4))
            local cy = math.clamp(Config.SpectatorListPosY, 4, math.max(4, vp.Y - math.max(40, absSz.Y) - 4))
            hudFrame.Position = UDim2.fromOffset(cx, cy)
        end

        local inLobby = (type(IsInLobby) == "function") and IsInLobby()
        local inCutscene = (type(IsCutsceneActive) == "function") and IsCutsceneActive()
        if inLobby or inCutscene then
            local sig = inLobby and "LOBBY" or "CUTSCENE"
            if sig ~= lastSig then
                lastSig = sig
                headerTitle.Text = "Spectators (0)"
                hudStroke.Color = STROKE_IDLE
                clearRows()
                addEmptyRow(inLobby and "None (Lobby)" or "None")
            end
            return
        end

        local entries = {}
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer then
                local tag, col, prio = nil, nil, 9
                local isSpecAttr = (p:GetAttribute("isspectating") == true) or (p:GetAttribute("spectate") == true)
                local isDeadAttr = (p:GetAttribute("IsDead") == true)
                local hasEscAttr = (p:GetAttribute("HasEscaped") == true)
                local tName = (p.Team and p.Team.Name) or ""
                if isSpecAttr then
                    tag, col, prio = "SPEC", TAG_SPEC, 1
                elseif isDeadAttr then
                    tag, col, prio = "DEAD", TAG_DEAD, 2
                elseif hasEscAttr then
                    tag, col, prio = "OUT", TAG_OUT, 3
                elseif tName == "Spectator" or tName == "Spectators" then
                    tag, col, prio = "SPEC", TAG_SPEC, 1
                end
                if tag then
                    local disp = (p.DisplayName and p.DisplayName ~= "") and p.DisplayName or p.Name
                    table.insert(entries, { name = disp, tag = tag, col = col, prio = prio })
                end
            end
        end
        table.sort(entries, function(a, b)
            if a.prio ~= b.prio then return a.prio < b.prio end
            return a.name:lower() < b.name:lower()
        end)

        local parts = {}
        for i = 1, #entries do
            parts[i] = entries[i].name .. ":" .. entries[i].tag
        end
        local sig = table.concat(parts, "|")
        if sig == lastSig then return end
        lastSig = sig

        local n = #entries
        headerTitle.Text = "Spectators (" .. tostring(n) .. ")"
        hudStroke.Color = (n > 0) and STROKE_ALERT or STROKE_IDLE
        clearRows()
        if n == 0 then
            addEmptyRow("None")
            return
        end
        for i = 1, n do
            local e = entries[i]
            local row = Instance.new("Frame")
            row.Name = "Row_" .. tostring(i)
            row.LayoutOrder = i
            row.Size = UDim2.new(1, 0, 0, 17)
            row.BackgroundTransparency = 1
            row.ZIndex = 62
            row.Parent = listContainer

            local nameLbl = Instance.new("TextLabel")
            nameLbl.Size = UDim2.new(1, -40, 1, 0)
            nameLbl.BackgroundTransparency = 1
            nameLbl.Text = e.name
            nameLbl.TextColor3 = Color3.fromRGB(235, 238, 248)
            nameLbl.TextSize = 11
            nameLbl.TextXAlignment = Enum.TextXAlignment.Left
            nameLbl.TextTruncate = Enum.TextTruncate.AtEnd
            nameLbl.FontFace = Font.fromEnum(Enum.Font.GothamMedium)
            nameLbl.ZIndex = 63
            nameLbl.Parent = row

            local tagLbl = Instance.new("TextLabel")
            tagLbl.Size = UDim2.new(0, 38, 1, 0)
            tagLbl.Position = UDim2.new(1, -38, 0, 0)
            tagLbl.BackgroundTransparency = 1
            tagLbl.Text = e.tag
            tagLbl.TextColor3 = e.col
            tagLbl.TextSize = 10
            tagLbl.TextXAlignment = Enum.TextXAlignment.Right
            tagLbl.FontFace = Font.fromEnum(Enum.Font.GothamBold)
            tagLbl.ZIndex = 63
            tagLbl.Parent = row
        end
    end

    local specScale = Instance.new("UIScale")
    specScale.Scale = (Config.ShowSpectatorList == true) and 1.0 or 0.92
    specScale.Parent = hudFrame
    if hudIsCanvas then hudFrame.GroupTransparency = (Config.ShowSpectatorList == true) and 0 or 1 end

    local specFadeTok = 0
    local specTweens = {}
    Nexara.SpectatorHUD.Update = updateRows
    Nexara.SpectatorHUD.SetVisible = function(vis)
        local want = (vis == true)
        specFadeTok = specFadeTok + 1
        local myTok = specFadeTok
        for _, tw in ipairs(specTweens) do pcall(function() tw:Cancel() end) end
        table.clear(specTweens)
        if want then
            lastSig = nil
            updateRows()
            hudFrame.Visible = true
            if not hudIsCanvas or hudFrame.GroupTransparency >= 0.95 then specScale.Scale = 0.92 end
            if hudIsCanvas then
                local t1 = TweenService:Create(hudFrame, TweenInfo.new(0.22, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), { GroupTransparency = 0 })
                table.insert(specTweens, t1); t1:Play()
            end
            local t2 = TweenService:Create(specScale, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.0 })
            table.insert(specTweens, t2); t2:Play()
        else
            if not hudFrame.Visible then
                if hudIsCanvas then hudFrame.GroupTransparency = 1 end
                specScale.Scale = 0.92
                return
            end
            if hudIsCanvas then
                local t1 = TweenService:Create(hudFrame, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { GroupTransparency = 1 })
                table.insert(specTweens, t1); t1:Play()
            end
            local t2 = TweenService:Create(specScale, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0.92 })
            table.insert(specTweens, t2); t2:Play()
            task.delay(0.19, function()
                if specFadeTok == myTok and hudFrame and hudFrame.Parent then
                    hudFrame.Visible = false
                end
            end)
        end
    end
    _G.Nexara_SetSpectatorListVisible = Nexara.SpectatorHUD.SetVisible

    if hudFrame.Visible then updateRows() end
    local lastTick = 0
    table.insert(ScriptConnections, RunService.Heartbeat:Connect(LPH_NO_VIRTUALIZE(function()
        if not hudFrame or not hudFrame.Visible then return end
        local now = os.clock()
        if (now - lastTick) >= 0.4 then
            lastTick = now
            updateRows()
        end
    end)))
end)()

local AntiAfkActive = false
local AntiAfkIdledConn = nil

local function ApplyAntiAfkState(enabled)
    AntiAfkActive = (enabled == true)
    if AntiAfkIdledConn then
        pcall(_P.X, AntiAfkIdledConn)
        AntiAfkIdledConn = nil
    end

    if not IS_SAFE_EXEC_MODE then
        pcall(function()
            local getconns = getconnections or _NEXARA_GENV.get_signal_connections
            if getconns and LocalPlayer then
                for _, conn in ipairs(getconns(LocalPlayer.Idled)) do
                    if not conn.Function then
                        if AntiAfkActive then
                            if conn.Disable then conn:Disable() elseif conn.Disconnect then conn:Disconnect() end
                        else
                            if conn.Enable then conn:Enable() end
                        end
                    end
                end
            end
        end)
    end

    if AntiAfkActive and LocalPlayer then
        AntiAfkIdledConn = LocalPlayer.Idled:Connect(function()
            if not AntiAfkActive then return end
            pcall(function()
                local vu = game:GetService("VirtualUser")
                vu:CaptureController()
                vu:ClickButton2(Vector2.new())
            end)
            pcall(function()
                VirtualInputManager:SendMouseMoveEvent(1, 1, workspace.CurrentCamera or game)
            end)
        end)
        table.insert(ScriptConnections, AntiAfkIdledConn)
    end
end

local getAttr = game.GetAttribute
if not IS_SAFE_EXEC_MODE then
    pcall(function()
        local g = _NEXARA_GENV
        if setthreadidentity then setthreadidentity(8)
        elseif g.syn and g.syn.set_thread_identity then g.syn.set_thread_identity(8)
        elseif setidentity then setidentity(8) end
    end)
end
do

    local SoundService = game:GetService("SoundService")
    local perkIconCache = {}
    local previewInst = nil
    local previewToken = 0
    local musicChildConn = nil
    local musicAssetConn = nil
    local musicOrigAsset = nil

    local function normalizeAudioId(raw)
        local digits = tostring(raw or ""):match("%d+")
        if not digits or #digits < 5 then return "" end
        return digits
    end

    local function getActiveMatchKiller()
        if IsKiller(LocalPlayer) then
            return ResolveKillerType(LocalPlayer)
        end
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer and IsKiller(p) then
                return ResolveKillerType(p)
            end
        end
        return nil
    end

    local function applyChaseMusicObj(obj)
        if not ScriptRunning or not obj or obj.Name ~= "ChaseMusic" then return end
        local kMap = Config.KillerChaseMusic
        if type(kMap) ~= "table" then return end
        local activeK = getActiveMatchKiller()
        local customId = activeK and normalizeAudioId(kMap[activeK]) or ""
        local wantAsset = customId ~= "" and ("rbxassetid://" .. customId) or nil
        if obj:IsA("AudioPlayer") then
            if musicOrigAsset == nil then
                pcall(function() musicOrigAsset = obj.Asset end)
            end
            local target = wantAsset or musicOrigAsset
            if target and target ~= "" and obj.Asset ~= target then
                pcall(function()
                    obj.Asset = target
                    if obj.IsReady or obj.IsPlaying then
                        obj.TimePosition = 0
                        obj:Play()
                    end
                end)
            end
        elseif obj:IsA("Sound") then
            if musicOrigAsset == nil then
                pcall(function() musicOrigAsset = obj.SoundId end)
            end
            local target = wantAsset or musicOrigAsset
            if target and target ~= "" and obj.SoundId ~= target then
                pcall(function()
                    obj.SoundId = target
                    obj.TimePosition = 0
                    obj:Play()
                end)
            end
        end
    end

    local function watchChaseMusicObj(obj)
        if not obj or obj.Name ~= "ChaseMusic" then return end
        musicOrigAsset = nil
        if musicAssetConn then pcall(_P.X, musicAssetConn); musicAssetConn = nil end
        if obj:IsA("AudioPlayer") then
            pcall(function() musicOrigAsset = obj.Asset end)
            musicAssetConn = obj:GetPropertyChangedSignal("Asset"):Connect(function()
                applyChaseMusicObj(obj)
            end)
        elseif obj:IsA("Sound") then
            pcall(function() musicOrigAsset = obj.SoundId end)
            musicAssetConn = obj:GetPropertyChangedSignal("SoundId"):Connect(function()
                applyChaseMusicObj(obj)
            end)
        end
        applyChaseMusicObj(obj)
    end

    musicChildConn = SoundService.ChildAdded:Connect(function(ch)
        if ScriptRunning and ch and ch.Name == "ChaseMusic" then
            task.defer(watchChaseMusicObj, ch)
        end
    end)
    do
        local existing = SoundService:FindFirstChild("ChaseMusic")
        if existing then watchChaseMusicObj(existing) end
    end

    local function stopPreviewMusic()
        previewToken = previewToken + 1
        if previewInst then
            pcall(function()
                if previewInst.Stop then previewInst:Stop() end
            end)
            pcall(_P.D, previewInst)
            previewInst = nil
        end
    end

    Nexara.PreviewChaseMusic = function(rawId)
        local digits = normalizeAudioId(rawId)
        if digits == "" then
            stopPreviewMusic()
            return false, "Stopped"
        end
        stopPreviewMusic()
        previewToken = previewToken + 1
        local tok = previewToken
        local ok = pcall(function()
            local s = Instance.new("Sound")
            s.Name = "Nexara_ChaseMusicPreview"
            s.SoundId = "rbxassetid://" .. digits
            s.Volume = 0.65
            s.Looped = false
            s.Parent = SoundService
            previewInst = s
            s:Play()
        end)
        task.delay(15, function()
            if tok == previewToken then stopPreviewMusic() end
        end)
        return ok, digits
    end

    Nexara.SetKillerChaseMusic = function(killerKey, rawId)
        if type(killerKey) ~= "string" or killerKey == "" then return "" end
        if type(Config.KillerChaseMusic) ~= "table" then Config.KillerChaseMusic = {} end
        local digits = normalizeAudioId(rawId)
        Config.KillerChaseMusic[killerKey] = (digits ~= "") and digits or nil
        local existing = SoundService:FindFirstChild("ChaseMusic")
        if existing then applyChaseMusicObj(existing) end
        return digits
    end

    Nexara.CleanupKillerMusic = function()
        stopPreviewMusic()
        if musicChildConn then pcall(_P.X, musicChildConn); musicChildConn = nil end
        if musicAssetConn then pcall(_P.X, musicAssetConn); musicAssetConn = nil end
    end

    Nexara.GetKillerPerkIcon = function(perkName)
        if type(perkName) ~= "string" or perkName == "" then return "" end
        if perkIconCache[perkName] ~= nil then return perkIconCache[perkName] end
        local found = ""
        pcall(function()
            local ks = ReplicatedStorage:FindFirstChild("Killers")
            if not ks then return end
            for _, k in ipairs(ks:GetChildren()) do
                local pf = k:FindFirstChild("Perks")
                local node = pf and pf:FindFirstChild(perkName)
                if node then
                    local imgObj = node:FindFirstChild("3") or node:FindFirstChild("1")
                    if imgObj then
                        found = imgObj:IsA("Decal") and (imgObj.Texture or "") or (imgObj.Image or "")
                        break
                    end
                end
            end
        end)
        perkIconCache[perkName] = found
        return found
    end

    Nexara.GetKillerUnlockedPerks = function()
        local owned = {}
        local ok, res = pcall(function()
            local sk = ReplicatedStorage:FindFirstChild("Remotes") and ReplicatedStorage.Remotes:FindFirstChild("ShopKillers")
            local rem = sk and sk:FindFirstChild("GetUnlockedPerks")
            if rem and rem:IsA("RemoteFunction") then
                return rem:InvokeServer()
            end
            return nil
        end)
        if ok and type(res) == "table" then
            for k, v in pairs(res) do
                local lvl = (type(v) == "table") and (tonumber(v.level) or 1) or tonumber(v)
                if lvl and lvl >= 1 then
                    owned[k] = lvl
                end
            end
        end
        return owned
    end

    Nexara.EquipKillerBuild = function(killerKey, perkList)
        if type(killerKey) ~= "string" or type(perkList) ~= "table" then
            return false, { equipped = {}, missing = {}, reason = "Invalid build" }
        end
        if not IsInLobby() then
            return false, { equipped = {}, missing = {}, reason = "Equip perks in Lobby only" }
        end
        local sk = ReplicatedStorage:FindFirstChild("Remotes") and ReplicatedStorage.Remotes:FindFirstChild("ShopKillers")
        local eqRem = sk and sk:FindFirstChild("EquipPerk")
        local unRem = sk and sk:FindFirstChild("UnequipPerk")
        local getEqRem = sk and sk:FindFirstChild("GetEquippedKillerPerks")
        if not (eqRem and unRem) then
            return false, { equipped = {}, missing = {}, reason = "ShopKillers remotes not found" }
        end
        local owned = Nexara.GetKillerUnlockedPerks()
        local toEquip, missing = {}, {}
        for _, pName in ipairs(perkList) do
            if owned[pName] then
                if #toEquip < 3 then table.insert(toEquip, pName) end
            else
                table.insert(missing, pName)
            end
        end
        if #toEquip == 0 then
            return false, { equipped = {}, missing = missing, reason = "No perks in this build are unlocked" }
        end
        local curEq = {}
        if getEqRem and getEqRem:IsA("RemoteFunction") then
            local okE, resE = pcall(getEqRem.InvokeServer, getEqRem, killerKey)
            if okE and type(resE) == "table" then curEq = resE end
        end
        for slot = 1, 3 do
            local slotKey = "perk" .. tostring(slot)
            local want = toEquip[slot]
            local cur = curEq[slotKey]
            local curName = (type(cur) == "table") and cur.name or nil
            if curName and curName ~= want then
                pcall(unRem.FireServer, unRem, killerKey, slotKey)
                task.wait(0.06)
            end
        end
        for slot, pName in ipairs(toEquip) do
            local slotKey = "perk" .. tostring(slot)
            local cur = curEq[slotKey]
            local curName = (type(cur) == "table") and cur.name or nil
            if curName ~= pName then
                pcall(eqRem.FireServer, eqRem, killerKey, pName, slotKey)
                task.wait(0.08)
            end
        end
        return true, { equipped = toEquip, missing = missing }
    end

    local survIconCache = {}
    Nexara.GetSurvivorPerkIcon = function(perkName)
        if type(perkName) ~= "string" or perkName == "" then return "" end
        if survIconCache[perkName] ~= nil then return survIconCache[perkName] end
        local found = ""
        pcall(function()
            local pf = ReplicatedStorage:FindFirstChild("Perks")
            local node = pf and pf:FindFirstChild(perkName)
            if node then
                local imgObj = node:FindFirstChild("3") or node:FindFirstChild("1")
                if imgObj then
                    found = imgObj:IsA("Decal") and (imgObj.Texture or "") or (imgObj.Image or "")
                end
            end
        end)
        survIconCache[perkName] = found
        return found
    end

    Nexara.GetSurvivorOwnedPerks = function()
        local owned = {}
        local ok, res = pcall(function()
            local shop = ReplicatedStorage:FindFirstChild("Remotes") and ReplicatedStorage.Remotes:FindFirstChild("Shop")
            local rem = shop and shop:FindFirstChild("GetOwnedPerks")
            if rem and rem:IsA("RemoteFunction") then
                return rem:InvokeServer()
            end
            return nil
        end)
        if ok and type(res) == "table" then
            for k, v in pairs(res) do
                local lvl = (type(v) == "table") and (tonumber(v.level) or 1) or tonumber(v)
                if lvl and lvl >= 1 then
                    owned[k] = lvl
                end
            end
        end
        return owned
    end

    Nexara.EquipSurvivorBuild = function(perkList)
        if type(perkList) ~= "table" then
            return false, { equipped = {}, missing = {}, reason = "Invalid build" }
        end
        if not IsInLobby() then
            return false, { equipped = {}, missing = {}, reason = "Equip perks in Lobby only" }
        end
        local shop = ReplicatedStorage:FindFirstChild("Remotes") and ReplicatedStorage.Remotes:FindFirstChild("Shop")
        local eqRem = shop and shop:FindFirstChild("EquipPerk")
        local unRem = shop and shop:FindFirstChild("UnequipPerk")
        local getEqRem = shop and shop:FindFirstChild("GetEquippedPerks")
        if not (eqRem and unRem) then
            return false, { equipped = {}, missing = {}, reason = "Shop remotes not found" }
        end
        local owned = Nexara.GetSurvivorOwnedPerks()
        local toEquip, missing = {}, {}
        for _, pName in ipairs(perkList) do
            if owned[pName] then
                if #toEquip < 3 then table.insert(toEquip, pName) end
            else
                table.insert(missing, pName)
            end
        end
        if #toEquip == 0 then
            return false, { equipped = {}, missing = missing, reason = "No perks in this build are unlocked" }
        end
        local curEq = {}
        if getEqRem and getEqRem:IsA("RemoteFunction") then
            local okE, resE = pcall(getEqRem.InvokeServer, getEqRem)
            if okE and type(resE) == "table" then curEq = resE end
        end
        for slot = 1, 3 do
            local want = toEquip[slot]
            local cur = curEq[slot]
            local curName = (type(cur) == "table") and cur.name or nil
            if curName and curName ~= want then
                pcall(unRem.FireServer, unRem, slot)
                task.wait(0.06)
            end
        end
        for slot, pName in ipairs(toEquip) do
            local cur = curEq[slot]
            local curName = (type(cur) == "table") and cur.name or nil
            if curName ~= pName then
                pcall(eqRem.FireServer, eqRem, pName, slot)
                task.wait(0.08)
            end
        end
        return true, { equipped = toEquip, missing = missing }
    end
end
(function()
    local SKIN_SLOTS = { "Head", "Torso", "Legs", "Weapon" }
    local origPreviewLoadouts = {}
    local liveState = setmetatable({}, { __mode = "k" })
    local vmState = setmetatable({}, { __mode = "k" })
    local skinConns = {}
    local cachedDresser = nil
    local cachedBodyColors = nil

    local function restoreExecId()
        if type(setthreadidentity) == "function" then
            pcall(setthreadidentity, 8)
        end
    end

    local function getDresser()
        if cachedDresser ~= nil then return cachedDresser or nil end
        local ok, m = pcall(function()
            local mods = ReplicatedStorage:FindFirstChild("Modules")
            local spec = mods and mods:FindFirstChild("Spectate")
            local d = spec and spec:FindFirstChild("KillerSkinDresser")
            return d and require(d) or nil
        end)
        restoreExecId()
        cachedDresser = (ok and type(m) == "table") and m or false
        return cachedDresser or nil
    end

    local function getBodyColorsMod()
        if cachedBodyColors ~= nil then return cachedBodyColors or nil end
        local ok, m = pcall(function()
            local mods = ReplicatedStorage:FindFirstChild("Modules")
            local km = mods and mods:FindFirstChild("Killers")
            local b = km and km:FindFirstChild("KillerBodyColors")
            return b and require(b) or nil
        end)
        restoreExecId()
        cachedBodyColors = (ok and type(m) == "table") and m or false
        return cachedBodyColors or nil
    end

    local function getKillerFolder(killerKey)
        local kf = ReplicatedStorage:FindFirstChild("Killers")
        return kf and killerKey and kf:FindFirstChild(killerKey) or nil
    end

    local function resolveSlotSkin(killerKey, wantedSkin, slot)
        local kf = getKillerFolder(killerKey)
        local sf = kf and kf:FindFirstChild("Skins")
        if not sf then return nil, nil end
        local target = wantedSkin and sf:FindFirstChild(wantedSkin) or nil
        if target and target:FindFirstChild(slot) then
            return target, wantedSkin
        end
        local def = sf:FindFirstChild("DefaultSkin")
        if def and def:FindFirstChild(slot) then
            return def, "DefaultSkin"
        end
        return nil, nil
    end

    local function capturePreviewBaseline(killerKey, previewModel)
        if not (killerKey and previewModel) or origPreviewLoadouts[killerKey] then return end
        local base = {}
        for _, sl in ipairs(SKIN_SLOTS) do
            base[sl] = previewModel:GetAttribute("applied_" .. sl) or "DefaultSkin"
        end
        origPreviewLoadouts[killerKey] = base
    end

    local function applyToLobbyPreview(killerKey, slotMap)
        local kpm = Workspace:FindFirstChild("KillerPreviewModels")
        local pm = kpm and kpm:FindFirstChild(killerKey)
        if not (pm and pm.Parent) then return false end
        capturePreviewBaseline(killerKey, pm)
        local dresser = getDresser()
        if not (dresser and type(dresser.applyLocal) == "function") then return false end
        local changed = false
        for _, sl in ipairs(SKIN_SLOTS) do
            local want = slotMap[sl]
            if want then
                local _, resolvedName = resolveSlotSkin(killerKey, want, sl)
                if resolvedName then
                    local ok, did = pcall(dresser.applyLocal, pm, killerKey, sl, resolvedName, true)
                    restoreExecId()
                    if ok and did then changed = true end
                end
            end
        end
        return changed
    end

    local function findMatchAtt(root, attName)
        for _, ch in ipairs(root:GetChildren()) do
            if ch:IsA("Attachment") and ch.Name == attName then
                return ch
            elseif not ch:IsA("Accoutrement") and not ch:IsA("Tool") then
                local sub = findMatchAtt(ch, attName)
                if sub then return sub end
            end
        end
        return nil
    end

    local function attachAccClient(char, accClone, scaleOther, scaleY)
        local handle = accClone:FindFirstChild("Handle")
        if not (handle and handle:IsA("BasePart")) then
            accClone:Destroy()
            return
        end
        handle.CanCollide = false
        handle.CanQuery = false
        handle.CanTouch = false
        handle.Massless = true
        accClone:SetAttribute("NexaraSkinInjected", true)
        accClone.Parent = char
        local weldedPart = nil
        for _, att in ipairs(handle:GetChildren()) do
            if att:IsA("Attachment") then
                local charAtt = findMatchAtt(char, att.Name)
                if charAtt and charAtt.Parent and charAtt.Parent:IsA("BasePart") then
                    local w = Instance.new("Weld")
                    w.Name = "AccessoryWeld"
                    w.Part0 = charAtt.Parent
                    w.Part1 = handle
                    w.C0 = charAtt.CFrame
                    w.C1 = att.CFrame
                    w.Parent = handle
                    weldedPart = charAtt.Parent
                    break
                end
            end
        end
        if not weldedPart then
            local head = char:FindFirstChild("Head")
            if head and head:IsA("BasePart") then
                local w = Instance.new("Weld")
                w.Name = "AccessoryWeld"
                w.Part0 = head
                w.Part1 = handle
                w.C0 = CFrame.new(0, 0.5, 0)
                w.C1 = accClone.AttachmentPoint
                w.Parent = handle
                weldedPart = head
            end
        end
        if handle:FindFirstChild("HairAttachment") and (scaleOther ~= 1 or scaleY ~= 1) then
            local sm = handle:FindFirstChildOfClass("SpecialMesh")
            if sm then
                sm.Scale = Vector3.new(sm.Scale.X * scaleOther, sm.Scale.Y * scaleY, sm.Scale.Z * scaleOther)
            end
        end
        return weldedPart
    end

    local function bindLtmSync(st, hostPart, rootInst)
        if not (st and hostPart and hostPart:IsA("BasePart") and rootInst) then return end
        local parts = {}
        local fxOrig = {}
        local function collect(d)
            if d:IsA("BasePart") then
                table.insert(parts, d)
            elseif d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Beam") or d:IsA("Light")
                or d:IsA("Fire") or d:IsA("Smoke") or d:IsA("Sparkles") or d:IsA("Highlight") then
                fxOrig[d] = d.Enabled
            end
        end
        collect(rootInst)
        for _, d in ipairs(rootInst:GetDescendants()) do
            collect(d)
        end
        local function syncNow()
            if not (hostPart and hostPart.Parent) then return end
            local ltm = hostPart.LocalTransparencyModifier
            local vis = ltm < 0.99
            for _, p in ipairs(parts) do
                if p and p.Parent then p.LocalTransparencyModifier = ltm end
            end
            for fx, origEn in pairs(fxOrig) do
                if fx and fx.Parent then fx.Enabled = origEn and vis end
            end
        end
        syncNow()
        table.insert(st.ltmConns, hostPart:GetPropertyChangedSignal("LocalTransparencyModifier"):Connect(syncNow))
    end

    local function restoreLiveCharacter(char)
        if not (char and char.Parent) then return end
        for _, ch in ipairs(char:GetChildren()) do
            if ch:GetAttribute("NexaraSkinInjected") == true then
                pcall(ch.Destroy, ch)
            end
        end
        local head = char:FindFirstChild("Head")
        if head then
            for _, ch in ipairs(head:GetChildren()) do
                if ch:GetAttribute("NexaraSkinInjected") == true then
                    pcall(ch.Destroy, ch)
                end
            end
        end
        local st = liveState[char]
        if st then
            if st.ltmConns then
                for _, cn in ipairs(st.ltmConns) do pcall(cn.Disconnect, cn) end
            end
            for inst, origVal in pairs(st.hiddenParts) do
                if inst and inst.Parent then
                    pcall(function() inst.Transparency = origVal end)
                end
            end
            if st.hiddenLtm then
                for inst, origLtm in pairs(st.hiddenLtm) do
                    if inst and inst.Parent then
                        pcall(function() inst.LocalTransparencyModifier = origLtm end)
                    end
                end
            end
            for inst, origTex in pairs(st.clothes) do
                if inst and inst.Parent then
                    pcall(function()
                        if inst:IsA("Shirt") then inst.ShirtTemplate = origTex
                        elseif inst:IsA("Pants") then inst.PantsTemplate = origTex
                        elseif inst:IsA("Decal") then inst.Texture = origTex end
                    end)
                end
            end
            if st.disabledFx then
                for fx, origEn in pairs(st.disabledFx) do
                    if fx and fx.Parent then pcall(function() fx.Enabled = origEn end) end
                end
            end
            if st.removedCharMeshes then
                for _, cm in ipairs(st.removedCharMeshes) do
                    if cm then pcall(function() cm.Parent = char end) end
                end
            end
            if st.bodyColors then
                local bc = char:FindFirstChild("Body Colors") or char:FindFirstChild("BodyColors")
                if bc and bc:IsA("BodyColors") then
                    pcall(function()
                        bc.HeadColor3 = st.bodyColors.Head
                        bc.TorsoColor3 = st.bodyColors.Torso
                        bc.LeftArmColor3 = st.bodyColors.LeftArm
                        bc.RightArmColor3 = st.bodyColors.RightArm
                        bc.LeftLegColor3 = st.bodyColors.LeftLeg
                        bc.RightLegColor3 = st.bodyColors.RightLeg
                    end)
                end
            end
            liveState[char] = nil
        end
    end

    local function restoreLiveVM(vm)
        if not (vm and vm.Parent) then return end
        for _, ch in ipairs(vm:GetDescendants()) do
            if ch:GetAttribute("NexaraSkinInjected") == true then
                pcall(ch.Destroy, ch)
            end
        end
        local st = vmState[vm]
        if st then
            if st.ltmConns then
                for _, cn in ipairs(st.ltmConns) do pcall(cn.Disconnect, cn) end
            end
            for inst, origT in pairs(st.hiddenParts) do
                if inst and inst.Parent then
                    pcall(function() inst.Transparency = origT end)
                end
            end
            for inst, origTex in pairs(st.clothes) do
                if inst and inst.Parent then
                    pcall(function()
                        if inst:IsA("Shirt") then inst.ShirtTemplate = origTex
                        elseif inst:IsA("Pants") then inst.PantsTemplate = origTex end
                    end)
                end
            end
            if st.disabledFx then
                for fx, origEn in pairs(st.disabledFx) do
                    if fx and fx.Parent then pcall(function() fx.Enabled = origEn end) end
                end
            end
            if st.bodyColors then
                local bc = vm:FindFirstChild("Body Colors") or vm:FindFirstChild("BodyColors")
                if bc and bc:IsA("BodyColors") then
                    pcall(function()
                        bc.HeadColor3 = st.bodyColors.Head
                        bc.TorsoColor3 = st.bodyColors.Torso
                        bc.LeftArmColor3 = st.bodyColors.LeftArm
                        bc.RightArmColor3 = st.bodyColors.RightArm
                        bc.LeftLegColor3 = st.bodyColors.LeftLeg
                        bc.RightLegColor3 = st.bodyColors.RightLeg
                    end)
                end
            end
            vmState[vm] = nil
        end
    end

    local VM_SKIP_PARTS = {
        HumanoidRootPart = true, Camera = true, Beartrap = true, Spear1 = true,
        RootPart = true, ["Left Arm"] = true, ["Right Arm"] = true,
        Head = true, Torso = true, ["Left Leg"] = true, ["Right Leg"] = true,
    }

    local function hideInstTree(st, root, skipPart, guardRevert)
        if not root then return end
        local function handleOne(d)
            if d == skipPart or d:GetAttribute("NexaraSkinInjected") == true then return end
            if d:IsA("BasePart") then
                if d.Transparency < 1 then
                    if st.hiddenParts[d] == nil then st.hiddenParts[d] = d.Transparency end
                    d.Transparency = 1
                end
                if guardRevert and st.ltmConns then
                    table.insert(st.ltmConns, d:GetPropertyChangedSignal("Transparency"):Connect(function()
                        if d and d.Parent and d.Transparency < 1 then
                            d.Transparency = 1
                        end
                    end))
                end
            elseif d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Beam") or d:IsA("Light") then
                if d.Enabled then
                    if st.disabledFx[d] == nil then st.disabledFx[d] = true end
                    d.Enabled = false
                end
            end
        end
        handleOne(root)
        for _, d in ipairs(root:GetDescendants()) do
            handleOne(d)
        end
    end

    local function findClonedNode(srcRoot, cloneRoot, srcNode)
        if srcNode == srcRoot then return cloneRoot end
        local path = {}
        local cur = srcNode
        while cur and cur ~= srcRoot do
            local parent = cur.Parent
            if not parent then return nil end
            local kids = parent:GetChildren()
            local idx = nil
            for i, k in ipairs(kids) do
                if k == cur then idx = i; break end
            end
            if not idx then return nil end
            table.insert(path, 1, idx)
            cur = parent
        end
        if cur ~= srcRoot then return nil end
        local dst = cloneRoot
        for _, idx in ipairs(path) do
            local kids = dst:GetChildren()
            dst = kids[idx]
            if not dst then return nil end
        end
        return dst
    end

    local function prepClonedVMPiece(pc)
        for _, sub in ipairs(pc:GetDescendants()) do
            if sub:IsA("Weld") or sub:IsA("Motor6D") or sub:IsA("WeldConstraint") then
                local p0In = (sub.Part0 == pc) or (sub.Part0 and sub.Part0:IsDescendantOf(pc))
                local p1In = (sub.Part1 == pc) or (sub.Part1 and sub.Part1:IsDescendantOf(pc))
                if not (p0In and p1In) then
                    pcall(sub.Destroy, sub)
                end
            elseif sub:IsA("BasePart") then
                sub.Anchored = false
                sub.CanCollide = false
                sub.CanQuery = false
                sub.CanTouch = false
                sub.Massless = true
                if sub.Name == "Collider" then sub.Transparency = 1 end
            end
        end
        if pc:IsA("BasePart") then
            pc.Anchored = false
            pc.CanCollide = false
            pc.CanQuery = false
            pc.CanTouch = false
            pc.Massless = true
        end
        pc:SetAttribute("NexaraSkinInjected", true)
    end

    local function applyToLiveVM(killerKey, slotMap)
        local cam = Workspace.CurrentCamera
        local vm = cam and cam:FindFirstChild("VM")
        if not (vm and vm.Parent) then return end
        restoreLiveVM(vm)
        local st = { hiddenParts = {}, disabledFx = {}, clothes = {}, bodyColors = nil, ltmConns = {} }
        vmState[vm] = st

        local vmBc = vm:FindFirstChild("Body Colors") or vm:FindFirstChild("BodyColors")
        if vmBc and vmBc:IsA("BodyColors") then
            st.bodyColors = {
                Head = vmBc.HeadColor3, Torso = vmBc.TorsoColor3,
                LeftArm = vmBc.LeftArmColor3, RightArm = vmBc.RightArmColor3,
                LeftLeg = vmBc.LeftLegColor3, RightLeg = vmBc.RightLegColor3,
            }
        end

        local torsoSkin = slotMap.Torso and resolveSlotSkin(killerKey, slotMap.Torso, "Torso") or nil
        if torsoSkin then
            local tf = torsoSkin:FindFirstChild("Torso")
            local skinVM = tf and tf:FindFirstChild("VM")
            local shirt = (skinVM and skinVM:FindFirstChildOfClass("Shirt")) or (tf and tf:FindFirstChildOfClass("Shirt"))
            local vmShirt = vm:FindFirstChildOfClass("Shirt")
            if shirt then
                if vmShirt then
                    st.clothes[vmShirt] = vmShirt.ShirtTemplate
                    pcall(function() vmShirt.ShirtTemplate = shirt.ShirtTemplate end)
                else
                    local sClone = shirt:Clone()
                    sClone:SetAttribute("NexaraSkinInjected", true)
                    sClone.Parent = vm
                end
            elseif vmShirt then
                st.clothes[vmShirt] = vmShirt.ShirtTemplate
                pcall(function() vmShirt.ShirtTemplate = "" end)
            end

            local pants = (skinVM and skinVM:FindFirstChildOfClass("Pants")) or (tf and tf:FindFirstChildOfClass("Pants"))
            local vmPants = vm:FindFirstChildOfClass("Pants")
            if pants then
                if vmPants then
                    st.clothes[vmPants] = vmPants.PantsTemplate
                    pcall(function() vmPants.PantsTemplate = pants.PantsTemplate end)
                else
                    local pClone = pants:Clone()
                    pClone:SetAttribute("NexaraSkinInjected", true)
                    pClone.Parent = vm
                end
            elseif vmPants then
                st.clothes[vmPants] = vmPants.PantsTemplate
                pcall(function() vmPants.PantsTemplate = "" end)
            end

            for _, ch in ipairs(vm:GetChildren()) do
                if ch:GetAttribute("NexaraSkinInjected") ~= true then
                    if ch:IsA("Accessory") or ch:IsA("Accoutrement") or (ch:IsA("BasePart") and not VM_SKIP_PARTS[ch.Name]) then
                        hideInstTree(st, ch, nil, true)
                    elseif ch:IsA("Model") and ch.Name ~= "Melee" and ch.Name ~= "Flask" then
                        hideInstTree(st, ch, nil, true)
                    end
                end
            end
            for _, limbName in ipairs({ "Left Arm", "Right Arm", "Right Leg" }) do
                local liveLimb = vm:FindFirstChild(limbName)
                if liveLimb and liveLimb:IsA("BasePart") then
                    for _, ch in ipairs(liveLimb:GetChildren()) do
                        if ch:GetAttribute("NexaraSkinInjected") ~= true and (ch:IsA("BasePart") or ch:IsA("Model") or ch:IsA("Accessory") or ch:IsA("Accoutrement")) then
                            hideInstTree(st, ch, nil, true)
                        end
                    end
                end
            end

            if skinVM and skinVM:IsA("Model") then
                local skinBc = skinVM:FindFirstChild("Body Colors") or skinVM:FindFirstChild("BodyColors")
                if skinBc and skinBc:IsA("BodyColors") and vmBc and vmBc:IsA("BodyColors") then
                    pcall(function()
                        vmBc.LeftArmColor3 = skinBc.LeftArmColor3
                        vmBc.RightArmColor3 = skinBc.RightArmColor3
                        vmBc.LeftLegColor3 = skinBc.LeftLegColor3
                        vmBc.RightLegColor3 = skinBc.RightLegColor3
                    end)
                end
                for _, limbName in ipairs({ "Left Arm", "Right Arm", "Right Leg" }) do
                    local liveLimb = vm:FindFirstChild(limbName)
                    local skinLimb = skinVM:FindFirstChild(limbName)
                    if liveLimb and liveLimb:IsA("BasePart") and skinLimb and skinLimb:IsA("BasePart") then
                        if st.hiddenParts[liveLimb] == nil then st.hiddenParts[liveLimb] = liveLimb.Transparency end
                        liveLimb.Transparency = skinLimb.Transparency
                    end
                end
                local clonedTops = {}
                local function attachClonedNode(liveLimb, skinLimb, topSrc, anchorSrc)
                    if not (liveLimb and skinLimb and topSrc and anchorSrc) then return end
                    if clonedTops[topSrc] then return end
                    clonedTops[topSrc] = true
                    local relCF = skinLimb.CFrame:ToObjectSpace(anchorSrc.CFrame)
                    local targetCF = liveLimb.CFrame * relCF
                    local delta = targetCF * anchorSrc.CFrame:Inverse()
                    local clone = topSrc:Clone()
                    local anchorClone = findClonedNode(topSrc, clone, anchorSrc)
                    if not (anchorClone and anchorClone:IsA("BasePart")) then
                        clone:Destroy()
                        return
                    end
                    prepClonedVMPiece(clone)
                    if clone:IsA("BasePart") then
                        clone.CFrame = delta * clone.CFrame
                        clone.CastShadow = false
                    end
                    for _, sub in ipairs(clone:GetDescendants()) do
                        if sub:IsA("BasePart") then
                            sub.CFrame = delta * sub.CFrame
                            sub.CastShadow = false
                        end
                    end
                    clone.Parent = vm
                    local w = Instance.new("Weld")
                    w.Name = "Nexara_VMArmWeld"
                    w.Part0 = liveLimb
                    w.Part1 = anchorClone
                    w.C0 = relCF
                    w.C1 = CFrame.new()
                    w:SetAttribute("NexaraSkinInjected", true)
                    w.Parent = liveLimb
                    bindLtmSync(st, liveLimb, clone)
                end

                for _, limbName in ipairs({ "Left Arm", "Right Arm", "Right Leg" }) do
                    local liveLimb = vm:FindFirstChild(limbName)
                    local skinLimb = skinVM:FindFirstChild(limbName)
                    if liveLimb and liveLimb:IsA("BasePart") and skinLimb and skinLimb:IsA("BasePart") then
                        for _, ch in ipairs(skinLimb:GetChildren()) do
                            if ch:IsA("BasePart") then
                                attachClonedNode(liveLimb, skinLimb, ch, ch)
                            elseif ch:IsA("Model") then
                                local anchor = ch.PrimaryPart or ch:FindFirstChildWhichIsA("BasePart", true)
                                if anchor then attachClonedNode(liveLimb, skinLimb, ch, anchor) end
                            end
                        end
                        for _, j in ipairs(skinVM:GetDescendants()) do
                            if (j:IsA("Weld") or j:IsA("Motor6D") or j:IsA("WeldConstraint")) and (j.Part0 == skinLimb or j.Part1 == skinLimb) then
                                local other = (j.Part0 == skinLimb) and j.Part1 or j.Part0
                                if other and other:IsA("BasePart") and other ~= skinLimb then
                                    local top = other
                                    while top and top.Parent ~= skinVM do
                                        top = top.Parent
                                    end
                                    if top and not clonedTops[top] and not VM_SKIP_PARTS[top.Name] and top.Name ~= "Melee" and top.Name ~= "Flask" then
                                        attachClonedNode(liveLimb, skinLimb, top, other)
                                    end
                                end
                            end
                        end
                    end
                end
                local skinFlask = skinVM:FindFirstChild("Flask")
                local liveFlask = vm:FindFirstChild("Flask")
                if skinFlask and skinFlask:IsA("Model") and liveFlask and liveFlask:IsA("Model") then
                    local liveFH = liveFlask:FindFirstChild("FlaskHandle")
                    local skinFH = skinFlask:FindFirstChild("FlaskHandle")
                    if liveFH and liveFH:IsA("BasePart") and skinFH and skinFH:IsA("BasePart") then
                        hideInstTree(st, liveFlask, liveFH, true)
                        local fc = skinFlask:Clone()
                        fc.Name = "Nexara_VMFlask"
                        prepClonedVMPiece(fc)
                        local cFH = fc:FindFirstChild("FlaskHandle")
                        if cFH and cFH:IsA("BasePart") then
                            local delta = liveFH.CFrame * skinFH.CFrame:Inverse()
                            for _, sub in ipairs(fc:GetDescendants()) do
                                if sub:IsA("BasePart") then
                                    sub.CFrame = delta * sub.CFrame
                                    sub.CastShadow = false
                                end
                            end
                            fc.Parent = vm
                            local w = Instance.new("Weld")
                            w.Name = "Nexara_VMFlaskWeld"
                            w.Part0 = liveFH
                            w.Part1 = cFH
                            w.C0 = CFrame.new()
                            w.C1 = CFrame.new()
                            w:SetAttribute("NexaraSkinInjected", true)
                            w.Parent = liveFH
                            bindLtmSync(st, vm:FindFirstChild("Left Arm") or liveFH, fc)
                        else
                            fc:Destroy()
                        end
                    end
                end
            elseif tf then
                for _, item in ipairs(tf:GetChildren()) do
                    if item:IsA("BasePart") and item.Name == "Hat" then
                        local locName = item:GetAttribute("loc")
                        if locName == "Left Arm" or locName == "Right Arm" then
                            local liveHost = vm:FindFirstChild(locName)
                            if liveHost and liveHost:IsA("BasePart") then
                                local pc = item:Clone()
                                prepClonedVMPiece(pc)
                                local delta = liveHost.CFrame * item.CFrame:Inverse()
                                pc.CFrame = liveHost.CFrame
                                for _, sub in ipairs(pc:GetDescendants()) do
                                    if sub:IsA("BasePart") then sub.CFrame = delta * sub.CFrame end
                                end
                                pc.Parent = vm
                                local w = Instance.new("Weld")
                                w.Name = "Nexara_VMArmWeld"
                                w.Part0 = liveHost
                                w.Part1 = pc
                                w.C0 = CFrame.new()
                                w.C1 = CFrame.new()
                                w:SetAttribute("NexaraSkinInjected", true)
                                w.Parent = liveHost
                                bindLtmSync(st, liveHost, pc)
                            end
                        end
                    end
                end
            end
        end

        local wepSkin = slotMap.Weapon and resolveSlotSkin(killerKey, slotMap.Weapon, "Weapon") or nil
        if wepSkin then
            local wf = wepSkin:FindFirstChild("Weapon")
            local vmWepSrc = wf and (wf:FindFirstChild("VMWep") or wf:FindFirstChild("VMwep") or wf:FindFirstChild("Weapon"))
            if vmWepSrc and vmWepSrc:IsA("Model") then
                local melee = vm:FindFirstChild("Melee")
                local handle = melee and melee:FindFirstChild("Handle")
                local origC0 = nil
                if handle and handle:IsA("BasePart") then
                    for _, m in ipairs(handle:GetChildren()) do
                        if m:IsA("Motor6D") and m:GetAttribute("NexaraSkinInjected") ~= true then
                            origC0 = m.C0
                            break
                        end
                    end
                end
                if melee then
                    hideInstTree(st, melee, handle, true)
                else
                    local origWep = vm:FindFirstChild("VMwep", true) or vm:FindFirstChild("VMWep", true) or vm:FindFirstChild("Weapon", true)
                    if origWep and origWep:GetAttribute("NexaraSkinInjected") ~= true then
                        hideInstTree(st, origWep, nil, true)
                    end
                end
                local attachTo = (handle and handle:IsA("BasePart")) and handle or (vm:FindFirstChild("Right Arm") or vm:FindFirstChild("RightHand"))
                if attachTo and attachTo:IsA("BasePart") then
                    local clone = vmWepSrc:Clone()
                    clone.Name = "Nexara_VMWep"
                    clone:SetAttribute("NexaraSkinInjected", true)
                        for _, d in ipairs(clone:GetDescendants()) do
                            if d:IsA("BasePart") then
                                d.Anchored = false
                                d.CanCollide = false
                                d.CanQuery = false
                                d.CanTouch = false
                                d.Massless = true
                                d.CastShadow = false
                            end
                        end
                    local pp = clone.PrimaryPart or clone:FindFirstChild("Main") or clone:FindFirstChildWhichIsA("BasePart", true)
                    if pp then
                        clone.PrimaryPart = pp
                        local offsetCF = pp:GetAttribute("loc")
                        if typeof(offsetCF) ~= "CFrame" then
                            local posAttr = clone:GetAttribute("position")
                            local oriAttr = clone:GetAttribute("orientation")
                            if typeof(posAttr) == "Vector3" and typeof(oriAttr) == "Vector3" then
                                offsetCF = CFrame.new(posAttr) * CFrame.Angles(math.rad(oriAttr.X), math.rad(oriAttr.Y), math.rad(oriAttr.Z))
                            else
                                offsetCF = origC0 or CFrame.new()
                            end
                        end
                        clone:PivotTo(attachTo.CFrame * offsetCF)
                        clone.Parent = (melee and melee.Parent) and melee or vm
                        local m6 = Instance.new("Motor6D")
                        m6.Name = "Nexara_VMWepMotor"
                        m6.Part0 = attachTo
                        m6.Part1 = pp
                        m6.C0 = offsetCF
                        m6.C1 = CFrame.new()
                        m6:SetAttribute("NexaraSkinInjected", true)
                        m6.Parent = attachTo
                        bindLtmSync(st, vm:FindFirstChild("Right Arm") or attachTo, clone)
                    else
                        clone:Destroy()
                    end
                end
            end
        end
    end

    local function applyToLiveCharacter(char, killerKey, slotMap)
        if not (char and char.Parent and killerKey) then return end
        restoreLiveCharacter(char)
        local kf = getKillerFolder(killerKey)
        if not kf then return end
        local scaleY = kf:GetAttribute("HairScaleY") or 1
        local scaleOther = kf:GetAttribute("HairScaleOther") or 1
        local st = { hiddenParts = {}, hiddenLtm = {}, disabledFx = {}, removedCharMeshes = {}, clothes = {}, bodyColors = nil, ltmConns = {} }
        liveState[char] = st

        local bc = char:FindFirstChild("Body Colors") or char:FindFirstChild("BodyColors")
        if bc and bc:IsA("BodyColors") then
            st.bodyColors = {
                Head = bc.HeadColor3, Torso = bc.TorsoColor3,
                LeftArm = bc.LeftArmColor3, RightArm = bc.RightArmColor3,
                LeftLeg = bc.LeftLegColor3, RightLeg = bc.RightLegColor3,
            }
        end

        local MASKED_NAMES = {
            Richard = true, Cobra = true, Richter = true, Tony = true,
            Rabbit = true, Alex = true, Brandon = true,
        }
        local activeMaskedAcc = nil
        if killerKey == "Masked" then
            for _, ch in ipairs(char:GetChildren()) do
                if ch:IsA("Accessory") and MASKED_NAMES[ch.Name] then
                    local h = ch:FindFirstChild("Handle")
                    if h and h:IsA("BasePart") and h.Transparency < 1 then
                        activeMaskedAcc = ch.Name
                        break
                    end
                end
            end
            activeMaskedAcc = activeMaskedAcc or "Richard"
        end

        local changeBody = (slotMap.Head ~= nil or slotMap.Torso ~= nil or slotMap.Legs ~= nil)
        if changeBody then
            for _, ch in ipairs(char:GetChildren()) do
                if ch:GetAttribute("NexaraSkinInjected") ~= true then
                    if ch:IsA("CharacterMesh") then
                        table.insert(st.removedCharMeshes, ch)
                        ch.Parent = nil
                    elseif ch:IsA("Accessory") or ch:IsA("Accoutrement") or (ch:IsA("BasePart") and ch.Name == "Hat") then
                        hideInstTree(st, ch, nil)
                    end
                end
            end
        end

        local bcMod = getBodyColorsMod()
        for _, sl in ipairs(SKIN_SLOTS) do
            local want = slotMap[sl]
            if want then
                local skinFolder = resolveSlotSkin(killerKey, want, sl)
                local slotFolder = skinFolder and skinFolder:FindFirstChild(sl)
                if slotFolder then
                    local shirt = slotFolder:FindFirstChildOfClass("Shirt")
                    if shirt then
                        local curS = char:FindFirstChildOfClass("Shirt")
                        if curS then
                            if st.clothes[curS] == nil then st.clothes[curS] = curS.ShirtTemplate end
                            pcall(function() curS.ShirtTemplate = shirt.ShirtTemplate end)
                        else
                            local sc = shirt:Clone()
                            sc:SetAttribute("NexaraSkinInjected", true)
                            sc.Parent = char
                        end
                    elseif sl == "Torso" then
                        local curS = char:FindFirstChildOfClass("Shirt")
                        if curS then
                            if st.clothes[curS] == nil then st.clothes[curS] = curS.ShirtTemplate end
                            local modelShirt = skinFolder:FindFirstChild("Model") and skinFolder.Model:FindFirstChildOfClass("Shirt")
                            pcall(function() curS.ShirtTemplate = modelShirt and modelShirt.ShirtTemplate or "" end)
                        end
                    end
                    local pants = slotFolder:FindFirstChildOfClass("Pants")
                    if pants then
                        local curP = char:FindFirstChildOfClass("Pants")
                        if curP then
                            if st.clothes[curP] == nil then st.clothes[curP] = curP.PantsTemplate end
                            pcall(function() curP.PantsTemplate = pants.PantsTemplate end)
                        else
                            local pc = pants:Clone()
                            pc:SetAttribute("NexaraSkinInjected", true)
                            pc.Parent = char
                        end
                    elseif sl == "Legs" then
                        local curP = char:FindFirstChildOfClass("Pants")
                        if curP then
                            if st.clothes[curP] == nil then st.clothes[curP] = curP.PantsTemplate end
                            local modelPants = skinFolder:FindFirstChild("Model") and skinFolder.Model:FindFirstChildOfClass("Pants")
                            pcall(function() curP.PantsTemplate = modelPants and modelPants.PantsTemplate or "" end)
                        end
                    end
                    if sl ~= "Weapon" then
                        local items = {}
                        for _, item in ipairs(slotFolder:GetChildren()) do
                            table.insert(items, item)
                        end
                        local hair = slotFolder:FindFirstChild("Hair")
                        if hair and hair:IsA("Folder") then
                            for _, item in ipairs(hair:GetChildren()) do
                                table.insert(items, item)
                            end
                        end
                        for _, item in ipairs(items) do
                            if item:IsA("CharacterMesh") then
                                local cmc = item:Clone()
                                cmc:SetAttribute("NexaraSkinInjected", true)
                                cmc.Parent = char
                            elseif item:IsA("Accessory") then
                                if killerKey == "Masked" and sl == "Head" and MASKED_NAMES[item.Name] and item.Name ~= activeMaskedAcc then
                                else
                                    local ac = item:Clone()
                                    local wp = attachAccClient(char, ac, scaleOther, scaleY)
                                    if wp then bindLtmSync(st, wp, ac) end
                                end
                            elseif item:IsA("BasePart") and item.Name == "Hat" then
                                local locName = item:GetAttribute("loc")
                                local hostPart = locName and char:FindFirstChild(locName)
                                if hostPart and hostPart:IsA("BasePart") then
                                    local hc = item:Clone()
                                    prepClonedVMPiece(hc)
                                    local delta = hostPart.CFrame * item.CFrame:Inverse()
                                    hc.CFrame = hostPart.CFrame
                                    for _, d in ipairs(hc:GetDescendants()) do
                                        if d:IsA("BasePart") then d.CFrame = delta * d.CFrame end
                                    end
                                    hc.Parent = char
                                    local w = Instance.new("Weld")
                                    w.Part0 = hostPart
                                    w.Part1 = hc
                                    w.C0 = CFrame.new()
                                    w.C1 = CFrame.new()
                                    w.Parent = hc
                                    bindLtmSync(st, hostPart, hc)
                                end
                            end
                        end
                    else
                        local wepSrc = slotFolder:FindFirstChild("Weapon") or slotFolder:FindFirstChild("Model")
                        if wepSrc and wepSrc:IsA("Model") then
                            local origWepC0, origWepC1 = CFrame.new(), CFrame.new()
                            for _, nm in ipairs({ "Weapon", "WeaponHolder", "Spear" }) do
                                local ow = char:FindFirstChild(nm)
                                if ow and ow:GetAttribute("NexaraSkinInjected") ~= true then
                                    for _, d in ipairs(ow:GetDescendants()) do
                                        if d:IsA("Motor6D") and d.Part0 and (d.Part0.Name == "Right Arm" or d.Part0.Name == "RightHand") then
                                            origWepC0 = d.C0
                                            origWepC1 = d.C1
                                            break
                                        end
                                    end
                                    hideInstTree(st, ow, nil)
                                end
                            end
                            local rArm = char:FindFirstChild("Right Arm") or char:FindFirstChild("RightHand")
                            local wc = wepSrc:Clone()
                            wc.Name = "Nexara_KillerWeapon"
                            wc:SetAttribute("NexaraSkinInjected", true)
                            for _, d in ipairs(wc:GetDescendants()) do
                                if d:IsA("BasePart") then
                                    d.Anchored = false
                                    d.CanCollide = false
                                    d.CanQuery = false
                                    d.CanTouch = false
                                    d.Massless = true
                                end
                            end
                            local pp = wc.PrimaryPart or wc:FindFirstChildWhichIsA("BasePart", true)
                            if rArm and rArm:IsA("BasePart") and pp then
                                wc.PrimaryPart = pp
                                wc:PivotTo(rArm.CFrame * origWepC0 * origWepC1:Inverse())
                                wc.Parent = char
                                local m6 = Instance.new("Motor6D")
                                m6.Part0 = rArm
                                m6.Part1 = pp
                                m6.C0 = origWepC0
                                m6.C1 = origWepC1
                                m6.Parent = pp
                                bindLtmSync(st, rArm, wc)
                            else
                                wc:Destroy()
                            end
                        end
                    end
                    local faceVal = slotFolder:FindFirstChild("FaceDecal")
                    if faceVal and faceVal:IsA("StringValue") then
                        local head = char:FindFirstChild("Head")
                        if head and head:IsA("BasePart") then
                            local curF = head:FindFirstChild("Face") or head:FindFirstChild("face")
                            if curF and curF:IsA("Decal") then
                                if st.clothes[curF] == nil then st.clothes[curF] = curF.Texture end
                                curF.Texture = faceVal.Value
                            else
                                local fd = Instance.new("Decal")
                                fd.Name = "Face"
                                fd.Texture = faceVal.Value
                                fd:SetAttribute("NexaraSkinInjected", true)
                                fd.Parent = head
                            end
                        end
                    end
                    if bcMod and type(bcMod.apply) == "function" then
                        pcall(bcMod.apply, char, sl, skinFolder)
                        restoreExecId()
                    end
                end
            end
        end
        if changeBody or slotMap.Weapon ~= nil then
            table.insert(st.ltmConns, char.ChildAdded:Connect(function(ch)
                if not ScriptRunning or liveState[char] ~= st or not ch or ch:GetAttribute("NexaraSkinInjected") == true then return end
                task.defer(function()
                    if not ScriptRunning or liveState[char] ~= st or not ch or not ch.Parent or ch:GetAttribute("NexaraSkinInjected") == true then return end
                    if changeBody then
                        if ch:IsA("CharacterMesh") then
                            table.insert(st.removedCharMeshes, ch)
                            ch.Parent = nil
                            return
                        elseif ch:IsA("Accessory") or ch:IsA("Accoutrement") or (ch:IsA("BasePart") and ch.Name == "Hat") then
                            hideInstTree(st, ch, nil)
                            return
                        end
                    end
                    if slotMap.Weapon ~= nil and (ch.Name == "Weapon" or ch.Name == "WeaponHolder" or ch.Name == "Spear") then
                        hideInstTree(st, ch, nil)
                    end
                end)
            end))
        end
        applyToLiveVM(killerKey, slotMap)
    end

    local function syncKillerKey(killerKey)
        if type(Config.KillerSkinOverrides) ~= "table" then Config.KillerSkinOverrides = {} end
        local ov = Config.KillerSkinOverrides[killerKey]
        if type(ov) ~= "table" then return end
        local slotMap = {
            Head = ov.Full or ov.Head,
            Torso = ov.Full or ov.Torso,
            Legs = ov.Full or ov.Legs,
            Weapon = ov.Weapon or ov.Full,
        }
        if not (slotMap.Head or slotMap.Torso or slotMap.Legs or slotMap.Weapon) then return end
        applyToLobbyPreview(killerKey, slotMap)
        if not IsInLobby() and IsKiller(LocalPlayer) then
            local myK = ResolveKillerType(LocalPlayer)
            if myK == killerKey and LocalPlayer.Character then
                applyToLiveCharacter(LocalPlayer.Character, killerKey, slotMap)
            end
        end
    end

    Nexara.ApplyKillerSkin = function(killerKey, skinName, mode)
        if type(killerKey) ~= "string" or type(skinName) ~= "string" then return false, "Invalid selection" end
        if type(Config.KillerSkinOverrides) ~= "table" then Config.KillerSkinOverrides = {} end
        local ov = Config.KillerSkinOverrides[killerKey]
        if type(ov) ~= "table" then
            ov = {}
            Config.KillerSkinOverrides[killerKey] = ov
        end
        if mode == "Weapon" then
            ov.Weapon = skinName
        else
            ov.Full = skinName
            ov.Head = skinName
            ov.Torso = skinName
            ov.Legs = skinName
            local kf = getKillerFolder(killerKey)
            local sf = kf and kf:FindFirstChild("Skins")
            local sk = sf and sf:FindFirstChild(skinName)
            if sk and sk:FindFirstChild("Weapon") then
                ov.Weapon = skinName
            elseif not ov.Weapon then
                ov.Weapon = "DefaultSkin"
            end
        end
        syncKillerKey(killerKey)
        if _G.Nexara_ScheduleAutoSave then pcall(_G.Nexara_ScheduleAutoSave) end
        return true, ov
    end

    Nexara.ResetKillerSkin = function(killerKey, mode)
        if type(killerKey) ~= "string" then return false end
        if type(Config.KillerSkinOverrides) ~= "table" then Config.KillerSkinOverrides = {} end
        local base = origPreviewLoadouts[killerKey] or { Head = "DefaultSkin", Torso = "DefaultSkin", Legs = "DefaultSkin", Weapon = "DefaultSkin" }
        if mode == "Weapon" then
            local ov = Config.KillerSkinOverrides[killerKey]
            if type(ov) == "table" then
                ov.Weapon = nil
                if not ov.Full then Config.KillerSkinOverrides[killerKey] = nil end
            end
            applyToLobbyPreview(killerKey, { Weapon = base.Weapon or "DefaultSkin" })
            if not IsInLobby() and IsKiller(LocalPlayer) and ResolveKillerType(LocalPlayer) == killerKey and LocalPlayer.Character then
                local curOv = Config.KillerSkinOverrides[killerKey]
                if curOv then syncKillerKey(killerKey) else
                    restoreLiveCharacter(LocalPlayer.Character)
                    local vm = Workspace.CurrentCamera and Workspace.CurrentCamera:FindFirstChild("VM")
                    if vm then restoreLiveVM(vm) end
                end
            end
        else
            Config.KillerSkinOverrides[killerKey] = nil
            applyToLobbyPreview(killerKey, base)
            if not IsInLobby() and IsKiller(LocalPlayer) and ResolveKillerType(LocalPlayer) == killerKey then
                if LocalPlayer.Character then restoreLiveCharacter(LocalPlayer.Character) end
                local vm = Workspace.CurrentCamera and Workspace.CurrentCamera:FindFirstChild("VM")
                if vm then restoreLiveVM(vm) end
            end
        end
        if _G.Nexara_ScheduleAutoSave then pcall(_G.Nexara_ScheduleAutoSave) end
        return true
    end

    Nexara.GetKillerSkinLoadout = function(killerKey)
        local ov = (type(Config.KillerSkinOverrides) == "table") and Config.KillerSkinOverrides[killerKey] or nil
        if type(ov) == "table" then
            return { Full = ov.Full, Weapon = ov.Weapon, Active = (ov.Full ~= nil or ov.Weapon ~= nil) }
        end
        return { Full = nil, Weapon = nil, Active = false }
    end

    Nexara.SyncKillerSkinsNow = function()
        if type(Config.KillerSkinOverrides) ~= "table" then return end
        for kKey in pairs(Config.KillerSkinOverrides) do
            pcall(syncKillerKey, kKey)
        end
    end

    local charWatchConns = {}

    local function bindSkinWatchers()
        local function scheduleCharSync(ch, delaySec)
            task.delay(delaySec or 0.4, function()
                if not ScriptRunning or not ch or not ch.Parent or LocalPlayer.Character ~= ch then return end
                if not IsInLobby() and IsKiller(LocalPlayer) then
                    local myK = ResolveKillerType(LocalPlayer)
                    if myK then syncKillerKey(myK) end
                end
            end)
        end
        local function watchChar(ch)
            for _, c in ipairs(charWatchConns) do pcall(c.Disconnect, c) end
            table.clear(charWatchConns)
            if not ch then return end
            scheduleCharSync(ch, 0.8)
            table.insert(charWatchConns, ch:GetAttributeChangedSignal("MorphedKiller"):Connect(function()
                scheduleCharSync(ch, 0.35)
            end))
            table.insert(charWatchConns, ch:GetAttributeChangedSignal("RoundScriptsActive"):Connect(function()
                if ch:GetAttribute("RoundScriptsActive") == true then
                    scheduleCharSync(ch, 0.35)
                end
            end))
        end
        if LocalPlayer.Character then watchChar(LocalPlayer.Character) end
        table.insert(skinConns, LocalPlayer.CharacterAdded:Connect(watchChar))
        local cam = Workspace.CurrentCamera
        if cam then
            table.insert(skinConns, cam.ChildAdded:Connect(function(child)
                if not ScriptRunning or child.Name ~= "VM" then return end
                task.delay(0.2, function()
                    if not ScriptRunning or not child.Parent or IsInLobby() or not IsKiller(LocalPlayer) then return end
                    local myK = ResolveKillerType(LocalPlayer)
                    local ov = myK and type(Config.KillerSkinOverrides) == "table" and Config.KillerSkinOverrides[myK]
                    if type(ov) == "table" then
                        syncKillerKey(myK)
                    end
                end)
            end))
        end
        local kpm = Workspace:FindFirstChild("KillerPreviewModels")
        if kpm then
            table.insert(skinConns, kpm.ChildAdded:Connect(function(child)
                task.delay(0.4, function()
                    if ScriptRunning and child and child.Parent then
                        syncKillerKey(child.Name)
                    end
                end)
            end))
        end
    end
    bindSkinWatchers()

    Nexara.CleanupKillerSkins = function()
        for _, c in ipairs(charWatchConns) do pcall(c.Disconnect, c) end
        table.clear(charWatchConns)
        for _, c in ipairs(skinConns) do pcall(c.Disconnect, c) end
        table.clear(skinConns)
        for kKey, base in pairs(origPreviewLoadouts) do
            pcall(applyToLobbyPreview, kKey, base)
        end
        if LocalPlayer and LocalPlayer.Character then
            pcall(restoreLiveCharacter, LocalPlayer.Character)
        end
        local vm = Workspace.CurrentCamera and Workspace.CurrentCamera:FindFirstChild("VM")
        if vm then pcall(restoreLiveVM, vm) end
    end
end)()
;(function()
    local PathfindingService = game:GetService("PathfindingService")
    local HttpService = game:GetService("HttpService")
    local Teams = game:GetService("Teams")
    local farmToken = 0
    local workerActive = false
    local attackReadyAt = 0
    local farmConns = {}

    local function isKillerReadyForFarm(allowCarryImmobile)
        if not ScriptRunning or IsInLobby() or not IsKiller(LocalPlayer) then return nil end
        if IsCutsceneActive and IsCutsceneActive() then return nil end
        local ch = LocalPlayer.Character
        local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
        local hum = ch and ch:FindFirstChildOfClass("Humanoid")
        if not (ch and hrp and hum) or hum.Health <= 0 then return nil end
        if ch:GetAttribute("IsStunned") == true then return nil end
        if ch:GetAttribute("Immobile") == true and not (allowCarryImmobile and ch:GetAttribute("IsCarrying") == true) then return nil end
        return ch, hrp, hum
    end

    local function gatherFarmTargets(wantDowned)
        local targets = {}
        local seen = {}
        local function addCand(ch)
            if not ch or seen[ch] or not ch.Parent then return end
            seen[ch] = true
            local hrp = ch:FindFirstChild("HumanoidRootPart")
            local hum = ch:FindFirstChildOfClass("Humanoid")
            if not (hrp and hum) or hum.Health <= 0 then return end
            if ch:GetAttribute("IsCarried") == true or ch:GetAttribute("IsHooked") == true then return end
            local hProg = ch:GetAttribute("HookedProgress")
            if type(hProg) == "number" and hProg < 2 then return end
            local plr = Players:GetPlayerFromCharacter(ch)
            if plr and IsPlayerDead and IsPlayerDead(plr) then return end
            if ch:GetAttribute("IsDead") == true or ch:GetAttribute("Dead") == true or ch:GetAttribute("Sacrificed") == true or ch:GetAttribute("Eliminated") == true or ch:FindFirstChild("Died") then
                return
            end
            if CollectionService and (CollectionService:HasTag(ch, "Dead") or CollectionService:HasTag(ch, "Sacrificed")) then
                return
            end
            local isDown = (ch:GetAttribute("Knocked") == true) or (hum.Health <= 20)
            if wantDowned then
                if isDown then table.insert(targets, { char = ch, hrp = hrp, hum = hum }) end
            else
                if not isDown and ch:GetAttribute("Iframes") ~= true then
                    table.insert(targets, { char = ch, hrp = hrp, hum = hum })
                end
            end
        end
        local sTeam = Teams and Teams:FindFirstChild("Survivors")
        if sTeam then
            for _, p in ipairs(sTeam:GetPlayers()) do
                if p ~= LocalPlayer and p.Character then addCand(p.Character) end
            end
        end
        if CollectionService then
            for _, tag in ipairs({ "SurvivorBot", "CarryTestDummy" }) do
                for _, ch in ipairs(CollectionService:GetTagged(tag)) do addCand(ch) end
            end
        end
        return targets
    end

    local function findNearestTarget(hrp, wantDowned)
        local best, bestD = nil, math.huge
        local myPos = hrp.Position
        for _, item in ipairs(gatherFarmTargets(wantDowned)) do
            local d = (item.hrp.Position - myPos).Magnitude
            if d < bestD then bestD = d; best = item end
        end
        return best, bestD
    end

    local function isHookPointOccupied(hp)
        if not hp or not hp:IsA("BasePart") or not hp.Parent then return true end
        if CollectionService:HasTag(hp, "doing action") then return true end
        local p = hp.Parent
        if CollectionService:HasTag(p, "doing action") or CollectionService:HasTag(p, "Blocked") then return true end
        if p:GetAttribute("Broken") == true or p:GetAttribute("Occupied") == true or p:GetAttribute("Hooked") == true or p:GetAttribute("Regressing") == true then
            return true
        end
        local pos = hp.Position
        local sTeam = Teams and Teams:FindFirstChild("Survivors")
        if sTeam then
            for _, plr in ipairs(sTeam:GetPlayers()) do
                local c = plr.Character
                local h = c and c:FindFirstChild("HumanoidRootPart")
                if h and c:GetAttribute("IsHooked") == true and (h.Position - pos).Magnitude <= 7 then
                    return true
                end
            end
        end
        for _, tag in ipairs({ "SurvivorBot", "CarryTestDummy" }) do
            for _, c in ipairs(CollectionService:GetTagged(tag)) do
                local h = c:FindFirstChild("HumanoidRootPart")
                if h and c:GetAttribute("IsHooked") == true and (h.Position - pos).Magnitude <= 7 then
                    return true
                end
            end
        end
        return false
    end

    local function findNearestFreeHook(pos)
        local best, bestD = nil, math.huge
        for _, hp in ipairs(CollectionService:GetTagged("HookPoint")) do
            if not isHookPointOccupied(hp) then
                local d = (hp.Position - pos).Magnitude
                if d < bestD then bestD = d; best = hp end
            end
        end
        return best, bestD
    end

    local function buildFarmRayParams(ch)
        local rp = RaycastParams.new()
        rp.FilterType = Enum.RaycastFilterType.Exclude
        rp.RespectCanCollide = true
        rp.IgnoreWater = true
        local excl = { ch }
        for _, p in ipairs(Players:GetPlayers()) do
            if p.Character and p.Character ~= ch then
                excl[#excl + 1] = p.Character
            end
        end
        if CollectionService then
            for _, tag in ipairs({ "SurvivorBot", "CarryTestDummy" }) do
                for _, b in ipairs(CollectionService:GetTagged(tag)) do
                    excl[#excl + 1] = b
                end
            end
        end
        if Workspace.CurrentCamera then excl[#excl + 1] = Workspace.CurrentCamera end
        rp.FilterDescendantsInstances = excl
        return rp
    end

    local blinkReadyAt = 0

    local function buildFarmOverlapParams(rp)
        local op = OverlapParams.new()
        op.FilterType = Enum.RaycastFilterType.Exclude
        op.RespectCanCollide = true
        op.FilterDescendantsInstances = rp.FilterDescendantsInstances
        return op
    end

    local function findLungeWallPoint(cur, goal, stopDist, rp, op, standOffDist)
        local directEnd = Vector3.new(goal.X, goal.Y + 0.6, goal.Z)
        local dv = directEnd - cur
        local d3 = dv.Magnitude
        if d3 <= 42 then
            local flat = Vector3.new(goal.X - cur.X, 0, goal.Z - cur.Z)
            local standOff = standOffDist or math.min((stopDist or 2.8) - 0.3, 1.0)
            local back = (flat.Magnitude > standOff) and (flat.Unit * standOff) or Vector3.zero
            local cand = Vector3.new(goal.X - back.X, goal.Y + 0.6, goal.Z - back.Z)
            if (cand - cur).Magnitude <= 42 and #Workspace:GetPartBoundsInBox(CFrame.new(cand), Vector3.new(1.3, 3.4, 1.3), op) == 0 then
                return cand
            end
            if #Workspace:GetPartBoundsInBox(CFrame.new(directEnd), Vector3.new(1.3, 3.4, 1.3), op) == 0 then
                return directEnd
            end
            return nil
        end
        local dir = dv.Unit
        for _, dist in ipairs({ 42, 36, 30, 24, 18 }) do
            local p = cur + dir * dist
            local gHit = Workspace:Raycast(Vector3.new(p.X, p.Y + 6, p.Z), Vector3.new(0, -18, 0), rp)
            local ly = gHit and math.clamp(gHit.Position.Y + 3.1, cur.Y - 12, cur.Y + 12) or p.Y
            local cand = Vector3.new(p.X, ly, p.Z)
            local cv = cand - cur
            if cv.Magnitude > 42 then cand = cur + cv.Unit * 42 end
            if #Workspace:GetPartBoundsInBox(CFrame.new(cand), Vector3.new(1.3, 3.4, 1.3), op) == 0 then
                return cand
            end
        end
        return nil
    end

    local function pickSkyBlink(cur, goal, rp)
        local flatDist = Vector3.new(goal.X - cur.X, 0, goal.Z - cur.Z).Magnitude
        local skyY = math.max(cur.Y, goal.Y) + 22
        if (skyY - cur.Y) > 34 then return nil end
        local upHit = Workspace:Raycast(cur, Vector3.new(0, (skyY - cur.Y) + 2, 0), rp)
        if upHit then return nil end
        local topA = Vector3.new(cur.X, skyY, cur.Z)
        local topB = Vector3.new(goal.X, skyY, goal.Z)
        local acrossVec = topB - topA
        if acrossVec.Magnitude > 0.1 and Workspace:Raycast(topA, acrossVec, rp) then return nil end
        if Workspace:Raycast(topB, Vector3.new(0, (goal.Y + 1.5) - skyY, 0), rp) then return nil end
        if flatDist > 8 and cur.Y < skyY - 6 then
            return topA
        elseif flatDist > 4.2 then
            local d = acrossVec.Magnitude
            local s = math.min(d, 35)
            return Vector3.new(cur.X, skyY, cur.Z) + acrossVec.Unit * s
        end
        local downPos = Vector3.new(goal.X, goal.Y + 0.8, goal.Z)
        local dv = downPos - cur
        if dv.Magnitude > 35 then
            return cur + dv.Unit * 35
        end
        return downPos
    end

    local function pathMoveTo(tok, getGoalPos, stopDist, maxSec, abortFn, lungeRem, standOffDist, allowCarryImmobile)
        local t0 = os.clock()
        local rp, op, rpChar = nil, nil, nil
        local skyBlockedUntil = 0
        local lungeBlockedUntil = 0
        local rbStreak = 0
        while (os.clock() - t0) < (maxSec or 25) do
            if farmToken ~= tok then return false end
            if not (Config.Killer_AutoKillAll or Config.Killer_AutoHookTP) then return false end
            if abortFn and abortFn() then return false end
            local ch, hrp, hum = isKillerReadyForFarm(allowCarryImmobile)
            if not (ch and hrp and hum) then return false end
            if rpChar ~= ch then
                rp = buildFarmRayParams(ch)
                op = buildFarmOverlapParams(rp)
                rpChar = ch
            end
            if hrp.Anchored then
                while farmToken == tok and hrp.Parent and hrp.Anchored and (os.clock() - t0) < (maxSec or 25) do
                    RunService.Heartbeat:Wait()
                end
                if farmToken ~= tok or not hrp.Parent then return false end
                blinkReadyAt = math.max(blinkReadyAt, os.clock() + 0.35)
                continue
            end
            local cur = hrp.Position
            local goal = getGoalPos()
            if not goal then return false end
            local flatDist = Vector3.new(goal.X - cur.X, 0, goal.Z - cur.Z).Magnitude
            if flatDist <= (stopDist or 2.8) and math.abs(goal.Y - cur.Y) <= 6.5 then
                hrp.AssemblyLinearVelocity = Vector3.zero
                hrp.AssemblyAngularVelocity = Vector3.zero
                return true
            end
            while farmToken == tok and os.clock() < blinkReadyAt and (os.clock() - t0) < (maxSec or 25) do
                if not (Config.Killer_AutoKillAll or Config.Killer_AutoHookTP) then return false end
                if abortFn and abortFn() then return false end
                if not hrp.Parent then return false end
                if hrp.Anchored then break end
                local gNow = getGoalPos()
                if not gNow then return false end
                if Vector3.new(gNow.X - hrp.Position.X, 0, gNow.Z - hrp.Position.Z).Magnitude <= (stopDist or 2.8) and math.abs(gNow.Y - hrp.Position.Y) <= 6.5 then
                    hrp.AssemblyLinearVelocity = Vector3.zero
                    hrp.AssemblyAngularVelocity = Vector3.zero
                    return true
                end
                hrp.AssemblyLinearVelocity = Vector3.zero
                RunService.Heartbeat:Wait()
            end
            if farmToken ~= tok or not hrp.Parent then return false end
            if hrp.Anchored then continue end
            cur = hrp.Position
            goal = getGoalPos()
            if not goal then return false end
            flatDist = Vector3.new(goal.X - cur.X, 0, goal.Z - cur.Z).Magnitude
            if flatDist <= (stopDist or 2.8) and math.abs(goal.Y - cur.Y) <= 6.5 then
                hrp.AssemblyLinearVelocity = Vector3.zero
                hrp.AssemblyAngularVelocity = Vector3.zero
                return true
            end

            local nx = nil
            local usedSky = false
            local usedLungeWall = false
            local fallbackWp = nil
            local directEnd = Vector3.new(goal.X, goal.Y + 0.6, goal.Z)
            local d3 = (directEnd - cur).Magnitude
            if d3 <= 35 then
                local flat = Vector3.new(goal.X - cur.X, 0, goal.Z - cur.Z)
                local standOff = standOffDist or math.min((stopDist or 2.8) - 0.3, 1.0)
                local back = (flat.Magnitude > standOff) and (flat.Unit * standOff) or Vector3.zero
                local cand = Vector3.new(goal.X - back.X, goal.Y + 0.6, goal.Z - back.Z)
                local cv = cand - cur
                if cv.Magnitude <= 35 and (cv.Magnitude <= 0.1 or not Workspace:Raycast(cur, cv, rp)) then
                    nx = cand
                end
            else
                local dv = directEnd - cur
                if not Workspace:Raycast(cur, dv, rp) then
                    local p = cur + dv.Unit * 35
                    local gHit = Workspace:Raycast(Vector3.new(p.X, p.Y + 6, p.Z), Vector3.new(0, -18, 0), rp)
                    local ly = gHit and math.clamp(gHit.Position.Y + 3.1, cur.Y - 10, cur.Y + 10) or p.Y
                    local cand = Vector3.new(p.X, ly, p.Z)
                    local cv = cand - cur
                    if cv.Magnitude > 35 then cand = cur + cv.Unit * 35; cv = cand - cur end
                    if not Workspace:Raycast(cur, cv, rp) then
                        nx = cand
                    end
                end
            end

            if not nx and lungeRem and os.clock() >= lungeBlockedUntil and ch:GetAttribute("action") ~= true and (ch:GetAttribute("IsCarrying") == true or os.clock() >= attackReadyAt) then
                local lwCand = findLungeWallPoint(cur, goal, stopDist, rp, op, standOffDist)
                if lwCand then
                    nx = lwCand
                    usedLungeWall = true
                end
            end

            if not nx and os.clock() >= skyBlockedUntil then
                local skyCand = pickSkyBlink(cur, goal, rp)
                if skyCand and (skyCand - cur).Magnitude <= 35 and not Workspace:Raycast(cur, skyCand - cur, rp) then
                    nx = skyCand
                    usedSky = true
                end
            end

            if not nx then
                local path = PathfindingService:CreatePath({ AgentRadius = 1.8, AgentHeight = 5, AgentCanJump = true })
                local ok = pcall(function() path:ComputeAsync(cur, goal) end)
                if ok and path.Status == Enum.PathStatus.Success then
                    local wps = path:GetWaypoints()
                    fallbackWp = wps[2] or wps[1]
                    local best = nil
                    for i = 2, #wps do
                        local cand = Vector3.new(wps[i].Position.X, wps[i].Position.Y + 3.0, wps[i].Position.Z)
                        local cv = cand - cur
                        if cv.Magnitude > 35 then break end
                        if not Workspace:Raycast(cur, cv, rp) then
                            best = cand
                        elseif best then
                            break
                        end
                    end
                    nx = best
                end
            end

            if not nx or rbStreak >= 2 then
                local nudgePos = fallbackWp and fallbackWp.Position or goal
                local origWS = hum.WalkSpeed
                local wEnd = os.clock() + 0.5
                while farmToken == tok and os.clock() < wEnd and ch.Parent and hrp.Parent and hum.Parent do
                    hum.WalkSpeed = 20
                    if fallbackWp and fallbackWp.Action == Enum.PathWaypointAction.Jump then hum.Jump = true end
                    hum:MoveTo(nudgePos)
                    RunService.Heartbeat:Wait()
                end
                if hum and hum.Parent then
                    if hrp and hrp.Parent then hum:MoveTo(hrp.Position) end
                    hum.WalkSpeed = origWS
                end
                rbStreak = 0
                blinkReadyAt = os.clock() + 0.2
                continue
            end

            local jumpD = (nx - cur).Magnitude
            if jumpD <= 0.1 then
                RunService.Heartbeat:Wait()
                continue
            end
            if usedLungeWall then
                pcall(lungeRem.FireServer, lungeRem)
                task.wait(0.06)
                if farmToken ~= tok or not ch.Parent or not hrp.Parent then return false end
                if hrp.Anchored then continue end
            end
            local lookFlat = Vector3.new(goal.X - nx.X, 0, goal.Z - nx.Z)
            if lookFlat.Magnitude > 0.1 then
                hrp.CFrame = CFrame.lookAt(nx, nx + lookFlat)
            else
                hrp.CFrame = CFrame.new(nx) * hrp.CFrame.Rotation
            end
            hrp.AssemblyLinearVelocity = Vector3.zero
            hrp.AssemblyAngularVelocity = Vector3.zero
            if usedLungeWall then
                blinkReadyAt = os.clock() + math.clamp(jumpD / 23.0, 0.10, 1.75)
            else
                blinkReadyAt = os.clock() + math.clamp(jumpD / 22.5, 0.10, 1.65)
            end

            local arrivingAtGoal = Vector3.new(goal.X - nx.X, 0, goal.Z - nx.Z).Magnitude <= (stopDist or 2.8) and math.abs(goal.Y - nx.Y) <= 6.5
            local waitVerify = arrivingAtGoal and 0.02 or 0.08
            local c0 = os.clock()
            while farmToken == tok and (os.clock() - c0) < waitVerify do
                if not hrp.Parent or hrp.Anchored then break end
                hrp.AssemblyLinearVelocity = Vector3.zero
                RunService.Heartbeat:Wait()
            end
            if farmToken ~= tok or not hrp.Parent then return false end
            if hrp.Anchored or (hrp.Position - nx).Magnitude > 6.5 then
                rbStreak = rbStreak + 1
                if usedLungeWall then lungeBlockedUntil = os.clock() + 3.0 end
                if usedSky then skyBlockedUntil = os.clock() + 4.0 end
                blinkReadyAt = os.clock() + 0.55
                continue
            end
            rbStreak = 0
            local gEnd = getGoalPos()
            if gEnd and Vector3.new(gEnd.X - hrp.Position.X, 0, gEnd.Z - hrp.Position.Z).Magnitude <= (stopDist or 2.8) and math.abs(gEnd.Y - hrp.Position.Y) <= 6.5 then
                hrp.AssemblyLinearVelocity = Vector3.zero
                hrp.AssemblyAngularVelocity = Vector3.zero
                return true
            end
        end
        return false
    end

    local function bindFarmRemotes()
        for _, c in ipairs(farmConns) do pcall(_P.X, c) end
        table.clear(farmConns)
        local rem = ReplicatedStorage:FindFirstChild("Remotes")
        local atks = rem and rem:FindFirstChild("Attacks")
        if atks then
            local al = atks:FindFirstChild("AttackLock")
            if al and al:IsA("RemoteEvent") then
                table.insert(farmConns, al.OnClientEvent:Connect(function(dur)
                    if type(dur) == "number" and dur > 0 then
                        attackReadyAt = math.max(attackReadyAt, os.clock() + dur + 0.1)
                    end
                end))
            end
            local aa = atks:FindFirstChild("AfterAttack")
            if aa and aa:IsA("RemoteEvent") then
                table.insert(farmConns, aa.OnClientEvent:Connect(function(res)
                    local waitDur = (res == "Nothing") and 1.6 or 2.2
                    attackReadyAt = math.max(attackReadyAt, os.clock() + waitDur)
                end))
            end
        end
    end

    local function stopFarmWorker()
        farmToken = farmToken + 1
        workerActive = false
        for _, c in ipairs(farmConns) do pcall(_P.X, c) end
        table.clear(farmConns)
    end

    local function runFarmWorker(tok)
        local rem = ReplicatedStorage:FindFirstChild("Remotes")
        local atks = rem and rem:FindFirstChild("Attacks")
        local ba = atks and atks:FindFirstChild("BasicAttack")
        local lunge = atks and atks:FindFirstChild("Lunge")
        local carry = rem and rem:FindFirstChild("Carry")
        local carryRem = carry and carry:FindFirstChild("CarrySurvivorEvent")
        local hookRem = carry and carry:FindFirstChild("HookEvent")
        local hookCommit = carry and carry:FindFirstChild("HookCommit")

        while ScriptRunning and farmToken == tok and (Config.Killer_AutoKillAll or Config.Killer_AutoHookTP) do
            local ch, hrp = isKillerReadyForFarm(Config.Killer_AutoHookTP == true)
            if not (ch and hrp) then
                task.wait(0.15)
                continue
            end

            if ch:GetAttribute("IsCarrying") == true and Config.Killer_AutoHookTP == true then
                local bestHook = findNearestFreeHook(hrp.Position)
                if bestHook and hookRem and hookCommit then
                    local okHook = pathMoveTo(tok, function()
                        return bestHook and bestHook.Parent and bestHook.Position or nil
                    end, 6.0, 25, function()
                        return ch:GetAttribute("IsCarrying") ~= true or not Config.Killer_AutoHookTP
                    end, lunge, 1.5, true)
                    if farmToken ~= tok then break end
                    if okHook and ch:GetAttribute("IsCarrying") == true and bestHook.Parent and not isHookPointOccupied(bestHook) then
                        local hookCF = bestHook.CFrame * CFrame.new(0, 0.6, 0)
                        local w0 = os.clock()
                        while farmToken == tok and (os.clock() - w0) < 2.8 and ch.Parent and hrp.Parent and bestHook.Parent and ch:GetAttribute("IsCarrying") == true and not isHookPointOccupied(bestHook) do
                            local reqId = HttpService:GenerateGUID(false)
                            pcall(hookRem.FireServer, hookRem, bestHook, reqId, ch)
                            hrp.CFrame = hookCF
                            hrp.AssemblyLinearVelocity = Vector3.zero
                            pcall(hookCommit.FireServer, hookCommit, bestHook, reqId, ch)
                            task.wait(0.14)
                        end
                        local w1 = os.clock()
                        while farmToken == tok and (os.clock() - w1) < 1.2 and ch.Parent and hrp.Parent and (ch:GetAttribute("Immobile") == true or ch:GetAttribute("action") == true or hrp.Anchored) do
                            task.wait(0.06)
                        end
                    end
                    if farmToken ~= tok then break end
                else
                    task.wait(0.20)
                end
                continue
            end

            if Config.Killer_AutoHookTP == true and ch:GetAttribute("IsCarrying") ~= true then
                local downed = findNearestTarget(hrp, true)
                if downed and carryRem then
                    local okPick = pathMoveTo(tok, function()
                        return (downed.hrp and downed.hrp.Parent) and downed.hrp.Position or nil
                    end, 3.6, 25, function()
                        return not downed.char.Parent or downed.char:GetAttribute("IsCarried") == true or downed.char:GetAttribute("IsHooked") == true or not Config.Killer_AutoHookTP
                    end, lunge, 0.8)
                    if farmToken ~= tok then break end
                    if okPick and downed.char.Parent and downed.char:GetAttribute("IsCarried") ~= true and downed.char:GetAttribute("IsHooked") ~= true then
                        pcall(carryRem.FireServer, carryRem, downed.char)
                        local w0 = os.clock()
                        while farmToken == tok and (os.clock() - w0) < 1.5 and ch.Parent and hrp.Parent and ch:GetAttribute("IsCarrying") ~= true do
                            task.wait(0.05)
                        end
                    end
                    continue
                end
            end

            if Config.Killer_AutoKillAll == true and ch:GetAttribute("IsCarrying") ~= true then
                local target = findNearestTarget(hrp, false)
                if target and ba then
                    local dNow = (target.hrp.Position - hrp.Position).Magnitude
                    if (os.clock() < attackReadyAt or ch:GetAttribute("action") == true) and dNow <= 40 then
                        task.wait(0.08)
                        continue
                    end
                    local okHit = pathMoveTo(tok, function()
                        if not (target.hrp and target.hrp.Parent and target.hum and target.hum.Parent) then return nil end
                        local v = target.hrp.AssemblyLinearVelocity
                        local flatV = Vector3.new(v.X, 0, v.Z)
                        local lead = flatV.Magnitude > 2 and (flatV.Unit * math.min(flatV.Magnitude * 0.12, 2.2)) or Vector3.zero
                        return target.hrp.Position + lead
                    end, 3.2, 25, function()
                        return not target.char.Parent or target.hum.Health <= 20 or target.char:GetAttribute("Knocked") == true or target.char:GetAttribute("IsHooked") == true or not Config.Killer_AutoKillAll
                    end, lunge, 0.65)
                    if farmToken ~= tok then break end
                    if okHit and target.char.Parent and target.hum.Health > 20 and target.char:GetAttribute("Knocked") ~= true then
                        if os.clock() < attackReadyAt or ch:GetAttribute("action") == true then
                            task.wait(0.05)
                            continue
                        end
                        local cam = Workspace.CurrentCamera
                        local origCamCF = cam and cam.CFrame
                        local aimConn = RunService.RenderStepped:Connect(function(dt)
                            if not (hrp.Parent and target.hrp and target.hrp.Parent) then return end
                            if not hrp.Anchored then
                                local tPos = target.hrp.Position
                                local toT = Vector3.new(tPos.X - hrp.Position.X, 0, tPos.Z - hrp.Position.Z)
                                local td = toT.Magnitude
                                local pos = hrp.Position
                                if td > 0.9 and td <= 12.0 then
                                    local step = math.min(td - 0.7, 65 * math.clamp(dt, 0.005, 0.05))
                                    pos = pos + toT.Unit * step
                                end
                                if td > 0.05 then
                                    hrp.CFrame = CFrame.lookAt(pos, pos + toT)
                                end
                                hrp.AssemblyLinearVelocity = Vector3.zero
                            end
                            if cam and (target.hrp.Position - (hrp.Position + Vector3.new(0, 1.5, 0))).Magnitude > 0.1 then
                                cam.CFrame = CFrame.lookAt(hrp.Position + Vector3.new(0, 1.5, 0), target.hrp.Position)
                            end
                        end)
                        task.wait(0.03)
                        if farmToken == tok and ch.Parent and hrp.Parent and target.hrp.Parent and (hrp.Position - target.hrp.Position).Magnitude <= 8.0 then
                            if lunge then pcall(lunge.FireServer, lunge) end
                            task.wait(0.05)
                            if farmToken == tok and ch.Parent and hrp.Parent and target.hrp.Parent and (hrp.Position - target.hrp.Position).Magnitude <= 8.0 then
                                attackReadyAt = math.max(attackReadyAt, os.clock() + 1.8)
                                pcall(ba.FireServer, ba, false)
                                task.wait(0.12)
                            end
                        end
                        aimConn:Disconnect()
                        if cam and origCamCF then cam.CFrame = origCamCF end
                    end
                    continue
                end
            end

            task.wait(0.25)
        end
        if farmToken == tok then workerActive = false end
    end

    Nexara.SyncKillerAutoFarm = function()
        local want = ScriptRunning and (Config.Killer_AutoKillAll == true or Config.Killer_AutoHookTP == true)
        if want then
            if not workerActive then
                workerActive = true
                bindFarmRemotes()
                local tok = farmToken + 1
                farmToken = tok
                task.spawn(runFarmWorker, tok)
            end
        else
            stopFarmWorker()
        end
    end
    Nexara.CleanupKillerAutoFarm = stopFarmWorker
    if Config.Killer_AutoKillAll == true or Config.Killer_AutoHookTP == true then
        Nexara.SyncKillerAutoFarm()
    end
end)()
Window = customUiFn({
    Window = Window,
    Config = Config,
    SetStreamerMode = function(v)
        if StreamerManager and StreamerManager.SetEnabled then
            StreamerManager.SetEnabled(v)
        end
    end,
    SetBlurName = function(v)
        if StreamerManager and StreamerManager.SetBlurName then
            StreamerManager.SetBlurName(v)
        end
    end,
    CopyAvatarByName = function(name)
        if _G.Nexara_AvatarManager and _G.Nexara_AvatarManager.CopyByName then
            return _G.Nexara_AvatarManager.CopyByName(name)
        end
        return false
    end,
    ResetAvatar = function()
        if _G.Nexara_AvatarManager and _G.Nexara_AvatarManager.Reset then
            return _G.Nexara_AvatarManager.Reset()
        end
        return false
    end,
    SetKeybindsVisible = function(v)
        if KeybindsHUD and KeybindsHUD.SetVisible then
            KeybindsHUD.SetVisible(v)
        end
    end,
    SetSpectatorListVisible = function(v)
        if Nexara.SpectatorHUD and Nexara.SpectatorHUD.SetVisible then
            Nexara.SpectatorHUD.SetVisible(v)
        end
    end,
    ApplyAntiAfkState = function(v)
        if ApplyAntiAfkState then
            ApplyAntiAfkState(v)
        end
    end,
    UpdateMouseUnlock = function()
        if UpdateMouseUnlockBinding then
            UpdateMouseUnlockBinding()
        end
    end,
    TofCombat = TofCombat,
    AutoParry = AutoParry,
    UnloadScript = UnloadScript,
    ApplyFullbrightNow = ApplyFullbrightNow,
    RestoreOriginalLighting = RestoreOriginalLighting,
    ApplyNoFogNow = ApplyNoFogNow,
    RestoreCameraStretch = Nexara.RestoreCameraStretch,
    ApplyCameraStretch = Nexara.ApplyCameraStretch,
    SyncCameraStretch = Nexara.SyncCameraStretch,
    SyncKillerFastVault = Nexara.SyncKillerFastVault,
    SyncKillerBrutalStrength = Nexara.SyncKillerBrutalStrength,
    SyncKillerExcitement = Nexara.SyncKillerExcitement,
    SyncKillerSpeedBoost = Nexara.SyncKillerSpeedBoost,
    SyncKillerAntiBlind = Nexara.SyncKillerAntiBlind,
    SyncKillerAntiStunPallet = Nexara.SyncKillerAntiStunPallet,
    SyncSurvVaultSpeed = Nexara.SyncSurvVaultSpeed,
    StopQuickRecovery = Nexara.StopQuickRecovery,
    SyncPerfectLanding = Nexara.SyncPerfectLanding,
    SyncFlowstate = Nexara.SyncFlowstate,
    SyncSnakeStep = Nexara.SyncSnakeStep,
    SyncHyperactive = Nexara.SyncHyperactive,
    SyncConstSpeed = Nexara.SyncConstSpeed,
    SyncNoTurnSlow = Nexara.SyncNoTurnSlow,
    SyncWalkWhileKnocked = Nexara.SyncWalkWhileKnocked,
    SyncDesync = Nexara.SyncDesync,
    UpdateDesyncGhostVisual = Nexara.UpdateDesyncGhostVisual,
    SyncFakeLag = Nexara.SyncFakeLag,
    UpdateFakeLagGhostVisual = Nexara.UpdateFakeLagGhostVisual,
    SyncInvisible = Nexara.SyncInvisible,
    RestoreCustomCamera = Nexara.RestoreCustomCamera,
    RestoreCustomCameraZoom = Nexara.RestoreCustomCameraZoom,
    ResetCustomCamera = Nexara.ResetCustomCamera,
    ApplyCustomRedStainNow = ApplyCustomRedStainNow,
    ApplyWorldCustomNow = ApplyWorldCustomNow,
    RefreshWorldCustomLighting = RefreshWorldCustomLighting,
    ResetWorldCustomNow = ResetWorldCustomNow,
    ApplyWorldPreset = ApplyWorldPreset,
    ApplyWorldPresetEffects = ApplyWorldPresetEffects,
    UpdateKeybindsHUD = KeybindsHUD and KeybindsHUD.Update or nil,
    IsInLobby = IsInLobby,
    IsPlayerInLobby = IsPlayerInLobby,
    IsKiller = IsKiller,
    IsPlayerDead = IsPlayerDead,
    IsCutsceneActive = IsCutsceneActive,
    ResolveKillerType = ResolveKillerType,
    GetPlayerPerks = GetPlayerPerks,
    GetPerkIcon = GetPerkIcon,
    GetItemIcon = GetItemIcon,
    GetRosterItemDisplay = GetRosterItemDisplay,
    TriggerServerHop = function()
        if Nexara.TriggerServerHop then return Nexara.TriggerServerHop() end
        return false, "Server Hop unavailable"
    end,
    GetServerHopStatus = function()
        if Nexara.GetServerHopStatus then return Nexara.GetServerHopStatus() end
        return "Server: Ready"
    end,
    RecheckStaffInServer = function()
        if Nexara.RecheckStaffInServer then return Nexara.RecheckStaffInServer() end
    end,
    GetKillerUnlockedPerks = Nexara.GetKillerUnlockedPerks,
    GetKillerPerkIcon = Nexara.GetKillerPerkIcon,
    EquipKillerBuild = Nexara.EquipKillerBuild,
    GetSurvivorOwnedPerks = Nexara.GetSurvivorOwnedPerks,
    GetSurvivorPerkIcon = Nexara.GetSurvivorPerkIcon,
    EquipSurvivorBuild = Nexara.EquipSurvivorBuild,
    SetKillerChaseMusic = Nexara.SetKillerChaseMusic,
    PreviewChaseMusic = Nexara.PreviewChaseMusic,
    ApplyKillerSkin = Nexara.ApplyKillerSkin,
    ResetKillerSkin = Nexara.ResetKillerSkin,
    GetKillerSkinLoadout = Nexara.GetKillerSkinLoadout,
    SyncKillerSkinsNow = Nexara.SyncKillerSkinsNow,
    SyncKillerAutoFarm = Nexara.SyncKillerAutoFarm,
})
_G.Nexara_CurrentWindow = Window
_G.Nexara_VD_Unload = UnloadScript
local origWindowUnload = Window and Window.Unload
local origRealSetVisible = Window and Window.SetVisible
if Window then
    function Window:Unload()
        if origWindowUnload then pcall(origWindowUnload, self) end
        if ScriptRunning then UnloadScript() end
    end
    if type(origRealSetVisible) == "function" then
        function Window:SetVisible(state, instant)
            origRealSetVisible(self, state, instant)
            if UpdateMouseUnlockBinding then
                task.defer(UpdateMouseUnlockBinding)
            end
        end
    end
end
if SetupPlayerGuiModal then pcall(SetupPlayerGuiModal) end
if modalUnlockBtn and Window then
    local isMobModal = (Config and Config.PlatformMode == "Mobile") or (_G.Nexara_IsMobileDevice and _G.Nexara_IsMobileDevice() == true)
    local initOpen = (not isMobModal) and (Window.Visible == true)
    modalUnlockBtn.Visible = initOpen
    modalUnlockBtn.Active = initOpen
    modalUnlockBtn.Modal = initOpen
    modalUnlockBtn.Parent = Window.Gui or Window.MainFrame
end
if Window and Window.MainFrame then
    Window.MainFrame.Active = true
end
if KeybindsHUD and KeybindsHUD.Frame and Window and Window.Gui then
    KeybindsHUD.Frame.Parent = Window.Gui
    local hdr = KeybindsHUD.Frame:FindFirstChild("Header")
    local icn = hdr and hdr:FindFirstChild("Icon")
    if icn and Window.RegisterAccent then Window:RegisterAccent(icn, "ImageColor3") end
end
if Nexara.SpectatorHUD and Nexara.SpectatorHUD.Frame and Window and Window.Gui then
    Nexara.SpectatorHUD.Frame.Parent = Window.Gui
    local hdr = Nexara.SpectatorHUD.Frame:FindFirstChild("Header")
    local icn = hdr and hdr:FindFirstChild("Icon")
    if icn and Window.RegisterAccent then Window:RegisterAccent(icn, "ImageColor3") end
end
if ApplyAntiAfkState then
    ApplyAntiAfkState(Config.AntiAFK == true)
end
task.defer(function()
    if not ScriptRunning then return end
    if Nexara.SyncKillerFastVault then pcall(Nexara.SyncKillerFastVault) end
    if Nexara.SyncKillerBrutalStrength then pcall(Nexara.SyncKillerBrutalStrength) end
    if Nexara.SyncKillerExcitement then pcall(Nexara.SyncKillerExcitement) end
    if Nexara.SyncKillerSpeedBoost then pcall(Nexara.SyncKillerSpeedBoost) end
    if Nexara.SyncKillerAntiBlind then pcall(Nexara.SyncKillerAntiBlind) end
    if Nexara.SyncKillerAntiStunPallet then pcall(Nexara.SyncKillerAntiStunPallet) end
    if Nexara.SyncSurvVaultSpeed then pcall(Nexara.SyncSurvVaultSpeed) end
    if Nexara.SyncPerfectLanding then pcall(Nexara.SyncPerfectLanding) end
    if Nexara.SyncFlowstate then pcall(Nexara.SyncFlowstate) end
    if Nexara.SyncSnakeStep then pcall(Nexara.SyncSnakeStep) end
    if Nexara.SyncHyperactive then pcall(Nexara.SyncHyperactive) end
    if Nexara.SyncConstSpeed then pcall(Nexara.SyncConstSpeed) end
    if Nexara.SyncNoTurnSlow then pcall(Nexara.SyncNoTurnSlow) end
    if Nexara.SyncWalkWhileKnocked then pcall(Nexara.SyncWalkWhileKnocked) end
    if Nexara.SyncKillerSkinsNow then pcall(Nexara.SyncKillerSkinsNow) end
end)
do
    local function matchesFeatureBind(input, kc, kt)
        if not kc or kt == "None" or typeof(kc) ~= "EnumItem" then return false end
        local et = tostring(kc.EnumType)
        if et == "KeyCode" then
            return input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode.Value == kc.Value
        elseif et == "UserInputType" then
            return input.UserInputType.Value == kc.Value
        end
        return false
    end
    table.insert(ScriptConnections, UserInputService.InputBegan:Connect(function(input, gp)
        if gp or _G.Nexara_IsCapturingKeybind or UserInputService:GetFocusedTextBox() then return end
        if matchesFeatureBind(input, Config.Tof_AimKeyCode, Config.Tof_AimKeyType) then
            local newState = not (Config.Tof_Aimbot == true)
            Config.Tof_Aimbot = newState
            if newState and TofCombat and TofCombat.EnsureHooksActive then
                pcall(TofCombat.EnsureHooksActive)
            end
            if TofCombat and TofCombat.SyncFovWithAimbot then
                pcall(TofCombat.SyncFovWithAimbot, "Aimbot")
            end
            if Window and Window.SyncWidget then
                pcall(Window.SyncWidget, Window, "Tof_Aimbot", newState, true)
            end
            if KeybindsHUD and KeybindsHUD.Update then pcall(KeybindsHUD.Update) end
            if _G.Nexara_ScheduleAutoSave then pcall(_G.Nexara_ScheduleAutoSave) end
        end
        if matchesFeatureBind(input, Config.Veil_AimKeyCode, Config.Veil_AimKeyType) then
            local newState = not (Config.Veil_Aimbot == true)
            Config.Veil_Aimbot = newState
            if newState and TofCombat and TofCombat.EnsureVeilHooks then
                pcall(TofCombat.EnsureVeilHooks)
            end
            if Window and Window.SyncWidget then
                pcall(Window.SyncWidget, Window, "Veil_Aimbot", newState, true)
            end
            if KeybindsHUD and KeybindsHUD.Update then pcall(KeybindsHUD.Update) end
            if _G.Nexara_ScheduleAutoSave then pcall(_G.Nexara_ScheduleAutoSave) end
        end
        if Config.PlatformMode ~= "Mobile" and matchesFeatureBind(input, Config.AutoParry_KeyCode, Config.AutoParry_KeyType) then
            local newState = not (Config.AutoParry_Enabled == true)
            Config.AutoParry_Enabled = newState
            local ap = AutoParry or _G.AutoParry or _NEXARA_GENV.AutoParry or _G.Nexara_VD_AutoParry
            if ap and ap.UpdateCircle then
                ap.LastCircleUpdateClock = nil
                pcall(ap.UpdateCircle)
            end
            if Window and Window.SyncWidget then
                pcall(Window.SyncWidget, Window, "AutoParry_Enabled", newState, true)
            end
            if KeybindsHUD and KeybindsHUD.Update then pcall(KeybindsHUD.Update) end
            if _G.Nexara_ScheduleAutoSave then pcall(_G.Nexara_ScheduleAutoSave) end
        end
        if matchesFeatureBind(input, Config.Surv_FakeBackLookKeyCode, Config.Surv_FakeBackLookKeyType) then
            local newState = not (Config.Surv_FakeBackLook == true)
            Config.Surv_FakeBackLook = newState
            if not newState and AutoParry and AutoParry.StopSurvFakeLook then
                pcall(AutoParry.StopSurvFakeLook)
            end
            if Window and Window.SyncWidget then
                pcall(Window.SyncWidget, Window, "Surv_FakeBackLook", newState, true)
            end
            if KeybindsHUD and KeybindsHUD.Update then pcall(KeybindsHUD.Update) end
            if _G.Nexara_ScheduleAutoSave then pcall(_G.Nexara_ScheduleAutoSave) end
        end
        if Config.PlatformMode ~= "Mobile" and matchesFeatureBind(input, Config.Surv_MoonwalkKeyCode, Config.Surv_MoonwalkKeyType) then
            local newState = not (Config.Surv_Moonwalk == true)
            Config.Surv_Moonwalk = newState
            if not newState and AutoParry and AutoParry.StopSurvMoonwalk then
                pcall(AutoParry.StopSurvMoonwalk)
            end
            if _G.Nexara_VD_RefreshNamecall then pcall(_G.Nexara_VD_RefreshNamecall) end
            if Window and Window.SyncWidget then
                pcall(Window.SyncWidget, Window, "Surv_Moonwalk", newState, true)
            end
            if KeybindsHUD and KeybindsHUD.Update then pcall(KeybindsHUD.Update) end
            if _G.Nexara_ScheduleAutoSave then pcall(_G.Nexara_ScheduleAutoSave) end
        end
        if Config.PlatformMode ~= "Mobile" and matchesFeatureBind(input, Config.AlwaysFastVaultKeyCode, Config.AlwaysFastVaultKeyType) then
            local newState = not (Config.AlwaysFastVault == true)
            Config.AlwaysFastVault = newState
            _G.__Nexara_AlwaysFastVault = newState
            if Window and Window.SyncWidget then
                pcall(Window.SyncWidget, Window, "AlwaysFastVault", newState, true)
            end
            if KeybindsHUD and KeybindsHUD.Update then pcall(KeybindsHUD.Update) end
            if _G.Nexara_ScheduleAutoSave then pcall(_G.Nexara_ScheduleAutoSave) end
        end
        if Config.PlatformMode ~= "Mobile" and matchesFeatureBind(input, Config.Surv_DesyncKeyCode, Config.Surv_DesyncKeyType) then
            local newState = not (Config.Surv_Desync == true)
            Config.Surv_Desync = newState
            if Nexara and Nexara.SyncDesync then pcall(Nexara.SyncDesync) end
            if Window and Window.SyncWidget then
                pcall(Window.SyncWidget, Window, "Surv_Desync", newState, true)
            end
            if KeybindsHUD and KeybindsHUD.Update then pcall(KeybindsHUD.Update) end
            if _G.Nexara_ScheduleAutoSave then pcall(_G.Nexara_ScheduleAutoSave) end
        end
        if Config.PlatformMode ~= "Mobile" and matchesFeatureBind(input, Config.FakeLag_KeyCode, Config.FakeLag_KeyType) then
            local newState = not (Config.FakeLag_Enabled == true)
            Config.FakeLag_Enabled = newState
            if Nexara and Nexara.SyncFakeLag then pcall(Nexara.SyncFakeLag) end
            if Window and Window.SyncWidget then
                pcall(Window.SyncWidget, Window, "FakeLag_Enabled", newState, true)
            end
            if KeybindsHUD and KeybindsHUD.Update then pcall(KeybindsHUD.Update) end
            if _G.Nexara_ScheduleAutoSave then pcall(_G.Nexara_ScheduleAutoSave) end
        end
        if Config.PlatformMode ~= "Mobile" and matchesFeatureBind(input, Config.Invisible_KeyCode, Config.Invisible_KeyType) then
            local newState = not (Config.Invisible == true)
            Config.Invisible = newState
            if Nexara and Nexara.SyncInvisible then pcall(Nexara.SyncInvisible) end
            if Window and Window.SyncWidget then
                pcall(Window.SyncWidget, Window, "Invisible", newState, true)
            end
            if KeybindsHUD and KeybindsHUD.Update then pcall(KeybindsHUD.Update) end
            if _G.Nexara_ScheduleAutoSave then pcall(_G.Nexara_ScheduleAutoSave) end
        end
        if Config.Surv_DeadHard == true and matchesFeatureBind(input, Config.Surv_DeadHardKeyCode, Config.Surv_DeadHardKeyType) then
            if AutoParry and AutoParry.TriggerDeadHard then
                pcall(AutoParry.TriggerDeadHard)
            end
        end
    end))
end
StreamerManager = {}
;(function()
    local unknow = "unknow"
    local originalData = {
        Username = nil,
        Gears = unknow,
        Screws = unknow,
        Level = unknow,
    }
    local activeConnections = {}
    local WORDS = { "Nexara", ".gg/hAe26845U" }
    local currentText = WORDS[1]
    local _animToken = 0
    local isTypewriterRunning = false
    local TARGET_LEVEL = "unknow"
    local TARGET_GEARS = "unknow"
    local TARGET_SCREWS = "unknow"
    local MATCH_LOGO_ID = "rbxassetid://90559595473272"
    local cachedPg = nil
    local cachedYour = nil
    local cachedULbl, cachedGLbl, cachedSLbl, cachedBorder, cachedLLbl = nil, nil, nil, nil, nil
    local _hookLabel = LPH_NO_VIRTUALIZE(function(lbl, targetGetter)
        if not lbl or not lbl:IsA("TextLabel") then return end
        local expected = (type(targetGetter) == "function" and targetGetter()) or targetGetter
        if expected and lbl.Text ~= expected then
            lbl.Text = expected
        end
    end)
    local applyMatchLogo = LPH_NO_VIRTUALIZE(function(slotFrame)
        if not slotFrame then return end
        local vpf = slotFrame:FindFirstChild("ViewportFrame")
        if vpf and vpf.Visible then
            vpf.Visible = false
        end
        local logo = slotFrame:FindFirstChild("Nexara_MatchLogo")
        if not logo then
            logo = Instance.new("ImageLabel")
            logo.Name = "Nexara_MatchLogo"
            logo.BackgroundTransparency = 1
            logo.Image = MATCH_LOGO_ID
            logo.ZIndex = 4
            local aspect = Instance.new("UIAspectRatioConstraint")
            aspect.AspectRatio = 1
            aspect.Parent = logo
            local c = Instance.new("UICorner")
            c.CornerRadius = UDim.new(1, 0)
            c.Parent = logo
            logo.Parent = slotFrame
        end
        logo.AnchorPoint = Vector2.new(0.5, 0.5)
        logo.Position = UDim2.new(0.5, 0, 0.29, 0)
        logo.Size = UDim2.new(0.56, 0, 0.56, 0)
        logo.BackgroundTransparency = 1
        logo.Image = MATCH_LOGO_ID
        logo.ZIndex = 4
        logo.Visible = true
        local aspect = logo:FindFirstChildOfClass("UIAspectRatioConstraint")
        if not aspect then
            aspect = Instance.new("UIAspectRatioConstraint")
            aspect.AspectRatio = 1
            aspect.Parent = logo
        end
    end)
    local blurredInGameLabels = setmetatable({}, { __mode = "k" })
    local spoofedOrigText = setmetatable({}, { __mode = "k" })
    local pgDescConn = nil
    local HUD_NAMES = { "Survivor", "Survivor-mob", "Survivor-con", "Slasher", "Slasher-mob", "Slasher-con" }
    local SPEC_NAMES = { "Spectator", "Spectator-mob", "Spectator-con" }
    local function findSpectatorYour(pg)
        if not pg then return nil end
        for _, sn in ipairs(SPEC_NAMES) do
            local sp = pg:FindFirstChild(sn)
            if sp then
                local info = sp:FindFirstChild("Info") or sp:FindFirstChild("Infomob") or sp:FindFirstChild("Info-mob")
                local your = info and (info:FindFirstChild("Your") or info:FindFirstChild("Yourmob"))
                if your then return your end
            end
        end
        return nil
    end
    local function containsLocalName(txt)
        if type(txt) ~= "string" or txt == "" then return false end
        local pName = LocalPlayer and LocalPlayer.Name
        local dName = LocalPlayer and LocalPlayer.DisplayName
        if pName and pName ~= "" and txt:find(pName, 1, true) then return true end
        if dName and dName ~= "" and txt:find(dName, 1, true) then return true end
        return false
    end
    local function replacePlainAll(str, needle, repl)
        if type(str) ~= "string" or type(needle) ~= "string" or needle == "" then return str, false end
        local out, pos, changed = {}, 1, false
        while true do
            local s, e = str:find(needle, pos, true)
            if not s then break end
            table.insert(out, str:sub(pos, s - 1))
            table.insert(out, repl)
            pos = e + 1
            changed = true
        end
        if not changed then return str, false end
        table.insert(out, str:sub(pos))
        return table.concat(out), true
    end
    local function applyBlurStateToLabel(lbl, shouldBlur)
        if not lbl or not _G.Nexara_ApplyNameBlur then return end
        if shouldBlur then
            blurredInGameLabels[lbl] = true
            pcall(_G.Nexara_ApplyNameBlur, lbl, true)
        elseif blurredInGameLabels[lbl] then
            blurredInGameLabels[lbl] = nil
            if lbl.Parent then
                pcall(_G.Nexara_ApplyNameBlur, lbl, false)
            end
        end
    end
    local function clearAllBlurredInGameLabels()
        for lbl, _ in pairs(blurredInGameLabels) do
            if lbl and lbl.Parent and _G.Nexara_ApplyNameBlur then
                pcall(_G.Nexara_ApplyNameBlur, lbl, false)
            end
        end
        table.clear(blurredInGameLabels)
    end
    local function removeMatchLogo(slotFrame)
        if not slotFrame then return end
        local vpf = slotFrame:FindFirstChild("ViewportFrame")
        if vpf and not vpf.Visible then
            vpf.Visible = true
        end
        local logo = slotFrame:FindFirstChild("Nexara_MatchLogo")
        if logo then
            pcall(_P.D, logo)
        end
    end
    local updateUsernameLabels = LPH_NO_VIRTUALIZE(function(txt)
        if not txt then return end
        if IsCutsceneActive and IsCutsceneActive() then return end
        currentText = txt
        local blurOn = (Config.AvatarCopy_BlurName == true)
        local pg = (cachedPg and cachedPg.Parent == LocalPlayer) and cachedPg or LocalPlayer:FindFirstChild("PlayerGui")
        cachedPg = pg
        local your = (cachedYour and cachedYour.Parent) and cachedYour or findSpectatorYour(pg)
        cachedYour = your
        if your then
            local uLbl = (cachedULbl and cachedULbl.Parent == your) and cachedULbl or your:FindFirstChild("Username")
            cachedULbl = uLbl
            if uLbl and uLbl:IsA("TextLabel") then
                if Config.StreamerMode and uLbl.Text ~= txt then
                    uLbl.Text = txt
                end
                applyBlurStateToLabel(uLbl, blurOn)
            end
        end
        if pg then
            for _, hudName in ipairs(HUD_NAMES) do
                local hud = pg:FindFirstChild(hudName)
                local bl = hud and (hud:FindFirstChild("bottom left") or hud:FindFirstChild("BottomLeft") or hud:FindFirstChild("Players"))
                local container = bl and (bl:FindFirstChild("Frame") or bl)
                if container then
                    for _, child in ipairs(container:GetChildren()) do
                        local uId = child:GetAttribute("UserId")
                        local txtLbl = (child:IsA("TextLabel") and child) or child:FindFirstChildOfClass("TextLabel") or child:FindFirstChild("TextLabel")
                        local isMySlot = (child:GetAttribute("Nexara_MySlot") == true)
                            or (tonumber(uId) == LocalPlayer.UserId)
                            or (hudName:find("^Survivor") and child.Name == "Survivor1" and (not uId or tonumber(uId) == LocalPlayer.UserId))
                            or (txtLbl and (containsLocalName(txtLbl.Text) or txtLbl.Text == WORDS[1] or txtLbl.Text == WORDS[2]))
                        if isMySlot then
                            child:SetAttribute("Nexara_MySlot", true)
                            if Config.StreamerMode then
                                applyMatchLogo(child)
                                if txtLbl and txtLbl.Text ~= txt then
                                    txtLbl.Text = txt
                                end
                            end
                            if txtLbl then
                                applyBlurStateToLabel(txtLbl, blurOn)
                            end
                        end
                    end
                end
            end
            for lbl, orig in pairs(spoofedOrigText) do
                if lbl and lbl.Parent and lbl:IsA("TextLabel") and Config.StreamerMode then
                    local rep, chg = replacePlainAll(orig, LocalPlayer.Name, txt)
                    local dName = LocalPlayer.DisplayName
                    if dName and dName ~= "" then
                        local rep2, chg2 = replacePlainAll(rep, dName, txt)
                        if chg2 then rep = rep2; chg = true end
                    end
                    if chg and lbl.Text ~= rep then lbl.Text = rep end
                end
            end
        end
    end)
    local function startTypewriter()
        _G.Nexara_StreamerToken = (_G.Nexara_StreamerToken or 0) + 1
        local myToken = _G.Nexara_StreamerToken
        isTypewriterRunning = true
        task.spawn(function()
            local wordIndex = 1
            while Config.StreamerMode and myToken == _G.Nexara_StreamerToken do
                local targetWord = WORDS[wordIndex]
                for i = 1, #targetWord do
                    if not Config.StreamerMode or myToken ~= _G.Nexara_StreamerToken then return end
                    updateUsernameLabels(targetWord:sub(1, i))
                    task.wait(0.07)
                end
                local holdStart = os.clock()
                while (os.clock() - holdStart < 3.0) do
                    if not Config.StreamerMode or myToken ~= _G.Nexara_StreamerToken then return end
                    task.wait(0.2)
                end
                for i = #targetWord - 1, 0, -1 do
                    if not Config.StreamerMode or myToken ~= _G.Nexara_StreamerToken then return end
                    updateUsernameLabels(targetWord:sub(1, i))
                    task.wait(0.04)
                end
                local pauseStart = os.clock()
                while (os.clock() - pauseStart < 0.25) do
                    if not Config.StreamerMode or myToken ~= _G.Nexara_StreamerToken then return end
                    task.wait(0.05)
                end
                wordIndex = (wordIndex % #WORDS) + 1
            end
        end)
    end
    local function stopTypewriter()
        _G.Nexara_StreamerToken = (_G.Nexara_StreamerToken or 0) + 1
        isTypewriterRunning = false
    end
    local removeBorderLogo = LPH_NO_VIRTUALIZE(function(border)
        if not border then return end
        local logo = border:FindFirstChild("Nexara_Logo")
        if logo then
            pcall(_P.D, logo)
        end
    end)
    local spoofGenericText = LPH_NO_VIRTUALIZE(function(lbl)
        if not lbl or not lbl:IsA("TextLabel") then return end
        local txt = lbl.Text
        if not txt or txt == "" then return end
        local pName = LocalPlayer.Name
        local dName = LocalPlayer.DisplayName
        local target = currentText or "Nexara"
        local changed = false
        local newTxt = txt
        if pName and pName ~= "" then
            local rep, c1 = replacePlainAll(newTxt, pName, target)
            if c1 then
                newTxt = rep
                changed = true
            end
        end
        if dName and dName ~= "" then
            local rep, c2 = replacePlainAll(newTxt, dName, target)
            if c2 then
                newTxt = rep
                changed = true
            end
        end
        if changed and lbl.Text ~= newTxt then
            if spoofedOrigText[lbl] == nil then
                spoofedOrigText[lbl] = txt
            end
            lbl.Text = newTxt
        end
    end)
    local function ensurePgDescWatcher(pg)
        if pgDescConn or not pg then return end
        pgDescConn = pg.DescendantAdded:Connect(function(desc)
            if (Config.StreamerMode or Config.AvatarCopy_BlurName) and desc:IsA("TextLabel") then
                task.defer(function()
                    if not desc or not desc.Parent then return end
                    local top = desc:FindFirstAncestorOfClass("ScreenGui")
                    if top and (top.Name:find("^Nexara") or top.Name == "TouchGui") then return end
                    local hadName = containsLocalName(desc.Text)
                    if Config.StreamerMode then
                        pcall(spoofGenericText, desc)
                    end
                    if Config.AvatarCopy_BlurName and (hadName or containsLocalName(desc.Text)) then
                        applyBlurStateToLabel(desc, true)
                    end
                end)
            end
        end)
        table.insert(activeConnections, pgDescConn)
        table.insert(ScriptConnections, pgDescConn)
    end
    local lastScanClock = 0
    local lastGenericScanClock = 0
    local stepSpoof = LPH_NO_VIRTUALIZE(function()
        local streamerOn = (Config.StreamerMode == true)
        local blurOn = (Config.AvatarCopy_BlurName == true)
        if not streamerOn and not blurOn then return end
        if IsCutsceneActive and IsCutsceneActive() then return end
        if streamerOn and not isTypewriterRunning then
            startTypewriter()
        end
        local pg = (cachedPg and cachedPg.Parent == LocalPlayer) and cachedPg or LocalPlayer:FindFirstChild("PlayerGui")
        if not pg then return end
        cachedPg = pg
        ensurePgDescWatcher(pg)
        local your = (cachedYour and cachedYour.Parent) and cachedYour or nil
        if not your then
            your = findSpectatorYour(pg)
            cachedYour = your
        end
        if your then
            local uLbl = (cachedULbl and cachedULbl.Parent == your) and cachedULbl or your:FindFirstChild("Username")
            cachedULbl = uLbl
            if uLbl and uLbl:IsA("TextLabel") then
                if streamerOn and uLbl.Text ~= currentText then
                    uLbl.Text = currentText
                end
                applyBlurStateToLabel(uLbl, blurOn)
            end
            if streamerOn then
                local gLbl = (cachedGLbl and cachedGLbl.Parent == your) and cachedGLbl or your:FindFirstChild("Gears")
                cachedGLbl = gLbl
                if gLbl and gLbl:IsA("TextLabel") and gLbl.Text ~= TARGET_GEARS then
                    gLbl.Text = TARGET_GEARS
                end
                local sLbl = (cachedSLbl and cachedSLbl.Parent == your) and cachedSLbl or your:FindFirstChild("Screws")
                cachedSLbl = sLbl
                if sLbl and sLbl:IsA("TextLabel") and sLbl.Text ~= TARGET_SCREWS then
                    sLbl.Text = TARGET_SCREWS
                end
                local border = (cachedBorder and cachedBorder.Parent == your) and cachedBorder or your:FindFirstChild("Border")
                cachedBorder = border
                if border then
                    removeBorderLogo(border)
                    local lLbl = (cachedLLbl and cachedLLbl.Parent == border) and cachedLLbl or border:FindFirstChild("Level")
                    cachedLLbl = lLbl
                    if lLbl and lLbl:IsA("TextLabel") and lLbl.Text ~= TARGET_LEVEL then
                        lLbl.Text = TARGET_LEVEL
                    end
                end
            end
        end
        local now = os.clock()
        if now - lastScanClock > 0.5 then
            lastScanClock = now
            for _, hudName in ipairs(HUD_NAMES) do
                local hud = pg:FindFirstChild(hudName)
                local bl = hud and (hud:FindFirstChild("bottom left") or hud:FindFirstChild("BottomLeft") or hud:FindFirstChild("Players"))
                local container = bl and (bl:FindFirstChild("Frame") or bl)
                if container then
                    for _, child in ipairs(container:GetChildren()) do
                        local uId = child:GetAttribute("UserId")
                        local txtLbl = (child:IsA("TextLabel") and child) or child:FindFirstChildOfClass("TextLabel") or child:FindFirstChild("TextLabel")
                        local isMySlot = (child:GetAttribute("Nexara_MySlot") == true)
                            or (tonumber(uId) == LocalPlayer.UserId)
                            or (hudName:find("^Survivor") and child.Name == "Survivor1" and (not uId or tonumber(uId) == LocalPlayer.UserId))
                            or (txtLbl and (containsLocalName(txtLbl.Text) or (streamerOn and (txtLbl.Text == WORDS[1] or txtLbl.Text == WORDS[2] or txtLbl.Text == currentText))))
                        if isMySlot then
                            child:SetAttribute("Nexara_MySlot", true)
                            if streamerOn then
                                applyMatchLogo(child)
                                if txtLbl and txtLbl.Text ~= currentText then
                                    txtLbl.Text = currentText
                                end
                            end
                            if txtLbl then
                                applyBlurStateToLabel(txtLbl, blurOn)
                            end
                        end
                    end
                end
            end

            if now - lastGenericScanClock > 3.5 then
                lastGenericScanClock = now
                for _, sg in ipairs(pg:GetChildren()) do
                    if sg:IsA("ScreenGui") and sg.Enabled and not sg.Name:find("^Nexara") and sg.Name ~= "TouchGui" and sg.Name ~= "Freecam" then
                        for _, d in ipairs(_P.Q(sg, "TextLabel")) do
                            if d:IsA("TextLabel") then
                                if streamerOn then spoofGenericText(d) end
                                if blurOn and (containsLocalName(d.Text) or spoofedOrigText[d] ~= nil or blurredInGameLabels[d]) then
                                    applyBlurStateToLabel(d, true)
                                end
                            end
                        end
                    end
                end
            end
            if LocalPlayer.Character then
                local head = LocalPlayer.Character:FindFirstChild("Head")
                if head then
                    for _, d in ipairs(_P.Q(head, "TextLabel")) do
                        if d:IsA("TextLabel") then
                            if streamerOn then spoofGenericText(d) end
                            if blurOn and (containsLocalName(d.Text) or spoofedOrigText[d] ~= nil or blurredInGameLabels[d]) then
                                applyBlurStateToLabel(d, true)
                            end
                        end
                    end
                end
            end
        end
    end)
    local function restoreOriginal()
        stopTypewriter()
        local blurOn = (Config.AvatarCopy_BlurName == true)
        local pg = LocalPlayer:FindFirstChild("PlayerGui")
        if pg then
            for _, hudName in ipairs(HUD_NAMES) do
                local hud = pg:FindFirstChild(hudName)
                local bl = hud and (hud:FindFirstChild("bottom left") or hud:FindFirstChild("BottomLeft") or hud:FindFirstChild("Players"))
                local container = bl and (bl:FindFirstChild("Frame") or bl)
                if container then
                    for _, child in ipairs(container:GetChildren()) do
                        local uId = child:GetAttribute("UserId")
                        local txtLbl = (child:IsA("TextLabel") and child) or child:FindFirstChildOfClass("TextLabel") or child:FindFirstChild("TextLabel")
                        local isMySlot = (child:GetAttribute("Nexara_MySlot") == true)
                            or (tonumber(uId) == LocalPlayer.UserId)
                            or (hudName:find("^Survivor") and child.Name == "Survivor1" and (not uId or tonumber(uId) == LocalPlayer.UserId))
                            or (txtLbl and (txtLbl.Text == WORDS[1] or txtLbl.Text == WORDS[2] or txtLbl.Text == currentText))
                        if isMySlot then
                            removeMatchLogo(child)
                            if txtLbl then
                                txtLbl.Text = LocalPlayer.Name
                                applyBlurStateToLabel(txtLbl, blurOn)
                            end
                        end
                    end
                end
            end
            for lbl, orig in pairs(spoofedOrigText) do
                if lbl and lbl.Parent and lbl:IsA("TextLabel") then
                    lbl.Text = orig
                end
            end
            table.clear(spoofedOrigText)
            local your = findSpectatorYour(pg)
            if your then
                local uLbl = your:FindFirstChild("Username")
                if uLbl and uLbl:IsA("TextLabel") then
                    uLbl.Text = LocalPlayer.Name
                    applyBlurStateToLabel(uLbl, blurOn)
                end
                local realGears = LocalPlayer:GetAttribute("Gears")
                local gLbl = your:FindFirstChild("Gears")
                if gLbl and gLbl:IsA("TextLabel") then
                    gLbl.Text = (realGears ~= nil and tostring(realGears)) or originalData.Gears or "0"
                end
                local realScrews = LocalPlayer:GetAttribute("Screws")
                local sLbl = your:FindFirstChild("Screws")
                if sLbl and sLbl:IsA("TextLabel") then
                    sLbl.Text = (realScrews ~= nil and tostring(realScrews)) or originalData.Screws or "0"
                end
                local border = your:FindFirstChild("Border")
                if border then
                    local realLevel = LocalPlayer:GetAttribute("Level")
                    local lLbl = border:FindFirstChild("Level")
                    if lLbl and lLbl:IsA("TextLabel") then
                        lLbl.Text = (realLevel ~= nil and tostring(realLevel)) or originalData.Level or "1"
                    end
                    removeBorderLogo(border)
                end
            end
        end
    end
    StreamerManager.SetEnabled = function(enabled)
        Config.StreamerMode = (enabled == true)
        if Config.StreamerMode then
            startTypewriter()
            lastScanClock = 0
            lastGenericScanClock = 0
            stepSpoof()
        else
            restoreOriginal()
        end
    end
    StreamerManager.SetBlurName = function(enabled)
        Config.AvatarCopy_BlurName = (enabled == true)
        if Config.AvatarCopy_BlurName then
            lastScanClock = 0
            lastGenericScanClock = 0
            stepSpoof()
        else
            clearAllBlurredInGameLabels()
        end
    end
    StreamerManager.Step = stepSpoof
    StreamerManager.Init = function()
        local pg = LocalPlayer:FindFirstChild("PlayerGui")
        if pg then
            ensurePgDescWatcher(pg)
        end
        if Config.StreamerMode or Config.AvatarCopy_BlurName then
            task.defer(function()
                if Config.StreamerMode then startTypewriter() end
                lastScanClock = 0
                stepSpoof()
            end)
        end
    end
end)()
StreamerManager.Init()
_G.Nexara_SetStreamerMode = StreamerManager.SetEnabled
_G.Nexara_SetBlurName = StreamerManager.SetBlurName
;(function()
    local colSvc = CollectionService or (game and game:GetService("CollectionService"))
    local rsSvc = ReplicatedStorage or (game and game:GetService("ReplicatedStorage"))
    local wsSvc = Workspace or workspace or (game and game:GetService("Workspace"))

    local mgr = {
        ActiveUserId = nil,
        ActiveUsername = nil,
    }
    local uidCache = {}
    local applyToken = 0
    local origSnapshot = nil
    local lastSnapshotChar = nil
    local watchedChar = nil
    local charWatchConns = {}
    local cleaningCopied = false

    local KILLER_PLR_ATTRS = {
        "MorphedKiller", "Killer", "isKiller", "IsKiller",
    }
    local KILLER_CHAR_ATTRS = {
        "MorphedKiller", "SelectedKiller", "Veil", "Butcher", "Killer",
        "isKiller", "IsKiller", "Hidden", "Masked", "corrupt",
        "Spears", "EmpoweredSpear", "spearmode", "BloodLust", "IsCarrying",
        "Carrying", "Mask", "MaskExpired", "StalkStage", "StalkerStage2Remaining",
        "PlacingTrap", "ChainLatched", "preparem2", "invisible", "LakeMist", "Pursuit",
        "Frenzy", "Stage",
    }
    local KILLER_NUM_ATTRS = {
        Spears = true,
        BloodLust = true,
        StalkStage = true,
        StalkerStage2Remaining = true,
        Stage = true,
    }
    local KILLER_CHILD_NAMES = {
        Lookscriptkiller = true,
        Spear = true,
        Spear1 = true,
        Spear2 = true,
        spearmanager = true,
        Weapon = true,
        WeaponHolder = true,
        Curetool = true,
        Abysswalker = true,
        Beartrap = true,
        BearTrap = true,
        Collider = true,
        Killerost = true,
        pamela = true,
        PursuitPalletPredict = true,
        Stalker = true,
        Chainsaw = true,
    }

    local function trimName(s)
        return tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", "")
    end

    local function isTruthyKillerAttr(val, allowZero)
        if val == nil or val == false then return false end
        if type(val) == "string" then
            local low = val:lower()
            return low ~= "" and low ~= "false" and low ~= "none" and low ~= "nil"
                and low ~= "survivor" and low ~= "lobby" and low ~= "spectator" and low ~= "spectators"
        end
        if type(val) == "number" then
            return allowZero == true or val > 0
        end
        return true
    end

    local function isKillerCharacter(plr, char)
        if plr and plr.Team and tostring(plr.Team.Name or ""):lower() == "killer" then
            return true
        end
        if char and colSvc and colSvc.HasTag and colSvc:HasTag(char, "Killer") then
            return true
        end
        if plr and plr.GetAttribute then
            for _, attrName in ipairs(KILLER_PLR_ATTRS) do
                if isTruthyKillerAttr(plr:GetAttribute(attrName), false) then
                    return true
                end
            end
        end
        if char then
            if char.GetAttribute then
                for _, attrName in ipairs(KILLER_CHAR_ATTRS) do
                    if isTruthyKillerAttr(char:GetAttribute(attrName), KILLER_NUM_ATTRS[attrName]) then
                        return true
                    end
                end
            end
            for _, ch in ipairs(char:GetChildren()) do
                if KILLER_CHILD_NAMES[ch.Name] then
                    return true
                end
                if ch.Name == "Hat" and ch:IsA("BasePart") then
                    return true
                end
                if ch:IsA("Accessory") and colSvc and colSvc.HasTag and colSvc:HasTag(ch, "HeadAccessory") then
                    return true
                end
            end
        end
        if plr then
            local okCam, isLockFp = pcall(function()
                if Enum and Enum.CameraMode and plr.CameraMode == Enum.CameraMode.LockFirstPerson then
                    return true
                end
                local maxZ = tonumber(plr.CameraMaxZoomDistance)
                return maxZ ~= nil and maxZ <= 0.6
            end)
            if okCam and isLockFp == true then
                return true
            end
        end
        if IsKiller then
            local ok, res = pcall(IsKiller, plr)
            if ok and res == true then return true end
        end
        return false
    end

    local function markCopied(inst)
        if inst and inst.SetAttribute then
            pcall(inst.SetAttribute, inst, "Nexara_CopiedAvatar", true)
        end
        return inst
    end

    local function cleanupCopiedAvatarFromChar(char)
        if cleaningCopied or not char or not char.Parent then return false end
        cleaningCopied = true
        local removed = false
        pcall(function()
            for _, ch in ipairs(char:GetChildren()) do
                if ch.GetAttribute and ch:GetAttribute("Nexara_CopiedAvatar") == true then
                    pcall(ch.Destroy, ch)
                    removed = true
                end
            end
            local head = char:FindFirstChild("Head")
            if head then
                for _, item in ipairs(head:GetChildren()) do
                    if item.GetAttribute and item:GetAttribute("Nexara_CopiedAvatar") == true then
                        pcall(item.Destroy, item)
                        removed = true
                    end
                end
                if not head:FindFirstChildOfClass("SpecialMesh") and origSnapshot and lastSnapshotChar == char and origSnapshot.HeadItems then
                    for _, item in ipairs(origSnapshot.HeadItems) do
                        if item:IsA("SpecialMesh") then
                            item:Clone().Parent = head
                            break
                        end
                    end
                end
            end
            local cam = wsSvc and wsSvc.CurrentCamera
            local isScriptableCam = cam and Enum and Enum.CameraType and cam.CameraType == Enum.CameraType.Scriptable
            local okLock, isLockFp = pcall(function()
                return LocalPlayer and Enum and Enum.CameraMode and LocalPlayer.CameraMode == Enum.CameraMode.LockFirstPerson
            end)
            if okLock and isLockFp == true and not isScriptableCam then
                if head and head:IsA("BasePart") then
                    head.LocalTransparencyModifier = 1
                end
                for _, ch in ipairs(char:GetChildren()) do
                    if ch:IsA("Accessory") and colSvc and colSvc.HasTag and colSvc:HasTag(ch, "HeadAccessory") then
                        local h = ch:FindFirstChild("Handle")
                        if h and h:IsA("BasePart") then
                            h.LocalTransparencyModifier = 1
                        end
                    end
                end
            end
        end)
        cleaningCopied = false
        return removed
    end

    local function disconnectCharWatch()
        for _, c in ipairs(charWatchConns) do
            if c and c.Disconnect then pcall(c.Disconnect, c) end
        end
        charWatchConns = {}
        watchedChar = nil
    end

    local function bindWatch(sig, fn)
        if not sig or not sig.Connect then return end
        local ok, conn = pcall(sig.Connect, sig, fn)
        if ok and conn then
            table.insert(charWatchConns, conn)
        end
    end

    local function watchCharForKiller(char)
        if not char or not char.Parent then return end
        if watchedChar == char then return end
        disconnectCharWatch()
        watchedChar = char

        local function onPotentialKillerChange()
            if not ScriptRunning or watchedChar ~= char or not char.Parent then
                disconnectCharWatch()
                return
            end
            if isKillerCharacter(LocalPlayer, char) then
                applyToken = applyToken + 1
                cleanupCopiedAvatarFromChar(char)
            end
        end

        onPotentialKillerChange()
        bindWatch(char.ChildAdded, onPotentialKillerChange)
        bindWatch(char.AttributeChanged, onPotentialKillerChange)
        bindWatch(char.AncestryChanged, function()
            if not char.Parent then
                disconnectCharWatch()
            end
        end)
        if LocalPlayer then
            if LocalPlayer.GetPropertyChangedSignal then
                local okT, sigT = pcall(LocalPlayer.GetPropertyChangedSignal, LocalPlayer, "Team")
                if okT then bindWatch(sigT, onPotentialKillerChange) end
                local okC, sigC = pcall(LocalPlayer.GetPropertyChangedSignal, LocalPlayer, "CameraMode")
                if okC then bindWatch(sigC, onPotentialKillerChange) end
            end
            bindWatch(LocalPlayer.AttributeChanged, onPotentialKillerChange)
        end
        if colSvc and colSvc.GetInstanceAddedSignal then
            local okK, sigK = pcall(colSvc.GetInstanceAddedSignal, colSvc, "Killer")
            if okK then
                bindWatch(sigK, function(inst)
                    if inst == char then onPotentialKillerChange() end
                end)
            end
            local okH, sigH = pcall(colSvc.GetInstanceAddedSignal, colSvc, "HeadAccessory")
            if okH then
                bindWatch(sigH, function(inst)
                    if inst and (inst.Parent == char or (inst.IsDescendantOf and inst:IsDescendantOf(char))) then
                        onPotentialKillerChange()
                    end
                end)
            end
        end
    end

    local function waitForSafeAvatarSpawn(newChar, myToken)
        task.wait(0.40)
        if myToken ~= applyToken or not ScriptRunning or not newChar or not newChar.Parent then return false end
        if LocalPlayer and LocalPlayer.Character and LocalPlayer.Character ~= newChar then return false end
        if not (Config and Config.AvatarCopy_Enabled) then return false end
        if isKillerCharacter(LocalPlayer, newChar) then
            cleanupCopiedAvatarFromChar(newChar)
            return false
        end

        local inLobbyNow = false
        if IsInLobby then
            local okL, resL = pcall(IsInLobby)
            if okL and resL == true then inLobbyNow = true end
        end
        local teamName = LocalPlayer and LocalPlayer.Team and tostring(LocalPlayer.Team.Name or ""):lower() or ""
        local inLobbyTeam = (teamName == "lobby" or teamName == "spectator" or teamName == "spectators")
        local rsRound = rsSvc and rsSvc.GetAttribute and rsSvc:GetAttribute("RoundInProgress") == true
        local wsRound = wsSvc and wsSvc.GetAttribute and wsSvc:GetAttribute("RoundInProgress") == true
        local roundActive = (rsRound == true) or (wsRound == true)
        local roundScripts = newChar.GetAttribute and newChar:GetAttribute("RoundScriptsActive") == true

        if inLobbyNow and inLobbyTeam and not roundActive and not roundScripts then
            task.wait(0.05)
            if myToken ~= applyToken or not ScriptRunning or not newChar.Parent then return false end
            if LocalPlayer and LocalPlayer.Character and LocalPlayer.Character ~= newChar then return false end
            if isKillerCharacter(LocalPlayer, newChar) then
                cleanupCopiedAvatarFromChar(newChar)
                return false
            end
            return true
        end

        local elapsed = 0.40
        while elapsed < 2.20 do
            task.wait(0.10)
            elapsed = elapsed + 0.10
            if myToken ~= applyToken or not ScriptRunning or not newChar.Parent then return false end
            if LocalPlayer and LocalPlayer.Character and LocalPlayer.Character ~= newChar then return false end
            if not (Config and Config.AvatarCopy_Enabled) then return false end
            if isKillerCharacter(LocalPlayer, newChar) then
                cleanupCopiedAvatarFromChar(newChar)
                return false
            end
            local curTeam = LocalPlayer and LocalPlayer.Team and tostring(LocalPlayer.Team.Name or ""):lower() or ""
            local curScripts = newChar.GetAttribute and newChar:GetAttribute("RoundScriptsActive") == true
            local hasSurv = (newChar:FindFirstChild("Skillcheck-gen") ~= nil) or (newChar:FindFirstChild("ProgressBar") ~= nil)
            local settledSurv = (curTeam == "survivors" or curTeam == "survivor") and elapsed >= 0.85
            if curScripts or hasSurv or settledSurv then
                break
            end
        end

        if myToken ~= applyToken or not ScriptRunning or not newChar.Parent then return false end
        if LocalPlayer and LocalPlayer.Character and LocalPlayer.Character ~= newChar then return false end
        if not (Config and Config.AvatarCopy_Enabled) then return false end
        if isKillerCharacter(LocalPlayer, newChar) then
            cleanupCopiedAvatarFromChar(newChar)
            return false
        end
        return true
    end

    local function destroyCloneList(list)
        if type(list) ~= "table" then return end
        for _, item in ipairs(list) do
            local inst = (type(item) == "table" and item.Destroy == nil and item.Clone) or item
            if inst then pcall(inst.Destroy, inst) end
        end
    end

    local function clearOrigSnapshot()
        if not origSnapshot then return end
        if origSnapshot.BodyColors then pcall(origSnapshot.BodyColors.Destroy, origSnapshot.BodyColors) end
        if origSnapshot.Shirt then pcall(origSnapshot.Shirt.Destroy, origSnapshot.Shirt) end
        if origSnapshot.Pants then pcall(origSnapshot.Pants.Destroy, origSnapshot.Pants) end
        if origSnapshot.ShirtGraphic then pcall(origSnapshot.ShirtGraphic.Destroy, origSnapshot.ShirtGraphic) end
        destroyCloneList(origSnapshot.Meshes)
        destroyCloneList(origSnapshot.HeadItems)
        destroyCloneList(origSnapshot.Accessories)
        origSnapshot = nil
        lastSnapshotChar = nil
    end

    local function extractWeldMeta(acc)
        local handle = acc and acc:FindFirstChild("Handle")
        if not handle then return nil end
        local w = handle:FindFirstChildOfClass("Weld")
        if w and w.Part0 and w.Part1 then
            return {
                part0Name = w.Part0.Name,
                part1Name = w.Part1.Name,
                c0 = w.C0,
                c1 = w.C1,
            }
        end
        return nil
    end

    local function cloneSanitizedAccessory(accSource, tagCopied)
        local accClone = accSource:Clone()
        for _, d in ipairs(_P.Q(accClone, "LuaSourceContainer, BasePart")) do
            if d:IsA("LuaSourceContainer") then
                pcall(d.Destroy, d)
            elseif d:IsA("BasePart") then
                d.CanCollide = false
                d.Massless = true
                d.Anchored = false
                d.CanTouch = false
                d.CanQuery = false
            end
        end
        if tagCopied then
            accClone:SetAttribute("Nexara_CopiedAvatar", true)
        end
        return accClone
    end

    local function attachAccessoryToChar(accClone, weldMeta, char)
        local handle = accClone and accClone:FindFirstChild("Handle")
        if handle then
            for _, d in ipairs(handle:GetChildren()) do
                if d:IsA("Weld") or d:IsA("Motor6D") then
                    pcall(d.Destroy, d)
                end
            end
        end
        accClone.Parent = char
        if not handle or not handle:IsA("BasePart") then return end
        local attached = false
        if weldMeta then
            if weldMeta.part0Name == "Handle" and weldMeta.part1Name then
                local targetPart = char:FindFirstChild(weldMeta.part1Name)
                if targetPart and targetPart:IsA("BasePart") then
                    handle.CFrame = targetPart.CFrame * weldMeta.c1 * weldMeta.c0:Inverse()
                    local nw = Instance.new("Weld")
                    nw.Name = "AccessoryWeld"
                    nw.Part0 = handle
                    nw.Part1 = targetPart
                    nw.C0 = weldMeta.c0
                    nw.C1 = weldMeta.c1
                    nw.Parent = handle
                    attached = true
                end
            elseif weldMeta.part1Name == "Handle" and weldMeta.part0Name then
                local targetPart = char:FindFirstChild(weldMeta.part0Name)
                if targetPart and targetPart:IsA("BasePart") then
                    handle.CFrame = targetPart.CFrame * weldMeta.c0 * weldMeta.c1:Inverse()
                    local nw = Instance.new("Weld")
                    nw.Name = "AccessoryWeld"
                    nw.Part0 = targetPart
                    nw.Part1 = handle
                    nw.C0 = weldMeta.c0
                    nw.C1 = weldMeta.c1
                    nw.Parent = handle
                    attached = true
                end
            end
        end
        if not attached then
            for _, hAtt in ipairs(handle:GetChildren()) do
                if hAtt:IsA("Attachment") then
                    for _, desc in ipairs(_P.Q(char, "Attachment")) do
                        if desc ~= hAtt and desc:IsA("Attachment") and desc.Name == hAtt.Name and desc.Parent and desc.Parent:IsA("BasePart") and not desc:IsDescendantOf(accClone) then
                            handle.CFrame = desc.Parent.CFrame * desc.CFrame * hAtt.CFrame:Inverse()
                            local nw = Instance.new("Weld")
                            nw.Name = "AccessoryWeld"
                            nw.Part0 = handle
                            nw.Part1 = desc.Parent
                            nw.C0 = hAtt.CFrame
                            nw.C1 = desc.CFrame
                            nw.Parent = handle
                            attached = true
                            break
                        end
                    end
                    if attached then break end
                end
            end
        end
    end

    local function captureSnapshot(char)
        if not char or lastSnapshotChar == char and origSnapshot then return end
        clearOrigSnapshot()
        local snap = {
            BodyColors = nil,
            Shirt = nil,
            Pants = nil,
            ShirtGraphic = nil,
            PartColors = {},
            Meshes = {},
            HeadItems = {},
            Accessories = {},
        }
        for _, ch in ipairs(char:GetChildren()) do
            if not (ch.GetAttribute and ch:GetAttribute("Nexara_CopiedAvatar") == true) then
                if ch:IsA("BodyColors") and not snap.BodyColors then
                    snap.BodyColors = ch:Clone()
                elseif ch:IsA("Shirt") and not snap.Shirt then
                    snap.Shirt = ch:Clone()
                elseif ch:IsA("Pants") and not snap.Pants then
                    snap.Pants = ch:Clone()
                elseif ch:IsA("ShirtGraphic") and not snap.ShirtGraphic then
                    snap.ShirtGraphic = ch:Clone()
                elseif ch:IsA("CharacterMesh") then
                    table.insert(snap.Meshes, ch:Clone())
                elseif ch:IsA("Accessory") then
                    local wMeta = extractWeldMeta(ch)
                    table.insert(snap.Accessories, {
                        Clone = cloneSanitizedAccessory(ch, false),
                        WeldMeta = wMeta,
                    })
                elseif ch:IsA("BasePart") then
                    snap.PartColors[ch.Name] = ch.Color
                end
            end
        end
        local head = char:FindFirstChild("Head")
        if head then
            for _, item in ipairs(head:GetChildren()) do
                if not (item.GetAttribute and item:GetAttribute("Nexara_CopiedAvatar") == true) then
                    if item:IsA("Decal") or item:IsA("SpecialMesh") or item:IsA("BlockMesh") or item:IsA("CylinderMesh") then
                        table.insert(snap.HeadItems, item:Clone())
                    end
                end
            end
        end
        origSnapshot = snap
        lastSnapshotChar = char
    end

    local function clearAppearanceFromChar(char)
        if not char then return end
        for _, ch in ipairs(char:GetChildren()) do
            if ch:IsA("Accessory") or ch:IsA("CharacterMesh") or ch:IsA("Shirt") or ch:IsA("Pants") or ch:IsA("ShirtGraphic") or ch:IsA("BodyColors") then
                pcall(ch.Destroy, ch)
            end
        end
        local head = char:FindFirstChild("Head")
        if head then
            for _, item in ipairs(head:GetChildren()) do
                if item:IsA("Decal") or item:IsA("SpecialMesh") or item:IsA("BlockMesh") or item:IsA("CylinderMesh") then
                    pcall(item.Destroy, item)
                end
            end
        end
    end

    local function applyBodyColorsToParts(bc, char)
        if not bc or not char then return end
        local map = {
            Head = bc.HeadColor3,
            Torso = bc.TorsoColor3,
            ["Left Arm"] = bc.LeftArmColor3,
            ["Right Arm"] = bc.RightArmColor3,
            ["Left Leg"] = bc.LeftLegColor3,
            ["Right Leg"] = bc.RightLegColor3,
            UpperTorso = bc.TorsoColor3,
            LowerTorso = bc.TorsoColor3,
            LeftUpperArm = bc.LeftArmColor3,
            LeftLowerArm = bc.LeftArmColor3,
            LeftHand = bc.LeftArmColor3,
            RightUpperArm = bc.RightArmColor3,
            RightLowerArm = bc.RightArmColor3,
            RightHand = bc.RightArmColor3,
            LeftUpperLeg = bc.LeftLegColor3,
            LeftLowerLeg = bc.LeftLegColor3,
            LeftFoot = bc.LeftLegColor3,
            RightUpperLeg = bc.RightLegColor3,
            RightLowerLeg = bc.RightLegColor3,
            RightFoot = bc.RightLegColor3,
        }
        for partName, col in pairs(map) do
            local p = char:FindFirstChild(partName)
            if p and p:IsA("BasePart") then
                p.Color = col
            end
        end
    end

    local function applySnapshotToChar(snap, char)
        if not snap or not char then return end
        clearAppearanceFromChar(char)
        if snap.BodyColors then
            local bc = snap.BodyColors:Clone()
            bc.Parent = char
            applyBodyColorsToParts(bc, char)
        end
        for partName, col in pairs(snap.PartColors or {}) do
            local p = char:FindFirstChild(partName)
            if p and p:IsA("BasePart") then
                p.Color = col
            end
        end
        if snap.Shirt then snap.Shirt:Clone().Parent = char end
        if snap.Pants then snap.Pants:Clone().Parent = char end
        if snap.ShirtGraphic then snap.ShirtGraphic:Clone().Parent = char end
        for _, m in ipairs(snap.Meshes or {}) do
            m:Clone().Parent = char
        end
        local head = char:FindFirstChild("Head")
        if head then
            for _, item in ipairs(snap.HeadItems or {}) do
                item:Clone().Parent = head
            end
        end
        for _, entry in ipairs(snap.Accessories or {}) do
            local accClone = cloneSanitizedAccessory(entry.Clone, false)
            attachAccessoryToChar(accClone, entry.WeldMeta, char)
        end
    end

    local function applyModelAppearanceToChar(model, char)
        if not model or not char or isKillerCharacter(LocalPlayer, char) then return false end
        clearAppearanceFromChar(char)
        local srcBc = model:FindFirstChildOfClass("BodyColors")
        if srcBc then
            local bc = markCopied(srcBc:Clone())
            bc.Parent = char
            applyBodyColorsToParts(bc, char)
        else
            for _, ch in ipairs(model:GetChildren()) do
                if ch:IsA("BasePart") then
                    local dst = char:FindFirstChild(ch.Name)
                    if dst and dst:IsA("BasePart") then
                        dst.Color = ch.Color
                    end
                end
            end
        end
        local srcShirt = model:FindFirstChildOfClass("Shirt")
        if srcShirt then markCopied(srcShirt:Clone()).Parent = char end
        local srcPants = model:FindFirstChildOfClass("Pants")
        if srcPants then markCopied(srcPants:Clone()).Parent = char end
        local srcTShirt = model:FindFirstChildOfClass("ShirtGraphic")
        if srcTShirt then markCopied(srcTShirt:Clone()).Parent = char end
        for _, ch in ipairs(model:GetChildren()) do
            if ch:IsA("CharacterMesh") then
                markCopied(ch:Clone()).Parent = char
            end
        end
        local srcHead = model:FindFirstChild("Head")
        local dstHead = char:FindFirstChild("Head")
        if srcHead and dstHead then
            for _, item in ipairs(srcHead:GetChildren()) do
                if item:IsA("Decal") or item:IsA("SpecialMesh") or item:IsA("BlockMesh") or item:IsA("CylinderMesh") then
                    markCopied(item:Clone()).Parent = dstHead
                end
            end
        end
        for _, ch in ipairs(model:GetChildren()) do
            if ch:IsA("Accessory") then
                local wMeta = extractWeldMeta(ch)
                local accClone = cloneSanitizedAccessory(ch, true)
                attachAccessoryToChar(accClone, wMeta, char)
            end
        end
        return true
    end

    mgr.ResolveUserId = function(nameOrId)
        local trimmed = trimName(nameOrId)
        if trimmed == "" or trimmed == "None" then return nil end
        if trimmed:match("^%d+$") then
            local uid = tonumber(trimmed)
            if uid and uid > 0 then return uid end
        end
        local key = trimmed:lower()
        if uidCache[key] then return uidCache[key] end
        for _, p in ipairs(Players:GetPlayers()) do
            if p.Name:lower() == key then
                uidCache[key] = p.UserId
                return p.UserId
            end
        end
        for _, p in ipairs(Players:GetPlayers()) do
            if p.DisplayName:lower() == key then
                uidCache[key] = p.UserId
                return p.UserId
            end
        end
        local okUid, uid = pcall(function()
            return Players:GetUserIdFromNameAsync(trimmed)
        end)
        if okUid and type(uid) == "number" and uid > 0 then
            uidCache[key] = uid
            return uid
        end
        return nil
    end

    mgr.ApplyUserIdToCharacter = function(userId, char, expectedToken)
        if not userId or not char or not char.Parent then return false end
        watchCharForKiller(char)
        if isKillerCharacter(LocalPlayer, char) then
            cleanupCopiedAvatarFromChar(char)
            return false
        end
        local hum = char:FindFirstChildOfClass("Humanoid") or char:WaitForChild("Humanoid", 3)
        local head = char:FindFirstChild("Head") or char:WaitForChild("Head", 3)
        if not hum or not head or not char.Parent then return false end
        if LocalPlayer and LocalPlayer.Character and LocalPlayer.Character ~= char then return false end
        if expectedToken and expectedToken ~= applyToken then return false end
        if isKillerCharacter(LocalPlayer, char) then
            cleanupCopiedAvatarFromChar(char)
            return false
        end
        captureSnapshot(char)
        local okDesc, desc = pcall(function()
            return Players:GetHumanoidDescriptionFromUserId(userId)
        end)
        if not okDesc or not desc then return false end
        if expectedToken and expectedToken ~= applyToken then return false end
        if not char.Parent or (LocalPlayer and LocalPlayer.Character and LocalPlayer.Character ~= char) then return false end
        if isKillerCharacter(LocalPlayer, char) then
            cleanupCopiedAvatarFromChar(char)
            return false
        end
        local rigType = hum.RigType or Enum.HumanoidRigType.R6
        local okModel, model = pcall(function()
            return Players:CreateHumanoidModelFromDescription(desc, rigType)
        end)
        if not okModel or not model then return false end
        if (expectedToken and expectedToken ~= applyToken) or (not char.Parent)
           or (LocalPlayer and LocalPlayer.Character and LocalPlayer.Character ~= char)
           or isKillerCharacter(LocalPlayer, char) then
            pcall(model.Destroy, model)
            if char.Parent and isKillerCharacter(LocalPlayer, char) then
                cleanupCopiedAvatarFromChar(char)
            end
            return false
        end
        local applied = false
        local okApply = pcall(function()
            applied = applyModelAppearanceToChar(model, char) == true
        end)
        pcall(model.Destroy, model)
        if isKillerCharacter(LocalPlayer, char) then
            cleanupCopiedAvatarFromChar(char)
            return false
        end
        return okApply and applied
    end

    mgr.CopyByName = function(nameOrId)
        local trimmed = trimName(nameOrId)
        if trimmed == "" or trimmed == "None" then return false end
        applyToken = applyToken + 1
        local myToken = applyToken
        task.spawn(function()
            local uid = mgr.ResolveUserId(trimmed)
            if myToken ~= applyToken or not uid then return end
            if Config then
                Config.AvatarCopy_Enabled = true
                Config.AvatarCopy_Username = trimmed
            end
            mgr.ActiveUserId = uid
            mgr.ActiveUsername = trimmed
            if _G.Nexara_RefreshPlayerList then pcall(_G.Nexara_RefreshPlayerList) end
            local char = LocalPlayer.Character
            if char and char.Parent then
                watchCharForKiller(char)
                if isKillerCharacter(LocalPlayer, char) then
                    cleanupCopiedAvatarFromChar(char)
                else
                    mgr.ApplyUserIdToCharacter(uid, char, myToken)
                end
            end
        end)
        return true
    end

    mgr.Reset = function()
        applyToken = applyToken + 1
        mgr.ActiveUserId = nil
        mgr.ActiveUsername = nil
        local char = LocalPlayer.Character
        if char and char.Parent then
            if isKillerCharacter(LocalPlayer, char) then
                cleanupCopiedAvatarFromChar(char)
            elseif origSnapshot and lastSnapshotChar == char then
                pcall(applySnapshotToChar, origSnapshot, char)
            end
        end
        if _G.Nexara_RefreshPlayerList then pcall(_G.Nexara_RefreshPlayerList) end
        return true
    end

    mgr.Cleanup = function()
        applyToken = applyToken + 1
        disconnectCharWatch()
        clearOrigSnapshot()
    end

    local charConn = LocalPlayer.CharacterAdded:Connect(function(newChar)
        clearOrigSnapshot()
        disconnectCharWatch()
        if not ScriptRunning then return end
        local uid = mgr.ActiveUserId
        local uname = trimName(mgr.ActiveUsername or (Config and Config.AvatarCopy_Username) or "")
        if not (Config and Config.AvatarCopy_Enabled) then return end
        if not uid and uname == "" then return end
        watchCharForKiller(newChar)
        applyToken = applyToken + 1
        local myToken = applyToken
        task.spawn(function()
            if not waitForSafeAvatarSpawn(newChar, myToken) then return end
            if myToken ~= applyToken or not ScriptRunning then return end
            if not (Config and Config.AvatarCopy_Enabled) then return end
            if isKillerCharacter(LocalPlayer, newChar) then
                cleanupCopiedAvatarFromChar(newChar)
                return
            end
            local targetUid = uid or mgr.ResolveUserId(uname)
            if myToken ~= applyToken or not targetUid then return end
            mgr.ActiveUserId = targetUid
            if newChar and newChar.Parent and not isKillerCharacter(LocalPlayer, newChar) then
                mgr.ApplyUserIdToCharacter(targetUid, newChar, myToken)
            else
                cleanupCopiedAvatarFromChar(newChar)
            end
        end)
    end)
    table.insert(ScriptConnections, charConn)

    Nexara.AvatarManager = mgr
    _G.Nexara_AvatarManager = mgr

    if Config and Config.AvatarCopy_Enabled then
        local startName = trimName(Config.AvatarCopy_Username)
        if startName ~= "" and startName ~= "None" then
            task.defer(function()
                if Config.AvatarCopy_Enabled then
                    mgr.CopyByName(startName)
                end
            end)
        end
    end
end)()

local StepAutoSkillCheck = nil
local mouseUnlockBound = false
do
    local scState = {
        triggered = false,
        lastGoalRot = nil,
        lastClock = 0,
        appearedAt = nil,
        goalRot = nil,
        mode = nil,
        isNormal = false,
        isInstant = false,
        targetOffset = 108,
        lockedOffset = 108,
    }
    local cachedPcCheck = nil
    local cachedConCheck = nil
    local lastSkillCheckLookupClock = 0
    local boundLineObj = nil
    local boundLineConn = nil
    local isSnappingSkillCheckRot = false

    pcall(function()
        local rsRem = game:GetService("ReplicatedStorage"):FindFirstChild("Remotes")
        local kp = rsRem and rsRem:FindFirstChild("KillerPerks")
        local ks = kp and kp:FindFirstChild("kingscourge")
        local kStart = ks and ks:FindFirstChild("KingScourgeStart")
        if kStart then
            table.insert(ScriptConnections, kStart.OnClientEvent:Connect(function()
                scState.triggered = false
                scState.lastGoalRot = nil
                scState.goalRot = nil
                scState.appearedAt = nil
                scState.isInstant = false
                if IS_SAFE_EXEC_MODE then return end
                pcall(function()
                    local getcon = getconnections or get_signal_cons
                    local getupv = debug and (debug.getupvalues or getupvalues) or getupvalues
                    if getcon and getupv then
                        for _, c in ipairs(getcon(kStart.OnClientEvent)) do
                            if c.Function then
                                local upvs = getupv(c.Function)
                                if type(upvs) == "table" then
                                    for _, v in pairs(upvs) do
                                        if typeof(v) == "Instance" and v:IsA("Tween") then
                                            pcall(v.Cancel, v)
                                        end
                                    end
                                end
                            end
                        end
                    end
                end)
            end))
        end
    end)

    local function getSkillCheckRaw()
        local raw = LocalPlayer and (LocalPlayer:GetAttribute("kb_skillcheck") or LocalPlayer:GetAttribute("keybind_skillcheck"))
        if type(raw) == "string" and raw ~= "" then
            return raw
        end
        return "Space"
    end

    local function getSkillCheckKeyCode()
        local raw = getSkillCheckRaw()
        if Enum.KeyCode[raw] then
            return Enum.KeyCode[raw]
        end
        return Enum.KeyCode.Space
    end

    local function getPadSkillCheckKeyCode()
        local raw = LocalPlayer and LocalPlayer:GetAttribute("pad_skillcheck")
        if type(raw) == "string" and raw ~= "" and Enum.KeyCode[raw] then
            return Enum.KeyCode[raw]
        end
        return Enum.KeyCode.ButtonL1
    end

    local function sendKbOrMouseSkillCheck()
        local raw = getSkillCheckRaw()
        local mouseBtn = (raw == "MouseButton1" and 0) or (raw == "MouseButton2" and 1) or (raw == "MouseButton3" and 2) or nil
        if mouseBtn ~= nil and VirtualInputManager and VirtualInputManager.SendMouseButtonEvent then
            local cam = Workspace.CurrentCamera
            local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
            local mx, my = vp.X * 0.5, vp.Y * 0.5
            pcall(function()
                VirtualInputManager:SendMouseButtonEvent(mx, my, mouseBtn, true, game, 1)
                task.delay(0.02, function()
                    pcall(function()
                        VirtualInputManager:SendMouseButtonEvent(mx, my, mouseBtn, false, game, 1)
                    end)
                end)
            end)
            return true
        end
        local kc = getSkillCheckKeyCode()
        if VirtualInputManager and VirtualInputManager.SendKeyEvent then
            local okK = pcall(function()
                VirtualInputManager:SendKeyEvent(true, kc, false, game)
                task.delay(0.02, function()
                    pcall(function()
                        VirtualInputManager:SendKeyEvent(false, kc, false, game)
                    end)
                end)
            end)
            return okK
        end
        return false
    end

    local skillCheckTouchId = 90
    local function fireSkillCheckInputNow(isTrapCheck, isConsoleCheck, activeCheck)
        local _fired = false

        local pg = LocalPlayer and LocalPlayer:FindFirstChild("PlayerGui")
        local survMob = pg and pg:FindFirstChild("Survivor-mob")
        local mobControls = survMob and survMob:FindFirstChild("Controls")
        local mobActionBtn = mobControls and mobControls:FindFirstChild("action")
        local targetTag = isTrapCheck and "trapclient" or "skillcheck"
        local hasTargetedConn = false
        local sawNamedConns = false
        if mobActionBtn and survMob.Enabled ~= false and mobActionBtn:IsA("GuiObject") then
            local getConns = (typeof(getconnections) == "function" and getconnections) or (typeof(get_signal_cons) == "function" and get_signal_cons)
            if getConns then
                for _, sig in ipairs({ mobActionBtn.MouseButton1Down, mobActionBtn.Activated, mobActionBtn.MouseButton1Click }) do
                    local okList, list = pcall(getConns, sig)
                    if okList and type(list) == "table" and #list > 0 then
                        local scConns = {}
                        for _, c in ipairs(list) do
                            if c and (c.Enabled == nil or c.Enabled) and type(c.Function) == "function" and debug and debug.info then
                                local okSrc, src = pcall(function() return debug.info(c.Function, "s") end)
                                if okSrc and type(src) == "string" and src ~= "" and src ~= "[C]" then
                                    sawNamedConns = true

                                    if src:lower():find(targetTag, 1, true) then
                                        hasTargetedConn = true
                                        table.insert(scConns, c)
                                    end
                                end
                            end
                        end
                        for _, c in ipairs(scConns) do
                            if pcall(c.Function) then
                                _fired = true
                            end
                        end
                        if _fired then break end
                    end
                end
            end

            if not _fired and (not isTrapCheck or hasTargetedConn or not sawNamedConns) and VirtualInputManager and mobActionBtn.Visible then
                local absPos = mobActionBtn.AbsolutePosition
                local absSize = mobActionBtn.AbsoluteSize
                if absSize.X > 0 and absSize.Y > 0 then
                    local cx = absPos.X + absSize.X * 0.5
                    local cy = absPos.Y + absSize.Y * 0.5
                    local okInset, guiInset = pcall(function() return game:GetService("GuiService"):GetGuiInset() end)
                    if okInset and typeof(guiInset) == "Vector2" then
                        cx = cx + guiInset.X
                        cy = cy + guiInset.Y
                    end
                    if UserInputService and UserInputService.TouchEnabled and VirtualInputManager.SendTouchEvent then
                        skillCheckTouchId = (skillCheckTouchId >= 99) and 90 or (skillCheckTouchId + 1)
                        local tid = skillCheckTouchId
                        local okT = pcall(function()
                            VirtualInputManager:SendTouchEvent(tid, 0, cx, cy)
                        end)
                        if okT then
                            _fired = true
                            task.delay(0.02, function()
                                pcall(function()
                                    VirtualInputManager:SendTouchEvent(tid, 2, cx, cy)
                                end)
                            end)
                        end
                    end
                    if not _fired and VirtualInputManager.SendMouseButtonEvent then
                        local okM = pcall(function()
                            VirtualInputManager:SendMouseButtonEvent(cx, cy, 0, true, game, 1)
                        end)
                        if okM then
                            _fired = true
                            task.delay(0.02, function()
                                pcall(function()
                                    VirtualInputManager:SendMouseButtonEvent(cx, cy, 0, false, game, 1)
                                end)
                            end)
                        end
                    end
                end
            end
        end

        if not _fired and (isConsoleCheck or (LocalPlayer and LocalPlayer:GetAttribute("platform") == "Console")) then
            local padKc = getPadSkillCheckKeyCode()
            local getConns = (typeof(getconnections) == "function" and getconnections) or (typeof(get_signal_cons) == "function" and get_signal_cons)
            if getConns and UserInputService then
                local fakePadInput = {
                    UserInputType = Enum.UserInputType.Gamepad1,
                    KeyCode = padKc,
                    UserInputState = Enum.UserInputState.Begin,
                    Position = Vector3.zero,
                    Delta = Vector3.zero,
                }
                local okList, list = pcall(getConns, UserInputService.InputBegan)
                if okList and type(list) == "table" then
                    for _, c in ipairs(list) do
                        if c and (c.Enabled == nil or c.Enabled) and type(c.Function) == "function" and debug and debug.info then
                            local okSrc, src = pcall(function() return debug.info(c.Function, "s") end)
                            if okSrc and type(src) == "string" and src ~= "" and src ~= "[C]" then
                                local low = src:lower()
                                if low:find(targetTag, 1, true) then
                                    if pcall(c.Function, fakePadInput, false) then
                                        _fired = true
                                    end
                                end
                            end
                        end
                    end
                end
            end

            if not _fired or (activeCheck and activeCheck.Visible) then
                pcall(function()
                    if VirtualInputManager and VirtualInputManager.SendKeyEvent then
                        VirtualInputManager:SendKeyEvent(true, padKc, false, game)
                        _fired = true
                        task.delay(0.02, function()
                            pcall(function()
                                VirtualInputManager:SendKeyEvent(false, padKc, false, game)
                            end)
                        end)
                    end
                end)
                task.delay(0.016, function()
                    if activeCheck and activeCheck.Parent and activeCheck.Visible then
                        sendKbOrMouseSkillCheck()
                    end
                end)
            end
        end

        if not _fired then
            sendKbOrMouseSkillCheck()
        end
    end

    StepAutoSkillCheck = LPH_NO_VIRTUALIZE(function()
        if isSnappingSkillCheckRot then return end
        if not Config.AutoSkillCheck and not Config.AutoSkillCheck_Trap then return end
        local now = os.clock()
        if ((not cachedPcCheck or not cachedPcCheck.Parent) or (not cachedConCheck or not cachedConCheck.Parent)) and (now - lastSkillCheckLookupClock > 0.25) then
            lastSkillCheckLookupClock = now
            local pg = LocalPlayer:FindFirstChild("PlayerGui")
            if pg then
                local pcGui = pg:FindFirstChild("SkillCheckPromptGui")
                local conGui = pg:FindFirstChild("SkillCheckPromptGui-con")
                cachedPcCheck = pcGui and pcGui:FindFirstChild("Check") or nil
                cachedConCheck = conGui and conGui:FindFirstChild("Check") or nil
            end
        end
        local check = nil
        local isConsoleCheck = false
        if cachedConCheck and cachedConCheck.Parent and cachedConCheck.Visible then
            local pGui = cachedConCheck.Parent
            if not pGui:IsA("ScreenGui") or pGui.Enabled ~= false then
                check = cachedConCheck
                isConsoleCheck = true
            end
        end
        if not check and cachedPcCheck and cachedPcCheck.Parent and cachedPcCheck.Visible then
            local pGui = cachedPcCheck.Parent
            if not pGui:IsA("ScreenGui") or pGui.Enabled ~= false then
                check = cachedPcCheck
            end
        end
        if check and check.Visible then
            local line = check:FindFirstChild("Line")
            if not line then return end

            if boundLineObj ~= line then
                boundLineObj = line
                if boundLineConn then
                    pcall(function() boundLineConn:Disconnect() end)
                    boundLineConn = nil
                end
                pcall(function()
                    boundLineConn = line:GetPropertyChangedSignal("Rotation"):Connect(function()
                        if ScriptRunning and (Config.AutoSkillCheck or Config.AutoSkillCheck_Trap) and not isSnappingSkillCheckRot then
                            pcall(StepAutoSkillCheck)
                        end
                    end)
                end)
            end

            local trapPerf = check:FindFirstChild("TrapPerfect")
            local trapGoal = check:FindFirstChild("TrapGoal")
            local stdGoal = check:FindFirstChild("Goal")

            local isTrapCheck = (trapPerf and trapPerf.Visible) or (trapGoal and trapGoal.Visible)
            if isTrapCheck then
                if not Config.AutoSkillCheck_Trap then return end
            else
                if not Config.AutoSkillCheck then return end
            end

            local activeGoal = (trapPerf and trapPerf.Visible and trapPerf)
                or (trapGoal and trapGoal.Visible and trapGoal)
                or (stdGoal and stdGoal.Visible and stdGoal)
                or stdGoal
            if not activeGoal then return end

            local gRot = activeGoal.Rotation
            local lRot = line.Rotation

            if scState.lastGoalRot ~= nil and math.abs(gRot - scState.lastGoalRot) > 0.5 then
                scState.triggered = false
                scState.lastGoalRot = nil
                scState.goalRot = nil
                scState.appearedAt = nil
                scState.isInstant = false
            end

            if scState.appearedAt == nil or (scState.goalRot ~= nil and math.abs(gRot - scState.goalRot) > 0.5) then
                scState.appearedAt = now
            end

            local diff = lRot - gRot
            if diff < -180 and lRot < 60 and gRot > 180 then
                diff = diff + 360
            end

            if scState.triggered and not scState.isInstant and (diff < 50.0 or diff > 175.0) and (now - scState.lastClock > 0.06) then
                scState.triggered = false
                scState.lastGoalRot = nil
                scState.goalRot = nil
            end

            if scState.triggered and (now - scState.lastClock > 1.2) then
                scState.triggered = false
                scState.lastGoalRot = nil
                scState.goalRot = nil
                scState.appearedAt = nil
                scState.isInstant = false
            end

            local targetIsNormal = false
            local targetIsInstant = false
            local targetOffset = 108
            if not isTrapCheck then
                local scMode = Config.AutoSkillCheckMode
                if scMode ~= "Random" and scMode ~= "Perfect" and scMode ~= "Normal" and scMode ~= "Instant" then
                    scMode = "Perfect"
                end
                if scState.goalRot == nil or math.abs(gRot - scState.goalRot) > 0.5 or (not scState.triggered and scState.mode ~= scMode) then
                    scState.goalRot = gRot
                    scState.mode = scMode
                    scState.isInstant = (scMode == "Instant")
                    if scMode == "Normal" then
                        scState.isNormal = true
                        scState.targetOffset = math.random(124, 140)
                    elseif scMode == "Random" then
                        if math.random(1, 2) == 1 then
                            scState.isNormal = false
                            scState.targetOffset = math.random(107, 109)
                        else
                            scState.isNormal = true
                            scState.targetOffset = math.random(124, 140)
                        end
                    else
                        scState.isNormal = false
                        scState.targetOffset = 108
                    end
                end
                targetIsNormal = scState.isNormal
                targetIsInstant = scState.isInstant
                targetOffset = scState.targetOffset
            else
                scState.isInstant = false
            end

            local minTrig = targetIsNormal and targetOffset or 102.0
            local maxTrig = isTrapCheck and 165.0 or 155.0

            local instantDelay = 0.312
            if targetIsInstant then
                local chSc = LocalPlayer and LocalPlayer.Character
                local scSpd = tonumber(chSc and chSc:GetAttribute("skillcheckspeed")) or 1
                instantDelay = math.max(0.312, math.max(1.3 * scSpd, 0.4) * 0.24)
            end
            local shouldTrigger = targetIsInstant
                and ((scState.appearedAt ~= nil and (now - scState.appearedAt) >= instantDelay) or (diff >= minTrig and diff <= maxTrig))
                or (not targetIsInstant and diff >= minTrig and diff <= maxTrig)
            if shouldTrigger and not scState.triggered and (now - scState.lastClock >= 0.075) then
                scState.triggered = true
                scState.lastGoalRot = gRot
                scState.lastClock = now
                local snapOffset = targetIsNormal and math.clamp(diff, targetOffset, 148) or targetOffset
                scState.lockedOffset = snapOffset
                isSnappingSkillCheckRot = true
                pcall(function() line.Rotation = gRot + snapOffset end)
                isSnappingSkillCheckRot = false
                fireSkillCheckInputNow(isTrapCheck, isConsoleCheck, check)
            elseif scState.triggered and scState.lastGoalRot ~= nil and math.abs(gRot - scState.lastGoalRot) <= 0.5 and (now - scState.lastClock <= 0.12) and (scState.isInstant or (diff >= 95.0 and diff <= 210.0)) then
                if math.abs(lRot - (gRot + scState.lockedOffset)) > 0.5 then
                    isSnappingSkillCheckRot = true
                    pcall(function() line.Rotation = gRot + scState.lockedOffset end)
                    isSnappingSkillCheckRot = false
                end
            end
        else
            scState.triggered = false
            scState.lastGoalRot = nil
            scState.goalRot = nil
            scState.appearedAt = nil
            scState.isInstant = false
        end
    end)

pcall(RunService.UnbindFromRenderStep, RunService, "Nexara_AutoSkillCheck")
    Nexara._stepAutoSkillCheck = LPH_NO_VIRTUALIZE(function()
        if (Config.AutoSkillCheck or Config.AutoSkillCheck_Trap) and not IsInLobby() and not IsCutsceneActive() then
            pcall(StepAutoSkillCheck)
        end
    end)
end
do
    local TeleportService = game:GetService("TeleportService")
    local HttpService = game:GetService("HttpService")
    local hopStatusText = "Server: Ready"
    local visitedHopIds = {}
    local isHopping = false
    local lastHopAttemptClock = 0

        local function scoreServer(s, sameRegPref, myRegGroup)
            if type(s) ~= "table" or type(s.jobId) ~= "string" or s.jobId == "" then return -math.huge end
            if s.isCurrent == true or s.jobId == game.JobId or visitedHopIds[s.jobId] then return -math.huge end
            local pCount = tonumber(s.playerCount) or 0
            local maxP = tonumber(s.maxPlayers) or 6
            if pCount <= 0 or pCount >= maxP then return -math.huge end

            local st = tostring(s.matchState or ""):lower()
            local genDone = tonumber(s.generatorsCompleted) or 0
            local regMatch = myRegGroup and (tostring(s.region or ""):lower() == myRegGroup or tostring(s.regionGroup or ""):lower() == myRegGroup)
            local regBonus = (sameRegPref and regMatch) and 500 or 0

            if st == "intermission" and pCount >= 2 then

                return 10000 + regBonus + pCount * 50
            elseif st == "intermission" then
                return 5000 + regBonus + pCount * 20
            elseif st == "in round" and genDone == 0 and pCount >= 2 then
                return 2000 + regBonus + (maxP - pCount) * 10
            end
            return 100 + regBonus + (maxP - pCount) * 5
        end

        Nexara.TriggerServerHop = function()
            local now = os.clock()
            if isHopping or (now - lastHopAttemptClock < 2.5) then
                return false, hopStatusText
            end
            isHopping = true
            lastHopAttemptClock = now
            hopStatusText = "Server: Scanning Intermission lobbies..."

            local sameRegPref = (Config.ServerHop_SameRegion ~= false)
            local rem = ReplicatedStorage:FindFirstChild("Remotes")
            local sb = rem and rem:FindFirstChild("ServerBrowser")
            local getServers = sb and sb:FindFirstChild("GetServers")
            local joinServer = sb and sb:FindFirstChild("JoinServer")
            local curReg = sb and (sb:GetAttribute("CurrentServerRegion") or sb:GetAttribute("CurrentServerLocation"))
            local myRegGroup = (type(curReg) == "string" and curReg ~= "") and curReg:lower() or nil

            local candidates = {}
            if getServers and getServers:IsA("RemoteFunction") then
                local cursor = nil
                for page = 1, 4 do
                    local ok, res = pcall(function()
                        return getServers:InvokeServer({
                            pageSize = 40,
                            openOnly = true,
                            sortColumn = "players",
                            sortDirection = "desc",
                            cursor = cursor,
                        })
                    end)
                    if not ok or type(res) ~= "table" or res.success ~= true or type(res.servers) ~= "table" then
                        break
                    end
                    local foundTier1InRegion = false
                    for _, s in ipairs(res.servers) do
                        local sc = scoreServer(s, sameRegPref, myRegGroup)
                        if sc > -1e9 then
                            table.insert(candidates, { server = s, score = sc })
                            if sc >= 10500 then foundTier1InRegion = true end
                        end
                    end
                    if foundTier1InRegion or not res.hasMore or not res.nextCursor then
                        break
                    end
                    cursor = res.nextCursor
                end
            end

            table.sort(candidates, function(a, b) return a.score > b.score end)

            if #candidates > 0 and joinServer and joinServer:IsA("RemoteFunction") then
                for i = 1, math.min(3, #candidates) do
                    local srv = candidates[i].server
                    visitedHopIds[srv.jobId] = os.clock()
                    hopStatusText = string.format("Joining: %s (%s %d/%d)", tostring(srv.name or "Server"), tostring(srv.matchState or "?"), tonumber(srv.playerCount) or 0, tonumber(srv.maxPlayers) or 6)
                    local okInvoke, joined, msg = pcall(function()
                        return joinServer:InvokeServer(srv.jobId)
                    end)
                    if okInvoke and joined then
                        isHopping = false
                        return true, hopStatusText
                    end
                    hopStatusText = "Retrying next: " .. tostring(msg or "Server full")
                end

                local topSrv = candidates[1].server
                local okTp, errTp = pcall(function()
                    TeleportService:TeleportToPlaceInstance(game.PlaceId, topSrv.jobId, LocalPlayer)
                end)
                isHopping = false
                if not okTp then
                    hopStatusText = "Hop failed: " .. tostring(errTp)
                    return false, hopStatusText
                end
                return true, hopStatusText
            end

            local okHttp, raw = pcall(function()
                local url = "https://games.roblox.com/v1/games/" .. tostring(game.PlaceId) .. "/servers/Public?sortOrder=Asc&limit=100"
                local ok1, r1 = pcall(game.HttpGet, game, url)
                if ok1 and type(r1) == "string" and #r1 > 20 then return r1 end
                local req = (type(request) == "function" and request) or (type(http_request) == "function" and http_request)
                if req then
                    local ok2, resp = pcall(req, { Url = url, Method = "GET" })
                    return ok2 and resp and (resp.Body or resp.body) or nil
                end
                return nil
            end)
            if okHttp and type(raw) == "string" then
                local okJ, dec = pcall(HttpService.JSONDecode, HttpService, raw)
                if okJ and type(dec) == "table" and type(dec.data) == "table" then
                    for _, s in ipairs(dec.data) do
                        local pl = tonumber(s.playing) or 0
                        local mp = tonumber(s.maxPlayers) or 6
                        if type(s.id) == "string" and s.id ~= game.JobId and not visitedHopIds[s.id] and pl >= 1 and pl < mp then
                            visitedHopIds[s.id] = os.clock()
                            hopStatusText = string.format("Teleporting (%d/%d)...", pl, mp)
                            local okTp, errTp = pcall(function()
                                TeleportService:TeleportToPlaceInstance(game.PlaceId, s.id, LocalPlayer)
                            end)
                            isHopping = false
                            if okTp then return true, hopStatusText end
                            hopStatusText = "Teleport failed: " .. tostring(errTp)
                            return false, hopStatusText
                        end
                    end
                end
            end

            hopStatusText = "Server: No open server found"
            isHopping = false
            return false, hopStatusText
        end

        Nexara.GetServerHopStatus = function()
            if isHopping or hopStatusText:find("Joining:", 1, true) or hopStatusText:find("failed", 1, true) or hopStatusText:find("No open", 1, true) then
                return hopStatusText
            end
            local plCount = #Players:GetPlayers()
            local maxP = Players.MaxPlayers or 6
            if IsInLobby() then
                return string.format("Lobby (%d/%d players)", plCount, maxP)
            end
            return string.format("In Match (%d/%d players)", plCount, maxP)
        end
end
;(function()

    local VD_GROUP_ID = (game.CreatorType == Enum.CreatorType.Group and game.CreatorId and game.CreatorId > 0) and game.CreatorId or 8818124
    local DANGER_CHAT_TAGS = {
        Developer = "Developer",
        Moderator = "Moderator",
        ContentCreator = "Content Creator",
        Tester = "Tester",
    }
    local detectedStaff = {}
    local alertedStaffIds = {}
    local checkedGroupIds = {}
    local staffWarnGui = nil
    local staffWarnAnimConn = nil
    local staffWarnClosing = false
    local autoHopBusy = false

    local function destroyStaffWarnGui(instant)
        if staffWarnAnimConn then
            pcall(_P.X, staffWarnAnimConn)
            staffWarnAnimConn = nil
        end
        local sg = staffWarnGui
        if not sg then return end
        if instant or staffWarnClosing then
            staffWarnGui = nil
            staffWarnClosing = false
            pcall(_P.D, sg)
            return
        end
        staffWarnClosing = true
        local ts = game:GetService("TweenService")
        local bd = sg:FindFirstChild("Backdrop")
        local cd = sg:FindFirstChild("Card")
        local sc = cd and cd:FindFirstChildOfClass("UIScale")
        if bd then
            pcall(function() ts:Create(bd, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { BackgroundTransparency = 1 }):Play() end)
        end
        if cd then
            pcall(function() ts:Create(cd, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = UDim2.new(0.5, 0, 0.5, 16) }):Play() end)
        end
        if sc then
            pcall(function() ts:Create(sc, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0.88 }):Play() end)
        end
        task.delay(0.19, function()
            if staffWarnGui == sg then
                staffWarnGui = nil
            end
            staffWarnClosing = false
            pcall(_P.D, sg)
        end)
    end
    _G.Nexara_DestroyStaffWarn = function() destroyStaffWarnGui(true) end

    local function getStaffWarnTexts()
        local lang = (Config and Config.UI_Language) or "EN"
        if lang == "TH" then
            return 'ตรวจพบ <font color="#B8A4FF">Staff / Creator</font>', "มีผู้ดูแลเกมหรือครีเอเตอร์อยู่ในห้องนี้ แนะนำให้ระวังหรือย้ายเซิร์ฟ", "Auto-Hop: Settings > Menu", "ตกลง", "ย้ายเซิร์ฟ"
        elseif lang == "RU" then
            return 'Обнаружен <font color="#B8A4FF">Staff / Креатор</font>', "В этом сервере находится персонал игры или контент-мейкер.", "Авто-смена: Settings > Menu", "Ок", "Сменить сервер"
        elseif lang == "PT" then
            return 'Staff / <font color="#B8A4FF">Criador na sala</font>', "Um membro da equipe ou criador de conteúdo está neste servidor.", "Auto-Hop: Settings > Menu", "OK", "Trocar servidor"
        elseif lang == "ES" then
            return 'Staff / <font color="#B8A4FF">Creador en sala</font>', "Un miembro del staff o creador de contenido está en este servidor.", "Auto-Hop: Settings > Menu", "OK", "Cambiar servidor"
        end
        return 'Staff / <font color="#B8A4FF">Creator in Server</font>', "A game staff member, tester, or content creator is in this lobby.", "Auto-Hop: Settings > Menu", "OK", "Hop Server"
    end

    local function showStaffWarningModal(entries)
        if not ScriptRunning or not entries or #entries == 0 then return end
        destroyStaffWarnGui(true)
        local parentGui = (type(safeGetHui) == "function" and safeGetHui()) or (LocalPlayer and LocalPlayer:FindFirstChildOfClass("PlayerGui"))
        if not parentGui then return end
        local sg = Instance.new("ScreenGui")
        sg.Name = "Nexara_StaffWarnGui"
        sg.ResetOnSpawn = false
        sg.IgnoreGuiInset = true
        sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
        sg.DisplayOrder = 999
        sg.Parent = parentGui
        staffWarnGui = sg

        local backdrop = Instance.new("Frame", sg)
        backdrop.Name = "Backdrop"
        backdrop.Size = UDim2.fromScale(1, 1)
        backdrop.BackgroundColor3 = Color3.fromRGB(5, 4, 10)
        backdrop.BackgroundTransparency = 1
        backdrop.BorderSizePixel = 0
        backdrop.ZIndex = 1

        local card = Instance.new("Frame", sg)
        card.Name = "Card"
        card.AnchorPoint = Vector2.new(0.5, 0.5)
        card.Position = UDim2.new(0.5, 0, 0.5, 24)
        card.Size = UDim2.new(0.92, 0, 0, 0)
        card.AutomaticSize = Enum.AutomaticSize.Y
        card.BackgroundColor3 = Color3.fromRGB(14, 12, 23)
        card.BackgroundTransparency = 0.02
        card.BorderSizePixel = 0
        card.ClipsDescendants = true
        card.ZIndex = 2
        local maxSz = Instance.new("UISizeConstraint", card)
        maxSz.MaxSize = Vector2.new(470, 560)
        maxSz.MinSize = Vector2.new(280, 160)
        Instance.new("UICorner", card).CornerRadius = UDim.new(0, 14)

        local cardScale = Instance.new("UIScale", card)
        cardScale.Scale = 0.84

        local cardGrad = Instance.new("UIGradient", card)
        cardGrad.Rotation = 125
        cardGrad.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(24, 20, 40)),
            ColorSequenceKeypoint.new(0.45, Color3.fromRGB(15, 13, 24)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(12, 11, 20)),
        })

        local cardStroke = Instance.new("UIStroke", card)
        cardStroke.Color = Color3.fromRGB(255, 255, 255)
        cardStroke.Transparency = 0.42
        cardStroke.Thickness = 1.2
        local strokeGrad = Instance.new("UIGradient", cardStroke)
        strokeGrad.Rotation = 35
        strokeGrad.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(190, 174, 255)),
            ColorSequenceKeypoint.new(0.45, Color3.fromRGB(68, 58, 108)),
            ColorSequenceKeypoint.new(0.82, Color3.fromRGB(132, 110, 242)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(204, 190, 255)),
        })

        local body = Instance.new("Frame", card)
        body.Size = UDim2.new(1, 0, 0, 0)
        body.AutomaticSize = Enum.AutomaticSize.Y
        body.BackgroundTransparency = 1
        body.ZIndex = 3
        local pad = Instance.new("UIPadding", body)
        pad.PaddingTop = UDim.new(0, 16)
        pad.PaddingBottom = UDim.new(0, 15)
        pad.PaddingLeft = UDim.new(0, 18)
        pad.PaddingRight = UDim.new(0, 18)
        local layout = Instance.new("UIListLayout", body)
        layout.SortOrder = Enum.SortOrder.LayoutOrder
        layout.Padding = UDim.new(0, 13)

        local titleRich, subStr, hintStr, okStr, hopStr = getStaffWarnTexts()

        local header = Instance.new("Frame", body)
        header.LayoutOrder = 1
        header.Size = UDim2.new(1, 0, 0, 48)
        header.BackgroundTransparency = 1
        header.ZIndex = 4

        local iconBox = Instance.new("Frame", header)
        iconBox.Size = UDim2.fromOffset(42, 42)
        iconBox.Position = UDim2.fromOffset(0, 3)
        iconBox.BackgroundColor3 = Color3.fromRGB(26, 22, 44)
        iconBox.BorderSizePixel = 0
        iconBox.ZIndex = 5
        Instance.new("UICorner", iconBox).CornerRadius = UDim.new(0, 11)
        local ibGrad = Instance.new("UIGradient", iconBox)
        ibGrad.Rotation = 135
        ibGrad.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(48, 40, 82)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(20, 17, 34)),
        })
        local ibStroke = Instance.new("UIStroke", iconBox)
        ibStroke.Color = Color3.fromRGB(162, 144, 245)
        ibStroke.Transparency = 0.45
        ibStroke.Thickness = 1

        local iconImg = Instance.new("ImageLabel", iconBox)
        iconImg.AnchorPoint = Vector2.new(0.5, 0.5)
        iconImg.Position = UDim2.fromScale(0.5, 0.5)
        iconImg.Size = UDim2.fromOffset(22, 22)
        iconImg.BackgroundTransparency = 1
        iconImg.Image = "rbxassetid://10734951847"
        iconImg.ImageColor3 = Color3.fromRGB(242, 238, 255)
        iconImg.ZIndex = 6

        local closeBtn = Instance.new("TextButton", header)
        closeBtn.AnchorPoint = Vector2.new(1, 0)
        closeBtn.Position = UDim2.new(1, 0, 0, 1)
        closeBtn.Size = UDim2.fromOffset(22, 22)
        closeBtn.BackgroundColor3 = Color3.fromRGB(30, 26, 46)
        closeBtn.BackgroundTransparency = 0.65
        closeBtn.BorderSizePixel = 0
        closeBtn.AutoButtonColor = false
        closeBtn.Text = ""
        closeBtn.Modal = true
        closeBtn.ZIndex = 6
        Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 6)
        local closeImg = Instance.new("ImageLabel", closeBtn)
        closeImg.AnchorPoint = Vector2.new(0.5, 0.5)
        closeImg.Position = UDim2.fromScale(0.5, 0.5)
        closeImg.Size = UDim2.fromOffset(12, 12)
        closeImg.BackgroundTransparency = 1
        closeImg.Image = "rbxassetid://10747384394"
        closeImg.ImageColor3 = Color3.fromRGB(190, 184, 214)
        closeImg.ZIndex = 7

        local guardPill = Instance.new("Frame", header)
        guardPill.AnchorPoint = Vector2.new(1, 0)
        guardPill.Position = UDim2.new(1, -28, 0, 1)
        guardPill.Size = UDim2.fromOffset(0, 22)
        guardPill.AutomaticSize = Enum.AutomaticSize.X
        guardPill.BackgroundColor3 = Color3.fromRGB(24, 21, 38)
        guardPill.BorderSizePixel = 0
        guardPill.ZIndex = 5
        Instance.new("UICorner", guardPill).CornerRadius = UDim.new(1, 0)
        local gpStroke = Instance.new("UIStroke", guardPill)
        gpStroke.Color = Color3.fromRGB(84, 74, 124)
        gpStroke.Transparency = 0.4
        gpStroke.Thickness = 1
        local gpPad = Instance.new("UIPadding", guardPill)
        gpPad.PaddingLeft = UDim.new(0, 8)
        gpPad.PaddingRight = UDim.new(0, 9)
        local gpLay = Instance.new("UIListLayout", guardPill)
        gpLay.FillDirection = Enum.FillDirection.Horizontal
        gpLay.VerticalAlignment = Enum.VerticalAlignment.Center
        gpLay.Padding = UDim.new(0, 5)
        local gpIcon = Instance.new("ImageLabel", guardPill)
        gpIcon.Size = UDim2.fromOffset(11, 11)
        gpIcon.BackgroundTransparency = 1
        gpIcon.Image = "rbxassetid://10734951847"
        gpIcon.ImageColor3 = Color3.fromRGB(196, 184, 255)
        gpIcon.ZIndex = 6
        local gpTxt = Instance.new("TextLabel", guardPill)
        gpTxt.Size = UDim2.fromOffset(0, 22)
        gpTxt.AutomaticSize = Enum.AutomaticSize.X
        gpTxt.BackgroundTransparency = 1
        gpTxt.Font = Enum.Font.GothamBold
        gpTxt.TextSize = 10
        gpTxt.TextColor3 = Color3.fromRGB(224, 220, 242)
        gpTxt.Text = "GUARD"
        gpTxt.ZIndex = 6

        local titleLbl = Instance.new("TextLabel", header)
        titleLbl.Position = UDim2.fromOffset(54, 1)
        titleLbl.Size = UDim2.new(1, -162, 0, 22)
        titleLbl.BackgroundTransparency = 1
        titleLbl.Font = Enum.Font.GothamBold
        titleLbl.TextSize = 16
        titleLbl.TextColor3 = Color3.fromRGB(248, 246, 255)
        titleLbl.TextXAlignment = Enum.TextXAlignment.Left
        titleLbl.TextTruncate = Enum.TextTruncate.AtEnd
        titleLbl.RichText = true
        titleLbl.Text = titleRich
        titleLbl.ZIndex = 5

        local subLbl = Instance.new("TextLabel", header)
        subLbl.Position = UDim2.fromOffset(54, 28)
        subLbl.Size = UDim2.new(1, -54, 0, 18)
        subLbl.BackgroundTransparency = 1
        subLbl.Font = Enum.Font.BuilderSans
        subLbl.TextSize = 13
        subLbl.TextColor3 = Color3.fromRGB(152, 144, 178)
        subLbl.TextXAlignment = Enum.TextXAlignment.Left
        subLbl.TextTruncate = Enum.TextTruncate.AtEnd
        subLbl.Text = subStr
        subLbl.ZIndex = 5

        local listBox = Instance.new("Frame", body)
        listBox.LayoutOrder = 2
        listBox.Size = UDim2.new(1, 0, 0, 0)
        listBox.AutomaticSize = Enum.AutomaticSize.Y
        listBox.BackgroundColor3 = Color3.fromRGB(17, 15, 29)
        listBox.BackgroundTransparency = 0.15
        listBox.BorderSizePixel = 0
        listBox.ZIndex = 4
        Instance.new("UICorner", listBox).CornerRadius = UDim.new(0, 11)
        local lbStroke = Instance.new("UIStroke", listBox)
        lbStroke.Color = Color3.fromRGB(64, 56, 98)
        lbStroke.Transparency = 0.45
        lbStroke.Thickness = 1
        local lbPad = Instance.new("UIPadding", listBox)
        lbPad.PaddingTop = UDim.new(0, 9)
        lbPad.PaddingBottom = UDim.new(0, 9)
        lbPad.PaddingLeft = UDim.new(0, 9)
        lbPad.PaddingRight = UDim.new(0, 9)
        local lbList = Instance.new("UIListLayout", listBox)
        lbList.SortOrder = Enum.SortOrder.LayoutOrder
        lbList.Padding = UDim.new(0, 7)

        local rowScales = {}
        for idx, info in ipairs(entries) do
            local roleStr = tostring(info.role or "Staff")
            local isCC = (roleStr == "Content Creator")
            local isTester = (roleStr == "Tester")
            local isDev = (roleStr == "Developer")
            local rCol = isCC and Color3.fromRGB(255, 190, 76)
                or (isTester and Color3.fromRGB(116, 158, 255)
                or (isDev and Color3.fromRGB(86, 212, 255)
                or Color3.fromRGB(168, 134, 255)))
            local rIcon = isCC and "rbxassetid://10734966248"
                or (isTester and "rbxassetid://10734951847"
                or "rbxassetid://10747373176")

            local row = Instance.new("Frame", listBox)
            row.LayoutOrder = idx
            row.Size = UDim2.new(1, 0, 0, 52)
            row.BackgroundColor3 = Color3.fromRGB(24, 21, 38)
            row.BackgroundTransparency = 0.08
            row.BorderSizePixel = 0
            row.ClipsDescendants = true
            row.ZIndex = 5
            Instance.new("UICorner", row).CornerRadius = UDim.new(0, 9)
            local rScale = Instance.new("UIScale", row)
            rScale.Scale = 0.92
            table.insert(rowScales, rScale)
            local rStroke = Instance.new("UIStroke", row)
            rStroke.Color = Color3.fromRGB(56, 49, 84)
            rStroke.Transparency = 0.48
            rStroke.Thickness = 1

            local bar = Instance.new("Frame", row)
            bar.AnchorPoint = Vector2.new(0, 0.5)
            bar.Position = UDim2.new(0, 0, 0.5, 0)
            bar.Size = UDim2.fromOffset(3.5, 34)
            bar.BackgroundColor3 = rCol
            bar.BorderSizePixel = 0
            bar.ZIndex = 6
            Instance.new("UICorner", bar).CornerRadius = UDim.new(0, 2)

            local avWrap = Instance.new("Frame", row)
            avWrap.AnchorPoint = Vector2.new(0, 0.5)
            avWrap.Position = UDim2.new(0, 14, 0.5, 0)
            avWrap.Size = UDim2.fromOffset(34, 34)
            avWrap.BackgroundColor3 = Color3.fromRGB(36, 32, 54)
            avWrap.BorderSizePixel = 0
            avWrap.ClipsDescendants = true
            avWrap.ZIndex = 6
            Instance.new("UICorner", avWrap).CornerRadius = UDim.new(1, 0)
            local avStroke = Instance.new("UIStroke", avWrap)
            avStroke.Color = rCol
            avStroke.Transparency = 0.55
            avStroke.Thickness = 1.2

            if info.userId and tonumber(info.userId) and tonumber(info.userId) > 0 then
                local avImg = Instance.new("ImageLabel", avWrap)
                avImg.Size = UDim2.fromScale(1, 1)
                avImg.BackgroundTransparency = 1
                avImg.Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(info.userId) .. "&w=60&h=60"
                avImg.ZIndex = 7
            else
                local initLbl = Instance.new("TextLabel", avWrap)
                initLbl.Size = UDim2.fromScale(1, 1)
                initLbl.BackgroundTransparency = 1
                initLbl.Font = Enum.Font.GothamBold
                initLbl.TextSize = 14
                initLbl.TextColor3 = Color3.fromRGB(224, 218, 242)
                initLbl.Text = string.upper(string.sub(tostring(info.display or info.name or "?"), 1, 1))
                initLbl.ZIndex = 7
            end

            local dispStr = (info.display and info.display ~= "") and info.display or tostring(info.name or "Unknown")
            local userStr = "@" .. tostring(info.name or "unknown")

            local nLbl = Instance.new("TextLabel", row)
            nLbl.Position = UDim2.fromOffset(58, 8)
            nLbl.Size = UDim2.new(1, -206, 0, 18)
            nLbl.BackgroundTransparency = 1
            nLbl.Font = Enum.Font.GothamBold
            nLbl.TextSize = 14
            nLbl.TextColor3 = Color3.fromRGB(246, 244, 255)
            nLbl.TextXAlignment = Enum.TextXAlignment.Left
            nLbl.TextTruncate = Enum.TextTruncate.AtEnd
            nLbl.Text = dispStr
            nLbl.ZIndex = 6

            local uLbl = Instance.new("TextLabel", row)
            uLbl.Position = UDim2.fromOffset(58, 27)
            uLbl.Size = UDim2.new(1, -206, 0, 16)
            uLbl.BackgroundTransparency = 1
            uLbl.Font = Enum.Font.BuilderSans
            uLbl.TextSize = 13
            uLbl.TextColor3 = Color3.fromRGB(140, 132, 168)
            uLbl.TextXAlignment = Enum.TextXAlignment.Left
            uLbl.TextTruncate = Enum.TextTruncate.AtEnd
            uLbl.Text = userStr
            uLbl.ZIndex = 6

            local pill = Instance.new("Frame", row)
            pill.AnchorPoint = Vector2.new(1, 0.5)
            pill.Position = UDim2.new(1, -12, 0.5, 0)
            pill.Size = UDim2.fromOffset(0, 26)
            pill.AutomaticSize = Enum.AutomaticSize.X
            pill.BackgroundColor3 = rCol
            pill.BackgroundTransparency = 0.87
            pill.BorderSizePixel = 0
            pill.ZIndex = 6
            Instance.new("UICorner", pill).CornerRadius = UDim.new(1, 0)
            local pStroke = Instance.new("UIStroke", pill)
            pStroke.Color = rCol
            pStroke.Transparency = 0.38
            pStroke.Thickness = 1
            local pPad = Instance.new("UIPadding", pill)
            pPad.PaddingLeft = UDim.new(0, 10)
            pPad.PaddingRight = UDim.new(0, 11)
            local pLay = Instance.new("UIListLayout", pill)
            pLay.FillDirection = Enum.FillDirection.Horizontal
            pLay.VerticalAlignment = Enum.VerticalAlignment.Center
            pLay.Padding = UDim.new(0, 6)

            local pIcon = Instance.new("ImageLabel", pill)
            pIcon.Size = UDim2.fromOffset(12, 12)
            pIcon.BackgroundTransparency = 1
            pIcon.Image = rIcon
            pIcon.ImageColor3 = rCol
            pIcon.ZIndex = 7

            local rLbl = Instance.new("TextLabel", pill)
            rLbl.Size = UDim2.fromOffset(0, 26)
            rLbl.AutomaticSize = Enum.AutomaticSize.X
            rLbl.BackgroundTransparency = 1
            rLbl.Font = Enum.Font.GothamBold
            rLbl.TextSize = 11
            rLbl.TextColor3 = rCol:Lerp(Color3.new(1, 1, 1), 0.35)
            rLbl.Text = roleStr
            rLbl.ZIndex = 7
        end

        local footer = Instance.new("Frame", body)
        footer.LayoutOrder = 3
        footer.Size = UDim2.new(1, 0, 0, 34)
        footer.BackgroundTransparency = 1
        footer.ZIndex = 4

        local infoIcon = Instance.new("ImageLabel", footer)
        infoIcon.AnchorPoint = Vector2.new(0, 0.5)
        infoIcon.Position = UDim2.new(0, 2, 0.5, 0)
        infoIcon.Size = UDim2.fromOffset(15, 15)
        infoIcon.BackgroundTransparency = 1
        infoIcon.Image = "rbxassetid://10723415903"
        infoIcon.ImageColor3 = Color3.fromRGB(130, 122, 160)
        infoIcon.ZIndex = 5

        local hintLbl = Instance.new("TextLabel", footer)
        hintLbl.Position = UDim2.fromOffset(23, 0)
        hintLbl.Size = UDim2.new(1, -224, 1, 0)
        hintLbl.BackgroundTransparency = 1
        hintLbl.Font = Enum.Font.BuilderSans
        hintLbl.TextSize = 12
        hintLbl.TextColor3 = Color3.fromRGB(136, 128, 168)
        hintLbl.TextXAlignment = Enum.TextXAlignment.Left
        hintLbl.TextTruncate = Enum.TextTruncate.AtEnd
        hintLbl.Text = hintStr
        hintLbl.ZIndex = 5

        local okBtn = Instance.new("TextButton", footer)
        okBtn.AnchorPoint = Vector2.new(1, 0.5)
        okBtn.Position = UDim2.new(1, -126, 0.5, 0)
        okBtn.Size = UDim2.fromOffset(64, 32)
        okBtn.BackgroundColor3 = Color3.fromRGB(28, 24, 44)
        okBtn.BorderSizePixel = 0
        okBtn.AutoButtonColor = false
        okBtn.Font = Enum.Font.GothamBold
        okBtn.TextSize = 12
        okBtn.TextColor3 = Color3.fromRGB(218, 212, 238)
        okBtn.Text = okStr
        okBtn.Modal = true
        okBtn.ZIndex = 5
        Instance.new("UICorner", okBtn).CornerRadius = UDim.new(0, 9)
        local okStroke = Instance.new("UIStroke", okBtn)
        okStroke.Color = Color3.fromRGB(68, 60, 102)
        okStroke.Transparency = 0.35
        okStroke.Thickness = 1

        local hopBtn = Instance.new("TextButton", footer)
        hopBtn.AnchorPoint = Vector2.new(1, 0.5)
        hopBtn.Position = UDim2.new(1, 0, 0.5, 0)
        hopBtn.Size = UDim2.fromOffset(118, 32)
        hopBtn.BackgroundColor3 = Color3.fromRGB(178, 160, 255)
        hopBtn.BorderSizePixel = 0
        hopBtn.AutoButtonColor = false
        hopBtn.Font = Enum.Font.GothamBold
        hopBtn.TextSize = 12
        hopBtn.TextColor3 = Color3.fromRGB(18, 14, 34)
        hopBtn.Text = hopStr
        hopBtn.Modal = true
        hopBtn.ZIndex = 5
        Instance.new("UICorner", hopBtn).CornerRadius = UDim.new(0, 9)
        local hopGrad = Instance.new("UIGradient", hopBtn)
        hopGrad.Rotation = 15
        hopGrad.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(224, 214, 255)),
            ColorSequenceKeypoint.new(0.55, Color3.fromRGB(168, 146, 255)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(130, 102, 248)),
        })

        local ts = game:GetService("TweenService")
        closeBtn.MouseEnter:Connect(function()
            ts:Create(closeBtn, TweenInfo.new(0.14), { BackgroundTransparency = 0.2 }):Play()
            closeImg.ImageColor3 = Color3.fromRGB(255, 255, 255)
        end)
        closeBtn.MouseLeave:Connect(function()
            ts:Create(closeBtn, TweenInfo.new(0.14), { BackgroundTransparency = 0.65 }):Play()
            closeImg.ImageColor3 = Color3.fromRGB(190, 184, 214)
        end)
        okBtn.MouseEnter:Connect(function()
            ts:Create(okBtn, TweenInfo.new(0.14), { BackgroundColor3 = Color3.fromRGB(40, 35, 62) }):Play()
        end)
        okBtn.MouseLeave:Connect(function()
            ts:Create(okBtn, TweenInfo.new(0.14), { BackgroundColor3 = Color3.fromRGB(28, 24, 44) }):Play()
        end)
        hopBtn.MouseEnter:Connect(function()
            ts:Create(hopBtn, TweenInfo.new(0.14), { BackgroundColor3 = Color3.fromRGB(210, 198, 255) }):Play()
        end)
        hopBtn.MouseLeave:Connect(function()
            ts:Create(hopBtn, TweenInfo.new(0.14), { BackgroundColor3 = Color3.fromRGB(178, 160, 255) }):Play()
        end)

        closeBtn.MouseButton1Click:Connect(function()
            destroyStaffWarnGui(false)
        end)
        okBtn.MouseButton1Click:Connect(function()
            destroyStaffWarnGui(false)
        end)
        hopBtn.MouseButton1Click:Connect(function()
            destroyStaffWarnGui(false)
            if Nexara.TriggerServerHop then
                task.spawn(Nexara.TriggerServerHop)
            end
        end)

        ts:Create(backdrop, TweenInfo.new(0.24, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 0.56 }):Play()
        ts:Create(card, TweenInfo.new(0.32, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Position = UDim2.fromScale(0.5, 0.5) }):Play()
        ts:Create(cardScale, TweenInfo.new(0.34, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
        for idx, rs in ipairs(rowScales) do
            task.delay(0.06 + (idx - 1) * 0.055, function()
                if rs and rs.Parent then
                    ts:Create(rs, TweenInfo.new(0.26, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
                end
            end)
        end
        local lastRotClk = 0
        staffWarnAnimConn = RunService.RenderStepped:Connect(function()
            if not (sg and sg.Parent and strokeGrad and strokeGrad.Parent) then
                if staffWarnAnimConn then pcall(_P.X, staffWarnAnimConn); staffWarnAnimConn = nil end
                return
            end
            local now = os.clock()
            if (now - lastRotClk) < 0.033 then return end
            lastRotClk = now
            strokeGrad.Rotation = (now * 58) % 360
        end)
    end

    local function collectDetectedList()
        local out = {}
        for _, info in pairs(detectedStaff) do
            table.insert(out, info)
        end
        return out
    end

    local function handleStaffAction(forceCheck)
        if not ScriptRunning then return end
        local list = collectDetectedList()
        if #list == 0 then return end
        if Config.AntiStaff_AutoHop == true then
            destroyStaffWarnGui()
            if not autoHopBusy and Nexara.TriggerServerHop then
                autoHopBusy = true
                local first = list[1]
                warn("[Nexara] Anti-Staff Auto Hop: " .. tostring(first.name) .. " (" .. tostring(first.role) .. ")")
                task.spawn(function()
                    local okHop = pcall(Nexara.TriggerServerHop)
                    task.delay(6.0, function() autoHopBusy = false end)
                    if not okHop then autoHopBusy = false end
                end)
            end
        else
            local hasNew = forceCheck == true
            for uid in pairs(detectedStaff) do
                if not alertedStaffIds[uid] then
                    alertedStaffIds[uid] = true
                    hasNew = true
                end
            end
            if hasNew then
                showStaffWarningModal(list)
            end
        end
    end

    local function recordStaffPlayer(plr, roleLabel)
        if not plr or plr == LocalPlayer or not roleLabel or roleLabel == "" then return end
        local uid = plr.UserId
        local prev = detectedStaff[uid]
        if prev and prev.role == roleLabel then return end
        detectedStaff[uid] = {
            userId = uid,
            name = plr.Name,
            display = plr.DisplayName,
            role = roleLabel,
        }
        handleStaffAction(false)
    end

    local function checkPlayerGroupRole(plr)
        if not ScriptRunning or not plr or plr == LocalPlayer then return end
        local uid = plr.UserId
        if checkedGroupIds[uid] then return end
        checkedGroupIds[uid] = true
        task.spawn(function()
            local okR, rank = pcall(plr.GetRankInGroup, plr, VD_GROUP_ID)
            if not (ScriptRunning and plr.Parent and okR and type(rank) == "number" and rank >= 2) then
                return
            end
            local roleLabel = (rank == 2) and "Content Creator" or ((rank >= 255) and "Owner" or "Staff")
            if rank >= 3 and rank < 255 then
                local okN, rName = pcall(plr.GetRoleInGroup, plr, VD_GROUP_ID)
                if okN and type(rName) == "string" then
                    local trimmed = rName:gsub("^%s+", ""):gsub("%s+$", "")
                    if trimmed ~= "" then
                        roleLabel = "Staff (" .. trimmed .. ")"
                    end
                end
            end
            recordStaffPlayer(plr, roleLabel)
        end)
    end

    local function applyChatTagsMap(tagMap)
        if type(tagMap) ~= "table" then return end
        for k, tag in pairs(tagMap) do
            local label = DANGER_CHAT_TAGS[tostring(tag)]
            if label then
                local uid = tonumber(k)
                if uid then
                    local plr = Players:GetPlayerByUserId(uid)
                    if plr and plr ~= LocalPlayer then
                        recordStaffPlayer(plr, label)
                    end
                end
            end
        end
    end

    task.spawn(function()
        pcall(function()
            local tcs = game:GetService("TextChatService")
            local fn = tcs and tcs.OnIncomingMessage
            local getupv = debug and (debug.getupvalues or getupvalues) or getupvalues
            if type(fn) == "function" and type(getupv) == "function" then
                for _, v in pairs(getupv(fn)) do
                    if type(v) == "table" and not v.VIP and not v.Developer then
                        applyChatTagsMap(v)
                    end
                end
            end
        end)
        pcall(function()
            local rem = ReplicatedStorage:WaitForChild("Remotes", 10)
            local mech = rem and rem:WaitForChild("Mechanics", 10)
            local chat = mech and mech:WaitForChild("Chat", 10)
            local ct = chat and chat:WaitForChild("ChatTags", 10)
            if ScriptRunning and ct and ct:IsA("RemoteEvent") then
                table.insert(ScriptConnections, ct.OnClientEvent:Connect(function(tagMap)
                    if ScriptRunning then applyChatTagsMap(tagMap) end
                end))
            end
        end)

        for _, p in ipairs(Players:GetPlayers()) do
            if not ScriptRunning then break end
            if p ~= LocalPlayer then
                checkPlayerGroupRole(p)
                task.wait(0.08)
            end
        end
    end)

    table.insert(ScriptConnections, Players.PlayerAdded:Connect(function(p)
        if ScriptRunning and p ~= LocalPlayer then
            checkPlayerGroupRole(p)
        end
    end))
    table.insert(ScriptConnections, Players.PlayerRemoving:Connect(function(p)
        if p then
            detectedStaff[p.UserId] = nil
        end
    end))

    Nexara.RecheckStaffInServer = function()
        if Config.AntiStaff_AutoHop == true then
            handleStaffAction(false)
        end
    end
    Nexara._testStaffWarning = function(fakeEntries)
        if fakeEntries then
            showStaffWarningModal(fakeEntries)
        else
            destroyStaffWarnGui()
        end
    end
end)()
do
mouseUnlockBound = false
UpdateMouseUnlockBinding = function()
    if not IS_SAFE_EXEC_MODE then pcall(function() if setthreadidentity then setthreadidentity(8) end end) end
    local isMobilePlat = (Config and Config.PlatformMode == "Mobile") or (_G.Nexara_IsMobileDevice and _G.Nexara_IsMobileDevice() == true)
    if isMobilePlat then
        if mouseUnlockBound then
            mouseUnlockBound = false
            pcall(RunService.UnbindFromRenderStep, RunService, "Nexara_MouseUnlock")
        end
        if CameraHooks and CameraHooks.modalGui then CameraHooks.modalGui.Enabled = false end
        if CameraHooks and CameraHooks.modalBtn then
            CameraHooks.modalBtn.Modal = false
            CameraHooks.modalBtn.Visible = false
            CameraHooks.modalBtn.Active = false
        end
        if modalUnlockBtn and modalUnlockBtn.Parent then
            modalUnlockBtn.Modal = false
            modalUnlockBtn.Visible = false
            modalUnlockBtn.Active = false
        end
        return
    end
    local isOpen = (Window and Window.Visible == true)
    if isOpen then
        if not mouseUnlockBound then
            mouseUnlockBound = true
            pcall(function()
                RunService:BindToRenderStep("Nexara_MouseUnlock", Enum.RenderPriority.Last.Value + 20, LPH_NO_VIRTUALIZE(function()
                    if Window and Window.Visible then
                        CameraHooks.SyncMenuCursorState(true)
                    end
                end))
            end)
        end
        if CameraHooks and CameraHooks.modalGui then CameraHooks.modalGui.Enabled = true end
        if CameraHooks and CameraHooks.modalBtn then
            CameraHooks.modalBtn.Modal = true
            CameraHooks.modalBtn.Visible = true
            CameraHooks.modalBtn.Active = true
        end
        if modalUnlockBtn and modalUnlockBtn.Parent then
            modalUnlockBtn.Modal = true
            modalUnlockBtn.Visible = true
            modalUnlockBtn.Active = true
        end
        CameraHooks.SyncMenuCursorState(true)
    else
        if mouseUnlockBound then
            mouseUnlockBound = false
            pcall(RunService.UnbindFromRenderStep, RunService, "Nexara_MouseUnlock")
        end
        CameraHooks.SyncMenuCursorState(false)
        if CameraHooks and CameraHooks.modalGui then CameraHooks.modalGui.Enabled = false end
        if CameraHooks and CameraHooks.modalBtn then
            CameraHooks.modalBtn.Modal = false
            CameraHooks.modalBtn.Visible = false
            CameraHooks.modalBtn.Active = false
        end
        if modalUnlockBtn and modalUnlockBtn.Parent then
            modalUnlockBtn.Modal = false
            modalUnlockBtn.Visible = false
            modalUnlockBtn.Active = false
        end
        if CameraHooks and type(CameraHooks.origRestoreMouseBehavior) == "function" then
            pcall(CameraHooks.origRestoreMouseBehavior)
            if not IS_SAFE_EXEC_MODE then pcall(function() if setthreadidentity then setthreadidentity(8) end end) end
        end
        local isMobilePlat = (Config.PlatformMode == "Mobile") or (_G.Nexara_IsMobileDevice and _G.Nexara_IsMobileDevice() == true)
        if not IsInLobby() and not isMobilePlat then
            UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
            UserInputService.MouseIconEnabled = false
            if CameraHooks and CameraHooks.origSetMouseBehavior then
                pcall(function() CameraHooks.origSetMouseBehavior(Enum.MouseBehavior.LockCenter) end)
                if not IS_SAFE_EXEC_MODE then pcall(function() if setthreadidentity then setthreadidentity(8) end end) end
            end
        else
            UserInputService.MouseBehavior = Enum.MouseBehavior.Default
            UserInputService.MouseIconEnabled = true
        end
    end
end
_G.Nexara_UpdateMouseUnlock = UpdateMouseUnlockBinding

UpdateMouseUnlockBinding()
task.defer(UpdateMouseUnlockBinding)
table.insert(ScriptConnections, UserInputService.InputBegan:Connect(function(input, gpe)
    local toggleKey = (Window and Window.ToggleKey) or Config.MenuToggleKey or Enum.KeyCode.RightControl
    local isToggleMatch = (typeof(toggleKey) == "EnumItem")
        and ((tostring(toggleKey.EnumType) == "KeyCode" and input.KeyCode.Value == toggleKey.Value)
            or (tostring(toggleKey.EnumType) == "UserInputType" and input.UserInputType.Value == toggleKey.Value))
        or false
    if isToggleMatch or input.KeyCode == Enum.KeyCode.Insert then
        task.defer(UpdateMouseUnlockBinding)
    end
end))
pcall(function()
    if Window and Window.MainFrame then
        table.insert(ScriptConnections, Window.MainFrame:GetPropertyChangedSignal("Visible"):Connect(function()
            UpdateMouseUnlockBinding()
        end))
    end
end)
table.insert(ScriptConnections, LocalPlayer.CharacterAdded:Connect(function()
    task.wait(0.2)
    if SetupPlayerGuiModal then SetupPlayerGuiModal() end
    UpdateMouseUnlockBinding()
    if SanitizeCamera then SanitizeCamera() end
end))
table.insert(ScriptConnections, LocalPlayer:GetPropertyChangedSignal("Team"):Connect(function()
    task.wait(0.2)
    if SanitizeCamera then SanitizeCamera() end
end))
table.insert(ScriptConnections, UserInputService.InputBegan:Connect(function(input, gpe)
    local isMobilePlat = (Config.PlatformMode == "Mobile") or (_G.Nexara_IsMobileDevice and _G.Nexara_IsMobileDevice() == true)
    if not gpe and not isMobilePlat and (not Window or not Window.Visible) and not IsInLobby() then
        local it = input.UserInputType
        local kc = input.KeyCode
        if it == Enum.UserInputType.MouseButton1 or it == Enum.UserInputType.MouseButton2
           or kc == Enum.KeyCode.W or kc == Enum.KeyCode.A or kc == Enum.KeyCode.S or kc == Enum.KeyCode.D
           or kc == Enum.KeyCode.Space or kc == Enum.KeyCode.LeftShift or kc == Enum.KeyCode.RightShift then
            if UserInputService.MouseBehavior ~= Enum.MouseBehavior.LockCenter then
                UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
            end
            if UserInputService.MouseIconEnabled then
                UserInputService.MouseIconEnabled = false
            end
        end
    end
end))
end
local UpdateSkeleton
local GetCharRigCache
;(function()
local m_floor = math.floor
local v2_new = Vector2.new
local v3_new = Vector3.new
local V3_ZERO = Vector3.zero
local DEFAULT_HEAD_SIZE = v3_new(1.2, 1.2, 1.2)
local CharRigCache = setmetatable({}, { __mode = "k" })
local function isValidPart(p, char)
    return p and typeof(p) == "Instance" and p:IsA("BasePart") and p.Parent ~= nil and (char == nil or p:IsDescendantOf(char))
end
local function findBasePart(char, n1, n2, n3, n4, n5, descMap)
    for _, name in ipairs({ n1, n2, n3, n4, n5 }) do
        if name then
            local ch = char:FindFirstChild(name)
            if ch and ch:IsA("BasePart") then return ch end
            if descMap and descMap[name] then return descMap[name] end
        end
    end
    return nil
end
local SKIP_RIG_PARENTS = { Weapon = true, SwingBurst = true, Decor = true, Machete = true, Knide = true }
local function buildRigDescMap(char)
    local map = {}
    for _, d in ipairs(_P.Q(char, "BasePart")) do
        if d:IsA("BasePart") and not map[d.Name] then
            local p = d.Parent
            local skip = false
            while p and p ~= char do
                if p:IsA("Accessory") or p:IsA("Tool") or SKIP_RIG_PARENTS[p.Name] or p.Name:find("Hurtbox", 1, true) then
                    skip = true
                    break
                end
                p = p.Parent
            end
            if not skip then map[d.Name] = d end
        end
    end
    return map
end
local _hasRenderCF = nil
local function getPartCF(p)
    if _hasRenderCF == nil then
        local ok, rcf = pcall(p.GetRenderCFrame, p)
        _hasRenderCF = (ok and typeof(rcf) == "CFrame")
        if _hasRenderCF then return rcf end
        return p.CFrame
    end
    if _hasRenderCF then
        return p:GetRenderCFrame()
    end
    return p.CFrame
end
GetCharRigCache = LPH_NO_VIRTUALIZE(function(char)
    if not char then return nil end
    local now = os.clock()
    local rig = CharRigCache[char]
    local isComplete = rig and rig.Head and rig.LeftArm and rig.RightArm and rig.LeftLeg and rig.RightLeg
        and (not rig.LowerTorso or (rig.LeftLowerArm and rig.RightLowerArm and rig.LeftLowerLeg and rig.RightLowerLeg))
    local ttl = isComplete and 1.0 or 0.15
    if rig and (now - rig.LastRefresh < ttl) and isValidPart(rig.Torso, char)
       and (rig.LowerTorso == nil or isValidPart(rig.LowerTorso, char))
       and (rig.Head == nil or isValidPart(rig.Head, char))
       and (rig.LeftArm == nil or isValidPart(rig.LeftArm, char))
       and (rig.LeftLowerArm == nil or isValidPart(rig.LeftLowerArm, char))
       and (rig.RightArm == nil or isValidPart(rig.RightArm, char))
       and (rig.RightLowerArm == nil or isValidPart(rig.RightLowerArm, char))
       and (rig.LeftLeg == nil or isValidPart(rig.LeftLeg, char))
       and (rig.LeftLowerLeg == nil or isValidPart(rig.LeftLowerLeg, char))
       and (rig.RightLeg == nil or isValidPart(rig.RightLeg, char))
       and (rig.RightLowerLeg == nil or isValidPart(rig.RightLowerLeg, char)) then
        return rig
    end
    local hrp = findBasePart(char, "HumanoidRootPart")
    local torso = findBasePart(char, "Torso", "UpperTorso", "HumanoidRootPart") or hrp
    local lArm = findBasePart(char, "Left Arm", "LeftArm", "leftarm", "LeftUpperArm")
    local rArm = findBasePart(char, "Right Arm", "RightArm", "rightarm", "RightUpperArm")
    local lLeg = findBasePart(char, "Left Leg", "LeftLeg", "leftleg", "LeftUpperLeg")
    local rLeg = findBasePart(char, "Right Leg", "RightLeg", "rightleg", "RightUpperLeg")
    local descMap = nil

    if not torso or not lArm or not rArm or not lLeg or not rLeg then
        descMap = buildRigDescMap(char)
        hrp = hrp or findBasePart(char, "HumanoidRootPart", nil, nil, nil, nil, descMap)
        torso = torso or findBasePart(char, "Torso", "UpperTorso", "HumanoidRootPart", nil, nil, descMap) or hrp
        lArm = lArm or findBasePart(char, "Left Arm", "LeftArm", "leftarm", "LeftUpperArm", nil, descMap)
        rArm = rArm or findBasePart(char, "Right Arm", "RightArm", "rightarm", "RightUpperArm", nil, descMap)
        lLeg = lLeg or findBasePart(char, "Left Leg", "LeftLeg", "leftleg", "LeftUpperLeg", nil, descMap)
        rLeg = rLeg or findBasePart(char, "Right Leg", "RightLeg", "rightleg", "RightUpperLeg", nil, descMap)
    end
    if not torso then return nil end
    local lowerTorso = findBasePart(char, "LowerTorso", nil, nil, nil, nil, descMap)
    local head = findBasePart(char, "Head", nil, nil, nil, nil, descMap)
    local hum = char:FindFirstChildOfClass("Humanoid") or char:FindFirstChildWhichIsA("Humanoid", true)
    rig = {
        LastRefresh = now,
        HRP = hrp,
        Torso = torso,
        LowerTorso = lowerTorso,
        TorsoSize = torso.Size,
        Root = hrp or torso,
        Head = head,
        HeadSize = head and head.Size or DEFAULT_HEAD_SIZE,
        Humanoid = hum,
        RootJoint = (hrp and torso ~= hrp) and hrp:FindFirstChild("RootJoint") or nil,
        Neck = torso:FindFirstChild("Neck"),
        LeftArm = lArm,
        LeftLowerArm = findBasePart(char, "LeftLowerArm", nil, nil, nil, nil, descMap),
        LeftHand = findBasePart(char, "LeftHand", nil, nil, nil, nil, descMap),
        RightArm = rArm,
        RightLowerArm = findBasePart(char, "RightLowerArm", nil, nil, nil, nil, descMap),
        RightHand = findBasePart(char, "RightHand", nil, nil, nil, nil, descMap),
        LeftLeg = lLeg,
        LeftLowerLeg = findBasePart(char, "LeftLowerLeg", nil, nil, nil, nil, descMap),
        LeftFoot = findBasePart(char, "LeftFoot", nil, nil, nil, nil, descMap),
        RightLeg = rLeg,
        RightLowerLeg = findBasePart(char, "RightLowerLeg", nil, nil, nil, nil, descMap),
        RightFoot = findBasePart(char, "RightFoot", nil, nil, nil, nil, descMap),
        LShoulder = torso:FindFirstChild("Left Shoulder"),
        RShoulder = torso:FindFirstChild("Right Shoulder"),
        LHip = torso:FindFirstChild("Left Hip"),
        RHip = torso:FindFirstChild("Right Hip"),
    }
    rig.LArmSize = rig.LeftArm and rig.LeftArm.Size or nil
    rig.RArmSize = rig.RightArm and rig.RightArm.Size or nil
    rig.LLegSize = rig.LeftLeg and rig.LeftLeg.Size or nil
    rig.RLegSize = rig.RightLeg and rig.RightLeg.Size or nil
    CharRigCache[char] = rig
    return rig
end)
    local rawWtvp = Camera and Camera.WorldToViewportPoint or nil
    local getSkelPoint = LPH_NO_VIRTUALIZE(function(cf, offset)
        local cam = Workspace.CurrentCamera or Camera
        if not cam then return V3_ZERO, false, false end
        rawWtvp = rawWtvp or cam.WorldToViewportPoint
        local worldPos = offset == V3_ZERO and cf.Position or (cf * offset)
        local screen, onScreen = rawWtvp(cam, worldPos)
        if screen.Z > 0 then
            local sy = screen.Y
            local vp = cam.ViewportSize
            if Nexara.IsStretchActive and Nexara.IsStretchActive() then
                local cy = vp.Y * 0.5
                local upMag = cam.CFrame.UpVector.Magnitude

                if upMag >= 0.999 then
                    local amt = math.clamp(tonumber(Config.StretchedAmount) or 133, 100, 200)
                    sy = cy + (sy - cy) * (100 / amt)
                end
                onScreen = (screen.X >= 0 and screen.X <= vp.X and sy >= 0 and sy <= vp.Y)
            end
            local inBounds = (vp.X > 1 and vp.Y > 1) and (screen.X >= -vp.X * 0.5 and screen.X <= vp.X * 1.5 and sy >= -vp.Y * 0.5 and sy <= vp.Y * 1.5) or onScreen
            if inBounds then
                return v2_new(m_floor(screen.X), m_floor(sy)), onScreen, true
            end
        end
        return V3_ZERO, false, false
    end)
    local SkelLineGeoCache = setmetatable({}, { __mode = "k" })
    local drawSkelLine = LPH_NO_VIRTUALIZE(function(line, p1, vis1, in1, p2, vis2, in2, styleDirty, color, th, a, guiOx, guiOy)
        if not line then return end
        local shouldShow = in1 and in2 and (vis1 or vis2)
        if typeof(line) == "Instance" and line:IsA("GuiObject") then
            if shouldShow then
                local p1x = p1.X - (guiOx or 0)
                local p1y = p1.Y - (guiOy or 0)
                local p2x = p2.X - (guiOx or 0)
                local p2y = p2.Y - (guiOy or 0)
                local dx = p2x - p1x
                local dy = p2y - p1y
                local d = math.sqrt(dx * dx + dy * dy)
                if d < 0.5 then
                    if line.Visible then line.Visible = false end
                    return
                end
                local mx = (p1x + p2x) * 0.5
                local my = (p1y + p2y) * 0.5
                local lenPx = m_floor(d + 1.5)
                local thPx = math.max(1, m_floor((th or 1.3) + 0.5))
                local rotDeg = math.deg(math.atan2(dy, dx))
                local gc = SkelLineGeoCache[line]
                if not gc then
                    gc = {}
                    SkelLineGeoCache[line] = gc
                end
                if not line.Visible or gc.mx == nil or math.abs(mx - gc.mx) >= 0.5 or math.abs(my - gc.my) >= 0.5 then
                    gc.mx = mx
                    gc.my = my
                    line.Position = UDim2.fromOffset(mx, my)
                end
                if not line.Visible or gc.len ~= lenPx or gc.th ~= thPx then
                    gc.len = lenPx
                    gc.th = thPx
                    line.Size = UDim2.fromOffset(lenPx, thPx)
                end
                if not line.Visible or gc.rot == nil or math.abs(rotDeg - gc.rot) >= 0.35 then
                    gc.rot = rotDeg
                    line.Rotation = rotDeg
                end
                if styleDirty or not line.Visible then
                    line.BackgroundColor3 = color
                    line.BackgroundTransparency = math.clamp(1 - (a or 1), 0, 1)
                end
                if not line.Visible then line.Visible = true end
            elseif line.Visible then
                line.Visible = false
            end
            return
        end
        if shouldShow then
            line.From = p1
            line.To = p2
            if styleDirty or not line.Visible then
                line.Color = color
                line.Thickness = th
                line.Transparency = a
            end
            if not line.Visible then line.Visible = true end
        elseif line.Visible then
            line.Visible = false
        end
    end)
    local SkelStyleCache = setmetatable({}, { __mode = "k" })
    local drawSkelLimb = LPH_NO_VIRTUALIZE(function(char, upperPart, lowPart, tipPart, upperLine, lowerLine, jointPos, jVis, jIn, defaultEndFrac, styleDirty, color, th, a, guiOx, guiOy)
        local part = isValidPart(upperPart, char) and upperPart or nil
        if not part then
            if upperLine and upperLine.Visible then upperLine.Visible = false end
            if lowerLine and lowerLine.Visible then lowerLine.Visible = false end
            return
        end
        local partCF = getPartCF(part)
        local low = isValidPart(lowPart, char) and lowPart or nil
        local tip = isValidPart(tipPart, char) and tipPart or nil
        local midPos, midVis, midIn
        if low then
            midPos, midVis, midIn = getSkelPoint(getPartCF(low), v3_new(0, low.Size.Y * 0.45, 0))
        else
            midPos, midVis, midIn = getSkelPoint(partCF, V3_ZERO)
        end
        local endPos, endVis, endIn
        if tip then
            endPos, endVis, endIn = getSkelPoint(getPartCF(tip), V3_ZERO)
        elseif low then
            endPos, endVis, endIn = getSkelPoint(getPartCF(low), v3_new(0, -low.Size.Y * 0.5, 0))
        else
            endPos, endVis, endIn = getSkelPoint(partCF, v3_new(0, -part.Size.Y * defaultEndFrac, 0))
        end
        drawSkelLine(upperLine, jointPos, jVis, jIn, midPos, midVis, midIn, styleDirty, color, th, a, guiOx, guiOy)
        drawSkelLine(lowerLine, midPos, midVis, midIn, endPos, endVis, endIn, styleDirty, color, th, a, guiOx, guiOy)
    end)
    UpdateSkeleton = LPH_NO_VIRTUALIZE(function(char, lines, color, th, a, rig, dist)
        rig = rig or GetCharRigCache(char)
        if not rig or not isValidPart(rig.Torso, char) then
            if char then CharRigCache[char] = nil end
            rig = GetCharRigCache(char)
        end
        if not rig or not isValidPart(rig.Torso, char) or not lines then
            if lines then
                for _, l in pairs(lines) do
                    if l and l.Visible then l.Visible = false end
                end
            end
            return false
        end
        local sk = Nexara._Skel
        if sk then
            local wantGui = sk.ShouldUseGui and sk.ShouldUseGui() or sk.UseGui
            if wantGui ~= sk.UseGui then
                sk.UseGui = wantGui
                sk.CreateLines(lines)
                SkelStyleCache[lines] = nil
            elseif sk.UseGui and (not sk.IsAlive(sk.OverlayGui) or typeof(lines.Head) ~= "Instance" or not sk.IsAlive(lines.Head)) then
                sk.CreateLines(lines)
                SkelStyleCache[lines] = nil
            elseif (not sk.UseGui) and typeof(lines.Head) == "Instance" then
                sk.CreateLines(lines)
                SkelStyleCache[lines] = nil
            end
        end
        local guiOx, guiOy = 0, 0
        if sk and sk.UseGui and sk.IsAlive(sk.OverlayGui) then
            local sgPos = sk.OverlayGui.AbsolutePosition
            local nowIns = os.clock()
            if not sk._insetCachedAt or (nowIns - sk._insetCachedAt) >= 0.5 then
                sk._insetCachedAt = nowIns
                local okI, insetTL = pcall(_GuiService.GetGuiInset, _GuiService)
                sk._insetX = (okI and insetTL) and insetTL.X or 0
                sk._insetY = (okI and insetTL) and insetTL.Y or 0
            end
            guiOx = sgPos.X + (sk._insetX or 0)
            guiOy = sgPos.Y + (sk._insetY or 0)
        end
        local sc = SkelStyleCache[lines]
        if not sc then
            sc = {}
            SkelStyleCache[lines] = sc
        end
        local styleDirty = (sc.Col ~= color) or (sc.Th ~= th) or (sc.A ~= a)
        if styleDirty then
            sc.Col = color
            sc.Th = th
            sc.A = a
        end
        local torso = rig.Torso
        local torsoCF = getPartCF(torso)
        local tSize = torso.Size
        local neckPos, nVis, nIn = getSkelPoint(torsoCF, v3_new(0, tSize.Y * 0.45, 0))
        local lowerTorso = isValidPart(rig.LowerTorso, char) and rig.LowerTorso or nil
        local pelvCF = lowerTorso and getPartCF(lowerTorso) or torsoCF
        local pelvHalfY = (lowerTorso and lowerTorso.Size.Y or tSize.Y) * 0.5
        local pelvisPos, pVis, pIn = getSkelPoint(pelvCF, v3_new(0, -pelvHalfY, 0))
        local head = isValidPart(rig.Head, char) and rig.Head or nil
        local headCF = head and getPartCF(head) or (torsoCF * CFrame.new(0, tSize.Y * 0.5 + 0.6, 0))
        local hSize = head and head.Size or DEFAULT_HEAD_SIZE
        local headPos, hVis, hIn = getSkelPoint(headCF, v3_new(0, hSize.Y * 0.15, 0))
        drawSkelLine(lines.Head, headPos, hVis, hIn, neckPos, nVis, nIn, styleDirty, color, th, a, guiOx, guiOy)
        drawSkelLine(lines.Spine, neckPos, nVis, nIn, pelvisPos, pVis, pIn, styleDirty, color, th, a, guiOx, guiOy)
        local lShPos, lsVis, lsIn = getSkelPoint(torsoCF, v3_new(-tSize.X * 0.5, tSize.Y * 0.35, 0))
        local rShPos, rsVis, rsIn = getSkelPoint(torsoCF, v3_new(tSize.X * 0.5, tSize.Y * 0.35, 0))
        drawSkelLine(lines.LeftCollar, neckPos, nVis, nIn, lShPos, lsVis, lsIn, styleDirty, color, th, a, guiOx, guiOy)
        drawSkelLine(lines.RightCollar, neckPos, nVis, nIn, rShPos, rsVis, rsIn, styleDirty, color, th, a, guiOx, guiOy)
        drawSkelLimb(char, rig.LeftArm, rig.LeftLowerArm, rig.LeftHand, lines.LeftArmUpper, lines.LeftArmLower, lShPos, lsVis, lsIn, 0.45, styleDirty, color, th, a, guiOx, guiOy)
        drawSkelLimb(char, rig.RightArm, rig.RightLowerArm, rig.RightHand, lines.RightArmUpper, lines.RightArmLower, rShPos, rsVis, rsIn, 0.45, styleDirty, color, th, a, guiOx, guiOy)
        local pelvW = lowerTorso and lowerTorso.Size.X or tSize.X
        local lHipPos, lhipVis, lhipIn = getSkelPoint(pelvCF, v3_new(-pelvW * 0.25, -pelvHalfY, 0))
        local rHipPos, rhipVis, rhipIn = getSkelPoint(pelvCF, v3_new(pelvW * 0.25, -pelvHalfY, 0))
        drawSkelLine(lines.LeftPelvis, pelvisPos, pVis, pIn, lHipPos, lhipVis, lhipIn, styleDirty, color, th, a, guiOx, guiOy)
        drawSkelLine(lines.RightPelvis, pelvisPos, pVis, pIn, rHipPos, rhipVis, rhipIn, styleDirty, color, th, a, guiOx, guiOy)
        drawSkelLimb(char, rig.LeftLeg, rig.LeftLowerLeg, rig.LeftFoot, lines.LeftLegUpper, lines.LeftLegLower, lHipPos, lhipVis, lhipIn, 0.48, styleDirty, color, th, a, guiOx, guiOy)
        drawSkelLimb(char, rig.RightLeg, rig.RightLowerLeg, rig.RightFoot, lines.RightLegUpper, lines.RightLegLower, rHipPos, rhipVis, rhipIn, 0.48, styleDirty, color, th, a, guiOx, guiOy)
        return (hVis or pVis)
    end)
    if Nexara and Nexara._Skel then
        Nexara._Skel.Update = UpdateSkeleton
    end
end)()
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
return { RenderESP = RenderESP, UnloadScript = UnloadScript, restoreGlobalNamecallHook = restoreGlobalNamecallHook }
