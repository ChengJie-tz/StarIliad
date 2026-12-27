local PlayerCommonExtensions = require("prefabs/player_common_extensions")

local brain = require("brains/stariliad_boss_ashley_hologram_brain")

local assets = {
    Asset("ANIM", "anim/stariliad_boss_ashley.zip"),
    Asset("ANIM", "anim/stariliad_boss_ashley_sword.zip"),
    Asset("ANIM", "anim/splash_weregoose_fx.zip"),
    Asset("ANIM", "anim/splash_water_drop.zip"),
}

local prefabs = {
    "stariliad_boss_ashley_sword_anim_green",
    "weregoose_splash_less1",
    "weregoose_splash_less2",
    "stariliad_laser_ring",
    "stariliad_laser_explosion",
    "stariliad_ball_explode_red_fx",
    "stariliad_ball_explode_red_fx2",
    "stariliad_ball_explode_red_fx3",
}

local OCEAN_SPLASH_DIST = 1.2
local DEATH_FADE_DURATION = 1


--------------------------------------------------------------------------
-- 受伤录像带故障（可人工调整）
-- 0 为无效果，1 为顶峰。实际表现会按当前严重程度在 MIN 与 MAX 之间映射。
local HOLOGRAM_GLITCH_MIN = 0
local HOLOGRAM_GLITCH_MAX = 1

-- 受伤顶峰时的瓦格斯塔夫投影风格参数
local HOLOGRAM_GLITCH_CUTOFF = -0.125
local HOLOGRAM_GLITCH_FADE = -1.0
local HOLOGRAM_GLITCH_EROSION_JITTER = 0.35
local HOLOGRAM_GLITCH_ALPHA_FLICKER = 0.4
local HOLOGRAM_GLITCH_TEAR_CHANCE = 0.18
local HOLOGRAM_GLITCH_TEAR_EROSION = 0.35
local HOLOGRAM_GLITCH_TEAR_CUTOFF = 0.25

-- 死亡录像带故障（可人工调整，与受伤分开）
local HOLOGRAM_DEATH_GLITCH_MIN = 0
local HOLOGRAM_DEATH_GLITCH_MAX = 1
local HOLOGRAM_DEATH_GLITCH_CUTOFF = -0.125
local HOLOGRAM_DEATH_GLITCH_FADE = -0.2
local HOLOGRAM_DEATH_GLITCH_EROSION_JITTER = 0.35
local HOLOGRAM_DEATH_GLITCH_ALPHA_FLICKER = 0.4
local HOLOGRAM_DEATH_GLITCH_TEAR_CHANCE = 0.18
local HOLOGRAM_DEATH_GLITCH_TEAR_EROSION = 0.35
local HOLOGRAM_DEATH_GLITCH_TEAR_CUTOFF = 0.25

local HOLOGRAM_GLITCH_HURT_PARAMS = {
    min = HOLOGRAM_GLITCH_MIN,
    max = HOLOGRAM_GLITCH_MAX,
    cutoff = HOLOGRAM_GLITCH_CUTOFF,
    fade = HOLOGRAM_GLITCH_FADE,
    erosion_jitter = HOLOGRAM_GLITCH_EROSION_JITTER,
    alpha_flicker = HOLOGRAM_GLITCH_ALPHA_FLICKER,
    tear_chance = HOLOGRAM_GLITCH_TEAR_CHANCE,
    tear_erosion = HOLOGRAM_GLITCH_TEAR_EROSION,
    tear_cutoff = HOLOGRAM_GLITCH_TEAR_CUTOFF,
}

local HOLOGRAM_GLITCH_DEATH_PARAMS = {
    min = HOLOGRAM_DEATH_GLITCH_MIN,
    max = HOLOGRAM_DEATH_GLITCH_MAX,
    cutoff = HOLOGRAM_DEATH_GLITCH_CUTOFF,
    fade = HOLOGRAM_DEATH_GLITCH_FADE,
    erosion_jitter = HOLOGRAM_DEATH_GLITCH_EROSION_JITTER,
    alpha_flicker = HOLOGRAM_DEATH_GLITCH_ALPHA_FLICKER,
    tear_chance = HOLOGRAM_DEATH_GLITCH_TEAR_CHANCE,
    tear_erosion = HOLOGRAM_DEATH_GLITCH_TEAR_EROSION,
    tear_cutoff = HOLOGRAM_DEATH_GLITCH_TEAR_CUTOFF,
}

local RETARGET_DIST = 20
local KEEP_TARGET_DIST = 30

