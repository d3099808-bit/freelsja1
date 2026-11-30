--!nocheck
-- ᴋᴇʏʀᴏx hub | tgk @ROBLOXHVHRU
-- Stealth Loader (zero startup hooks/CoreGui probes) + Balanced B&W ClickGUI
-- Modules: Auto Fight (Weakest/Noobs), Killaura, Tier ESP (Noob=Green / Mid=White / Pro=Red), HUD (Watermark + Target HUD + FPS), God Mode

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local Stats = game:GetService("Stats")
local Workspace = game:GetService("Workspace")
local PathfindingService = game:GetService("PathfindingService")

local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

-- Cleanup previous instance cleanly without scanning CoreGui
local EnvGlobal = (type(getgenv) == "function" and getgenv()) or _G
if EnvGlobal._KEYROX_UNLOAD then
    pcall(EnvGlobal._KEYROX_UNLOAD)
    EnvGlobal._KEYROX_UNLOAD = nil
end

-- ============================================================================
-- CONFIGURATION
-- ============================================================================
local Config = {
    Brand = "ᴋᴇʏʀᴏx hub",
    TgTag = "tgk @ROBLOXHVHRU",
    ToggleKey = Enum.KeyCode.RightShift,

    AutoFight = {
        Enabled = false,
        MoveMode = "WalkTo",   -- "WalkTo" (Safe) | "SafeStep" | "TweenBehind"
        OverrideSpeed = false, -- Keep false so WalkSpeed anti-cheat never kicks
        WalkSpeed = 22,
        TweenSpeed = 34,
        AttackRange = 7,
        OrbitDist = 2.5,
        MaxSearchDist = 1200,
        StickyTarget = true,
        AvoidStrong = true,
        WeakRatio = 1.05,
        StrongRatio = 1.85,
        NoobLevelCap = 0,
        SwitchNoDmgSec = 2.8,
        RespawnGrace = 4.0,
        ArenaLock = false,
        ArenaRadius = 110,
        AttackDelay = 0.00,
        NoCooldown = true,
        AutoEquip = true,
        TouchHitbox = true,
        SimulateClick = not UserInputService.TouchEnabled,
        TargetNPCs = false,
        SkipSafeZone = true,
        TeamCheck = true,
    },

    Killaura = {
        Enabled = false,
        ChaseEnabled = true,   -- Auto-runs into point-blank fist range
        Range = 26,            -- Detection / chase radius
        HitRange = 7.5,        -- Point-blank punch range
        AttackDelay = 0.00,
        LookAtTarget = true,
        AutoEquip = true,
        TouchHitbox = true,
        SimulateClick = not UserInputService.TouchEnabled,
        SkipSafeZone = true,
        TeamCheck = true,
        ShowRing = false,
    },

    FarmKill = {
        Enabled = false,
        OnlyLowHP = true,      -- Wait underground until someone drops <= LowHPPercent
        LowHPPercent = 35,     -- Target enemies below this HP%
        UnderDepth = 3.5,      -- Studs below target (higher up near enemy feet)
        FlySpeed = 95,
        InstantSnap = false,
        SkillKey = "X",        -- Skill key to hold/tap
        HoldMode = true,       -- Hold key continuously for HoldSeconds to execute finisher
        HoldSeconds = 3.0,     -- Hold duration in seconds
        KeyDelay = 0.00,
        AlsoClick = false,
        AntiFullArena = true,  -- Blacklist arena spots that teleport player back
        ArenaBlockSec = 15,
        SkipSafeZone = true,
        TeamCheck = true,
    },

    ESP = {
        Enabled = false,       -- Safe off on load; toggle ON in menu or bind
        Chams = false,         -- Drawing-first by default; Chams optional
        ChamsFillTrans = 0.72,
        BoxType = "Corner",    -- "Corner" | "Full" | "Off"
        Skeleton = false,
        HealthBar = true,
        ShowInfo = true,
        Tracers = false,
        MaxDistance = 1500,
        TeamCheck = true,
    },

    GodMode = {
        Enabled = false,
        Mode = "HealthLock",   -- "HealthLock" | "AntiHitbox" | "Hybrid" | "DeleteHumanoid"
        AntiRagdoll = true,
        AutoEvadeLowHP = false,
        EvadeHPPercent = 35,
        WalkSpeedEnabled = false,
        WalkSpeed = 20,
        AntiAFK = true,
    },

    HUD = {
        Watermark = true,
        TargetHud = true,
        PreviewTargetHud = false,
        MobileButton = UserInputService.TouchEnabled,
        FpsBoost = false,
        UnlockFps = false,
        FpsCap = 240,
    },

    Binds = {},

    Colors = {
        Bg = Color3.fromRGB(9, 10, 14),
        Panel = Color3.fromRGB(13, 14, 19),
        Card = Color3.fromRGB(19, 21, 28),
        CardHover = Color3.fromRGB(26, 29, 38),
        Input = Color3.fromRGB(14, 16, 22),
        Border = Color3.fromRGB(38, 41, 52),
        BorderBright = Color3.fromRGB(74, 80, 100),
        Divider = Color3.fromRGB(30, 32, 42),
        TrackOff = Color3.fromRGB(36, 39, 50),
        White = Color3.fromRGB(255, 255, 255),
        Accent = Color3.fromRGB(232, 236, 248),
        AccentAlt = Color3.fromRGB(152, 166, 198),
        Text = Color3.fromRGB(238, 240, 246),
        Muted = Color3.fromRGB(134, 140, 158),
        Noob = Color3.fromRGB(74, 222, 128),
        Mid = Color3.fromRGB(235, 235, 242),
        Pro = Color3.fromRGB(244, 72, 86),
    },
}

-- ============================================================================
-- STATE & CACHES (ZERO RISKY STARTUP CALLS)
-- ============================================================================
local Unloaded = false
local Connections = {}
local OtherPlayers = {}
local PlayerCache = {}
local ESPObjects = {}
local CachedMyChar = nil
local CachedMyHRP = nil
local CachedMyHum = nil
local CurrentTargetInfo = nil
local LastAutoAttack = 0
local LastAuraAttack = 0
local LastJumpTick = 0
local GodDisabledDead = false
local SavedHumanoid = nil
local SavedPartFlags = {}
local SavedWalkSpeed = nil
local RingDraw = nil
local AuraRingParts = 36
local MenuVisible = true
local MainMenuRef = nil
local IsBinding = false
local BindRegistry = {}
local NotifyFn = nil
local SavedLightingGfx = nil
local CachedVIM = nil

local TI_Fast = TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local function track(conn)
    table.insert(Connections, conn)
    return conn
end

local function tween(obj, info, props)
    local t = TweenService:Create(obj, info, props)
    t:Play()
    return t
end

-- Stealth GUI mounting: gethui() -> protect_gui + CoreGui -> PlayerGui (no Folder probe!)
local function mountGuiStealth(gui)
    if type(gethui) == "function" then
        local ok, h = pcall(gethui)
        if ok and typeof(h) == "Instance" then
            gui.Parent = h
            return h
        end
    end
    local prot = (type(syn) == "table" and syn.protect_gui) or protect_gui or protectgui
    if type(prot) == "function" then
        pcall(prot, gui)
    end
    local okCore = pcall(function()
        local cg = game:GetService("CoreGui")
        gui.Parent = cg
    end)
    if okCore and gui.Parent then
        return gui.Parent
    end
    local pg = LocalPlayer and LocalPlayer:FindFirstChildOfClass("PlayerGui")
    if pg then
        gui.Parent = pg
        return pg
    end
    return nil
end

do
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer then
            table.insert(OtherPlayers, p)
        end
    end
end

track(Players.PlayerAdded:Connect(function(p)
    if p ~= LocalPlayer and not table.find(OtherPlayers, p) then
        table.insert(OtherPlayers, p)
    end
end))

track(Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
    Camera = Workspace.CurrentCamera
end))

-- ============================================================================
-- PLAYER / POWER / LEVEL TIER ANALYZER + SAFEZONE DETECTION
-- ============================================================================
local StatKeyWeights = {
    level = 1000, lvl = 1000, lv = 1000,
    rebirth = 50000, rebirths = 50000, prestige = 50000,
    rank = 2500, stage = 2000, tier = 2000,
    power = 2, strength = 2, str = 2, damage = 5, dmg = 5,
    kills = 40, wins = 50, ko = 40, bounty = 2, mastery = 50,
    aura = 2, punch = 2, sword = 2, xp = 0.05, exp = 0.05,
}

local SuffixMult = { k = 1e3, m = 1e6, b = 1e9, t = 1e12, q = 1e15, qa = 1e15, qi = 1e18 }
local function parseStatNumber(raw)
    if type(raw) == "number" then return raw end
    if type(raw) ~= "string" then return nil end
    local numStr, suf = raw:gsub(",", ""):match("([%d%.]+)%s*([%a]*)")
    local n = tonumber(numStr)
    if not n then return nil end
    local mul = suf and SuffixMult[string.lower(suf)] or 1
    return n * (mul or 1)
end

local function scoreNameAndVal(lname, val, bestLevel, bestScore, hadKeyword)
    if not val or val < 0 then return bestLevel, bestScore, hadKeyword end
    local w = StatKeyWeights[lname]
    if w then
        hadKeyword = true
        bestScore += val * w
        if (lname == "level" or lname == "lvl" or lname == "lv") and (not bestLevel or val > bestLevel) then
            bestLevel = val
        end
        return bestLevel, bestScore, hadKeyword
    end
    for key, kw in pairs(StatKeyWeights) do
        if lname:find(key, 1, true) then
            hadKeyword = true
            bestScore += val * kw
            if (key == "level" or key == "lvl") and (not bestLevel or val > bestLevel) then
                bestLevel = val
            end
            return bestLevel, bestScore, hadKeyword
        end
    end
    return bestLevel, bestScore, hadKeyword
end

local function extractContainerStats(container, allowAnyNumeric)
    if not container then return nil, 0 end
    local bestLevel, bestScore, hadKeyword = nil, 0, false
    local fallbackSum = 0
    for _, child in ipairs(container:GetChildren()) do
        if child:IsA("IntValue") or child:IsA("NumberValue") or child:IsA("StringValue") then
            local val = parseStatNumber(child.Value)
            if val and val >= 0 then
                fallbackSum += val
                bestLevel, bestScore, hadKeyword = scoreNameAndVal(string.lower(child.Name), val, bestLevel, bestScore, hadKeyword)
            end
        end
    end
    if not hadKeyword and allowAnyNumeric and fallbackSum > 0 then
        bestScore += fallbackSum
    end
    return bestLevel, bestScore
end

local function extractAttributeStats(inst)
    if not inst then return nil, 0 end
    local bestLevel, bestScore = nil, 0
    for k, v in pairs(inst:GetAttributes()) do
        local num = parseStatNumber(v)
        if num and num >= 0 then
            bestLevel, bestScore = scoreNameAndVal(string.lower(k), num, bestLevel, bestScore, true)
        end
    end
    return bestLevel, bestScore
end

local function extractOverheadLevel(char)
    if not char then return nil end
    for _, partName in ipairs({ "Head", "HumanoidRootPart", "UpperTorso", "Torso" }) do
        local p = char:FindFirstChild(partName)
        if p then
            for _, g in ipairs(p:GetChildren()) do
                if g:IsA("BillboardGui") then
                    for _, d in ipairs(g:GetDescendants()) do
                        if d:IsA("TextLabel") and d.Text ~= "" then
                            local lt = string.lower(d.Text)
                            if lt:find("lv") or lt:find("lvl") or lt:find("level") or lt:find("power") or lt:find("rank") then
                                local n = parseStatNumber(d.Text)
                                if n and n >= 1 then return n end
                            end
                        end
                    end
                end
            end
        end
    end
    return nil
end

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local function measurePlayerPower(player, char, hum)
    local totalScore = 0
    local detectedLevel = nil

    if player then
        local ls = player:FindFirstChild("leaderstats")
        if ls then
            local lv, sc = extractContainerStats(ls, true)
            if lv then detectedLevel = lv end
            totalScore += sc
        end
        for _, folderName in ipairs({ "Stats", "Data", "PlayerData", "Values", "Profile", "PlayerStats" }) do
            local sub = player:FindFirstChild(folderName)
            if sub then
                local lv, sc = extractContainerStats(sub, true)
                if lv and not detectedLevel then detectedLevel = lv end
                totalScore += sc
            end
        end
        local aLv, aSc = extractAttributeStats(player)
        if aLv and not detectedLevel then detectedLevel = aLv end
        totalScore += aSc

        for _, rsName in ipairs({ "Players", "PlayerData", "Stats", "Data" }) do
            local rsDir = ReplicatedStorage:FindFirstChild(rsName)
            local pData = rsDir and (rsDir:FindFirstChild(player.Name) or rsDir:FindFirstChild(tostring(player.UserId)))
            if pData then
                local lv, sc = extractContainerStats(pData, false)
                if lv and not detectedLevel then detectedLevel = lv end
                totalScore += sc
            end
        end
    end

    if char then
        local cLv, cSc = extractAttributeStats(char)
        if cLv and not detectedLevel then detectedLevel = cLv end
        totalScore += cSc
        if not detectedLevel then
            local bbLv = extractOverheadLevel(char)
            if bbLv then
                detectedLevel = bbLv
                totalScore += bbLv * 1000
            end
        end
    end

    local maxHp = (hum and hum.MaxHealth > 0) and hum.MaxHealth or 100
    totalScore += maxHp * 0.5
    return detectedLevel, totalScore
end

local function computeIsTeammate(player)
    if not player or player == LocalPlayer then return false end
    if LocalPlayer.Team and player.Team then
        return LocalPlayer.Team == player.Team
    end
    if LocalPlayer.TeamColor and player.TeamColor and (not LocalPlayer.Neutral or not player.Neutral) then
        if LocalPlayer.TeamColor == player.TeamColor then return true end
    end
    local myAttr = LocalPlayer:GetAttribute("Team") or LocalPlayer:GetAttribute("TeamName")
    local theirAttr = player:GetAttribute("Team") or player:GetAttribute("TeamName")
    if myAttr ~= nil and theirAttr ~= nil then
        return myAttr == theirAttr
    end
    return false
end

local MyPowerScore, MyPowerLevel, MyPowerTick = 100, nil, 0
local MinLobbyScore = math.huge
local function getMyPower(now)
    if (now - MyPowerTick) >= 1.0 then
        MyPowerTick = now
        local lv, sc = measurePlayerPower(LocalPlayer, CachedMyChar, CachedMyHum)
        MyPowerLevel = lv
        MyPowerScore = math.max(sc, 1)
    end
    return MyPowerLevel, MyPowerScore
end

local function classifyTier(detectedLevel, powerScore, now)
    if Config.AutoFight.NoobLevelCap > 0 and detectedLevel ~= nil then
        if detectedLevel <= Config.AutoFight.NoobLevelCap then
            return "Noob"
        elseif detectedLevel >= Config.AutoFight.NoobLevelCap * 2 then
            return "Pro"
        end
        return "Mid"
    end
    local _, myScore = getMyPower(now)
    local ratio = powerScore / math.max(myScore, 1)
    if ratio <= Config.AutoFight.WeakRatio or (MinLobbyScore < math.huge and powerScore <= MinLobbyScore * 1.25 and ratio < Config.AutoFight.StrongRatio) then
        return "Noob"
    elseif ratio >= Config.AutoFight.StrongRatio then
        return "Pro"
    end
    return "Mid"
end

-- Safe Zone, Spawn & Arena Scanner
local SafeZoneParts = {}
local SpawnParts = {}
local LastSafeScan = 0
local ImmuneUntil = {} -- [Player or Char] = timestamp
local ArenaCenter = nil

local function refreshSafeZoneParts(now)
    if (now - LastSafeScan) < 5.0 then return end
    LastSafeScan = now
    table.clear(SafeZoneParts)
    table.clear(SpawnParts)
    for _, inst in ipairs(Workspace:GetDescendants()) do
        if inst:IsA("SpawnLocation") then
            table.insert(SpawnParts, inst)
        elseif inst:IsA("BasePart") and inst.Size.X <= 180 and inst.Size.Z <= 180 and inst.Size.Y <= 120 then
            local ln = string.lower(inst.Name)
            if not ln:find("baseplate") and not ln:find("floor") and not ln:find("ground") and not ln:find("wall") then
                if ln:find("safezone") or ln:find("safe_zone") or ln:find("safearea") or ln:find("nopvp") or ln:find("greenzone") or ln:find("lobby") then
                    table.insert(SafeZoneParts, inst)
                elseif inst.Parent and (inst.Parent:IsA("Model") or inst.Parent:IsA("Folder")) then
                    local pn = string.lower(inst.Parent.Name)
                    if pn:find("safezone") or pn:find("safearea") or pn:find("nopvp") or pn:find("lobby") then
                        table.insert(SafeZoneParts, inst)
                    end
                end
            end
        end
    end
end

local SafeBoolNames = { "SafeZone", "InSafeZone", "Safe", "IsSafe", "Protected", "NoPvP", "Immunity", "Invincible", "GodMode", "SpawnProtection" }
local function hasSafeFlag(inst)
    if not inst then return false end
    for _, key in ipairs(SafeBoolNames) do
        local attr = inst:GetAttribute(key)
        if attr == true then return true end
        local child = inst:FindFirstChild(key)
        if child and child:IsA("BoolValue") and child.Value == true then return true end
    end
    if inst:GetAttribute("PvP") == false or inst:GetAttribute("CanDamage") == false then return true end
    local pvp = inst:FindFirstChild("PvP")
    if pvp and pvp:IsA("BoolValue") and pvp.Value == false then return true end
    return false
end

local function isInSafeZone(player, char, hrp, now, entry)
    if char:FindFirstChildOfClass("ForceField") then return true end
    if hasSafeFlag(player) or hasSafeFlag(char) then return true end
    local pos = hrp and hrp.Position
    if not pos then return false end
    local myPos = CachedMyHRP and CachedMyHRP.Position or nil

    -- Arena Lock boundary check
    if Config.AutoFight.ArenaLock and ArenaCenter then
        if (pos - ArenaCenter).Magnitude > Config.AutoFight.ArenaRadius then
            return true
        end
    end

    -- Respawn grace & sitting idle at spawn pad (prevents running to spawn after killing a target)
    if entry and entry.SpawnedAt then
        local age = now - entry.SpawnedAt
        if age < Config.AutoFight.RespawnGrace then
            return true
        end
        if age < 15 and entry.SpawnOrigin and (pos - entry.SpawnOrigin).Magnitude < 14 then
            if not myPos or (myPos - entry.SpawnOrigin).Magnitude > 22 then
                return true
            end
        end
    end

    refreshSafeZoneParts(now)
    for _, part in ipairs(SafeZoneParts) do
        if part.Parent then
            local rel = part.CFrame:PointToObjectSpace(pos)
            local half = part.Size * 0.5
            if math.abs(rel.X) <= (half.X + 1.0) and math.abs(rel.Z) <= (half.Z + 1.0)
                and rel.Y >= (-half.Y - 3) and rel.Y <= (half.Y + 14) then
                local myInside = false
                if myPos and (part.Size.X > 60 or part.Size.Z > 60) then
                    local mrel = part.CFrame:PointToObjectSpace(myPos)
                    if math.abs(mrel.X) <= (half.X + 1.0) and math.abs(mrel.Z) <= (half.Z + 1.0) then
                        myInside = true
                    end
                end
                if not myInside then return true end
            end
        end
    end

    for _, sp in ipairs(SpawnParts) do
        if sp.Parent then
            local spPos = sp.Position
            local rad = math.max(sp.Size.X, sp.Size.Z) * 0.5 + 10
            if (Vector2.new(pos.X - spPos.X, pos.Z - spPos.Z)).Magnitude <= rad and math.abs(pos.Y - spPos.Y) <= 14 then
                if not myPos or (myPos - spPos).Magnitude > (rad + 8) then
                    return true
                end
            end
        end
    end
    return false
