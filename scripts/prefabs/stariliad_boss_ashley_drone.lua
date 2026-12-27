local assets = {
    Asset("ANIM", "anim/wx78_shadowdrone_debuffer.zip"),
}

local function RetargetFn(inst)
    if inst.components.health:IsDead() then
        return
    end

    return FindEntity(inst, 10, function(guy)
            if not inst.components.combat:CanTarget(guy) then
                return false
            end

            if guy.prefab == "blythe" then
                return true
            end

            if not guy.components.combat then
                return false
            end

            if guy.components.combat:TargetIs(inst) then
                return true
            end

            local leader = inst.components.follower:GetLeader()
            return leader and guy.components.combat:TargetIs(leader)
        end,
        { "_combat", "_health" },
        { "INLIMBO", "stariliad_space_pirate", "smallcreature", "prey", "shadowcreature", "nightmarecreature",
            "shadow" }
    )
end

local function KeepTargetFn(inst, target)
    return inst.components.combat:CanTarget(target)
        and (target and target:IsValid() and inst:IsNear(target, 30))
end

local function OnEnterCombat(inst, new_target)
    if inst.components.health:IsDead() then
        return
    end

    if new_target and new_target:IsValid() then
        inst:ForceFacePoint(new_target:GetPosition())
    end

    if not inst.sg:HasStateTag("attack") then
        inst.sg:GoToState("attacking_pre")
    end
end

local function TryEnterAttacking(inst)
    if inst.components.health:IsDead() then
        return
    end

    local target = inst.components.combat.target
    if not target or not target:IsValid() then
        return
    end

    if not inst.sg:HasStateTag("attack") and not inst.sg:HasStateTag("busy") then
        inst:ForceFacePoint(target:GetPosition())
        inst.sg:GoToState("attacking_pre")
    end
end

local function OnExitCombat(inst, last_target)
    if inst.components.health:IsDead() then
        return
    end

    if inst.sg:HasStateTag("attack") then
        inst.sg:GoToState("attacking_pst")
    end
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

    local leader = inst.components.follower ~= nil and inst.components.follower:GetLeader() or nil
    if leader ~= nil and leader:IsValid() then
        inst._had_owner = true
        if IsOwnerGoneOrDefeated(leader) then
            inst.components.health:Kill()
        end
    elseif inst._had_owner then
        inst.components.health:Kill()
    end
end


local function fn()
    local inst = CreateEntity()
    inst.entity:AddTransform()
    inst.entity:AddAnimState()
    inst.entity:AddDynamicShadow()
    inst.entity:AddLight()
    inst.entity:AddSoundEmitter()
    inst.entity:AddNetwork()

    MakeTinyFlyingCharacterPhysics(inst, 50, 0.1)

    inst.Transform:SetEightFaced()

    inst.DynamicShadow:SetSize(1.2, 0.75)

    inst.AnimState:SetBank("wx78_shadowdrone_debuffer")
    inst.AnimState:SetBuild("wx78_shadowdrone_debuffer")
    inst.AnimState:PlayAnimation("idle_loop", true)

    -- inst.AnimState:SetSymbolLightOverride("fx_scan_parts", 0.15)
    inst.AnimState:SetSymbolMultColour("fx_scan_parts", 0, 0, 0, 0)

    inst.Light:SetIntensity(.75)
    inst.Light:SetColour(10 / 255, 251 / 255, 10 / 255)
    inst.Light:SetFalloff(.6)
    inst.Light:SetRadius(2)
    inst.Light:Enable(true)

    inst:AddTag("stariliad_space_pirate")
    inst:AddTag("mech")

    inst.entity:SetPristine()

    if not TheWorld.ismastersim then
        return inst
    end

    inst.persists = false

    inst:AddComponent("inspectable")

    inst:AddComponent("follower")

    inst:AddComponent("health")
    inst.components.health:SetMaxHealth(1)

    inst:AddComponent("combat")
    inst.components.combat:SetDefaultDamage(1)
    inst.components.combat:SetAttackPeriod(2)
    inst.components.combat:SetRange(12)
    inst.components.combat:SetRetargetFunction(1, RetargetFn)
    inst.components.combat:SetKeepTargetFunction(KeepTargetFn)
    inst.components.combat:SetHurtSound("dontstarve/impacts/impact_mech_med_sharp")

    inst:AddComponent("stariliad_combat_state")
    inst.components.stariliad_combat_state:SetExitDelay(3)
    -- inst.components.stariliad_combat_state:SetOnEnterCombat(OnEnterCombat)
    inst.components.stariliad_combat_state:SetOnExitCombat(OnExitCombat)

    inst:SetStateGraph("SGstariliad_boss_ashley_drone")

    inst:DoPeriodicTask(0.5, function(inst)
        TryEnterAttacking(inst)
    end)

    inst:DoPeriodicTask(0.5, CheckOwnerState)

    inst.check_task = inst:DoPeriodicTask(1, function(inst)
        if not inst.components.combat.target and not inst.components.health:IsDead() then
            local leader = inst.components.follower:GetLeader()
            if not leader or not inst:IsNear(leader, 30) then
                inst.check_task:Cancel()

                inst.components.health:Kill()
            end
        end
    end)

    return inst
end

return Prefab("stariliad_boss_ashley_drone", fn, assets)