local CANT_TAGS = {
    "INLIMBO",
    "stariliad_space_pirate",
    "smallcreature",
    "prey",
    "shadowcreature",
    "nightmarecreature",
    "shadow",
}

local function Lerp(a, b, t)
    return a + (b - a) * t
end

local function Clamp01(t)
    if t < 0 then
        return 0
    elseif t > 1 then
        return 1
    end
    return t
end

-- local function GetAddColourSafe(animstate)
--     local r, g, b, a = animstate:GetAddColour()
--     return r or 0, g or 0, b or 0, a or 0
-- end

local function GetSwordAnim(inst)
    if inst.sword_anim ~= nil and inst.sword_anim:IsValid() then
        return inst.sword_anim
    end

    local sword = inst._sword_anim:value()
    if sword ~= nil and sword:IsValid() then
        return sword
    end
end

local function ApplyAnimGlitch(animstate, amount, params)
    if animstate == nil then
        return
    end

    params = params or HOLOGRAM_GLITCH_HURT_PARAMS

    if amount <= 0 then
        animstate:SetErosionParams(0, 0, 0)
        animstate:SetMultColour(1, 1, 1, 1)
        return
    end

    local erosion = math.random() * params.erosion_jitter * amount
    local cutoff = Lerp(0, params.cutoff, amount)
    local fade = Lerp(0, params.fade, amount)

    if math.random() < params.tear_chance * amount then
        erosion = math.min(1, erosion + math.random() * params.tear_erosion * amount)
        cutoff = cutoff + (math.random() - 0.5) * params.tear_cutoff * amount
    end

    animstate:SetErosionParams(erosion, cutoff, fade)

    local flicker = 1 - math.random() * params.alpha_flicker * amount
    animstate:SetMultColour(1, 1, 1, flicker)
end

local function ApplyHologramAddColour(inst, r, g, b, a)
    inst.AnimState:SetAddColour(r, g, b, a)

    local sword = GetSwordAnim(inst)
    if sword ~= nil then
        sword.AnimState:SetAddColour(r, g, b, a)
    end
end

local function ApplyHologramGlitchAmount(inst, severity, params)
    params = params or HOLOGRAM_GLITCH_HURT_PARAMS
    local amount = params.min + (params.max - params.min) * Clamp01(severity)
    inst._hologram_glitch_severity = severity

    ApplyAnimGlitch(inst.AnimState, amount, params)

    local sword = GetSwordAnim(inst)
    if sword ~= nil then
        ApplyAnimGlitch(sword.AnimState, amount, params)
    end
end

local function ClearHologramGlitchVisual(inst)
    inst._hologram_glitch_severity = 0

    inst.AnimState:SetAddColour(0, 0, 0, 0)
    inst.AnimState:SetMultColour(1, 1, 1, 1)
    inst.AnimState:SetErosionParams(0, 0, 0)

    local sword = GetSwordAnim(inst)
    if sword ~= nil then
        sword.AnimState:SetAddColour(0, 0, 0, 0)
        sword.AnimState:SetMultColour(1, 1, 1, 1)
        sword.AnimState:SetErosionParams(0, 0, 0)
    end
end

local function CancelHologramGlitchTask(inst)
    if inst._hologram_glitch_task ~= nil then
        inst._hologram_glitch_task:Cancel()
        inst._hologram_glitch_task = nil
    end
end

local function CancelHologramGlitchServerTask(inst)
    if inst._hologram_glitch_server_task ~= nil then
        inst._hologram_glitch_server_task:Cancel()
        inst._hologram_glitch_server_task = nil
    end
end

local function CancelHologramDeathFadeTask(inst)
    if inst._hologram_death_fade_task ~= nil then
        inst._hologram_death_fade_task:Cancel()
        inst._hologram_death_fade_task = nil
    end
end

local function StartHologramGlitchVisual(inst, init_duration, main_duration)
    init_duration = init_duration or 0
    main_duration = main_duration or 0

    CancelHologramGlitchTask(inst)

    -- local start_r, start_g, start_b, start_a = GetAddColourSafe(inst.AnimState)
    local start_r, start_g, start_b, start_a = inst.AnimState:GetAddColour()

    local start_severity = inst._hologram_glitch_severity or 0
    local start_time = GetTime()

    local function UpdateHologramGlitch()
        local elapsed = GetTime() - start_time
        local r, g, b, a, severity

        if elapsed < init_duration then
            local t = init_duration > 0 and (elapsed / init_duration) or 1
            r = Lerp(start_r, 1, t)
            g = Lerp(start_g, 1, t)
            b = Lerp(start_b, 0, t)
            a = Lerp(start_a, 1, t)
            severity = Lerp(start_severity, 1, t)
        elseif elapsed < init_duration + main_duration then
            local t = main_duration > 0 and ((elapsed - init_duration) / main_duration) or 1
            r = Lerp(1, 0, t)
            g = Lerp(1, 0, t)
            b = 0
            a = Lerp(1, 0, t)
            severity = Lerp(1, 0, t)
        else
            CancelHologramGlitchTask(inst)
            ClearHologramGlitchVisual(inst)
            return
        end

        ApplyHologramAddColour(inst, r, g, b, a)
        ApplyHologramGlitchAmount(inst, severity, HOLOGRAM_GLITCH_HURT_PARAMS)
    end

    inst._hologram_glitch_task = inst:DoPeriodicTask(0, UpdateHologramGlitch)
    UpdateHologramGlitch()
