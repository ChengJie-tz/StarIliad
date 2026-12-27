-- local POINT_TEXTURE = "fx/smoke.tex"
local POINT_TEXTURE = "fx/sparkle.tex"
local SNOW_TEXTURE = "fx/wintersnow_cane.tex"

local ADD_SHADER = "shaders/vfx_particle_add.ksh"

local POINT_COLOUR_ENVELOPE_NAME = "stariliad_ice_spike_tail_point_colourenvelope"
local POINT_SCALE_ENVELOPE_NAME = "stariliad_ice_spike_tail_point_scaleenvelope"

local SNOW_COLOUR_ENVELOPE_NAME = "stariliad_ice_spike_tail_snow_colourenvelope"
local SNOW_SCALE_ENVELOPE_NAME = "stariliad_ice_spike_tail_snow_scaleenvelope"


local assets =
{
    Asset("IMAGE", POINT_TEXTURE),
    Asset("IMAGE", SNOW_TEXTURE),

    Asset("SHADER", ADD_SHADER),
}

--------------------------------------------------------------------------

local function IntColour(r, g, b, a)
    return { r / 255, g / 255, b / 255, a / 255 }
end

local function InitEnvelope()
    local envs = {}
    local t = 0
    local step = .15
    while t + step + .01 < 1 do
        table.insert(envs, { t, IntColour(0, 255, 255, 255) })
        t = t + step
        table.insert(envs, { t, IntColour(0, 255, 255, 0) })
        t = t + .01
    end
    table.insert(envs, { 1, IntColour(0, 255, 255, 0) })

    EnvelopeManager:AddColourEnvelope(POINT_COLOUR_ENVELOPE_NAME, envs)

    local point_max_scale = 1.0
    EnvelopeManager:AddVector2Envelope(
        POINT_SCALE_ENVELOPE_NAME,
        {
            { 0, { point_max_scale, point_max_scale } },
            { 1, { point_max_scale * .3, point_max_scale * .3 } },
        }
    )

    ---------------------------------------------------------------------------------

    EnvelopeManager:AddColourEnvelope(SNOW_COLOUR_ENVELOPE_NAME, {
        { 0,   IntColour(250, 250, 250, 0) },
        { 0.1, IntColour(250, 250, 250, 250) },
        { 0.7, IntColour(250, 250, 250, 250) },
        { 1,   IntColour(250, 250, 250, 0) },
    })

    local snow_max_scale = 1.0
    EnvelopeManager:AddVector2Envelope(
        SNOW_SCALE_ENVELOPE_NAME,
        {
            { 0, { snow_max_scale, snow_max_scale } },
            { 1, { snow_max_scale * .5, snow_max_scale * .5 } },
        }
    )


    InitEnvelope = nil
    IntColour = nil
end

--------------------------------------------------------------------------
local MAX_LIFETIME_POINT = 0.8
local MAX_LIFETIME_SNOW = 1.0

local function emit_point_fn(effect, emitter, velocity)
    local vx, vy, vz = velocity:Get()
    local lifetime = MAX_LIFETIME_POINT * (.7 + UnitRand() * .3)
    local px, py, pz = emitter()

    local angle = math.random() * 360
    local uv_offset = math.random(0, 3) * .25
    -- local uv_offset = 0
    local ang_vel = (UnitRand() - 1) * 5

    effect:AddRotatingParticleUV(
        0,
        lifetime,       -- lifetime
        px, py, pz,     -- position
        vx, vy, vz,     -- velocity
        angle, ang_vel, -- angle, angular_velocity
        uv_offset, 0    -- uv offset
    )
end

local function emit_snow_fn(effect, emitter, velocity)
    local vx, vy, vz = velocity:Get()
    local lifetime = MAX_LIFETIME_SNOW * (.7 + UnitRand() * .3)
    local px, py, pz = emitter()

    local angle = math.random() * 360
    local uv_offset = math.random(0, 7) * 0.125
    local ang_vel = (UnitRand() - 1) * 5

    effect:AddRotatingParticleUV(
        1,
        lifetime,       -- lifetime
        px, py, pz,     -- position
        vx, vy, vz,     -- velocity
        angle, ang_vel, -- angle, angular_velocity
        uv_offset, 0    -- uv offset
    )