end

local function getPlayerEntry(player, now)
    local t = now or os.clock()
    local entry = PlayerCache[player]
    if not entry then
        entry = { TeamTick = 0, PowerTick = 0, IsTeam = false, Level = nil, PowerScore = 50, Tier = "Mid", SpawnedAt = 0, SpawnOrigin = nil }
        PlayerCache[player] = entry
    end
    local char = player.Character
    if char ~= entry.Char then
        entry.Char = char
        entry.HRP = char and char:FindFirstChild("HumanoidRootPart") or nil
        entry.Hum = char and char:FindFirstChildOfClass("Humanoid") or nil
        entry.Head = char and char:FindFirstChild("Head") or nil
        entry.TeamTick = 0
        entry.PowerTick = 0
        entry.SpawnedAt = t
        entry.SpawnOrigin = entry.HRP and entry.HRP.Position or nil
    elseif char then
        if not entry.HRP or entry.HRP.Parent ~= char then entry.HRP = char:FindFirstChild("HumanoidRootPart") end
        if not entry.Hum or entry.Hum.Parent ~= char then entry.Hum = char:FindFirstChildOfClass("Humanoid") end
        if not entry.Head or entry.Head.Parent ~= char then entry.Head = char:FindFirstChild("Head") end
        if not entry.SpawnOrigin and entry.HRP then
            entry.SpawnOrigin = entry.HRP.Position
        end
    end

    if (t - entry.TeamTick) >= 1.25 then
        entry.TeamTick = t
        entry.IsTeam = computeIsTeammate(player)
    end
    if (t - entry.PowerTick) >= 1.0 then
        entry.PowerTick = t
        local lv, sc = measurePlayerPower(player, char, entry.Hum)
        entry.Level = lv
        entry.PowerScore = sc
        if sc < MinLobbyScore then MinLobbyScore = sc end
        entry.Tier = classifyTier(lv, sc, t)
    end
    return entry
end

local function getTierColor(tier)
    if tier == "Noob" then return Config.Colors.Noob end
    if tier == "Pro" then return Config.Colors.Pro end
    return Config.Colors.Mid
end

local function formatPowerBadge(entry)
    local tag = (entry.Tier == "Noob") and "NOOB" or ((entry.Tier == "Pro") and "PRO" or "MID")
    if entry.Level ~= nil then
        return string.format("[%s Lv.%d]", tag, math.floor(entry.Level))
    end
    return string.format("[%s]", tag)
end

-- ============================================================================
-- COMBAT HELPERS (TOOL ACTIVATE + TOUCH HITBOX + SAFE M1 PRESS)
-- ============================================================================
local function isCursorOverMenu()
    if not MenuVisible or not MainMenuRef or not MainMenuRef.Visible then return false end
    local mp = UserInputService:GetMouseLocation()
    local pos = MainMenuRef.AbsolutePosition
    local sz = MainMenuRef.AbsoluteSize
    return mp.X >= pos.X and mp.X <= (pos.X + sz.X) and mp.Y >= pos.Y and mp.Y <= (pos.Y + sz.Y)
end

local TouchLimbNames = { "RightHand", "LeftHand", "Right Arm", "Left Arm", "RightFoot", "LeftFoot", "Right Leg", "Left Leg", "HumanoidRootPart" }
local function triggerTouchHit(myChar, tool, targetChar)
    if not myChar or not targetChar or type(firetouchinterest) ~= "function" then return end

    local tgtHRP = targetChar:FindFirstChild("HumanoidRootPart")
    local tgtHead = targetChar:FindFirstChild("Head")
    local tgtPart = tgtHRP or tgtHead
    if not tgtPart then return end

    local handle = tool and (tool:FindFirstChild("Handle") or tool:FindFirstChildWhichIsA("BasePart"))
    if handle and handle:IsA("BasePart") then
        pcall(function()
            firetouchinterest(handle, tgtPart, 0)
            firetouchinterest(handle, tgtPart, 1)
            if tgtHead and tgtHead ~= tgtPart then
                firetouchinterest(handle, tgtHead, 0)
                firetouchinterest(handle, tgtHead, 1)
            end
        end)
    end
    for _, limbName in ipairs(TouchLimbNames) do
        local limb = myChar:FindFirstChild(limbName)
        if limb and limb:IsA("BasePart") then
            pcall(function()
                firetouchinterest(limb, tgtPart, 0)
                firetouchinterest(limb, tgtPart, 1)
            end)
        end
    end
end

local CooldownNumKeys = { "Cooldown", "AttackCooldown", "PunchCooldown", "SwingCooldown", "HitCooldown", "Delay", "FireRate", "WaitTime", "SwingDelay", "CD" }
local CooldownFalseKeys = { "Debounce", "Attacking", "OnCooldown", "SwingCD", "PunchCD", "CD", "CooldownActive" }
local function clearCooldownOnInst(inst)
    if not inst then return end
    for _, k in ipairs(CooldownNumKeys) do
        local a = inst:GetAttribute(k)
        if type(a) == "number" and a > 0 then pcall(function() inst:SetAttribute(k, 0) end) end
        local v = inst:FindFirstChild(k)
        if v and (v:IsA("NumberValue") or v:IsA("IntValue")) and v.Value > 0 then v.Value = 0 end
    end
    for _, k in ipairs(CooldownFalseKeys) do
        if inst:GetAttribute(k) == true then pcall(function() inst:SetAttribute(k, false) end) end
        local v = inst:FindFirstChild(k)
        if v and v:IsA("BoolValue") and v.Value == true then v.Value = false end
    end
    if inst:GetAttribute("CanAttack") == false then pcall(function() inst:SetAttribute("CanAttack", true) end) end
    local ca = inst:FindFirstChild("CanAttack")
    if ca and ca:IsA("BoolValue") and ca.Value == false then ca.Value = true end
end

local function equipWeaponIfNeeded(char, hum, allowAuto)
    if not char then return nil end
    local tool = char:FindFirstChildOfClass("Tool")
    if tool or not allowAuto then return tool end
    local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
    local first = bp and bp:FindFirstChildOfClass("Tool")
    if first and hum then
        pcall(function() hum:EquipTool(first) end)
        return char:FindFirstChildOfClass("Tool") or first
    end
    return nil
end

local function performAttack(myChar, myHum, targetChar, autoEquip, useTouch, allowClick)
    local tool = equipWeaponIfNeeded(myChar, myHum, autoEquip)
    if Config.AutoFight.NoCooldown then
        clearCooldownOnInst(tool)
        clearCooldownOnInst(myChar)
        clearCooldownOnInst(LocalPlayer)
    end
    if tool then
        pcall(function() tool:Activate() end)
    end
    if useTouch and targetChar then
        triggerTouchHit(myChar, tool, targetChar)
    end
    -- Skip synthetic screen clicks on mobile (prevents opening Delta/executor menu on tap)
    if allowClick and not isCursorOverMenu() then
        if type(mouse1click) == "function" then
            pcall(mouse1click)
        elseif type(mouse1press) == "function" and type(mouse1release) == "function" then
            pcall(mouse1press)
            pcall(mouse1release)
        elseif Camera then
            if CachedVIM == nil then
                local ok, svc = pcall(function() return game:GetService("VirtualInputManager") end)
                CachedVIM = ok and svc or false
            end
            if CachedVIM then
                local vp = Camera.ViewportSize
                pcall(function()
                    CachedVIM:SendMouseButtonEvent(vp.X * 0.5, vp.Y * 0.5, 0, true, game, 1)
                    CachedVIM:SendMouseButtonEvent(vp.X * 0.5, vp.Y * 0.5, 0, false, game, 1)
                end)
            end
        end
    end
end

-- ============================================================================
-- FEATURE: AUTO FIGHT (HUNT WEAKEST / NOVICES + SAFEZONE SWITCH)
-- ============================================================================
local CachedNPCTargets = {}
local LastNPCScan = 0
local AFTrack = { Char = nil, LastHP = 0, LastDmgTick = 0, Swings = 0, BestDist = math.huge, ProgressTick = 0 }

local NavParams = RaycastParams.new()
NavParams.FilterType = Enum.RaycastFilterType.Exclude
NavParams.RespectCanCollide = true
local NavFilter = { nil, nil }

local NavPath = PathfindingService:CreatePath({
    AgentRadius = 2.5,
    AgentHeight = 5.0,
    AgentCanJump = true,
    AgentCanClimb = true,
    WaypointSpacing = 6,
})
local NavWaypoints = nil
local NavIdx = 1
local NavComputing = false
local NavLastCalc = 0
local NavTargetChar = nil
local NavGoalPos = nil

local function clearNavPath()
    NavWaypoints = nil
    NavIdx = 1
    NavTargetChar = nil
    NavGoalPos = nil
end

local function triggerAsyncPath(myPos, tPos, tChar, now)
    if NavComputing or (now - NavLastCalc) < 0.45 then return end
    NavComputing = true
    NavLastCalc = now
    NavTargetChar = tChar
    NavGoalPos = tPos
    task.spawn(function()
        local ok = pcall(function()
            NavPath:ComputeAsync(myPos, tPos)
        end)
        if ok and NavPath.Status == Enum.PathStatus.Success and NavTargetChar == tChar then
            local wps = NavPath:GetWaypoints()
            if #wps >= 2 then
                NavWaypoints = wps
                NavIdx = 2
            else
                NavWaypoints = nil
            end
        elseif NavTargetChar == tChar then
            NavWaypoints = nil
        end
        NavComputing = false
    end)
end

local SideAngles = { math.rad(45), math.rad(-45), math.rad(85), math.rad(-85) }
local function computeWhiskerDir(myPos, fwdDir)
    local bestDir, bestClear = nil, 0
    for _, ang in ipairs(SideAngles) do
        local c, s = math.cos(ang), math.sin(ang)
        local testDir = Vector3.new(fwdDir.X * c - fwdDir.Z * s, 0, fwdDir.X * s + fwdDir.Z * c)
        local hit = Workspace:Raycast(myPos + Vector3.new(0, 1.0, 0), testDir * 12, NavParams)
        local clr = hit and hit.Distance or 12
        if clr > bestClear then
            bestClear = clr
            bestDir = testDir
        end
    end
    return (bestClear >= 3.5) and bestDir or nil
end

local function computeNavMovePoint(myChar, myHRP, myHum, tChar, tPos, approachPos, dist, now)
    local myPos = myHRP.Position
    if NavTargetChar ~= tChar then
        clearNavPath()
        NavTargetChar = tChar
    end

    NavFilter[1] = myChar
    NavFilter[2] = tChar
    NavParams.FilterDescendantsInstances = NavFilter

    local flatVec = Vector3.new(tPos.X - myPos.X, 0, tPos.Z - myPos.Z)
    local flatDist = flatVec.Magnitude
    local flatDir = (flatDist > 0.1) and (flatVec / flatDist) or Vector3.new(0, 0, -1)

    -- Check direct path clearance
    local blocked = false
    if flatDist > 3 then
        local rayLen = math.min(flatDist, 45)
        local hitMid = Workspace:Raycast(myPos + Vector3.new(0, 1.2, 0), flatDir * rayLen, NavParams)
        if hitMid then
            blocked = true
        end
    end

    if not blocked and math.abs(tPos.Y - myPos.Y) <= 6 then
        NavWaypoints = nil
        return approachPos
    end

    -- Obstacle detected: compute/follow PathfindingService waypoints
    local goalMoved = NavGoalPos and (tPos - NavGoalPos).Magnitude > 8
    if not NavWaypoints or goalMoved or (now - NavLastCalc) >= 0.75 then
        triggerAsyncPath(myPos, tPos, tChar, now)
    end

    if NavWaypoints then
        while NavIdx <= #NavWaypoints do
            local wp = NavWaypoints[NavIdx]
            local dx = wp.Position.X - myPos.X
            local dz = wp.Position.Z - myPos.Z
            if (dx * dx + dz * dz) < 18 and math.abs(wp.Position.Y - myPos.Y) < 7 then
                NavIdx += 1
            else
                break
            end
        end
        local wp = NavWaypoints[NavIdx]
        if wp then
            if wp.Action == Enum.PathWaypointAction.Jump and (now - LastJumpTick) >= 0.55 then
                LastJumpTick = now
                myHum.Jump = true
            end
            return wp.Position
        end
    end

    -- Immediate whisker side-steering while path computes or if NoPath
    if blocked then
        local side = computeWhiskerDir(myPos, flatDir)
        if side then
            return myPos + side * 12
        end
    end
    return approachPos
end

local LockedAFPlr, LockedAFChar = nil, nil

local function isCandidateValid(player, e, myPos, now, skipSafe, maxDist)
    if not e or not e.Char or not e.HRP or not e.Hum or e.Hum.Health <= 0 then return false, math.huge end
    local immuneEnd = ImmuneUntil[e.Char] or (player and ImmuneUntil[player]) or 0
    if now < immuneEnd then return false, math.huge end
    if skipSafe and isInSafeZone(player, e.Char, e.HRP, now, e) then return false, math.huge end
    local dist = (e.HRP.Position - myPos).Magnitude
    if dist > maxDist then return false, math.huge end
    return true, dist
end

local function getWeakestTarget(myPos, now)
    local bestEntry, bestPlayer, bestChar, bestHRP, bestHum, bestScore = nil, nil, nil, nil, nil, math.huge
    local fbEntry, fbPlayer, fbChar, fbHRP, fbHum, fbScore = nil, nil, nil, nil, nil, math.huge
    local maxDist = Config.AutoFight.MaxSearchDist
    local avoidStrong = Config.AutoFight.AvoidStrong
    local skipSafe = Config.AutoFight.SkipSafeZone
    local teamCheck = Config.AutoFight.TeamCheck

    -- 1. Sticky Target Lock: stay on current target until dead, SafeZone/Spawn, or timeout
    if Config.AutoFight.StickyTarget and LockedAFChar and LockedAFChar.Parent then
        local lockE = LockedAFPlr and getPlayerEntry(LockedAFPlr, now) or nil
        if lockE and lockE.Char == LockedAFChar then
            local ok, lockDist = isCandidateValid(LockedAFPlr, lockE, myPos, now, skipSafe, maxDist)
            if ok and not (teamCheck and lockE.IsTeam) then
                -- Check only if another valid target is literally point-blank (<10 studs) while we are far (>45)
                if lockDist > 45 then
                    for _, player in ipairs(OtherPlayers) do
                        if player ~= LockedAFPlr then
                            local ce = getPlayerEntry(player, now)
                            if not (teamCheck and ce.IsTeam) and not (avoidStrong and ce.Tier == "Pro") then
                                local cok, cdist = isCandidateValid(player, ce, myPos, now, skipSafe, 10)
                                if cok and cdist <= 10 then
                                    LockedAFPlr = player
                                    LockedAFChar = ce.Char
                                    return player, ce, ce.Char, ce.HRP, ce.Hum
                                end
                            end
                        end
                    end
                end
                return LockedAFPlr, lockE, lockE.Char, lockE.HRP, lockE.Hum
            end
        end
        LockedAFPlr = nil
        LockedAFChar = nil
    end

    -- 2. Pick weakest available player outside Spawn / SafeZone
    for _, player in ipairs(OtherPlayers) do
        local e = getPlayerEntry(player, now)
        if not (teamCheck and e.IsTeam) then
            local ok, dist = isCandidateValid(player, e, myPos, now, skipSafe, maxDist)
            if ok then
                local tierWeight = (e.Tier == "Noob") and 0 or ((e.Tier == "Mid") and 1e12 or 1e15)
                local score = tierWeight + (e.PowerScore * 10000) + dist
                if not (avoidStrong and e.Tier == "Pro") then
                    if score < bestScore then
                        bestScore = score; bestEntry = e; bestPlayer = player
                        bestChar = e.Char; bestHRP = e.HRP; bestHum = e.Hum
                    end
                elseif score < fbScore then
                    fbScore = score; fbEntry = e; fbPlayer = player
                    fbChar = e.Char; fbHRP = e.HRP; fbHum = e.Hum
                end
            end
        end
    end

    if not bestChar and fbChar and not avoidStrong then
        bestPlayer, bestEntry, bestChar, bestHRP, bestHum = fbPlayer, fbEntry, fbChar, fbHRP, fbHum
    end

    if Config.AutoFight.TargetNPCs and not bestChar then
        if (now - LastNPCScan) >= 1.5 then
            LastNPCScan = now
            table.clear(CachedNPCTargets)
            for _, inst in ipairs(Workspace:GetDescendants()) do
                if inst:IsA("Humanoid") and inst.Health > 0 and inst.Parent and inst.Parent:IsA("Model") then
                    if not Players:GetPlayerFromCharacter(inst.Parent) and inst.Parent ~= CachedMyChar then
                        local hrp = inst.Parent:FindFirstChild("HumanoidRootPart") or inst.Parent.PrimaryPart
                        if hrp then
                            table.insert(CachedNPCTargets, { Char = inst.Parent, HRP = hrp, Hum = inst })
                        end
                    end
                end
            end
        end
        for _, npc in ipairs(CachedNPCTargets) do
            if npc.Char.Parent and npc.Hum.Health > 0 and npc.HRP.Parent then
                local immuneEnd = ImmuneUntil[npc.Char] or 0
                if now >= immuneEnd and not (skipSafe and isInSafeZone(nil, npc.Char, npc.HRP, now, nil)) then
                    local dist = (npc.HRP.Position - myPos).Magnitude
                    if dist <= maxDist then
                        local score = (npc.Hum.MaxHealth * 100) + dist
                        if score < bestScore then
                            bestScore = score
                            bestChar = npc.Char
                            bestHRP = npc.HRP
                            bestHum = npc.Hum
                        end
                    end
                end
            end
        end
    end

    if not bestChar and fbChar then
        bestPlayer, bestEntry, bestChar, bestHRP, bestHum = fbPlayer, fbEntry, fbChar, fbHRP, fbHum
    end

    LockedAFPlr = bestPlayer
    LockedAFChar = bestChar
    return bestPlayer, bestEntry, bestChar, bestHRP, bestHum
end

