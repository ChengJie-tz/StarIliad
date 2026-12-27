local assets =
{
    Asset("ANIM", "anim/metal_hulk_bomb.zip"),

    Asset("IMAGE", "images/ui/scrapbook_images/stariliad_hulk_bomb_placed.tex"),
    Asset("ATLAS", "images/ui/scrapbook_images/stariliad_hulk_bomb_placed.xml"),
}


local LIGHT_DATA =
{
    Vector3(.1, 1, .1),
    Vector3(1, .1, .1),
}

local function OnLightDataDirty(inst)
    local light_data = LIGHT_DATA[inst._light_data:value()]

    if light_data then
        inst.Light:SetColour(light_data.x, light_data.y, light_data.z)
        inst.Light:Enable(true)
    else
        inst.Light:Enable(false)
    end
end

local function SetDelayActive(inst, delay)
    inst:DoTaskInTime(delay, function()
        local cur_state = StarIliadBasic.GetCurrentStateName(inst)
        if cur_state ~= "active" then
            inst.sg:GoToState("active")
        end
    end)
end

local function placed_fn()
    local inst = CreateEntity()

    inst.entity:AddTransform()
    inst.entity:AddAnimState()
    inst.entity:AddSoundEmitter()
    inst.entity:AddLight()
    inst.entity:AddNetwork()

    MakeInventoryPhysics(inst)

    inst.Light:SetFalloff(0.3)
    inst.Light:SetIntensity(.8)
    inst.Light:SetRadius(0.5)
    -- inst.Light:SetColour(lightdata.colour.x, lightdata.colour.y, lightdata.colour.z)
    inst.Light:Enable(false)

    inst.AnimState:SetBank("metal_hulk_mine")
    inst.AnimState:SetBuild("metal_hulk_bomb")
    inst.AnimState:PlayAnimation("idle")

    inst:AddTag("stariliad_hulk_bomb")

    inst._light_data = net_tinybyte(inst.GUID, "inst._light_data", "lightdatadirty")
    inst._light_data:set(0)

    inst:ListenForEvent("lightdatadirty", OnLightDataDirty)

    inst.entity:SetPristine()

    if not TheWorld.ismastersim then
        return inst
    end

    inst:AddComponent("inspectable")

    inst:AddComponent("combat")
    inst.components.combat:SetDefaultDamage(TUNING.STARILIAD_SPACE_PIRATE_SOLIDER_LV1_MINE_DAMAGE)

    inst:SetStateGraph("SGstariliad_hulk_bomb_placed")

    inst.SetDelayActive = SetDelayActive

    return inst
end

-- local function player_placed_fn()
--     local inst = placed_fn()

--     inst:SetPrefabNameOverride("stariliad_hulk_bomb_placed")

--     if not TheWorld.ismastersim then
--         return inst
--     end

--     inst.player_placed = true

--     return inst
-- end

-------------------------------------------------------------------------------------------------

local function OnProjectileHit(inst)
    local x, _, z = inst.Transform:GetWorldPosition()

    local bomb = SpawnAt("stariliad_hulk_bomb_placed", Vector3(x, 0, z))
    bomb.sg:GoToState("land")

    inst:PushEvent("bomb_landed", { bomb = bomb })

    inst:Remove()
end

local function proj_fn()
    local inst = CreateEntity()

    inst.entity:AddTransform()
    inst.entity:AddAnimState()
    inst.entity:AddNetwork()

    inst.Transform:SetTwoFaced()

    MakeInventoryPhysics(inst)
    RemovePhysicsColliders(inst)

    inst.AnimState:SetBank("metal_hulk_mine")
    inst.AnimState:SetBuild("metal_hulk_bomb")
    inst.AnimState:PlayAnimation("spin_loop", true)

    inst.entity:SetPristine()

    if not TheWorld.ismastersim then
        return inst
    end

    inst.persists = false

    inst:AddComponent("complexprojectile")
    inst.components.complexprojectile:SetHorizontalSpeed(15)
    inst.components.complexprojectile:SetGravity(-66)
    inst.components.complexprojectile:SetLaunchOffset(Vector3(0, 2.5, 0))
    inst.components.complexprojectile:SetOnHit(OnProjectileHit)

    return inst
end

return Prefab("stariliad_hulk_bomb_placed", placed_fn, assets),
    -- Prefab("stariliad_hulk_bomb_player_placed", player_placed_fn, assets)
    Prefab("stariliad_hulk_bomb_projectile", proj_fn, assets)
