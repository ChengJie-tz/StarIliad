local PlayerCommonExtensions = require("prefabs/player_common_extensions")

local brain = require("brains/stariliad_boss_ashley_brain")
local AshleyIceSkate = require("stariliad_ashley_iceskate")

local assets = {
    Asset("ANIM", "anim/stariliad_boss_ashley.zip"),

    Asset("ANIM", "anim/kunai_lumin.zip"),
    Asset("ANIM", "anim/swap_kunai_lumin.zip"),
    Asset("ANIM", "anim/player_skate_ice.zip"),
    Asset("ANIM", "anim/skate_ice.zip"),

    Asset("IMAGE", "images/map_icons/stariliad_boss_ashley.tex"),
    Asset("ATLAS", "images/map_icons/stariliad_boss_ashley.xml"),
}

SetSharedLootTable("stariliad_boss_ashley", {
    { "stariliad_boss_ashley_sword", 1.0 },
})

local function CreateDashShadowSword()
    local inst = CreateEntity()
    --[[Non-networked entity]]
    inst.entity:SetCanSleep(false)
    inst.persists = false

    inst:AddTag("FX")
    inst:AddTag("NOCLICK")

    inst.entity:AddTransform()
    inst.entity:AddAnimState()
    inst.entity:AddFollower()

    inst.AnimState:SetBank("stariliad_boss_ashley_sword")
    inst.AnimState:SetBuild("stariliad_boss_ashley_sword")
    inst.AnimState:PlayAnimation("hand_green")

    inst.AnimState:SetSymbolLightOverride("blade_green", 1)
    inst.AnimState:SetSymbolLightOverride("blade_blue", 1)
    inst.AnimState:SetSymbolMultColour("blade_green", 1, 1, 1, 0.8)

    inst.AnimState:SetAddColour(1, 1, 0, 1)
    inst.AnimState:SetLightOverride(1)

    inst:AddComponent("highlightchild")

    return inst
end

-- local function CreateDodgeShadow(inst)
--     local x, y, z = inst.Transform:GetWorldPosition()
--     local fx = SpawnPrefab("blythe_clone_client")
--     fx.Transform:SetPosition(x, y, z)

--     local sword = CreateDodgeShadowSword()
--     fx:AddChild(sword)
--     sword.Follower:FollowSymbol(fx.GUID, "swap_object", 0, 0, 0, true)
--     sword.components.highlightchild:SetOwner(fx)

--     return fx
-- end

local function CreateDashShadow(inst)
    local x, y, z = inst.Transform:GetWorldPosition()
    local rot = inst.Transform:GetRotation()

    local fx = SpawnPrefab("blythe_clone_client")
    fx.Transform:SetEightFaced()
    fx.Transform:SetPosition(x, y, z)
    fx.Transform:SetRotation(rot)

    fx.AnimState:SetBuild("stariliad_boss_ashley")

    local sword = CreateDashShadowSword()
    fx:AddChild(sword)
    sword.Follower:FollowSymbol(fx.GUID, "swap_object", 0, 0, 0, true)
    sword.components.highlightchild:SetOwner(fx)

    local percent = inst.AnimState:GetCurrentAnimationTime() / inst.AnimState:GetCurrentAnimationLength()
    -- print(percent)
    fx.AnimState:SetPercent("multithrust", percent)

    fx.AnimState:Show("ARM_carry")
    fx.AnimState:Hide("ARM_normal")
    fx.AnimState:SetAddColour(1, 1, 0, 1)
    fx.AnimState:SetLightOverride(1)

    fx:FadeOut(0.6)

    local r, g, b, a = sword.AnimState:GetMultColour()
    local a_speed = a / 0.6
    sword:DoPeriodicTask(0, function()
        a = math.max(0, a - a_speed * FRAMES)
        sword.AnimState:SetMultColour(r, g, b, a)
    end)

    return fx
end

