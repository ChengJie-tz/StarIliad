local assets = {
    Asset("ANIM", "anim/lavaarena_blowdart_attacks.zip"),
}


local TAILS_ANIM =
{
    ["tail_5_2"] = .15,
    ["tail_5_3"] = .15,
    ["tail_5_4"] = .2,
    ["tail_5_5"] = .8,
    ["tail_5_6"] = 1,
    ["tail_5_7"] = 1,
}


local function create_client_anim()
    local inst = CreateEntity()

    --[[Non-networked entity]]
    if not TheWorld.ismastersim then
        inst.entity:SetCanSleep(false)
    end

    inst.persists = false

    inst.entity:AddTransform()
    inst.entity:AddAnimState()

    inst:AddTag("CLASSIFIED")
    inst:AddTag("NOCLICK")
    inst:AddTag("FX")

    inst.AnimState:SetBank("lavaarena_blowdart_attacks")
    inst.AnimState:SetBuild("lavaarena_blowdart_attacks")
    inst.AnimState:PlayAnimation(weighted_random_choice(TAILS_ANIM))

    inst.AnimState:SetLightOverride(1)

    return inst
end

local function OnUpdate(inst)
    local parent = inst.entity:GetParent()

    if parent then
        local emitter = CreateRingEmitter(0.2)
        for i = 1, 3 do
            local tail = create_client_anim()

            local x, z = emitter()

            tail.Transform:SetPosition(parent.entity:LocalToWorldSpace(x, GetRandomMinMax(0.33, 1.5), z))
            tail.Transform:SetRotation(parent.Transform:GetRotation())

            tail.AnimState:SetAddColour(1, 1, 0, 1)
            tail.AnimState:SetOrientation(ANIM_ORIENTATION.OnGround)
        end
    end
end

local function fn()
    local inst = CreateEntity()
    inst.entity:AddTransform()
    inst.entity:AddAnimState()
    inst.entity:AddNetwork()

    inst.AnimState:SetBank("lavaarena_blowdart_attacks")
    inst.AnimState:SetBuild("lavaarena_blowdart_attacks")
    inst.AnimState:PlayAnimation("attack_4")

    inst.AnimState:SetOrientation(ANIM_ORIENTATION.OnGround)
    inst.AnimState:SetAddColour(1, 1, 0, 0)
    inst.AnimState:SetLayer(LAYER_GROUND)

    inst:AddTag("FX")
    inst:AddTag("NOCLICK")


    if not TheNet:IsDedicated() then
        inst:DoPeriodicTask(0, OnUpdate)
    end

    inst.entity:SetPristine()

    if not TheWorld.ismastersim then
        return inst
    end

    inst.persists = false

    return inst
end


return Prefab("stariliad_boss_ashley_dash_tail", fn, assets)

-- prefabname = "gale_sky_striker_blade_fire_tail",
--     assets = {
--         Asset("ANIM", "anim/lavaarena_blowdart_attacks.zip"),
--     },

--     bank = "lavaarena_blowdart_attacks",
--     build = "lavaarena_blowdart_attacks",
--     anim = "attack_4",

--     animover_remove = false,
--     loop_anim = true,

--     clientfn = function(inst)
--         inst.AnimState:SetOrientation(ANIM_ORIENTATION.OnGround)
--         inst.AnimState:SetAddColour(1, 1, 0, 0)
--         inst.AnimState:SetLayer(LAYER_GROUND)
--         -- inst.AnimState:SetBloomEffectHandle("shaders/anim.ksh")
--         inst.AnimState:SetScale(1, 1, 1)

--         if not TheNet:IsDedicated() then
--             inst:DoPeriodicTask(0, function()
--                 local parent = inst.entity:GetParent()

--                 if parent then
--                     local emitter = CreateRingEmitter(0.2)
--                     for i = 1, 3 do
--                         local tail = GaleEntity.CreateClientAnim({
--                             bank = "lavaarena_blowdart_attacks",
--                             build = "lavaarena_blowdart_attacks",
--                             anim = weighted_random_choice(TAILS_ANIM),
--                             lightoverride = 1
--                         })

--                         local x, z = emitter()

--                         tail.Transform:SetPosition(parent.entity:LocalToWorldSpace(x, GetRandomMinMax(0.33, 1.5), z))
--                         tail.Transform:SetRotation(parent.Transform:GetRotation())

--                         tail.AnimState:SetAddColour(1, 1, 0, 1)
--                         tail.AnimState:SetOrientation(ANIM_ORIENTATION.OnGround)
--                     end
--                 end
--             end)
--         end
--     end,
