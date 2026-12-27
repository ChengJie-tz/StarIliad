local assets =
{
    Asset("ANIM", "anim/stariliad_necrons_iron.zip"),
    Asset("ANIM", "anim/infused_iron.zip"),

    Asset("IMAGE", "images/inventoryimages/stariliad_necrons_iron.tex"),
    Asset("ATLAS", "images/inventoryimages/stariliad_necrons_iron.xml"),
}

local function fn()
    local inst = CreateEntity()

    inst.entity:AddTransform()
    inst.entity:AddAnimState()
    inst.entity:AddNetwork()

    MakeInventoryPhysics(inst)

    inst.AnimState:SetBank("infused_iron")
    inst.AnimState:SetBuild("stariliad_necrons_iron")
    inst.AnimState:PlayAnimation("idle")

    inst:AddTag("cattoy")

    MakeInventoryFloatable(inst, "med", nil, 0.68, nil, nil, { anim = "idle_water" })

    inst.entity:SetPristine()

    if not TheWorld.ismastersim then
        return inst
    end

    inst:AddComponent("inventoryitem")
    inst.components.inventoryitem.imagename = "stariliad_necrons_iron"
    inst.components.inventoryitem.atlasname = "images/inventoryimages/stariliad_necrons_iron.xml"

    inst:AddComponent("stackable")
    inst.components.stackable.maxsize = TUNING.STACK_SIZE_SMALLITEM

    -- inst:AddComponent("tradable")

    inst:AddComponent("inspectable")

    return inst
end

return Prefab("stariliad_necrons_iron", fn, assets)
