============================================================
  The SpongeBob SquarePants Movie (R36S / PortMaster)
============================================================

Versao visual completa (SDL2 + KMSDRM + OpenGL ES 3 + audio
+ controle) de WR3CKINGBALL/tssm-recomp para R36S (ArkOS).

1. COMO INSTALAR NO R36S / muOS / PORTMASTER
-------------------------------------------
Copie o arquivo .sh e a pasta tssm de SpongeBob\ports\ para
o seu cartao SD:

  - ArkOS / R36S / ROCKNIX: ambos na pasta `ports/` (`EASYROMS/ports/`):
      ports/The SpongeBob SquarePants Movie.sh
      ports/tssm/
  - muOS (RG 40XX-H, etc.): o script `.sh` vai em `ROMS/Ports/` e a
    pasta `tssm/` vai em `ports/tssm/` (na raiz do SD1/SD2, ou no mesmo
    diretorio caso preferir):
      ROMS/Ports/The SpongeBob SquarePants Movie.sh
      ports/tssm/

  Estrutura da pasta `tssm/`:
    tssm/
      tssm
      gamedata/
      runtime/nxextract/
      config/
      benchmark_r36s.sh
      README_R36S.txt

Coloque sua imagem do disco GameCube (USA, GGVE78) nos formatos
.iso, .rvz, .gcm, .wia, .gcz ou .ciso dentro de:

  ports/tssm/gamedata/

Na primeira inicializacao (quando `ports/tssm/disc/` ainda nao
existe), o launcher abre a tela grafica do NXExtract, extrai e
valida os arquivos para `ports/tssm/disc/`, remove automaticamente
a imagem original de `gamedata/` para liberar espaco no cartao
e inicia o jogo logo em seguida.

(Opcional: defina `TSSM_KEEP_SOURCE=1` no launcher se quiser
manter a imagem original em `gamedata/` apos a extracao.)

2. CONTROLES E SAIDA
--------------------
- Direcional / Analogico esquerdo: mover
- Analogico direito: camera
- A/B/X/Y, L1/R1 (Z), L2/R2 (L/R), START: controles do GameCube
- SELECT + START (em qualquer ordem): fecha o jogo e volta
  para o EmulationStation.
- 2x SELECT: abre/fecha o menu rapido de opcoes.

3. LOGS E DIAGNOSTICO
---------------------
- Log do launcher, NXExtract e do jogo: ports/tssm/tssm_log.txt
- Se quiser repetir o teste sem tela (headless), rode via SSH:
    bash benchmark_r36s.sh