end

local function StopHologramGlitchVisual(inst)
    CancelHologramGlitchTask(inst)
    ClearHologramGlitchVisual(inst)
end

local function OnGlitchSeqDirty(inst)
    if inst._hologram_glitch_active:value() then
        StartHologramGlitchVisual(
            inst,
            inst._hologram_glitch_init_duration:value(),
            inst._hologram_glitch_main_duration:value()
        )
    end
end

local function OnGlitchActiveDirty(inst)
    if not inst._hologram_glitch_active:value() then
        StopHologramGlitchVisual(inst)
    end
end

local StopHologramGlitch

local function StartHologramGlitch(inst, init_duration, main_duration)
    init_duration = init_duration or 0
    main_duration = main_duration or 0

    CancelHologramGlitchServerTask(inst)

    inst._hologram_glitch_init_duration:set(init_duration)
    inst._hologram_glitch_main_duration:set(main_duration)
    inst._hologram_glitch_active:set(true)
    inst._hologram_glitch_seq:set((inst._hologram_glitch_seq:value() + 1) % 64)

    if not TheNet:IsDedicated() then
        StartHologramGlitchVisual(inst, init_duration, main_duration)
    end

    inst._hologram_glitch_server_task = inst:DoTaskInTime(init_duration + main_duration, function()
        inst._hologram_glitch_server_task = nil
        StopHologramGlitch(inst)
    end)
end

StopHologramGlitch = function(inst)
    CancelHologramGlitchServerTask(inst)
    inst._hologram_glitch_active:set(false)

    if not TheNet:IsDedicated() then
        StopHologramGlitchVisual(inst)
    else
        CancelHologramGlitchTask(inst)
        inst._hologram_glitch_severity = 0
    end
end

local function StartHologramDeathFadeVisual(inst)
    CancelHologramDeathFadeTask(inst)
    CancelHologramGlitchTask(inst)

    local start_r, start_g, start_b, start_a = inst.AnimState:GetAddColour()
    local start_severity = inst._hologram_glitch_severity or 0
    local start_time = GetTime()

    local function UpdateDeathFade()
        local elapsed = GetTime() - start_time
        local t = Clamp01(elapsed / DEATH_FADE_DURATION)
        local r = Lerp(start_r, 1, t)
        local g = Lerp(start_g, 0, t)
        local b = Lerp(start_b, 0, t)
        local a = Lerp(start_a, 1, t)
        local severity = Lerp(start_severity, 1, t)

        ApplyHologramAddColour(inst, r, g, b, a)
        ApplyHologramGlitchAmount(inst, severity, HOLOGRAM_GLITCH_DEATH_PARAMS)
    end

    inst._hologram_death_fade_task = inst:DoPeriodicTask(0, UpdateDeathFade)
    UpdateDeathFade()
end

local function OnDeathFadeDirty(inst)
    if inst._hologram_death_fade:value() then
        StartHologramDeathFadeVisual(inst)
    end
end

local function StartHologramDeathFade(inst)
    inst._hologram_death_fade:set(true)

    if not TheNet:IsDedicated() then
        StartHologramDeathFadeVisual(inst)
    end
end

local function IsOnOceanSurface(inst)
    if inst:GetCurrentPlatform() ~= nil then
        return false
    end

    local x, y, z = inst.Transform:GetWorldPosition()
    return TheWorld.Map:IsOceanAtPoint(x, 0, z)
end

