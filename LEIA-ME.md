# Project Jade MMO — Linux

Launcher/app Linux que roda o build **Windows** do Project Jade com **Wine + DXVK**,
em um prefixo próprio (não mexe no `~/.wine` nem nos arquivos do jogo).

> **Importante:** isto **não** é um binário nativo recompilado. O jogo é Unity
> IL2CPP x86-64; o código virou C++ nativo Windows dentro de `GameAssembly.dll`
> e não existe código-fonte para gerar um ELF Linux. O que dá para fazer — e é o
> que este pacote faz — é rodar o executável original com tradução de API
> (Wine) e de gráficos (**DXVK: Direct3D 11 → Vulkan**), integrado ao desktop
> como um app Linux normal.

## AppImage (recomendado)

O arquivo `Project_Jade_MMO-v0.48-x86_64.AppImage` é um pacote único com
**Wine 11.23 + DXVK 3.2 + o jogo v0.48**. Não precisa instalar Wine nem
`libfuse2` no sistema. Na primeira execução ele cria um prefixo próprio em
`~/.local/share/project-jade-appimage/`.

```bash
chmod +x Project_Jade_MMO-v0.48-x86_64.AppImage
./Project_Jade_MMO-v0.48-x86_64.AppImage              # joga
./Project_Jade_MMO-v0.48-x86_64.AppImage --doctor     # diagnóstico
./Project_Jade_MMO-v0.48-x86_64.AppImage update       # atualiza o jogo
./Project_Jade_MMO-v0.48-x86_64.AppImage update --check
```

O AppImage também aceita os mesmos comandos do `jade`:
`play`, `setup`, `doctor`, `update`, `launcher`, `uninstall`, `help`.
Para extrair sem FUSE: `./Project_Jade_MMO-v0.48-x86_64.AppImage --appimage-extract-and-run`.

### Atualizações sem baixar outro AppImage

O comando `update` usa o **canal oficial do jogo**:

1. consulta `https://origin.projectjademmo.com/latest`;
2. baixa o RAR mais novo do Google Drive (o mesmo arquivo que o launcher usa);
3. confere o **SHA-256** publicado pelo servidor;
4. extrai com o 7-Zip embutido para
   `.../prefix/drive_c/Project Jade/Game/<versão>`;
5. registra a versão e faz o `jade play` escolher automaticamente a mais nova
   (a v0.48 embutida continua servindo de fallback).

```bash
jade update            # baixa e instala a versão mais nova
jade update --check    # só mostra se há atualização
jade update --force    # reinstala a versão atual
jade update --prune    # apaga versões antigas depois de atualizar
```

As versões antigas ficam no prefixo para rollback. O download fica em
`~/.local/share/project-jade-appimage/cache/updates/` e é reaproveitado.

O launcher oficial .NET continua opcional: se você já tiver o launcher
instalado, `jade launcher` (ou `JADE_LAUNCHER_DIR=/caminho/current jade launcher`)
abre a interface oficial dentro do prefixo do AppImage. Ele usa o próprio
updater e instala em `C:\Project Jade\Game\game-<hash>`; o `jade play` também
detecta essa instalação e repassa o DXVK para o jogo iniciado por ele.
Testado com o launcher v0.0.28: baixou a v0.48, extraiu e abriu o jogo.
Ele não é necessário para atualizar — o `jade update` nativo é o caminho mais
curto e não depende de .NET.

## Requisitos (instalação manual, sem AppImage)

- `wine` (testado com 11.23) e driver Vulkan funcionando (`vulkaninfo`).
- Opcionais: `gamescope`, `mangohud`, `gamemoderun`.
- O jogo (pasta com `Project Jade MMO.exe`).

## Instalação manual

```bash
cd ~/Downloads/jade-linux
./install.sh
```

Isso cria o prefixo em `~/.local/share/project-jade/prefix`, instala o DXVK
dentro dele, registra o jogo e cria:

- comando `jade` em `~/.local/bin`
- atalho **Project Jade MMO** no menu de aplicativos (categoria Jogos)

Se `~/.local/bin` não estiver no `PATH`, use o caminho completo
`~/.local/bin/jade` ou o atalho do menu.

## Uso

```bash
jade play              # janela sem borda no tamanho da tela (padrão)
jade play --fullscreen # tela cheia real
jade play --windowed   # janela 1280x720
jade play --hud        # mostra FPS/GPU (DXVK HUD)
jade play --game "/caminho/da/pasta"   # força uma instalação
jade play -- -screen-width 1920 -screen-height 1080   # argumentos extras

jade doctor            # Wine, DXVK, GPU e caminho do jogo
jade setup             # (re)cria prefixo, instala DXVK, registra o jogo
jade update            # baixa e instala a versão mais nova do jogo
jade update --check    # só verifica se há atualização
jade update --prune    # atualiza e apaga versões antigas
jade launcher          # abre o launcher oficial .NET, se instalado
jade import-settings   # copia preferências do prefixo ~/.wine
jade uninstall         # remove atalhos (mantém o prefixo)
jade uninstall --purge # remove também prefixo e dados
```