local function OnDashShadowEnable(inst)
    local enable = inst._dash_shadow_enable:value()
    if enable and not inst._dash_shadow_task then
        -- if inst.AnimState:IsCurrentAnimation("multithrust") then
        --     CreateDashShadow(inst)
        --     inst._dash_shadow_last_pos = inst:GetPosition()
        -- end

        inst._dash_shadow_task = inst:DoPeriodicTask(0, function()
            -- CreateDashShadow(inst)
            if not inst.AnimState:IsCurrentAnimation("multithrust") then
                return
            end

            -- local percent = inst.AnimState:GetCurrentAnimationTime() / inst.AnimState:GetCurrentAnimationLength()
            -- if percent < 0.2 then
            --     return
            -- end

            local cur_pos = inst:GetPosition()
            if inst._dash_shadow_last_pos == nil then
                inst._dash_shadow_last_pos = cur_pos
            elseif (cur_pos - inst._dash_shadow_last_pos):Length() > 1 then
                CreateDashShadow(inst)
                inst._dash_shadow_last_pos = cur_pos
            end

            -- if inst._dash_shadow_last_pos == nil or (cur_pos - inst._dash_shadow_last_pos):Length() > 1 then
            --     CreateDashShadow(inst)
            --     inst._dash_shadow_last_pos = cur_pos
            -- end
        end)
    elseif not enable and inst._dash_shadow_task then
        inst._dash_shadow_task:Cancel()
        inst._dash_shadow_task = nil
        inst._dash_shadow_last_pos = nil
    end
end

local function ClearSwapSymbol(inst)
    inst.AnimState:ClearOverrideSymbol("swap_object")
    if inst.sword_anim and inst.sword_anim:IsValid() then
        inst.sword_anim:Remove()
    end
    inst.sword_anim = nil
end

local function ShowSwapSymbol_Kunai(inst)
    ClearSwapSymbol(inst)

    inst.AnimState:Show("ARM_carry")
    inst.AnimState:Hide("ARM_normal")

    inst.AnimState:OverrideSymbol("swap_object", "swap_kunai_lumin", "swap_kunai_lumin")
end

local function ShowSwapSymbol_SwordGreen(inst)
    ClearSwapSymbol(inst)

    inst.AnimState:Show("ARM_carry")
    inst.AnimState:Hide("ARM_normal")

    inst.sword_anim = inst:SpawnChild("stariliad_boss_ashley_sword_anim_green")
    inst.sword_anim.entity:AddFollower()
    inst.sword_anim.Follower:FollowSymbol(inst.GUID, "swap_object", 0, 0, 0, true)
    inst.sword_anim.components.highlightchild:SetOwner(inst)
end

local function ShowSwapSymbol_SwordBlue(inst)
    ClearSwapSymbol(inst)

    inst.AnimState:Show("ARM_carry")
    inst.AnimState:Hide("ARM_normal")

    inst.sword_anim = inst:SpawnChild("stariliad_boss_ashley_sword_anim_blue")
    inst.sword_anim.entity:AddFollower()
    inst.sword_anim.Follower:FollowSymbol(inst.GUID, "swap_object", 0, 0, 0, true)
    inst.sword_anim.components.highlightchild:SetOwner(inst)
end

local function GetNumDrones(inst)
    local num_drones = 0
    for k, v in pairs(inst.components.leader.followers) do
        if k.prefab == "stariliad_boss_ashley_drone" then
            num_drones = num_drones + 1
        end
    end
    return num_drones
end

local function GetNumHolograms(inst)
    local num_holograms = 0
    for k, v in pairs(inst.components.leader.followers) do
        if k.prefab == "stariliad_boss_ashley_hologram" then
            num_holograms = num_holograms + 1
        end
    end
    return num_holograms
end

local function RetargetFn(inst)
    if inst.components.health:IsDead()
        or (inst.sg and (inst.sg:HasStateTag("defeated") or inst.sg:HasStateTag("intro"))) then
        return
    end

    return FindEntity(inst, 10, function(guy)
            return inst.components.combat:CanTarget(guy)
        end,
        { "_combat", "_health" },
        { "INLIMBO", "stariliad_space_pirate", "smallcreature", "prey", "shadowcreature", "nightmarecreature",
            "shadow" },
        { "blythe" }
    )
end

local function KeepTargetFn(inst, target)
    return inst.components.combat:CanTarget(target) and inst:IsNear(target, 50)
end