local function UpdateOceanSplash(inst)
    if inst.Physics ~= nil and not inst.Physics:IsActive() then
        return
    end

    local pos = inst:GetPosition()
    if inst._ocean_splash_last_pos == nil then
        inst._ocean_splash_last_pos = pos
        return
    end

    local dist = (pos - inst._ocean_splash_last_pos):Length()
    inst._ocean_splash_last_pos = pos

    if dist <= 0.01 then
        return
    end

    inst._ocean_splash_dist = (inst._ocean_splash_dist or 0) + dist
    if inst._ocean_splash_dist < OCEAN_SPLASH_DIST then
        return
    end

    inst._ocean_splash_dist = 0
    if IsOnOceanSurface(inst) then
        local fx = SpawnPrefab("weregoose_splash_less" .. tostring(math.random(2)))
        fx.entity:SetParent(inst.entity)
    end
end

local function ShowSwapSymbol_SwordGreen(inst)
    inst.AnimState:Show("ARM_carry")
    inst.AnimState:Hide("ARM_normal")
    inst.AnimState:ClearOverrideSymbol("swap_object")

    if inst.sword_anim ~= nil and inst.sword_anim:IsValid() then
        inst.sword_anim:Remove()
    end

    inst.sword_anim = inst:SpawnChild("stariliad_boss_ashley_sword_anim_green")
    inst.sword_anim.entity:AddFollower()
    inst.sword_anim.Follower:FollowSymbol(inst.GUID, "swap_object", 0, 0, 0, true)
    inst.sword_anim.components.highlightchild:SetOwner(inst)

    inst._sword_anim:set(inst.sword_anim)
end

local function RetargetFn(inst)
    if inst.components.health:IsDead() then
        return
    end

    local leader = inst.components.follower ~= nil and inst.components.follower:GetLeader() or nil

    if leader ~= nil and leader.components.combat ~= nil then
        local leader_target = leader.components.combat.target
        if leader_target ~= nil
            and leader_target:IsValid()
            and inst.components.combat:CanTarget(leader_target)
            and inst:IsNear(leader_target, KEEP_TARGET_DIST) then
            return leader_target
        end
    end

    return FindEntity(inst, RETARGET_DIST, function(guy)
            if not inst.components.combat:CanTarget(guy) or guy.components.combat == nil then
                return false
            end

            if guy.components.combat:TargetIs(inst) then
                return true
            end

            return leader ~= nil and guy.components.combat:TargetIs(leader)
        end,
        { "_combat", "_health" },
        CANT_TAGS
    )
end

local function KeepTargetFn(inst, target)
    return inst.components.combat:CanTarget(target)
        and target ~= nil
        and target:IsValid()
        and inst:IsNear(target, KEEP_TARGET_DIST)
end

local function OnAttacked(inst, data)
    if data ~= nil
        and data.attacker ~= nil
        and data.attacker:IsValid()
        and not inst.components.health:IsDead()
        and inst.components.combat:CanTarget(data.attacker) then
        inst.components.combat:SetTarget(data.attacker)
    end
end

local function OnRemoveEntity(inst)
    CancelHologramGlitchTask(inst)
    CancelHologramGlitchServerTask(inst)
    CancelHologramDeathFadeTask(inst)
end

local function IsOwnerGoneOrDefeated(leader)
    if leader == nil or not leader:IsValid() then
        return true
    end

    local health = leader.components.health
    if health ~= nil then
        if health:IsDead() then
            return true
        end

        local minhealth = health.minhealth or 0
        if health.currenthealth <= minhealth then
            return true
        end
    end

    return leader.sg ~= nil and leader.sg:HasStateTag("defeated")
end

local function CheckOwnerState(inst)
    if inst.components.health:IsDead() then
        return
    end

    local should_suicide = false

    local leader = inst.components.follower ~= nil and inst.components.follower:GetLeader() or nil
    if leader ~= nil and leader:IsValid() then
        inst._had_owner = true
        if IsOwnerGoneOrDefeated(leader) then
            should_suicide = true
        end
    elseif inst._had_owner then
        should_suicide = true
    end

    if should_suicide then
        inst.check_owner_state_task:Cancel()
        inst:DoTaskInTime(GetRandomMinMax(0, 1), function()
            inst.components.health:Kill()
        end)
    end
end

