require("stategraphs/commonstates")

local events =
{

}

local states =
{
    State {
        name = "idle",

        onenter = function(inst)

        end,

        onupdate = function(inst)

        end,

        ontimeout = function(inst)
            inst.sg:GoToState("idle")
        end,

        events = {

        },

        onexit = function(inst)

        end
    },

}


return StateGraph("SGstariliad_boss_insatiable_sea_serpent_body_entrance", states, events, "idle")