local function OnAttacked(inst, data)
    if data.attacker
        and data.attacker:IsValid()
        and not inst.sg:HasStateTag("defeated")
        and not inst.sg:HasStateTag("intro") then
        inst.components.combat:SetTarget(data.attacker)
    end
end

local function OnEntitySleep(inst)
    if inst.components.health:IsDead()
        or (inst.sg ~= nil and inst.sg:HasStateTag("defeated"))
        or FindClosestPlayerToInst(inst, 40) ~= nil then
        return
    end

    print(inst, "remove because is entity sleep!")

    inst:Remove()
end

local function OnEnterCombat(inst, new_target)
    inst:SetMusicLevel(2)

    if inst.exit_combat_try_leave_task then
        inst.exit_combat_try_leave_task:Cancel()
        inst.exit_combat_try_leave_task = nil
    end
end

local function OnExitCombat(inst, last_target)
    inst:SetMusicLevel(1)

    if inst.exit_combat_try_leave_task then
        inst.exit_combat_try_leave_task:Cancel()
    end
    inst.exit_combat_try_leave_task = inst:DoPeriodicTask(5, function()
        if inst.components.health:IsDead()
            or (inst.sg ~= nil and inst.sg:HasStateTag("defeated"))
            or FindClosestPlayerToInst(inst, 40) ~= nil then
            return
        end

        print(inst, "remove because not in combat and no player nearby!")

        inst:Remove()
    end)
end

local function CalcSanityAura(inst, observer)
    if observer.prefab == "blythe" then
        return TUNING.SANITYAURA_MED
    end

    return 0
end

local function DodgeThreat(inst)
    if IsEntityDead(inst, true) or (inst.sg and inst.sg:HasStateTag("defeated")) then
        return
    end

    if GetTime() - inst.last_dodge_time < 2 then
        return
    end

    if inst.sg:HasStateTag("nododge") then
        return
    end

    local x, y, z = inst.Transform:GetWorldPosition()
    local my_pos = Vector3(x, y, z)
    local ents = TheSim:FindEntities(x, y, z, 3, nil, { "FX", "INLIMBO" }, { "_combat", "projectile" })

    local threaten
    local suggest_target
    for _, v in pairs(ents) do
        if v.components.combat and v.components.combat:TargetIs(inst) and v.sg:HasStateTag("attack") then
            threaten = v
            suggest_target = v
            break
        end

        if v.components.projectile and v.components.projectile.target == inst then
            threaten = v
            suggest_target = v.components.projectile.owner
            break
        end

        if v.components.complexprojectile
            and v.prefab ~= "stariliad_lumin_kunai_projectile"
            and v.prefab ~= "stariliad_hulk_bomb_projectile" then
            threaten = v
            suggest_target = v.components.complexprojectile.attacker
            break
        end
    end

    if not threaten then
        return
    end

    local threaten_pos = threaten:GetPosition()
    local dist = (my_pos - threaten_pos):Length()

    local offset = FindWalkableOffset(my_pos, math.random() * 360, 8, 10, nil, false,
        function(new_pos)
            return (new_pos - threaten_pos):Length() > dist
        end, true,
        false)

    if not offset then
        return
    end

    inst.sg:GoToState("dodge", { pos = my_pos + offset })

    if suggest_target
        and inst.components.combat:CanTarget(suggest_target)
        and not inst.components.combat:IsAlly(suggest_target) then
        inst.components.combat:SuggestTarget(suggest_target)
    end

    inst.last_dodge_time = GetTime()
end

local function CheckIceSkateSpeed(inst)
    local on_ocean_or_ice, on_ice = AshleyIceSkate.IsSkatingSurface(inst)
    if on_ocean_or_ice and not inst.last_on_ocean_or_ice then
        inst.last_on_ocean_or_ice = true
        inst.components.locomotor:SetExternalSpeedMultiplier(inst, "stariliad_boss_ashley_ice_skate", 1.5)
    elseif not on_ocean_or_ice and inst.last_on_ocean_or_ice then
        inst.last_on_ocean_or_ice = false
        inst.components.locomotor:RemoveExternalSpeedMultiplier(inst, "stariliad_boss_ashley_ice_skate")
    end
end

