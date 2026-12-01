# The SpongeBob SquarePants Movie — PortMaster Port (ARM64 / R36S)

**[English](#english)** | **[Português](#português)**

---

<a id="english"></a>
## English

A native **ARM64 (`aarch64`)** PortMaster port of **The SpongeBob SquarePants Movie** (GameCube), powered by static recompilation (`tssm`) with an OpenGL ES 3.x rendering backend tailored for handheld devices such as the **R36S (RK3326 / Mali-G31)** and other compatible ARM64 PortMaster handhelds.

### Features
- **Native ARM64 Execution:** Recompiled GameCube binary with native C/Rust HLE hooks for core SDK, RenderWare, and audio subsystems.
- **Optimized for RK3326 / Mali-G31:**
  - NEON-accelerated vertex skinning and geometry processing.
  - Persistent on-disk OpenGL ES shader/program binary cache (`pcache`) to prevent compilation stutters.
  - Dedicated asynchronous render thread (`TSSM_SYNC_RENDER=0` by default) and static display-list caching.
  - Stable **25–30 FPS** gameplay and smooth in-game cutscenes at native `640x528` EFB resolution without thermal throttling.
- **Automatic Display Resolution Detection:** The PortMaster launcher automatically detects the device's native screen resolution (with a safe `640x480` fallback) and configures scaling accordingly.
- **Automatic Game Image Extraction (`.iso` / `.rvz`):** No copyrighted game files are included. Simply place your legally obtained `.iso` or `.rvz` dump into `gamedata/`, and the launcher automatically extracts it on first boot with on-screen progress feedback.
- **In-Game Quick Menu (`2x SELECT`):** Press `SELECT` twice in-game to access runtime options and clean exit controls.

### Installation (PortMaster)
1. Download or copy the port release folder into your device's `ports/` directory (e.g., `/roms/ports/tssm/` and `The SpongeBob SquarePants Movie.sh` in `/roms/ports/`).
2. Place your legally dumped GameCube image (`.iso` or `.rvz`) inside:
   ```text
   /roms/ports/tssm/gamedata/
   ```
3. Launch **The SpongeBob SquarePants Movie** from the **Ports** menu on your handheld.
4. On the first launch, wait while the launcher automatically extracts the game data from your image. Subsequent launches will boot directly into the game.

### Controls
| Handheld Input | GameCube Action |
| :--- | :--- |
| **Left Analog / D-Pad** | Move SpongeBob / Patrick |
| **Right Analog** | Camera Control |
| **A / B / X / Y** | Jump, Attack, Action, Bubble Bowl / Special |
| **L1 / R1** | Target / Camera Center / Action Modifiers |
| **START** | Pause Menu |
| **SELECT (x2)** | Open Port Quick Menu |
| **SELECT + START** | Quick Exit to Frontend |

### Environment Variables (Advanced Tuning)
You can customize runtime behavior via environment variables in the launch script if needed:
- `TSSM_PROG_CACHE=1` — Enable/disable on-disk OpenGL ES program binary caching (`1` by default).
- `TSSM_HIGHP_FS=0` — Set to `1` to force `highp` precision in fragment shaders (`0` uses `mediump` for better Mali-G31 throughput).
- `TSSM_SYNC_RENDER=0` — Set to `1` to disable the dedicated render thread and run synchronously.

### Legal Disclaimer
This repository **does not** contain any copyrighted game assets, ROMs, ISOs, or proprietary BIOS files. You must provide your own legally dumped copy of *The SpongeBob SquarePants Movie* for GameCube.

---

<a id="português"></a>
## Português

Port nativo **ARM64 (`aarch64`)** para **PortMaster** de **The SpongeBob SquarePants Movie** (GameCube), baseado em recompilação estática (`tssm`) com backend gráfico OpenGL ES 3.x otimizado para consoles portáteis como o **R36S (RK3326 / Mali-G31)** e outros dispositivos ARM64 compatíveis com PortMaster.

### Recursos
- **Execução Nativa ARM64:** Binário do GameCube recompilado com hooks nativos em C/Rust para o SDK, engine RenderWare e subsistema de áudio.
- **Otimizado para RK3326 / Mali-G31:**
  - *Skinning* de vértices e processamento geométrico acelerados por instruções **NEON**.
  - Cache persistente em disco de shaders/programas OpenGL ES (`pcache`), eliminando engasgos de compilação.
  - Thread dedicada de renderização assíncrona e cache estático de *display lists*.
  - Gameplay estável entre **25 e 30 FPS** e cutscenes in-game fluidas na resolução interna nativa (`640x528`), sem *thermal throttling*.
- **Detecção Automática de Resolução:** O launcher do PortMaster identifica automaticamente a resolução nativa da tela do aparelho (com fallback seguro para `640x480`) e ajusta a escala de vídeo.
- **Extração Automática da Imagem do Jogo (`.iso` / `.rvz`):** Nenhum arquivo comercial do jogo é distribuído neste projeto. Basta colocar sua imagem `.iso` ou `.rvz` na pasta `gamedata/` e o launcher extrai tudo automaticamente na primeira execução, exibindo o progresso na tela.
- **Menu Rápido In-Game (`2x SELECT`):** Pressione `SELECT` duas vezes durante o jogo para abrir o menu de opções do port.

### Instalação (PortMaster)
1. Copie a pasta do port para o diretório `ports/` do seu cartão SD (ex.: `/roms/ports/tssm/` e o script `The SpongeBob SquarePants Movie.sh` em `/roms/ports/`).
2. Coloque sua imagem original do jogo de GameCube (`.iso` ou `.rvz`) dentro da pasta:
   ```text
   /roms/ports/tssm/gamedata/
   ```
3. Inicie **The SpongeBob SquarePants Movie** pela seção **Ports** do seu console.
4. Na primeira inicialização, aguarde a extração automática dos arquivos do jogo. Nas próximas vezes, o jogo abrirá diretamente.

### Controles
| Botão no Portátil | Ação no GameCube |
| :--- | :--- |
| **Analógico Esquerdo / D-Pad** | Movimentar Bob Esponja / Patrick |
| **Analógico Direito** | Controle de Câmera |
| **A / B / X / Y** | Pular, Atacar, Ação, Boliche de Bolhas / Especial |
| **L1 / R1** | Centralizar Câmera / Modificadores de Ação |
| **START** | Menu de Pausa |
| **SELECT (2x)** | Abrir Menu Rápido do Port |
| **SELECT + START** | Sair para o Menu Principal |

### Variáveis de Ambiente (Ajuste Avançado)
Caso queira ajustar o comportamento no script de inicialização:
- `TSSM_PROG_CACHE=1` — Ativa/desativa o cache em disco de shaders OpenGL ES (`1` por padrão).
- `TSSM_HIGHP_FS=0` — Defina como `1` para forçar precisão `highp` nos fragment shaders (`0` usa `mediump` para melhor desempenho na GPU Mali-G31).
- `TSSM_SYNC_RENDER=0` — Defina como `1` para desativar a thread dedicada de renderização.

### Aviso Legal
Este repositório **não contém** arquivos protegidos por direitos autorais, ROMs, ISOs ou BIOS proprietárias. É necessário fornecer sua própria cópia legal de *The SpongeBob SquarePants Movie* para GameCube.