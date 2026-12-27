local easing = require("easing")

local assets = {
    Asset("ANIM", "anim/metal_hulk_projectile.zip"),
}

local function CreateAnim()
    local inst = CreateEntity()

    inst.entity:AddTransform()
    inst.entity:AddAnimState()
    inst.entity:AddFollower()

    inst.AnimState:SetBank("metal_hulk_projectile")
    inst.AnimState:SetBuild("metal_hulk_projectile")
    inst.AnimState:PlayAnimation("spin_loop", true)

    inst.AnimState:HideSymbol("lightning_whirl")

    inst.AnimState:SetLightOverride(1)

    inst:AddTag("FX")
    inst:AddTag("NOCLICK")

    --[[Non-networked entity]]
    inst.entity:SetCanSleep(false)
    inst.persists = false

    return inst
end

local function OnHeightDirty(inst)
    local height = inst._height:value()
    inst._anim.Follower:FollowSymbol(inst.GUID, "swap_object", 0, height, 0)
end

local function OnUpdateClient(inst)
    local change_flag = false
    inst._factor = inst._factor + inst._scale_speed:value() * FRAMES
    if inst._factor >= 1 then
        inst._factor = 1
        change_flag = true
    end

    local new_scale = 0

    -- if inst._flag then
    --     new_scale = easing.inOutSine(inst._factor, inst._min_scale:value(), inst._max_scale:value(), 1)
    -- else
    --     new_scale = easing.inOutSine(1 - inst._factor, inst._min_scale:value(), inst._max_scale:value(), 1)
    -- end

    local min_scale = inst._should_die and 0.01 or inst._min_scale:value()
    local max_scale = inst._max_scale:value()
    local delta = max_scale - min_scale
    if inst._flag then
        new_scale = easing.inOutSine(inst._factor, min_scale, delta, 1)
    else
        new_scale = easing.inOutSine(1 - inst._factor, min_scale, delta, 1)
    end

    new_scale = math.max(new_scale, 0.01)

    inst._anim.Transform:SetScale(new_scale, new_scale, new_scale)


    -- if inst:GetTimeAlive() >= inst._kill_time:value() and not inst._flag and inst._factor >= 1 then
    --     inst._anim:Hide()
    -- end

    if inst:GetTimeAlive() >= inst._kill_time:value()
        and not inst._should_die
        and inst._flag
        and change_flag then
        inst._should_die = true
    end

    if inst._should_die and not inst._flag and inst._factor >= 1 then
        inst._anim:Hide()
    end

    if change_flag then
        inst._factor = 0
        inst._flag = not inst._flag
    end
end

local function SetHeight(inst, height)
    inst._height:set(height)
end

local function SetKillTime(inst, kill_time)
    inst._kill_time:set(kill_time)
end

-- local function SetBaseScale(inst, base_scale)
--     inst._base_scale:set(base_scale)
-- end

local function SetMinMaxScale(inst, min_scale, max_scale)
    if min_scale then
        inst._min_scale:set(min_scale)
    end
    if max_scale then
        inst._max_scale:set(max_scale)
    end
end

local function SetScaleSpeed(inst, scale_speed)
    inst._scale_speed:set(scale_speed)
end

local function OnUpdateServer(inst)
    if inst:GetTimeAlive() >= inst._kill_time:value() then
        if not inst.delay_remove_task then
            inst.delay_remove_task = inst:DoTaskInTime(3, function()
                inst:Remove()
            end)
        end
    end
end

local function fx1fn()
    local inst = CreateEntity()
    inst.entity:AddTransform()
    inst.entity:AddAnimState()
    inst.entity:AddNetwork()

    MakeProjectilePhysics(inst)

    inst.AnimState:SetBank("stariliad_height_controller")
    inst.AnimState:SetBuild("stariliad_height_controller")
    inst.AnimState:PlayAnimation("no_face")

    inst.AnimState:SetMultColour(0, 0, 0, 0)

    inst:AddTag("FX")
    inst:AddTag("NOCLICK")

    inst._height = net_float(inst.GUID, "inst._height", "inst._height")
    inst._height:set(-150)

    inst._kill_time = net_float(inst.GUID, "inst._kill_time", "inst._kill_time")
    inst._kill_time:set(2)

    -- inst._base_scale = net_float(inst.GUID, "inst._base_scale", "inst._base_scale")
    -- inst._base_scale:set(1)

    inst._min_scale = net_float(inst.GUID, "inst._min_scale", "inst._min_scale")
    inst._min_scale:set(0.2)

    inst._max_scale = net_float(inst.GUID, "inst._max_scale", "inst._max_scale")
    inst._max_scale:set(0.4)

    inst._scale_speed = net_float(inst.GUID, "inst._scale_speed")
    inst._scale_speed:set(4)

    if not TheNet:IsDedicated() then
        inst._factor = 0
        inst._flag = false

        inst._anim = CreateAnim()
        inst:AddChild(inst._anim)

        local s = inst._max_scale:value()
        inst._anim.Transform:SetScale(s, s, s)

        inst:ListenForEvent("inst._height", OnHeightDirty)
        OnHeightDirty(inst)

        inst:DoPeriodicTask(0, OnUpdateClient)
    end


    inst.entity:SetPristine()

    if not TheWorld.ismastersim then
        return inst
    end

    inst.SetHeight = SetHeight
    inst.SetKillTime = SetKillTime
    -- inst.SetBaseScale = SetBaseScale
    inst.SetMinMaxScale = SetMinMaxScale
    inst.SetScaleSpeed = SetScaleSpeed

    inst.persists = false


    inst:DoPeriodicTask(0, OnUpdateServer)

    return inst
end

-- c_spawn("stariliad_ball_explode_red_fx").Physics:SetMotorVel(10, 0, 0)


local function fx2fn()
    local inst = CreateEntity()
    inst.entity:AddTransform()
    inst.entity:AddAnimState()
    inst.entity:AddNetwork()

    inst.AnimState:SetBank("metal_hulk_projectile")
    inst.AnimState:SetBuild("metal_hulk_projectile")
    inst.AnimState:PlayAnimation("impact")

    inst.AnimState:HideSymbol("lightning_whirl")

    inst.AnimState:SetLightOverride(1)

    inst:AddTag("FX")
    inst:AddTag("NOCLICK")

    inst.entity:SetPristine()

    if not TheWorld.ismastersim then
        return inst
    end

    inst.persists = false

    inst:ListenForEvent("animover", inst.Remove)

    return inst
end

local function fx3fn()
    local inst = CreateEntity()
    inst.entity:AddTransform()
    inst.entity:AddAnimState()
    inst.entity:AddNetwork()

    inst.AnimState:SetBank("laser_explode_sm")
    inst.AnimState:SetBuild("laser_explode_sm")
    inst.AnimState:PlayAnimation("anim")

    inst.AnimState:SetLightOverride(1)

    inst:AddTag("FX")
    inst:AddTag("NOCLICK")

    inst.entity:SetPristine()

    if not TheWorld.ismastersim then
        return inst
    end

    inst.persists = false

    inst:ListenForEvent("animover", inst.Remove)

    return inst
end

-- c_spawn("stariliad_ball_explode_red_fx2").AnimState:SetDeltaTimeMultiplier(0.5)  c_spawn("stariliad_ball_explode_red_fx3")


return Prefab("stariliad_ball_explode_red_fx", fx1fn, assets),
    Prefab("stariliad_ball_explode_red_fx2", fx2fn, assets),
    Prefab("stariliad_ball_explode_red_fx3", fx3fn, assets)