local function fn()
    local inst = CreateEntity()
    inst.entity:AddTransform()
    inst.entity:AddAnimState()
    inst.entity:AddSoundEmitter()
    inst.entity:AddDynamicShadow()
    inst.entity:AddMiniMapEntity()
    inst.entity:AddNetwork()

    inst.Transform:SetFourFaced()

    inst.DynamicShadow:SetSize(1.3, .6)

    inst.MiniMapEntity:SetIcon("stariliad_boss_ashley.tex")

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

    ShowSwapSymbol_Kunai(inst)

    inst:AddTag("character")
    inst:AddTag("hostile")
    inst:AddTag("epic")
    inst:AddTag("noepicmusic")
    inst:AddTag("stariliad_space_pirate")

    StarIliadBasic.AddTriggeredEventMusic(inst, "stariliad_boss_ashley")

    inst._dash_shadow_enable = net_bool(inst.GUID, "stariliad_boss_ashley._dash_shadow_enable",
        "stariliad_boss_ashley._dash_shadow_enable")
    inst._dash_shadow_enable:set(false)

    if not TheNet:IsDedicated() then
        inst:ListenForEvent("stariliad_boss_ashley._dash_shadow_enable", OnDashShadowEnable)
        AshleyIceSkate.StartClientIceTrail(inst)
    end

    inst.entity:SetPristine()

    if not TheWorld.ismastersim then
        return inst
    end

    inst:AddComponent("inspectable")

    inst:AddComponent("leader")

    inst:AddComponent("locomotor")
    inst.components.locomotor.walkspeed = 4
    inst.components.locomotor.runspeed = 6
    if TheWorld.has_ocean then
        inst.components.locomotor:AdjustPathCaps(true, "allowocean")
    end

    inst:AddComponent("health")
    inst.components.health:SetMaxHealth(TUNING.STARILIAD_BOSS_ASHLEY_HEALTH)
    inst.components.health:SetMinHealth(1)

    inst:AddComponent("combat")
    inst.components.combat:SetDefaultDamage(TUNING.UNARMED_DAMAGE)
    inst.components.combat:SetAttackPeriod(2)
    inst.components.combat.hiteffectsymbol = "torso"
    inst.components.combat:SetRange(12, TUNING.DEFAULT_ATTACK_RANGE)
    inst.components.combat:SetRetargetFunction(1, RetargetFn)
    inst.components.combat:SetKeepTargetFunction(KeepTargetFn)

    inst:AddComponent("lootdropper")
    inst.components.lootdropper:SetChanceLootTable("stariliad_boss_ashley")

    inst:AddComponent("stariliad_combat_state")
    inst.components.stariliad_combat_state:SetOnEnterCombat(OnEnterCombat)
    inst.components.stariliad_combat_state:SetOnExitCombat(OnExitCombat)

    inst:AddComponent("planardamage")
    inst.components.planardamage:SetBaseDamage(0)

    inst:AddComponent("sanityaura")
    inst.components.sanityaura.aurafn = CalcSanityAura

    inst:AddComponent("knownlocations")

    inst:SetStateGraph("SGstariliad_boss_ashley")
    inst:SetBrain(brain)


    inst.ShowSwapSymbol_Kunai = ShowSwapSymbol_Kunai
    inst.ShowSwapSymbol_SwordGreen = ShowSwapSymbol_SwordGreen
    inst.ShowSwapSymbol_SwordBlue = ShowSwapSymbol_SwordBlue
    inst.GetNumDrones = GetNumDrones
    inst.GetNumHolograms = GetNumHolograms

    inst.last_dodge_time = 0
    inst.last_deploy_drones_time = 0
    inst.last_sword_dash_time = 0
    inst.last_throw_ice_time = 0
    inst.last_spawn_hologram_time = 0

    inst:DoTaskInTime(1, function()
        inst.components.knownlocations:RememberLocation("home", inst:GetPosition(), true)
    end)

    inst:DoPeriodicTask(0.2, DodgeThreat)

    if TheWorld.has_ocean then
        inst:DoPeriodicTask(0, CheckIceSkateSpeed)
    end

    inst:ListenForEvent("attacked", OnAttacked)
    inst:ListenForEvent("entitysleep", OnEntitySleep)


    return inst
end

return Prefab("stariliad_boss_ashley", fn, assets)
