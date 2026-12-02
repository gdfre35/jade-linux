# Project Jade MMO — Linux (Wine + DXVK)

Pacote Linux para rodar o build oficial Windows do **Project Jade MMO** com
Wine + DXVK, em um prefixo isolado, sem instalar nada no sistema.

- **AppImage completo:** `Project_Jade_MMO-v0.48-x86_64.AppImage` (jogo embutido).
- **AppImage leve:** `Project_Jade_MMO-launcher-v0.48-x86_64.AppImage` (baixa o
  jogo na primeira atualização).
- **Update nativo:** `jade update` usa o canal oficial
  (`origin.projectjademmo.com/latest` + Google Drive), confere SHA-256 e instala
  a versão nova dentro do prefixo — sem precisar baixar outro AppImage.
- **Goverlay/MangoHud:** detectado automaticamente; use `jade play --hud`.

Leia **[LEIA-ME.md](LEIA-ME.md)** para instruções completas, variáveis de
ambiente e solução de problemas.

## Build

```bash
# AppImage completo (precisa de uma pasta do jogo)
JADE_GAME_DIR="$HOME/Músicas/v0.48" ./appimage/build-appimage.sh

# AppImage leve (só launcher + updater; baixa o jogo no primeiro uso)
JADE_SKIP_GAME=1 VERSION=v0.48 ./appimage/build-appimage.sh
```

O script baixa Wine portátil, DXVK, 7-Zip e curl estático na primeira execução.
Os binários e AppImages gerados não são versionados (veja `.gitignore`).

## Licença / uso

O jogo é de terceiros (Project Jade MMO). Este projeto só automatiza a execução
local do build oficial, como Lutris/Bottles fariam. Não redistribua os arquivos
do jogo sem autorização.
