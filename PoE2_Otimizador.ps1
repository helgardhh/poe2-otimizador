<#
    PoE2 Otimizador - deixa o PC mais leve para jogar Path of Exile 2
    -----------------------------------------------------------------
    O que faz (tudo fora do jogo, sem injetar nada nem ler memoria):
      1. Plano de energia de alto desempenho (e volta ao original depois)
      2. Fecha apps em segundo plano que pesam (lista editavel abaixo)
      3. Limpa o cache de shaders do PoE2 (corrige travadas/stutter)
      4. Limpa arquivos temporarios do Windows
      5. Ajusta o poe2_production_Config.ini (com backup automatico)
      6. Monitor: coloca o jogo em prioridade Alta quando ele abrir
      7. Restaura tudo (config original + plano de energia)

    Como usar: clique duas vezes em "Iniciar_Otimizador.bat"
    (ou: botao direito neste arquivo > Executar com o PowerShell)
#>

# ===================== CONFIGURACOES EDITAVEIS =====================

# Programas que podem ser fechados para liberar CPU/RAM (sem .exe).
# Remova da lista o que voce NAO quer que seja fechado (ex.: Discord).
$AppsPesados = @(
    'OneDrive', 'Teams', 'ms-teams', 'Spotify', 'EpicGamesLauncher',
    'EADesktop', 'Battle.net', 'GalaxyClient', 'Cortana',
    'YourPhone', 'PhoneExperienceHost', 'msedge', 'chrome', 'opera', 'firefox'
)

# Ajustes no poe2_production_Config.ini.
# So sao alterados se a chave JA existir no arquivo (nada e inventado).
$AjustesConfig = [ordered]@{
    'vsync'        = 'false'   # menos input lag (use limite de FPS no jogo)
    'screen_shake' = 'false'   # tela mais limpa nas lutas
    'hdr'          = 'false'   # HDR custa desempenho
}

# ===================================================================

$ErrorActionPreference = 'Continue'
$Host.UI.RawUI.WindowTitle = 'PoE2 Otimizador'

