local assets =
{
    Asset("ANIM", "anim/stariliad_green_donut_projectile.zip"),
}

local OFFSET_Y = -278

local function anim_fn()
    local inst = CreateEntity()
    inst.entity:AddTransform()
    inst.entity:AddAnimState()
    inst.entity:AddSoundEmitter()
    inst.entity:AddNetwork()

    inst.AnimState:SetBank("stariliad_green_donut_projectile")
    inst.AnimState:SetBuild("stariliad_green_donut_projectile")
    inst.AnimState:PlayAnimation("idle", true)

    inst.AnimState:SetLightOverride(1)

    inst:AddTag("FX")
    inst:AddTag("NOCLICK")

    inst.entity:SetPristine()

    if not TheWorld.ismastersim then
        return inst
    end

    inst.persists = false

    return inst
end

local function fade_anim_fn()
    local inst = CreateEntity()
    inst.entity:AddTransform()
    inst.entity:AddAnimState()
    inst.entity:AddSoundEmitter()
    inst.entity:AddNetwork()

    inst.AnimState:SetBank("stariliad_green_donut_projectile")
    inst.AnimState:SetBuild("stariliad_green_donut_projectile")
    inst.AnimState:PlayAnimation("idle", true)

    inst.AnimState:SetLightOverride(1)

    inst:AddTag("FX")
    inst:AddTag("NOCLICK")

    inst.entity:SetPristine()

    if not TheWorld.ismastersim then
        return inst
    end

    inst.persists = false

    return inst
end

local function CreateAnim()
    local inst = CreateEntity()
    --[[Non-networked entity]]
    inst.entity:SetCanSleep(false)
    inst.persists = false

    inst.entity:AddTransform()
    inst.entity:AddAnimState()
    inst.entity:AddFollower()

    inst:AddTag("FX")
    inst:AddTag("NOCLICK")

    inst.AnimState:SetBank("stariliad_green_donut_projectile")
    inst.AnimState:SetBuild("stariliad_green_donut_projectile")
    inst.AnimState:PlayAnimation("idle", true)

    inst.AnimState:SetLightOverride(1)

    return inst
end

local function CreateFade()
    local inst = CreateEntity()
    --[[Non-networked entity]]
    inst.entity:SetCanSleep(false)
    inst.persists = false

    inst.entity:AddTransform()
    inst.entity:AddAnimState()

    inst:AddTag("FX")
    inst:AddTag("NOCLICK")

    inst.AnimState:SetBank("stariliad_height_controller")
    inst.AnimState:SetBuild("stariliad_height_controller")
    inst.AnimState:PlayAnimation("no_face")

    inst.AnimState:SetMultColour(0, 0, 0, 0)

    inst.anim = CreateAnim()
    inst:AddChild(inst.anim)
    inst.anim.Follower:FollowSymbol(inst.GUID, "swap_object", 0, OFFSET_Y, 0)

    inst:DoPeriodicTask(0, function()
        local r, g, b, a = inst.anim.AnimState:GetMultColour()
        local s, _, _ = inst.anim.Transform:GetScale()
        local new_a = a - FRAMES * 5
        local new_s = s - FRAMES * 2
        inst.anim.AnimState:SetMultColour(r, g, b, new_a)
        inst.anim.Transform:SetScale(new_s, new_s, new_s)
        if new_a <= 0 or new_s <= 0 then
            inst:Remove()
        end
    end)

    return inst
end

local function OnLaunchStarted(inst)
    if not inst._launch_started:value() or inst._launch_started_task then
        return
    end

    inst._launch_started_task = inst:DoPeriodicTask(0, function()
        if not inst.entity:IsVisible() then
            return
        end

        -- if not inst._anim then
        --     inst._anim = CreateAnim()
        --     inst:AddChild(inst._anim)
        --     inst._anim.Follower:FollowSymbol(inst.GUID, "swap_object", 0, OFFSET_Y, 0)
        -- end

        local cur_pos = inst:GetPosition()
        if inst._last_fade_pos == nil or (inst._last_fade_pos - cur_pos):Length() > 0.1 then
            local fx = CreateFade()
            fx.Transform:SetPosition(cur_pos.x, cur_pos.y, cur_pos.z)
            fx.anim.AnimState:SetTime(inst._anim.AnimState:GetCurrentAnimationTime())

            inst._last_fade_pos = cur_pos
        end
    end)
end