end

local function fn()
    local inst = CreateEntity()

    inst.entity:AddTransform()
    inst.entity:AddNetwork()

    inst:AddTag("FX")

    inst.entity:SetPristine()

    inst.persists = false

    --Dedicated server does not need to spawn local particle fx
    if TheNet:IsDedicated() then
        return inst
    elseif InitEnvelope ~= nil then
        InitEnvelope()
    end

    local effect = inst.entity:AddVFXEffect()
    effect:InitEmitters(2)

    effect:SetRenderResources(0, POINT_TEXTURE, ADD_SHADER)
    effect:SetRotationStatus(0, true)
    effect:SetUVFrameSize(0, 0.25, 1)
    -- effect:SetUVFrameSize(0, 1, 1)
    effect:SetMaxNumParticles(0, 256)
    effect:SetMaxLifetime(0, MAX_LIFETIME_POINT)
    effect:SetColourEnvelope(0, POINT_COLOUR_ENVELOPE_NAME)
    effect:SetScaleEnvelope(0, POINT_SCALE_ENVELOPE_NAME)
    effect:SetBlendMode(0, BLENDMODE.Additive)
    -- effect:SetSortOrder(0, 0)
    -- effect:SetSortOffset(0, 2)
    effect:SetDragCoefficient(0, 0.07)


    effect:SetRenderResources(1, SNOW_TEXTURE, ADD_SHADER)
    effect:SetRotationStatus(1, true)
    effect:SetUVFrameSize(1, 0.125, 1)
    effect:SetMaxNumParticles(1, 256)
    effect:SetMaxLifetime(1, MAX_LIFETIME_SNOW)
    effect:SetColourEnvelope(1, SNOW_COLOUR_ENVELOPE_NAME)
    effect:SetScaleEnvelope(1, SNOW_SCALE_ENVELOPE_NAME)
    effect:SetBlendMode(1, BLENDMODE.Additive)
    -- effect:SetSortOrder(1, 0)
    -- effect:SetSortOffset(1, 2)
    effect:SetDragCoefficient(1, 0.1)
    effect:SetAcceleration(1, 0, -0.1, 0)

    -----------------------------------------------------

    local emitter_point = CreateSphereEmitter(.2)
    local emitter_snow = CreateSphereEmitter(.2)
    local emitter_snow_vel = CreateSphereEmitter(0.05)

    inst.num_to_emit_point = 1
    inst.num_to_emit_snow = 1
    inst.last_pos = nil

    EmitterManager:AddEmitter(inst, nil, function()
        local parent = inst.entity:GetParent()
        if not parent then
            return
        end

        local cur_pos = parent:GetPosition()

        if inst.last_pos ~= nil then
            local dist_moved = (cur_pos - inst.last_pos):Length()
            local forward = (cur_pos - inst.last_pos):GetNormalized()
            local velocity_point = forward * 0.03
            local velocity_snow = forward * 0.015 + Vector3(emitter_snow_vel())

            inst.num_to_emit_point = inst.num_to_emit_point + dist_moved * 5
            inst.num_to_emit_snow = inst.num_to_emit_snow + dist_moved * 2

            while inst.num_to_emit_point > 1 do
                emit_point_fn(effect, emitter_point, velocity_point)
                inst.num_to_emit_point = inst.num_to_emit_point - 1
            end

            while inst.num_to_emit_snow > 1 do
                emit_snow_fn(effect, emitter_snow, velocity_snow)
                inst.num_to_emit_snow = inst.num_to_emit_snow - 1
            end
        end

        inst.last_pos = cur_pos
    end)

    return inst
end

return Prefab("stariliad_ice_spike_tail", fn, assets)