local function updateAutoFight(dt, now)
    if not Config.AutoFight.Enabled then
        AFTrack.Char = nil
        AFTrack.Swings = 0
        LockedAFPlr = nil
        LockedAFChar = nil
        clearNavPath()
        return nil
    end
    local myChar, myHRP, myHum = CachedMyChar, CachedMyHRP, CachedMyHum
    if not myChar or not myHRP or not myHum or myHum.Health <= 0 then return nil end

    local plr, entry, tChar, tHRP, tHum = getWeakestTarget(myHRP.Position, now)
    if not tChar or not tHRP or not tHum then
        AFTrack.Char = nil
        AFTrack.Swings = 0
        clearNavPath()
        return nil
    end

    local tPos = tHRP.Position
    local myPos = myHRP.Position
    local dist = (tPos - myPos).Magnitude
    local approachPos = (dist > Config.AutoFight.AttackRange + 1.5) and tPos or (tPos - (tHRP.CFrame.LookVector * Config.AutoFight.OrbitDist))

    if AFTrack.Char ~= tChar then
        AFTrack.Char = tChar
        AFTrack.LastHP = tHum.Health
        AFTrack.LastDmgTick = now
        AFTrack.Swings = 0
        AFTrack.BestDist = dist
        AFTrack.ProgressTick = now
    else
        if dist < (AFTrack.BestDist - 2.5) or dist <= (Config.AutoFight.AttackRange + 2) then
            AFTrack.BestDist = math.min(AFTrack.BestDist, dist)
            AFTrack.ProgressTick = now
        elseif (now - AFTrack.ProgressTick) >= 3.5 then
            ImmuneUntil[tChar] = now + 8
            if plr then ImmuneUntil[plr] = now + 8 end
            AFTrack.Char = nil
            AFTrack.Swings = 0
            LockedAFPlr = nil
            LockedAFChar = nil
            clearNavPath()
            return nil
        end

        if tHum.Health < (AFTrack.LastHP - 0.05) then
            AFTrack.LastHP = tHum.Health
            AFTrack.LastDmgTick = now
            AFTrack.Swings = 0
        elseif dist > (Config.AutoFight.AttackRange + 2.5) or isCursorOverMenu() then
            AFTrack.LastDmgTick = now
        elseif AFTrack.Swings >= 5 and (now - AFTrack.LastDmgTick) >= Config.AutoFight.SwitchNoDmgSec then
            ImmuneUntil[tChar] = now + 6
            if plr then ImmuneUntil[plr] = now + 6 end
            AFTrack.Char = nil
            AFTrack.Swings = 0
            LockedAFPlr = nil
            LockedAFChar = nil
            clearNavPath()
            return nil
        end
    end

    local mode = Config.AutoFight.MoveMode
    if mode == "TweenBehind" then
        local goalPos = tPos - (tHRP.CFrame.LookVector * Config.AutoFight.OrbitDist)
        local toGoal = goalPos - myPos
        local gDist = toGoal.Magnitude
        if gDist > 1.2 then
            local step = math.min(gDist, Config.AutoFight.TweenSpeed * dt)
            local nextPos = myPos + (toGoal.Unit * step)
            myHRP.AssemblyLinearVelocity = Vector3.zero
            myHRP.CFrame = CFrame.lookAt(nextPos, Vector3.new(tPos.X, nextPos.Y, tPos.Z))
        else
            myHRP.CFrame = CFrame.lookAt(myPos, Vector3.new(tPos.X, myPos.Y, tPos.Z))
        end
    else
        if Config.AutoFight.OverrideSpeed then
            myHum.WalkSpeed = Config.AutoFight.WalkSpeed
        end
        local moveTarget = computeNavMovePoint(myChar, myHRP, myHum, tChar, tPos, approachPos, dist, now)
        myHum:MoveTo(moveTarget)
        if mode == "SafeStep" and myHum.MoveDirection.Magnitude > 0.1 then
            local extraSpeed = math.max(0, Config.AutoFight.WalkSpeed - myHum.WalkSpeed)
            if extraSpeed > 0 then
                myHRP.CFrame = myHRP.CFrame + (myHum.MoveDirection * (extraSpeed * dt))
            end
        end
        if dist <= Config.AutoFight.AttackRange + 1 then
            local flat = Vector3.new(tPos.X - myPos.X, 0, tPos.Z - myPos.Z)
            if flat.Magnitude > 0.4 then
                myHRP.CFrame = CFrame.lookAt(myPos, myPos + flat.Unit)
            end
        end
    end

    if dist <= Config.AutoFight.AttackRange + 1 and (now - LastAutoAttack) >= Config.AutoFight.AttackDelay then
        LastAutoAttack = now
        AFTrack.Swings += 1
        performAttack(myChar, myHum, tChar, Config.AutoFight.AutoEquip, Config.AutoFight.TouchHitbox, Config.AutoFight.SimulateClick)
    end

    return {
        Name = plr and plr.Name or tChar.Name,
        DisplayName = plr and plr.DisplayName or tChar.Name,
        UserId = plr and plr.UserId or 0,
        Tier = entry and entry.Tier or "Noob",
        PowerLabel = entry and formatPowerBadge(entry) or "[NPC]",
        HP = tHum.Health,
        MaxHP = math.max(tHum.MaxHealth, 1),
        Dist = dist,
    }
end

-- ============================================================================
-- FEATURE: KILLAURA (CHASE INTO POINT-BLANK + MULTI-TARGET CLOSEST)
-- ============================================================================
local function updateKillaura(now)
    if not Config.Killaura.Enabled then return nil end
    local myChar, myHRP, myHum = CachedMyChar, CachedMyHRP, CachedMyHum
    if not myChar or not myHRP or not myHum or myHum.Health <= 0 then return nil end

    local myPos = myHRP.Position
    local bestPlr, bestEntry, bestChar, bestHRP, bestHum, bestDist = nil, nil, nil, nil, nil, Config.Killaura.Range

    for _, player in ipairs(OtherPlayers) do
        local e = getPlayerEntry(player, now)
        if not (Config.Killaura.TeamCheck and e.IsTeam) and e.Char and e.HRP and e.Hum and e.Hum.Health > 0 then
            if not (Config.Killaura.SkipSafeZone and isInSafeZone(player, e.Char, e.HRP, now, e)) then
                local dist = (e.HRP.Position - myPos).Magnitude
                if dist <= bestDist then
                    bestDist = dist
                    bestPlr = player
                    bestEntry = e
                    bestChar = e.Char
                    bestHRP = e.HRP
                    bestHum = e.Hum
                end
            end
        end
    end

    if not bestChar or not bestHRP or not bestHum then return nil end

    local tp = bestHRP.Position
    -- Actively chase right up to point-blank fist range when AutoFight isn't steering
    if Config.Killaura.ChaseEnabled and not Config.AutoFight.Enabled and bestDist > (Config.Killaura.HitRange - 1.5) then
        local approachGoal = tp - (bestHRP.CFrame.LookVector * 2.2)
        local moveTarget = computeNavMovePoint(myChar, myHRP, myHum, bestChar, tp, approachGoal, bestDist, now)
        myHum:MoveTo(moveTarget)
    end

    if Config.Killaura.LookAtTarget and not Config.AutoFight.Enabled and bestDist <= (Config.Killaura.HitRange + 3) then
        local flat = Vector3.new(tp.X - myPos.X, 0, tp.Z - myPos.Z)
        if flat.Magnitude > 0.4 then
            myHRP.CFrame = CFrame.lookAt(myPos, myPos + flat.Unit)
        end
    end

    if bestDist <= (Config.Killaura.HitRange + 1.0) and (now - LastAuraAttack) >= Config.Killaura.AttackDelay then
        LastAuraAttack = now
        performAttack(myChar, myHum, bestChar, Config.Killaura.AutoEquip, Config.Killaura.TouchHitbox, Config.Killaura.SimulateClick)
    end

    return {
        Name = bestPlr.Name,
        DisplayName = bestPlr.DisplayName,
        UserId = bestPlr.UserId,
        Tier = bestEntry.Tier,
        PowerLabel = formatPowerBadge(bestEntry),
        HP = bestHum.Health,
        MaxHP = math.max(bestHum.MaxHealth, 1),
        Dist = bestDist,
    }
end

-- ============================================================================
-- FEATURE: AUTO FARM KILL (UNDERGROUND FLY + LOW-HP + ZERO-CD X KEY SPAM)
-- ============================================================================
local FarmKillState = {
    Active = false,
    IdlePos = nil,
    SavedCollide = {},
    LastKeyTick = 0,
    HoldingKey = nil,
    HoldStartTick = 0,
    HoldCooldownUntil = 0,
    HoldTarget = nil,
    ExpectedPos = nil,
    FlyChar = nil,
    LastTargetPlr = nil,
    LastTargetChar = nil,
    LastTargetPos = nil,
}

local BlockedArenaSpots = {}

local SkillKeyCodes = {
    X = { Key = Enum.KeyCode.X, VKey = 0x58 },
    Z = { Key = Enum.KeyCode.Z, VKey = 0x5A },
    C = { Key = Enum.KeyCode.C, VKey = 0x43 },
    V = { Key = Enum.KeyCode.V, VKey = 0x56 },
    E = { Key = Enum.KeyCode.E, VKey = 0x45 },
    F = { Key = Enum.KeyCode.F, VKey = 0x46 },
    R = { Key = Enum.KeyCode.R, VKey = 0x52 },
}

local function ensureVIM()
    if CachedVIM == nil then
        local ok, svc = pcall(function() return game:GetService("VirtualInputManager") end)
        CachedVIM = ok and svc or false
    end
    return CachedVIM
end

local function releaseSkillKey()
    local keyName = FarmKillState.HoldingKey
    if not keyName then return end
    FarmKillState.HoldingKey = nil
    FarmKillState.HoldStartTick = 0
    FarmKillState.HoldTarget = nil
    local info = SkillKeyCodes[keyName] or SkillKeyCodes.X
    local vim = ensureVIM()
    if vim then
        pcall(function() vim:SendKeyEvent(false, info.Key, false, game) end)
    elseif type(keyrelease) == "function" then
        pcall(keyrelease, info.VKey)
    end
end

local function holdSkillKey(keyName, targetPlr, now)
    local info = SkillKeyCodes[keyName] or SkillKeyCodes.X
    if FarmKillState.HoldingKey and FarmKillState.HoldingKey ~= keyName then
        releaseSkillKey()
    end
    if not FarmKillState.HoldingKey then
        FarmKillState.HoldingKey = keyName
        FarmKillState.HoldStartTick = now
        FarmKillState.HoldTarget = targetPlr
        local vim = ensureVIM()
        if vim then
            pcall(function() vim:SendKeyEvent(true, info.Key, false, game) end)
        elseif type(keypress) == "function" then
            pcall(keypress, info.VKey)
        end
    else
        FarmKillState.HoldTarget = targetPlr
    end
end

local function tapSkillKey(keyName)
    local info = SkillKeyCodes[keyName] or SkillKeyCodes.X
    local vim = ensureVIM()
    if vim then
        pcall(function()
            vim:SendKeyEvent(true, info.Key, false, game)
            vim:SendKeyEvent(false, info.Key, false, game)
        end)
    elseif type(keypress) == "function" and type(keyrelease) == "function" then
        pcall(keypress, info.VKey)
        pcall(keyrelease, info.VKey)
    end
end

local function isArenaBlocked(pos, now)
    if not Config.FarmKill.AntiFullArena or not pos then return false end
    for i = #BlockedArenaSpots, 1, -1 do
        local spot = BlockedArenaSpots[i]
        if now >= spot.Expire then
            table.remove(BlockedArenaSpots, i)
        elseif Vector2.new(pos.X - spot.Pos.X, pos.Z - spot.Pos.Z).Magnitude <= spot.Radius then
            return true
        end
    end
    return false
end

local function restoreAutoFarmKill()
    releaseSkillKey()
    FarmKillState.ExpectedPos = nil
    FarmKillState.FlyChar = nil
    FarmKillState.LastTargetPlr = nil
    FarmKillState.LastTargetChar = nil
    FarmKillState.LastTargetPos = nil

    if not FarmKillState.Active and next(FarmKillState.SavedCollide) == nil then return end
    FarmKillState.Active = false
    FarmKillState.IdlePos = nil

    for part, origCollide in pairs(FarmKillState.SavedCollide) do
        if part and part.Parent then
            pcall(function() part.CanCollide = origCollide end)
        end
    end
    table.clear(FarmKillState.SavedCollide)

    local hrp, hum = CachedMyHRP, CachedMyHum
    if hum then
        pcall(function() hum.PlatformStand = false end)
    end
    if hrp then
        hrp.AssemblyLinearVelocity = Vector3.zero
        hrp.AssemblyAngularVelocity = Vector3.zero
        local lift = math.max(Config.FarmKill.UnderDepth, 0) + 4
        hrp.CFrame = hrp.CFrame + Vector3.new(0, lift, 0)
    end
end

local function findLowestHPTarget(myPos, now)
    local bestPlr, bestEntry, bestChar, bestHRP, bestHum, bestPct, bestHP = nil, nil, nil, nil, nil, math.huge, math.huge
    local skipSafe = Config.FarmKill.SkipSafeZone
    local teamCheck = Config.FarmKill.TeamCheck

    for _, player in ipairs(OtherPlayers) do
        local e = getPlayerEntry(player, now)
        if not (teamCheck and e.IsTeam) and e.Char and e.HRP and e.Hum and e.Hum.Health > 0 then
            local ok = isCandidateValid(player, e, myPos, now, skipSafe, 2500)
            if ok and not isArenaBlocked(e.HRP.Position, now) then
                local maxHp = math.max(e.Hum.MaxHealth, 1)
                local hp = e.Hum.Health
                local pct = hp / maxHp
                if pct < bestPct or (math.abs(pct - bestPct) < 0.01 and hp < bestHP) then
                    bestPct = pct
                    bestHP = hp
                    bestPlr = player
                    bestEntry = e
                    bestChar = e.Char
                    bestHRP = e.HRP
                    bestHum = e.Hum
                end
            end
        end
    end

    if not bestPlr then return nil end
    if Config.FarmKill.OnlyLowHP and (bestPct * 100) > Config.FarmKill.LowHPPercent then
        return nil
    end
    return bestPlr, bestEntry, bestChar, bestHRP, bestHum
end

local function updateAutoFarmKill(dt, now)
    if not Config.FarmKill.Enabled then
        if FarmKillState.Active or FarmKillState.HoldingKey then
            restoreAutoFarmKill()
        end
        return nil
    end

    local char, hrp, hum = CachedMyChar, CachedMyHRP, CachedMyHum
    if not char or not hrp or not hum or hum.Health <= 0 then
        releaseSkillKey()
        FarmKillState.Active = false
        FarmKillState.ExpectedPos = nil
        FarmKillState.FlyChar = nil
        return nil
    end

    local voidFloor = (Workspace.FallenPartsDestroyHeight or -500) + 25
    local depth = Config.FarmKill.UnderDepth

    -- Detect server teleport-back from a full duel/ring arena
    if FarmKillState.Active and FarmKillState.FlyChar == char and FarmKillState.ExpectedPos then
        local shiftDist = (hrp.Position - FarmKillState.ExpectedPos).Magnitude
        if Config.FarmKill.AntiFullArena and shiftDist > 22 then
            releaseSkillKey()
            local blockPos = FarmKillState.LastTargetPos or FarmKillState.ExpectedPos
            table.insert(BlockedArenaSpots, {
                Pos = blockPos,
                Radius = 38,
                Expire = now + (Config.FarmKill.ArenaBlockSec or 15),
            })
            if FarmKillState.LastTargetPlr then
                ImmuneUntil[FarmKillState.LastTargetPlr] = now + (Config.FarmKill.ArenaBlockSec or 15)
            end
            if FarmKillState.LastTargetChar then
                ImmuneUntil[FarmKillState.LastTargetChar] = now + (Config.FarmKill.ArenaBlockSec or 15)
            end
            FarmKillState.LastTargetPlr = nil
            FarmKillState.LastTargetChar = nil
            FarmKillState.LastTargetPos = nil
            local resetY = math.max(hrp.Position.Y - math.max(depth, 0), voidFloor)
            FarmKillState.IdlePos = Vector3.new(hrp.Position.X, resetY, hrp.Position.Z)
            hrp.AssemblyLinearVelocity = Vector3.zero
            hrp.CFrame = CFrame.new(FarmKillState.IdlePos)
        end
    end

    if not FarmKillState.Active then
        FarmKillState.Active = true
        local startY = math.max(hrp.Position.Y - math.max(depth, 0), voidFloor)
        FarmKillState.IdlePos = Vector3.new(hrp.Position.X, startY, hrp.Position.Z)
        hrp.AssemblyLinearVelocity = Vector3.zero
        hrp.CFrame = CFrame.new(FarmKillState.IdlePos)
    end

    -- Enforce underground noclip & zero gravity flight
    hum.PlatformStand = true
    hrp.AssemblyLinearVelocity = Vector3.zero
    hrp.AssemblyAngularVelocity = Vector3.zero
    for _, inst in ipairs(char:GetChildren()) do
        if inst:IsA("BasePart") then
            if FarmKillState.SavedCollide[inst] == nil then
                FarmKillState.SavedCollide[inst] = inst.CanCollide
            end
            if inst.CanCollide then
                inst.CanCollide = false
            end
        end
    end

    local plr, entry, tChar, tHRP, tHum = findLowestHPTarget(hrp.Position, now)
    if not tChar or not tHRP or not tHum then
        releaseSkillKey()
        FarmKillState.LastTargetPlr = nil
        FarmKillState.LastTargetChar = nil
        FarmKillState.LastTargetPos = nil

        -- Patrol/hover smoothly underground until a low-HP target appears
        local idle = FarmKillState.IdlePos or hrp.Position
        local hoverPos = Vector3.new(idle.X, math.max(idle.Y, voidFloor), idle.Z)
        if (hrp.Position - hoverPos).Magnitude > 1.5 then
            local toIdle = hoverPos - hrp.Position
            local step = math.min(toIdle.Magnitude, Config.FarmKill.FlySpeed * dt)
            hrp.CFrame = CFrame.new(hrp.Position + toIdle.Unit * step)
        else
            hrp.CFrame = CFrame.new(hoverPos)
        end
        FarmKillState.FlyChar = char
        FarmKillState.ExpectedPos = hrp.Position
        return nil
    end

    local tPos = tHRP.Position
    FarmKillState.LastTargetPlr = plr
    FarmKillState.LastTargetChar = tChar
    FarmKillState.LastTargetPos = tPos

    local underY = math.max(tPos.Y - depth, voidFloor)
    local goalPos = Vector3.new(tPos.X, underY, tPos.Z)
    local myPos = hrp.Position
    local toGoal = goalPos - myPos
    local gDist = toGoal.Magnitude

    if Config.FarmKill.InstantSnap or gDist <= 2.0 then
        hrp.CFrame = CFrame.lookAt(goalPos, tPos)
    else
        local step = math.min(gDist, Config.FarmKill.FlySpeed * dt)
        local nextPos = myPos + (toGoal.Unit * step)
        hrp.CFrame = CFrame.lookAt(nextPos, tPos)
    end

    -- Keep IdlePos synced safely below active combat area
    FarmKillState.IdlePos = Vector3.new(goalPos.X, math.max(tPos.Y - math.max(depth, 0), voidFloor), goalPos.Z)
    FarmKillState.FlyChar = char
    FarmKillState.ExpectedPos = hrp.Position

    if FarmKillState.HoldingKey and FarmKillState.HoldTarget ~= plr then
        releaseSkillKey()
    end

    local horizDist = Vector2.new(tPos.X - hrp.Position.X, tPos.Z - hrp.Position.Z).Magnitude
    local vertDist = math.abs(tPos.Y - hrp.Position.Y)
    local inStrikeRange = horizDist <= 10 and vertDist <= math.max(math.abs(depth) + 6, 12)

    if inStrikeRange then
        local tool = char:FindFirstChildOfClass("Tool")
        clearCooldownOnInst(tool)
        clearCooldownOnInst(char)
        clearCooldownOnInst(LocalPlayer)

        if Config.FarmKill.HoldMode then
            if FarmKillState.HoldingKey then
                if (now - FarmKillState.HoldStartTick) >= (Config.FarmKill.HoldSeconds or 3.0) then
                    releaseSkillKey()
                    FarmKillState.HoldCooldownUntil = now + 0.12
                end
            elseif now >= FarmKillState.HoldCooldownUntil then
                holdSkillKey(Config.FarmKill.SkillKey, plr, now)
            end
        else
            releaseSkillKey()
            if (now - FarmKillState.LastKeyTick) >= Config.FarmKill.KeyDelay then
                FarmKillState.LastKeyTick = now
                tapSkillKey(Config.FarmKill.SkillKey)
            end
        end

        if Config.FarmKill.AlsoClick then
            performAttack(char, hum, tChar, false, Config.AutoFight.TouchHitbox, Config.Killaura.SimulateClick)
        end
    else
        releaseSkillKey()
    end

    return {
        Name = plr.Name,
        DisplayName = plr.DisplayName,
        UserId = plr.UserId,
        Tier = entry.Tier,
        PowerLabel = formatPowerBadge(entry),
        HP = tHum.Health,
        MaxHP = math.max(tHum.MaxHealth, 1),
        Dist = (tPos - hrp.Position).Magnitude,
    }
end

