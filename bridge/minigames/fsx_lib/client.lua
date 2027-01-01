-- SPDX-License-Identifier: Apache-2.0
local minigame = {}
if ActiveBridges["minigames"] ~= "fsx_lib" then return end

function minigame.GetResourceName()
    return "fsx_lib"
end

function minigame.Start(config, mode)
    config = config or {}
    local difficulties = config.difficulties or config.difficulty
    local keys = config.keys

    if config.dificultMinigame then
        local data = mode == "parked" and config.dificultMinigame.vehiParked or config.dificultMinigame.vehiCarjack
        difficulties = data and data.difficulty or difficulties
        keys = data and data.keys or keys
    end

    return exports.fsx_lib:skillCheck(difficulties or { "easy", "medium" }, keys or { "w", "a", "s", "d" }) == true
end

function minigame.SkillCheck(difficulty, keys, options)
    return exports.fsx_lib:skillCheck(difficulty or { "easy", "medium" }, keys or { "e" }, options) == true
end

function minigame.CancelSkillCheck()
    return exports.fsx_lib:cancelSkillCheck() == true
end

function minigame.SkillCheckActive()
    return exports.fsx_lib:isSkillCheckActive() == true
end

minigame.skillCheck = minigame.SkillCheck
minigame.cancelSkillCheck = minigame.CancelSkillCheck
minigame.skillCheckActive = minigame.SkillCheckActive

return minigame
