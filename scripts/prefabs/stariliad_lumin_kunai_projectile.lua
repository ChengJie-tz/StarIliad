local assets = {
    Asset("ANIM", "anim/kunai_lumin.zip"),
    Asset("ANIM", "anim/swap_kunai_lumin.zip"),
}

local OFFSET_Y = -188

local function arrow_fn()
    local inst = CreateEntity()

    inst.entity:AddTransform()
    inst.entity:AddAnimState()
    inst.entity:AddNetwork()

    inst.AnimState:SetBank("kunai_lumin")
    inst.AnimState:SetBuild("kunai_lumin")
    inst.AnimState:PlayAnimation("flying")
    inst.AnimState:SetAddColour(0, 1, 1, 1)
    inst.AnimState:SetLightOverride(1)
    inst.AnimState:SetOrientation(ANIM_ORIENTATION.OnGround)

    inst.entity:SetPristine()

    if not TheWorld.ismastersim then
        return inst
    end

    inst.persists = false

    return inst
end

-- local function tail_fn()
--     local inst = CreateEntity()

--     inst.entity:AddTransform()
--     inst.entity:AddAnimState()
--     inst.entity:AddNetwork()

--     inst.AnimState:SetBank("lavaarena_blowdart_attacks")
--     inst.AnimState:SetBuild("lavaarena_blowdart_attacks")
--     inst.AnimState:PlayAnimation("tail_1")
--     inst.AnimState:SetAddColour(0, 1, 1, 1)
--     inst.AnimState:SetLightOverride(1)
--     inst.AnimState:SetOrientation(ANIM_ORIENTATION.OnGround)

--     inst.entity:SetPristine()

--     if not TheWorld.ismastersim then
--         return inst
--     end

--     inst:ListenForEvent("animover", inst.Remove)

--     return inst
-- end

local function hit_fx_fn()
    local inst = CreateEntity()

    inst.entity:AddTransform()
    inst.entity:AddAnimState()
    inst.entity:AddNetwork()

    inst.AnimState:SetBank("stariliad_height_controller")
    inst.AnimState:SetBuild("stariliad_height_controller")
    inst.AnimState:PlayAnimation("no_face")

    inst.AnimState:SetMultColour(0, 0, 0, 0)

    inst:AddTag("FX")
    inst:AddTag("NOCLICK")

    inst.entity:SetPristine()

    if not TheWorld.ismastersim then
        return inst
    end

    inst.persists = false

    inst.fx = inst:SpawnChild("electrichitsparks")
    inst.fx.entity:AddFollower()
    inst.fx.Follower:FollowSymbol(inst.GUID, "swap_object", 0, OFFSET_Y, 0)

    inst:DoTaskInTime(1, inst.Remove)

    return inst
end

-- local function SpawnKunaiTail(inst)
--     if not inst._usetail:value() then
--         return
--     end

--     local tail = CreateKunaiTail()
--     tail.Transform:SetPosition(inst.Transform:GetWorldPosition())
--     tail.Transform:SetRotation(inst.Transform:GetRotation())

--     local FADE_FRAMES = 5 * FRAMES
--     local c = (not inst.entity:IsVisible() and 0) or
--         (inst._fade ~= nil and (FADE_FRAMES - inst._fade:value() + 1) / FADE_FRAMES) or 1
--     if c > 0 then
--         local tail = CreateKunaiTail()
--         tail.Transform:SetPosition(inst.Transform:GetWorldPosition())
--         tail.Transform:SetRotation(inst.Transform:GetRotation())
--         if c < 1 then
--             tail.AnimState:SetTime(c * tail.AnimState:GetCurrentAnimationLength())
--         end
--     end
-- end

local function OnKunaiHit(inst, attacker, target)
    local fx = SpawnAt("stariliad_lumin_kunai_projectile_hit_fx", inst)

    -- if target then
    --     fx:AlignToTarget(target, inst, false)
    --     if attacker and attacker:IsValid() and attacker.components.combat then
    --         attacker.components.combat:DoAttack(target, inst, inst, nil, nil, math.huge)
    --     end
    -- end

    if target then
        if attacker and attacker:IsValid() and attacker.components.combat then
            -- print(attacker, "attack", target, "using", inst)
            attacker.components.combat:DoAttack(target, inst, inst, nil, nil, math.huge)
        end
    end

    inst:Remove()
