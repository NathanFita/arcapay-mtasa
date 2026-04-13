-- =============================================================================
-- ArcaPay - MTA:SA Server Script
-- =============================================================================

local API_URL = Config.ApiUrl
local TOKEN = Config.Token
local POLL_MS = Config.PollInterval or 10000

-- =============================================================================
-- PLAYER IDENTIFICATION
-- =============================================================================
local function findPlayer(idType, idValue)
    if not idValue or idValue == "" then return nil end
    idValue = tostring(idValue):gsub("%s+", "")

    for _, player in ipairs(getElementsByType("player")) do
        if idType == "serial" then
            if getPlayerSerial(player) == idValue then return player end
        elseif idType == "account" then
            local acc = getPlayerAccount(player)
            if acc and getAccountName(acc) == idValue then return player end
        elseif idType == "name" then
            if getPlayerName(player):lower() == idValue:lower() then return player end
        end
    end
    return nil
end

-- =============================================================================
-- COMMAND HANDLERS
-- =============================================================================
local commandHandlers = {
    -- givemoney <identifier> <amount>
    givemoney = function(parts)
        local player = findPlayer(Config.IdentifierType, parts[2])
        local amount = tonumber(parts[3]) or 0
        if not player then return false, "Jogador offline" end
        givePlayerMoney(player, amount)
        return true, ("Dinheiro +$%d para %s"):format(amount, getPlayerName(player))
    end,

    -- takemoney <identifier> <amount>
    takemoney = function(parts)
        local player = findPlayer(Config.IdentifierType, parts[2])
        local amount = tonumber(parts[3]) or 0
        if not player then return false, "Jogador offline" end
        takePlayerMoney(player, amount)
        return true, ("Dinheiro -$%d de %s"):format(amount, getPlayerName(player))
    end,

    -- giveweapon <identifier> <weaponID> [ammo]
    giveweapon = function(parts)
        local player = findPlayer(Config.IdentifierType, parts[2])
        local weaponId = tonumber(parts[3]) or 0
        local ammo = tonumber(parts[4]) or 100
        if not player then return false, "Jogador offline" end
        giveWeapon(player, weaponId, ammo)
        return true, ("Arma %d (ammo %d) para %s"):format(weaponId, ammo, getPlayerName(player))
    end,

    -- sethealth <identifier> <health>
    sethealth = function(parts)
        local player = findPlayer(Config.IdentifierType, parts[2])
        local hp = tonumber(parts[3]) or 100
        if not player then return false, "Jogador offline" end
        setElementHealth(player, hp)
        return true, ("HP setado para %d"):format(hp)
    end,

    -- setgroup <identifier> <group>
    setgroup = function(parts)
        local player = findPlayer(Config.IdentifierType, parts[2])
        local group = parts[3]
        if not player then return false, "Jogador offline" end
        local acc = getPlayerAccount(player)
        if not acc or isGuestAccount(acc) then return false, "Sem conta logada" end
        local aclGroup = aclGetGroup(group)
        if not aclGroup then
            aclGroup = aclCreateGroup(group)
        end
        aclGroupAddObject(aclGroup, "user." .. getAccountName(acc))
        return true, ("Grupo '%s' para %s"):format(group, getPlayerName(player))
    end,

    -- removegroup <identifier> <group>
    removegroup = function(parts)
        local player = findPlayer(Config.IdentifierType, parts[2])
        local group = parts[3]
        if not player then return false, "Jogador offline" end
        local acc = getPlayerAccount(player)
        if not acc then return false, "Sem conta" end
        local aclGroup = aclGetGroup(group)
        if aclGroup then
            aclGroupRemoveObject(aclGroup, "user." .. getAccountName(acc))
        end
        return true, ("Grupo '%s' removido de %s"):format(group, getPlayerName(player))
    end,

    -- notify <identifier> <message...>
    notify = function(parts)
        local player = findPlayer(Config.IdentifierType, parts[2])
        if not player then return false, "Jogador offline" end
        local msg = table.concat(parts, " ", 3)
        outputChatBox("[ArcaPay] " .. msg, player, 0, 255, 0)
        return true, "Notificado"
    end,
}

-- =============================================================================
-- EXECUTE
-- =============================================================================
local function executeCommand(cmd)
    local parts = {}
    for word in cmd.command:gmatch("%S+") do parts[#parts + 1] = word end
    local action = parts[1] and parts[1]:lower() or ""

    if commandHandlers[action] then
        return commandHandlers[action](parts)
    end

    -- Fallback: executeCommandHandler
    executeCommandHandler("run", cmd.command)
    return true, "Console: " .. cmd.command
end

-- =============================================================================
-- HTTP + POLLING
-- =============================================================================
local function apiRequest(method, endpoint, body, cb)
    local url = API_URL .. endpoint
    local options = {
        method = method,
        headers = {
            ["Authorization"] = "Bearer " .. TOKEN,
            ["Content-Type"] = "application/json",
            ["Accept"] = "application/json",
        },
        postData = body and toJSON(body) or nil,
    }

    fetchRemote(url, options, function(responseData, info)
        if info.statusCode == 200 or info.statusCode == 201 then
            local data = fromJSON(responseData)
            if cb then cb(data, nil) end
        else
            if cb then cb(nil, "HTTP " .. tostring(info.statusCode)) end
        end
    end)
end

local function pollCommands()
    apiRequest("GET", "/pending-commands", nil, function(commands, err)
        if err or not commands or #commands == 0 then return end
        outputServerLog("[ArcaPay] " .. #commands .. " comando(s) pendente(s)")
        for _, cmd in ipairs(commands) do
            local ok, msg = executeCommand(cmd)
            outputServerLog(("[ArcaPay] #%s [%s]: %s -> %s"):format(cmd.id, ok and "OK" or "FAIL", cmd.command, msg or ""))
            apiRequest("POST", "/report-command", {
                id = cmd.id, success = ok,
                error = not ok and msg or nil,
                response = { message = msg },
            }, function() end)
        end
    end)
end

-- =============================================================================
-- INIT
-- =============================================================================
setTimer(pollCommands, POLL_MS, 0)
outputServerLog("[ArcaPay] Iniciado! Polling a cada " .. (POLL_MS / 1000) .. "s")

addCommandHandler("arcapay", function(player, cmd, action)
    if not hasObjectPermissionTo(player, "general.adminpanel") then return end
    if action == "poll" then
        pollCommands()
        outputChatBox("[ArcaPay] Polling manual...", player, 0, 255, 0)
    elseif action == "status" then
        outputChatBox("[ArcaPay] API: " .. API_URL, player)
        outputChatBox("[ArcaPay] Token: " .. TOKEN:sub(1, 8) .. "...", player)
    end
end)
