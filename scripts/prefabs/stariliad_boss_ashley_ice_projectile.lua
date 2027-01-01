local assets =
{
    Asset("ANIM", "anim/stariliad_boss_ashley_ice_projectile.zip"),
}

local OFFSET_Y = -188

local function anim_fn()
    local inst = CreateEntity()
    inst.entity:AddTransform()
    inst.entity:AddAnimState()
    inst.entity:AddSoundEmitter()
    inst.entity:AddNetwork()

    inst.AnimState:SetBank("stariliad_boss_ashley_ice_projectile")
    inst.AnimState:SetBuild("stariliad_boss_ashley_ice_projectile")
    inst.AnimState:PlayAnimation("idle", true)

    inst.AnimState:SetLightOverride(1)
    inst.AnimState:SetOrientation(ANIM_ORIENTATION.OnGround)

    inst:AddTag("FX")
    inst:AddTag("NOCLICK")

    inst.entity:SetPristine()

    if not TheWorld.ismastersim then
        return inst
    end

    inst.persists = false

    return inst
end

local function OnLaunch(inst)
    inst:Hide()
end

local function OnHit(inst, attacker, target)
    local x, y, z = inst.Transform:GetWorldPosition()

    local ents = TheSim:FindEntities(x, y, z, 3, { "_combat", "_health" }, { "INLIMBO", "stariliad_space_pirate" })
    for k, v in pairs(ents) do
        if attacker
            and attacker:IsValid()
            and attacker.components.combat
            and attacker.components.combat:CanTarget(v)
            and not attacker.components.combat:IsAlly(v) then
            attacker.components.combat:DoAttack(v, inst, inst, nil, nil, math.huge)
            if v.components.freezable then
                v.components.freezable:AddColdness(6)
            end
        end
    end

    local fx = inst:SpawnChild("stariliad_normal_explode_blue_particle")
    fx.entity:AddFollower()
    fx.Follower:FollowSymbol(inst.GUID, "swap_object", 0, -90, 0)

    inst.SoundEmitter:PlaySound("stariliad_sound2/sfx/prefabs/common/explode_ice")

    inst:Hide()
    inst:DoTaskInTime(1, inst.Remove)
end

local function OnUpdate(inst)
    local cur_pos = inst:GetPosition()
    inst.max_range = inst.max_range or GetRandomMinMax(20, 25)
    inst.start_pos = inst.start_pos or cur_pos

    local dist_moved = (cur_pos - inst.start_pos):Length()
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
        if not inst.anim then
            inst.anim = inst:SpawnChild("stariliad_boss_ashley_ice_projectile_anim")
            inst.anim.entity:AddFollower()
            inst.anim.Follower:FollowSymbol(inst.GUID, "swap_object", 0, OFFSET_Y, 0)
        end

        if not inst.tail1 then
            inst.tail1 = inst:SpawnChild("stariliad_ice_spike_tail")
            inst.tail1.entity:AddFollower()
            inst.tail1.Follower:FollowSymbol(inst.GUID, "swap_object", 0, OFFSET_Y, 0)
        end

        if not inst.tail2 then
            inst.tail2 = inst:SpawnChild("blythe_beam_tail_blue")
            inst.tail2.entity:AddFollower()
            inst.tail2.Follower:FollowSymbol(inst.GUID, "swap_object", 0, OFFSET_Y, 0)
        end
    end

    local attacker = inst.components.complexprojectile.attacker
    inst.Physics:SetMotorVel(inst.components.complexprojectile.horizontalSpeed, 0, 0)

    local x, y, z = inst.Transform:GetWorldPosition()

    local ents = TheSim:FindEntities(x, y, z, 3, nil, { "INLIMBO", "stariliad_space_pirate" })
    for _, v in ipairs(ents) do
        local dist = math.sqrt(inst:GetDistanceSqToInst(v))
        local physics_radius_sum = inst:GetPhysicsRadius(0) + v:GetPhysicsRadius(0)

        -- Collide
        if physics_radius_sum > dist
            and v.Physics
            and v.Physics:IsActive()
            and v.Physics:GetCollisionGroup() == COLLISION.OBSTACLES then
            inst.components.complexprojectile:Hit()
            return true
        elseif physics_radius_sum + 0.66 > dist
            and attacker.components.combat:CanTarget(v)
            and not attacker.components.combat:IsAlly(v) then
            inst.components.complexprojectile:Hit()
            return true
        end
    end

    return true
end

local function fn()
    local inst = CreateEntity()
    inst.entity:AddTransform()
    inst.entity:AddAnimState()
    inst.entity:AddSoundEmitter()
    inst.entity:AddNetwork()

    MakeProjectilePhysics(inst)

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


    inst:AddComponent("weapon")
    inst.components.weapon:SetDamage(68)

    inst:AddComponent("complexprojectile")
    inst.components.complexprojectile:SetHorizontalSpeed(40)
    inst.components.complexprojectile:SetOnLaunch(OnLaunch)
    inst.components.complexprojectile:SetOnHit(OnHit)
    inst.components.complexprojectile.onupdatefn = OnUpdate

    return inst
end

return Prefab("stariliad_boss_ashley_ice_projectile", fn, assets),
    Prefab("stariliad_boss_ashley_ice_projectile_anim", anim_fn, assets)
