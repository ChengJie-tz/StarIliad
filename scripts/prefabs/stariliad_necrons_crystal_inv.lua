local assets =
{
    Asset("ANIM", "anim/stariliad_necrons_crystal_inv.zip"),

    Asset("IMAGE", "images/inventoryimages/stariliad_necrons_crystal_inv.tex"),
    Asset("ATLAS", "images/inventoryimages/stariliad_necrons_crystal_inv.xml"),
}

local function fn()
    local inst = CreateEntity()

    inst.entity:AddTransform()
    inst.entity:AddAnimState()
    inst.entity:AddNetwork()

    MakeInventoryPhysics(inst)

    inst.AnimState:SetBank("stariliad_necrons_crystal_inv")
    inst.AnimState:SetBuild("stariliad_necrons_crystal_inv")
    inst.AnimState:PlayAnimation("idle")

    -- local s = 0.4
    -- inst.AnimState:SetScale(s, s, s)

    inst:AddTag("cattoy")

    MakeInventoryFloatable(inst, "small", 0.2)

    inst.entity:SetPristine()

    if not TheWorld.ismastersim then
        return inst
    end

    inst:AddComponent("inventoryitem")
    inst.components.inventoryitem.imagename = "stariliad_necrons_crystal_inv"
    inst.components.inventoryitem.atlasname = "images/inventoryimages/stariliad_necrons_crystal_inv.xml"

    inst:AddComponent("stackable")
    inst.components.stackable.maxsize = TUNING.STACK_SIZE_SMALLITEM

    -- inst:AddComponent("tradable")

    inst:AddComponent("inspectable")

    return inst
end

return Prefab("stariliad_necrons_crystal_inv", fn, assets)