# --- Pede permissao de administrador (necessario p/ energia e prioridade) ---
$principal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Host 'Pedindo permissao de administrador...' -ForegroundColor Yellow
    Start-Process powershell.exe -Verb RunAs -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`""
    exit
}

$Docs        = [Environment]::GetFolderPath('MyDocuments')
$PastaJogo   = Join-Path $Docs 'My Games\Path of Exile 2'
$ConfigFile  = Join-Path $PastaJogo 'poe2_production_Config.ini'
$PastaBackup = Join-Path $PastaJogo 'otimizador_backups'
$PastaAppData = Join-Path $env:APPDATA 'Path of Exile 2'
$EstadoFile  = Join-Path $PastaBackup 'estado.txt'
$PadraoJogo  = 'PathOfExile*'

function Escrever($texto, $cor = 'Gray') { Write-Host $texto -ForegroundColor $cor }

function Jogo-Aberto {
    return [bool](Get-Process -Name $PadraoJogo -ErrorAction SilentlyContinue)
}

function Confirmar($pergunta) {
    $r = Read-Host "$pergunta (s/n)"
    return $r -match '^[sS]'
}

# ---------------- 1. Plano de energia ----------------
function Ativar-AltoDesempenho {
    $atual = (powercfg /getactivescheme) -replace '.*GUID:\s*([a-f0-9\-]+).*', '$1'
    if (-not (Test-Path $PastaBackup)) { New-Item -ItemType Directory -Path $PastaBackup | Out-Null }
    if (-not (Test-Path $EstadoFile)) { Set-Content -Path $EstadoFile -Value $atual.Trim() }

    # Tenta "Desempenho Maximo" (Ultimate); se nao der, usa "Alto Desempenho"
    $ultimate = 'e9a42b02-d5df-448d-aa00-03f14749eb61'
    $alto     = '8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c'
    $lista = powercfg /list | Out-String
    if ($lista -notmatch $ultimate) { powercfg -duplicatescheme $ultimate 2>$null | Out-Null }
    $lista = powercfg /list | Out-String
    $m = [regex]::Match($lista, '([a-f0-9\-]{36})\s+\((Desempenho M|Ultimate Performance|Desempenho m)')
    if ($m.Success) {
        powercfg /setactive $m.Groups[1].Value
        Escrever '[OK] Plano "Desempenho Maximo" ativado.' Green
    } else {
        powercfg /setactive $alto 2>$null
        if ($LASTEXITCODE -eq 0) { Escrever '[OK] Plano "Alto Desempenho" ativado.' Green }
        else { Escrever '[!] Nao foi possivel trocar o plano de energia.' Yellow }
    }
}

# ---------------- 2. Fechar apps pesados ----------------
function Fechar-AppsPesados {
    $abertos = Get-Process -Name $AppsPesados -ErrorAction SilentlyContinue |
               Group-Object Name | ForEach-Object { $_.Name }
    if (-not $abertos) { Escrever 'Nenhum app da lista esta aberto.' Green; return }

    Escrever "Abertos agora: $($abertos -join ', ')" Cyan
    Escrever 'ATENCAO: trabalho nao salvo nesses programas sera perdido.' Yellow
    if (-not (Confirmar 'Fechar esses programas?')) { return }
    foreach ($nome in $abertos) {
        Stop-Process -Name $nome -Force -ErrorAction SilentlyContinue
        Escrever "  fechado: $nome"
    }
    [System.GC]::Collect()
    Escrever '[OK] Apps fechados.' Green
}

# ---------------- 3. Cache de shaders ----------------
function Limpar-ShaderCache {
    if (Jogo-Aberto) { Escrever '[!] Feche o PoE2 antes de limpar o cache.' Yellow; return }
    if (-not (Test-Path $PastaAppData)) { Escrever "[!] Pasta nao encontrada: $PastaAppData" Yellow; return }

    $pastas = Get-ChildItem -Path $PastaAppData -Directory -ErrorAction SilentlyContinue |
              Where-Object { $_.Name -like 'ShaderCache*' }
    if (-not $pastas) { Escrever 'Nenhum cache de shader encontrado.' Green; return }

    $mb = [math]::Round((($pastas | Get-ChildItem -Recurse -File -ErrorAction SilentlyContinue |
           Measure-Object Length -Sum).Sum) / 1MB, 1)
    Escrever "Cache encontrado: $($pastas.Name -join ', ') ($mb MB)" Cyan
    Escrever 'O jogo vai recompilar os shaders na proxima abertura (1o carregamento mais lento).'
    if (-not (Confirmar 'Apagar o cache de shaders?')) { return }
    $pastas | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
    Escrever '[OK] Cache de shaders limpo.' Green
}

# ---------------- 4. Temporarios do Windows ----------------
function Limpar-Temp {
    $alvos = @($env:TEMP, "$env:WINDIR\Temp")
    $antes = 0
    foreach ($a in $alvos) {
        $antes += (Get-ChildItem $a -Recurse -File -Force -ErrorAction SilentlyContinue |
                   Measure-Object Length -Sum).Sum
    }
    Escrever ("Temporarios: {0:N0} MB" -f ($antes / 1MB)) Cyan
    if (-not (Confirmar 'Apagar arquivos temporarios? (arquivos em uso sao ignorados)')) { return }
    foreach ($a in $alvos) {
        Get-ChildItem $a -Force -ErrorAction SilentlyContinue |
            Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
    }
    Escrever '[OK] Temporarios limpos.' Green
}

# ---------------- 5. Config do jogo ----------------
function Ajustar-Config {
    if (Jogo-Aberto) { Escrever '[!] Feche o PoE2 antes (o jogo sobrescreve o arquivo ao sair).' Yellow; return }
    if (-not (Test-Path $ConfigFile)) { Escrever "[!] Config nao encontrado: $ConfigFile`n    Abra o jogo uma vez para ele ser criado." Yellow; return }

    if (-not (Test-Path $PastaBackup)) { New-Item -ItemType Directory -Path $PastaBackup | Out-Null }
    $backup = Join-Path $PastaBackup ("config_{0}.ini" -f (Get-Date -Format 'yyyyMMdd_HHmmss'))
    Copy-Item $ConfigFile $backup
    Escrever "Backup salvo em: $backup" DarkGray

    $linhas = Get-Content $ConfigFile -Encoding UTF8
    $alterou = 0
    for ($i = 0; $i -lt $linhas.Count; $i++) {
        foreach ($chave in $AjustesConfig.Keys) {
            if ($linhas[$i] -match "^\s*$([regex]::Escape($chave))\s*=(.*)$") {
                $antigo = $Matches[1].Trim()
                $novo = $AjustesConfig[$chave]
                if ($antigo -ne $novo) {
                    $linhas[$i] = "$chave=$novo"
                    Escrever "  $chave : $antigo -> $novo"
                    $alterou++
                }
            }
        }
    }
    if ($alterou -gt 0) {
        [IO.File]::WriteAllLines($ConfigFile, $linhas, (New-Object Text.UTF8Encoding($false)))
        Escrever "[OK] $alterou ajuste(s) aplicado(s)." Green
    } else {
        Escrever 'Nada para mudar (ja otimizado ou chaves ausentes).' Green
    }

    Escrever "`nDicas no menu de Graficos do jogo:" Cyan
    Escrever '  - Limite de FPS = taxa do seu monitor (ex.: 60/144)'
    Escrever '  - Sombras e Iluminacao Global no baixo / desligado'
    Escrever '  - Resolucao dinamica ligada; upscaling (FSR/DLSS/XeSS) em Qualidade'
    Escrever '  - Renderizador: teste Vulkan e DX12 e fique com o que travar menos'
}