-- ============================================================================
-- FEATURE: GOD MODE & SAFE CHARACTER PROTECTION (NO STARTUP HOOKMETAMETHOD)
-- ============================================================================
local function restoreGodMode()
    if GodDisabledDead then
        if CachedMyHum then
            pcall(function() CachedMyHum:SetStateEnabled(Enum.HumanoidStateType.Dead, true) end)
        end
        GodDisabledDead = false
    end
    if SavedHumanoid and LocalPlayer.Character and SavedHumanoid.Parent == nil then
        pcall(function() SavedHumanoid.Parent = LocalPlayer.Character end)
        if Camera then
            Camera.CameraSubject = SavedHumanoid
            Camera.CameraType = Enum.CameraType.Custom
        end
        SavedHumanoid = nil
    end
    for inst, flags in pairs(SavedPartFlags) do
        if inst and inst.Parent then
            pcall(function()
                inst.CanTouch = flags.CanTouch
                inst.CanQuery = flags.CanQuery
            end)
        end
    end
    table.clear(SavedPartFlags)
end

local function updateGodMode()
    local char, hrp, hum = CachedMyChar, CachedMyHRP, CachedMyHum
    if Config.GodMode.WalkSpeedEnabled and hum and not Config.AutoFight.Enabled then
        if SavedWalkSpeed == nil then SavedWalkSpeed = hum.WalkSpeed end
        hum.WalkSpeed = Config.GodMode.WalkSpeed
    elseif SavedWalkSpeed ~= nil and hum and not Config.AutoFight.Enabled then
        hum.WalkSpeed = SavedWalkSpeed
        SavedWalkSpeed = nil
    end

    if not Config.GodMode.Enabled then
        if GodDisabledDead or SavedHumanoid or next(SavedPartFlags) ~= nil then
            restoreGodMode()
        end
        return
    end
    if not char or not hrp then return end

    local mode = Config.GodMode.Mode
    if mode == "DeleteHumanoid" then
        if hum and hum.Parent == char then
            SavedHumanoid = hum
            if Camera then
                Camera.CameraSubject = char:FindFirstChild("Head") or hrp
                Camera.CameraType = Enum.CameraType.Custom
            end
            hum.Parent = nil
        end
        return
    elseif SavedHumanoid and SavedHumanoid.Parent == nil then
        pcall(function() SavedHumanoid.Parent = char end)
        if Camera then Camera.CameraSubject = SavedHumanoid end
        SavedHumanoid = nil
    end

    if hum and (mode == "Hybrid" or mode == "HealthLock") then
        if not GodDisabledDead then
            pcall(function() hum:SetStateEnabled(Enum.HumanoidStateType.Dead, false) end)
            GodDisabledDead = true
        end
        if hum.MaxHealth > 0 and hum.Health > 0 and hum.Health < hum.MaxHealth then
            hum.Health = hum.MaxHealth
        end
        if Config.GodMode.AntiRagdoll then
            hum.PlatformStand = false
        end
    end

    if mode == "Hybrid" or mode == "AntiHitbox" then
        for _, inst in ipairs(char:GetChildren()) do
            if inst:IsA("BasePart") and inst.Name ~= "HumanoidRootPart" then
                if not SavedPartFlags[inst] then
                    SavedPartFlags[inst] = { CanTouch = inst.CanTouch, CanQuery = inst.CanQuery }
                end
                if inst.CanTouch or inst.CanQuery then
                    pcall(function()
                        inst.CanTouch = false
                        inst.CanQuery = false
                    end)
                end
            end
        end
    end

    if Config.GodMode.AutoEvadeLowHP and hum and hum.MaxHealth > 0 then
        local pct = (hum.Health / hum.MaxHealth) * 100
        if pct > 0 and pct <= Config.GodMode.EvadeHPPercent then
            hrp.CFrame = hrp.CFrame + Vector3.new(0, 35, 0)
            hrp.AssemblyLinearVelocity = Vector3.zero
        end
    end
end

-- ============================================================================
-- FEATURE: TIER-AWARE ESP (NOOBS = GREEN, EQUAL = WHITE, PRO = RED)
-- ============================================================================
local HasDrawing = false
do
    local ok, res = pcall(function()
        return Drawing ~= nil and type(Drawing.new) == "function"
    end)
    HasDrawing = ok and res or false
end

local R15Bones = {
    { "Head", "UpperTorso" }, { "UpperTorso", "LowerTorso" },
    { "UpperTorso", "LeftUpperArm" }, { "LeftUpperArm", "LeftLowerArm" }, { "LeftLowerArm", "LeftHand" },
    { "UpperTorso", "RightUpperArm" }, { "RightUpperArm", "RightLowerArm" }, { "RightLowerArm", "RightHand" },
    { "LowerTorso", "LeftUpperLeg" }, { "LeftUpperLeg", "LeftLowerLeg" }, { "LeftLowerLeg", "LeftFoot" },
    { "LowerTorso", "RightUpperLeg" }, { "RightUpperLeg", "RightLowerLeg" }, { "RightLowerLeg", "RightFoot" },
}
local R6Bones = {
    { "Head", "Torso" }, { "Torso", "Left Arm" }, { "Torso", "Right Arm" }, { "Torso", "Left Leg" }, { "Torso", "Right Leg" },
}

local function newDraw(kind, props)
    local o = Drawing.new(kind)
    for k, v in pairs(props) do o[k] = v end
    return o
end

local function createESPEntry()
    return {
        Visible = false,
        Highlight = nil, LastChamChar = nil, LastChamCol = nil, LastChamTrans = nil,
        BoxOutline = nil, Box = nil, BoxVis = false, LastBoxCol = nil,
        CornerOutlines = nil, Corners = nil, CornerVis = false, LastCornerCol = nil,
        SkeletonOutlines = nil, SkeletonLines = nil, SkelShown = nil, SkelActive = false, LastSkelCol = nil,
        BoneChar = nil, BoneTick = 0, BonePairs = {},
        HealthBg = nil, HealthFill = nil, HealthVis = false,
        InfoText = nil, InfoVis = false, LastInfoStr = nil, LastInfoCol = nil,
        TracerOutline = nil, Tracer = nil, TracerVis = false, LastTracerCol = nil,
    }
end

local function hideESPEntry(e)
    if e.Highlight and e.Highlight.Enabled then e.Highlight.Enabled = false end
    if not e.Visible then return end
    e.Visible = false
    if not HasDrawing then return end
    if e.BoxVis then e.BoxVis = false; if e.Box then e.BoxOutline.Visible = false; e.Box.Visible = false end end
    if e.CornerVis then
        e.CornerVis = false
        if e.Corners then for i = 1, 8 do e.CornerOutlines[i].Visible = false; e.Corners[i].Visible = false end end
    end
    if e.SkelActive then
        e.SkelActive = false
        if e.SkeletonLines then
            for i = 1, 14 do
                if e.SkelShown[i] then
                    e.SkeletonOutlines[i].Visible = false; e.SkeletonLines[i].Visible = false; e.SkelShown[i] = false
                end
            end
        end
    end
    if e.HealthVis then e.HealthVis = false; if e.HealthFill then e.HealthBg.Visible = false; e.HealthFill.Visible = false end end
    if e.InfoVis then e.InfoVis = false; if e.InfoText then e.InfoText.Visible = false end end
    if e.TracerVis then e.TracerVis = false; if e.Tracer then e.TracerOutline.Visible = false; e.Tracer.Visible = false end end
end

local function clearESP(player)
    local e = ESPObjects[player]
    if not e then return end
    if e.Highlight then e.Highlight:Destroy() end
    if HasDrawing then
        pcall(function()
            if e.Box then e.BoxOutline:Remove(); e.Box:Remove() end
            if e.Corners then for i = 1, 8 do e.CornerOutlines[i]:Remove(); e.Corners[i]:Remove() end end
            if e.SkeletonLines then for i = 1, 14 do e.SkeletonOutlines[i]:Remove(); e.SkeletonLines[i]:Remove() end end
            if e.HealthFill then e.HealthBg:Remove(); e.HealthFill:Remove() end
            if e.InfoText then e.InfoText:Remove() end
            if e.Tracer then e.TracerOutline:Remove(); e.Tracer:Remove() end
        end)
    end
    ESPObjects[player] = nil
end

local function healthColor(pct)
    if pct >= 0.5 then
        local t = (pct - 0.5) * 2
        return Color3.fromRGB(math.floor(245 - t * 210), 235, math.floor(55 + t * 40))
    end
    local t = pct * 2
    return Color3.fromRGB(245, math.floor(45 + t * 185), 55)
end

local function resolveSkeleton(char)
    local out = {}
    local list = char:FindFirstChild("UpperTorso") and R15Bones or R6Bones
    for _, p in ipairs(list) do
        local a, b = char:FindFirstChild(p[1]), char:FindFirstChild(p[2])
        if a and b and a:IsA("BasePart") and b:IsA("BasePart") then table.insert(out, { a, b }) end
    end
    return out
end

local TOP_OFF = Vector3.new(0, 0.85, 0)
local TOP_HRP = Vector3.new(0, 2.6, 0)
local BOT_HRP = Vector3.new(0, 3.1, 0)
local BoneProj = {}

