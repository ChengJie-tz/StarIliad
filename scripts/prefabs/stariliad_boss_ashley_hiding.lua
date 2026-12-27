local PlayerCommonExtensions = require("prefabs/player_common_extensions")

local assets = {
    Asset("ANIM", "anim/stariliad_boss_ashley.zip"),
    Asset("ANIM", "anim/player_bush_hat.zip"),
    Asset("ANIM", "anim/hat_bush.zip"),
}

local function CalcSanityAura(inst, observer)
    if observer.prefab == "blythe" then
        return TUNING.SANITYAURA_MED
    end

    return 0
end

local function fn()
    local inst = CreateEntity()

    inst.entity:AddTransform()
    inst.entity:AddAnimState()
    inst.entity:AddSoundEmitter()
    inst.entity:AddNetwork()

    -- inst.Transform:SetFourFaced()

    -- MakeCharacterPhysics(inst, 75, .5)

    MakeSmallObstaclePhysics(inst, .1)

    inst.AnimState:SetBank("wilson")
    inst.AnimState:SetBuild("stariliad_boss_ashley")

    PlayerCommonExtensions.SetupBaseSymbolVisibility(inst)

    inst.AnimState:OverrideSymbol("swap_hat", "hat_bush", "swap_hat")
    inst.AnimState:Show("HAT")
    inst.AnimState:Show("HAIR_HAT")
    inst.AnimState:Hide("HAIR_NOHAT")
    inst.AnimState:Hide("HAIR")
    inst.AnimState:Hide("HEAD")
    inst.AnimState:Show("HEAD_HAT")
    inst.AnimState:Show("HEAD_HAT_NOHELM")
    inst.AnimState:Hide("HEAD_HAT_HELM")

    inst.AnimState:PlayAnimation("hide")
    inst.AnimState:PushAnimation("hide_idle", false)

    inst.entity:SetPristine()

    if not TheWorld.ismastersim then
        return inst
    end

    inst:AddComponent("inspectable")

    inst:AddComponent("sanityaura")
    inst.components.sanityaura.aurafn = CalcSanityAura

    inst:DoTaskInTime(0, function()
        inst.SoundEmitter:PlaySound("dontstarve/movement/foley/hidebush")
    end)

    return inst
end

return Prefab("stariliad_boss_ashley_hiding", fn, assets)