function Mostrar-Config {
    if (-not (Test-Path $ConfigFile)) { Escrever '[!] Config nao encontrado.' Yellow; return }
    $dentro = $false
    foreach ($l in Get-Content $ConfigFile -Encoding UTF8) {
        if ($l -match '^\[') { $dentro = ($l -match '^\[DISPLAY\]') }
        if ($dentro) { Escrever $l }
    }
}

# ---------------- 6. Monitor de prioridade ----------------
function Monitorar-Jogo {
    Escrever 'Aguardando o PoE2 abrir... (Ctrl+C para parar)' Cyan
    $tratados = @{}
    try {
        while ($true) {
            foreach ($p in Get-Process -Name $PadraoJogo -ErrorAction SilentlyContinue) {
                if (-not $tratados.ContainsKey($p.Id)) {
                    try {
                        $p.PriorityClass = 'High'
                        Escrever ("[OK] {0} (PID {1}) em prioridade Alta." -f $p.Name, $p.Id) Green
                    } catch { Escrever "[!] Falha ao ajustar $($p.Name): $_" Yellow }
                    $tratados[$p.Id] = $true
                }
            }
            Start-Sleep -Seconds 3
        }
    } finally { Escrever 'Monitor encerrado.' DarkGray }
}

# ---------------- 7. Restaurar ----------------
function Restaurar-Tudo {
    if (Test-Path $EstadoFile) {
        $guid = (Get-Content $EstadoFile).Trim()
        powercfg /setactive $guid
        Remove-Item $EstadoFile -Force
        Escrever '[OK] Plano de energia original restaurado.' Green
    } else { Escrever 'Plano de energia: nada para restaurar.' }

    $primeiro = Get-ChildItem $PastaBackup -Filter 'config_*.ini' -ErrorAction SilentlyContinue |
                Sort-Object Name | Select-Object -First 1
    if ($primeiro) {
        if (Jogo-Aberto) { Escrever '[!] Feche o PoE2 para restaurar o config.' Yellow; return }
        if (Confirmar "Restaurar o config original ($($primeiro.Name))?") {
            Copy-Item $primeiro.FullName $ConfigFile -Force
            Escrever '[OK] Config original restaurado.' Green
        }
    } else { Escrever 'Config: nenhum backup encontrado.' }
}

# ---------------- Menu ----------------
while ($true) {
    Clear-Host
    Escrever '=========================================' DarkYellow
    Escrever '        PoE2 OTIMIZADOR  -  v1.0' Yellow
    Escrever '=========================================' DarkYellow
    $status = if (Jogo-Aberto) { 'ABERTO' } else { 'fechado' }
    Escrever "  Jogo: $status`n"
    Escrever '  [1] OTIMIZACAO COMPLETA (2 a 5 + energia)' Green
    Escrever '  [2] Plano de energia alto desempenho'
    Escrever '  [3] Fechar apps pesados'
    Escrever '  [4] Limpar cache de shaders do PoE2'
    Escrever '  [5] Limpar temporarios do Windows'
    Escrever '  [6] Ajustar config do jogo (com backup)'
    Escrever '  [7] Ver configuracoes de video atuais'
    Escrever '  [8] Monitor: prioridade Alta ao abrir o jogo'
    Escrever '  [9] Restaurar tudo'
    Escrever "  [0] Sair`n"

    switch (Read-Host 'Escolha') {
        '1' { Ativar-AltoDesempenho; Fechar-AppsPesados; Limpar-ShaderCache; Limpar-Temp; Ajustar-Config
              if (Confirmar "`nIniciar o monitor de prioridade agora?") { Monitorar-Jogo } }
        '2' { Ativar-AltoDesempenho }
        '3' { Fechar-AppsPesados }
        '4' { Limpar-ShaderCache }
        '5' { Limpar-Temp }
        '6' { Ajustar-Config }
        '7' { Mostrar-Config }
        '8' { Monitorar-Jogo }
        '9' { Restaurar-Tudo }
        '0' { exit }
        default { Escrever 'Opcao invalida.' Red }
    }
    Read-Host "`nPressione Enter para voltar ao menu" | Out-Null
}
