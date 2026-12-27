local assets =
{
    Asset("ANIM", "anim/stariliad_energy_tank.zip"),
}

local prefabs =
{
    "stariliad_energy_tank",
}

local function fn()
    local inst = CreateEntity()

    inst.entity:AddTransform()
    inst.entity:AddAnimState()
    inst.entity:AddPhysics()
    inst.entity:AddNetwork()

    inst.Physics:ClearCollisionMask()
    inst.Physics:SetSphere(0.4)

    inst.AnimState:SetBank("stariliad_energy_tank")
    inst.AnimState:SetBuild("stariliad_energy_tank")
    inst.AnimState:PlayAnimation("idle")

    local scale = 1.3
    inst.AnimState:SetScale(scale, scale, scale)

    inst.entity:SetPristine()

    if not TheWorld.ismastersim then
        return inst
    end

    inst:AddComponent("inspectable")
    inst.components.inspectable:SetNameOverride("stariliad_energy_tank")

    inst:AddComponent("stariliad_ashley_bait")
    inst.components.stariliad_ashley_bait:SetProduct("stariliad_energy_tank")

    return inst
end

return Prefab("stariliad_ashley_bait_energy_tank", fn, assets, prefabs)
