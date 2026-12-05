# PoE2 Otimizador

Script em PowerShell para Windows que deixa o PC mais leve para jogar **Path of Exile 2**.

> Funciona **apenas fora do jogo**: não lê memória, não injeta código e não automatiza nenhuma ação dentro do jogo. Ele só ajusta o Windows e o arquivo de configuração que o próprio jogo cria.

## Funcionalidades

| # | Opção | O que faz |
|---|-------|-----------|
| 1 | Otimização completa | Executa as opções 2 a 6 em sequência |
| 2 | Plano de energia | Ativa "Desempenho Máximo" (ou "Alto Desempenho") e guarda o plano anterior |
| 3 | Fechar apps pesados | Fecha OneDrive, Teams, Spotify, launchers etc. (pergunta antes) |
| 4 | Cache de shaders | Apaga o `ShaderCache*` do PoE2 (corrige travadas/stutter) |
| 5 | Temporários | Limpa `%TEMP%` e `C:\Windows\Temp` |
| 6 | Config do jogo | Ajusta `poe2_production_Config.ini` com backup automático |
| 7 | Ver config | Mostra a seção `[DISPLAY]` atual |
| 8 | Monitor | Coloca o jogo em prioridade **Alta** assim que ele abre |
| 9 | Restaurar | Volta o plano de energia e o config originais |

## Como usar

1. Baixe o repositório (**Code → Download ZIP**) e extraia.
2. Clique duas vezes em **`Iniciar_Otimizador.bat`**.
3. Aceite o pedido de administrador e escolha uma opção no menu.

Requisitos: Windows 10/11 e PowerShell 5.1 (já vem no Windows).

## Personalização

No topo de `PoE2_Otimizador.ps1`:

- **`$AppsPesados`**: lista de programas que podem ser fechados. Remova o que você usa enquanto joga (ex.: `Discord`, seu navegador).
- **`$AjustesConfig`**: chaves do `poe2_production_Config.ini` a alterar. Só são modificadas se já existirem no arquivo.

## Arquivos usados

- Config: `Documentos\My Games\Path of Exile 2\poe2_production_Config.ini`
- Backups: `Documentos\My Games\Path of Exile 2\otimizador_backups\`
- Shaders: `%APPDATA%\Path of Exile 2\ShaderCache*`

## Dicas extras (menu de gráficos do jogo)

- Limite de FPS igual à taxa do monitor
- Sombras e Iluminação Global no baixo / desligado
- Resolução dinâmica ligada; FSR/DLSS/XeSS em Qualidade
- Teste Vulkan e DX12 e fique com o que travar menos

## Aviso

Projeto independente, sem ligação com a Grinding Gear Games. Use por sua conta e risco; a opção **Restaurar** desfaz as mudanças de energia e de configuração.

## Licença

[MIT](LICENSE)