local function DoDamage(inst, attacker, target)
    if target then
        if attacker and attacker:IsValid() and attacker.components.combat then
            attacker.components.combat:DoAttack(target, inst, inst, nil, nil, math.huge)
            target:PushEvent("knockback", { knocker = inst, radius = 4 })
        end
        inst.victims[target] = true
    end
end


local function OnLaunch(inst)
    inst._launch_started:set(true)
end

local function OnHit(inst, attacker, target)
    inst:Remove()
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
        if dist_moved >= 0.4 then
            inst:Show()
        end
    end

    -- if inst.entity:IsVisible() then
    -- if not inst.anim then
    --     inst.anim = inst:SpawnChild("stariliad_green_donut_projectile_anim")
    --     inst.anim.entity:AddFollower()
    --     inst.anim.Follower:FollowSymbol(inst.GUID, "swap_object", 0, OFFSET_Y, 0)
    -- end
    -- if inst.last_fade_pos == nil or (inst.last_fade_pos - cur_pos):Length() > 0.1 then
    --     local fx = SpawnAt("stariliad_green_donut_projectile_fade", inst)
    --     fx.anim.AnimState:SetTime(inst.anim.AnimState:GetCurrentAnimationTime())

    --     inst.last_fade_pos = cur_pos
    -- end
    -- end

    local attacker = inst.components.complexprojectile.attacker
    inst.Physics:SetMotorVel(inst.components.complexprojectile.horizontalSpeed, 0, 0)

    local x, y, z = inst.Transform:GetWorldPosition()

    local ents = TheSim:FindEntities(x, y, z, 3, { "_combat", "_health" }, inst.no_tags)
    for k, v in pairs(ents) do
        if attacker
            and attacker:IsValid()
            and attacker.components.combat
            and attacker.components.combat:CanTarget(v)
            and not attacker.components.combat:IsAlly(v)
            and inst.victims[v] == nil then
            local dist = math.sqrt(inst:GetDistanceSqToInst(v))
            if dist < 0.5 + v:GetPhysicsRadius(0) then
                DoDamage(inst, attacker, v)
                break
            end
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

    inst:Hide()

    inst:AddTag("FX")
    inst:AddTag("NOCLICK")

    inst._launch_started = net_bool(inst.GUID, "stariliad_green_donut_projectile._launch_started",
        "stariliad_green_donut_projectile._launch_started")
    inst._launch_started:set(false)

    if not TheNet:IsDedicated() then
        inst._anim = CreateAnim()
        inst:AddChild(inst._anim)
        inst._anim.Follower:FollowSymbol(inst.GUID, "swap_object", 0, OFFSET_Y, 0)

        inst:ListenForEvent("stariliad_green_donut_projectile._launch_started", OnLaunchStarted)
        inst:DoTaskInTime(0, OnLaunchStarted)
    end

    inst.entity:SetPristine()

    if not TheWorld.ismastersim then
        return inst
    end

    inst.persists = false

    inst.victims = {}
    inst.no_tags = { "INLIMBO" }

    inst:AddComponent("weapon")
    inst.components.weapon:SetDamage(1)

    inst:AddComponent("complexprojectile")
    inst.components.complexprojectile:SetHorizontalSpeed(30)
    inst.components.complexprojectile:SetOnLaunch(OnLaunch)
    inst.components.complexprojectile:SetOnHit(OnHit)
    inst.components.complexprojectile.onupdatefn = OnUpdate

    return inst
end

local function fade_fn()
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

    inst.anim = inst:SpawnChild("stariliad_green_donut_projectile_fade_anim")
    inst.anim.entity:AddFollower()
    inst.anim.Follower:FollowSymbol(inst.GUID, "swap_object", 0, OFFSET_Y, 0)

    inst:DoPeriodicTask(0, function()
        local r, g, b, a = inst.anim.AnimState:GetMultColour()
        local s, _, _ = inst.anim.Transform:GetScale()
        local new_a = a - FRAMES * 5
        local new_s = s - FRAMES * 2
        inst.anim.AnimState:SetMultColour(r, g, b, new_a)
        inst.anim.Transform:SetScale(new_s, new_s, new_s)
        if new_a <= 0 or new_s <= 0 then
            inst:Remove()
        end
    end)

    return inst
end

return Prefab("stariliad_green_donut_projectile", fn, assets),
    -- Prefab("stariliad_green_donut_projectile_fade", fade_fn, assets),
    Prefab("stariliad_green_donut_projectile_anim", anim_fn, assets)
-- Prefab("stariliad_green_donut_projectile_fade_anim", fade_anim_fn, assets)
