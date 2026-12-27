local Tab = {}

function Tab:Render(WindowTab, Hub, Config, State)
    local Mod = Hub.Features.ESP
    Config.ESP = Config.ESP or {}
    local Cfg = Config.ESP
    local Players = game:GetService("Players")

    if not Mod then
        WindowTab:Section({
            Title = "⚠️ ESP indisponível",
            Desc = "O módulo falhou ao carregar nessa sessão. Veja o Diagnóstico na aba Sistema ou o console (F9).",
            Icon = "alert-triangle",
        })
        return
    end

    local Status = WindowTab:Section({ Title = "Status Visual", Desc = "ESP desligado", Opened = true })

    task.spawn(function()
        while getgenv().InxiterHubLoaded do
            if Mod.Settings.Enabled then
                local count = math.max(0, #Players:GetPlayers() - 1)
                Status:SetDesc(string.format("👁️ %d jogador(es) detectado(s)", count))
            else
                Status:SetDesc("ESP desligado")
            end
            task.wait(1)
        end
    end)

    local Chams = WindowTab:Section({
        Title = "Chams (Highlight)",
        Desc = "Ilumina jogadores através das paredes.",
        Icon = "eye",
        Opened = true,
    })
    Chams:Toggle({
        Flag = "ESPE",
        Title = "Ativar Chams",
        Desc = "Liga a visão de raio-x nos personagens.",
        Icon = "eye",
        Value = Cfg.Enabled == true,
        Callback = function(v)
            Cfg.Enabled = v
            Mod:Toggle(v)
        end,
    })
    Chams:Toggle({
        Flag = "ESPT",
        Title = "Ocultar Aliados",
        Desc = "Não exibe chams no seu próprio time.",
        Icon = "user-round-x",
        Value = Cfg.TeamCheck == true,
        Callback = function(v)
            Cfg.TeamCheck = v
            Mod.Settings.TeamCheck = v
            Mod:Refresh()
        end,
    })
    Chams:Slider({
        Flag = "ESPFill",
        Title = "Transparência do Chams",
        Desc = "0 = Sólido, 1 = Transparente.",
        Step = 0.01,
        Value = { Min = 0, Max = 1, Default = Cfg.FillTransparency or 0.6 },
        Callback = function(v)
            Cfg.FillTransparency = v
            Mod.Settings.FillTransparency = v
            Mod:Refresh()
        end,
    })

    local Extra = WindowTab:Section({
        Title = "Rastreamento Extra",
        Desc = "Indicadores de posição adicionais — funcionam mesmo com o Chams desligado.",
        Icon = "sparkles",
        Opened = false,
    })
    Extra:Toggle({
        Flag = "ESPTracer",
        Title = "Tracers",
        Desc = "Desenha uma linha guia até o alvo.",
        Icon = "route",
        Value = Cfg.Tracers == true,
        Callback = function(v)
            Cfg.Tracers = v
            Mod:ToggleTracers(v)
        end,
    })
    Extra:Toggle({
        Flag = "ESPDist",
        Title = "Distância",
        Desc = "Mostra a distância em metros.",
        Icon = "ruler",
        Value = Cfg.Distance == true,
        Callback = function(v)
            Cfg.Distance = v
            Mod:ToggleDistance(v)
        end,
    })
end

return Tab