local function updateESP(RootGui, now)
    if not Config.ESP.Enabled or not Camera then
        for _, e in pairs(ESPObjects) do hideESPEntry(e) end
        return
    end
    local vp = Camera.ViewportSize
    local camPos = Camera.CFrame.Position
    local tracerOrigin = Config.ESP.Tracers and Vector2.new(vp.X * 0.5, vp.Y - 4) or nil

    for _, player in ipairs(OtherPlayers) do
        local pCache = getPlayerEntry(player, now)
        local char, hrp, hum, head = pCache.Char, pCache.HRP, pCache.Hum, pCache.Head
        if (Config.ESP.TeamCheck and pCache.IsTeam) or not char or not hrp or not hum or hum.Health <= 0 then
            if ESPObjects[player] then hideESPEntry(ESPObjects[player]) end
            continue
        end

        local dist = (hrp.Position - camPos).Magnitude
        if dist > Config.ESP.MaxDistance then
            if ESPObjects[player] then hideESPEntry(ESPObjects[player]) end
            continue
        end

        local entry = ESPObjects[player]
        if not entry then entry = createESPEntry(); ESPObjects[player] = entry end
        local col = getTierColor(pCache.Tier)

        -- Chams (only when explicitly toggled ON)
        if Config.ESP.Chams then
            if not entry.Highlight or entry.Highlight.Parent ~= RootGui then
                if entry.Highlight then entry.Highlight:Destroy() end
                local hl = Instance.new("Highlight")
                hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                hl.OutlineTransparency = 0.1
                hl.Parent = RootGui
                entry.Highlight = hl
                entry.LastChamChar = nil
            end
            local hl = entry.Highlight
            if entry.LastChamChar ~= char then entry.LastChamChar = char; hl.Adornee = char end
            if entry.LastChamCol ~= col then entry.LastChamCol = col; hl.FillColor = col; hl.OutlineColor = col end
            if entry.LastChamTrans ~= Config.ESP.ChamsFillTrans then entry.LastChamTrans = Config.ESP.ChamsFillTrans; hl.FillTransparency = Config.ESP.ChamsFillTrans end
            if not hl.Enabled then hl.Enabled = true end
        elseif entry.Highlight and entry.Highlight.Enabled then
            entry.Highlight.Enabled = false
        end

        local topSP, topVis = Camera:WorldToViewportPoint(head and (head.Position + TOP_OFF) or (hrp.Position + TOP_HRP))
        local botSP, botVis = Camera:WorldToViewportPoint(hrp.Position - BOT_HRP)
        if not ((topVis or botVis) and topSP.Z > 0 and botSP.Z > 0) then
            hideESPEntry(entry)
            continue
        end

        local boxH = math.clamp(botSP.Y - topSP.Y, 14, vp.Y * 1.4)
        local boxW = boxH * 0.56
        local cx = (topSP.X + botSP.X) * 0.5
        if (cx + boxW) < -80 or (cx - boxW) > (vp.X + 80) or botSP.Y < -80 or topSP.Y > (vp.Y + 80) then
            hideESPEntry(entry)
            continue
        end

        local x, y, w, h = math.floor(cx - boxW * 0.5), math.floor(topSP.Y), math.floor(boxW), math.floor(boxH)
        if not HasDrawing then continue end
        entry.Visible = true

        local bType = Config.ESP.BoxType
        if bType == "Full" then
            if not entry.Box then
                entry.BoxOutline = newDraw("Square", { Thickness = 3, Color = Color3.new(0, 0, 0), Transparency = 0.7, Visible = false })
                entry.Box = newDraw("Square", { Thickness = 1.2, Transparency = 1, Visible = false })
            end
            if entry.CornerVis then entry.CornerVis = false; if entry.Corners then for i = 1, 8 do entry.CornerOutlines[i].Visible = false; entry.Corners[i].Visible = false end end end
            local pv, sv = Vector2.new(x, y), Vector2.new(w, h)
            entry.BoxOutline.Position = pv; entry.BoxOutline.Size = sv
            entry.Box.Position = pv; entry.Box.Size = sv
            if entry.LastBoxCol ~= col then entry.LastBoxCol = col; entry.Box.Color = col end
            if not entry.BoxVis then entry.BoxVis = true; entry.BoxOutline.Visible = true; entry.Box.Visible = true end
        elseif bType == "Corner" then
            if not entry.Corners then
                entry.CornerOutlines, entry.Corners = {}, {}
                for i = 1, 8 do
                    entry.CornerOutlines[i] = newDraw("Line", { Thickness = 3, Color = Color3.new(0, 0, 0), Transparency = 0.7, Visible = false })
                    entry.Corners[i] = newDraw("Line", { Thickness = 1.5, Transparency = 1, Visible = false })
                end
            end
            if entry.BoxVis then entry.BoxVis = false; entry.BoxOutline.Visible = false; entry.Box.Visible = false end
            local cl, cv = math.max(4, math.floor(w * 0.28)), math.max(4, math.floor(h * 0.22))
            local pts = {
                { x, y, x + cl, y }, { x, y, x, y + cv },
                { x + w, y, x + w - cl, y }, { x + w, y, x + w, y + cv },
                { x, y + h, x + cl, y + h }, { x, y + h, x, y + h - cv },
                { x + w, y + h, x + w - cl, y + h }, { x + w, y + h, x + w, y + h - cv },
            }
            local nVis, nCol = not entry.CornerVis, entry.LastCornerCol ~= col
            if nCol then entry.LastCornerCol = col end
            entry.CornerVis = true
            for i = 1, 8 do
                local p = pts[i]
                local p1, p2 = Vector2.new(p[1], p[2]), Vector2.new(p[3], p[4])
                entry.CornerOutlines[i].From = p1; entry.CornerOutlines[i].To = p2
                entry.Corners[i].From = p1; entry.Corners[i].To = p2
                if nCol then entry.Corners[i].Color = col end
                if nVis then entry.CornerOutlines[i].Visible = true; entry.Corners[i].Visible = true end
            end
        else
            if entry.BoxVis then entry.BoxVis = false; entry.BoxOutline.Visible = false; entry.Box.Visible = false end
            if entry.CornerVis then
                entry.CornerVis = false
                if entry.Corners then for i = 1, 8 do entry.CornerOutlines[i].Visible = false; entry.Corners[i].Visible = false end end
            end
        end

        if Config.ESP.Skeleton then
            if not entry.SkeletonLines then
                entry.SkeletonOutlines, entry.SkeletonLines, entry.SkelShown = {}, {}, {}
                for i = 1, 14 do
                    entry.SkeletonOutlines[i] = newDraw("Line", { Thickness = 2.6, Color = Color3.new(0, 0, 0), Transparency = 0.65, Visible = false })
                    entry.SkeletonLines[i] = newDraw("Line", { Thickness = 1.3, Transparency = 1, Visible = false })
                    entry.SkelShown[i] = false
                end
            end
            entry.SkelActive = true
            if entry.BoneChar ~= char or (#entry.BonePairs < 5 and (now - entry.BoneTick) >= 0.5) then
                entry.BoneChar = char; entry.BoneTick = now; entry.BonePairs = resolveSkeleton(char)
            end
            local nCol = (entry.LastSkelCol ~= col)
            if nCol then entry.LastSkelCol = col end
            table.clear(BoneProj)
            local pairsArr = entry.BonePairs
            for i = 1, #pairsArr do
                local a, b = pairsArr[i][1], pairsArr[i][2]
                if a.Parent and b.Parent then
                    local p1 = BoneProj[a]
                    if p1 == nil then local sp = Camera:WorldToViewportPoint(a.Position); p1 = (sp.Z > 0) and Vector2.new(sp.X, sp.Y) or false; BoneProj[a] = p1 end
                    local p2 = BoneProj[b]
                    if p2 == nil then local sp = Camera:WorldToViewportPoint(b.Position); p2 = (sp.Z > 0) and Vector2.new(sp.X, sp.Y) or false; BoneProj[b] = p2 end
                    if p1 and p2 then
                        entry.SkeletonOutlines[i].From = p1; entry.SkeletonOutlines[i].To = p2
                        entry.SkeletonLines[i].From = p1; entry.SkeletonLines[i].To = p2
                        if nCol then entry.SkeletonLines[i].Color = col end
                        if not entry.SkelShown[i] then entry.SkeletonOutlines[i].Visible = true; entry.SkeletonLines[i].Visible = true; entry.SkelShown[i] = true end
                    elseif entry.SkelShown[i] then
                        entry.SkeletonOutlines[i].Visible = false; entry.SkeletonLines[i].Visible = false; entry.SkelShown[i] = false
                    end
                elseif entry.SkelShown[i] then
                    entry.SkeletonOutlines[i].Visible = false; entry.SkeletonLines[i].Visible = false; entry.SkelShown[i] = false
                end
            end
            for i = #pairsArr + 1, 14 do
                if entry.SkelShown[i] then entry.SkeletonOutlines[i].Visible = false; entry.SkeletonLines[i].Visible = false; entry.SkelShown[i] = false end
            end
        elseif entry.SkelActive then
            entry.SkelActive = false
            for i = 1, 14 do
                if entry.SkelShown[i] then entry.SkeletonOutlines[i].Visible = false; entry.SkeletonLines[i].Visible = false; entry.SkelShown[i] = false end
            end
        end

        if Config.ESP.HealthBar then
            if not entry.HealthFill then
                entry.HealthBg = newDraw("Line", { Thickness = 4, Color = Color3.fromRGB(9, 9, 11), Transparency = 0.9, Visible = false })
                entry.HealthFill = newDraw("Line", { Thickness = 2, Transparency = 1, Visible = false })
            end
            local pct = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
            local bx = x + w + 5
            entry.HealthBg.From = Vector2.new(bx, y - 1); entry.HealthBg.To = Vector2.new(bx, y + h + 1)
            entry.HealthFill.From = Vector2.new(bx, y + h); entry.HealthFill.To = Vector2.new(bx, y + h - (h * pct))
            entry.HealthFill.Color = healthColor(pct)
            if not entry.HealthVis then entry.HealthVis = true; entry.HealthBg.Visible = true; entry.HealthFill.Visible = true end
        elseif entry.HealthVis then
            entry.HealthVis = false; entry.HealthBg.Visible = false; entry.HealthFill.Visible = false
        end

        if Config.ESP.ShowInfo then
            if not entry.InfoText then
                entry.InfoText = newDraw("Text", { Size = 13, Center = true, Outline = true, OutlineColor = Color3.new(0, 0, 0), Font = 2, Visible = false })
            end
            local txt = string.format("%s %s  •  %dm", formatPowerBadge(pCache), player.DisplayName, math.floor(dist + 0.5))
            if entry.LastInfoStr ~= txt then entry.LastInfoStr = txt; entry.InfoText.Text = txt end
            if entry.LastInfoCol ~= col then entry.LastInfoCol = col; entry.InfoText.Color = col end
            entry.InfoText.Position = Vector2.new(cx, y - 16)
            if not entry.InfoVis then entry.InfoVis = true; entry.InfoText.Visible = true end
        elseif entry.InfoVis then
            entry.InfoVis = false; entry.InfoText.Visible = false
        end

        if Config.ESP.Tracers and tracerOrigin then
            if not entry.Tracer then
                entry.TracerOutline = newDraw("Line", { Thickness = 3, Color = Color3.new(0, 0, 0), Transparency = 0.5, Visible = false })
                entry.Tracer = newDraw("Line", { Thickness = 1.2, Transparency = 0.85, Visible = false })
            end
            local fp = Vector2.new(cx, y + h)
            entry.TracerOutline.From = tracerOrigin; entry.TracerOutline.To = fp
            entry.Tracer.From = tracerOrigin; entry.Tracer.To = fp
            if entry.LastTracerCol ~= col then entry.LastTracerCol = col; entry.Tracer.Color = col end
            if not entry.TracerVis then entry.TracerVis = true; entry.TracerOutline.Visible = true; entry.Tracer.Visible = true end
        elseif entry.TracerVis then
            entry.TracerVis = false; entry.TracerOutline.Visible = false; entry.Tracer.Visible = false
        end
    end
end

track(Players.PlayerRemoving:Connect(function(p)
    clearESP(p)
    PlayerCache[p] = nil
    local idx = table.find(OtherPlayers, p)
    if idx then
        OtherPlayers[idx] = OtherPlayers[#OtherPlayers]
        OtherPlayers[#OtherPlayers] = nil
    end
end))

-- ============================================================================
-- FPS BOOST
-- ============================================================================
local function applyFpsBoost(enabled)
    Config.HUD.FpsBoost = enabled
    if enabled then
        if not SavedLightingGfx then
            SavedLightingGfx = { Shadows = Lighting.GlobalShadows }
        end
        Lighting.GlobalShadows = false
        for _, v in ipairs(Workspace:GetDescendants()) do
            if v:IsA("ParticleEmitter") or v:IsA("Trail") or v:IsA("Beam") then
                pcall(function() v.Enabled = false end)
            end
        end
    elseif SavedLightingGfx then
        Lighting.GlobalShadows = SavedLightingGfx.Shadows
    end
end

-- ============================================================================
-- CRISP VECTOR ICON BUILDER
-- ============================================================================
local function buildNavIcon(parent, kind, color)
    local holder = Instance.new("Frame", parent)
    holder.Size = UDim2.fromOffset(16, 16)
    holder.BackgroundTransparency = 1
    local parts = {}
    local function px(x, y, w, h, rot)
        local f = Instance.new("Frame", holder)
        f.Size = UDim2.fromOffset(w, h)
        f.Position = UDim2.fromOffset(x, y)
        f.BackgroundColor3 = color
        f.BorderSizePixel = 0
        if rot then f.Rotation = rot end
        table.insert(parts, f)
        return f
    end
    if kind == "sword" then
        px(7, 2, 2, 10, 45)
        px(4, 9, 5, 2, -45)
        px(2, 12, 3, 2, 45)
    elseif kind == "eye" then
        local ring = Instance.new("Frame", holder)
        ring.Size = UDim2.fromOffset(12, 8); ring.Position = UDim2.fromOffset(2, 4)
        ring.BackgroundTransparency = 1
        Instance.new("UICorner", ring).CornerRadius = UDim.new(1, 0)
        local st = Instance.new("UIStroke", ring); st.Color = color; st.Thickness = 1.4
        local dot = px(6, 6, 4, 4); Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)
        table.insert(parts, st)
    elseif kind == "shield" then
        local box = Instance.new("Frame", holder)
        box.Size = UDim2.fromOffset(10, 12); box.Position = UDim2.fromOffset(3, 2)
        box.BackgroundTransparency = 1
        Instance.new("UICorner", box).CornerRadius = UDim.new(0, 4)
        local st = Instance.new("UIStroke", box); st.Color = color; st.Thickness = 1.4
        px(7, 5, 2, 6)
        px(5, 7, 6, 2)
        table.insert(parts, st)
    else
        px(2, 10, 3, 4)
        px(6, 6, 3, 8)
        px(10, 3, 3, 11)
    end
    return holder, function(col)
        for _, p in ipairs(parts) do
            if p:IsA("UIStroke") then p.Color = col else p.BackgroundColor3 = col end
        end
    end
end

-- ============================================================================
-- CLICK-GUI + HUD (WATERMARK + TARGET HUD + FPS)
-- ============================================================================
local function buildUI()
    local gui = Instance.new("ScreenGui")
    gui.Name = "OverlayCtrl_" .. tostring(math.random(10000, 99999))
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.DisplayOrder = 999999
    mountGuiStealth(gui)

    local vpInit = (Camera and Camera.ViewportSize) or Vector2.new(800, 450)
    if vpInit.X < 100 or vpInit.Y < 100 then
        vpInit = Vector2.new(800, 450)
    end
    local isTouchDevice = UserInputService.TouchEnabled and not UserInputService.MouseEnabled
    local hasKeyboard = UserInputService.KeyboardEnabled
    local phoneMode = isTouchDevice or vpInit.X < 920 or vpInit.Y < 560

    local winW = phoneMode and math.clamp(math.floor(vpInit.X - 32), 308, 520) or 760
    local winH = phoneMode and math.clamp(math.floor(vpInit.Y - 30), 232, 324) or 486
    local sideW = phoneMode and ((winW < 400) and 112 or 132) or 196
    local headerH = phoneMode and 44 or 62
    local showUserBadge = (not phoneMode) or (winH > 272)

    local function addStroke(obj, col, th, tr)
        local st = Instance.new("UIStroke", obj)
        st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        st.Color = col or Config.Colors.Border
        st.Thickness = th or 1
        st.Transparency = tr or 0
        return st
    end

    local function addGrad(obj, c0, c1, rot)
        local g = Instance.new("UIGradient", obj)
        g.Color = ColorSequence.new(c0, c1)
        g.Rotation = rot or 90
        return g
    end

    local function clampUIPos(target, sPos, delta)
        local nx = sPos.X.Offset + delta.X
        local ny = sPos.Y.Offset + delta.Y
        local cam = Camera or Workspace.CurrentCamera
        if cam then
            local vp = cam.ViewportSize
            if vp.X > 100 and vp.Y > 100 then
                local ax, ay = target.AnchorPoint.X, target.AnchorPoint.Y
                local w, h = target.AbsoluteSize.X, target.AbsoluteSize.Y
                local sx, sy = sPos.X.Scale * vp.X, sPos.Y.Scale * vp.Y
                local minX = 48 - w + (w * ax) - sx
                local maxX = vp.X - 48 + (w * ax) - sx
                local minY = (h * ay) - sy + 2
                local maxY = vp.Y - 36 + (h * ay) - sy
                nx = math.clamp(nx, minX, math.max(minX, maxX))
                ny = math.clamp(ny, minY, math.max(minY, maxY))
            end
        end
        return UDim2.new(sPos.X.Scale, nx, sPos.Y.Scale, ny)
    end

    local function makeHandleDraggable(handle, target)
        handle.Active = true
        local dragging, dragInput, dStart, sPos = false, nil, nil, nil
        handle.InputBegan:Connect(function(inp)
            if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                dragging, dragInput, dStart, sPos = true, inp, inp.Position, target.Position
            end
        end)
        track(UserInputService.InputChanged:Connect(function(inp)
            if dragging and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp == dragInput) then
                target.Position = clampUIPos(target, sPos, inp.Position - dStart)
            end
        end))
        track(UserInputService.InputEnded:Connect(function(inp)
            if dragging and (inp == dragInput or (inp.UserInputType == Enum.UserInputType.MouseButton1 and dragInput and dragInput.UserInputType == Enum.UserInputType.MouseButton1)) then
                dragging, dragInput = false, nil
            end
        end))
    end

    -- 1. WATERMARK HUD (ᴋᴇʏʀᴏx hub | @ROBLOXHVHRU | FPS | MS)
    local wm = Instance.new("Frame", gui)
    wm.Size = UDim2.fromOffset(phoneMode and math.min(310, vpInit.X - 24) or 386, phoneMode and 25 or 30)
    wm.AnchorPoint = phoneMode and Vector2.new(0.5, 0) or Vector2.new(0, 0)
    wm.Position = phoneMode and UDim2.new(0.5, 0, 0, 8) or UDim2.fromOffset(14, 12)
    wm.BackgroundColor3 = Config.Colors.Bg
    wm.BackgroundTransparency = 0.08
    wm.BorderSizePixel = 0
    wm.Visible = Config.HUD.Watermark
    Instance.new("UICorner", wm).CornerRadius = UDim.new(0, 8)
    addStroke(wm, Config.Colors.Border, 1, 0.05)
    addGrad(wm, Color3.fromRGB(16, 18, 25), Color3.fromRGB(9, 10, 14), 90)

    local wmAccent = Instance.new("Frame", wm)
    wmAccent.Size = UDim2.fromOffset(3, phoneMode and 13 or 16)
    wmAccent.Position = UDim2.new(0, 8, 0.5, phoneMode and -6 or -8)
    wmAccent.BackgroundColor3 = Config.Colors.White
    wmAccent.BorderSizePixel = 0
    Instance.new("UICorner", wmAccent).CornerRadius = UDim.new(1, 0)
    addGrad(wmAccent, Config.Colors.White, Config.Colors.AccentAlt, 90)

    local wmTxt = Instance.new("TextLabel", wm)
    wmTxt.Size = UDim2.new(1, -24, 1, 0)
    wmTxt.Position = UDim2.fromOffset(18, 0)
    wmTxt.BackgroundTransparency = 1
    wmTxt.RichText = true
    wmTxt.TextXAlignment = Enum.TextXAlignment.Left
    wmTxt.TextTruncate = Enum.TextTruncate.AtEnd
    wmTxt.Font = Enum.Font.GothamBold
    wmTxt.TextSize = phoneMode and 10 or 11
    wmTxt.TextColor3 = Config.Colors.Text
    wmTxt.Text = "<b>ᴋᴇʏʀᴏx</b> <font color=\"#98A6C6\">hub</font>  <font color=\"#3A4052\">|</font>  <font color=\"#98A6C6\">@ROBLOXHVHRU</font>  <font color=\"#3A4052\">|</font>  0 FPS"
    makeHandleDraggable(wm, wm)

    -- 2. TARGET HUD (Sleek Glass Combat Card with Smooth HP + Damage Trail)
    local tgtHud = Instance.new("Frame", gui)
    tgtHud.Size = UDim2.fromOffset(phoneMode and 242 or 296, phoneMode and 62 or 74)
    tgtHud.AnchorPoint = Vector2.new(0.5, 0)
    tgtHud.Position = UDim2.new(0.5, 0, phoneMode and 0.68 or 0.78, 0)
    tgtHud.BackgroundColor3 = Config.Colors.Bg
    tgtHud.BackgroundTransparency = 0.06
    tgtHud.BorderSizePixel = 0
    tgtHud.Visible = false
    Instance.new("UICorner", tgtHud).CornerRadius = UDim.new(0, 11)
    local tgtStroke = addStroke(tgtHud, Config.Colors.Border, 1, 0)
    addGrad(tgtHud, Color3.fromRGB(16, 18, 26), Color3.fromRGB(9, 10, 14), 90)

    local avSize = phoneMode and 40 or 48
    local tgtAvatar = Instance.new("ImageLabel", tgtHud)
    tgtAvatar.Size = UDim2.fromOffset(avSize, avSize)
    tgtAvatar.Position = UDim2.fromOffset(10, phoneMode and 11 or 13)
    tgtAvatar.BackgroundColor3 = Config.Colors.Card
    tgtAvatar.BorderSizePixel = 0
    Instance.new("UICorner", tgtAvatar).CornerRadius = UDim.new(0, 9)
    local tgtAvatarStroke = addStroke(tgtAvatar, Config.Colors.Border, 1.3, 0.1)

    local tgtLeftX = phoneMode and 58 or 70
    local tgtName = Instance.new("TextLabel", tgtHud)
    tgtName.Size = UDim2.new(1, -(tgtLeftX + 66), 0, 17)
    tgtName.Position = UDim2.fromOffset(tgtLeftX, phoneMode and 9 or 11)
    tgtName.BackgroundTransparency = 1
    tgtName.TextXAlignment = Enum.TextXAlignment.Left
    tgtName.TextTruncate = Enum.TextTruncate.AtEnd
    tgtName.Font = Enum.Font.GothamBold
    tgtName.TextSize = phoneMode and 11 or 13
    tgtName.TextColor3 = Config.Colors.White
    tgtName.Text = "Target"

    local tgtTier = Instance.new("TextLabel", tgtHud)
    tgtTier.Size = UDim2.fromOffset(phoneMode and 46 or 54, phoneMode and 15 or 17)
    tgtTier.Position = UDim2.new(1, phoneMode and -56 or -66, 0, phoneMode and 9 or 11)
    tgtTier.BackgroundColor3 = Config.Colors.Noob
    tgtTier.BackgroundTransparency = 0.84
    tgtTier.Font = Enum.Font.GothamBold
    tgtTier.TextSize = phoneMode and 8 or 9
    tgtTier.TextColor3 = Config.Colors.Noob
    tgtTier.Text = "NOOB"
    Instance.new("UICorner", tgtTier).CornerRadius = UDim.new(0, 5)
    local tgtTierStroke = addStroke(tgtTier, Config.Colors.Noob, 1, 0.55)

    local tgtSub = Instance.new("TextLabel", tgtHud)
    tgtSub.Size = UDim2.new(1, -(tgtLeftX + 46), 0, 14)
    tgtSub.Position = UDim2.fromOffset(tgtLeftX, phoneMode and 27 or 31)
    tgtSub.BackgroundTransparency = 1
    tgtSub.TextXAlignment = Enum.TextXAlignment.Left
    tgtSub.Font = Enum.Font.GothamMedium
    tgtSub.TextSize = phoneMode and 9 or 10
    tgtSub.TextColor3 = Config.Colors.Muted
    tgtSub.Text = "100 / 100 HP  •  0m"

    local tgtPct = Instance.new("TextLabel", tgtHud)
    tgtPct.Size = UDim2.fromOffset(38, 14)
    tgtPct.Position = UDim2.new(1, -48, 0, phoneMode and 27 or 31)
    tgtPct.BackgroundTransparency = 1
    tgtPct.TextXAlignment = Enum.TextXAlignment.Right
    tgtPct.Font = Enum.Font.GothamBold
    tgtPct.TextSize = phoneMode and 9 or 10
    tgtPct.TextColor3 = Config.Colors.Accent
    tgtPct.Text = "100%"

    local hpTrack = Instance.new("Frame", tgtHud)
    hpTrack.Size = UDim2.new(1, -(tgtLeftX + 12), 0, phoneMode and 6 or 7)
    hpTrack.Position = UDim2.fromOffset(tgtLeftX, phoneMode and 45 or 52)
    hpTrack.BackgroundColor3 = Config.Colors.TrackOff
    hpTrack.BorderSizePixel = 0
    hpTrack.ClipsDescendants = true
    Instance.new("UICorner", hpTrack).CornerRadius = UDim.new(1, 0)

    local hpTrail = Instance.new("Frame", hpTrack)
    hpTrail.Size = UDim2.fromScale(1, 1)
    hpTrail.BackgroundColor3 = Config.Colors.White
    hpTrail.BackgroundTransparency = 0.62
    hpTrail.BorderSizePixel = 0
    Instance.new("UICorner", hpTrail).CornerRadius = UDim.new(1, 0)

    local hpFill = Instance.new("Frame", hpTrack)
    hpFill.Size = UDim2.fromScale(1, 1)
    hpFill.BackgroundColor3 = Config.Colors.Noob
    hpFill.BorderSizePixel = 0
    Instance.new("UICorner", hpFill).CornerRadius = UDim.new(1, 0)
    makeHandleDraggable(tgtHud, tgtHud)

    -- Notifications (Bottom Right with Animated Lifetime Strip)
    local notifHolder = Instance.new("Frame", gui)
    local notifW = phoneMode and 216 or 276
    notifHolder.Size = UDim2.fromOffset(notifW, phoneMode and 190 or 260)
    notifHolder.Position = UDim2.new(1, -(notifW + 12), 1, phoneMode and -202 or -274)
    notifHolder.BackgroundTransparency = 1
    local nLayout = Instance.new("UIListLayout", notifHolder)
    nLayout.VerticalAlignment = Enum.VerticalAlignment.Bottom
    nLayout.Padding = UDim.new(0, 6)

    local function notify(title, msg, col)
        local accentCol = col or Config.Colors.White
        local card = Instance.new("Frame", notifHolder)
        card.Size = UDim2.new(1, 0, 0, phoneMode and 42 or 48)
        card.BackgroundColor3 = Config.Colors.Panel
        card.BackgroundTransparency = 0.05
        card.BorderSizePixel = 0
        card.ClipsDescendants = true
        Instance.new("UICorner", card).CornerRadius = UDim.new(0, 9)
        addStroke(card, Config.Colors.Border, 1, 0.1)
        addGrad(card, Color3.fromRGB(20, 22, 30), Color3.fromRGB(12, 13, 18), 90)

        local bar = Instance.new("Frame", card)
        bar.Size = UDim2.new(0, 3, 1, -14)
        bar.Position = UDim2.fromOffset(7, 6)
        bar.BackgroundColor3 = accentCol
        bar.BorderSizePixel = 0
        Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)

        local t = Instance.new("TextLabel", card)
        t.Size = UDim2.new(1, -22, 0, 14); t.Position = UDim2.fromOffset(16, 6)
        t.BackgroundTransparency = 1; t.TextXAlignment = Enum.TextXAlignment.Left
        t.Font = Enum.Font.GothamBold; t.TextSize = phoneMode and 10 or 11; t.TextColor3 = Config.Colors.White; t.Text = title

        local d = Instance.new("TextLabel", card)
        d.Size = UDim2.new(1, -22, 0, 12); d.Position = UDim2.fromOffset(16, 22)
        d.BackgroundTransparency = 1; d.TextXAlignment = Enum.TextXAlignment.Left
        d.TextTruncate = Enum.TextTruncate.AtEnd
        d.Font = Enum.Font.Gotham; d.TextSize = phoneMode and 9 or 10; d.TextColor3 = Config.Colors.Muted; d.Text = msg or ""

        local prog = Instance.new("Frame", card)
        prog.Size = UDim2.new(1, 0, 0, 2)
        prog.Position = UDim2.new(0, 0, 1, -2)
        prog.BackgroundColor3 = accentCol
        prog.BackgroundTransparency = 0.25
        prog.BorderSizePixel = 0
        tween(prog, TweenInfo.new(2.2, Enum.EasingStyle.Linear), { Size = UDim2.new(0, 0, 0, 2) })

        task.delay(2.2, function()
            if card.Parent then
                tween(card, TI_Fast, { BackgroundTransparency = 1 })
                task.delay(0.16, function() if card.Parent then card:Destroy() end end)
            end
        end)
    end
    NotifyFn = notify

    -- 3. MAIN CLICK-GUI WINDOW (RESPONSIVE MOBILE + DESKTOP)
    local main = Instance.new("Frame", gui)
    MainMenuRef = main
    main.Size = UDim2.fromOffset(winW, winH)
    main.AnchorPoint = Vector2.new(0.5, 0.5)
    main.Position = UDim2.new(0.5, 0, 0.5, 0)
    main.BackgroundColor3 = Config.Colors.Bg
    main.BorderSizePixel = 0
    main.ClipsDescendants = true
    main.Active = true
    Instance.new("UICorner", main).CornerRadius = UDim.new(0, phoneMode and 10 or 12)
    addStroke(main, Config.Colors.Border, 1, 0)
    addGrad(main, Color3.fromRGB(12, 13, 18), Color3.fromRGB(7, 8, 12), 135)

    local mainScale = Instance.new("UIScale", main)
    mainScale.Scale = 1

    local topGlow = Instance.new("Frame", main)
    topGlow.Size = UDim2.new(1, 0, 0, 2)
    topGlow.BackgroundColor3 = Config.Colors.White
    topGlow.BorderSizePixel = 0
    topGlow.ZIndex = 4
    local tgGrad = Instance.new("UIGradient", topGlow)
    tgGrad.Color = ColorSequence.new(Config.Colors.AccentAlt, Config.Colors.White)
    tgGrad.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1),
        NumberSequenceKeypoint.new(0.25, 0.2),
        NumberSequenceKeypoint.new(0.5, 0),
        NumberSequenceKeypoint.new(0.75, 0.2),
        NumberSequenceKeypoint.new(1, 1),
    })

    -- Left Sidebar (Adaptive Width)
    local sidebar = Instance.new("Frame", main)
    sidebar.Size = UDim2.new(0, sideW, 1, 0)
    sidebar.BackgroundColor3 = Config.Colors.Panel
    sidebar.BorderSizePixel = 0
    sidebar.Active = true

    local sideDiv = Instance.new("Frame", main)
    sideDiv.Size = UDim2.new(0, 1, 1, 0)
    sideDiv.Position = UDim2.fromOffset(sideW, 0)
    sideDiv.BackgroundColor3 = Config.Colors.Divider
    sideDiv.BorderSizePixel = 0

    local brandDrag = Instance.new("Frame", sidebar)
    brandDrag.Size = UDim2.new(1, 0, 0, headerH)
    brandDrag.BackgroundTransparency = 1
    makeHandleDraggable(brandDrag, main)

    local logoSz = phoneMode and 24 or 30
    local brandLogo = Instance.new("Frame", brandDrag)
    brandLogo.Size = UDim2.fromOffset(logoSz, logoSz)
    brandLogo.Position = UDim2.fromOffset(phoneMode and 10 or 14, math.floor((headerH - logoSz) * 0.5))
    brandLogo.BackgroundColor3 = Config.Colors.Card
    brandLogo.BorderSizePixel = 0
    Instance.new("UICorner", brandLogo).CornerRadius = UDim.new(0, phoneMode and 6 or 8)
    addStroke(brandLogo, Config.Colors.BorderBright, 1, 0.25)
    addGrad(brandLogo, Color3.fromRGB(30, 34, 46), Color3.fromRGB(16, 18, 25), 135)

    local brandMark = Instance.new("TextLabel", brandLogo)
    brandMark.Size = UDim2.fromScale(1, 1)
    brandMark.BackgroundTransparency = 1
    brandMark.Font = Enum.Font.GothamBlack
    brandMark.TextSize = phoneMode and 12 or 15
    brandMark.TextColor3 = Config.Colors.White
    brandMark.Text = "K"

    local bTextX = phoneMode and 40 or 52
    local brandTitle = Instance.new("TextLabel", brandDrag)
    brandTitle.Size = UDim2.new(1, -(bTextX + (phoneMode and 6 or 44)), 0, 16)
    brandTitle.Position = UDim2.fromOffset(bTextX, phoneMode and 7 or 14)
    brandTitle.BackgroundTransparency = 1
    brandTitle.TextXAlignment = Enum.TextXAlignment.Left
    brandTitle.TextTruncate = Enum.TextTruncate.AtEnd
    brandTitle.Font = Enum.Font.GothamBlack
    brandTitle.TextSize = phoneMode and 12 or 14
    brandTitle.TextColor3 = Config.Colors.White
    brandTitle.Text = "ᴋᴇʏʀᴏx"

    local brandPill = Instance.new("TextLabel", brandDrag)
    brandPill.Size = UDim2.fromOffset(32, 14)
    brandPill.Position = UDim2.new(1, -44, 0, 16)
    brandPill.BackgroundColor3 = Config.Colors.White
    brandPill.BackgroundTransparency = 0.88
    brandPill.Font = Enum.Font.GothamBold
    brandPill.TextSize = 8
    brandPill.TextColor3 = Config.Colors.Accent
    brandPill.Text = "HUB"
    brandPill.Visible = not phoneMode
    Instance.new("UICorner", brandPill).CornerRadius = UDim.new(0, 4)
    addStroke(brandPill, Config.Colors.BorderBright, 1, 0.35)

    local brandSub = Instance.new("TextLabel", brandDrag)
    brandSub.Size = UDim2.new(1, -(bTextX + 6), 0, 12)
    brandSub.Position = UDim2.fromOffset(bTextX, phoneMode and 24 or 34)
    brandSub.BackgroundTransparency = 1
    brandSub.TextXAlignment = Enum.TextXAlignment.Left
    brandSub.TextTruncate = Enum.TextTruncate.AtEnd
    brandSub.Font = Enum.Font.GothamBold
    brandSub.TextSize = phoneMode and 8 or 9
    brandSub.TextColor3 = Config.Colors.Muted
    brandSub.Text = phoneMode and "@ROBLOXHVHRU" or Config.TgTag

    local sideTopDiv = Instance.new("Frame", sidebar)
    sideTopDiv.Size = UDim2.new(1, 0, 0, 1)
    sideTopDiv.Position = UDim2.fromOffset(0, headerH)
    sideTopDiv.BackgroundColor3 = Config.Colors.Divider
    sideTopDiv.BorderSizePixel = 0

    local navBottomPad = showUserBadge and (phoneMode and 80 or 100) or 46
    local navList = Instance.new("Frame", sidebar)
    navList.Size = UDim2.new(1, phoneMode and -12 or -20, 1, -(headerH + navBottomPad))
    navList.Position = UDim2.fromOffset(phoneMode and 6 or 10, headerH + (phoneMode and 8 or 10))
    navList.BackgroundTransparency = 1
    local nl = Instance.new("UIListLayout", navList)
    nl.Padding = UDim.new(0, phoneMode and 4 or 6)

    if showUserBadge then
        local userBadge = Instance.new("Frame", sidebar)
        userBadge.Size = UDim2.new(1, phoneMode and -12 or -20, 0, phoneMode and 28 or 34)
        userBadge.Position = UDim2.new(0, phoneMode and 6 or 10, 1, phoneMode and -68 or -80)
        userBadge.BackgroundColor3 = Config.Colors.Input
        userBadge.BorderSizePixel = 0
        Instance.new("UICorner", userBadge).CornerRadius = UDim.new(0, 8)
        addStroke(userBadge, Config.Colors.Border, 1, 0.25)

        local statusDot = Instance.new("Frame", userBadge)
        statusDot.Size = UDim2.fromOffset(7, 7)
        statusDot.Position = UDim2.new(0, 10, 0.5, -3)
        statusDot.BackgroundColor3 = Config.Colors.Noob
        statusDot.BorderSizePixel = 0
        Instance.new("UICorner", statusDot).CornerRadius = UDim.new(1, 0)

        local userNameLbl = Instance.new("TextLabel", userBadge)
        userNameLbl.Size = UDim2.new(1, -26, 1, 0)
        userNameLbl.Position = UDim2.fromOffset(22, 0)
        userNameLbl.BackgroundTransparency = 1
        userNameLbl.TextXAlignment = Enum.TextXAlignment.Left
        userNameLbl.TextTruncate = Enum.TextTruncate.AtEnd
        userNameLbl.Font = Enum.Font.GothamMedium
        userNameLbl.TextSize = phoneMode and 9 or 10
        userNameLbl.TextColor3 = Config.Colors.Text
        userNameLbl.Text = LocalPlayer and LocalPlayer.DisplayName or "Player"
    end

    local unloadBtn = Instance.new("TextButton", sidebar)
    unloadBtn.Size = UDim2.new(1, phoneMode and -12 or -20, 0, phoneMode and 26 or 30)
    unloadBtn.Position = UDim2.new(0, phoneMode and 6 or 10, 1, phoneMode and -34 or -40)
    unloadBtn.BackgroundColor3 = Config.Colors.Card
    unloadBtn.AutoButtonColor = false
    unloadBtn.Font = Enum.Font.GothamBold
    unloadBtn.TextSize = phoneMode and 10 or 11
    unloadBtn.TextColor3 = Config.Colors.Pro
    unloadBtn.Text = phoneMode and "Unload" or "Unload Script"
    Instance.new("UICorner", unloadBtn).CornerRadius = UDim.new(0, 8)
    local unloadStroke = addStroke(unloadBtn, Config.Colors.Border, 1, 0)
    unloadBtn.MouseEnter:Connect(function()
        tween(unloadBtn, TI_Fast, { BackgroundColor3 = Color3.fromRGB(34, 18, 22) })
        tween(unloadStroke, TI_Fast, { Color = Config.Colors.Pro })
    end)
    unloadBtn.MouseLeave:Connect(function()
        tween(unloadBtn, TI_Fast, { BackgroundColor3 = Config.Colors.Card })
        tween(unloadStroke, TI_Fast, { Color = Config.Colors.Border })
    end)

    -- Right Content Area
    local rightPane = Instance.new("Frame", main)
    rightPane.Size = UDim2.new(1, -(sideW + 1), 1, 0)
    rightPane.Position = UDim2.fromOffset(sideW + 1, 0)
    rightPane.BackgroundTransparency = 1

    local header = Instance.new("Frame", rightPane)
    header.Size = UDim2.new(1, 0, 0, headerH)
    header.BackgroundTransparency = 1
    makeHandleDraggable(header, main)

    local pageTitle = Instance.new("TextLabel", header)
    pageTitle.Size = UDim2.new(1, phoneMode and -54 or -138, 0, phoneMode and 18 or 22)
    pageTitle.Position = UDim2.fromOffset(phoneMode and 12 or 18, phoneMode and 6 or 12)
    pageTitle.BackgroundTransparency = 1
    pageTitle.TextXAlignment = Enum.TextXAlignment.Left
    pageTitle.TextTruncate = Enum.TextTruncate.AtEnd
    pageTitle.Font = Enum.Font.GothamBold
    pageTitle.TextSize = phoneMode and 14 or 16
    pageTitle.TextColor3 = Config.Colors.White
    pageTitle.Text = "Auto Fight"

    local pageSub = Instance.new("TextLabel", header)
    pageSub.Size = UDim2.new(1, phoneMode and -54 or -138, 0, 13)
    pageSub.Position = UDim2.fromOffset(phoneMode and 12 or 18, phoneMode and 24 or 35)
    pageSub.BackgroundTransparency = 1
    pageSub.TextXAlignment = Enum.TextXAlignment.Left
    pageSub.TextTruncate = Enum.TextTruncate.AtEnd
    pageSub.Font = Enum.Font.Gotham
    pageSub.TextSize = phoneMode and 9 or 10
    pageSub.TextColor3 = Config.Colors.Muted
    pageSub.Text = phoneMode and "Drag bar to move menu" or "Weakest target farming & closest aura"

    if not phoneMode and hasKeyboard then
        local keyHint = Instance.new("TextLabel", header)
        keyHint.Size = UDim2.fromOffset(64, 22)
        keyHint.Position = UDim2.new(1, -110, 0.5, -11)
        keyHint.BackgroundColor3 = Config.Colors.Input
        keyHint.Font = Enum.Font.GothamBold
        keyHint.TextSize = 9
        keyHint.TextColor3 = Config.Colors.Muted
        keyHint.Text = "RSHIFT"
        Instance.new("UICorner", keyHint).CornerRadius = UDim.new(0, 6)
        addStroke(keyHint, Config.Colors.Border, 1, 0.15)
    end

    local closeSz = phoneMode and 28 or 26
    local closeBtn = Instance.new("TextButton", header)
    closeBtn.Size = UDim2.fromOffset(closeSz, closeSz)
    closeBtn.Position = UDim2.new(1, -(closeSz + 10), 0.5, -math.floor(closeSz * 0.5))
    closeBtn.BackgroundColor3 = Config.Colors.Card
    closeBtn.AutoButtonColor = false
    closeBtn.Font = Enum.Font.GothamBold
    closeBtn.TextSize = 15
    closeBtn.TextColor3 = Config.Colors.Muted
    closeBtn.Text = "×"
    Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 7)
    local closeStroke = addStroke(closeBtn, Config.Colors.Border, 1, 0)
    closeBtn.MouseEnter:Connect(function()
        tween(closeBtn, TI_Fast, { BackgroundColor3 = Config.Colors.CardHover, TextColor3 = Config.Colors.White })
        tween(closeStroke, TI_Fast, { Color = Config.Colors.BorderBright })
    end)
    closeBtn.MouseLeave:Connect(function()
        tween(closeBtn, TI_Fast, { BackgroundColor3 = Config.Colors.Card, TextColor3 = Config.Colors.Muted })
        tween(closeStroke, TI_Fast, { Color = Config.Colors.Border })
    end)

    local div = Instance.new("Frame", rightPane)
    div.Size = UDim2.new(1, 0, 0, 1)
    div.Position = UDim2.fromOffset(0, headerH)
    div.BackgroundColor3 = Config.Colors.Divider
    div.BorderSizePixel = 0

    local pagesHost = Instance.new("Frame", rightPane)
    pagesHost.Size = UDim2.new(1, 0, 1, -(headerH + 1))
    pagesHost.Position = UDim2.fromOffset(0, headerH + 1)
    pagesHost.BackgroundTransparency = 1
    pagesHost.ClipsDescendants = true

    -- Floating Mobile Toggle Pill (Tap = Open/Close Menu, Drag = Move Anywhere)
    local mobBtn = Instance.new("Frame", gui)
    mobBtn.Size = UDim2.fromOffset(44, 44)
    mobBtn.Position = UDim2.new(1, -56, 0.20, 0)
    mobBtn.BackgroundColor3 = Config.Colors.Panel
    mobBtn.BackgroundTransparency = 0.08
    mobBtn.BorderSizePixel = 0
    mobBtn.Active = true
    mobBtn.Visible = Config.HUD.MobileButton
    Instance.new("UICorner", mobBtn).CornerRadius = UDim.new(0, 12)
    local mobStroke = addStroke(mobBtn, Config.Colors.BorderBright, 1.2, 0.1)
    addGrad(mobBtn, Color3.fromRGB(26, 30, 42), Color3.fromRGB(12, 13, 18), 135)

    local mobLbl = Instance.new("TextLabel", mobBtn)
    mobLbl.Size = UDim2.fromScale(1, 1)
    mobLbl.BackgroundTransparency = 1
    mobLbl.Font = Enum.Font.GothamBlack
    mobLbl.TextSize = 18
    mobLbl.TextColor3 = Config.Colors.White
    mobLbl.Text = "K"

    local function syncMobVisual()
        mobStroke.Color = MenuVisible and Config.Colors.White or Config.Colors.BorderBright
        mobLbl.TextColor3 = MenuVisible and Config.Colors.White or Config.Colors.AccentAlt
    end

    local function toggleMenu(force)
        MenuVisible = (force ~= nil) and force or not MenuVisible
        if MenuVisible then
            mainScale.Scale = 0.96
            main.Visible = true
            tween(mainScale, TI_Fast, { Scale = 1 })
        else
            main.Visible = false
        end
        syncMobVisual()
    end
    closeBtn.MouseButton1Click:Connect(function() toggleMenu(false) end)
    syncMobVisual()

    do
        local mDrag, mInput, mStart, mPos, mMoved = false, nil, nil, nil, false
        mobBtn.InputBegan:Connect(function(inp)
            if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                mDrag, mInput, mStart, mPos, mMoved = true, inp, inp.Position, mobBtn.Position, false
            end
        end)
        track(UserInputService.InputChanged:Connect(function(inp)
            if mDrag and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp == mInput) then
                local d = inp.Position - mStart
                if math.abs(d.X) > 6 or math.abs(d.Y) > 6 then mMoved = true end
                if mMoved then
                    mobBtn.Position = clampUIPos(mobBtn, mPos, d)
                end
            end
        end))
        track(UserInputService.InputEnded:Connect(function(inp)
            if mDrag and (inp == mInput or (inp.UserInputType == Enum.UserInputType.MouseButton1 and mInput and mInput.UserInputType == Enum.UserInputType.MouseButton1)) then
                local wasTap = not mMoved
                mDrag, mInput = false, nil
                if wasTap then toggleMenu() end
            end
        end))
    end

    -- UI Builders (explicit AbsoluteContentSize layout = zero overlap bugs)
    local tabs, activeTab = {}, nil
    local function selectTab(obj)
        if activeTab == obj or not obj then return end
        for _, t in ipairs(tabs) do
            local on = (t == obj)
            t.Page.Visible = on
            t.Ind.Visible = on
            tween(t.Btn, TI_Fast, { BackgroundColor3 = on and Config.Colors.Card or Config.Colors.Panel })
            tween(t.Stroke, TI_Fast, { Transparency = on and 0 or 1, Color = on and Config.Colors.BorderBright or Config.Colors.Border })
            tween(t.Lbl, TI_Fast, { TextColor3 = on and Config.Colors.White or Config.Colors.Muted })
            t.SetIconCol(on and Config.Colors.White or Config.Colors.Muted)
        end
        activeTab = obj
        pageTitle.Text = obj.Name
        pageSub.Text = phoneMode and (obj.Sub .. " • drag top bar") or obj.Sub
    end

    local function createTab(name, iconKind, subtitle)
        local btn = Instance.new("TextButton", navList)
        btn.Size = UDim2.new(1, 0, 0, phoneMode and 31 or 38)
        btn.BackgroundColor3 = Config.Colors.Panel
        btn.AutoButtonColor = false
        btn.Text = ""
        Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
        local btnStroke = addStroke(btn, Config.Colors.Border, 1, 1)

        local ind = Instance.new("Frame", btn)
        ind.Size = UDim2.fromOffset(3, phoneMode and 16 or 20)
        ind.Position = UDim2.new(0, 4, 0.5, phoneMode and -8 or -10)
        ind.BackgroundColor3 = Config.Colors.White
        ind.Visible = false
        Instance.new("UICorner", ind).CornerRadius = UDim.new(1, 0)

        local iconFrame, setIconCol = buildNavIcon(btn, iconKind, Config.Colors.Muted)
        iconFrame.Position = UDim2.new(0, phoneMode and 10 or 14, 0.5, -8)

        local lbl = Instance.new("TextLabel", btn)
        lbl.Size = UDim2.new(1, phoneMode and -32 or -42, 1, 0)
        lbl.Position = UDim2.fromOffset(phoneMode and 30 or 38, 0)
        lbl.BackgroundTransparency = 1
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.TextTruncate = Enum.TextTruncate.AtEnd
        lbl.Font = Enum.Font.GothamBold
        lbl.TextSize = phoneMode and 10 or 12
        lbl.TextColor3 = Config.Colors.Muted
        lbl.Text = name

        local scroll = Instance.new("ScrollingFrame", pagesHost)
        scroll.Size = UDim2.fromScale(1, 1)
        scroll.BackgroundTransparency = 1
        scroll.BorderSizePixel = 0
        scroll.ScrollBarThickness = phoneMode and 4 or 3
        scroll.ScrollBarImageColor3 = Config.Colors.BorderBright
        scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
        scroll.Visible = false

        local leftCol = Instance.new("Frame", scroll)
        leftCol.BackgroundTransparency = 1
        local leftLay = Instance.new("UIListLayout", leftCol)
        leftLay.Padding = UDim.new(0, phoneMode and 10 or 12)

        local rightCol = Instance.new("Frame", scroll)
        rightCol.BackgroundTransparency = 1
        local rightLay = Instance.new("UIListLayout", rightCol)
        rightLay.Padding = UDim.new(0, phoneMode and 10 or 12)

        local function syncCanvas()
            local lh = leftLay.AbsoluteContentSize.Y
            local rh = rightLay.AbsoluteContentSize.Y
            if phoneMode then
                leftCol.Position = UDim2.fromOffset(10, 10)
                leftCol.Size = UDim2.new(1, -22, 0, lh)
                rightCol.Position = UDim2.fromOffset(10, lh + 20)
                rightCol.Size = UDim2.new(1, -22, 0, rh)
                scroll.CanvasSize = UDim2.fromOffset(0, lh + rh + 32)
            else
                leftCol.Position = UDim2.fromOffset(14, 14)
                leftCol.Size = UDim2.new(0.5, -21, 0, lh)
                rightCol.Position = UDim2.new(0.5, 5, 0, 14)
                rightCol.Size = UDim2.new(0.5, -21, 0, rh)
                scroll.CanvasSize = UDim2.fromOffset(0, math.max(lh, rh) + 28)
            end
        end
        leftLay:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(syncCanvas)
        rightLay:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(syncCanvas)

        local obj = { Name = name, Sub = subtitle or "", Btn = btn, Stroke = btnStroke, Ind = ind, Lbl = lbl, Page = scroll, Left = leftCol, Right = rightCol, SetIconCol = setIconCol, Sync = syncCanvas }
        table.insert(tabs, obj)
        btn.MouseEnter:Connect(function()
            if activeTab ~= obj then
                tween(btn, TI_Fast, { BackgroundColor3 = Config.Colors.Input })
                tween(lbl, TI_Fast, { TextColor3 = Config.Colors.Text })
            end
        end)
        btn.MouseLeave:Connect(function()
            if activeTab ~= obj then
                tween(btn, TI_Fast, { BackgroundColor3 = Config.Colors.Panel })
                tween(lbl, TI_Fast, { TextColor3 = Config.Colors.Muted })
            end
        end)
        btn.MouseButton1Click:Connect(function() selectTab(obj) end)
        return obj
    end

    local function addCard(tab, side, title)
        local card = Instance.new("Frame", (side == "Right") and tab.Right or tab.Left)
        card.Size = UDim2.new(1, 0, 0, 44)
        card.BackgroundColor3 = Config.Colors.Card
        card.BorderSizePixel = 0
        Instance.new("UICorner", card).CornerRadius = UDim.new(0, 10)
        addStroke(card, Config.Colors.Border, 1, 0)
        addGrad(card, Color3.fromRGB(22, 24, 32), Color3.fromRGB(16, 17, 23), 90)

        local pad = Instance.new("UIPadding", card)
        pad.PaddingLeft = UDim.new(0, phoneMode and 11 or 13); pad.PaddingRight = UDim.new(0, phoneMode and 11 or 13)
        pad.PaddingTop = UDim.new(0, 10); pad.PaddingBottom = UDim.new(0, 11)

        local lay = Instance.new("UIListLayout", card)
        lay.Padding = UDim.new(0, 8)
        lay:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
            card.Size = UDim2.new(1, 0, 0, lay.AbsoluteContentSize.Y + 21)
        end)

        local hdr = Instance.new("Frame", card)
        hdr.Size = UDim2.new(1, 0, 0, 21)
        hdr.BackgroundTransparency = 1

        local accentBar = Instance.new("Frame", hdr)
        accentBar.Size = UDim2.fromOffset(3, 12)
        accentBar.Position = UDim2.fromOffset(0, 3)
        accentBar.BackgroundColor3 = Config.Colors.Accent
        accentBar.BorderSizePixel = 0
        Instance.new("UICorner", accentBar).CornerRadius = UDim.new(1, 0)

        local h = Instance.new("TextLabel", hdr)
        h.Size = UDim2.new(1, -10, 0, 17)
        h.Position = UDim2.fromOffset(9, 0)
        h.BackgroundTransparency = 1; h.TextXAlignment = Enum.TextXAlignment.Left
        h.TextTruncate = Enum.TextTruncate.AtEnd
        h.Font = Enum.Font.GothamBold; h.TextSize = phoneMode and 11 or 12; h.TextColor3 = Config.Colors.White; h.Text = title

        local sep = Instance.new("Frame", hdr)
        sep.Size = UDim2.new(1, 0, 0, 1)
        sep.Position = UDim2.fromOffset(0, 20)
        sep.BackgroundColor3 = Config.Colors.Divider
        sep.BorderSizePixel = 0

        return card
    end

    local function formatBind(k)
        return k and k.Name or "NONE"
    end

    local function addToggle(card, text, init, cb, bindId)
        local state = init
        local showBind = bindId and hasKeyboard
        local row = Instance.new("Frame", card)
        row.Size = UDim2.new(1, 0, 0, phoneMode and 27 or 24)
        row.BackgroundTransparency = 1

        local lbl = Instance.new("TextLabel", row)
        lbl.Size = UDim2.new(1, showBind and -98 or -48, 1, 0)
        lbl.BackgroundTransparency = 1; lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.TextTruncate = Enum.TextTruncate.AtEnd
        lbl.Font = Enum.Font.GothamMedium; lbl.TextSize = 11; lbl.TextColor3 = Config.Colors.Text; lbl.Text = text

        local trackBg = Instance.new("TextButton", row)
        trackBg.Size = UDim2.fromOffset(40, phoneMode and 20 or 18)
        trackBg.Position = UDim2.new(1, -40, 0.5, phoneMode and -10 or -9)
        trackBg.BackgroundColor3 = state and Config.Colors.White or Config.Colors.TrackOff
        trackBg.AutoButtonColor = false; trackBg.Text = ""
        Instance.new("UICorner", trackBg).CornerRadius = UDim.new(1, 0)
        local trackStroke = addStroke(trackBg, state and Config.Colors.White or Config.Colors.Border, 1, state and 0.6 or 0.1)

        local kSz = phoneMode and 14 or 12
        local knob = Instance.new("Frame", trackBg)
        knob.Size = UDim2.fromOffset(kSz, kSz)
        knob.Position = state and UDim2.fromOffset(40 - kSz - 3, 3) or UDim2.fromOffset(3, 3)
        knob.BackgroundColor3 = state and Config.Colors.Bg or Config.Colors.Muted
        Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

        local function setVal(v)
            state = v
            tween(trackBg, TI_Fast, { BackgroundColor3 = v and Config.Colors.White or Config.Colors.TrackOff })
            tween(trackStroke, TI_Fast, { Color = v and Config.Colors.White or Config.Colors.Border, Transparency = v and 0.6 or 0.1 })
            tween(knob, TI_Fast, { Position = v and UDim2.fromOffset(40 - kSz - 3, 3) or UDim2.fromOffset(3, 3), BackgroundColor3 = v and Config.Colors.Bg or Config.Colors.Muted })
            cb(v)
        end
        trackBg.MouseButton1Click:Connect(function() setVal(not state) end)

        if showBind then
            local kb = Instance.new("TextButton", row)
            kb.Size = UDim2.fromOffset(48, 18)
            kb.Position = UDim2.new(1, -92, 0.5, -9)
            kb.BackgroundColor3 = Config.Colors.Input
            kb.AutoButtonColor = false
            kb.Font = Enum.Font.GothamBold; kb.TextSize = 9; kb.TextColor3 = Config.Colors.Muted
            kb.Text = formatBind(Config.Binds[bindId])
            Instance.new("UICorner", kb).CornerRadius = UDim.new(0, 5)
            local kbStroke = addStroke(kb, Config.Colors.Border, 1, 0.1)
            kb.MouseEnter:Connect(function() tween(kbStroke, TI_Fast, { Color = Config.Colors.BorderBright }) end)
            kb.MouseLeave:Connect(function() if not IsBinding then tween(kbStroke, TI_Fast, { Color = Config.Colors.Border }) end end)
            kb.MouseButton1Click:Connect(function()
                if IsBinding then return end
                IsBinding = true; kb.Text = "..."; kb.TextColor3 = Config.Colors.White; kbStroke.Color = Config.Colors.White
                local conn; conn = UserInputService.InputBegan:Connect(function(inp)
                    if inp.UserInputType == Enum.UserInputType.Keyboard then
                        conn:Disconnect(); IsBinding = false
                        if inp.KeyCode == Enum.KeyCode.Escape or inp.KeyCode == Enum.KeyCode.Backspace then
                            Config.Binds[bindId] = nil
                        else
                            Config.Binds[bindId] = inp.KeyCode
                        end
                        kb.Text = formatBind(Config.Binds[bindId])
                        kb.TextColor3 = Config.Binds[bindId] and Config.Colors.Text or Config.Colors.Muted
                        kbStroke.Color = Config.Colors.Border
                    end
                end)
            end)
            table.insert(BindRegistry, { Id = bindId, Toggle = function() setVal(not state) end })
        end
    end

    local function addSlider(card, text, minV, maxV, init, dec, cb, unit)
        local val = init
        local wrap = Instance.new("Frame", card)
        wrap.Size = UDim2.new(1, 0, 0, phoneMode and 41 or 36)
        wrap.BackgroundTransparency = 1

        local lbl = Instance.new("TextLabel", wrap)
        lbl.Size = UDim2.new(0.66, 0, 0, 15); lbl.BackgroundTransparency = 1; lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.TextTruncate = Enum.TextTruncate.AtEnd
        lbl.Font = Enum.Font.GothamMedium; lbl.TextSize = 11; lbl.TextColor3 = Config.Colors.Text; lbl.Text = text

        local vPill = Instance.new("Frame", wrap)
        vPill.Size = UDim2.new(0.32, 0, 0, 16); vPill.Position = UDim2.new(0.68, 0, 0, 0)
        vPill.BackgroundColor3 = Config.Colors.Input
        Instance.new("UICorner", vPill).CornerRadius = UDim.new(0, 5)
        addStroke(vPill, Config.Colors.Border, 1, 0.2)

        local vLbl = Instance.new("TextLabel", vPill)
        vLbl.Size = UDim2.new(1, -6, 1, 0); vLbl.Position = UDim2.fromOffset(3, 0)
        vLbl.BackgroundTransparency = 1; vLbl.TextXAlignment = Enum.TextXAlignment.Center
        vLbl.Font = Enum.Font.GothamBold; vLbl.TextSize = 10; vLbl.TextColor3 = Config.Colors.Accent

        local hit = Instance.new("Frame", wrap)
        hit.Size = UDim2.new(1, 0, 0, phoneMode and 22 or 16)
        hit.Position = UDim2.fromOffset(0, 18)
        hit.BackgroundTransparency = 1
        hit.Active = true
        local bar = Instance.new("Frame", hit)
        bar.Size = UDim2.new(1, 0, 0, phoneMode and 6 or 5); bar.Position = UDim2.new(0, 0, 0.5, phoneMode and -3 or -2)
        bar.BackgroundColor3 = Config.Colors.TrackOff; bar.BorderSizePixel = 0
        Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)

        local fill = Instance.new("Frame", bar)
        fill.BackgroundColor3 = Config.Colors.White; fill.BorderSizePixel = 0
        Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)
        addGrad(fill, Config.Colors.AccentAlt, Config.Colors.White, 0)

        local tBase = phoneMode and 14 or 11
        local thumb = Instance.new("Frame", bar)
        thumb.Size = UDim2.fromOffset(tBase, tBase)
        thumb.AnchorPoint = Vector2.new(0.5, 0.5)
        thumb.Position = UDim2.new(0, 0, 0.5, 0)
        thumb.BackgroundColor3 = Config.Colors.White
        thumb.BorderSizePixel = 0
        Instance.new("UICorner", thumb).CornerRadius = UDim.new(1, 0)
        addStroke(thumb, Config.Colors.Bg, 1.5, 0)

        local function apply(pct)
            pct = math.clamp(pct, 0, 1)
            local raw = minV + (maxV - minV) * pct
            local m = 10 ^ dec
            val = math.floor(raw * m + 0.5) / m
            fill.Size = UDim2.fromScale(pct, 1)
            thumb.Position = UDim2.new(pct, 0, 0.5, 0)
            vLbl.Text = string.format("%." .. dec .. "f%s", val, unit or "")
            cb(val)
        end
        apply((init - minV) / math.max(maxV - minV, 0.001))

        local drag, dragInp = false, nil
        local function upd(x) apply((x - bar.AbsolutePosition.X) / math.max(bar.AbsoluteSize.X, 1)) end
        hit.MouseEnter:Connect(function() tween(thumb, TI_Fast, { Size = UDim2.fromOffset(tBase + 2, tBase + 2) }) end)
        hit.MouseLeave:Connect(function() if not drag then tween(thumb, TI_Fast, { Size = UDim2.fromOffset(tBase, tBase) }) end end)
        hit.InputBegan:Connect(function(inp)
            if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                drag, dragInp = true, inp
                if activeTab then activeTab.Page.ScrollingEnabled = false end
                tween(thumb, TI_Fast, { Size = UDim2.fromOffset(tBase + 3, tBase + 3) })
                upd(inp.Position.X)
            end
        end)
        track(UserInputService.InputChanged:Connect(function(inp)
            if drag and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp == dragInp) then
                upd(inp.Position.X)
            end
        end))
        track(UserInputService.InputEnded:Connect(function(inp)
            if drag and (inp == dragInp or (inp.UserInputType == Enum.UserInputType.MouseButton1 and dragInp and dragInp.UserInputType == Enum.UserInputType.MouseButton1)) then
                drag, dragInp = false, nil
                if activeTab then activeTab.Page.ScrollingEnabled = true end
                tween(thumb, TI_Fast, { Size = UDim2.fromOffset(tBase, tBase) })
            end
        end))
    end

    local function addCycle(card, text, opts, init, cb)
        local idx = table.find(opts, init) or 1
        local row = Instance.new("Frame", card)
        row.Size = UDim2.new(1, 0, 0, 24); row.BackgroundTransparency = 1
        local lbl = Instance.new("TextLabel", row)
        lbl.Size = UDim2.new(0.47, 0, 1, 0); lbl.BackgroundTransparency = 1; lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.TextTruncate = Enum.TextTruncate.AtEnd
        lbl.Font = Enum.Font.GothamMedium; lbl.TextSize = 11; lbl.TextColor3 = Config.Colors.Text; lbl.Text = text
        local btn = Instance.new("TextButton", row)
        btn.Size = UDim2.new(0.51, 0, 0, 22); btn.Position = UDim2.new(0.49, 0, 0.5, -11)
        btn.BackgroundColor3 = Config.Colors.Input; btn.AutoButtonColor = false
        btn.Font = Enum.Font.GothamBold; btn.TextSize = 10; btn.TextColor3 = Config.Colors.Accent; btn.Text = opts[idx] .. "  ▾"
        Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)
        local bStroke = addStroke(btn, Config.Colors.Border, 1, 0.1)
        btn.MouseEnter:Connect(function()
            tween(btn, TI_Fast, { BackgroundColor3 = Config.Colors.CardHover })
            tween(bStroke, TI_Fast, { Color = Config.Colors.BorderBright })
        end)
        btn.MouseLeave:Connect(function()
            tween(btn, TI_Fast, { BackgroundColor3 = Config.Colors.Input })
            tween(bStroke, TI_Fast, { Color = Config.Colors.Border })
        end)
        btn.MouseButton1Click:Connect(function()
            idx = (idx % #opts) + 1
            btn.Text = opts[idx] .. "  ▾"
            cb(opts[idx])
        end)
    end

    local function addButton(card, text, cb)
        local b = Instance.new("TextButton", card)
        b.Size = UDim2.new(1, 0, 0, 27)
        b.BackgroundColor3 = Config.Colors.Input; b.AutoButtonColor = false
        b.Font = Enum.Font.GothamBold; b.TextSize = 11; b.TextColor3 = Config.Colors.White; b.Text = text
        Instance.new("UICorner", b).CornerRadius = UDim.new(0, 7)
        local bStroke = addStroke(b, Config.Colors.Border, 1, 0.05)
        b.MouseEnter:Connect(function()
            tween(b, TI_Fast, { BackgroundColor3 = Config.Colors.CardHover })
            tween(bStroke, TI_Fast, { Color = Config.Colors.BorderBright })
        end)
        b.MouseLeave:Connect(function()
            tween(b, TI_Fast, { BackgroundColor3 = Config.Colors.Input })
            tween(bStroke, TI_Fast, { Color = Config.Colors.Border })
        end)
        b.MouseButton1Click:Connect(cb)
    end

    -- ========================================================================
    -- POPULATE TABS (BALANCED 2 COLUMNS EACH)
    -- ========================================================================
    local combatTab = createTab("Auto Fight", "sword", "Weakest target farming & closest aura")
    local visualsTab = createTab("ESP & Visuals", "eye", "Highlight beginners (green) & strong players (red)")
    local godTab = createTab("God Mode", "shield", "Client protection & mobility helpers")
    local hudTab = createTab("HUD & FPS", "hud", "Watermark, Target HUD & FPS optimizer")

    do
        local afCard = addCard(combatTab, "Left", "Auto Fight (Fight Club / Weakest)")
        addToggle(afCard, "Enable Auto Fight", Config.AutoFight.Enabled, function(v)
            Config.AutoFight.Enabled = v
            if v and Config.AutoFight.ArenaLock and not ArenaCenter and CachedMyHRP then
                ArenaCenter = CachedMyHRP.Position
            end
            notify("Auto Fight", v and "Hunting weakest players" or "Stopped", v and Config.Colors.Noob or Config.Colors.Pro)
        end, "AutoFight")
        addCycle(afCard, "Move Mode", { "WalkTo", "SafeStep", "TweenBehind" }, Config.AutoFight.MoveMode, function(v) Config.AutoFight.MoveMode = v end)
        addToggle(afCard, "Sticky Target (No Switch)", Config.AutoFight.StickyTarget, function(v) Config.AutoFight.StickyTarget = v end)
        addToggle(afCard, "Avoid Stronger (Pro)", Config.AutoFight.AvoidStrong, function(v) Config.AutoFight.AvoidStrong = v end)
        addToggle(afCard, "Skip Spawn & SafeZone", Config.AutoFight.SkipSafeZone, function(v) Config.AutoFight.SkipSafeZone = v end)
        addToggle(afCard, "Arena Lock (Stay in Ring)", Config.AutoFight.ArenaLock, function(v)
            Config.AutoFight.ArenaLock = v
            if v and not ArenaCenter and CachedMyHRP then
                ArenaCenter = CachedMyHRP.Position
                notify("Arena Lock", "Locked around current position", Config.Colors.Noob)
            end
        end)
        addButton(afCard, "Set Arena Center Here", function()
            if CachedMyHRP then
                ArenaCenter = CachedMyHRP.Position
                Config.AutoFight.ArenaLock = true
                notify("Arena Set", "Radius: " .. Config.AutoFight.ArenaRadius .. " st", Config.Colors.Noob)
            end
        end)
        addSlider(afCard, "Arena Radius", 35, 300, Config.AutoFight.ArenaRadius, 0, function(v) Config.AutoFight.ArenaRadius = v end, " st")
        addSlider(afCard, "Respawn Grace", 0.0, 10.0, Config.AutoFight.RespawnGrace, 1, function(v) Config.AutoFight.RespawnGrace = v end, "s")
        addToggle(afCard, "Auto Equip Tool", Config.AutoFight.AutoEquip, function(v) Config.AutoFight.AutoEquip = v end)
        addToggle(afCard, "Touch Hitbox (Fast)", Config.AutoFight.TouchHitbox, function(v) Config.AutoFight.TouchHitbox = v end)
        addToggle(afCard, "Simulate M1 Click (PC)", Config.AutoFight.SimulateClick, function(v) Config.AutoFight.SimulateClick = v end)
        addToggle(afCard, "Target Weak NPCs Too", Config.AutoFight.TargetNPCs, function(v) Config.AutoFight.TargetNPCs = v end)
        addToggle(afCard, "Team Check", Config.AutoFight.TeamCheck, function(v) Config.AutoFight.TeamCheck = v end)
        addToggle(afCard, "Override WalkSpeed", Config.AutoFight.OverrideSpeed, function(v) Config.AutoFight.OverrideSpeed = v end)
        addSlider(afCard, "Walk/Step Speed", 16, 45, Config.AutoFight.WalkSpeed, 0, function(v) Config.AutoFight.WalkSpeed = v end)
        addSlider(afCard, "Tween Speed", 20, 80, Config.AutoFight.TweenSpeed, 0, function(v) Config.AutoFight.TweenSpeed = v end)
        addSlider(afCard, "Attack Range", 4, 24, Config.AutoFight.AttackRange, 0, function(v) Config.AutoFight.AttackRange = v end, " st")
        addToggle(afCard, "No Attack Cooldown (Fast)", Config.AutoFight.NoCooldown, function(v) Config.AutoFight.NoCooldown = v end)
        addSlider(afCard, "Attack Delay", 0.00, 0.40, Config.AutoFight.AttackDelay, 2, function(v) Config.AutoFight.AttackDelay = v end, "s")
        addSlider(afCard, "No-Dmg Switch", 1.0, 6.0, Config.AutoFight.SwitchNoDmgSec, 1, function(v) Config.AutoFight.SwitchNoDmgSec = v end, "s")
        addSlider(afCard, "Noob Cap (0=Auto)", 0, 500, Config.AutoFight.NoobLevelCap, 0, function(v) Config.AutoFight.NoobLevelCap = v end)

        local kaCard = addCard(combatTab, "Right", "Killaura (Step-In Point Blank)")
        addToggle(kaCard, "Enable Killaura", Config.Killaura.Enabled, function(v)
            Config.Killaura.Enabled = v
            notify("Killaura", v and "Active" or "Off", v and Config.Colors.White or Config.Colors.Muted)
        end, "Killaura")
        addToggle(kaCard, "Chase Into Fist Range", Config.Killaura.ChaseEnabled, function(v) Config.Killaura.ChaseEnabled = v end)
        addToggle(kaCard, "Look At Target", Config.Killaura.LookAtTarget, function(v) Config.Killaura.LookAtTarget = v end)
        addToggle(kaCard, "Auto Equip Tool", Config.Killaura.AutoEquip, function(v) Config.Killaura.AutoEquip = v end)
        addToggle(kaCard, "Touch Hitbox (Fast)", Config.Killaura.TouchHitbox, function(v) Config.Killaura.TouchHitbox = v end)
        addToggle(kaCard, "Simulate M1 Click (PC)", Config.Killaura.SimulateClick, function(v) Config.Killaura.SimulateClick = v end)
        addToggle(kaCard, "Skip Spawn & SafeZone", Config.Killaura.SkipSafeZone, function(v) Config.Killaura.SkipSafeZone = v end)
        addToggle(kaCard, "Team Check", Config.Killaura.TeamCheck, function(v) Config.Killaura.TeamCheck = v end)
        addToggle(kaCard, "Draw Aura Ring", Config.Killaura.ShowRing, function(v) Config.Killaura.ShowRing = v end)
        addSlider(kaCard, "Chase Range", 6, 60, Config.Killaura.Range, 0, function(v) Config.Killaura.Range = v end, " st")
        addSlider(kaCard, "Hit Range (Point Blank)", 4, 18, Config.Killaura.HitRange, 1, function(v) Config.Killaura.HitRange = v end, " st")
        addSlider(kaCard, "Hit Delay", 0.00, 0.40, Config.Killaura.AttackDelay, 2, function(v) Config.Killaura.AttackDelay = v end, "s")

        local fkCard = addCard(combatTab, "Right", "Auto Farm Kill (Underground X)")
        addToggle(fkCard, "Enable Auto Farm Kill", Config.FarmKill.Enabled, function(v)
            Config.FarmKill.Enabled = v
            if not v then restoreAutoFarmKill() end
            notify("Auto Farm Kill", v and "Flying under floor & hunting low HP" or "Restored", v and Config.Colors.Noob or Config.Colors.Pro)
        end, "FarmKill")
        addToggle(fkCard, "Wait Only For Low HP", Config.FarmKill.OnlyLowHP, function(v) Config.FarmKill.OnlyLowHP = v end)
        addToggle(fkCard, "Hold X Mode (Finisher)", Config.FarmKill.HoldMode, function(v)
            Config.FarmKill.HoldMode = v
            if not v then releaseSkillKey() end
        end)
        addToggle(fkCard, "Skip Full Arenas", Config.FarmKill.AntiFullArena, function(v) Config.FarmKill.AntiFullArena = v end)
        addCycle(fkCard, "Skill Key", { "X", "Z", "C", "V", "E", "F", "R" }, Config.FarmKill.SkillKey, function(v)
            if v ~= Config.FarmKill.SkillKey then releaseSkillKey() end
            Config.FarmKill.SkillKey = v
        end)
        addToggle(fkCard, "Also M1 Click", Config.FarmKill.AlsoClick, function(v) Config.FarmKill.AlsoClick = v end)
        addToggle(fkCard, "Instant Underground Snap", Config.FarmKill.InstantSnap, function(v) Config.FarmKill.InstantSnap = v end)
        addToggle(fkCard, "Skip Spawn & SafeZone", Config.FarmKill.SkipSafeZone, function(v) Config.FarmKill.SkipSafeZone = v end)
        addToggle(fkCard, "Team Check", Config.FarmKill.TeamCheck, function(v) Config.FarmKill.TeamCheck = v end)
        addSlider(fkCard, "Target Below HP%", 10, 100, Config.FarmKill.LowHPPercent, 0, function(v) Config.FarmKill.LowHPPercent = v end, "%")
        addSlider(fkCard, "Hold Duration", 0.5, 5.0, Config.FarmKill.HoldSeconds, 1, function(v) Config.FarmKill.HoldSeconds = v end, "s")
        addSlider(fkCard, "Underground Depth", -4.0, 14.0, Config.FarmKill.UnderDepth, 1, function(v) Config.FarmKill.UnderDepth = v end, " st")
        addSlider(fkCard, "Fly Speed", 30, 250, Config.FarmKill.FlySpeed, 0, function(v) Config.FarmKill.FlySpeed = v end)
        addSlider(fkCard, "Key Delay (Tap Mode)", 0.00, 0.50, Config.FarmKill.KeyDelay, 2, function(v) Config.FarmKill.KeyDelay = v end, "s")
    end

    do
        local espCard = addCard(visualsTab, "Left", "Tier ESP (Noobs vs Pro)")
        addToggle(espCard, "Enable ESP", Config.ESP.Enabled, function(v) Config.ESP.Enabled = v end, "ESP")
        addCycle(espCard, "Box Type", { "Corner", "Full", "Off" }, Config.ESP.BoxType, function(v) Config.ESP.BoxType = v end)
        addToggle(espCard, "Health Bar", Config.ESP.HealthBar, function(v) Config.ESP.HealthBar = v end)
        addToggle(espCard, "Tier + Level Info", Config.ESP.ShowInfo, function(v) Config.ESP.ShowInfo = v end)
        addToggle(espCard, "Skeleton ESP", Config.ESP.Skeleton, function(v) Config.ESP.Skeleton = v end)
        addToggle(espCard, "Tracers", Config.ESP.Tracers, function(v) Config.ESP.Tracers = v end)

        local tierCard = addCard(visualsTab, "Right", "Chams & Detection Rules")
        addToggle(tierCard, "Chams Highlight", Config.ESP.Chams, function(v) Config.ESP.Chams = v end)
        addToggle(tierCard, "Team Check", Config.ESP.TeamCheck, function(v) Config.ESP.TeamCheck = v end)
        addSlider(tierCard, "Max Distance", 200, 3000, Config.ESP.MaxDistance, 0, function(v) Config.ESP.MaxDistance = v end, "m")
        addSlider(tierCard, "Weak Ratio (Noob <=)", 0.30, 1.30, Config.AutoFight.WeakRatio, 2, function(v) Config.AutoFight.WeakRatio = v end, "x")
        addSlider(tierCard, "Strong Ratio (Pro >=)", 1.05, 3.00, Config.AutoFight.StrongRatio, 2, function(v) Config.AutoFight.StrongRatio = v end, "x")
    end

    do
        local gmCard = addCard(godTab, "Left", "God Mode (Safe FE Protections)")
        addToggle(gmCard, "Enable God Mode", Config.GodMode.Enabled, function(v)
            Config.GodMode.Enabled = v
            if not v then restoreGodMode() end
            notify("God Mode", v and ("Mode: " .. Config.GodMode.Mode) or "Disabled", v and Config.Colors.Noob or Config.Colors.Pro)
        end, "GodMode")
        addCycle(gmCard, "Mode", { "HealthLock", "AntiHitbox", "Hybrid", "DeleteHumanoid" }, Config.GodMode.Mode, function(v)
            Config.GodMode.Mode = v
        end)
        addToggle(gmCard, "Anti Ragdoll", Config.GodMode.AntiRagdoll, function(v) Config.GodMode.AntiRagdoll = v end)
        addToggle(gmCard, "Auto Evade Low HP", Config.GodMode.AutoEvadeLowHP, function(v) Config.GodMode.AutoEvadeLowHP = v end)
        addSlider(gmCard, "Evade Below HP%", 10, 80, Config.GodMode.EvadeHPPercent, 0, function(v) Config.GodMode.EvadeHPPercent = v end, "%")

        local moveCard = addCard(godTab, "Right", "Movement & Utility")
        addToggle(moveCard, "Custom WalkSpeed", Config.GodMode.WalkSpeedEnabled, function(v) Config.GodMode.WalkSpeedEnabled = v end)
        addSlider(moveCard, "WalkSpeed", 16, 45, Config.GodMode.WalkSpeed, 0, function(v) Config.GodMode.WalkSpeed = v end)
        addToggle(moveCard, "Anti-AFK", Config.GodMode.AntiAFK, function(v) Config.GodMode.AntiAFK = v end)
    end

    do
        local hCard = addCard(hudTab, "Left", "HUD & Watermark")
        addToggle(hCard, "Watermark (ᴋᴇʏʀᴏx hub)", Config.HUD.Watermark, function(v)
            Config.HUD.Watermark = v
            wm.Visible = v
        end)
        addToggle(hCard, "Target HUD", Config.HUD.TargetHud, function(v)
            Config.HUD.TargetHud = v
            if not v then tgtHud.Visible = false end
        end)
        addToggle(hCard, "Preview Target HUD", Config.HUD.PreviewTargetHud, function(v)
            Config.HUD.PreviewTargetHud = v
        end)
        addToggle(hCard, "Mobile Toggle Button", Config.HUD.MobileButton, function(v)
            Config.HUD.MobileButton = v
            mobBtn.Visible = v
        end)
        addButton(hCard, "Reset HUD Positions", function()
            wm.Position = phoneMode and UDim2.new(0.5, 0, 0, 8) or UDim2.fromOffset(14, 12)
            tgtHud.Position = UDim2.new(0.5, 0, phoneMode and 0.68 or 0.78, 0)
            mobBtn.Position = UDim2.new(1, -56, 0.20, 0)
            main.Position = UDim2.new(0.5, 0, 0.5, 0)
        end)

        local fCard = addCard(hudTab, "Right", "FPS & Performance")
        addToggle(fCard, "FPS Boost (Low GFX)", Config.HUD.FpsBoost, function(v) applyFpsBoost(v) end)
        addToggle(fCard, "Unlock FPS Cap", Config.HUD.UnlockFps, function(v)
            Config.HUD.UnlockFps = v
            if type(setfpscap) == "function" then
                pcall(setfpscap, v and Config.HUD.FpsCap or 60)
            end
        end)
        addSlider(fCard, "FPS Cap", 60, 360, Config.HUD.FpsCap, 0, function(v)
            Config.HUD.FpsCap = v
            if Config.HUD.UnlockFps and type(setfpscap) == "function" then
                pcall(setfpscap, v)
            end
        end)
    end

    for _, t in ipairs(tabs) do t.Sync() end
    selectTab(tabs[1])

    -- ========================================================================
    -- LOOPS (RenderStepped + Heartbeat + InputBegan + Anti-AFK)
    -- ========================================================================
    local fpsFrames, fpsLast = 0, os.clock()
    local lastAvatarId = -1
    local lastTargetKey = nil
    local hpDisplayPct = 1
    local hpTrailPct = 1

    track(RunService.RenderStepped:Connect(function(dt)
        if Unloaded then return end
        Camera = Workspace.CurrentCamera
        local now = os.clock()
        if Config.FarmKill.Enabled and CachedMyHRP then
            CachedMyHRP.AssemblyLinearVelocity = Vector3.zero
        end

        updateESP(gui, now)

        if Config.Killaura.Enabled and Config.Killaura.ShowRing and HasDrawing and Camera and CachedMyHRP then
            if not RingDraw then
                RingDraw = {}
                for i = 1, AuraRingParts do
                    RingDraw[i] = newDraw("Line", { Thickness = 1.4, Color = Config.Colors.White, Transparency = 0.65, Visible = false })
                end
            end
            local center = CachedMyHRP.Position - Vector3.new(0, 2.5, 0)
            local r = Config.Killaura.Range
            local prevPt = nil
            for i = 0, AuraRingParts do
                local ang = (i / AuraRingParts) * math.pi * 2
                local wp = center + Vector3.new(math.cos(ang) * r, 0, math.sin(ang) * r)
                local sp, vis = Camera:WorldToViewportPoint(wp)
                local pt = (vis and sp.Z > 0) and Vector2.new(sp.X, sp.Y) or nil
                if i > 0 then
                    local ln = RingDraw[i]
                    if prevPt and pt then ln.From = prevPt; ln.To = pt; ln.Visible = true else ln.Visible = false end
                end
                prevPt = pt
            end
        elseif RingDraw then
            for i = 1, AuraRingParts do RingDraw[i].Visible = false end
        end

        fpsFrames += 1
        if (now - fpsLast) >= 0.35 then
            local fps = math.floor(fpsFrames / (now - fpsLast))
            fpsFrames, fpsLast = 0, now
            if Config.HUD.Watermark then
                local ok, ping = pcall(function()
                    return math.floor(Stats.Network.ServerStatsItem["Data Ping"]:GetValue())
                end)
                local fpsHex = (fps >= 55 and "#4ADE80") or (fps >= 30 and "#FACC15") or "#F44856"
                wmTxt.Text = string.format(
                    "<b>ᴋᴇʏʀᴏx</b> <font color=\"#98A6C6\">hub</font>  <font color=\"#3A4052\">|</font>  <font color=\"#98A6C6\">%s</font>  <font color=\"#3A4052\">|</font>  <font color=\"%s\">%d FPS</font>  <font color=\"#3A4052\">|</font>  %d MS",
                    phoneMode and "@ROBLOXHVHRU" or Config.TgTag, fpsHex, fps, ok and ping or 0
                )
                local maxWmW = Camera and math.max(220, Camera.ViewportSize.X - 24) or 460
                wm.Size = UDim2.fromOffset(math.min(maxWmW, math.max(phoneMode and 248 or 336, wmTxt.TextBounds.X + 30)), phoneMode and 25 or 30)
            end
        end

        if Config.HUD.TargetHud and CurrentTargetInfo then
            local info = CurrentTargetInfo
            local pct = math.clamp(info.HP / math.max(info.MaxHP, 1), 0, 1)
            local tCol = getTierColor(info.Tier)
            if lastTargetKey ~= info.Name then
                lastTargetKey = info.Name
                hpDisplayPct = pct
                hpTrailPct = pct
            else
                hpDisplayPct = hpDisplayPct + (pct - hpDisplayPct) * math.clamp(dt * 15, 0, 1)
                if hpTrailPct < hpDisplayPct then
                    hpTrailPct = hpDisplayPct
                else
                    hpTrailPct = hpTrailPct + (hpDisplayPct - hpTrailPct) * math.clamp(dt * 3.8, 0, 1)
                end
            end

            tgtName.Text = info.DisplayName
            tgtTier.Text = string.upper(info.Tier)
            tgtTier.TextColor3 = tCol
            tgtTier.BackgroundColor3 = tCol
            tgtTierStroke.Color = tCol
            tgtAvatarStroke.Color = tCol
            tgtStroke.Color = Config.Colors.BorderBright
            tgtSub.Text = string.format("%d / %d HP  •  %dm", math.floor(info.HP + 0.5), math.floor(info.MaxHP + 0.5), math.floor(info.Dist + 0.5))
            tgtPct.Text = string.format("%d%%", math.floor(pct * 100 + 0.5))
            hpFill.Size = UDim2.fromScale(hpDisplayPct, 1)
            hpFill.BackgroundColor3 = tCol
            hpTrail.Size = UDim2.fromScale(hpTrailPct, 1)

            if info.UserId > 0 and lastAvatarId ~= info.UserId then
                lastAvatarId = info.UserId
                task.spawn(function()
                    local ok, img = pcall(function()
                        return Players:GetUserThumbnailAsync(info.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
                    end)
                    if ok and img then tgtAvatar.Image = img end
                end)
            elseif info.UserId == 0 and lastAvatarId ~= 0 then
                lastAvatarId = 0
                tgtAvatar.Image = ""
            end
            tgtHud.Visible = true
        elseif Config.HUD.TargetHud and Config.HUD.PreviewTargetHud then
            lastTargetKey = nil
            hpDisplayPct = 1
            hpTrailPct = 1
            tgtName.Text = "Target HUD Preview"
            tgtTier.Text = "NOOB"
            tgtTier.TextColor3 = Config.Colors.Noob
            tgtTier.BackgroundColor3 = Config.Colors.Noob
            tgtTierStroke.Color = Config.Colors.Noob
            tgtAvatarStroke.Color = Config.Colors.Noob
            tgtStroke.Color = Config.Colors.Border
            tgtSub.Text = "100 / 100 HP  •  12m"
            tgtPct.Text = "100%"
            hpFill.Size = UDim2.fromScale(1, 1)
            hpFill.BackgroundColor3 = Config.Colors.Noob
            hpTrail.Size = UDim2.fromScale(1, 1)
            tgtHud.Visible = true
        else
            lastTargetKey = nil
            tgtHud.Visible = false
        end
    end))

    track(RunService.Heartbeat:Connect(function(dt)
        if Unloaded then return end
        local char = LocalPlayer.Character
        CachedMyChar = char
        if char then
            if not CachedMyHRP or CachedMyHRP.Parent ~= char then CachedMyHRP = char:FindFirstChild("HumanoidRootPart") end
            if not CachedMyHum or CachedMyHum.Parent ~= char then CachedMyHum = char:FindFirstChildOfClass("Humanoid") end
        else
            CachedMyHRP, CachedMyHum = nil, nil
        end

        local now = os.clock()
        updateGodMode()
        local fkTarget = updateAutoFarmKill(dt, now)
        local afTarget, kaTarget = nil, nil
        if not Config.FarmKill.Enabled then
            afTarget = updateAutoFight(dt, now)
            kaTarget = updateKillaura(now)
        end
        CurrentTargetInfo = fkTarget or kaTarget or afTarget
    end))

    track(UserInputService.InputBegan:Connect(function(inp, gp)
        if IsBinding then return end
        if inp.UserInputType == Enum.UserInputType.Keyboard and (inp.KeyCode == Config.ToggleKey or inp.KeyCode == Enum.KeyCode.Insert) then
            toggleMenu()
            return
        end
        if gp or UserInputService:GetFocusedTextBox() then return end
        if inp.UserInputType == Enum.UserInputType.Keyboard then
            for _, entry in ipairs(BindRegistry) do
                if Config.Binds[entry.Id] == inp.KeyCode then
                    entry.Toggle()
                end
            end
        end
    end))

    if LocalPlayer then
        track(LocalPlayer.Idled:Connect(function()
            if Config.GodMode.AntiAFK and not Unloaded then
                pcall(function()
                    local vu = game:GetService("VirtualUser")
                    vu:CaptureController()
                    vu:ClickButton2(Vector2.new())
                end)
            end
        end))
    end

    local function unloadAll()
        Unloaded = true
        MainMenuRef = nil
        Config.AutoFight.Enabled = false
        Config.Killaura.Enabled = false
        Config.FarmKill.Enabled = false
        Config.ESP.Enabled = false
        Config.GodMode.Enabled = false
        restoreAutoFarmKill()
        restoreGodMode()
        for p in pairs(ESPObjects) do clearESP(p) end
        if RingDraw then pcall(function() for i = 1, AuraRingParts do RingDraw[i]:Remove() end end) end
        for _, c in ipairs(Connections) do pcall(function() c:Disconnect() end) end
        if gui and gui.Parent then gui:Destroy() end
    end
    EnvGlobal._KEYROX_UNLOAD = unloadAll
    unloadBtn.MouseButton1Click:Connect(unloadAll)
end

buildUI()