end

local function OnKunaiUpdate(inst)
    inst.max_range = inst.max_range or GetRandomMinMax(20, 25)
    inst.start_pos = inst.start_pos or inst:GetPosition()

    local dist_moved = (inst:GetPosition() - inst.start_pos):Length()
    if dist_moved >= inst.max_range then
        inst.components.complexprojectile:Hit()
        return true
    else
        if dist_moved >= 0.66 then
            inst:Show()
        else
            inst:Hide()
        end
    end

    if inst.entity:IsVisible() then
        if not inst.tail then
            inst.tail = inst:SpawnChild("blythe_beam_tail_blue")
            inst.tail.entity:AddFollower()
            inst.tail.Follower:FollowSymbol(inst.GUID, "swap_object", 0, OFFSET_Y, 0)
        end

        if not inst.arrow then
            inst.arrow = inst:SpawnChild("stariliad_lumin_kunai_projectile_arrow")
            inst.arrow.entity:AddFollower()
            inst.arrow.Follower:FollowSymbol(inst.GUID, "swap_object", 0, OFFSET_Y, 0)
        end
    end

    local attacker = inst.components.complexprojectile.attacker
    inst.Physics:SetMotorVel(inst.components.complexprojectile.horizontalSpeed, 0, 0)

    local x, y, z = inst.Transform:GetWorldPosition()

    local ents = TheSim:FindEntities(x, y, z, 3, { "_combat", "_health" }, { "INLIMBO" })
    for k, v in pairs(ents) do
        if attacker
            and attacker:IsValid()
            and attacker.components.combat
            and attacker.components.combat:CanTarget(v)
            and not attacker.components.combat:IsAlly(v)
            and inst.victims[v] == nil then
            local dist = math.sqrt(inst:GetDistanceSqToInst(v))
            if dist < 0.5 + v:GetPhysicsRadius(0) then
                inst.components.complexprojectile:Hit(v)
                break
            end
        end
    end

    return true
end

local function kunai_projectile_fn()
    local inst = CreateEntity()

    inst.entity:AddTransform()
    inst.entity:AddAnimState()
    inst.entity:AddSoundEmitter()
    inst.entity:AddNetwork()

    -- MakeInventoryPhysics(inst)
    -- RemovePhysicsColliders(inst)
    MakeProjectilePhysics(inst)

    inst.AnimState:SetBank("stariliad_height_controller")
    inst.AnimState:SetBuild("stariliad_height_controller")
    inst.AnimState:PlayAnimation("no_face")

    inst.AnimState:SetMultColour(0, 0, 0, 0)


    -- inst._fade = net_tinybyte(inst.GUID, "inst._fade")
    -- inst._usetail = net_bool(inst.GUID, "inst._usetail")
    -- inst._usetail:set(true)

    -- if not TheNet:IsDedicated() then
    --     inst:DoPeriodicTask(0, SpawnKunaiTail)
    -- end

    inst.entity:SetPristine()

    if not TheWorld.ismastersim then
        return inst
    end

    inst:AddComponent("weapon")
    inst.components.weapon:SetDamage(14)

    inst:AddComponent("complexprojectile")
    inst.components.complexprojectile:SetHorizontalSpeed(34)
    inst.components.complexprojectile:SetOnHit(OnKunaiHit)
    inst.components.complexprojectile.onupdatefn = OnKunaiUpdate

    inst.victims = {}

    return inst
end

return Prefab("stariliad_lumin_kunai_projectile", kunai_projectile_fn, assets),
    Prefab("stariliad_lumin_kunai_projectile_arrow", arrow_fn, assets),
    -- Prefab("stariliad_lumin_kunai_projectile_tail", tail_fn, assets),
    Prefab("stariliad_lumin_kunai_projectile_hit_fx", hit_fx_fn, assets)
