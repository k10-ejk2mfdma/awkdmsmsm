local LPH_NO_VIRTUALIZE = LPH_NO_VIRTUALIZE or function(...) return ... end
do
local CureFlaskCooldownEnd = 0
local VeilSpearCooldownEnd = 0
local VeilVoidCooldownEnd = 0
local VeilSpecialHits = 0
local LastVeilThrowAt = 0
local LastVeilSpears = 2
local LastVeilWasCharged = false
local HiddenLeapCooldownEnd = 0
local HiddenMarkCooldownEnd = 0
local SlasherMistCooldownEnd = 0
local SlasherMistActiveEnd = 0
local SlasherPursuitCooldownEnd = 0
local SlasherPursuitActiveEnd = 0
local LastSlasherMist = false
local LastSlasherPursuit = false
local LastSlasherMistAttr = false
local LastSlasherPursuitAttr = false
local StalkerGraspCooldownEnd = 0
local StalkerHunterEnd = 0
local StalkerStalkPct = 0
local StalkerGraspReady = false
local StalkerIsStalking = false
local LastStalkerTickTime = 0
local LastStalkerHunter = false
local LastStalkerGrabActive = false
local StalkerGrabActiveEnd = 0
local MaskedActiveEnd = 0
local MaskedCooldownEnd = 0
local LastMaskedState = "Richard"
local KillerFrenzyActiveEnd = 0
local KillerFrenzyCooldownEnd = 0
local LastKillerFrenzy = false
local LastKillerFrenzyAttr = false
local LastKillerFrenzyTokens = 0
local LastKillerFrenzyWipe = false
local LastStalkerStage = 1
local LastCurePrepareFlask = false
local AbyssSlashCooldownEnd = 0
local AbyssBurstCooldownEnd = 0
local LastAbyssSlash = false
local LastAbyssBurst = false
local LastAbyssWaveAt = 0
local LastAbyssGenRefundWave = 0
local ButcherChainCooldownEnd = 0
local ButcherTrapCooldownEnd = 0
ResetKillerSkillStates = function()
    CureFlaskCooldownEnd = 0
    VeilSpearCooldownEnd = 0
    VeilVoidCooldownEnd = 0
    VeilSpecialHits = 0
    LastVeilThrowAt = 0
    LastVeilSpears = 2
    LastVeilWasCharged = false
    HiddenLeapCooldownEnd = 0
    HiddenMarkCooldownEnd = 0
    SlasherMistCooldownEnd = 0
    SlasherMistActiveEnd = 0
    SlasherPursuitCooldownEnd = 0
    SlasherPursuitActiveEnd = 0
    LastSlasherMist = false
    LastSlasherPursuit = false
    LastSlasherMistAttr = false
    LastSlasherPursuitAttr = false
    StalkerGraspCooldownEnd = 0
    StalkerHunterEnd = 0
    StalkerStalkPct = 0
    StalkerGraspReady = false
    StalkerIsStalking = false
    LastStalkerTickTime = 0
    LastStalkerHunter = false
    LastStalkerGrabActive = false
    StalkerGrabActiveEnd = 0
    MaskedActiveEnd = 0
    MaskedCooldownEnd = 0
    LastMaskedState = "Richard"
    KillerFrenzyActiveEnd = 0
    KillerFrenzyCooldownEnd = 0
    LastKillerFrenzy = false
    LastKillerFrenzyAttr = false
    LastKillerFrenzyTokens = 0
    LastKillerFrenzyWipe = false
    LastStalkerStage = 1
    LastCurePrepareFlask = false
    AbyssSlashCooldownEnd = 0
    AbyssBurstCooldownEnd = 0
    LastAbyssSlash = false
    LastAbyssBurst = false
    LastAbyssWaveAt = 0
    LastAbyssGenRefundWave = 0
    ButcherChainCooldownEnd = 0
    ButcherTrapCooldownEnd = 0
end
local MaskDatabase = {
    ["alex"] = {
        Name = "Alex",
        Animal = "Swans",
        ModelName = "alex",
        Title = "ALEX (SWANS)",
        Effect = "CHAINSAW DASH ATTACK",
        Tip = "Killer rushes forward with a chainsaw dash! Dodge sideways to force a wall-stun!",
        Color = Color3.fromRGB(245, 245, 255),
        Icon = "rbxassetid://110441838520158",
    },
    ["brandon"] = {
        Name = "Brandon",
        Animal = "Panther",
        ModelName = "Brandon",
        Title = "BRANDON (PANTHER)",
        Effect = "EXTREME MOVEMENT SPEED",
        Tip = "Killer gains massive movement speed! Pre-run early, do not run in straight lines!",
        Color = Color3.fromRGB(255, 215, 0),
        Icon = "rbxassetid://110441838520158",
    },
    ["cobra"] = {
        Name = "Cobra",
        Animal = "Cobra",
        ModelName = "Cobra",
        Title = "COBRA (SNAKE)",
        Effect = "EXTENDED LUNGE REACH",
        Tip = "Killer basic attacks lunge significantly further! Drop pallets early, do not greed loops!",
        Color = Color3.fromRGB(50, 220, 80),
        Icon = "rbxassetid://110441838520158",
    },
    ["rabbit"] = {
        Name = "Rabbit",
        Animal = "Rabbit",
        ModelName = "rabbit",
        Title = "RABBIT (HARE)",
        Effect = "RUNNING FAST VAULT",
        Tip = "Killer vaults pallets & windows at full sprint speed! Do not loop tight windows!",
        Color = Color3.fromRGB(255, 140, 40),
        Icon = "rbxassetid://110441838520158",
    },
    ["richter"] = {
        Name = "Richter",
        Animal = "Rat",
        ModelName = "Richter",
        Title = "RICHTER (RAT)",
        Effect = "STEALTH, 40-STUD AURA & +8.6% SPEED",
        Tip = "Reveals survivors within 40 studs for 4s, gains +8.6% speed when nobody is within 80 studs, and sees gen progress!",
        Color = Color3.fromRGB(160, 140, 220),
        Icon = "rbxassetid://110441838520158",
    },
    ["tony"] = {
        Name = "Tony",
        Animal = "Tiger",
        ModelName = "Tony",
        Title = "TONY (TIGER)",
        Effect = "INSTADOWN PUNCHES + MINI LUNGE",
        Tip = "Killer punches for INSTANT KNOCKDOWN with a fast mini lunge! Keep maximum distance!",
        Color = Color3.fromRGB(255, 60, 60),
        Icon = "rbxassetid://110441838520158",
    },
    ["richard"] = {
        Name = "Richard",
        Animal = "Rooster",
        ModelName = "Richard",
        Title = "RICHARD (ROOSTER)",
        Effect = "MASK EXPIRED (30s COOLDOWN)",
        Tip = "Killer power has expired and is on cooldown for 30 seconds.",
        Color = Color3.fromRGB(170, 175, 185),
        Icon = "rbxassetid://110441838520158",
    },
    ["duck"] = {
        Name = "Alex",
        Animal = "Swans",
        ModelName = "alex",
        Title = "ALEX (SWANS / DUCK)",
        Effect = "CHAINSAW DASH ATTACK",
        Tip = "Killer rushes forward with a chainsaw dash! Dodge sideways to force a wall-stun!",
        Color = Color3.fromRGB(245, 245, 255),
        Icon = "rbxassetid://110441838520158",
    },
    ["swan"] = {
        Name = "Alex",
        Animal = "Swans",
        ModelName = "alex",
        Title = "ALEX (SWANS)",
        Effect = "CHAINSAW DASH ATTACK",
        Tip = "Killer rushes forward with a chainsaw dash! Dodge sideways to force a wall-stun!",
        Color = Color3.fromRGB(245, 245, 255),
        Icon = "rbxassetid://110441838520158",
    },
    ["jake"] = {
        Name = "Cobra",
        Animal = "Cobra",
        ModelName = "Cobra",
        Title = "COBRA (SNAKE)",
        Effect = "EXTENDED LUNGE REACH",
        Tip = "Killer basic attacks lunge significantly further! Drop pallets early, do not greed loops!",
        Color = Color3.fromRGB(50, 220, 80),
        Icon = "rbxassetid://110441838520158",
    },
    ["graham"] = {
        Name = "Rabbit",
        Animal = "Rabbit",
        ModelName = "rabbit",
        Title = "RABBIT (HARE)",
        Effect = "RUNNING FAST VAULT",
        Tip = "Killer vaults pallets & windows at full sprint speed! Do not loop tight windows!",
        Color = Color3.fromRGB(255, 140, 40),
        Icon = "rbxassetid://110441838520158",
    },
}
local _MaskAssetCache = {}
local function ResolveMaskInfo(maskName)
    if not maskName or maskName == "" then return nil end
    local clean = tostring(maskName):lower():gsub("%s+", ""):gsub("[^%a]", "")
    if MaskDatabase[clean] then
        return MaskDatabase[clean]
    end
    for k, v in pairs(MaskDatabase) do
        if clean:find(k, 1, true) or k:find(clean, 1, true) then
            return v
        end
    end
    return {
        Name = maskName,
        Animal = maskName,
        ModelName = maskName,
        Title = "THE MASKED: " .. maskName:upper(),
        Effect = maskName:upper() .. " POWER ACTIVE",
        Tip = "The Masked has activated a special mask power!",
        Color = Color3.fromRGB(255, 120, 50),
        Icon = "rbxassetid://110441838520158",
    }
end
local MaskAlertGui = nil
local MaskAlertBanner = nil
local MaskAlertIcon = nil
local MaskAlertVPF = nil
local MaskAlertSub = nil
local MaskAlertTitle = nil
local MaskAlertTip = nil
local MaskAlertStroke = nil
local MaskAlertScale = nil
local MaskAlertToken = 0
local function SetupMaskViewport(vpf, maskName)
    if not vpf then return false end
    local ok, success = pcall(function()
        vpf:ClearAllChildren()
        local rs = game:GetService("ReplicatedStorage")
        local kFolder = rs:FindFirstChild("Killers") and rs.Killers:FindFirstChild("Masked")
        local mModel = kFolder and kFolder:FindFirstChild("Model")
        if not mModel then return false end
        local targetAcc = nil
        local clean = tostring(maskName or ""):lower():gsub("%s+", ""):gsub("[^%a]", "")
        for _, c in ipairs(mModel:GetChildren()) do
            local cName = c.Name:lower():gsub("%s+", ""):gsub("[^%a]", "")
            if cName == clean or cName:find(clean, 1, true) or clean:find(cName, 1, true) then
                targetAcc = c
                break
            end
        end
        if not targetAcc then
            if clean:find("jake") or clean:find("cobra") or clean:find("snake") then targetAcc = mModel:FindFirstChild("Cobra")
            elseif clean:find("graham") or clean:find("rabbit") or clean:find("hare") then targetAcc = mModel:FindFirstChild("rabbit")
            elseif clean:find("swan") or clean:find("alex") or clean:find("duck") then targetAcc = mModel:FindFirstChild("alex")
            elseif clean:find("tony") or clean:find("tiger") then targetAcc = mModel:FindFirstChild("Tony")
            elseif clean:find("richter") or clean:find("rat") then targetAcc = mModel:FindFirstChild("Richter")
            elseif clean:find("brandon") or clean:find("panther") then targetAcc = mModel:FindFirstChild("Brandon")
            elseif clean:find("richard") or clean:find("rooster") or clean:find("chicken") then targetAcc = mModel:FindFirstChild("Richard")
            end
        end
        if targetAcc then
            local mp = targetAcc:FindFirstChildWhichIsA("MeshPart", true) or targetAcc:FindFirstChild("Handle") or targetAcc:FindFirstChildWhichIsA("BasePart", true)
            if mp then
                local clone = mp:Clone()
                clone.Transparency = 0
                for _, part in ipairs(_P.Q(clone, "BasePart")) do
                    if part:IsA("BasePart") then
                        part.Transparency = 0
                    end
                end
                local isAlex = (targetAcc.Name:lower() == "alex") or clean:find("alex") or clean:find("duck") or clean:find("swan")
                local rotY = isAlex and math.rad(-15) or math.rad(165)
                clone.CFrame = CFrame.new(0, 0, 0) * CFrame.Angles(math.rad(-6), rotY, 0)
                clone.Parent = vpf
                local cam = Instance.new("Camera")
                cam.FieldOfView = 34
                local sz = mp.Size.Magnitude
                cam.CFrame = CFrame.new(Vector3.new(0, 0.05, sz * 1.35), Vector3.new(0, 0, 0))
                cam.Parent = vpf
                vpf.CurrentCamera = cam
                vpf.Ambient = Color3.fromRGB(240, 240, 240)
                vpf.LightColor = Color3.fromRGB(255, 255, 255)
                vpf.LightDirection = Vector3.new(0, 0.5, -1).Unit
                return true
            end
        end
        return false
    end)
    return ok and success
end
local function EnsureMaskAlertUI()
    if MaskAlertGui and MaskAlertBanner and MaskAlertBanner.Parent then return end
    pcall(function()
        local parentGui = safeGetHui()
        local existing = parentGui:FindFirstChild("Nexara_MaskAlertGui")
        if existing then existing:Destroy() end
        local sg = Instance.new("ScreenGui")
        sg.Name = "Nexara_MaskAlertGui"
        sg.AutoLocalize = false
        sg.ResetOnSpawn = false
        sg.DisplayOrder = 100
        sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
        sg.Parent = parentGui
        MaskAlertGui = sg
        local banner = Instance.new("Frame")
        banner.Name = "MaskAlertBanner"
        banner.AnchorPoint = Vector2.new(0.5, 0)
        banner.Size = UDim2.fromOffset(360, 56)
        banner.Position = UDim2.new(0.5, 0, 0, 18)
        banner.BackgroundColor3 = Color3.fromRGB(14, 15, 20)
        banner.BackgroundTransparency = 1
        banner.BorderSizePixel = 0
        banner.Visible = false
        banner.Parent = sg
        MaskAlertBanner = banner
        local mScale = Instance.new("UIScale")
        mScale.Name = "AlertScale"
        mScale.Scale = math.clamp(tonumber(Config.Alert_MaskChangeScale) or 100, 50, 150) / 100
        mScale.Parent = banner
        MaskAlertScale = mScale
        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, 8)
        corner.Parent = banner
        local stroke = Instance.new("UIStroke")
        stroke.Thickness = 1.5
        stroke.Color = Color3.fromRGB(50, 220, 80)
        stroke.Transparency = 1
        stroke.Parent = banner
        MaskAlertStroke = stroke
        local iconBox = Instance.new("Frame")
        iconBox.Name = "IconContainer"
        iconBox.Size = UDim2.fromOffset(42, 42)
        iconBox.Position = UDim2.fromOffset(7, 7)
        iconBox.BackgroundColor3 = Color3.fromRGB(20, 22, 28)
        iconBox.BorderSizePixel = 0
        iconBox.Parent = banner
        Instance.new("UICorner", iconBox).CornerRadius = UDim.new(0, 6)
        local maskVpf = Instance.new("ViewportFrame")
        maskVpf.Name = "MaskVPF"
        maskVpf.Size = UDim2.new(1, 0, 1, 0)
        maskVpf.BackgroundTransparency = 1
        maskVpf.BorderSizePixel = 0
        maskVpf.Visible = false
        maskVpf.Parent = iconBox
        MaskAlertVPF = maskVpf
        local icon = Instance.new("ImageLabel")
        icon.Name = "MaskIcon"
        icon.Size = UDim2.new(1, -4, 1, -4)
        icon.Position = UDim2.fromOffset(2, 2)
        icon.BackgroundTransparency = 1
        icon.Image = "rbxassetid://110441838520158"
        icon.ImageTransparency = 1
        icon.ScaleType = Enum.ScaleType.Fit
        icon.Parent = iconBox
        MaskAlertIcon = icon
        local textCol = Instance.new("Frame")
        textCol.Name = "TextContainer"
        textCol.Size = UDim2.new(1, -58, 1, -10)
        textCol.Position = UDim2.fromOffset(54, 5)
        textCol.BackgroundTransparency = 1
        textCol.BorderSizePixel = 0
        textCol.Parent = banner
        local subLbl = Instance.new("TextLabel")
        subLbl.Name = "Subtitle"
        subLbl.Size = UDim2.new(1, 0, 0, 13)
        subLbl.Position = UDim2.fromOffset(0, 0)
        subLbl.BackgroundTransparency = 1
        subLbl.FontFace = Font.fromEnum(Enum.Font.GothamBold)
        subLbl.TextSize = 10
        subLbl.TextColor3 = Color3.fromRGB(50, 220, 80)
        subLbl.TextTransparency = 1
        subLbl.TextXAlignment = Enum.TextXAlignment.Left
        subLbl.Text = "[THE MASKED] COBRA (SNAKE)"
        subLbl.Parent = textCol
        MaskAlertSub = subLbl
        local titleLbl = Instance.new("TextLabel")
        titleLbl.Name = "Title"
        titleLbl.Size = UDim2.new(1, 0, 0, 18)
        titleLbl.Position = UDim2.fromOffset(0, 13)
        titleLbl.BackgroundTransparency = 1
        titleLbl.FontFace = Font.fromEnum(Enum.Font.Arcade)
        titleLbl.TextSize = 16
        titleLbl.TextColor3 = Color3.new(1, 1, 1)
        titleLbl.TextTransparency = 1
        titleLbl.TextXAlignment = Enum.TextXAlignment.Left
        titleLbl.Text = "EXTENDED LUNGE REACH"
        titleLbl.Parent = textCol
        MaskAlertTitle = titleLbl
        local tipLbl = Instance.new("TextLabel")
        tipLbl.Name = "Tip"
        tipLbl.Size = UDim2.new(1, 0, 0, 13)
        tipLbl.Position = UDim2.fromOffset(0, 31)
        tipLbl.BackgroundTransparency = 1
        tipLbl.FontFace = Font.fromEnum(Enum.Font.Gotham)
        tipLbl.TextSize = 9.5
        tipLbl.TextColor3 = Color3.fromRGB(205, 215, 225)
        tipLbl.TextTransparency = 1
        tipLbl.TextXAlignment = Enum.TextXAlignment.Left
        tipLbl.TextTruncate = Enum.TextTruncate.AtEnd
        tipLbl.Text = "Killer lunges significantly further! Drop pallets early!"
        tipLbl.Parent = textCol
        MaskAlertTip = tipLbl
    end)
end
local lastMaskAlertKey = ""
local lastMaskAlertTime = 0
local function TriggerMaskAlert(maskName, isActivated)
    if not Config.Alert_MaskChange then return end
    if IsInLobby() then return end
    if IsKiller(LocalPlayer) then return end
    local now = os.clock()
    local cacheKey = tostring(maskName) .. "_" .. tostring(isActivated)
    if lastMaskAlertKey == cacheKey and (now - lastMaskAlertTime) < 2.5 then
        return
    end
    lastMaskAlertKey = cacheKey
    lastMaskAlertTime = now
    local isMaskActive = (isActivated == true)
    local info = isMaskActive and (ResolveMaskInfo(maskName) or {
        Name = maskName or "Mask",
        Title = "THE MASKED: " .. tostring(maskName):upper(),
        Effect = "MASK POWER ACTIVE",
        Tip = "Beware killer ability!",
        Color = Color3.fromRGB(255, 120, 50),
        Icon = "rbxassetid://110441838520158"
    }) or ResolveMaskInfo("Richard") or {
        Name = "Richard",
        Animal = "Rooster",
        ModelName = "Richard",
        Title = "RICHARD (ROOSTER)",
        Effect = "MASK INACTIVE (30s COOLDOWN)",
        Tip = "Killer power is on cooldown for 30 seconds.",
        Color = Color3.fromRGB(150, 160, 175),
        Icon = "rbxassetid://110441838520158"
    }
    EnsureMaskAlertUI()
    if not MaskAlertBanner then return end
    if MaskAlertScale and MaskAlertScale.Parent then
        MaskAlertScale.Scale = math.clamp(tonumber(Config.Alert_MaskChangeScale) or 100, 50, 150) / 100
    end
    MaskAlertToken = MaskAlertToken + 1
    local currentToken = MaskAlertToken
    local accentCol = isMaskActive and (info.Color or Color3.fromRGB(50, 220, 80)) or Color3.fromRGB(150, 160, 175)
    local subText = isMaskActive and ("[THE MASKED] " .. (info.Title or info.Name:upper())) or "[THE MASKED] POWER EXPIRED"
    local titleText = isMaskActive and info.Effect or "MASK INACTIVE (30s COOLDOWN)"
    local tipText = isMaskActive and ("⚠️ " .. (info.Tip or "Beware killer ability!")) or "Switched to Richard. Killer power on cooldown (30s)."
    MaskAlertSub.Text = subText
    MaskAlertSub.TextColor3 = accentCol
    MaskAlertTitle.Text = titleText
    MaskAlertTip.Text = tipText
    MaskAlertStroke.Color = accentCol
    local targetModelName = isMaskActive and (info.ModelName or info.Name) or "Richard"
    local has3d = SetupMaskViewport(MaskAlertVPF, targetModelName)
    if has3d and MaskAlertVPF then
        MaskAlertVPF.Visible = true
        if MaskAlertIcon then MaskAlertIcon.Visible = false end
    else
        if MaskAlertVPF then MaskAlertVPF.Visible = false end
        if MaskAlertIcon then
            local fallbackIcon = isMaskActive and (info.Icon or "rbxassetid://110441838520158") or "rbxassetid://110441838520158"
            MaskAlertIcon.Image = fallbackIcon
            MaskAlertIcon.Visible = true
        end
    end
    pcall(function()
        if Nexara and Nexara.Notify then
            Nexara.Notify({
                Title = isActivated and ("⚠️ THE MASKED: " .. (info.Name or maskName):upper()) or "THE MASKED",
                Content = isActivated and (info.Effect .. "\n" .. (info.Tip or "")) or "Mask power expired (30s Cooldown)",
                Duration = isActivated and 5 or 3.5
            })
        end
    end)
    pcall(function()
        local snd = Instance.new("Sound")
        snd.SoundId = isActivated and "rbxassetid://4590662766" or "rbxassetid://4590657391"
        snd.Volume = 0.65
        snd.Parent = game:GetService("SoundService")
        snd:Play()
        game:GetService("Debris"):AddItem(snd, 2)
    end)
    pcall(function()
        MaskAlertBanner.Visible = true
        MaskAlertBanner.Position = UDim2.new(0.5, 0, 0, 18)
        MaskAlertBanner.BackgroundTransparency = 1
        MaskAlertStroke.Transparency = 1
        if MaskAlertIcon then MaskAlertIcon.ImageTransparency = 1 end
        MaskAlertSub.TextTransparency = 1
        MaskAlertTitle.TextTransparency = 1
        MaskAlertTip.TextTransparency = 1
        local animIn = TweenService:Create(MaskAlertBanner, TweenInfo.new(0.32, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out), {
            Position = UDim2.new(0.5, 0, 0, 78),
            BackgroundTransparency = 0.15
        })
        TweenService:Create(MaskAlertStroke, TweenInfo.new(0.32, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out), { Transparency = 0.1 }):Play()
        if MaskAlertIcon and MaskAlertIcon.Visible then
            TweenService:Create(MaskAlertIcon, TweenInfo.new(0.28, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out), { ImageTransparency = 0 }):Play()
        end
        TweenService:Create(MaskAlertSub, TweenInfo.new(0.28, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out), { TextTransparency = 0 }):Play()
        TweenService:Create(MaskAlertTitle, TweenInfo.new(0.28, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out), { TextTransparency = 0 }):Play()
        TweenService:Create(MaskAlertTip, TweenInfo.new(0.28, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out), { TextTransparency = 0 }):Play()
        animIn:Play()
        task.spawn(function()
            task.wait(isActivated and 5.5 or 3.5)
            if MaskAlertToken == currentToken and MaskAlertBanner and MaskAlertBanner.Parent then
                local animOut = TweenService:Create(MaskAlertBanner, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
                    Position = UDim2.new(0.5, 0, 0, 18),
                    BackgroundTransparency = 1
                })
                TweenService:Create(MaskAlertStroke, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1 }):Play()
                if MaskAlertIcon and MaskAlertIcon.Visible then
                    TweenService:Create(MaskAlertIcon, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { ImageTransparency = 1 }):Play()
                end
                TweenService:Create(MaskAlertSub, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { TextTransparency = 1 }):Play()
                TweenService:Create(MaskAlertTitle, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { TextTransparency = 1 }):Play()
                TweenService:Create(MaskAlertTip, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { TextTransparency = 1 }):Play()
                animOut:Play()
                task.wait(0.32)
                if MaskAlertToken == currentToken and MaskAlertBanner then
                    MaskAlertBanner.Visible = false
                end
            end
        end)
    end)