local function fn()
    local inst = CreateEntity()
    inst.entity:AddTransform()
    inst.entity:AddAnimState()
    inst.entity:AddSoundEmitter()
    inst.entity:AddDynamicShadow()
    inst.entity:AddNetwork()

    inst.Transform:SetFourFaced()

    inst.DynamicShadow:SetSize(1.3, .6)

    MakeCharacterPhysics(inst, 75, .5)
    if TheWorld.has_ocean then
        inst.Physics:ClearCollidesWith(COLLISION.LIMITS)
    end

    inst.AnimState:SetBank("wilson")
    inst.AnimState:SetBuild("stariliad_boss_ashley")
    inst.AnimState:PlayAnimation("idle_loop", true)

    PlayerCommonExtensions.SetupBaseSymbolVisibility(inst)
    PlayerCommonExtensions.SetupOverrideBuilds(inst)
    PlayerCommonExtensions.SetupOverrideSymbols(inst)

    inst.AnimState:Show("ARM_carry")
    inst.AnimState:Hide("ARM_normal")

    inst:AddTag("character")
    inst:AddTag("hostile")
    inst:AddTag("stariliad_space_pirate")

    inst._sword_anim = net_entity(inst.GUID, "stariliad_boss_ashley_hologram._sword_anim")
    inst._hologram_glitch_seq = net_smallbyte(inst.GUID, "stariliad_boss_ashley_hologram._hologram_glitch_seq",
        "stariliad_boss_ashley_hologram._hologram_glitch_seq")
    inst._hologram_glitch_init_duration = net_float(inst.GUID,
        "stariliad_boss_ashley_hologram._hologram_glitch_init_duration")
    inst._hologram_glitch_main_duration = net_float(inst.GUID,
        "stariliad_boss_ashley_hologram._hologram_glitch_main_duration")
    inst._hologram_glitch_active = net_bool(inst.GUID, "stariliad_boss_ashley_hologram._hologram_glitch_active",
        "stariliad_boss_ashley_hologram._hologram_glitch_active")
    inst._hologram_death_fade = net_bool(inst.GUID, "stariliad_boss_ashley_hologram._hologram_death_fade",
        "stariliad_boss_ashley_hologram._hologram_death_fade")

    inst._hologram_glitch_seq:set(0)
    inst._hologram_glitch_init_duration:set(0)
    inst._hologram_glitch_main_duration:set(0)
    inst._hologram_glitch_active:set(false)
    inst._hologram_death_fade:set(false)

    inst._hologram_glitch_severity = 0

    if not TheNet:IsDedicated() then
        inst:ListenForEvent("stariliad_boss_ashley_hologram._hologram_glitch_seq", OnGlitchSeqDirty)
        inst:ListenForEvent("stariliad_boss_ashley_hologram._hologram_glitch_active", OnGlitchActiveDirty)
    end

    if not TheWorld.ismastersim then
        inst:ListenForEvent("stariliad_boss_ashley_hologram._hologram_death_fade", OnDeathFadeDirty)
    end

    inst.entity:SetPristine()

    if not TheWorld.ismastersim then
        return inst
    end

    inst.persists = false

    inst:AddComponent("inspectable")

    inst:AddComponent("follower")

    inst:AddComponent("locomotor")
    inst.components.locomotor.walkspeed = 4
    inst.components.locomotor.runspeed = 6
    if TheWorld.has_ocean then
        inst.components.locomotor:AdjustPathCaps(true, "allowocean")
    end

    inst:AddComponent("health")
    inst.components.health:SetMaxHealth(TUNING.STARILIAD_BOSS_ASHLEY_HOLOGRAM_HEALTH)
    inst.components.health.destroytime = 7

    inst:AddComponent("combat")
    inst.components.combat:SetDefaultDamage(TUNING.STARILIAD_BOSS_ASHLEY_HOLOGRAM_DAMAGE)
    inst.components.combat:SetAttackPeriod(GetRandomMinMax(TUNING.STARILIAD_BOSS_ASHLEY_HOLOGRAM_MIN_ATTACK_PERIOD,
        TUNING.STARILIAD_BOSS_ASHLEY_HOLOGRAM_MAX_ATTACK_PERIOD))
    inst.components.combat.hiteffectsymbol = "torso"
    inst.components.combat:SetRange(2.5, 3)
    inst.components.combat:SetRetargetFunction(1, RetargetFn)
    inst.components.combat:SetKeepTargetFunction(KeepTargetFn)

    inst.StartHologramGlitch = StartHologramGlitch
    inst.StopHologramGlitch = StopHologramGlitch
    inst.StartHologramDeathFade = StartHologramDeathFade

    inst:SetStateGraph("SGstariliad_boss_ashley_hologram")
    inst:SetBrain(brain)

    ShowSwapSymbol_SwordGreen(inst)

    inst:ListenForEvent("attacked", OnAttacked)
    inst.OnRemoveEntity = OnRemoveEntity

    inst.check_owner_state_task = inst:DoPeriodicTask(0.5, CheckOwnerState)

    if TheWorld.has_ocean then
        inst:DoPeriodicTask(0, UpdateOceanSplash)
    end

    return inst
end

return Prefab("stariliad_boss_ashley_hologram", fn, assets, prefabs)