### Goverlay / MangoHud

O overlay usa o **MangoHud** configurado pelo **Goverlay**. O `jade play`
detecta automaticamente `~/.config/MangoHud/MangoHud.conf` e ativa o overlay.
Também dá para forçar:

```bash
jade play --hud                 # liga o MangoHud
jade play --no-hud              # desliga
JADE_HUD=1 jade play            # variável de ambiente
jade play --dxvk-hud            # HUD simples do DXVK (fps/frametimes/gpuload)
```

Para editar o layout, abra o **Goverlay** e salve; o jogo usa o mesmo arquivo.
Se o MangoHud não estiver instalado, o jogo roda sem overlay e avisa no console.

### Variáveis de ambiente

| Variável | Efeito |
|---|---|
| `JADE_FPS=1` | Ativa o unlock de FPS (`jade_unlock_fps.so`, se encontrado) |
| `JADE_LD_PRELOAD=...` | Pré-carrega `.so` seus (som, bot, etc.), separados por `:` |
| `JADE_GAMESCOPE=1` | Roda dentro do gamescope |
| `JADE_HUD=1` | MangoHUD |
| `JADE_GAMEMODE=0` | Desliga o `gamemoderun` |
| `JADE_GAME_DIR=...` | Força a pasta do jogo |
| `JADE_WINEPREFIX=...` | Usa outro prefixo Wine |

Exemplos:

```bash
JADE_FPS=1 jade play
JADE_GAMESCOPE=1 JADE_HUD=1 jade play --fullscreen
```

## Onde ficam as coisas

| Caminho | Conteúdo |
|---|---|
| `~/.local/share/project-jade/prefix` | prefixo Wine (instalação manual) |
| `~/.local/share/project-jade-appimage/prefix` | prefixo Wine (AppImage) |
| `.../prefix/drive_c/Project Jade/Game/<versão>` | versões baixadas pelo `update` |
| `~/.local/share/project-jade-appimage/logs/player.log` | log do Unity |
| `~/.local/share/project-jade-appimage/cache` | shaders e downloads do update |
| `~/.local/share/project-jade-appimage/mods` | seus `.so` opcionais |
| `~/.config/jade/config` | pasta do jogo registrada (manual) |
| `~/.config/jade-appimage/config` | pasta do jogo registrada (AppImage) |

No AppImage, o jogo v0.48 embutido é montado somente-leitura; as versões
baixadas pelo `update` ficam no prefixo gravável e têm prioridade quando são
mais novas.

## Por que DXVK

Por padrão o Wine usa **wined3d**, que traduz Direct3D para OpenGL e costuma
perder desempenho em CPU. Aqui o jogo roda com `-force-d3d11` sobre **DXVK**
(Direct3D 11 → Vulkan), que é o caminho mais rápido em GPU NVIDIA. O
`player.log` confirma `Forcing GfxDevice: Direct3D 11` e o renderer da GPU.

O log mostra também `d3d12: failed to create D3D12 device` — é normal: o build
tenta D3D12 primeiro e cai para D3D11, que é o que queremos.

## Solução de problemas

- **Nada aparece / tela preta** — veja `logs/player.log` e rode `jade play --windowed`.
  Em Wayland/XWayland, testar `JADE_GAMESCOPE=1` costuma resolver foco/fullscreen.
- **Travou na criação do prefixo** — apague `~/.local/share/project-jade/prefix`
  e rode `jade setup` de novo.
- **Quero meu progresso/config antigos** — `jade import-settings` copia
  `HKCU\Software\Project Jade MMO` do prefixo `~/.wine`.
- **Saiu uma versão nova** — `jade update`; confira com `jade update --check`.
  Se o download falhar, o RAR em cache é reutilizado na próxima tentativa.
- **O update baixou mas o jogo antigo abre** — rode `jade doctor`; a linha
  `jogo:` deve apontar para `.../Game/<versão mais nova>`. Use
  `jade play --game .../Game/<versão>` para forçar.

## Mods

- **Som nas skills**: o mod já tem launcher próprio
  (`jade-mod-som/linux/iniciar-jade-com-som.sh`). Para usar junto deste pacote,
  aponte o prefixo: `WINEPREFIX=~/.local/share/project-jade/prefix ./iniciar-jade-com-som.sh`
- **Unlock de FPS**: `JADE_FPS=1 jade play`
- **Bot / render**: são `.so` de injeção x86-64; use via
  `JADE_LD_PRELOAD=/caminho/do/mod.so jade play` (a ordem importa).

## Desinstalar

```bash
./uninstall.sh          # remove atalhos, mantém o prefixo
./uninstall.sh --purge  # remove tudo
```

## Licença / uso

O jogo é de terceiros (Project Jade MMO). Este pacote só automatiza a execução
local do build oficial, como Lutris/Bottles fariam. Não redistribua o jogo.