end
_G.Nexara_SyncMaskAlertScale = function()
    if MaskAlertScale and MaskAlertScale.Parent then
        MaskAlertScale.Scale = math.clamp(tonumber(Config.Alert_MaskChangeScale) or 100, 50, 150) / 100
    end
end
do
    local revealGui, revealCard, revealScale, revealStatusLbl, revealMetaLbl
    local revealAvatar, revealAvatarStroke, revealKillerLbl, revealPlayerLbl
    local revealMmrVal, revealStatsLbl
    local revealToken = 0
    local revealActiveTween = nil
    local revealVisible = false
    local dismissedThisLobby = false
    local lastAvatarUid = nil
    local lastRenderSig = ""

    local function fmtComma(num)
        local n = math.floor(tonumber(num) or 0)
        local s = tostring(n)
        local rev = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
        return (rev:gsub("^,", ""))
    end

    local KillerRevealPortraits = {
        stalker = "rbxassetid://103152126428958",
        killer = "rbxassetid://109871953202785",
        hidden = "rbxassetid://78670711745259",
        abysswalker = "rbxassetid://130732938373805",
        veil = "rbxassetid://125641063412260",
        slasher = "rbxassetid://75973524824374",
        masked = "rbxassetid://114014915014265",
        cure = "rbxassetid://77234835930882",
        butcher = "rbxassetid://85041751089925",
    }

    local function resolveKillerPortrait(raw)
        local key = tostring(raw or ""):lower():gsub("^%s*the%s+", ""):gsub("[%s_%-]", "")
        return KillerRevealPortraits[key]
    end

    local function formatKillerTitle(raw)
        local s = tostring(raw or ""):gsub("^%s+", ""):gsub("%s+$", "")
        if s == "" or s:lower() == "nil" or s:lower() == "none" then
            return "UNKNOWN KILLER"
        end
        local low = s:lower()
        local map = {
            masked = "The Masked",
            veil = "The Veil",
            slasher = "The Slasher",
            stalker = "The Stalker",
            butcher = "The Butcher",
            abysswalker = "Abysswalker",
            hidden = "The Hidden",
            cure = "The Cure",
            killer = "The Killer",
        }
        return (map[low] or s):upper()
    end

    local function hideKillerReveal(instant)
        revealToken = revealToken + 1
        revealVisible = false
        if revealActiveTween then pcall(_P.C, revealActiveTween); revealActiveTween = nil end
        if not revealCard or not revealCard.Parent then return end
        if instant then
            revealCard.Visible = false
            return
        end
        local tok = revealToken
        local tw = TweenService:Create(revealCard, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
            Position = UDim2.new(0.5, 0, 0, -96),
        })
        revealActiveTween = tw
        tw:Play()
        task.delay(0.24, function()
            if revealToken == tok and revealCard and revealCard.Parent then
                revealCard.Visible = false
            end
        end)
    end

    local function ensureKillerRevealUI()
        if revealGui and revealCard and revealCard.Parent == revealGui then return end
        pcall(function()
            local parentGui = safeGetHui()
            if not parentGui then return end
            local old = parentGui:FindFirstChild("Nexara_KillerRevealGui")
            if old then pcall(_P.D, old) end

            local sg = Instance.new("ScreenGui")
            sg.Name = "Nexara_KillerRevealGui"
            sg.ResetOnSpawn = false
            sg.IgnoreGuiInset = false
            sg.DisplayOrder = 15
            sg.Parent = parentGui
            revealGui = sg

            local card = Instance.new("Frame")
            card.Name = "RevealCard"
            card.AnchorPoint = Vector2.new(0.5, 0)
            card.Position = UDim2.new(0.5, 0, 0, -96)
            card.Size = UDim2.fromOffset(348, 82)
            card.BackgroundColor3 = Color3.fromRGB(17, 17, 23)
            card.BackgroundTransparency = 0.06
            card.BorderSizePixel = 0
            card.ClipsDescendants = true
            card.Visible = false
            card.Parent = sg
            revealCard = card

            local rScale = Instance.new("UIScale")
            rScale.Name = "RevealScale"
            rScale.Scale = math.clamp(tonumber(Config.Alert_KillerRevealScale) or 100, 50, 150) / 100
            rScale.Parent = card
            revealScale = rScale

            local cc = Instance.new("UICorner")
            cc.CornerRadius = UDim.new(0, 8)
            cc.Parent = card

            local cs = Instance.new("UIStroke")
            cs.Color = Color3.fromRGB(40, 42, 54)
            cs.Thickness = 1
            cs.Transparency = 0.1
            cs.Parent = card

            local avWrap = Instance.new("Frame")
            avWrap.AnchorPoint = Vector2.new(0, 0.5)
            avWrap.Position = UDim2.new(0, 11, 0.5, 0)
            avWrap.Size = UDim2.fromOffset(58, 58)
            avWrap.BackgroundColor3 = Color3.fromRGB(30, 14, 18)
            avWrap.BorderSizePixel = 0
            avWrap.Parent = card
            local avC = Instance.new("UICorner")
            avC.CornerRadius = UDim.new(0, 7)
            avC.Parent = avWrap
            local avSt = Instance.new("UIStroke")
            avSt.Color = Color3.fromRGB(220, 68, 88)
            avSt.Thickness = 1
            avSt.Transparency = 0.2
            avSt.Parent = avWrap
            revealAvatarStroke = avSt

            local avImg = Instance.new("ImageLabel")
            avImg.Size = UDim2.fromScale(1, 1)
            avImg.BackgroundTransparency = 1
            avImg.ScaleType = Enum.ScaleType.Crop
            avImg.Image = ""
            avImg.Parent = avWrap
            local avImgC = Instance.new("UICorner")
            avImgC.CornerRadius = UDim.new(0, 7)
            avImgC.Parent = avImg
            revealAvatar = avImg

            local stLbl = Instance.new("TextLabel")
            stLbl.Position = UDim2.new(0, 80, 0, 9)
            stLbl.Size = UDim2.new(0.5, 0, 0, 13)
            stLbl.BackgroundTransparency = 1
            stLbl.Font = Enum.Font.GothamMedium
            stLbl.TextSize = 10
            stLbl.TextColor3 = Color3.fromRGB(225, 86, 102)
            stLbl.TextXAlignment = Enum.TextXAlignment.Left
            stLbl.Text = "NEXT KILLER"
            stLbl.Parent = card
            revealStatusLbl = stLbl

            local closeBtn = Instance.new("TextButton")
            closeBtn.AnchorPoint = Vector2.new(1, 0)
            closeBtn.Position = UDim2.new(1, -8, 0, 7)
            closeBtn.Size = UDim2.fromOffset(16, 16)
            closeBtn.BackgroundTransparency = 1
            closeBtn.BorderSizePixel = 0
            closeBtn.Font = Enum.Font.GothamMedium
            closeBtn.TextSize = 13
            closeBtn.TextColor3 = Color3.fromRGB(115, 120, 140)
            closeBtn.Text = "×"
            closeBtn.AutoButtonColor = false
            closeBtn.Parent = card
            closeBtn.MouseButton1Click:Connect(function()
                dismissedThisLobby = true
                hideKillerReveal(false)
            end)

            local metaLbl = Instance.new("TextLabel")
            metaLbl.AnchorPoint = Vector2.new(1, 0)
            metaLbl.Position = UDim2.new(1, -28, 0, 9)
            metaLbl.Size = UDim2.fromOffset(100, 13)
            metaLbl.BackgroundTransparency = 1
            metaLbl.Font = Enum.Font.GothamMedium
            metaLbl.TextSize = 10
            metaLbl.TextColor3 = Color3.fromRGB(122, 128, 148)
            metaLbl.TextXAlignment = Enum.TextXAlignment.Right
            metaLbl.Text = "PC · TH"
            metaLbl.Parent = card
            revealMetaLbl = metaLbl

            local kLbl = Instance.new("TextLabel")
            kLbl.Position = UDim2.new(0, 80, 0, 23)
            kLbl.Size = UDim2.new(1, -172, 0, 19)
            kLbl.BackgroundTransparency = 1
            kLbl.Font = Enum.Font.GothamBold
            kLbl.TextSize = 15
            kLbl.TextColor3 = Color3.fromRGB(242, 244, 250)
            kLbl.TextXAlignment = Enum.TextXAlignment.Left
            kLbl.TextTruncate = Enum.TextTruncate.AtEnd
            kLbl.Text = "THE VEIL"
            kLbl.Parent = card
            revealKillerLbl = kLbl

            local mmrVal = Instance.new("TextLabel")
            mmrVal.AnchorPoint = Vector2.new(1, 0)
            mmrVal.Position = UDim2.new(1, -12, 0, 26)
            mmrVal.Size = UDim2.fromOffset(80, 15)
            mmrVal.BackgroundTransparency = 1
            mmrVal.Font = Enum.Font.GothamMedium
            mmrVal.TextSize = 11
            mmrVal.TextColor3 = Color3.fromRGB(205, 210, 224)
            mmrVal.TextXAlignment = Enum.TextXAlignment.Right
            mmrVal.Text = "1,000 MMR"
            mmrVal.Parent = card
            revealMmrVal = mmrVal

            local pLbl = Instance.new("TextLabel")
            pLbl.Position = UDim2.new(0, 80, 0, 44)
            pLbl.Size = UDim2.new(1, -92, 0, 15)
            pLbl.BackgroundTransparency = 1
            pLbl.Font = Enum.Font.Gotham
            pLbl.TextSize = 11
            pLbl.TextColor3 = Color3.fromRGB(156, 162, 182)
            pLbl.TextXAlignment = Enum.TextXAlignment.Left
            pLbl.TextTruncate = Enum.TextTruncate.AtEnd
            pLbl.Text = "Player (@username)"
            pLbl.Parent = card
            revealPlayerLbl = pLbl

            local statsLbl = Instance.new("TextLabel")
            statsLbl.Position = UDim2.new(0, 80, 0, 60)
            statsLbl.Size = UDim2.new(1, -92, 0, 14)
            statsLbl.BackgroundTransparency = 1
            statsLbl.Font = Enum.Font.Gotham
            statsLbl.TextSize = 10
            statsLbl.TextColor3 = Color3.fromRGB(118, 124, 144)
            statsLbl.TextXAlignment = Enum.TextXAlignment.Left
            statsLbl.TextTruncate = Enum.TextTruncate.AtEnd
            statsLbl.Text = "Lv. 52 · 12,530 Screws · 3,045 Gears"
            statsLbl.Parent = card
            revealStatsLbl = statsLbl
        end)
    end

    local function showKillerReveal(plr, isConfirmed)
        if Config.Alert_KillerReveal == false or not plr or not ScriptRunning then return end
        ensureKillerRevealUI()
        if not revealCard or not revealCard.Parent then return end
        if revealScale and revealScale.Parent then
            revealScale.Scale = math.clamp(tonumber(Config.Alert_KillerRevealScale) or 100, 50, 150) / 100
        end

        local isTH = (Config.UI_Language == "TH")
        local uid = plr.UserId
        local rawKiller = tostring(plr:GetAttribute("SelectedKiller") or "")
        local plat = tostring(plr:GetAttribute("platform") or "PC"):upper()
        local reg = tostring(plr:GetAttribute("region") or ""):upper()
        local mmr = tonumber(plr:GetAttribute("SelectedKillerMMR")) or tonumber(plr:GetAttribute("KillerMMR")) or 1000
        local lvl = tonumber(plr:GetAttribute("Level")) or 0
        local screws = tonumber(plr:GetAttribute("Screws")) or 0
        local gears = tonumber(plr:GetAttribute("Gears")) or 0
        local sig = table.concat({
            tostring(uid), tostring(isConfirmed),
            tostring(isTH), tostring(Config.StreamerMode == true),
            rawKiller, plat, reg, tostring(mmr), tostring(lvl),
            tostring(screws), tostring(gears)
        }, "|")

        if revealVisible and sig == lastRenderSig then
            return
        end
        lastRenderSig = sig
        revealToken = revealToken + 1

        local roleCol = isConfirmed and Color3.fromRGB(235, 76, 94) or Color3.fromRGB(210, 132, 82)
        revealAvatarStroke.Color = roleCol
        revealStatusLbl.TextColor3 = roleCol
        if isConfirmed then
            revealStatusLbl.Text = isTH and "ฆาตกรรอบนี้" or "KILLER"
        else
            revealStatusLbl.Text = isTH and "ฆาตกรรอบถัดไป" or "NEXT KILLER"
        end

        if reg ~= "" and reg ~= "NIL" then
            revealMetaLbl.Text = plat .. " · " .. reg
        else
            revealMetaLbl.Text = plat
        end

        revealKillerLbl.Text = formatKillerTitle(rawKiller)
        if Config.StreamerMode == true then
            revealPlayerLbl.Text = (plr == LocalPlayer) and "You (Hidden)" or "Hidden Player"
        else
            local disp = tostring(plr.DisplayName or plr.Name)
            local uname = tostring(plr.Name)
            revealPlayerLbl.Text = (disp ~= uname) and (disp .. " (@" .. uname .. ")") or ("@" .. uname)
        end

        revealMmrVal.Text = fmtComma(mmr) .. " MMR"

        local statParts = {
            "Lv. " .. tostring(math.floor(lvl)),
            fmtComma(screws) .. " Screws",
            fmtComma(gears) .. " Gears",
        }
        revealStatsLbl.Text = table.concat(statParts, "  ·  ")

        local kPortrait = resolveKillerPortrait(rawKiller)
        if kPortrait then
            lastAvatarUid = "K:" .. kPortrait
            if revealAvatar.Image ~= kPortrait then
                revealAvatar.Image = kPortrait
            end
        elseif lastAvatarUid ~= uid then
            lastAvatarUid = uid
            task.spawn(function()
                local okT, thumb = pcall(Players.GetUserThumbnailAsync, Players, uid, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
                if okT and type(thumb) == "string" and lastAvatarUid == uid and revealAvatar and revealAvatar.Parent then
                    revealAvatar.Image = thumb
                end
            end)
        end

        if revealActiveTween then pcall(_P.C, revealActiveTween); revealActiveTween = nil end

        if not revealVisible then
            revealCard.Position = UDim2.new(0.5, 0, 0, -96)
            revealCard.Visible = true
            revealVisible = true
            local twIn = TweenService:Create(revealCard, TweenInfo.new(0.24, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                Position = UDim2.new(0.5, 0, 0, 56),
            })
            revealActiveTween = twIn
            twIn:Play()
        else
            revealCard.Position = UDim2.new(0.5, 0, 0, 56)
            revealCard.Visible = true
        end
    end

    local function findConfirmedKiller()
        local teamsSvc = game:GetService("Teams")
        local kTeam = teamsSvc and teamsSvc:FindFirstChild("Killer")
        if kTeam then
            for _, p in ipairs(kTeam:GetPlayers()) do
                return p
            end
        end
        for _, p in ipairs(Players:GetPlayers()) do
            if p.Team and p.Team.Name == "Killer" then
                return p
            end
        end
        return nil
    end

    local function isPlayerSpectating(p)
        return p:GetAttribute("isspectating") == true or p:GetAttribute("IsSpectating") == true
    end

    local function findPredictedNextKiller()

        local function pickFrom(requireExplicitAllow)
            local bestPlr = nil
            local bestChance = -1
            local totalChance = 0
            for _, p in ipairs(Players:GetPlayers()) do
                if not isPlayerSpectating(p) then
                    local allow = p:GetAttribute("AllowKiller")
                    local ok = requireExplicitAllow and (allow == true) or (allow ~= false)
                    if ok then
                        local ch = math.max(tonumber(p:GetAttribute("KillerChance")) or 0, 0)
                        totalChance = totalChance + ch
                        if ch > bestChance or (ch == bestChance and bestPlr and p.UserId < bestPlr.UserId) then
                            bestChance = ch
                            bestPlr = p
                        end
                    end
                end
            end
            return bestPlr, bestChance, totalChance
        end
        local bestPlr, bestChance, totalChance = pickFrom(true)
        if not bestPlr then

            bestPlr, bestChance, totalChance = pickFrom(false)
        end
        if not bestPlr then
            bestPlr = LocalPlayer
            bestChance = math.max(tonumber(LocalPlayer:GetAttribute("KillerChance")) or 1, 1)
            totalChance = bestChance
        end
        local pct = (totalChance > 0) and math.clamp(math.floor((bestChance / totalChance) * 100 + 0.5), 1, 100) or 100
        return bestPlr, pct
    end

    local function isInLobbyRevealState()
        local roundActive = (ReplicatedStorage:GetAttribute("RoundInProgress") == true)
        if roundActive and not IsInLobby() then
            return false
        end
        return IsInLobby() or (not roundActive)
    end

    local function syncLobbyKillerReveal(forceResetDismiss)
        if forceResetDismiss then
            dismissedThisLobby = false
        end
        if not ScriptRunning or Config.Alert_KillerReveal == false then
            if revealVisible then hideKillerReveal(false) end
            return
        end
        if not isInLobbyRevealState() then
            dismissedThisLobby = false
            if revealVisible then hideKillerReveal(false) end
            return
        end
        if dismissedThisLobby then
            return
        end
        local confirmed = findConfirmedKiller()
        if confirmed then
            showKillerReveal(confirmed, true)
        else
            local pred = findPredictedNextKiller()
            if pred then
                showKillerReveal(pred, false)
            end
        end
    end

    _G.Nexara_HideKillerReveal = function()
        hideKillerReveal(false)
    end
    _G.Nexara_DestroyKillerReveal = function()
        hideKillerReveal(true)
        if revealGui then pcall(_P.D, revealGui); revealGui = nil end
        revealCard = nil
    end
    _G.Nexara_SyncKillerReveal = syncLobbyKillerReveal
    _G.Nexara_SyncKillerRevealScale = function()
        if revealScale and revealScale.Parent then
            revealScale.Scale = math.clamp(tonumber(Config.Alert_KillerRevealScale) or 100, 50, 150) / 100
        end
    end
    _G.Nexara_PreviewKillerReveal = function()
        syncLobbyKillerReveal(true)
    end

    pcall(function()
        local teamsSvc = game:GetService("Teams")
        local kTeam = teamsSvc and teamsSvc:FindFirstChild("Killer")
        if kTeam then
            table.insert(ScriptConnections, kTeam.PlayerAdded:Connect(function()
                task.defer(syncLobbyKillerReveal, false)
            end))
            table.insert(ScriptConnections, kTeam.PlayerRemoved:Connect(function()
                task.defer(syncLobbyKillerReveal, false)
            end))
        end

        table.insert(ScriptConnections, ReplicatedStorage:GetAttributeChangedSignal("RoundInProgress"):Connect(function()
            local inProg = (ReplicatedStorage:GetAttribute("RoundInProgress") == true)
            if not inProg then
                dismissedThisLobby = false
                lastRenderSig = ""
            end
            task.defer(syncLobbyKillerReveal, false)
        end))

        table.insert(ScriptConnections, LocalPlayer:GetPropertyChangedSignal("Team"):Connect(function()
            task.defer(syncLobbyKillerReveal, false)
        end))
        table.insert(ScriptConnections, Players.PlayerAdded:Connect(function()
            task.defer(syncLobbyKillerReveal, false)
        end))
        table.insert(ScriptConnections, Players.PlayerRemoving:Connect(function()
            task.defer(syncLobbyKillerReveal, false)
        end))

        task.spawn(function()
            task.wait(0.8)
            while ScriptRunning do
                pcall(syncLobbyKillerReveal, false)
                task.wait(1.0)
            end
        end)
    end)
end
function ClearPlayerCooldowns(player)
    if not player then return end
    local pName = typeof(player) == "Instance" and player.Name or tostring(player)
    PlayerItemCooldowns[pName] = nil
    for k in pairs(PlayerItemCooldowns) do
        if typeof(k) == "string" and k:sub(1, #pName + 1) == pName .. "_" then
            PlayerItemCooldowns[k] = nil
        end
    end
    PlayerItemCache[player] = nil
end
function SetItemCooldown(player, itemName, duration)
    if not player or not itemName or duration == nil then return end
    if itemName == "Twist of Fate" then return end
    local durNum = tonumber(duration) or 0
    local pName = typeof(player) == "Instance" and player.Name or tostring(player)
    if durNum <= 0 then
        PlayerItemCooldowns[pName .. "_" .. itemName] = nil
        if PlayerItemCooldowns[pName] then
            PlayerItemCooldowns[pName][itemName] = nil
        end
        return
    end
    if IsInLobby() or IsPlayerDead(player) or IsPlayerInLobby(player) or (IsCutsceneActive and IsCutsceneActive()) then return end
    local endTime = os.clock() + durNum
    PlayerItemCooldowns[pName .. "_" .. itemName] = endTime
    if not PlayerItemCooldowns[pName] then
        PlayerItemCooldowns[pName] = {}
    end
    PlayerItemCooldowns[pName][itemName] = endTime
end
function GetItemCooldown(player, itemName)
    if not player or not itemName then return 0 end
    if itemName == "Twist of Fate" then return 0 end
    if IsPlayerDead(player) or (not IsInLobby() and IsPlayerInLobby(player)) then return 0 end
    local now = os.clock()
    local pName = typeof(player) == "Instance" and player.Name or tostring(player)
    local t = PlayerItemCooldowns[pName .. "_" .. itemName]
    if not t and PlayerItemCooldowns[pName] then
        t = PlayerItemCooldowns[pName][itemName]
    end
    if t and t > now then
        return math.ceil(t - now)
    end
    return 0
end
task.spawn(function()
pcall(function()
    local rem = ReplicatedStorage:WaitForChild("Remotes", 5)
    local kp = rem and rem:WaitForChild("KillerPerks", 5)
    local cdRemote = kp and kp:WaitForChild("Activatecdremote", 5)
    if cdRemote then
        table.insert(ScriptConnections, cdRemote.OnClientEvent:Connect(function(slot, dur)
            if slot and dur then
                local endT = os.clock() + (tonumber(dur) or 0)
                if IsKiller(LocalPlayer) then
                    KillerPerkCooldowns[tostring(slot)] = endT
                else
                    SurvivorPerkCooldowns[tostring(slot)] = endT
                end
                pcall(function()
                    if GetPlayerPerks then
                        for _, p in ipairs(Players:GetPlayers()) do
                            if IsKiller(p) then GetPlayerPerks(p) end
                        end
                    end
                end)
            end
        end))
    end
end)
end)
local PlayerCooldownCharConns = {}
local PlayerLifecycleConns = {}
local killerStunConn = nil
CleanupPlayerCooldownHooks = function()
    for _, conns in pairs(PlayerCooldownCharConns) do
        for _, c in ipairs(conns) do
            pcall(_P.X, c)
        end
    end
    table.clear(PlayerCooldownCharConns)
    for _, conns in pairs(PlayerLifecycleConns) do
        for _, c in ipairs(conns) do
            pcall(_P.X, c)
        end
    end
    table.clear(PlayerLifecycleConns)
    if killerStunConn then
        pcall(_P.X, killerStunConn)
        killerStunConn = nil
    end
end
local function SetupPlayerCooldownHooks(player)
    local function clearCharConns()
        local conns = PlayerCooldownCharConns[player]
        if conns then
            for _, c in ipairs(conns) do
                pcall(_P.X, c)
            end
            table.clear(conns)
        end
    end
    local function addCharConn(conn)
        if not ScriptRunning then
            pcall(_P.X, conn)
            return
        end
        local conns = PlayerCooldownCharConns[player]
        if not conns then
            conns = {}
            PlayerCooldownCharConns[player] = conns
        end
        table.insert(conns, conn)
    end
    local function onChar(char)
        if not char then return end
        clearCharConns()
        ClearPlayerCooldowns(player)
        local TrackedCooldownAttrs = {
            Parry = true,
            ParrySpent = true,
            IsHooked = true,
            IsStunned = true,
            LakeMist = true,
            Pursuit = true,
            Mask = true,
            Frenzy = true,
            FrenzyEnding = true,
            FrenzyTokens = true,
            Stage = true,
            StalkStage = true,
            EvolveStage = true,
            prepareflask = true,
            overridelookscript = true,
            Aiming = true,
            ChainMove1CD = true,
            ChainThrows = true,
            ChainWindupAt = true
        }
        addCharConn(char.AttributeChanged:Connect(function(attrName)
            if not TrackedCooldownAttrs[attrName] then return end
            if IsInLobby() or IsPlayerDead(player) or IsPlayerInLobby(player) or (IsCutsceneActive and IsCutsceneActive()) then return end
            if attrName == "Parry" and char:GetAttribute("Parry") == true then
                SetItemCooldown(player, "Parrying Dagger", 60)
                if player == LocalPlayer and AutoParry and AutoParry.UpdateCircle then
                    AutoParry.UpdateCircle()
                end
            elseif attrName == "ParrySpent" then
                if char:GetAttribute("ParrySpent") == true then
                    SetItemCooldown(player, "Parrying Dagger", 9999)
                    if player == LocalPlayer and AutoParry then
                        AutoParry.CooldownUntil = tick() + 9999
                        AutoParry.LastCircleUpdateClock = nil
                        if AutoParry.UpdateCircle then AutoParry.UpdateCircle() end
                    end
                elseif char:GetAttribute("ParrySpent") == false then
                    SetItemCooldown(player, "Parrying Dagger", 0)
                    if player == LocalPlayer and AutoParry then
                        AutoParry.CooldownUntil = 0
                        AutoParry.LastCircleUpdateClock = nil
                        if AutoParry.UpdateCircle then AutoParry.UpdateCircle() end
                    end
                end
            elseif attrName == "IsHooked" then
                if char:GetAttribute("ParrySpent") ~= true then
                    SetItemCooldown(player, "Parrying Dagger", 0)
                    if player == LocalPlayer and AutoParry then
                        AutoParry.CooldownUntil = 0
                    end
                end
                if player == LocalPlayer and AutoParry then
                    AutoParry.LastCircleUpdateClock = nil
                    if AutoParry.UpdateCircle then AutoParry.UpdateCircle() end
                end
            elseif attrName == "IsStunned" and char:GetAttribute("IsStunned") == true and IsKiller(player) then
                for _, p in ipairs(Players:GetPlayers()) do
                    if not IsKiller(p) and not IsPlayerDead(p) and not IsPlayerInLobby(p) then
                        local pChar = p.Character
                        if pChar and pChar:GetAttribute("ParrySpent") == true then
                            SetItemCooldown(p, "Parrying Dagger", 9999)
                        end
                    end
                end
            elseif attrName == "LakeMist" then
                local mActive = char:GetAttribute("LakeMist") == true
                LastSlasherMistAttr = mActive
                if mActive and not LastSlasherMist then
                    LastSlasherMist = true
                    SlasherMistActiveEnd = os.clock() + 13
                    SlasherMistCooldownEnd = 0
                elseif not mActive and LastSlasherMist then
                    LastSlasherMist = false
                    SlasherMistActiveEnd = 0
                    SlasherMistCooldownEnd = os.clock() + 60
                end
            elseif attrName == "Pursuit" then
                local pActive = char:GetAttribute("Pursuit") == true
                LastSlasherPursuitAttr = pActive
                if pActive and not LastSlasherPursuit then
                    LastSlasherPursuit = true
                    SlasherPursuitActiveEnd = os.clock() + 20
                    SlasherPursuitCooldownEnd = os.clock() + 100
                elseif not pActive and LastSlasherPursuit then
                    LastSlasherPursuit = false
                    SlasherPursuitActiveEnd = 0
                    SlasherPursuitCooldownEnd = os.clock() + 80
                end
            elseif attrName == "Mask" then
                local m = char:GetAttribute("Mask")
                if m and m ~= "Richard" and LastMaskedState == "Richard" then
                    MaskedActiveEnd = os.clock() + 60
                    MaskedCooldownEnd = 0
                    LastMaskedState = m
                    TriggerMaskAlert(m, true)
                elseif m and m ~= "Richard" and LastMaskedState ~= "Richard" and LastMaskedState ~= m then
                    LastMaskedState = m
                    TriggerMaskAlert(m, true)
                elseif m == "Richard" and LastMaskedState ~= "Richard" then
                    local prevMask = LastMaskedState
                    LastMaskedState = "Richard"
                    MaskedActiveEnd = 0
                    MaskedCooldownEnd = os.clock() + 30
                    TriggerMaskAlert(prevMask, false)
                end
            elseif attrName == "Frenzy" or attrName == "Frenzied" then
                local fActive = (char:GetAttribute("Frenzy") == true or char:GetAttribute("Frenzied") == true)
                LastKillerFrenzyAttr = fActive
                if fActive and not LastKillerFrenzy then
                    LastKillerFrenzy = true
                    LastKillerFrenzyTokens = tonumber(char:GetAttribute("FrenzyTokens")) or 0
                    LastKillerFrenzyWipe = false
                    KillerFrenzyActiveEnd = os.clock() + 13
                    KillerFrenzyCooldownEnd = 0
                elseif not fActive and LastKillerFrenzy then
                    LastKillerFrenzy = false
                    LastKillerFrenzyTokens = 0
                    LastKillerFrenzyWipe = false
                    KillerFrenzyActiveEnd = 0
                    KillerFrenzyCooldownEnd = os.clock() + 20
                end
            elseif attrName == "FrenzyTokens" then
                local curTokens = tonumber(char:GetAttribute("FrenzyTokens")) or 0
                local fActive = (char:GetAttribute("Frenzy") == true or char:GetAttribute("Frenzied") == true or LastKillerFrenzy)
                if fActive and curTokens > LastKillerFrenzyTokens then
                    LastKillerFrenzy = true
                    KillerFrenzyActiveEnd = os.clock() + 13
                    KillerFrenzyCooldownEnd = 0
                end
                LastKillerFrenzyTokens = curTokens
            elseif attrName == "corrupt" and char:GetAttribute("corrupt") == true then
                LastAbyssBurst = true
                AbyssBurstCooldownEnd = os.clock() + 27
            elseif attrName == "FrenzyEnding" then
                local fEnding = char:GetAttribute("FrenzyEnding") == true
                if fEnding then
                    LastKillerFrenzy = false
                    LastKillerFrenzyTokens = 0
                    LastKillerFrenzyWipe = false
                    KillerFrenzyActiveEnd = 0
                    if (KillerFrenzyCooldownEnd - os.clock()) <= 0 then
                        KillerFrenzyCooldownEnd = os.clock() + 20
                    end
                end
            elseif attrName == "Stage" or attrName == "StalkStage" or attrName == "EvolveStage" then
                local stage = tonumber(char:GetAttribute(attrName)) or 1
                if stage >= 2 and LastStalkerStage < 2 then
                    StalkerHunterEnd = os.clock() + 70
                    LastStalkerHunter = true
                    StalkerStalkPct = 0
                    StalkerGraspReady = false
                    StalkerGraspCooldownEnd = 0
                    LastStalkerGrabActive = false
                    StalkerGrabActiveEnd = 0
                    LastStalkerStage = stage
                elseif stage < 2 and LastStalkerStage >= 2 then
                    StalkerHunterEnd = 0
                    LastStalkerHunter = false
                    StalkerStalkPct = 0
                    StalkerGraspReady = false
                    LastStalkerStage = stage
                else
                    LastStalkerStage = stage
                end
            elseif attrName == "Stalking" then
                StalkerIsStalking = (char:GetAttribute("Stalking") == true)
            elseif attrName == "StalkerStage2Remaining" then
                local rem = tonumber(char:GetAttribute("StalkerStage2Remaining"))
                if rem and rem > 0 and rem < 70 then
                    StalkerHunterEnd = os.clock() + rem
                    LastStalkerHunter = true
                    StalkerGraspReady = false
                    StalkerStalkPct = 0
                    LastStalkerGrabActive = false
                    StalkerGrabActiveEnd = 0
                elseif rem and rem <= 0 and LastStalkerHunter then
                    StalkerHunterEnd = 0
                    LastStalkerHunter = false
                    StalkerStalkPct = 0
                    StalkerGraspReady = false
                end
            elseif attrName == "StalkerGrabArmVisible" then
                if char:GetAttribute("StalkerGrabArmVisible") == true then
                    LastStalkerGrabActive = true
                    StalkerGrabActiveEnd = os.clock() + 1.5
                elseif LastStalkerGrabActive then
                    LastStalkerGrabActive = false
                    StalkerGrabActiveEnd = 0
                    StalkerStalkPct = 0
                    StalkerGraspReady = false
                end
            elseif attrName == "prepareflask" then
                local isPrep = char:GetAttribute("prepareflask") == true
                if isPrep and not LastCurePrepareFlask then
                    LastCurePrepareFlask = true
                elseif not isPrep and LastCurePrepareFlask then
                    LastCurePrepareFlask = false
                    if not char:FindFirstChild("Flask") and not char:FindFirstChild("Curetool") then
                        CureFlaskCooldownEnd = os.clock() + 15
                    end
                end
            elseif (attrName == "overridelookscript" or attrName == "Aiming") and char:GetAttribute(attrName) == true then
                local eqItem = player:GetAttribute("EquippedItem")
                if eqItem == "Gate" or char:FindFirstChild("Gate") then
                    SetItemCooldown(player, "Gate", 60)
                elseif eqItem == "Shadow Clone" or char:FindFirstChild("Shadow Clone") then
                    SetItemCooldown(player, "Shadow Clone", 40)
                elseif eqItem == "WaxBound Candle" or char:FindFirstChild("WaxBound Candle") then
                    SetItemCooldown(player, "WaxBound Candle", 35)
                end
            elseif attrName == "ChainMove1CD" then
                local cdDur = tonumber(char:GetAttribute("ChainMove1CD")) or 0
                if cdDur > 0 then
                    ButcherChainCooldownEnd = os.clock() + cdDur
                else
                    ButcherChainCooldownEnd = 0
                end
            elseif attrName == "ChainThrows" then
                local throws = tonumber(char:GetAttribute("ChainThrows")) or 0
                if throws > 0 and (ButcherChainCooldownEnd - os.clock()) <= 0 then
                    ButcherChainCooldownEnd = os.clock() + 15
                end
            end
        end))
        task.spawn(function()
            local hum = char:WaitForChild("Humanoid", 10)
            local animator = hum and hum:WaitForChild("Animator", 10)
            if not char.Parent or player.Character ~= char then return end
            if animator then
                addCharConn(animator.AnimationPlayed:Connect(function(track)
                    if IsWarmupTrack(track) then return end
                    if IsInLobby() or IsPlayerDead(player) or IsPlayerInLobby(player) or (IsCutsceneActive and IsCutsceneActive()) then return end
                    local anim = track.Animation
                    local id = anim and tostring(anim.AnimationId) or ""
                    if id:find("125224839697689") then
                        LastSlasherPursuit = true
                        SlasherPursuitActiveEnd = os.clock() + 20
                        SlasherPursuitCooldownEnd = os.clock() + 100
                    elseif id:find("81793464499285") then
                        SetItemCooldown(player, "Parrying Dagger", 60)
                    elseif id:find("79311585097396") or id:find("104947844641383") then
                        SetItemCooldown(player, "Riot Shield", 50)
                    elseif id:find("108808628680823") then
                        SetItemCooldown(player, "Holy Water", 70)
                    elseif id:find("101003929747834") then
                        SetItemCooldown(player, "Gate", 60)
                    elseif id:find("81862329683527") or id:find("130738331331686") then
                        SetItemCooldown(player, "Adrenaline Shot", 60)
                    elseif id:find("135093388666935") then
                        SetItemCooldown(player, "WaxBound Candle", 35)
                    elseif id:find("106585152202320") then
                        SetItemCooldown(player, "Shadow Clone", 40)
                    elseif id:find("100014992013740") or id:find("80411309607666") then
                        LastAbyssSlash = true
                        AbyssSlashCooldownEnd = os.clock() + 27
                    elseif id:find("75613723058031") or id:find("117886494230451") or id:find("100092272524635") then
                        LastAbyssBurst = true
                        AbyssBurstCooldownEnd = os.clock() + 27
                    elseif id:find("109928123357793") or id:find("82153811221085") then
                        if (HiddenLeapCooldownEnd - os.clock()) <= 0 then
                            HiddenLeapCooldownEnd = os.clock() + 25
                        end
                    elseif id:find("98163597193511") or id:find("114699370608778") then
                        if (HiddenMarkCooldownEnd - os.clock()) <= 0 then
                            HiddenMarkCooldownEnd = os.clock() + 17
                        end
                    elseif id:find("77477445889320") then
                        LastStalkerGrabActive = true
                        StalkerGrabActiveEnd = os.clock() + 1.5
                        StalkerGraspReady = false
                        StalkerStalkPct = 0
                    elseif id:find("136395086944372") then
                        if char:GetAttribute("Frenzy") == true or char:GetAttribute("Frenzied") == true or LastKillerFrenzy then
                            LastKillerFrenzy = true
                            KillerFrenzyActiveEnd = os.clock() + 13
                            KillerFrenzyCooldownEnd = 0
                        end
                    elseif id:find("140115024869914") or id:find("79376988328260") or id:find("106941340933114") then
                        LastKillerFrenzyAttr = false
                        LastKillerFrenzy = false
                        LastKillerFrenzyTokens = 0
                        LastKillerFrenzyWipe = false
                        KillerFrenzyActiveEnd = 0
                        if (KillerFrenzyCooldownEnd - os.clock()) <= 0 then
                            KillerFrenzyCooldownEnd = os.clock() + 20
                        end
                    end
                end))
                local lastSurvivorHp = hum.Health
                addCharConn(hum:GetPropertyChangedSignal("Health"):Connect(function()
                    local curHp = hum.Health
                    local isBleedOut = (char:GetAttribute("Knocked") == true) or (lastSurvivorHp < 50 and curHp < 50)
                    local tookHit = not isBleedOut and (curHp < lastSurvivorHp - 1)
                    lastSurvivorHp = curHp
                    if IsPlayerDead(player) then
                        ClearPlayerCooldowns(player)
                        return
                    end
                    if tookHit then
                        local pdCd = GetItemCooldown(player, "Parrying Dagger")
                        if char:GetAttribute("ParrySpent") ~= true and pdCd > 60 then
                            SetItemCooldown(player, "Parrying Dagger", 60)
                        end

                        if not IsKiller(player) and LastVeilThrowAt > 0 and (os.clock() - LastVeilThrowAt) <= 2.2 then
                            LastVeilThrowAt = 0
                            VeilSpecialHits = math.min(2, VeilSpecialHits + 1)
                        end
                    end
                    local cd = GetItemCooldown(player, "Gate")
                    if cd >= 58 then
                        SetItemCooldown(player, "Gate", 5)
                    end
                    local cdSC = GetItemCooldown(player, "Shadow Clone")
                    if cdSC >= 38 then
                        SetItemCooldown(player, "Shadow Clone", 0)
                    end
                end))
                addCharConn(hum.Died:Connect(function()
                    ClearPlayerCooldowns(player)
                end))
            end
        end)
        task.spawn(function()
            local hrp = char:WaitForChild("HumanoidRootPart", 10)
            if hrp and char.Parent and player.Character == char then
                addCharConn(hrp.ChildRemoved:Connect(function(child)
                    if IsInLobby() or IsPlayerDead(player) or IsPlayerInLobby(player) or (IsCutsceneActive and IsCutsceneActive()) then return end
                    if child.Name == "RushVelocity" or child.Name == "RushAttachment" then
                        SetItemCooldown(player, "Riot Shield", 50)
                    end
                end))
            end
        end)
        addCharConn(char.ChildRemoved:Connect(function(child)
            if IsInLobby() or IsPlayerDead(player) or IsPlayerInLobby(player) or (IsCutsceneActive and IsCutsceneActive()) then return end
            if child.Name == "Adrenaline Shot" then
                SetItemCooldown(player, "Adrenaline Shot", 60)
            elseif (child.Name == "Flask" or child.Name == "Curetool") then
                CureFlaskCooldownEnd = os.clock() + 15
            elseif (child.Name == "Spear1" or child.Name == "Spear2") then
                if LastVeilWasCharged then
                    VeilSpecialHits = 0
                    LastVeilWasCharged = false
                    LastVeilThrowAt = 0
                else
                    LastVeilThrowAt = os.clock()
                end
                if (VeilSpearCooldownEnd - os.clock()) <= 0 then
                    VeilSpearCooldownEnd = os.clock() + 20
                end
            end
        end))
        task.spawn(function()
            if not char.Parent or player.Character ~= char then return end
            local function hookItem(c)
                if not IsInLobby() and not (IsCutsceneActive and IsCutsceneActive()) and not IsPlayerDead(player) and not IsPlayerInLobby(player) then
                    if c and c.Name == "TempHitbox" and (HiddenMarkCooldownEnd - os.clock()) <= 0 then
                        HiddenMarkCooldownEnd = os.clock() + 17
                    elseif c and c.Name == "Wave" and (AbyssBurstCooldownEnd - os.clock()) <= 0 then
                        AbyssBurstCooldownEnd = os.clock() + 26
                    end
                end
                if not c or not (c:IsA("Model") or c:IsA("Tool")) then return end
                local lastUses = tonumber(c:GetAttribute("uses") or c:GetAttribute("Uses"))
                addCharConn(c.AttributeChanged:Connect(function(attr)
                    if IsInLobby() or IsPlayerDead(player) or IsPlayerInLobby(player) or (IsCutsceneActive and IsCutsceneActive()) then return end
                    if attr == "uses" or attr == "Uses" then
                        local cur = tonumber(c:GetAttribute(attr))
                        if lastUses and cur and cur < lastUses then
                            if c.Name == "WaxBound Candle" then
                                SetItemCooldown(player, "WaxBound Candle", 35)
                            end
                        end
                        lastUses = cur
                    end
                end))
                for _, d in ipairs(_P.Q(c, "Sound")) do
                    if d:IsA("Sound") then
                        addCharConn(d:GetPropertyChangedSignal("Playing"):Connect(function()
                            if not d.Playing or IsInLobby() or IsPlayerDead(player) or IsPlayerInLobby(player) or (IsCutsceneActive and IsCutsceneActive()) then return end
                            if c.Name == "Gate" then
                                SetItemCooldown(player, "Gate", 60)
                            elseif c.Name == "WaxBound Candle" then
                                SetItemCooldown(player, "WaxBound Candle", 35)
                            end
                        end))
                    end
                end
            end
            for _, c in ipairs(char:GetChildren()) do
                hookItem(c)
            end
            addCharConn(char.ChildAdded:Connect(hookItem))
        end)
    end
    if player.Character then
        task.spawn(onChar, player.Character)
    end
    if PlayerLifecycleConns[player] then
        for _, c in ipairs(PlayerLifecycleConns[player]) do pcall(_P.X, c) end
    end
    PlayerLifecycleConns[player] = {
        player.CharacterAdded:Connect(function(newChar)
            if PlayerItemCache then PlayerItemCache[player] = nil end
            if CachedPlayerData then CachedPlayerData[player] = nil end
            local esp = ESP_Objects and ESP_Objects[player]
            if esp and esp.Chams then
                pcall(function()
                    esp.Chams.Enabled = false
                    esp.Chams.Adornee = nil
                    esp.Chams:Destroy()
                end)
                esp.Chams = nil
            end
            task.defer(onChar, newChar)
        end),
        player.CharacterRemoving:Connect(function()
            clearCharConns()
            if PlayerItemCache then PlayerItemCache[player] = nil end
            if CachedPlayerData then CachedPlayerData[player] = nil end
            local esp = ESP_Objects and ESP_Objects[player]
            if esp and esp.Chams then
                pcall(function()
                    esp.Chams.Enabled = false
                    esp.Chams.Adornee = nil
                    esp.Chams:Destroy()
                end)
                esp.Chams = nil
            end
        end),
    }
end
for _, p in ipairs(Players:GetPlayers()) do
    SetupPlayerCooldownHooks(p)
end
table.insert(ScriptConnections, Players.PlayerAdded:Connect(SetupPlayerCooldownHooks))
table.insert(ScriptConnections, Players.PlayerRemoving:Connect(function(plr)
    local conns = PlayerCooldownCharConns[plr]
    if conns then
        for _, c in ipairs(conns) do
            pcall(_P.X, c)
        end
        PlayerCooldownCharConns[plr] = nil
    end
    local lconns = PlayerLifecycleConns[plr]
    if lconns then
        for _, c in ipairs(lconns) do
            pcall(_P.X, c)
        end
        PlayerLifecycleConns[plr] = nil
    end
end))
local function CheckKillerStunned()
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and not IsKiller(p) and not IsPlayerDead(p) and not IsPlayerInLobby(p) and p.Character then
            local cd = GetItemCooldown(p, "Parrying Dagger")
            if cd >= 57 and cd <= 60 then
                SetItemCooldown(p, "Parrying Dagger", 9999)
            end
        end
    end
end
local function HookKillerStun(kChar)
    if killerStunConn then
        pcall(_P.X, killerStunConn)
        killerStunConn = nil
    end
    if not kChar then return end
    killerStunConn = kChar:GetAttributeChangedSignal("IsStunned"):Connect(function()
        if ScriptRunning and kChar:GetAttribute("IsStunned") == true then
            CheckKillerStunned()
        end
    end)
end
if IsKiller(LocalPlayer) and LocalPlayer.Character then
    HookKillerStun(LocalPlayer.Character)
end
table.insert(ScriptConnections, LocalPlayer.CharacterAdded:Connect(function(c)
    if IsKiller(LocalPlayer) then HookKillerStun(c) end
end))
task.spawn(function()
pcall(function()
    local rem = ReplicatedStorage:WaitForChild("Remotes", 5)
    local items = rem and rem:WaitForChild("Items", 5)
    local hw = items and items:WaitForChild("Holy Water", 5)
    local vg = hw and hw:WaitForChild("VisualizeGrenade", 5)
    if vg then
        table.insert(ScriptConnections, vg.OnClientEvent:Connect(function(origin, ...)
            if origin and typeof(origin) == "Vector3" then
                local closest = nil
                local minD = 999
                for _, p in ipairs(Players:GetPlayers()) do
                    if not IsKiller(p) and not IsPlayerDead(p) and not IsPlayerInLobby(p) and p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
                        local d = (p.Character.HumanoidRootPart.Position - origin).Magnitude
                        if d < minD then minD = d; closest = p end
                    end
                end
                if closest and minD < 25 then
                    SetItemCooldown(closest, "Holy Water", 70)
                end
            end
        end))
    end
end)
pcall(function()
    local rem = ReplicatedStorage:WaitForChild("Remotes", 5)
    local items = rem and rem:WaitForChild("Items", 5)
    local sc = items and items:WaitForChild("Shadow Clone", 5)
    if sc then
        for _, child in ipairs(sc:GetChildren()) do
            if child:IsA("RemoteEvent") then
                table.insert(ScriptConnections, child.OnClientEvent:Connect(function(...)
                    for _, p in ipairs(Players:GetPlayers()) do
                        if not IsKiller(p) and not IsPlayerDead(p) and not IsPlayerInLobby(p) and (p:GetAttribute("EquippedItem") == "Shadow Clone" or (p.Character and p.Character:FindFirstChild("Shadow Clone"))) then
                            SetItemCooldown(p, "Shadow Clone", 40)
                        end
                    end
                end))
            end
        end
    end
end)
pcall(function()
    local clonesFolder = Workspace:WaitForChild("Clones", 5)
    if clonesFolder then
        table.insert(ScriptConnections, clonesFolder.ChildAdded:Connect(function(clone)
            local clonePos = clone:IsA("Model") and (clone.PrimaryPart or clone:FindFirstChild("HumanoidRootPart")) and (clone.PrimaryPart or clone:FindFirstChild("HumanoidRootPart")).Position
            local bestP = nil
            local bestD = 999
            for _, p in ipairs(Players:GetPlayers()) do
                if not IsKiller(p) and not IsPlayerDead(p) and not IsPlayerInLobby(p) and (p:GetAttribute("EquippedItem") == "Shadow Clone" or (p.Character and p.Character:FindFirstChild("Shadow Clone"))) then
                    if clonePos and p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
                        local d = (p.Character.HumanoidRootPart.Position - clonePos).Magnitude
                        if d < bestD then
                            bestD = d
                            bestP = p
                        end
                    else
                        bestP = p
                    end
                end
            end
            if bestP then
                SetItemCooldown(bestP, "Shadow Clone", 40)
            end
        end))
    end
end)
pcall(function()
    local rem = ReplicatedStorage:WaitForChild("Remotes", 5)
    local items = rem and rem:WaitForChild("Items", 5)
    local wbc = items and items:WaitForChild("WaxBound Candle", 5)
    local fire = wbc and wbc:WaitForChild("Fire", 5)
    if fire then
        table.insert(ScriptConnections, fire.OnClientEvent:Connect(function(...)
            for _, p in ipairs(Players:GetPlayers()) do
                if not IsKiller(p) and not IsPlayerDead(p) and not IsPlayerInLobby(p) and (p:GetAttribute("EquippedItem") == "WaxBound Candle" or (p.Character and p.Character:FindFirstChild("WaxBound Candle"))) then
                    SetItemCooldown(p, "WaxBound Candle", 35)
                end
            end
        end))
    end
end)
pcall(function()
    local rem = ReplicatedStorage:WaitForChild("Remotes", 5)
    local items = rem and rem:WaitForChild("Items", 5)
    local gateFolder = items and items:WaitForChild("Gate", 5)
    if gateFolder then
        local gGate = gateFolder:WaitForChild("gate", 5)
        if gGate then
            table.insert(ScriptConnections, gGate.OnClientEvent:Connect(function(...)
                for _, p in ipairs(Players:GetPlayers()) do
                    if not IsKiller(p) and not IsPlayerDead(p) and not IsPlayerInLobby(p) and (p:GetAttribute("EquippedItem") == "Gate" or (p.Character and p.Character:FindFirstChild("Gate"))) then
                        SetItemCooldown(p, "Gate", 60)
                    end
                end
            end))
        end
        local audio = gateFolder:WaitForChild("audio", 5)
        if audio then
            table.insert(ScriptConnections, audio.OnClientEvent:Connect(function(...)
                for _, p in ipairs(Players:GetPlayers()) do
                    if not IsKiller(p) and not IsPlayerDead(p) and not IsPlayerInLobby(p) and (p:GetAttribute("EquippedItem") == "Gate" or (p.Character and p.Character:FindFirstChild("Gate"))) then
                        SetItemCooldown(p, "Gate", 60)
                    end
                end
            end))
        end
    end
end)
end)
task.spawn(function()
pcall(function()
    local rem = ReplicatedStorage:FindFirstChild("Remotes") or ReplicatedStorage:WaitForChild("Remotes", 5)
    local items = rem and (rem:FindFirstChild("Items") or rem:WaitForChild("Items", 5))
    local pd = items and (items:FindFirstChild("Parrying Dagger") or items:WaitForChild("Parrying Dagger", 5))
    local pr = pd and (pd:FindFirstChild("parryResult") or pd:WaitForChild("parryResult", 5))
    if pr then
        table.insert(ScriptConnections, pr.OnClientEvent:Connect(function(success, dur, permanent, clear, targetChar)
            if not targetChar or targetChar ~= LocalPlayer.Character then return end
            if AutoParry and AutoParry.SyncNativeCooldownState then
                AutoParry.SyncNativeCooldownState(success, dur, permanent, clear)
                return
            end
            local plr = LocalPlayer
            if clear == true then
                SetItemCooldown(plr, "Parrying Dagger", 0)
                if AutoParry then AutoParry.CooldownUntil = 0 end
            elseif permanent == true then
                SetItemCooldown(plr, "Parrying Dagger", 9999)
                if AutoParry then AutoParry.CooldownUntil = tick() + 9999 end
            else
                local cd = tonumber(dur)
                if cd and cd > 0 then
                    SetItemCooldown(plr, "Parrying Dagger", cd)
                    if AutoParry then AutoParry.CooldownUntil = tick() + cd end
                elseif success == false then
                    SetItemCooldown(plr, "Parrying Dagger", 0)
                    if AutoParry then AutoParry.CooldownUntil = 0 end
                end
            end
            if AutoParry and AutoParry.UpdateCircle then
                AutoParry.LastCircleUpdateClock = nil
                AutoParry.UpdateCircle()
            end
        end))
    end
end)
end)
task.spawn(function()
pcall(function()
    local rem = ReplicatedStorage:WaitForChild("Remotes", 5)
    local items = rem and rem:WaitForChild("Items", 5)
    local rs = items and items:WaitForChild("Riot Shield", 5)
    if rs then
        local rr = rs:WaitForChild("RushResult", 5)
        if rr then
            table.insert(ScriptConnections, rr.OnClientEvent:Connect(function(success, dur)
                if Nexara.RiotShield and Nexara.RiotShield.OnRushEnded then
                    pcall(Nexara.RiotShield.OnRushEnded)
                end
                local cd = tonumber(dur) or 50
                for _, p in ipairs(Players:GetPlayers()) do
                    if not IsKiller(p) and not IsPlayerDead(p) and not IsPlayerInLobby(p) and (p:GetAttribute("EquippedItem") == "Riot Shield" or (p.Character and p.Character:FindFirstChild("Riot Shield"))) then
                        SetItemCooldown(p, "Riot Shield", cd)
                    end
                end
            end))
        end
        local rstop = rs:WaitForChild("RushStop", 5)
        if rstop then
            table.insert(ScriptConnections, rstop.OnClientEvent:Connect(function(dur)
                if Nexara.RiotShield and Nexara.RiotShield.OnRushEnded then
                    pcall(Nexara.RiotShield.OnRushEnded)
                end
                local cd = tonumber(dur) or 50
                for _, p in ipairs(Players:GetPlayers()) do
                    if not IsKiller(p) and not IsPlayerDead(p) and not IsPlayerInLobby(p) and (p:GetAttribute("EquippedItem") == "Riot Shield" or (p.Character and p.Character:FindFirstChild("Riot Shield"))) then
                        SetItemCooldown(p, "Riot Shield", cd)
                    end
                end
            end))
        end
    end
    local modRem = rem and rem:FindFirstChild("Modules")
    local fvfx = modRem and modRem:FindFirstChild("forgevfx")
    if fvfx and fvfx:IsA("RemoteEvent") then
        table.insert(ScriptConnections, fvfx.OnClientEvent:Connect(function(action, charModel)
            if (action == "stop" or action == "emit") and typeof(charModel) == "Instance" then
                local plr = Players:GetPlayerFromCharacter(charModel)
                if plr and not IsKiller(plr) and not IsPlayerDead(plr) then
                    SetItemCooldown(plr, "Riot Shield", 50)
                end
            end
        end))
    end
    local tof = items and items:FindFirstChild("Twist of Fate")
    local visBullet = tof and tof:FindFirstChild("VisualizeBullet")
    if visBullet and visBullet:IsA("RemoteEvent") then
        table.insert(ScriptConnections, visBullet.OnClientEvent:Connect(function(origin)
        end))
    end
end)
end)
table.insert(ScriptConnections, Workspace.ChildAdded:Connect(function(child)
    local cName = child.Name:lower()
    if cName:find("spear") then
        task.spawn(function()
            if (VeilSpearCooldownEnd - os.clock()) <= 0 then
                VeilSpearCooldownEnd = os.clock() + 20
            end
            local isEmpowered = false
            task.wait(0.04)
            for _, pe in ipairs(_P.Q(child, "ParticleEmitter")) do
                if pe:IsA("ParticleEmitter") and pe.Enabled then
                    isEmpowered = true
                    break
                end
            end
            if isEmpowered then
                VeilSpecialHits = 0
                LastVeilThrowAt = 0
            else
                LastVeilThrowAt = os.clock()
            end
        end)
    end
end))
task.spawn(function()
    pcall(function()
        local rem = ReplicatedStorage:WaitForChild("Remotes", 5)
        if not rem then return end
        local function attachVisualize(visRemote)
            if not visRemote then return end
            table.insert(ScriptConnections, visRemote.OnClientEvent:Connect(function(caster, dir, speed)
                local wasEmp = LastVeilWasCharged
                if wasEmp then
                    VeilSpecialHits = 0
                    LastVeilWasCharged = false
                    LastVeilThrowAt = 0
                else
                    LastVeilThrowAt = os.clock()
                end
                if (VeilSpearCooldownEnd - os.clock()) <= 0 then
                    VeilSpearCooldownEnd = os.clock() + 20
                end
            end))
        end
        local mech = rem:FindFirstChild("Mechanics") or rem:FindFirstChild("Player")
        attachVisualize(mech and mech:FindFirstChild("visualize"))
        local kRem = rem:WaitForChild("Killers", 5)
        if not kRem then return end
        local veilRem = kRem:FindFirstChild("Veil")
        if veilRem then
            attachVisualize(veilRem:FindFirstChild("visualize"))
            local st = veilRem:FindFirstChild("Spearthrow")
            if st then
                table.insert(ScriptConnections, st.OnClientEvent:Connect(function(dir, speed)
                    if (VeilSpearCooldownEnd - os.clock()) <= 0 then
                        VeilSpearCooldownEnd = os.clock() + 20
                    end
                    LastVeilThrowAt = os.clock()
                end))
            end
            local vfx = veilRem:FindFirstChild("vfx")
            if vfx then
                table.insert(ScriptConnections, vfx.OnClientEvent:Connect(function(spearNum, isAction, isCharged)
                    if isCharged == true then
                        VeilSpecialHits = 0
                        LastVeilThrowAt = 0
                    end
                end))
            end
            local echoFolder = veilRem:FindFirstChild("Echo")
            if echoFolder then
                local echoTrigger = echoFolder:FindFirstChild("EchoVoid_Trigger")
                if echoTrigger then
                    table.insert(ScriptConnections, echoTrigger.OnClientEvent:Connect(function()
                        VeilSpecialHits = 0
                        LastVeilThrowAt = 0
                    end))
                end
            end
        end
        local cureRem = kRem:FindFirstChild("Cure")
        if cureRem then
            for _, rName in ipairs({"ThrowFlask", "VisualizeFlask"}) do
                local rf = cureRem:FindFirstChild(rName)
                if rf then
                    table.insert(ScriptConnections, rf.OnClientEvent:Connect(function()
                        CureFlaskCooldownEnd = os.clock() + 15
                    end))
                end
            end
        end
        local hiddenRem = kRem:FindFirstChild("Hidden")
        if hiddenRem then
            local leapRem = hiddenRem:FindFirstChild("Leap")
            if leapRem then
                table.insert(ScriptConnections, leapRem.OnClientEvent:Connect(function()
                    HiddenLeapCooldownEnd = os.clock() + 25
                end))
            end
            local m2Rem = hiddenRem:FindFirstChild("M2")
            if m2Rem then
                table.insert(ScriptConnections, m2Rem.OnClientEvent:Connect(function()
                    HiddenMarkCooldownEnd = os.clock() + 17
                end))
            end
            local hlRem = hiddenRem:FindFirstChild("highlight")
            if hlRem then
                table.insert(ScriptConnections, hlRem.OnClientEvent:Connect(function()
                    HiddenMarkCooldownEnd = math.max(HiddenMarkCooldownEnd, os.clock() + 17)
                end))
            end
        end
        local jasonRem = kRem:FindFirstChild("Jason")
        if jasonRem then
            local mistRem = jasonRem:FindFirstChild("LakeMist")
            if mistRem then
                table.insert(ScriptConnections, mistRem.OnClientEvent:Connect(function(state)
                    if state == true then
                        LastSlasherMist = true
                        SlasherMistActiveEnd = os.clock() + 13
                        SlasherMistCooldownEnd = 0
                    elseif state == false then
                        LastSlasherMist = false
                        SlasherMistActiveEnd = 0
                        SlasherMistCooldownEnd = os.clock() + 60
                    end
                end))
            end
            local pursuitRem = jasonRem:FindFirstChild("Pursuit")
            if pursuitRem then
                table.insert(ScriptConnections, pursuitRem.OnClientEvent:Connect(function(status)
                    if status == nil or status == "confirmed" or status == true then
                        LastSlasherPursuit = true
                        SlasherPursuitActiveEnd = os.clock() + 20
                        SlasherPursuitCooldownEnd = os.clock() + 100
                    end
                end))
            end
        end
        local stalkerRem = kRem:FindFirstChild("Stalker")
        if stalkerRem then
            local function hookStalkerSig(obj, cb)
                if not obj then return end
                local sig = (obj:IsA("RemoteEvent") and obj.OnClientEvent) or (obj:IsA("BindableEvent") and obj.Event)
                if sig then
                    table.insert(ScriptConnections, sig:Connect(cb))
                end
            end
            hookStalkerSig(stalkerRem:FindFirstChild("StartStalking"), function()
                StalkerIsStalking = true
            end)
            hookStalkerSig(stalkerRem:FindFirstChild("StalkHold"), function()
                StalkerIsStalking = true
            end)
            hookStalkerSig(stalkerRem:FindFirstChild("StopStalking"), function()
                StalkerIsStalking = false
            end)
            hookStalkerSig(stalkerRem:FindFirstChild("UpdateStalking"), function(pct, stg, graspReady, isStalking)
                local rawPct = tonumber(pct) or 0
                StalkerStalkPct = math.clamp(math.floor(rawPct), 0, 100)
                local nStg = tonumber(stg)
                if nStg then
                    LastStalkerStage = nStg
                end
                if graspReady ~= nil then
                    StalkerGraspReady = (graspReady == true)
                end
                if isStalking ~= nil then
                    StalkerIsStalking = (isStalking == true)
                end
            end)
            for _, gName in ipairs({"ConsumeReady", "ReadyDashStartAC", "grab", "StartGrabHitbox"}) do
                hookStalkerSig(stalkerRem:FindFirstChild(gName), function()
                    LastStalkerGrabActive = true
                    StalkerGrabActiveEnd = os.clock() + 1.5
                    StalkerGraspReady = false
                    StalkerStalkPct = 0
                end)
            end
            hookStalkerSig(stalkerRem:FindFirstChild("CancelGrabHitbox"), function()
                LastStalkerGrabActive = false
                StalkerGrabActiveEnd = 0
                StalkerGraspReady = false
                StalkerStalkPct = 0
            end)
            local function onStalkerHunter(arg1)
                if arg1 == false then return end
                StalkerHunterEnd = os.clock() + 70
                LastStalkerHunter = true
                LastStalkerStage = 2
                StalkerStalkPct = 0
                StalkerGraspReady = false
                LastStalkerGrabActive = false
                StalkerGrabActiveEnd = 0
            end
            for _, eName in ipairs({"GrabHitResult", "GrabResult", "EvolveStage", "Evolve"}) do
                hookStalkerSig(stalkerRem:FindFirstChild(eName), onStalkerHunter)
            end
        end
        local maskedRem = kRem:FindFirstChild("Masked")
        if maskedRem then
            local maskRem = maskedRem:FindFirstChild("Activatepower")
            if maskRem then
                table.insert(ScriptConnections, maskRem.OnClientEvent:Connect(function(maskName)
                    MaskedActiveEnd = os.clock() + 60
                    MaskedCooldownEnd = 0
                    local m = (maskName and typeof(maskName) == "string" and maskName ~= "") and maskName or "Cobra"
                    if LastMaskedState ~= m then
                        LastMaskedState = m
                        TriggerMaskAlert(m, true)
                    end
                end))
            end
            local deactRem = maskedRem:FindFirstChild("Deactivatepower")
            if deactRem then
                table.insert(ScriptConnections, deactRem.OnClientEvent:Connect(function()
                    local prev = LastMaskedState ~= "Richard" and LastMaskedState or nil
                    MaskedActiveEnd = 0
                    MaskedCooldownEnd = os.clock() + 30
                    LastMaskedState = "Richard"
                    if prev then TriggerMaskAlert(prev, false) end
                end))
            end
        end
        local abyssRem = kRem:FindFirstChild("Abysswalker")
        if abyssRem then
            local slashRem = abyssRem:FindFirstChild("SlashStartAC")
            if slashRem then
                table.insert(ScriptConnections, slashRem.OnClientEvent:Connect(function()
                    LastAbyssSlash = true
                    AbyssSlashCooldownEnd = os.clock() + 27
                end))
            end
            local burstRem = abyssRem:FindFirstChild("corrupt")
            if burstRem then
                table.insert(ScriptConnections, burstRem.OnClientEvent:Connect(function()
                    LastAbyssBurst = true
                    AbyssBurstCooldownEnd = os.clock() + 27
                end))
            end
            local waveRem = abyssRem:FindFirstChild("visualize")
            if waveRem then
                table.insert(ScriptConnections, waveRem.OnClientEvent:Connect(function()
                    LastAbyssBurst = true
                    AbyssBurstCooldownEnd = os.clock() + 26
                end))
            end
        end
        local soundPlayerRem = ReplicatedStorage:FindFirstChild("Remotes") and ReplicatedStorage.Remotes:FindFirstChild("SoundPlayer")
        if soundPlayerRem then
            table.insert(ScriptConnections, soundPlayerRem.OnClientEvent:Connect(function(sndId)
                if sndId and tostring(sndId):find("70398808450410") then
                    LastAbyssBurst = true
                    AbyssBurstCooldownEnd = os.clock() + 27
                end
            end))
        end
        local killerRem = kRem:FindFirstChild("Killer")
        if killerRem then
            local actP = killerRem:FindFirstChild("ActivatePower")
            if actP then
                table.insert(ScriptConnections, actP.OnClientEvent:Connect(function()
                    LastKillerFrenzy = true
                    KillerFrenzyActiveEnd = os.clock() + 13
                    KillerFrenzyCooldownEnd = 0
                end))
            end
            local hitEvt = killerRem:FindFirstChild("FrenzyHitEvent")
            if hitEvt then
                table.insert(ScriptConnections, hitEvt.OnClientEvent:Connect(function()
                    if LastKillerFrenzy then
                        KillerFrenzyActiveEnd = os.clock() + 13
                    end
                end))
            end
            local cdEvt = killerRem:FindFirstChild("CooldownEvent") or killerRem:FindFirstChild("Deactivate")
            if cdEvt then
                table.insert(ScriptConnections, cdEvt.OnClientEvent:Connect(function(cdTime)
                    LastKillerFrenzy = false
                    KillerFrenzyActiveEnd = 0
                    local dur = tonumber(cdTime) or 20
                    KillerFrenzyCooldownEnd = os.clock() + dur
                end))
            end
        end
        local butcherRem = kRem:FindFirstChild("Butcher")
        if butcherRem then
            local chainRem = butcherRem:FindFirstChild("ChainThrow")
            if chainRem then
                table.insert(ScriptConnections, chainRem.OnClientEvent:Connect(function()
                    ButcherChainCooldownEnd = os.clock() + 15
                end))
            end
            local chainClear = butcherRem:FindFirstChild("ChainClear")
            if chainClear then
                table.insert(ScriptConnections, chainClear.OnClientEvent:Connect(function()
                    if (ButcherChainCooldownEnd - os.clock()) <= 0 then
                        ButcherChainCooldownEnd = os.clock() + 15
                    end
                end))
            end
            local trapRem = butcherRem:FindFirstChild("PlaceTrap")
            if trapRem then
                table.insert(ScriptConnections, trapRem.OnClientEvent:Connect(function()
                    ButcherTrapCooldownEnd = os.clock() + 2.4
                end))
            end
        end
    end)
end)
if not IS_SAFE_EXEC_MODE then
    pcall(function()
        local g = _NEXARA_GENV
        if setthreadidentity then setthreadidentity(8)
        elseif g.syn and g.syn.set_thread_identity then g.syn.set_thread_identity(8)
        elseif setidentity then setidentity(8) end
    end)
end
Window = {
    Visible = false,
    UnlockMouse = true,
    ToggleKey = Enum.KeyCode.RightControl,
    Theme = { Accent = Color3.fromRGB(245, 245, 250), Text = Color3.fromRGB(245, 245, 250), TextMuted = Color3.fromRGB(140, 140, 155) },
    RegisterAccent = function() end,
    SetVisible = function(self, v) self.Visible = (v == true) end,
    Unload = function() end,
}
_G.Nexara_CurrentInstance = Nexara
_G.Nexara_CurrentWindow = Window
CameraHooks = {
    modalGui = nil,
    modalBtn = nil,
    cameraUtils = nil,
    cameraInput = nil,
    origSetMouseBehavior = nil,
    origRestoreMouseBehavior = nil,
    origSetMouseIcon = nil,
    origRestoreMouseIcon = nil,
    origGetRotation = nil,
    savedMouseIcon = nil,
}
CameraHooks.SyncMenuCursorState = function(isOpen)
    local isMobilePlat = (Config and Config.PlatformMode == "Mobile") or (_G.Nexara_IsMobileDevice and _G.Nexara_IsMobileDevice() == true)
    if isMobilePlat then return end
    local okMs, ms = pcall(function() return LocalPlayer and LocalPlayer:GetMouse() end)
    if not okMs then ms = nil end
    if isOpen then
        if UserInputService.MouseBehavior ~= Enum.MouseBehavior.Default then
            UserInputService.MouseBehavior = Enum.MouseBehavior.Default
        end
        if not UserInputService.MouseIconEnabled then
            UserInputService.MouseIconEnabled = true
        end
        pcall(function()
            if UserInputService.OverrideMouseIconBehavior ~= Enum.OverrideMouseIconBehavior.ForceShow then
                UserInputService.OverrideMouseIconBehavior = Enum.OverrideMouseIconBehavior.ForceShow
            end
        end)
        if ms and type(ms.Icon) == "string" and ms.Icon ~= "" then
            CameraHooks.savedMouseIcon = ms.Icon
            ms.Icon = ""
        end
        pcall(function()
            if type(UserInputService.MouseIcon) == "string" and UserInputService.MouseIcon ~= "" then
                if not CameraHooks.savedMouseIcon then
                    CameraHooks.savedMouseIcon = UserInputService.MouseIcon
                end
                UserInputService.MouseIcon = ""
            end
        end)
    else
        pcall(function()
            if UserInputService.OverrideMouseIconBehavior ~= Enum.OverrideMouseIconBehavior.None then
                UserInputService.OverrideMouseIconBehavior = Enum.OverrideMouseIconBehavior.None
            end
        end)
        if CameraHooks.savedMouseIcon ~= nil then
            if ms and ms.Icon == "" then
                pcall(function() ms.Icon = CameraHooks.savedMouseIcon end)
            end
            CameraHooks.savedMouseIcon = nil
        end
    end
end
function SetupPlayerGuiModal()
    local isMobilePlat = (Config and Config.PlatformMode == "Mobile") or (_G.Nexara_IsMobileDevice and _G.Nexara_IsMobileDevice() == true)
    if isMobilePlat then
        if CameraHooks.modalGui then pcall(_P.DK, CameraHooks, "modalGui") end
        CameraHooks.modalBtn = nil
        return
    end
    pcall(function()
        local pg = LocalPlayer:FindFirstChild("PlayerGui")
        if not pg then return end
        local isOpen = (Window and Window.Visible == true)
        if CameraHooks.modalGui and CameraHooks.modalGui.Parent == pg then
            CameraHooks.modalGui.Enabled = isOpen
            if CameraHooks.modalBtn then
                CameraHooks.modalBtn.Visible = isOpen
                CameraHooks.modalBtn.Active = isOpen
                CameraHooks.modalBtn.Modal = isOpen
            end
            return
        end
        if CameraHooks.modalGui then pcall(_P.DK, CameraHooks, "modalGui") end
        local old = pg:FindFirstChild("Nexara_ModalGui")
        if old then pcall(_P.D, old) end
        local mg = Instance.new("ScreenGui")
        mg.Name = "Nexara_ModalGui"
        mg.ResetOnSpawn = false
        mg.DisplayOrder = 999999
        mg.Enabled = isOpen
        local mb = Instance.new("TextButton")
        mb.Name = "ModalBtn"
        mb.Size = UDim2.fromOffset(0, 0)
        mb.Position = UDim2.fromOffset(0, 0)
        mb.BackgroundTransparency = 1
        mb.Text = ""
        mb.Modal = isOpen
        mb.Active = isOpen
        mb.Visible = isOpen
        mb.Parent = mg
        mg.Parent = pg
        CameraHooks.modalGui = mg
        CameraHooks.modalBtn = mb
    end)
end
modalUnlockBtn = Instance.new("TextButton")
modalUnlockBtn.Name = "Nexara_ModalUnlock"
modalUnlockBtn.Size = UDim2.fromOffset(2, 2)
modalUnlockBtn.Position = UDim2.fromOffset(0, 0)
modalUnlockBtn.BackgroundTransparency = 1
modalUnlockBtn.Text = ""
modalUnlockBtn.Modal = false
modalUnlockBtn.Selectable = false
modalUnlockBtn.Active = false
modalUnlockBtn.Visible = false
modalUnlockBtn.Parent = Window.Gui or Window.MainFrame
task.spawn(function()
local isMobInit = (Config and Config.PlatformMode == "Mobile") or (_G.Nexara_IsMobileDevice and _G.Nexara_IsMobileDevice() == true)
if IS_SAFE_EXEC_MODE or isMobInit then return end
pcall(function()
    local ps = LocalPlayer:FindFirstChild("PlayerScripts")
    local pm = ps and ps:FindFirstChild("PlayerModule")
    local cm = pm and pm:FindFirstChild("CameraModule")
    if not cm then return end
    local cu = require(cm:WaitForChild("CameraUtils", 5))
    local ci = require(cm:WaitForChild("CameraInput", 5))
    if not cu or not ci then return end
    CameraHooks.cameraUtils = cu
    CameraHooks.cameraInput = ci
    if not cu._nexara_orig_set then
        cu._nexara_orig_set = cu.setMouseBehaviorOverride
    end
    if not cu._nexara_orig_restore then
        cu._nexara_orig_restore = cu.restoreMouseBehavior
    end
    if not cu._nexara_orig_icon then
        cu._nexara_orig_icon = cu.setMouseIconOverride
    end
    if not cu._nexara_orig_restore_icon then
        cu._nexara_orig_restore_icon = cu.restoreMouseIcon
    end
    cu._nexara_hooked = true
    CameraHooks.origSetMouseBehavior = cu._nexara_orig_set
    CameraHooks.origRestoreMouseBehavior = cu._nexara_orig_restore
    CameraHooks.origSetMouseIcon = cu._nexara_orig_icon
    CameraHooks.origRestoreMouseIcon = cu._nexara_orig_restore_icon
    cu.setMouseBehaviorOverride = function(val)
        if Window and Window.Visible then
            CameraHooks.SyncMenuCursorState(true)
            return nil
        end
        if type(cu._nexara_orig_set) == "function" then
            return cu._nexara_orig_set(val)
        end
        return nil
    end
    cu.restoreMouseBehavior = function()
        if Window and Window.Visible then
            CameraHooks.SyncMenuCursorState(true)
            return nil
        end
        if type(cu._nexara_orig_restore) == "function" then
            pcall(cu._nexara_orig_restore)
        end
        return nil
    end
    cu.setMouseIconOverride = function(icon)
        if Window and Window.Visible then
            if type(icon) == "string" and icon ~= "" then
                CameraHooks.savedMouseIcon = icon
            end
            CameraHooks.SyncMenuCursorState(true)
            return
        end
        if type(cu._nexara_orig_icon) == "function" then
            pcall(cu._nexara_orig_icon, icon)
        end
    end
    cu.restoreMouseIcon = function()
        if Window and Window.Visible then
            CameraHooks.SyncMenuCursorState(true)
            return
        end
        if type(cu._nexara_orig_restore_icon) == "function" then
            pcall(cu._nexara_orig_restore_icon)
        end
    end
    if ci then
        if not ci._nexara_orig_rot then
            ci._nexara_orig_rot = ci.getRotation
        end
        ci._nexara_hooked = true
        CameraHooks.origGetRotation = ci._nexara_orig_rot
        ci.getRotation = function(...)
            if Window and Window.Visible then
                return Vector2.zero
            end
            if type(ci._nexara_orig_rot) == "function" then
                return ci._nexara_orig_rot(...)
            end
            return Vector2.zero
        end
    end
    if UpdateMouseUnlockBinding then
        task.defer(UpdateMouseUnlockBinding)
    end
end)
end)
SetupPlayerGuiModal()
function SanitizeCamera()
    pcall(function()
        if IsInLobby() then
            if LocalPlayer.CameraMode == Enum.CameraMode.LockFirstPerson or LocalPlayer.CameraMaxZoomDistance < 10 then
                LocalPlayer.CameraMode = Enum.CameraMode.Classic
                LocalPlayer.CameraMinZoomDistance = 0.5
                LocalPlayer.CameraMaxZoomDistance = 25
                LocalPlayer.DevCameraOcclusionMode = Enum.DevCameraOcclusionMode.Zoom
            end
        else
            local char = LocalPlayer.Character
            if char then
                if char:FindFirstChild("SmoothCamera") or char:FindFirstChild("Lookscript") then
                    if LocalPlayer.CameraMinZoomDistance > 1 or LocalPlayer.CameraMaxZoomDistance < 20 then
                        LocalPlayer.CameraMinZoomDistance = 0.5
                        LocalPlayer.CameraMaxZoomDistance = 30
                    end
                elseif char:FindFirstChild("Lookscriptkiller") then
                    if LocalPlayer.CameraMinZoomDistance > 0.5 or LocalPlayer.CameraMaxZoomDistance > 0.5 or LocalPlayer.CameraMode ~= Enum.CameraMode.LockFirstPerson then
                        LocalPlayer.CameraMinZoomDistance = 0.5
                        LocalPlayer.CameraMaxZoomDistance = 0.5
                        LocalPlayer.CameraMode = Enum.CameraMode.LockFirstPerson
                    end
                end
            end
        end
    end)
end
task.defer(SanitizeCamera)
local origSetVisible = Window.SetVisible
function Window:SetVisible(state, instant)
    origSetVisible(self, state, instant)
    task.defer(function()
        local isMob = (Config and Config.PlatformMode == "Mobile") or (_G.Nexara_IsMobileDevice and _G.Nexara_IsMobileDevice() == true)
        local showModal = (not isMob) and (Window.Visible == true)
        if modalUnlockBtn and modalUnlockBtn.Parent then
            modalUnlockBtn.Modal = showModal
            modalUnlockBtn.Visible = showModal
            modalUnlockBtn.Active = showModal
        end
        if CameraHooks.modalGui then CameraHooks.modalGui.Enabled = showModal end
        if CameraHooks.modalBtn then
            CameraHooks.modalBtn.Modal = showModal
            CameraHooks.modalBtn.Visible = showModal
            CameraHooks.modalBtn.Active = showModal
        end
        if UpdateMouseUnlockBinding then
            UpdateMouseUnlockBinding()
        end
    end)
end
if Window.MainFrame then
    table.insert(ScriptConnections, Window.MainFrame:GetPropertyChangedSignal("Visible"):Connect(function()
        local isMob = (Config and Config.PlatformMode == "Mobile") or (_G.Nexara_IsMobileDevice and _G.Nexara_IsMobileDevice() == true)
        local isVis = Window.MainFrame.Visible
        local showModal = (not isMob) and isVis
        if modalUnlockBtn and modalUnlockBtn.Parent then
            modalUnlockBtn.Modal = showModal
            modalUnlockBtn.Visible = showModal
            modalUnlockBtn.Active = showModal
        end
        if CameraHooks.modalGui then CameraHooks.modalGui.Enabled = showModal end
        if CameraHooks.modalBtn then
            CameraHooks.modalBtn.Modal = showModal
            CameraHooks.modalBtn.Visible = showModal
            CameraHooks.modalBtn.Active = showModal
        end
        if showModal then
            CameraHooks.SyncMenuCursorState(true)
        end
    end))
end
Nexara.Notify({ Title = "Violence District", Content = "Loaded V 1.0.4-Odi19adbeta! Press [RightControl] to toggle.", Duration = 4 })
local KnownKillerPerks = {}
for _, v in ipairs({
    "Predator","Eternal Torment","Play With Your Food","Terror Spread","Sloppy Mess","Resentment Clinger",
    "Echo Location","Enhanced Senses","Next in Line","Excitement","Brutal Strength","Offscreen Scare",
    "Piercing Reverie","Blood Between Worlds","Echo Of The Void","Sustenance","Foundation Staff","Desire For The Living",
    "Corrupted Path","Abyssal Covenant","Shadow Trace","Hard Swing","Combo Streak","Crackdown",
    "Deep Wound","All Seeing Eye","Touch Of Death","Murderous Acrobatics","Exposure Therapy","Eyes Of Hell",
    "Stage Fright","Trade Off","Containment","King's Scourge","Split The Pain","Bloodhound","Rotten Stench",
    "Cold Blooded","Diminishing Returns","Dread Harvest","Silent Shadow","Surge of Power","Veiled Corruption","Visceral Drive"
}) do KnownKillerPerks[v:lower()] = v end
local KnownSurvivorPerks = {}
for _, v in ipairs({
    "Time To Grow Up","Pacifist","Nobody Left Behind","Great Collapse","We're Stronger Together","Left Behind",
    "Grab My Hand","On My Own","High Karma","Snake Step","Heads Up","Group Project",
    "Enhanced Touch","Intense Workout","Call Me Back","Expensive Decor","Perfect Landing","Iron Tranquility",
    "Second Wind","Desperate","Born in Blood","Last Stand","Against All Odds","Flowstate",
    "Absolute Confidence","Hearing Aid","On Screen Fear","Eyes of Heaven","Quick Recovery","Built Different",
    "Familiar Soul","Perfectionist Planning","Debut Showcase","Ambitious Medic","No Pain No Gain","Flawless Execution",
    "Partners In Crime","Visual Learner","Abrasive","Bounce Back","Break Free","Carpenter","Evasive Manoeuvre","Hyperactive","No Way Back","Perseverance"
}) do KnownSurvivorPerks[v:lower()] = v end
local KnownSurvivorPerksNormalized = {}
for k, v in pairs(KnownSurvivorPerks) do
    KnownSurvivorPerksNormalized[k:gsub("%s+", ""):gsub("[^%a]", "")] = v
end
local KnownKillerPerksNormalized = {}
for k, v in pairs(KnownKillerPerks) do
    KnownKillerPerksNormalized[k:gsub("%s+", ""):gsub("[^%a]", "")] = v
end
local function SyncGamePerksDatabase()
    pcall(function()
        local rs = game:GetService("ReplicatedStorage")
        if rs:FindFirstChild("Perks") then
            for _, c in ipairs(rs.Perks:GetChildren()) do
                local name = c.Name
                if name ~= "PackageLink" then
                    local clean = name:lower():gsub("%s+", ""):gsub("[^%a]", "")
                    KnownSurvivorPerks[name:lower()] = name
                    KnownSurvivorPerksNormalized[clean] = name
                end
            end
        end
        if rs:FindFirstChild("Killers") then
            for _, k in ipairs(rs.Killers:GetChildren()) do
                local kp = k:FindFirstChild("Perks")
                if kp then
                    for _, p in ipairs(kp:GetChildren()) do
                        local name = p.Name
                        if name ~= "PackageLink" then
                            local clean = name:lower():gsub("%s+", ""):gsub("[^%a]", "")
                            KnownKillerPerks[name:lower()] = name
                            KnownKillerPerksNormalized[clean] = name
                        end
                    end
                end
            end
        end
    end)
end
task.spawn(SyncGamePerksDatabase)
local IgnoredAttributes = {}
for w in ("vaultspeed speedboost repairboost healboost healnerf skillcheckfrequency skillcheckspeed bleedboost unhookspeed breakspeed iframes knocked isrunning hookcount hookedprogress ischasing chasemusic suspense suspenseradius terrorradius speed swift spearmode spears bloodlust special overridelookscript chasetargetuserid isvaulting vaultending issliding isdroppingpallet isrepairing ishealing isunhooking isexiting crouching disabled movementlocked sprinting aiming parry untargettable supresshitanim tokens remainingcarrytime visuallearnerbonus visual_learner_bonus anticamp anticampcharge itemsdata itemsdataloaded itemskinsdataloaded skinsdataloaded emotesdataloaded killersdataloaded perksdataloaded initdone selectedkiller equippeditem level exp expinround xpboostremaining moneyinround gears screws candy ornaments pingdisplay runtoggle crouchtoggle clickhold hairtoggled familyfriendly touchsense epilepsymode filmgrain musicvolume envvolume emotevolume heartbeat heartbeatcolor killeraura survaura genaura spikeaura leveraura bloodpoolscolor displayvip allowkiller killerchance killerend spectate isspectating platform region privateserverowner karma absoluteconfidence carpenterrecoveryprogress carpenterrecovering"):gmatch("%S+") do
    IgnoredAttributes[w] = true
end
local StatusToPerkMap = {
    winded = "Quick Recovery",
    strongertogether = "We're Stronger Together",
    karma = "High Karma",
    endurance = "Second Wind",
    finessevault = "Flowstate",
    excitment = "Excitement",
    kings_scourge = "King's Scourge",
    kingscourge = "King's Scourge",
    perfectionist = "Perfectionist Planning",
}
for k, v in pairs(KnownSurvivorPerksNormalized) do StatusToPerkMap[k] = v end
for k, v in pairs(KnownKillerPerksNormalized) do StatusToPerkMap[k] = v end
local LastPerkScanTime = {}
local PERK_DISK_CACHE_FILE = "Nexara_PerkCache.json"
local function LoadPerkDiskCache()
    if isfile and isfile(PERK_DISK_CACHE_FILE) then
        pcall(function()
            local raw = readfile(PERK_DISK_CACHE_FILE)
            local data = game:GetService("HttpService"):JSONDecode(raw)
            if type(data) == "table" then
                for k, v in pairs(data) do
                    local tNum = tonumber(k)
                    if tNum then PersistentPerksCache[tNum] = v end
                    PersistentPerksCache[k] = v
                end
            end
        end)
    end
end
pcall(LoadPerkDiskCache)
local function SavePerkDiskCache()
    if writefile then
        pcall(function()
            local out = {}
            for k, v in pairs(PersistentPerksCache) do
                if type(v) == "table" and #v > 0 then
                    out[tostring(k)] = v
                end
            end
            writefile(PERK_DISK_CACHE_FILE, game:GetService("HttpService"):JSONEncode(out))
        end)
    end
end
local function GetCachedPerks(player)
    if not player then return nil end
    local isPlr = typeof(player) == "Instance" and player:IsA("Player")
    local uid = isPlr and player.UserId or tonumber(player)
    local pName = typeof(player) == "Instance" and player.Name or tostring(player)
    local c = PersistentPerksCache[player] or (uid and PersistentPerksCache[uid]) or (pName and PersistentPerksCache[pName])
    if c and #c > 0 then return c end
    return nil
end
local function SetCachedPerks(player, list)
    if not player or not list or #list == 0 then return end
    PersistentPerksCache[player] = list
    local saved = false
    if typeof(player) == "Instance" then
        local pAny = player
        local pUid = (typeof(player) == "Instance" and player:IsA("Player")) and pAny.UserId or nil
        if pUid and pUid > 0 then
            PersistentPerksCache[pUid] = list
            saved = true
        end
        if player.Name and player.Name ~= "" then
            PersistentPerksCache[player.Name] = list
            saved = true
        end
    elseif tonumber(player) then
        PersistentPerksCache[tonumber(player)] = list
        PersistentPerksCache[tostring(player)] = list
        saved = true
    elseif type(player) == "string" then
        PersistentPerksCache[player] = list
        saved = true
    end
    if saved then
        SavePerkDiskCache()
    end
end
local syncResultsToken = 0
local function SyncMatchResultsPerks()
    pcall(function()
        local rs = game:GetService("ReplicatedStorage")
        local mr = rs:FindFirstChild("MatchResults")
        if not mr then return end
        local children = mr:GetChildren()
        if #children == 0 then return end
        local http = game:GetService("HttpService")
        for _, child in ipairs(children) do
            local uid = tonumber(child:GetAttribute("UserId")) or tonumber(child.Name)
            local uName = child:GetAttribute("Username") or child:GetAttribute("DisplayName") or child.Name
            local rawPerks = child:GetAttribute("Perks")
            if rawPerks and type(rawPerks) == "string" and rawPerks ~= "" then
                local ok, decoded = pcall(http.JSONDecode, http, rawPerks)
                if ok and type(decoded) == "table" then
                    local list = {}
                    local plr = (uid and Players:GetPlayerByUserId(uid)) or (uName and Players:FindFirstChild(uName))
                    local tierTarget = plr or uid or uName
                    PlayerPerkTiers[tierTarget] = PlayerPerkTiers[tierTarget] or {}
                    if uid then PlayerPerkTiers[uid] = PlayerPerkTiers[tierTarget] end
                    for _, entry in ipairs(decoded) do
                        if type(entry) == "table" and type(entry.name) == "string" and entry.name ~= "" then
                            local clean = entry.name:lower():gsub("%s+", ""):gsub("[^%a]", "")
                            local mapped = StatusToPerkMap[clean] or (KnownSurvivorPerksNormalized and KnownSurvivorPerksNormalized[clean]) or (KnownKillerPerksNormalized and KnownKillerPerksNormalized[clean]) or entry.name
                            if mapped and mapped ~= "" and not table.find(list, mapped) and #list < 3 then
                                table.insert(list, mapped)
                                local tLevel = tonumber(entry.level or entry.tier) or 3
                                PlayerPerkTiers[tierTarget][mapped] = tLevel
                                if plr then
                                    PlayerPerkTiers[plr] = PlayerPerkTiers[plr] or {}
                                    PlayerPerkTiers[plr][mapped] = tLevel
                                end
                            end
                        end
                    end
                    if #list > 0 then
                        if plr then SetCachedPerks(plr, list) end
                        if uid then SetCachedPerks(uid, list) end
                        if uName then SetCachedPerks(uName, list) end
                    end
                end
            end
        end
    end)
end
local function ScheduleSyncMatchResultsPerks()
    syncResultsToken = syncResultsToken + 1
    local myTok = syncResultsToken
    task.delay(0.15, function()
        if myTok == syncResultsToken then
            SyncMatchResultsPerks()
        end
    end)
end
local matchResultsConns = {}
local function clearMatchResultsConns()
    for _, c in ipairs(matchResultsConns) do
        pcall(_P.X, c)
    end
    table.clear(matchResultsConns)
end
local function HookMatchResultsFolder(mr)
    clearMatchResultsConns()
    if not mr then return end
    SyncMatchResultsPerks()
    local function watchChild(child)
        ScheduleSyncMatchResultsPerks()
        table.insert(matchResultsConns, child.AttributeChanged:Connect(function()
            if ScriptRunning then ScheduleSyncMatchResultsPerks() end
        end))
    end
    for _, c in ipairs(mr:GetChildren()) do
        watchChild(c)
    end
    table.insert(matchResultsConns, mr.ChildAdded:Connect(watchChild))
    table.insert(matchResultsConns, mr:GetAttributeChangedSignal("Ready"):Connect(function()
        if ScriptRunning then ScheduleSyncMatchResultsPerks() end
    end))
end
task.spawn(function()
    local rs = game:GetService("ReplicatedStorage")
    local mr = rs:WaitForChild("MatchResults", 15)
    if mr then
        HookMatchResultsFolder(mr)
    end
    table.insert(ScriptConnections, rs.ChildAdded:Connect(function(child)
        if child.Name == "MatchResults" then
            HookMatchResultsFolder(child)
        end
    end))
end)
local LastLocalPerkKey, LastLocalPerkClock, LastLocalPerkSnapshot = nil, 0, nil
local LastLivePerkSnapshot = {}
GetPlayerPerks = function(player)
    local perks = {}
    if not player then return perks end
    local isK = IsKiller(player)
    local targetNorm = isK and KnownKillerPerksNormalized or KnownSurvivorPerksNormalized
    local otherNorm = isK and KnownSurvivorPerksNormalized or KnownKillerPerksNormalized
    local function matchPerkName(rawName)
        if not rawName then return nil end
        local str = tostring(rawName):lower()
        str = str:gsub("^script:", ""):gsub("^localscript:", "")
        str = str:gsub("^perk%d*[_%s]*", ""):gsub("^slot%d*[_%s]*", ""):gsub("^p%d*[_%s]*", "")
        str = str:gsub("[_%s]*tier[%s%d]*$", ""):gsub("[_%s]*t%d+$", ""):gsub("[_%s]*lvl[%s%d]*$", ""):gsub("[_%s]*active$", ""):gsub("[_%s]*cooldown$", ""):gsub("[_%s]*cd$", ""):gsub("[_%s]*proc$", ""):gsub("%d+$", "")
        local clean = str:gsub("%s+", ""):gsub("[^%a]", "")
        if #clean < 3 or IgnoredAttributes[clean] then return nil end
        if StatusToPerkMap[clean] then return StatusToPerkMap[clean] end
        if targetNorm and targetNorm[clean] then return targetNorm[clean] end
        if otherNorm and otherNorm[clean] then return otherNorm[clean] end
        if targetNorm then
            for k, v in pairs(targetNorm) do
                if clean == k or (clean:find(k, 1, true) and #k >= 6) or (#clean >= 6 and k:find(clean, 1, true)) then
                    return v
                end
            end
        end
        if otherNorm then
            for k, v in pairs(otherNorm) do
                if clean == k or (clean:find(k, 1, true) and #k >= 6) or (#clean >= 6 and k:find(clean, 1, true)) then
                    return v
                end
            end
        end
        return nil
    end
    local function addPerk(rawPerk, defaultTier)
        if not rawPerk or #perks >= 3 then return end
        local pName = nil
        local pTier = defaultTier or 3
        if type(rawPerk) == "table" then
            pName = rawPerk.name or rawPerk.Name or rawPerk.perk or rawPerk.Perk or rawPerk.perkName or rawPerk.PerkName or rawPerk.id or rawPerk.ID or rawPerk[1]
            pTier = rawPerk.tier or rawPerk.Tier or rawPerk.level or rawPerk.Level or rawPerk.lvl or rawPerk.Lvl or rawPerk[2] or pTier
        elseif type(rawPerk) == "string" then
            pName = rawPerk
        end
        if pName and type(pName) == "string" and pName ~= "" and pName ~= "---" and pName ~= "None" then
            local clean = pName:lower():gsub("%s+", ""):gsub("[^%a]", "")
            if not IgnoredAttributes[clean] then
                local mapped = matchPerkName(pName) or (targetNorm and targetNorm[clean]) or (otherNorm and otherNorm[clean])
                if mapped and mapped ~= "" then
                    local cleanMapped = mapped:lower():gsub("%s+", ""):gsub("[^%a]", "")
                    if not IgnoredAttributes[cleanMapped] and not table.find(perks, mapped) and #perks < 3 then
                        table.insert(perks, mapped)
                        PlayerPerkTiers[player] = PlayerPerkTiers[player] or {}
                        PlayerPerkTiers[player][mapped] = tonumber(pTier) or 3
                    end
                end
            end
        end
    end
    local function collectRoleCached()
        local cachedExisting = GetCachedPerks(player)
        local out = {}
        if not cachedExisting then return out end
        for _, cp in ipairs(cachedExisting) do
            local cpClean = cp:lower():gsub("%s+", ""):gsub("[^%a]", "")
            if not IgnoredAttributes[cpClean] and not cp:find("^%[Active Perk") then
                local isKnownKiller = KnownKillerPerksNormalized and KnownKillerPerksNormalized[cpClean] ~= nil
                local isKnownSurvivor = KnownSurvivorPerksNormalized and KnownSurvivorPerksNormalized[cpClean] ~= nil
                local keep = not ((isK and isKnownSurvivor and not isKnownKiller) or (not isK and isKnownKiller and not isKnownSurvivor))
                if keep and not table.find(out, cp) and #out < 3 then
                    table.insert(out, cp)
                end
            end
        end
        return out
    end
    local now = os.clock()
    local rs = game:GetService("ReplicatedStorage")
    local rem = rs:FindFirstChild("Remotes")

    local mrFolder = rs:FindFirstChild("MatchResults")
    local mrEntry = mrFolder and (mrFolder:FindFirstChild(tostring(player.UserId)) or mrFolder:FindFirstChild(player.Name))
    if mrEntry then
        local rawMrPerks = mrEntry:GetAttribute("Perks")
        if type(rawMrPerks) == "string" and rawMrPerks ~= "" then
            local okMr, decMr = pcall(function() return game:GetService("HttpService"):JSONDecode(rawMrPerks) end)
            if okMr and type(decMr) == "table" then
                for _, entry in ipairs(decMr) do
                    if #perks >= 3 then break end
                    local rawN = (type(entry) == "table" and (entry.name or entry.Name)) or (type(entry) == "string" and entry) or nil
                    local rawL = (type(entry) == "table" and tonumber(entry.level or entry.tier)) or 3
                    if type(rawN) == "string" and rawN ~= "" then
                        local beforeN = #perks
                        addPerk(rawN, rawL)
                        if #perks == beforeN and not table.find(perks, rawN) and #perks < 3 then
                            table.insert(perks, rawN)
                            PlayerPerkTiers[player] = PlayerPerkTiers[player] or {}
                            PlayerPerkTiers[player][rawN] = rawL
                        end
                    end
                end
                if #perks > 0 then
                    LastLivePerkSnapshot[player] = perks
                    SetCachedPerks(player, perks)
                    if player == LocalPlayer then
                        local kType = player:GetAttribute("SelectedKiller") or "Veil"
                        LastLocalPerkKey = isK and ("K_" .. tostring(kType)) or "S"
                        LastLocalPerkClock = now
                        LastLocalPerkSnapshot = perks
                    end
                    return perks
                end
            end
        end
    end
    if player == LocalPlayer then
        local kType = player:GetAttribute("SelectedKiller") or "Veil"
        local roleKey = isK and ("K_" .. tostring(kType)) or "S"
        if LastLocalPerkKey == roleKey and (now - LastLocalPerkClock) < 2.5 and LastLocalPerkSnapshot then
            return LastLocalPerkSnapshot
        end
        local remTarget
        if isK then
            local sk = rem and rem:FindFirstChild("ShopKillers")
            remTarget = sk and sk:FindFirstChild("GetEquippedKillerPerks")
        else
            local shop = rem and rem:FindFirstChild("Shop")
            remTarget = shop and shop:FindFirstChild("GetEquippedPerks")
        end
        if not IS_SAFE_EXEC_MODE and remTarget and not IsInLobby() and not Nexara._localPerkFetching and (Nexara._localPerkFetchKey ~= roleKey or (now - (Nexara._localPerkFetchClock or 0)) >= 30.0) then
            Nexara._localPerkFetchKey = roleKey
            Nexara._localPerkFetchClock = now
            Nexara._localPerkFetching = true
            task.spawn(function()
                pcall(function()
                    local res = isK and remTarget:InvokeServer(kType) or remTarget:InvokeServer()
                    if type(res) == "table" then
                        for i = 1, 3 do
                            if res[i] then addPerk(res[i]) end
                        end
                        for _, slot in ipairs({"perk1", "perk2", "perk3", "Slot1", "Slot2", "Slot3", "Perk1", "Perk2", "Perk3", "1", "2", "3"}) do
                            if res[slot] then addPerk(res[slot]) end
                        end
                        for _, val in pairs(res) do
                            addPerk(val)
                        end
                        if #perks > 0 then
                            LastLocalPerkKey = roleKey
                            LastLocalPerkClock = os.clock()
                            LastLocalPerkSnapshot = perks
                            PersistentPerksCache[player] = perks
                        end
                    end
                end)
                Nexara._localPerkFetching = false
            end)
        end
        if not isK and player:FindFirstChild("PlayerGui") then
            local sp = player.PlayerGui:FindFirstChild("SurvivorPerks")
            local pFolder = sp and (sp:FindFirstChild("Perks") or sp:FindFirstChild("Perkspc"))
            if pFolder then
                for _, c in ipairs(pFolder:GetChildren()) do
                    if c:IsA("ImageLabel") and c.Name ~= "cdviz" and c.Name ~= "bg" and not c.Name:find("UI") then
                        local mapped = matchPerkName(c.Name)
                        if mapped then addPerk(mapped) end
                    end
                end
            end
        end
        if #perks > 0 then
            LastLocalPerkKey = roleKey
            LastLocalPerkClock = now
            LastLocalPerkSnapshot = perks
            PersistentPerksCache[player] = perks
            return perks
        end
    end
    if player ~= LocalPlayer and (IsInLobby() or IsPlayerInLobby(player)) then
        return collectRoleCached()
    end
    if LastPerkScanTime[player] and (now - LastPerkScanTime[player] < 1.5) and LastLivePerkSnapshot[player] then
        return LastLivePerkSnapshot[player]
    end
    LastPerkScanTime[player] = now
    local char = player.Character
    for _, slotKey in ipairs({"perk1", "perk2", "perk3", "Slot1", "Slot2", "Slot3", "Perk1", "Perk2", "Perk3", "p1", "p2", "p3"}) do
        if #perks >= 3 then break end
        local val = player:GetAttribute(slotKey) or (char and char:GetAttribute(slotKey))
        if val and type(val) == "string" and val ~= "" and val ~= "None" then
            local mapped = matchPerkName(val)
            if mapped then addPerk(mapped) end
        end
    end
    if char then
        for _, c in ipairs(char:GetChildren()) do
            if #perks >= 3 then break end
            local cleanC = c.Name:lower():gsub("%s+", ""):gsub("[^%a]", "")
            if not IgnoredAttributes[cleanC] then
                local mapped = matchPerkName(c.Name)
                if mapped then
                    local t = tonumber(c.Name:match("(%d+)$")) or (c:IsA("ValueBase") and tonumber(c.Value)) or 3
                    addPerk(mapped, t)
                elseif c:IsA("ValueBase") and c.Value and c.Value ~= false and c.Value ~= 0 and c.Value ~= "" then
                    local vClean = tostring(c.Value):lower():gsub("%s+", ""):gsub("[^%a]", "")
                    if not IgnoredAttributes[vClean] then
                        local vMapped = matchPerkName(tostring(c.Value))
                        if vMapped then addPerk(vMapped, 3) end
                    end
                end
            end
        end
    end
    local bp = player:FindFirstChild("Backpack")
    if bp then
        for _, c in ipairs(bp:GetChildren()) do
            if #perks >= 3 then break end
            local cleanC = c.Name:lower():gsub("%s+", ""):gsub("[^%a]", "")
            if not IgnoredAttributes[cleanC] then
                local t = tonumber(c.Name:match("(%d+)$")) or (c:IsA("ValueBase") and tonumber(c.Value)) or 3
                local mapped = matchPerkName(c.Name)
                if mapped then
                    addPerk(mapped, t)
                elseif c:IsA("ValueBase") and c.Value and c.Value ~= false and c.Value ~= 0 and c.Value ~= "" then
                    local vClean = tostring(c.Value):lower():gsub("%s+", ""):gsub("[^%a]", "")
                    if not IgnoredAttributes[vClean] then
                        local vMapped = matchPerkName(tostring(c.Value))
                        if vMapped then addPerk(vMapped, t) end
                    end
                end
            end
        end
    end
    local function scanDirectAttrs(inst)
        if not inst then return end
        local attrs = nil
        pcall(function() attrs = inst:GetAttributes() end)
        if not attrs then return end
        for attrName, attrVal in pairs(attrs) do
            if #perks >= 3 then break end
            if attrVal ~= nil and attrVal ~= false and attrVal ~= 0 and attrVal ~= "" and attrVal ~= "None" and attrVal ~= "false" then
                local cleanName = tostring(attrName):lower():gsub("%s+", ""):gsub("[^%a]", "")
                if cleanName == "nopainnogain" and (attrVal == true or attrVal == 1 or attrVal == "true") then
                    addPerk("No Pain No Gain", 3)
                elseif cleanName == "flowstate" or cleanName == "finessevault" then
                    addPerk("Flowstate", 3)
                elseif cleanName == "carpenterrecoveryprogress" or cleanName == "carpenterrecovering" then
                    addPerk("Carpenter", 3)
                elseif cleanName == "karma" or cleanName == "highkarma" then
                    addPerk("High Karma", 3)
                elseif cleanName == "absoluteconfidence" then
                    addPerk("Absolute Confidence", 3)
                elseif cleanName:find("snakestep") then
                    addPerk("Snake Step", 3)
                elseif cleanName == "winded" then
                    addPerk("Quick Recovery", 3)
                elseif cleanName == "endurance" then
                    addPerk("Second Wind", 3)
                elseif cleanName == "perfectionist" or cleanName == "perfectionistplanning" then
                    addPerk("Perfectionist Planning", 3)
                elseif cleanName == "expensivedecor" then
                    addPerk("Expensive Decor", 3)
                elseif cleanName == "perseverance" then
                    addPerk("Perseverance", 3)
                elseif cleanName == "breakfree" then
                    addPerk("Break Free", 3)
                elseif cleanName == "hearingaid" then
                    addPerk("Hearing Aid", 3)
                elseif cleanName == "groupproject" then
                    addPerk("Group Project", 3)
                elseif cleanName == "headsup" then
                    addPerk("Heads Up", 3)
                elseif cleanName == "perfectlanding" then
                    addPerk("Perfect Landing", 3)
                elseif cleanName == "strongertogether" then
                    addPerk("We're Stronger Together", 3)
                elseif cleanName == "kings_scourge" or cleanName == "kingscourge" then
                    addPerk("King's Scourge", 3)
                elseif cleanName == "silentshadow" or cleanName == "silent_shadow" then
                    addPerk("Silent Shadow", 3)
                elseif cleanName == "corruptedpath" or cleanName == "corrupted_path" then
                    addPerk("Corrupted Path", 3)
                elseif cleanName == "predator" then
                    addPerk("Predator", 3)
                elseif cleanName == "blindingreverie" or cleanName == "piercingreverie" then
                    addPerk("Piercing Reverie", 3)
                elseif cleanName == "containment" then
                    addPerk("Containment", 3)
                elseif cleanName == "nightscourge" or cleanName == "night_scourge" then
                    addPerk("Night Scourge", 3)
                elseif not IgnoredAttributes[cleanName] then
                    local mappedKey = matchPerkName(attrName)
                    if mappedKey then
                        local t = (type(attrVal) == "number" and attrVal >= 1 and attrVal <= 3) and attrVal or 3
                        addPerk(mappedKey, t)
                    end
                end
                if type(attrVal) == "string" and attrVal ~= "" and attrVal ~= "None" then
                    local cleanVal = attrVal:lower():gsub("%s+", ""):gsub("[^%a]", "")
                    if not IgnoredAttributes[cleanVal] then
                        local mappedVal = matchPerkName(attrVal)
                        if mappedVal then
                            addPerk(mappedVal, 3)
                        end
                    end
                end
            end
        end
    end
    scanDirectAttrs(char)
    scanDirectAttrs(player)
    local pFolders = {
        player:FindFirstChild("Perks"),
        player:FindFirstChild("EquippedPerks"),
        player:FindFirstChild("SelectedPerks"),
        char and char:FindFirstChild("Perks"),
        char and char:FindFirstChild("EquippedPerks"),
    }
    for _, f in ipairs(pFolders) do
        if f then
            for _, c in ipairs(f:GetChildren()) do
                if #perks >= 3 then break end
                local cleanC = c.Name:lower():gsub("%s+", ""):gsub("[^%a]", "")
                if not IgnoredAttributes[cleanC] then
                    local mapped = matchPerkName(c.Name)
                    local t = c:IsA("ValueBase") and tonumber(c.Value) or 3
                    if mapped then
                        addPerk(mapped, t)
                    elseif c:IsA("ValueBase") and c.Value and c.Value ~= false and c.Value ~= 0 and c.Value ~= "" then
                        local vClean = tostring(c.Value):lower():gsub("%s+", ""):gsub("[^%a]", "")
                        if not IgnoredAttributes[vClean] then
                            local vMapped = matchPerkName(tostring(c.Value))
                            if vMapped then addPerk(vMapped, 3) end
                        end
                    end
                end
            end
        end
    end
    local pData = ReplicatedStorage:FindFirstChild(player.Name) or (ReplicatedStorage:FindFirstChild("PlayerData") and ReplicatedStorage.PlayerData:FindFirstChild(player.Name)) or (ReplicatedStorage:FindFirstChild("Players") and ReplicatedStorage.Players:FindFirstChild(player.Name))
    if pData then
        local pf = pData:FindFirstChild("Perks") or pData:FindFirstChild("EquippedPerks")
        if pf then
            for _, c in ipairs(pf:GetChildren()) do
                if #perks >= 3 then break end
                local cleanC = c.Name:lower():gsub("%s+", ""):gsub("[^%a]", "")
                if not IgnoredAttributes[cleanC] then
                    local mapped = matchPerkName(c.Name) or (c:IsA("ValueBase") and matchPerkName(tostring(c.Value)))
                    if mapped then addPerk(mapped) end
                end
            end
        end
    end
    if #perks < 3 then
        for _, cp in ipairs(collectRoleCached()) do
            if #perks >= 3 then break end
            local tier = (PlayerPerkTiers[player] and PlayerPerkTiers[player][cp])
                or (player.UserId and PlayerPerkTiers[player.UserId] and PlayerPerkTiers[player.UserId][cp])
                or 3
            addPerk(cp, tier)
        end
    end
    LastLivePerkSnapshot[player] = perks
    if #perks > 0 then
        SetCachedPerks(player, perks)
    end
    return perks
end
table.insert(ScriptConnections, Players.PlayerRemoving:Connect(function(leavingPlr)
    if leavingPlr == CurrentKillerPlayer then CurrentKillerPlayer = nil end
    PersistentPerksCache[leavingPlr] = nil
    PlayerPerkTiers[leavingPlr] = nil
    LastLivePerkSnapshot[leavingPlr] = nil
    if cachedRosterRows[leavingPlr] then
        pcall(function() cachedRosterRows[leavingPlr].Card:Destroy() end)
        cachedRosterRows[leavingPlr] = nil
    end
end))
function GetPlayerSkillInfo(player)
    if not player or not player.Character then return nil end
    if IsPlayerDead(player) then return nil end
    local char = player.Character
    if IsKiller(player) then
        PlayerItemCache[player] = nil
        local rawK = (char and char:GetAttribute("MorphedKiller")) or (char and char:GetAttribute("SelectedKiller")) or player:GetAttribute("SelectedKiller") or "Killer"
        local normK = tostring(rawK):lower():gsub("^the%s+", ""):gsub("%s+", "")
        local kName = "Killer"
        if normK:find("veil", 1, true) then
            kName = "Veil"
        elseif normK:find("cure", 1, true) or normK:find("plague", 1, true) then
            kName = "Cure"
        elseif normK:find("stalker", 1, true) or normK:find("myers", 1, true) then
            kName = "Stalker"
        elseif normK:find("hidden", 1, true) then
            kName = "Hidden"
        elseif normK:find("slasher", 1, true) or normK:find("jason", 1, true) then
            kName = "Slasher"
        elseif normK:find("abyss", 1, true) then
            kName = "Abysswalker"
        elseif normK:find("masked", 1, true) then
            kName = "Masked"
        elseif normK:find("butcher", 1, true) or normK:find("trapper", 1, true) then
            kName = "Butcher"
        elseif normK:find("legion", 1, true) or normK:find("killer", 1, true) then
            kName = "Killer"
        elseif tostring(rawK) ~= "" and normK ~= "nil" and normK ~= "none" then
            kName = tostring(rawK)
        end
        if char and kName == "Killer" then
            if char:FindFirstChild("spearmanager") or char:FindFirstChild("Spear1") or char:FindFirstChild("Spear2") or char:GetAttribute("spearmode") ~= nil then
                kName = "Veil"
            elseif char:FindFirstChild("Flask") or char:FindFirstChild("Curetool") or char:GetAttribute("corpsecharge") ~= nil or char:GetAttribute("prepareflask") ~= nil then
                kName = "Cure"
            elseif char:GetAttribute("StalkerStage2Remaining") ~= nil or char:GetAttribute("Stage") ~= nil or char:GetAttribute("StalkStage") ~= nil or char:GetAttribute("Stalker") == true or char:FindFirstChild("Chainsaw") or char:FindFirstChild("Stalker") then
                kName = "Stalker"
            elseif char:FindFirstChild("Knide") or char:GetAttribute("preparem2") ~= nil or char:GetAttribute("invisible") ~= nil then
                kName = "Hidden"
            elseif char:FindFirstChild("Katana") or char:FindFirstChild("Sword") or char:FindFirstChild("pamela") or char:GetAttribute("Pursuit") ~= nil or char:GetAttribute("LakeMist") ~= nil then
                kName = "Slasher"
            elseif char:FindFirstChild("Abysswalker") or char:FindFirstChild("Wave") or char:GetAttribute("corrupt") ~= nil then
                kName = "Abysswalker"
            elseif char:GetAttribute("Mask") ~= nil or char:GetAttribute("MaskExpired") ~= nil or char:GetAttribute("Masked") == true then
                kName = "Masked"
            elseif char:FindFirstChild("Beartrap") or char:FindFirstChild("BearTrap") or char:GetAttribute("Butcher") == true or char:GetAttribute("PlacingTrap") ~= nil or char:GetAttribute("ChainLatched") ~= nil or char:GetAttribute("ChainThrowUntil") ~= nil or char:GetAttribute("ChainMove1CD") ~= nil or char:GetAttribute("Beartraps") ~= nil then
                kName = "Butcher"
            end
        end
        local skillEntries = {}
        local hudSkills = {}
        local extras = {}
        local isHiddenInvis = false
        local frenzyFatigue = false
        local now = os.clock()
        local function addHudSkill(nm, val, prog, st)
            table.insert(hudSkills, {
                Name = string.upper(nm),
                Val = tostring(val),
                Progress = math.clamp(prog or 0, 0, 1),
                State = st or "READY"
            })
        end
        if kName == "Cure" or char:FindFirstChild("Flask") or char:FindFirstChild("Curetool") then
            local flaskRem = math.max(0, CureFlaskCooldownEnd - now)
            local flaskCD = math.ceil(flaskRem)
            local flaskStatus = flaskCD > 0 and ("CD " .. flaskCD .. "s") or "Ready"
            if char:GetAttribute("prepareflask") then flaskStatus = "CHARGING!" end
            table.insert(skillEntries, "Plague Flask [" .. flaskStatus .. "]")
            if char:GetAttribute("prepareflask") then
                addHudSkill("FLASK", "CHARGE", 1, "ACTIVE")
            elseif flaskRem > 0 then
                addHudSkill("FLASK", string.format("%.1fs", flaskRem), flaskRem / 15, "CD")
            else
                addHudSkill("FLASK", "READY", 1, "READY")
            end
            local corpses = tonumber(char:GetAttribute("corpsecharge")) or 0
            local syringeStatus = tostring(corpses) .. "/4 Zombies"
            if char:GetAttribute("injecting") or char:GetAttribute("cureinject") then syringeStatus = "INJECTING" end
            table.insert(skillEntries, "Corpse Syringe [" .. syringeStatus .. "]")
            if char:GetAttribute("injecting") or char:GetAttribute("cureinject") then
                addHudSkill("SYRINGE", "INJECT", 1, "ACTIVE")
            elseif corpses >= 4 then
                addHudSkill("SYRINGE", "READY", 1, "READY")
            else
                addHudSkill("SYRINGE", tostring(corpses) .. "/4", corpses / 4, "LOCKED")
            end
        elseif kName == "Veil" or char:FindFirstChild("spearmanager") or char:FindFirstChild("Spear1") then
            local isAiming = char:GetAttribute("spearmode") == true
            local isHoldingThrow = false
            local isFullyCharged = false
            local hum = char:FindFirstChildOfClass("Humanoid")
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
                if not IsWarmupTrack(track) then
                    local aName = (track.Animation and track.Animation.Name or ""):lower()
                    local aId = (track.Animation and track.Animation.AnimationId or ""):lower()
                    if aId:find("138045669415653") or aId:find("137688077908355") or aName:find("spearlunge.*op") or aName:find("1op") or aName:find("2op") then
                        isFullyCharged = true
                        break
                    elseif aId:find("92098503722633") or aId:find("84093948968516") or aName:find("spearlunge") then
                        isHoldingThrow = true
                    end
                end
            end
            if not isFullyCharged then
                for _, spName in ipairs({"Spear1", "Spear2"}) do
                    local sp = char:FindFirstChild(spName)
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
            local spears = tonumber(char:GetAttribute("Spears"))
            if spears == nil then
                local spCount = 0
                if char:FindFirstChild("Spear1") then spCount = spCount + 1 end
                if char:FindFirstChild("Spear2") then spCount = spCount + 1 end
                spears = spCount > 0 and spCount or 2
            end
            if isFullyCharged then
                LastVeilWasCharged = true
            end
            local spearsNum = tonumber(spears) or 2
            local lastSpearsNum = tonumber(LastVeilSpears) or 2
            if spearsNum < lastSpearsNum then
                if (VeilSpearCooldownEnd - now) <= 0 then
                    VeilSpearCooldownEnd = now + 20
                end
                if LastVeilWasCharged or isFullyCharged then
                    VeilSpecialHits = 0
                    LastVeilWasCharged = false
                    LastVeilThrowAt = 0
                else
                    LastVeilThrowAt = now
                end
                LastVeilSpears = spearsNum
            elseif spearsNum > lastSpearsNum then
                LastVeilSpears = spearsNum
                if spearsNum < 2 then
                    VeilSpearCooldownEnd = now + 20
                else
                    VeilSpearCooldownEnd = 0
                end
            end
            if not isAiming and not isHoldingThrow and not isFullyCharged then
                LastVeilWasCharged = false
            end
            local spearRem = math.max(0, VeilSpearCooldownEnd - now)
            local spearCD = math.ceil(spearRem)
            local spearStatus = tostring(spears) .. "/2"
            if spears < 2 and spearCD > 0 then
                spearStatus = tostring(spears) .. "/2 (CD " .. spearCD .. "s)"
            else
                spearStatus = tostring(spears) .. "/2 Ready"
            end
            if isAiming then spearStatus = spearStatus .. " (Aiming)" end
            table.insert(skillEntries, "Spear [" .. spearStatus .. "]")
            if spears < 2 and spearRem > 0 then
                addHudSkill("SPEAR (" .. tostring(spears) .. "/2)", string.format("%.1fs", spearRem), spearRem / 20, (isAiming and spears > 0) and "ACTIVE" or "CD")
            elseif isAiming and spears > 0 then
                addHudSkill("SPEAR (" .. tostring(spears) .. "/2)", "AIMING", spearsNum / 2, "ACTIVE")
            else
                addHudSkill("SPEAR (" .. tostring(spears) .. "/2)", "READY", spearsNum / 2, "READY")
            end

            local spAttr = char:GetAttribute("special")
            local empAttr = char:GetAttribute("EmpoweredSpear")
            local attrHits = tonumber(char:GetAttribute("SpecialHits") or char:GetAttribute("SpearHits") or char:GetAttribute("specialHits") or char:GetAttribute("TTVHits"))
            local ttvReady = isFullyCharged or (spAttr == true) or (empAttr ~= nil and empAttr ~= false)
            if ttvReady then
                VeilSpecialHits = 2
            elseif attrHits ~= nil then
                VeilSpecialHits = math.clamp(math.floor(attrHits), 0, 2)
                if VeilSpecialHits >= 2 then ttvReady = true end
            elseif spAttr == false and VeilSpecialHits >= 2 then
                VeilSpecialHits = 0
            elseif spAttr == nil and VeilSpecialHits >= 2 then
                ttvReady = true
            end
            local ttvHits = ttvReady and 2 or math.clamp(VeilSpecialHits, 0, 1)
            local voidStatus = ttvReady and "Ready" or (tostring(ttvHits) .. "/2 Hits")
            if isFullyCharged then
                voidStatus = "CHARGED!"
            elseif isHoldingThrow and ttvReady then
                voidStatus = "Charging..."
            end
            table.insert(skillEntries, "Echo Void [" .. voidStatus .. "]")
            if isFullyCharged then
                addHudSkill("ECHO VOID", "CHARGED", 1, "ACTIVE")
            elseif isHoldingThrow and ttvReady then
                addHudSkill("ECHO VOID", "CHARGE", 0.5, "ACTIVE")
            elseif ttvReady then
                addHudSkill("ECHO VOID", "READY", 1, "READY")
            else
                addHudSkill("ECHO VOID", tostring(ttvHits) .. "/2", ttvHits / 2, "LOCKED")
            end
        elseif kName == "Hidden" then
            local root = char:FindFirstChild("HumanoidRootPart")
            local hum = char:FindFirstChildOfClass("Humanoid")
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
            local isLeapingAnim = false
            local isM2Anim = false
            for _, t in ipairs(tracks) do
                if not IsWarmupTrack(t) then
                    local aId = (t.Animation and t.Animation.AnimationId or ""):lower()
                    local aNm = (t.Animation and t.Animation.Name or ""):lower()
                    if aId:find("109928123357793") or aId:find("82153811221085") or aNm:find("jump") then
                        isLeapingAnim = true
                    elseif aId:find("98163597193511") or aId:find("114699370608778") or aNm:find("m2") then
                        isM2Anim = true
                    end
                end
            end
            if root and root.AssemblyLinearVelocity then
                local vel = root.AssemblyLinearVelocity
                local horizVel = Vector3.new(vel.X, 0, vel.Z).Magnitude
                if (horizVel > 45 and vel.Y > 12) or isLeapingAnim then
                    if (HiddenLeapCooldownEnd - now) <= 0 then
                        HiddenLeapCooldownEnd = now + 25
                    end
                end
                if horizVel > 110 or isM2Anim or char:FindFirstChild("TempHitbox") then
                    if (HiddenMarkCooldownEnd - now) <= 0 then
                        HiddenMarkCooldownEnd = now + 17
                    end
                end
            elseif isLeapingAnim then
                if (HiddenLeapCooldownEnd - now) <= 0 then
                    HiddenLeapCooldownEnd = now + 25
                end
            end
            if isM2Anim or char:FindFirstChild("TempHitbox") then
                if (HiddenMarkCooldownEnd - now) <= 0 then
                    HiddenMarkCooldownEnd = now + 17
                end
            end
            local leapRem = math.max(0, HiddenLeapCooldownEnd - now)
            local leapCD = math.ceil(leapRem)
            local leapStatus = leapCD > 0 and ("CD " .. leapCD .. "s") or "Ready"
            table.insert(skillEntries, "Shadow Leap [" .. leapStatus .. "]")
            addHudSkill("LEAP", leapRem > 0 and string.format("%.1fs", leapRem) or "READY", leapRem > 0 and (leapRem / 25) or 1, leapRem > 0 and "CD" or "READY")
            local markRem = math.max(0, HiddenMarkCooldownEnd - now)
            local markCD = math.ceil(markRem)
            local markStatus = "Ready"
            if markCD > 0 then
                markStatus = "CD " .. markCD .. "s"
            elseif char:GetAttribute("preparem2") or char:GetAttribute("M2") then
                markStatus = "AIMING!"
            end
            table.insert(skillEntries, "Mark [" .. markStatus .. "]")
            if markRem > 0 then
                addHudSkill("MARK", string.format("%.1fs", markRem), markRem / 17, "CD")
            elseif char:GetAttribute("preparem2") or char:GetAttribute("M2") then
                addHudSkill("MARK", "AIMING", 1, "ACTIVE")
            else
                addHudSkill("MARK", "READY", 1, "READY")
            end
            if char:GetAttribute("invisible") == true or (char:FindFirstChild("Head") and char.Head.Transparency > 0.4) then
                isHiddenInvis = true
                table.insert(extras, "[INVISIBLE]")
            end
        elseif kName == "Slasher" then
            local sTorso = char:FindFirstChild("Torso") or char:FindFirstChild("UpperTorso")
            local mistAttr = char:GetAttribute("LakeMist") == true
                          or (CollectionService and CollectionService:HasTag(char, "Undetectable"))
                          or (sTorso and sTorso.Transparency > 0.5)
            if mistAttr and not LastSlasherMistAttr then
                LastSlasherMistAttr = true
                LastSlasherMist = true
                SlasherMistActiveEnd = now + 13
                SlasherMistCooldownEnd = 0
            elseif not mistAttr and LastSlasherMistAttr then
                LastSlasherMistAttr = false
                LastSlasherMist = false
                SlasherMistActiveEnd = 0
                SlasherMistCooldownEnd = now + 60
            elseif LastSlasherMist and SlasherMistActiveEnd > 0 and now >= SlasherMistActiveEnd and not mistAttr then
                LastSlasherMist = false
                SlasherMistActiveEnd = 0
                SlasherMistCooldownEnd = now + 60
            end
            local pursuitAttr = char:GetAttribute("Pursuit") == true
            if pursuitAttr and not LastSlasherPursuitAttr then
                LastSlasherPursuitAttr = true
                LastSlasherPursuit = true
                SlasherPursuitActiveEnd = now + 20
                SlasherPursuitCooldownEnd = now + 100
            elseif not pursuitAttr and LastSlasherPursuitAttr then
                LastSlasherPursuitAttr = false
                LastSlasherPursuit = false
                SlasherPursuitActiveEnd = 0
                SlasherPursuitCooldownEnd = now + 80
            elseif LastSlasherPursuit and SlasherPursuitActiveEnd > 0 and now >= SlasherPursuitActiveEnd and not pursuitAttr then
                LastSlasherPursuit = false
                SlasherPursuitActiveEnd = 0
                SlasherPursuitCooldownEnd = now + 80
            end
            local mistActiveRem = math.max(0, SlasherMistActiveEnd - now)
            local mistActive = math.ceil(mistActiveRem)
            local mistCDRem = math.max(0, SlasherMistCooldownEnd - now)
            local mistCD = math.ceil(mistCDRem)
            local mistStatus = "Ready"
            if mistAttr or mistActive > 0 then
                mistStatus = mistActive > 0 and ("ACTIVE (" .. mistActive .. "s)") or "ACTIVE"
            elseif mistCD > 0 then
                mistStatus = "CD " .. mistCD .. "s"
            end
            table.insert(skillEntries, "Lake Mist [" .. mistStatus .. "]")
            if mistAttr or mistActiveRem > 0 then
                addHudSkill("LAKE MIST", mistActiveRem > 0 and string.format("%.1fs", mistActiveRem) or "ACTIVE", mistActiveRem > 0 and (mistActiveRem / 13) or 1, "ACTIVE")
            elseif mistCDRem > 0 then
                addHudSkill("LAKE MIST", string.format("%.1fs", mistCDRem), mistCDRem / 60, "CD")
            else
                addHudSkill("LAKE MIST", "READY", 1, "READY")
            end
            local pursuitActiveRem = math.max(0, SlasherPursuitActiveEnd - now)
            local pursuitActive = math.ceil(pursuitActiveRem)
            local pursuitCDRem = math.max(0, SlasherPursuitCooldownEnd - now)
            local pursuitCD = math.ceil(pursuitCDRem)
            local pursuitStatus = "Ready"
            if pursuitAttr or pursuitActive > 0 then
                pursuitStatus = "ACTIVE (" .. (pursuitActive > 0 and pursuitActive or 20) .. "s)"
            elseif pursuitCD > 0 then
                pursuitStatus = "CD " .. pursuitCD .. "s"
            end
            table.insert(skillEntries, "Pursuit [" .. pursuitStatus .. "]")
            if pursuitAttr or pursuitActiveRem > 0 then
                local pVal = pursuitActiveRem > 0 and pursuitActiveRem or 20
                addHudSkill("PURSUIT", string.format("%.1fs", pVal), pVal / 20, "ACTIVE")
            elseif pursuitCDRem > 0 then
                addHudSkill("PURSUIT", string.format("%.1fs", pursuitCDRem), pursuitCDRem / 80, "CD")
            else
                addHudSkill("PURSUIT", "READY", 1, "READY")
            end
        elseif kName == "Stalker" then
            local dt = LastStalkerTickTime > 0 and math.clamp(now - LastStalkerTickTime, 0, 0.5) or 0
            LastStalkerTickTime = now
            local stage = tonumber(char:GetAttribute("Stage") or char:GetAttribute("StalkStage") or char:GetAttribute("EvolveStage")) or 1
            local s2Rem = tonumber(char:GetAttribute("StalkerStage2Remaining"))
            if stage ~= LastStalkerStage then
                if stage >= 2 and LastStalkerStage < 2 then
                    LastStalkerHunter = true
                    StalkerHunterEnd = now + ((s2Rem and s2Rem > 0 and s2Rem <= 70) and s2Rem or 70)
                    StalkerStalkPct = 0
                    StalkerGraspReady = false
                    LastStalkerGrabActive = false
                    StalkerGrabActiveEnd = 0
                elseif stage < 2 and LastStalkerStage >= 2 then
                    LastStalkerHunter = false
                    StalkerHunterEnd = 0
                    StalkerStalkPct = 0
                    StalkerGraspReady = false
                end
                LastStalkerStage = stage
            end
            if stage >= 2 or (s2Rem and s2Rem > 0 and s2Rem < 70) then
                if not LastStalkerHunter then
                    LastStalkerHunter = true
                    StalkerHunterEnd = now + ((s2Rem and s2Rem > 0 and s2Rem <= 70) and s2Rem or 70)
                    StalkerStalkPct = 0
                    StalkerGraspReady = false
                    LastStalkerGrabActive = false
                    StalkerGrabActiveEnd = 0
                elseif s2Rem and s2Rem > 0 and s2Rem < 70 then
                    StalkerHunterEnd = now + s2Rem
                end
            elseif LastStalkerHunter and (StalkerHunterEnd - now) <= 0 then
                LastStalkerHunter = false
                StalkerHunterEnd = 0
                StalkerStalkPct = 0
                StalkerGraspReady = false
            end
            local isHunterMode = LastStalkerHunter or (stage >= 2) or (s2Rem ~= nil and s2Rem > 0 and s2Rem < 70) or ((StalkerHunterEnd - now) > 0)
            local isStalking = (char:GetAttribute("Stalking") == true)
            if player == LocalPlayer then
                local m2Down = false
                pcall(function()
                    m2Down = UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
                end)
                isStalking = isStalking or m2Down or StalkerIsStalking
                local pg = LocalPlayer:FindFirstChild("PlayerGui")
                local slasherGui = pg and (pg:FindFirstChild("Slasher") or pg:FindFirstChild("Slasher-mob") or pg:FindFirstChild("Slasher-con"))
                local bLeft = slasherGui and slasherGui:FindFirstChild("bottom left")
                if bLeft then
                    local moveGrad = bLeft:FindFirstChild("Move") and bLeft.Move:FindFirstChild("Bar") and bLeft.Move.Bar:FindFirstChild("UIGradient")
                    if moveGrad then
                        StalkerStalkPct = math.clamp(math.floor((1 - moveGrad.Offset.Y) * 100 + 0.5), 0, 100)
                    end
                    local moveIcon = bLeft:FindFirstChild("Move") and bLeft.Move:FindFirstChild("Icon")
                    if moveIcon then
                        StalkerGraspReady = (moveIcon.ImageColor3.R > 0.8)
                    end
                    local move1Grad = bLeft:FindFirstChild("Move1") and bLeft.Move1:FindFirstChild("Bar") and bLeft.Move1.Bar:FindFirstChild("UIGradient")
                    if move1Grad and stage >= 2 then
                        local remSec = math.clamp(math.ceil((move1Grad.Offset.Y - 0.08) / 0.84 * 70), 0, 70)
                        if remSec > 0 then
                            StalkerHunterEnd = now + remSec
                        end
                    end
                end
            else
                local function getStalkerValidTargetDist(kChar)
                    local killerHrp = kChar and kChar:FindFirstChild("HumanoidRootPart")
                    if not killerHrp or not killerHrp.Position then return nil end
                    local lookVec = nil
                    local camAttr = kChar:GetAttribute("CamLook")
                    if camAttr and typeof and typeof(camAttr) == "Vector3" and camAttr.Magnitude > 0.001 then
                        lookVec = camAttr.Unit
                    elseif camAttr and type(camAttr) == "table" and camAttr.X and camAttr.Unit and camAttr.Magnitude and camAttr.Magnitude > 0.001 then
                        lookVec = camAttr.Unit
                    end
                    if not lookVec then
                        local headPart = kChar:FindFirstChild("Head")
                        if headPart and headPart.CFrame and headPart.CFrame.LookVector then
                            lookVec = headPart.CFrame.LookVector
                        elseif killerHrp.CFrame and killerHrp.CFrame.LookVector then
                            lookVec = killerHrp.CFrame.LookVector
                        end
                    end
                    if not lookVec then return nil end
                    local cs = nil
                    pcall(function()
                        cs = CollectionService or (game and game.GetService and game:GetService("CollectionService"))
                    end)
                    local candidates = {}
                    if Players and Players.GetPlayers then
                        for _, tp in ipairs(Players:GetPlayers()) do
                            if tp ~= player and tp.Character and not IsKiller(tp) and (not IsPlayerDead or not IsPlayerDead(tp)) and (not IsPlayerInLobby or not IsPlayerInLobby(tp)) then
                                table.insert(candidates, tp.Character)
                            end
                        end
                    end
                    if cs and cs.GetTagged then
                        pcall(function()
                            for _, bot in ipairs(cs:GetTagged("SurvivorBot")) do
                                if bot and bot ~= kChar and (not workspace or not bot.IsDescendantOf or bot:IsDescendantOf(workspace)) then
                                    table.insert(candidates, bot)
                                end
                            end
                        end)
                    end
                    local bestDist = nil
                    for _, tChar in ipairs(candidates) do
                        local tHrp = tChar:FindFirstChild("HumanoidRootPart")
                        local tHum = tChar:FindFirstChildOfClass("Humanoid") or tChar:FindFirstChild("Humanoid")
                        if tHrp and tHrp.Position and tHum
                            and not tChar:GetAttribute("IsHooked")
                            and not tChar:GetAttribute("IsDead")
                            and not tChar:GetAttribute("Knocked")
                            and (tHum.Health or 0) > 0
                            and ((tHum.MaxHealth or 100) <= 0 or (tHum.Health / tHum.MaxHealth) > 0.5) then
                            local diff = tHrp.Position - killerHrp.Position
                            local dist = diff.Magnitude
                            if dist > 0.01 and dist <= 100 and lookVec:Dot(diff.Unit) > 0.8 then
                                local hasLOS = false
                                if RaycastParams and RaycastParams.new and workspace and workspace.Raycast then
                                    local rp = RaycastParams.new()
                                    rp.FilterDescendantsInstances = {kChar, tChar}
                                    rp.FilterType = Enum.RaycastFilterType.Exclude
                                    local origin = killerHrp.Position
                                    local rayDir = diff
                                    local steps = 0
                                    while steps < 10 do
                                        if rayDir.Magnitude <= 0.01 then
                                            hasLOS = true
                                            break
                                        end
                                        local res = workspace:Raycast(origin, rayDir, rp)
                                        if not res then
                                            hasLOS = true
                                            break
                                        end
                                        local hitInst = res.Instance
                                        if hitInst and hitInst.IsDescendantOf and hitInst:IsDescendantOf(tChar) then
                                            hasLOS = true
                                            break
                                        end
                                        local isTrueInvis = false
                                        if hitInst and cs and cs.HasTag then
                                            local ok, tagged = pcall(function() return cs:HasTag(hitInst, "TrueInvis") end)
                                            if ok and tagged then isTrueInvis = true end
                                        elseif hitInst and hitInst.HasTag then
                                            local ok, tagged = pcall(function() return hitInst:HasTag("TrueInvis") end)
                                            if ok and tagged then isTrueInvis = true end
                                        end
                                        if hitInst and hitInst.Transparency and hitInst.Transparency >= 0.99 and not isTrueInvis then
                                            steps = steps + 1
                                            origin = res.Position + (rayDir.Unit * 0.01)
                                            rayDir = tHrp.Position - origin
                                        else
                                            break
                                        end
                                    end
                                else
                                    hasLOS = true
                                end
                                if hasLOS and (not bestDist or dist < bestDist) then
                                    bestDist = dist
                                end
                            end
                        end
                    end
                    return bestDist
                end
                local isHoldingStalk = isStalking or ((tonumber(char:GetAttribute("Speed")) or 18.7) <= 12.5) or StalkerIsStalking
                local isActivelyStalking = false
                if not isHunterMode then
                    local directPct = tonumber(char:GetAttribute("StalkCharge") or char:GetAttribute("Stalk") or char:GetAttribute("StalkPct"))
                    local killerHrp = char:FindFirstChild("HumanoidRootPart")
                    if isHoldingStalk then

                        local hookPenalty = 1.0
                        if killerHrp and Players and Players.GetPlayers then
                            for _, tp in ipairs(Players:GetPlayers()) do
                                local tc = tp.Character
                                if tc and tc:GetAttribute("IsHooked") == true then
                                    local th = tc:FindFirstChild("HumanoidRootPart")
                                    if th and (th.Position - killerHrp.Position).Magnitude <= 50 then
                                        hookPenalty = 0.67
                                        break
                                    end
                                end
                            end
                        end
                        local stalkRate = (100 / 6) * hookPenalty
                        if killerHrp and Players and workspace and workspace.Raycast then
                            local bestDist = getStalkerValidTargetDist(char)
                            if bestDist ~= nil then
                                isActivelyStalking = true
                                if not directPct and dt > 0 then
                                    StalkerStalkPct = math.clamp(StalkerStalkPct + dt * stalkRate * (1 - 0.5 * math.clamp(bestDist / 100, 0, 1)), 0, 100)
                                end
                            end
                        elseif char:GetAttribute("MockNoTarget") ~= true then
                            isActivelyStalking = true
                            if not directPct and dt > 0 then
                                StalkerStalkPct = math.clamp(StalkerStalkPct + (dt * stalkRate), 0, 100)
                            end
                        end
                    end
                    if directPct then
                        if directPct <= 6 and directPct > 0 then
                            StalkerStalkPct = math.clamp(directPct * (100 / 6), 0, 100)
                        else
                            StalkerStalkPct = math.clamp(directPct, 0, 100)
                        end
                    end
                    if StalkerStalkPct >= 100 then
                        StalkerGraspReady = true
                    end
                end
                isStalking = isActivelyStalking
            end
            local isGrabAnimPlaying = false
            if not isHunterMode then
                local stHum = char:FindFirstChildOfClass("Humanoid")
                local stAnim = stHum and stHum:FindFirstChildOfClass("Animator")
                local stTracks = {}
                if stAnim then
                    pcall(function()
                        for _, t in ipairs(stAnim:GetPlayingAnimationTracks()) do table.insert(stTracks, t) end
                    end)
                end
                if stHum and #stTracks == 0 then
                    pcall(function()
                        for _, t in ipairs(stHum:GetPlayingAnimationTracks()) do table.insert(stTracks, t) end
                    end)
                end
                for _, t in ipairs(stTracks) do
                    if not IsWarmupTrack(t) then
                        local aId = t.Animation and tostring(t.Animation.AnimationId or "") or ""
                        if aId:find("77477445889320") then
                            isGrabAnimPlaying = true
                            break
                        end
                    end
                end
                if isGrabAnimPlaying then
                    LastStalkerGrabActive = true
                    StalkerGrabActiveEnd = math.max(StalkerGrabActiveEnd, now + 1.5)
                    StalkerGraspReady = false
                    StalkerStalkPct = 0
                end
            end
            local isGrabActive = (not isHunterMode) and (isGrabAnimPlaying or (char:GetAttribute("StalkerGrabArmVisible") == true) or (now < StalkerGrabActiveEnd))
            local root = char:FindFirstChild("HumanoidRootPart")
            if player ~= LocalPlayer and not isHunterMode and not isGrabActive and (StalkerGraspReady or StalkerStalkPct >= 95) and root and root.AssemblyLinearVelocity then
                local v = root.AssemblyLinearVelocity
                local hSpeed = Vector3.new(v.X, 0, v.Z).Magnitude
                if hSpeed > 26 then
                    LastStalkerGrabActive = true
                    StalkerGrabActiveEnd = now + 1.5
                    isGrabActive = true
                    StalkerGraspReady = false
                    StalkerStalkPct = 0
                end
            end
            if isGrabActive then
                LastStalkerGrabActive = true
            elseif LastStalkerGrabActive then
                LastStalkerGrabActive = false
                if not isHunterMode then
                    StalkerStalkPct = 0
                    StalkerGraspReady = false
                end
            end
            local pctFloor = math.floor(StalkerStalkPct)
            local stalkStatus = ""
            local hunterRem = math.max(0, StalkerHunterEnd - now)
            local hunterLeft = math.ceil(hunterRem)
            if isHunterMode then
                stalkStatus = hunterLeft > 0 and string.format("HUNTER MODE (%ds)", hunterLeft) or "HUNTER MODE"
                addHudSkill("HUNTER", hunterRem > 0 and string.format("%.1fs", hunterRem) or "ACTIVE", hunterRem > 0 and math.clamp(hunterRem / 70, 0, 1) or 1, "ACTIVE")
            elseif isStalking then
                stalkStatus = string.format("STALKING %d%%", pctFloor)
                addHudSkill("STALK", pctFloor .. "%", math.clamp(StalkerStalkPct / 100, 0, 1), "ACTIVE")
            elseif pctFloor >= 100 or StalkerGraspReady then
                stalkStatus = "100% (Ready to Evolve)"
                addHudSkill("STALK", "100%", 1, "READY")
            else
                stalkStatus = string.format("%d%% (Stage 1)", pctFloor)
                addHudSkill("STALK", pctFloor .. "%", math.clamp(StalkerStalkPct / 100, 0, 1), "READY")
            end
            table.insert(skillEntries, "Stalk Mode [" .. stalkStatus .. "]")
            local graspRem = math.max(0, StalkerGraspCooldownEnd - now)
            local graspCD = math.ceil(graspRem)
            local graspStatus = "Locked"
            if isGrabActive then
                graspStatus = "LUNGE GRABBING!"
                addHudSkill("GRASP", "ACTIVE", 1, "ACTIVE")
            elseif isHunterMode then
                graspStatus = "Locked"
                addHudSkill("GRASP", "LOCKED", 0, "LOCKED")
            elseif graspRem > 0 then
                graspStatus = string.format("CD %ds", graspCD)
                addHudSkill("GRASP", string.format("%.1fs", graspRem), math.clamp(graspRem / 15, 0, 1), "CD")
            elseif StalkerGraspReady or pctFloor >= 100 then
                graspStatus = "READY"
                addHudSkill("GRASP", "READY", 1, "READY")
            else
                graspStatus = "Locked"
                addHudSkill("GRASP", "LOCKED", 0, "LOCKED")
            end
            table.insert(skillEntries, "Evil's Grasp [" .. graspStatus .. "]")
        elseif kName == "Masked" then
            local currentMask = char:GetAttribute("Mask")
            if not currentMask or currentMask == "" then
                currentMask = "Richard"
                for _, c in ipairs(char:GetChildren()) do
                    local cn = c.Name:lower():gsub("%s+", ""):gsub("[^%a]", "")
                    if cn ~= "" and cn ~= "richard" and MaskDatabase[cn] then
                        currentMask = MaskDatabase[cn].Name
                        break
                    end
                end
            end
            if currentMask ~= "Richard" and LastMaskedState == "Richard" then
                MaskedActiveEnd = now + 60
                MaskedCooldownEnd = 0
                LastMaskedState = currentMask
                TriggerMaskAlert(currentMask, true)
            elseif currentMask ~= "Richard" and LastMaskedState ~= "Richard" and LastMaskedState ~= currentMask then
                LastMaskedState = currentMask
                TriggerMaskAlert(currentMask, true)
            elseif currentMask == "Richard" and LastMaskedState ~= "Richard" then
                local prev = LastMaskedState
                MaskedActiveEnd = 0
                MaskedCooldownEnd = now + 30
                LastMaskedState = "Richard"
                TriggerMaskAlert(prev, false)
            end
            local activeRem = math.max(0, MaskedActiveEnd - now)
            local activeLeft = math.ceil(activeRem)
            local cdRem = math.max(0, MaskedCooldownEnd - now)
            local cdLeft = math.ceil(cdRem)
            if currentMask ~= "Richard" and activeLeft > 0 then
                local mInfo = ResolveMaskInfo(currentMask)
                local eff = mInfo and mInfo.Effect or currentMask
                local shortMaskEff = {
                    alex = "CHAINSAW",
                    duck = "CHAINSAW",
                    swan = "CHAINSAW",
                    brandon = "SPEED",
                    cobra = "LUNGE",
                    jake = "LUNGE",
                    rabbit = "FAST VAULT",
                    graham = "FAST VAULT",
                    richter = "STEALTH",
                    tony = "INSTADOWN",
                }
                local cleanM = tostring(currentMask):lower():gsub("%s+", ""):gsub("[^%a]", "")
                local shortEff = shortMaskEff[cleanM] or "POWER"
                table.insert(skillEntries, string.format("Mask: %s [%s] (%ds)", currentMask, eff, activeLeft))
                addHudSkill("MASK: " .. string.upper(mInfo and mInfo.Name or currentMask), string.format("%.1fs", activeRem), activeRem / 60, "ACTIVE")
                addHudSkill("EFFECT", shortEff, 1, "ACTIVE")
            elseif cdLeft > 0 then
                table.insert(skillEntries, string.format("Mask [CD %ds]", cdLeft))
                addHudSkill("MASK", string.format("%.1fs", cdRem), cdRem / 30, "CD")
            else
                table.insert(skillEntries, "Mask [Ready]")
                addHudSkill("MASK", "READY", 1, "READY")
            end
        elseif kName == "Killer" or kName == "The Killer" then
            local isFrenzy = (char:GetAttribute("Frenzy") == true) or (char:GetAttribute("Frenzied") == true)
            local isFrenzyEnding = char:GetAttribute("FrenzyEnding") == true
            local curTokens = tonumber(char:GetAttribute("FrenzyTokens")) or 0
            local frenzyWipePlaying = false
            local frenzyEndAnimPlaying = false
            local hum = char:FindFirstChildOfClass("Humanoid")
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
            for _, t in ipairs(tracks) do
                if not IsWarmupTrack(t) then
                    local aId = (t.Animation and t.Animation.AnimationId or ""):lower()
                    if aId:find("136395086944372") then
                        frenzyWipePlaying = true
                    elseif aId:find("140115024869914") or aId:find("79376988328260") or aId:find("106941340933114") then
                        frenzyEndAnimPlaying = true
                    end
                end
            end
            if frenzyEndAnimPlaying then
                isFrenzyEnding = true
            end
            if isFrenzy and not isFrenzyEnding then
                if not LastKillerFrenzyAttr then
                    LastKillerFrenzyAttr = true
                    LastKillerFrenzy = true
                    KillerFrenzyActiveEnd = now + 13
                    KillerFrenzyCooldownEnd = 0
                elseif curTokens > LastKillerFrenzyTokens or (frenzyWipePlaying and not LastKillerFrenzyWipe) then
                    LastKillerFrenzy = true
                    KillerFrenzyActiveEnd = now + 13
                    KillerFrenzyCooldownEnd = 0
                end
                LastKillerFrenzyTokens = curTokens
                LastKillerFrenzyWipe = frenzyWipePlaying
            elseif (not isFrenzy or isFrenzyEnding) and LastKillerFrenzyAttr then
                LastKillerFrenzyAttr = false
                LastKillerFrenzy = false
                LastKillerFrenzyTokens = 0
                LastKillerFrenzyWipe = false
                KillerFrenzyActiveEnd = 0
                KillerFrenzyCooldownEnd = now + 20
            elseif not isFrenzy and not isFrenzyEnding and LastKillerFrenzy and KillerFrenzyActiveEnd > 0 and now >= KillerFrenzyActiveEnd then
                LastKillerFrenzy = false
                LastKillerFrenzyTokens = 0
                LastKillerFrenzyWipe = false
                KillerFrenzyActiveEnd = 0
                if (KillerFrenzyCooldownEnd - now) <= 0 then
                    KillerFrenzyCooldownEnd = now + 20
                end
            elseif isFrenzyEnding then
                LastKillerFrenzy = false
                LastKillerFrenzyTokens = 0
                LastKillerFrenzyWipe = false
                KillerFrenzyActiveEnd = 0
                if (KillerFrenzyCooldownEnd - now) <= 0 then
                    KillerFrenzyCooldownEnd = now + 20
                end
            else
                LastKillerFrenzyTokens = 0
                LastKillerFrenzyWipe = false
            end
            if player == LocalPlayer and LocalPlayer and LocalPlayer.FindFirstChild then
                local pg = LocalPlayer:FindFirstChild("PlayerGui")
                local kGui = pg and (pg:FindFirstChild("Killer") or pg:FindFirstChild("Killer-mob") or pg:FindFirstChild("Killer-con"))
                local blFrame = kGui and kGui:FindFirstChild("bottom left")
                local moveFrame = blFrame and blFrame:FindFirstChild("Move")
                local barFrame = moveFrame and moveFrame:FindFirstChild("Bar")
                local grad = barFrame and barFrame:FindFirstChild("UIGradient")
                if grad and grad.Offset then
                    local y = grad.Offset.Y
                    if isFrenzy and not isFrenzyEnding and y >= 0 and y < 0.99 then
                        KillerFrenzyActiveEnd = now + math.max(0, (1 - y) * 13)
                        KillerFrenzyCooldownEnd = 0
                    elseif not isFrenzy and y > 0.085 and y <= 0.925 then
                        local frac = math.max(0, math.min(1, (y - 0.08) / 0.84))
                        KillerFrenzyCooldownEnd = now + (frac * 20)
                    end
                end
            end
            if isFrenzy and not isFrenzyEnding and (KillerFrenzyActiveEnd - now) <= 0 then
                KillerFrenzyActiveEnd = now + 5
            end
            local frenzyActiveRem = math.max(0, KillerFrenzyActiveEnd - now)
            local frenzyActive = math.ceil(frenzyActiveRem)
            local frenzyCDRem = math.max(0, KillerFrenzyCooldownEnd - now)
            local frenzyCD = math.ceil(frenzyCDRem)
            local frenzyStatus = "Ready"
            if not isFrenzyEnding and (isFrenzy or frenzyActive > 0) then
                frenzyStatus = frenzyActive > 0 and ("ACTIVE (" .. frenzyActive .. "s)") or "ACTIVE"
                addHudSkill("FRENZY", frenzyActiveRem > 0 and string.format("%.1fs", frenzyActiveRem) or "ACTIVE", frenzyActiveRem > 0 and (frenzyActiveRem / 13) or 1, "ACTIVE")
            elseif isFrenzyEnding or (not isFrenzy and frenzyCDRem >= 17.5) then
                frenzyFatigue = true
                local remVal = frenzyCDRem > 0 and frenzyCDRem or 20
                local cdLeft = frenzyCD > 0 and frenzyCD or 20
                frenzyStatus = "Fatigue (CD " .. cdLeft .. "s)"
                addHudSkill("FRENZY", string.format("%.1fs", remVal), remVal / 20, "CD")
            elseif frenzyCD > 0 then
                frenzyStatus = "CD " .. frenzyCD .. "s"
                addHudSkill("FRENZY", string.format("%.1fs", frenzyCDRem), frenzyCDRem / 20, "CD")
            else
                frenzyStatus = "Ready"
                addHudSkill("FRENZY", "READY", 1, "READY")
            end
            table.insert(skillEntries, "Frenzy Sprint [" .. frenzyStatus .. "]")
        elseif kName == "Abysswalker" then
            local hum = char:FindFirstChildOfClass("Humanoid")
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
            local isSlashing = false
            local isCorrupting = false
            for _, t in ipairs(tracks) do
                if not IsWarmupTrack(t) then
                    local aId = (t.Animation and t.Animation.AnimationId or ""):lower()
                    local tNm = (t.Name or ""):lower()
                    if aId:find("100014992013740") or aId:find("80411309607666") or tNm == "slash" then
                        isSlashing = true
                    elseif aId:find("75613723058031") or aId:find("117886494230451") or aId:find("100092272524635") or tNm == "corrupt" then
                        isCorrupting = true
                    end
                end
            end
            local srvNow = workspace:GetServerTimeNow()
            local windupAt = tonumber(char:GetAttribute("CorruptWindupAt")) or 0
            local waveAt = tonumber(char:GetAttribute("CorruptWaveAt")) or 0
            if not isCorrupting and windupAt > 0 and (srvNow - windupAt) >= 0 and (srvNow - windupAt) < 1.25 and waveAt < windupAt then
                isCorrupting = true
            end
            if waveAt > 0 and waveAt ~= LastAbyssWaveAt then
                LastAbyssWaveAt = waveAt
                local elapsed = srvNow - waveAt
                if elapsed >= 0 and elapsed < 26 then
                    AbyssBurstCooldownEnd = now + (26 - elapsed)
                end
            end

            if waveAt > 0 and LastAbyssGenRefundWave ~= waveAt and (srvNow - waveAt) >= 0 and (srvNow - waveAt) <= 3.5 and AbyssBurstCooldownEnd > now then
                local directBurstCd = tonumber(char:GetAttribute("CorruptCD") or char:GetAttribute("CorruptCooldown"))
                if directBurstCd and directBurstCd >= 0 then
                    AbyssBurstCooldownEnd = now + directBurstCd
                    LastAbyssGenRefundWave = waveAt
                elseif Players and Players.GetPlayers then
                    for _, sp in ipairs(Players:GetPlayers()) do
                        local sc = sp.Character
                        if sc and not IsKiller(sp) then
                            local sh = sc:FindFirstChild("HumanoidRootPart")
                            local onGen = sh and CollectionService and CollectionService:HasTag(sh, "doing action")
                            local genSlow = sc:GetAttribute("CorruptGenSlow") or sc:GetAttribute("RepairSlow") or sc:GetAttribute("AbyssGenSlow")
                            if genSlow or (onGen and (sc:GetAttribute("corrupt") == true or sc:GetAttribute("Corrupted") == true)) then
                                AbyssBurstCooldownEnd = math.max(now, AbyssBurstCooldownEnd - 10)
                                LastAbyssGenRefundWave = waveAt
                                break
                            end
                        end
                    end
                end
            end
            if isSlashing and not LastAbyssSlash then
                LastAbyssSlash = true
                AbyssSlashCooldownEnd = now + 27
            elseif not isSlashing and LastAbyssSlash then
                LastAbyssSlash = false
                if char:GetAttribute("IsStunned") == true then
                    AbyssSlashCooldownEnd = 0
                else
                    AbyssSlashCooldownEnd = now + 25
                end
            end
            if isCorrupting and not LastAbyssBurst then
                LastAbyssBurst = true
                AbyssBurstCooldownEnd = now + 27
            elseif not isCorrupting and LastAbyssBurst then
                LastAbyssBurst = false
                if char:GetAttribute("IsStunned") == true and waveAt < windupAt then
                    AbyssBurstCooldownEnd = 0
                elseif (AbyssBurstCooldownEnd - now) <= 0 or (AbyssBurstCooldownEnd - now) > 25 then
                    AbyssBurstCooldownEnd = now + 25
                end
            end
            local slashRem = math.max(0, AbyssSlashCooldownEnd - now)
            local slashCD = math.ceil(slashRem)
            local slashStatus = "Ready"
            if isSlashing then
                slashStatus = "LUNGING"
            elseif slashCD > 0 then
                slashStatus = "CD " .. slashCD .. "s"
            end
            table.insert(skillEntries, "Dark Severance [" .. slashStatus .. "]")
            addHudSkill("SLASH", isSlashing and "ACTIVE" or (slashRem > 0 and string.format("%.1fs", slashRem) or "READY"), isSlashing and 1 or (slashRem > 0 and math.min(1, slashRem / 25) or 1), isSlashing and "ACTIVE" or (slashRem > 0 and "CD" or "READY"))
            local burstRem = math.max(0, AbyssBurstCooldownEnd - now)
            local burstCD = math.ceil(burstRem)
            local burstStatus = "Ready"
            if isCorrupting then
                burstStatus = "CASTING"
            elseif burstCD > 0 then
                burstStatus = "CD " .. burstCD .. "s"
            end
            table.insert(skillEntries, "Abyssal Burst [" .. burstStatus .. "]")
            addHudSkill("BURST", isCorrupting and "CAST" or (burstRem > 0 and string.format("%.1fs", burstRem) or "READY"), isCorrupting and 1 or (burstRem > 0 and math.min(1, burstRem / 25) or 1), isCorrupting and "ACTIVE" or (burstRem > 0 and "CD" or "READY"))
        elseif kName == "Butcher" or char:FindFirstChild("Beartrap") or char:FindFirstChild("BearTrap") or char:GetAttribute("Butcher") == true or char:GetAttribute("MorphedKiller") == "Butcher" or char:GetAttribute("PlacingTrap") ~= nil or char:GetAttribute("ChainLatched") ~= nil or char:GetAttribute("ChainMove1CD") ~= nil then
            local attrCD = tonumber(char:GetAttribute("ChainMove1CD")) or 0
            if attrCD <= 0 and ButcherChainCooldownEnd > now and char:GetAttribute("ChainMove1CD") ~= nil then
                ButcherChainCooldownEnd = 0
            elseif attrCD > 0 and (ButcherChainCooldownEnd == 0 or attrCD < (ButcherChainCooldownEnd - now) - 0.5) then
                local windupAt = tonumber(char:GetAttribute("ChainWindupAt")) or 0
                local srvNow = workspace:GetServerTimeNow()
                if windupAt > 0 and (srvNow - windupAt) >= 0 and (srvNow - windupAt) < attrCD then
                    ButcherChainCooldownEnd = now + (attrCD - (srvNow - windupAt))
                else
                    ButcherChainCooldownEnd = now + attrCD
                end
            end
            local chainRem = math.max(0, ButcherChainCooldownEnd - now)
            local chainCD = math.ceil(chainRem)
            local chainMax = (attrCD and attrCD > 0) and attrCD or 15
            local srvNow = workspace:GetServerTimeNow()
            local windupAt = tonumber(char:GetAttribute("ChainWindupAt")) or 0
            local throwUntil = tonumber(char:GetAttribute("ChainThrowUntil")) or 0
            local chainStatus = "Ready"
            if char:GetAttribute("ChainLatched") then
                chainStatus = "HOOKED!"
                addHudSkill("CHAIN", "HOOKED", 1, "ACTIVE")
            elseif char:GetAttribute("ChainInUse") or char:GetAttribute("ChainBusy") or (throwUntil > srvNow) or (windupAt > 0 and (srvNow - windupAt) >= 0 and (srvNow - windupAt) < 0.55) then
                chainStatus = "THROWING!"
                addHudSkill("CHAIN", "THROW", 1, "ACTIVE")
            elseif chainCD > 0 then
                chainStatus = "CD " .. chainCD .. "s"
                addHudSkill("CHAIN", string.format("%.1fs", chainRem), chainRem / chainMax, "CD")
            else
                addHudSkill("CHAIN", "READY", 1, "READY")
            end
            table.insert(skillEntries, "Chain Throw [" .. chainStatus .. "]")
            local trapCount = tonumber(char:GetAttribute("Beartraps"))
            local trapCountStr = trapCount and (" (" .. trapCount .. ")") or ""
            local trapEndsAt = tonumber(char:GetAttribute("TrapPlacementEndsAt")) or 0
            local trapStatus = "Ready" .. trapCountStr
            local trapTitle = trapCount and ("TRAP (" .. trapCount .. ")") or "TRAP"
            if char:GetAttribute("PlacingTrap") or (trapEndsAt > now) then
                trapStatus = "PLACING TRAP!"
                addHudSkill(trapTitle, "PLACE", 1, "ACTIVE")
            elseif trapCount and trapCount <= 0 then
                trapStatus = "Empty (0)"
                addHudSkill(trapTitle, "EMPTY", 0, "LOCKED")
            else
                local trapRem = math.max(0, ButcherTrapCooldownEnd - now)
                local trapCD = math.ceil(trapRem)
                if trapCD > 0 then
                    trapStatus = "CD " .. trapCD .. "s" .. trapCountStr
                    addHudSkill(trapTitle, string.format("%.1fs", trapRem), trapRem / 2.4, "CD")
                else
                    addHudSkill(trapTitle, "READY", 1, "READY")
                end
            end
            table.insert(skillEntries, "Bear Trap [" .. trapStatus .. "]")
        else
            local foundFallback = 0
            for attrK, attrV in pairs(char:GetAttributes()) do
                local vNum = tonumber(attrV)
                local lk = tostring(attrK):lower()
                if vNum and (lk:find("cd") or lk:find("cooldown") or lk:find("remaining")) and not lk:find("grace") and not lk:find("allowed") and not lk:find("hook") and not lk:find("carry") then
                    foundFallback = foundFallback + 1
                    local shortAttr = tostring(attrK):gsub("Cooldown", ""):gsub("Remaining", ""):gsub("CD", "")
                    if #shortAttr == 0 then shortAttr = "ABILITY" end
                    if #shortAttr > 12 then shortAttr = shortAttr:sub(1, 12) end
                    local st = vNum > 0 and "CD" or "READY"
                    local valStr = vNum > 0 and string.format("%.1fs", vNum) or "READY"
                    local prog = vNum > 0 and math.clamp(vNum / 30, 0.05, 1) or 1
                    table.insert(skillEntries, shortAttr .. " [" .. valStr .. "]")
                    addHudSkill(shortAttr, valStr, prog, st)
                    if foundFallback >= 2 then break end
                end
            end
            if foundFallback == 0 then
                table.insert(skillEntries, kName .. " Ability [Ready]")
                addHudSkill("ABILITY", "READY", 1, "READY")
            end
        end
        local bl = tonumber(char:GetAttribute("BloodLust")) or 0
        if bl > 0 then table.insert(extras, "Bloodlust T" .. bl) end
        if char:GetAttribute("IsStunned") == true then table.insert(extras, "[STUNNED]") end
        if char:GetAttribute("IsCarrying") == true then table.insert(extras, "[CARRYING]") end
        local str = "[SKILL] " .. table.concat(skillEntries, "  |  ")
        if #extras > 0 then
            str = str .. "  |  " .. table.concat(extras, " | ")
        end
        local headerState = "READY"
        if char:GetAttribute("IsStunned") == true then
            headerState = "STUNNED"
        elseif char:GetAttribute("IsCarrying") == true then
            headerState = "CARRYING"
        else
            for _, hs in ipairs(hudSkills) do
                if hs.State == "ACTIVE" then
                    headerState = "ACTIVE"
                    break
                elseif hs.State == "CD" then
                    headerState = "COOLDOWN"
                end
            end
            if headerState == "READY" and isHiddenInvis then
                headerState = "STEALTH"
            elseif frenzyFatigue then
                headerState = "FATIGUE"
            end
        end
        local dispKName = (kName == "The Killer" and "KILLER") or (kName == "Abysswalker" and "ABYSS") or kName
        local cleanKName = string.upper(dispKName)
        if bl > 0 then cleanKName = cleanKName .. " T" .. bl end
        return str, {
            KillerName = cleanKName,
            HeaderState = headerState,
            Skills = hudSkills
        }
    else
        if IsKiller(player) then return nil end
        local details = {}
        local item = player:GetAttribute("EquippedItem") or (char and char:GetAttribute("EquippedItem"))
            or player:GetAttribute("SelectedItem") or (char and char:GetAttribute("SelectedItem"))
            or player:GetAttribute("Item") or (char and char:GetAttribute("Item"))
        local bp = player:FindFirstChild("Backpack")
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
        if not item or item == "None" or item == "" then
            item = scanContainer(char) or scanContainer(bp)
        end
        if not item or item == "None" or item == "" then
            local ev = player:FindFirstChild("EquippedItem") or (char and char:FindFirstChild("EquippedItem"))
                or player:FindFirstChild("Item") or (char and char:FindFirstChild("Item"))
            if ev and (ev:IsA("StringValue") or ev:IsA("ObjectValue")) and ev.Value then
                item = typeof(ev.Value) == "Instance" and ev.Value.Name or tostring(ev.Value)
            end
        end
        if item and item ~= "None" and item ~= "" then
            PlayerItemCache[player] = item
        elseif not IsInLobby() and PlayerItemCache[player] and not IsKiller(player) then
            item = PlayerItemCache[player]
        else
            item = nil
        end
        local isItemReady, qtyStr = true, ""
        if item and item ~= "None" and item ~= "" then
            local itemInst = char:FindFirstChild(item) or (bp and bp:FindFirstChild(item))
            if not itemInst then
                for _, c in ipairs(char:GetChildren()) do
                    if (c:IsA("Model") or c:IsA("Tool")) and (c.Name == item or c.Name:find(item) or (item:find(c.Name) and #c.Name > 3)) then
                        itemInst = c
                        break
                    end
                end
            end
            if not itemInst and bp then
                for _, c in ipairs(bp:GetChildren()) do
                    if (c:IsA("Model") or c:IsA("Tool")) and (c.Name == item or c.Name:find(item) or (item:find(c.Name) and #c.Name > 3)) then
                        itemInst = c
                        break
                    end
                end
            end
            local uses = itemInst and (itemInst:GetAttribute("uses") or itemInst:GetAttribute("Uses") or itemInst:GetAttribute("charges") or itemInst:GetAttribute("Charges") or itemInst:GetAttribute("charge") or itemInst:GetAttribute("Charge"))
            local maxUses = itemInst and (itemInst:GetAttribute("MaxUses") or itemInst:GetAttribute("maxUses") or itemInst:GetAttribute("MaxCharges") or itemInst:GetAttribute("maxCharges"))
            local rem = itemInst and (itemInst:GetAttribute("remaining") or itemInst:GetAttribute("Remaining"))
            if not rem and itemInst and (item == "Flashlight" or item:find("Flashlight")) then
                local arm = itemInst:FindFirstChild("Right Arm") or itemInst:FindFirstChild("RightHand")
                local flInner = (arm and arm:FindFirstChild("Flashlight")) or itemInst:FindFirstChild("Flashlight", true)
                if flInner then
                    rem = flInner:GetAttribute("remaining") or flInner:GetAttribute("Remaining")
                end
            end
            local usesNum, maxUsesNum = tonumber(uses), tonumber(maxUses)
            if item == "Twist of Fate" or item:find("Twist") then
                local tofInner = (TofCombat and TofCombat.ResolveGunSubItem and TofCombat.ResolveGunSubItem(itemInst)) or itemInst
                local rawShots = (tofInner and tofInner:GetAttribute("shots"))
                if rawShots == nil and itemInst then rawShots = itemInst:GetAttribute("shots") end
                local tofHalf = (tofInner and (tofInner:GetAttribute("tofHalf") == true)) or (itemInst and (itemInst:GetAttribute("tofHalf") == true))
                local baseShots = (rawShots == nil) and 1 or (tonumber(rawShots) or 0)
                local totalBullets = baseShots + (tofHalf and 0.5 or 0)
                if totalBullets <= 0 then
                    qtyStr = " [0 bullets]"
                elseif totalBullets % 1 ~= 0 then
                    qtyStr = string.format(" [%.1f bullets]", totalBullets)
                elseif totalBullets == 1 then
                    qtyStr = " [1 bullet]"
                else
                    qtyStr = string.format(" [%d bullets]", totalBullets)
                end
            elseif usesNum then
                if item == "Bandage" or item:find("Bandage") then
                    local pct = math.clamp(math.floor((usesNum / 20.0) * 100), 0, 100)
                    qtyStr = string.format(" [%d%%]", pct)
                elseif maxUsesNum then
                    qtyStr = string.format(" [%d/%d]", usesNum, maxUsesNum)
                else
                    qtyStr = string.format(" [%d uses]", usesNum)
                end
            elseif rem and tonumber(rem) then
                local remNum = tonumber(rem)
                if item == "Flashlight" or item:find("Flashlight") then
                    local pct = math.clamp(math.floor((remNum / 20.0) * 100), 0, 100)
                    qtyStr = string.format(" [%d%%]", pct)
                elseif remNum > 0 then
                    qtyStr = string.format(" (%.1fs)", remNum)
                end
            end
            local cdSec = GetItemCooldown(player, item)
            if (item == "Twist of Fate" or item:find("Twist")) and itemInst then
                local tofInner = (TofCombat and TofCombat.ResolveGunSubItem and TofCombat.ResolveGunSubItem(itemInst)) or itemInst
                local tofState = (tofInner and tofInner:GetAttribute("tofState")) or itemInst:GetAttribute("tofState")
                local tofDur = tonumber((tofInner and tofInner:GetAttribute("tofStateDur")) or itemInst:GetAttribute("tofStateDur")) or 70
                local tofStart = tonumber((tofInner and tofInner:GetAttribute("tofStateStart")) or itemInst:GetAttribute("tofStateStart")) or 0
                if tofState == "cooldown" then
                    local remTof = math.max(0, math.ceil(tofDur - (workspace:GetServerTimeNow() - tofStart)))
                    if remTof > 0 then cdSec = remTof end
                end
            end
            local itemStr = "Item: " .. item .. qtyStr
            if cdSec > 0 then
                isItemReady = false
                itemStr = itemStr .. string.format(" (CD %ds)", cdSec)
            elseif (rem and tonumber(rem) and tonumber(rem) <= 0) or (uses and tonumber(uses) and tonumber(uses) <= 0) then
                isItemReady = false
                itemStr = itemStr .. " [Empty]"
            else
                isItemReady = true
            end
            table.insert(details, itemStr)
        else
            isItemReady = nil
        end
        local otherDetails = {}
        if player == LocalPlayer then
            local debuff = player.PlayerGui:FindFirstChild("Survivor") and player.PlayerGui.Survivor:FindFirstChild("statuseffects") and player.PlayerGui.Survivor.statuseffects:FindFirstChild("Debuff")
            local winded = debuff and debuff:FindFirstChild("Winded")
            if winded and winded.Visible then
                table.insert(details, "Exhausted")
                table.insert(otherDetails, "Exhausted")
            end
        end
        local isCarried = char:GetAttribute("IsCarried") or char:GetAttribute("BeingCarried") or char:GetAttribute("IsBeingCarried")
        if isCarried then
            local carryTime = tonumber(char:GetAttribute("RemainingCarryTime"))
            if carryTime and carryTime > 0 then
                local wStr = string.format("Wiggling: %.1fs", carryTime)
                table.insert(details, wStr)
                table.insert(otherDetails, wStr)
            end
        end
        local isHooked = char:GetAttribute("IsHooked") or char:GetAttribute("HookProgressDepleting")
        local hookProg = tonumber(char:GetAttribute("HookedProgress"))
        if isHooked and hookProg and hookProg < 100 then
            local hStr = string.format("Hook: %d%%", math.floor(hookProg))
            table.insert(details, hStr)
            table.insert(otherDetails, hStr)
        end
        local otherStr = #otherDetails > 0 and table.concat(otherDetails, " | ") or nil
        return (#details > 0 and table.concat(details, " | ") or nil), isItemReady, item, qtyStr, otherStr
    end
end
end
