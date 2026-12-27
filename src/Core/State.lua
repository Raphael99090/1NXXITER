local StateManager = {}
local HttpService = game:GetService("HttpService")

-- Configurações do Arquivo
local FOLDER_NAME = "1NXITER_HUB"
local FILE_NAME = FOLDER_NAME .. "/Config_v3.json"

-- [ FONTE DA VERDADE ]: Valores padrões do Hub
local DefaultConfig = {

    -- Atalhos
    AimKey = "E",
    UIToggleKey = "LeftControl",

    -- Sistema
    AutoRejoin = false,
    AntiAFK = true,
    UITheme = "Dark",
    DiscordLink = "https://discord.gg/CGRZRDJqN",
    AutoSave = true,
}

-- Estado em tempo de execução (não é salvo no disco)
local RuntimeState = {
    IsRunning = false,
    IsActive = true,
    LoadedAt = os.date("%X"),
    LoadedAtTick = os.clock(),
}

-- Helper: Verifica suporte do executor
local function HasFileSystem()
    return isfile and readfile and writefile and makefolder and isfolder
end

-- Helper: Mescla tabelas (Garante que novas funções apareçam na config antiga)
local function DeepMerge(target, source)
    for k, v in pairs(source) do
        if type(v) == "table" and type(target[k]) == "table" then
            DeepMerge(target[k], v)
        else
            target[k] = v
        end
    end
    return target
end

local function DeepCopy(t)
    local copy = {}
    for k, v in pairs(t) do
        copy[k] = (type(v) == "table") and DeepCopy(v) or v
    end
    return copy
end

function StateManager:GetRuntimeState()
    return RuntimeState
end

function StateManager:LoadConfig()
    -- Nos dois "return" de fallback abaixo, era devolvida a tabela
    -- DefaultConfig ORIGINAL por referência, não uma cópia. Se o
    -- executor não tem suporte a arquivo (ou a leitura falha), o Config
    -- que as Tabs recebem e mutam direto (Config.X = valor) seria o
    -- próprio DefaultConfig do módulo — corrompendo silenciosamente os
    -- "padrões de fábrica" pro resto da sessão (inclusive pro botão
    -- "Restaurar Padrões", que ia restaurar pros padrões já corrompidos).
    if not HasFileSystem() then
        return self:GetDefaults()
    end

    if isfile(FILE_NAME) then
        local ok, content = pcall(readfile, FILE_NAME)
        if ok then
            local decodeOk, decoded = pcall(HttpService.JSONDecode, HttpService, content)
            if decodeOk and type(decoded) == "table" then
                -- Mescla o que foi lido com o Default (previne erros de valores nulos)
                local finalConfig = self:GetDefaults()
                return DeepMerge(finalConfig, decoded)
            end
        end
    end
    return self:GetDefaults()
end

function StateManager:SaveConfig(currentConfig)
    if not HasFileSystem() then
        return false
    end

    local ok, err = pcall(function()
        if not isfolder(FOLDER_NAME) then
            makefolder(FOLDER_NAME)
        end
        local data = HttpService:JSONEncode(currentConfig)
        writefile(FILE_NAME, data)
    end)

    return ok
end

-- Devolve os padrões de fábrica (cópia — nunca a tabela original, pra
-- ninguém acidentalmente editar DefaultConfig em runtime).
function StateManager:GetDefaults()
    return DeepCopy(DefaultConfig)
end

-- Restaura o config atual pros valores padrão, em cima da MESMA tabela
-- (os callbacks de cada Tab já guardam essa referência via closure — se
-- trocássemos por uma tabela nova, os toggles/sliders continuariam
-- escrevendo na tabela velha).
function StateManager:ResetConfig(config)
    for k in pairs(config) do
        config[k] = nil
    end
    for k, v in pairs(DefaultConfig) do
        config[k] = DeepCopy(v)
    end
    return config
end

-- [ AUTO-SAVE ]
-- Config.AutoSave já existia como flag desde sempre, mas nada no projeto
-- realmente lia esse valor — o único jeito de salvar era clicar no botão
-- manual. Isso roda em segundo plano e salva sozinho quando algo muda,
-- só enquanto o hub estiver de fato carregado (getgenv().InxiterHubLoaded).
function StateManager:StartAutoSave(config, intervalSeconds)
    if not HasFileSystem() then
        return
    end
    intervalSeconds = intervalSeconds or 8

    task.spawn(function()
        local lastSnapshot = nil
        while getgenv().InxiterHubLoaded do
            task.wait(intervalSeconds)
            if not getgenv().InxiterHubLoaded then
                break
            end
            if config.AutoSave then
                local encodeOk, snapshot = pcall(HttpService.JSONEncode, HttpService, config)
                if encodeOk and snapshot ~= lastSnapshot then
                    if self:SaveConfig(config) then
                        lastSnapshot = snapshot
                    end
                end
            end
        end
    end)
end

return StateManager
