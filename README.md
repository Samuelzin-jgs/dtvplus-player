# DTVPlus Player

**Um fork do [mpv](https://github.com/mpv-player/mpv) com LCEVC, VVC (H.266) e MPEG-H 3D Audio, empacotado como instalador para Windows.**

O DTVPlus Player existe para resolver um problema bem específico: tocar arquivos de
captura de TV digital brasileira (o padrão TV 3.0 / DTV+) que usam **VVC** como
codec de vídeo, **LCEVC** como camada de melhoria de resolução e **MPEG-H 3D Audio**
como áudio. Nenhum player pronto no Windows tocava esses três juntos com HDR
correto, então este fork foi construído para fazer exatamente isso.

![Tela idle do DTVPlus Player](docs/screenshot-idle.png)

Versão atual: `DTVPlus Player v0.42.0-dev-g33b4c0511-dirty (mpv)` · libplacebo `v7.387.0`

---

## O que este player faz

| Recurso | Como funciona |
| --- | --- |
| **VVC / H.266 (`vvc1`)** | Decoder nativo `vvc` do FFmpeg, em CPU. O Windows não tem hwaccel para VVC (o FFmpeg só expõe VAAPI, que é Linux), então a decodificação é sempre por software. |
| **LCEVC (MPEG-5 Part 2)** | Via `liblcevc-dec` (LCEVCdec, da V-Nova), exposto pelo FFmpeg como o filtro `lcevc`. Faz o upscale da camada base + enhancement: 1920×1080 → 3840×2160 no nosso caso de teste. |
| **MPEG-H 3D Audio** | Via `libmpeghdec` (mpeghdec, da Fraunhofer). 5.1 a 48 kHz decodificado corretamente, com o layout forçado quando o container não informa canais. |
| **HDR10 / BT.2020 / PQ** | Preservado de ponta a ponta. O decoder VVC deixa a colorimetria do frame como `unspecified`; o fork corrige isso para que o mpv não caia em BT.709 e lave a imagem. |
| **LCEVC automático** | O script `lcevc-auto.lua` detecta conteúdo VVC e liga o filtro sozinho, sem você precisar passar `--vf=lcevc`. |
| **Saída de vídeo** | `gpu-next` com D3D11 por padrão. Vulkan também funciona (`gpu-api=vulkan`). |
| **Tudo o mais do mpv** | Continua sendo mpv: keybindings, OSC, `--script-opts`, legendas, screenshots, playlist, IPC, `mpv.conf`. |

### O que ele **não** faz

- Não decodifica VVC por hardware (limitação do FFmpeg no Windows, não deste fork).
- Não traz a pipeline Vulkan do LCEVCdec ligada (veja [Vulkan](#vulkan-opcional)).
- Não é redistribuível (veja [Licença](#licença-e-aviso-legal)).

---

## Créditos

Este projeto é uma casca em volta do trabalho de outras pessoas. Praticamente toda a
parte difícil é delas:

### [@limaalef](https://github.com/limaalef) — a receita original

Sem o trabalho dele este fork não existiria. A receita de build, as flags de
configure do FFmpeg e a escolha das bibliotecas vêm diretamente de:

- **[limaalef/pyDTVTools](https://github.com/limaalef/pyDTVTools)** — ferramentas em
  Python para o padrão DTV+ / TV 3.0, incluindo a GUI e o empacotamento que definiram
  o que precisava estar no build.
- **[limaalef/ffmpeg-autobuild-lcevc-mpegh](https://github.com/limaalef/ffmpeg-autobuild-lcevc-mpegh)**
  — o build automatizado do FFmpeg com LCEVC e MPEG-H. É a base literal do
  `build-msys2.sh` deste repositório: mesmas flags `--enable-liblcevc-dec` e
  `--enable-libmpeghdec`, mesma lógica de clonar e compilar as dependências.

Se você quer o ecossistema DTV+ completo (ferramentas, GUI, análise de streams), vá
no repositório dele. Este aqui é só o player.

### Projetos upstream

- **[mpv](https://github.com/mpv-player/mpv)** — o player em si. Todo o frontend,
  OSC, scripting em Lua, `gpu-next` e a arquitetura de decode são do time do mpv.
- **[FFmpeg](https://github.com/FFmpeg/FFmpeg)** — demuxers, decoders VVC e MPEG-H,
  e a infraestrutura de filtros onde o `lcevc` foi pendurado.
- **[LCEVCdec](https://github.com/v-novaltd/LCEVCdec)** (V-Nova) — o decoder LCEVC.
- **[mpeghdec](https://github.com/Fraunhofer-IIS/mpeghdec)** (Fraunhofer IIS) — o
  decoder MPEG-H 3D Audio.
- **[libplacebo](https://github.com/haasn/libplacebo)** — o renderizador usado pelo
  `gpu-next`.
- **[MSYS2](https://www.msys2.org/)** / UCRT64 — toolchain e ambiente de build no
  Windows.

### Este repositório

O que é efetivamente novo aqui, e que é o conteúdo deste repo:

- `patches/ffmpeg-lcevc-mpegh.patch` — opção `pipeline` no filtro `lcevc`, guarda
  contra `baseUserData` NULL (que causava SEGV em conteúdo sem LCEVC), teardown
  seguro do filtro e normalização de timestamps no wrapper do `libmpeghdec`.
- `patches/mpv-hdr-color-and-mpegh-layout.patch` — correção de colorimetria HDR no
  `vd_lavc.c` e layout 5.1 padrão para MPEG-H no `ad_lavc.c`.
- `patches/mpv-dvd-menu-still.patch` — correção dos menus de DVD que às vezes abriam
  sem os títulos e a seleção.
- `portable_config/scripts/lcevc-auto.lua` — ativação automática do filtro.
- `linux/mpv.conf` — configuração usada no Linux (NVIDIA, Wayland), com menus de DVD.
- `installer.nsi`, `build-msys2.sh`, ícone e rebranding.

---

## Sobre ser "vibecoded"

Vale ser honesto sobre como isso foi feito: **este projeto foi vibecoded.**

Ou seja: foi construído em conversa com um agente de IA, iterando em cima de erro de
build, SEGV no `gdb`, log de decodificador e screenshot de janela. Não houve
planejamento de arquitetura, não houve revisão de código por pares, não houve
cobertura de testes. O critério de "pronto" foi "o arquivo toca e o log mostra
`bt.2020/pq`".

Isso tem consequências concretas que você deve saber antes de usar:

- **Os patches são pequenos e cirúrgicos, mas não foram revisados por ninguém.** Eles
  resolvem o caso observado; não há garantia de que não quebrem outro caso.
- **A cobertura de teste é de três arquivos.** Um VVC+LCEVC+MPEG-H de 3h29, um de
  57 s e um H.264 comum. Nada além disso foi exercitado.
- **Nada aqui foi auditado para segurança.** É um player local abrindo arquivos
  locais; não trate como componente de servidor.
- **O build usa `--enable-nonfree`.** Veja a licença abaixo — isso não é um detalhe.

O código é fornecido como está, e a seção de créditos acima é séria: a parte que
realmente importa é de outras pessoas.

---

## Instalação

### Opção 1 — instalador (recomendado)

Baixe `dtvplus-player-setup.exe` na página de
[Releases](../../releases) e execute. O instalador:

- instala em `%LOCALAPPDATA%\DTVPlus Player` (ou no diretório que você escolher);
- registra atalho no menu Iniciar e desinstalador;
- usa o ícone do DTVPlus no executável, no instalador e no desinstalador;
- já vem com `portable_config\` (o script `lcevc-auto.lua` e o `mpv.conf`).

### Opção 2 — portátil

Descompacte a pasta `dist` em qualquer lugar e rode `dtvplus.exe` **de dentro dela**.
O executável precisa das DLLs que estão ao lado; mover só o `.exe` não funciona.

```
dist\
  dtvplus.exe        <- o player
  dtvplus.com        <- wrapper de console (para logs e --version)
  *.dll              <- ~70 DLLs (FFmpeg, LCEVCdec, mpeghdec, libplacebo...)
  portable_config\
    mpv.conf
    scripts\lcevc-auto.lua
```

---

## Uso

O uso normal é arrastar o arquivo para a janela, ou:

```bash
dtvplus.exe "E:\Videos\capture_20261128_161342.mp4"
```

Com log no console (útil para conferir se LCEVC e HDR entraram):

```bash
dtvplus.com --msg-level=all=v "video.mp4"
```

O que procurar no log:

```
[lcevc_auto] LCEVC ativo: 1920x1080 -> 3840x2160
[vf] [in] 3840x2160 yuv420p10 bt.2020-ncl/bt.2020/pq/limited/display
AO: [wasapi] 48000Hz 5.1(side) 6ch
[vo/gpu-next/d3d11] Selected swapchain color space RGB_FULL_G2084_NONE_P2020
```

Essas quatro linhas juntas significam: LCEVC aplicado, resolução dobrada,
colorimetria HDR preservada, áudio 5.1 e swapchain em HDR10.

### Opções do script de LCEVC

```bash
# desligar a ativação automática
dtvplus.exe --script-opts=lcevc-auto-enabled=no "video.mp4"

# escolher a pipeline (cpu é o padrão e o único estável)
dtvplus.exe --script-opts=lcevc-auto-pipeline=cpu "video.mp4"

# ampliar para outros codecs (por padrão só vvc)
dtvplus.exe --script-opts=lcevc-auto-codecs=vvc,hevc,h264,av1 "video.mp4"
```

Por padrão o script só age em VVC. Isso é deliberado: o filtro `lcevc` quebrava em
conteúdo sem LCEVC por causa de um `baseUserData` NULL, e mesmo com a guarda o
caminho não foi validado em H.264/HEVC.

---

## Compilando

Requisitos: Windows, [MSYS2](https://www.msys2.org/) com o ambiente **UCRT64**,
`git`, `meson`, `ninja`, `nasm`, `makensis` (NSIS).

```bash
bash build-msys2.sh
```

Saídas:

- `fork-build/dist/` — `dtvplus.exe`, `dtvplus.com`, DLLs e `portable_config/`
- `fork-build/dtvplus-player-setup.exe` — o instalador NSIS

Variáveis de ambiente reconhecidas:

| Variável | Padrão | Para que serve |
| --- | --- | --- |
| `FFMPEG_REF` | branch padrão | Ref do FFmpeg a compilar |
| `LCEVC_REF` | branch padrão | Ref do LCEVCdec |
| `MPEGH_REF` | branch padrão | Ref do mpeghdec |
| `BUILD_DIR` | `fork-build` | Onde ficam fontes, prefixo e saída |
| `JOBS` | núcleos da máquina | Paralelismo do `make` |
| `LCEVC_VULKAN` | desligado | `1` compila a pipeline Vulkan do LCEVCdec |

O script clona o FFmpeg, aplica `patches/*.patch` com `git apply`, compila e instala
as dependências em `fork-build/prefix`, compila o mpv com `meson`, renomeia o
binário para `dtvplus` e chama o `makensis`.

### Vulkan (opcional)

Manter o Vulkan **opcional** é uma decisão de projeto, não um esquecimento.

`LCEVC_VULKAN=1` compila a pipeline Vulkan do LCEVCdec. Ela **compila** no Windows
(exige `-lvulkan-1` no `.pc` e remover `glfw3`), mas **quebra em execução** com SEGV,
inclusive quando você pede `pipeline=cpu` — a biblioteca inteira fica instável. Por
isso o padrão é CPU e a flag é opt-in, só para experimentação.

O Vulkan do *video output* do mpv é outra coisa e funciona normalmente:

```
vo=gpu-next
gpu-api=vulkan
```

---

## Patches

### `patches/ffmpeg-lcevc-mpegh.patch`

- **Opção `pipeline` no filtro `lcevc`** — permite escolher `cpu` ou `vulkan` em
  runtime em vez de fixar no build.
- **Guarda contra `baseUserData` NULL** — o filtro chamava `av_frame_copy_props` com
  um frame base inexistente em conteúdo sem camada de melhoria, o que dava SEGV.
  Agora o filtro se remove sozinho quando não há LCEVC.
- **Teardown seguro** — checa `lcevc->decoder.hdl` antes de destruir o handle
  (`LCEVC_DecoderHandle` é um struct com campo `hdl`, não um ponteiro).
- **Normalização de PTS no wrapper `libmpeghdec`** — o `mpeghdecoder` trabalha com
  timestamps `uint64` e o primeiro PTS negativo (ex.: `-864`) corrompia a fila
  interna. Os PTS agora são deslocados para começar em zero e mantidos monotônicos,
  com drain no fim do stream.
- **Colorimetria preservada** — o `vf_lcevc` sobrescrevia os campos de cor com os
  valores `Unknown`/`0` do LCEVCdec e lavava a imagem; agora mantém a cor de entrada
  quando o descritor não traz valor.

### `patches/mpv-hdr-color-and-mpegh-layout.patch`

- **`video/decode/vd_lavc.c`** — o decoder VVC deixa a colorimetria do frame como
  `unspecified`; `bt.2020`/`pq` só existem no `avctx`. O mpv então assumia BT.709 e a
  imagem saía lavada. O patch preenche `ctx->pic` a partir do `avctx` e, se ainda
  faltar, do `lav_codecpar` do container.
- **`audio/decode/ad_lavc.c`** — quando o container reporta 0 canais para MPEG-H, o
  mpv resolvia o layout padrão para *stereo*, e o decoder falhava com
  `MPEGH_DEC_BUFFER_ERROR`. O patch força 5.1, que é o que funciona (stereo e 7.1
  falham).

### `patches/mpv-dvd-menu-still.patch`

Aplique na árvore do mpv, junto com o patch acima. Testado no Linux sobre o mpv 0.42.0.

- **`player/discnav.c`** — se o menu só era selecionado depois que a leitura do disco já
  tinha parado no quadro fixo, a imagem dos botões nunca era reenviada. O patch pede o
  reenvio ao selecionar.
- **`player/sub.c`** — redesenha a tela quando a imagem dos botões chega depois do quadro
  fixo.

---

## Menus de DVD

O mpv 0.42 já tem menus de DVD, mas desligados. Para abrir direto no menu, compile com
`-Ddvdnav=enabled` (exige `libdvdnav`) e ponha no `mpv.conf`:

```
disc-menu=yes
```

Abra a pasta do DVD, o `VIDEO_TS.IFO` ou o `.iso`. No menu: mouse ou setas escolhem,
clique ou Enter abre, `Ctrl+m` volta ao menu durante o vídeo. A tecla `v` esconde as
legendas e, junto, os botões do menu.

O `build-msys2.sh` ainda não inclui `libdvdnav`, então o build de Windows não abre DVDs.

---

## Prints em 4K HDR

Com o `linux/mpv.conf`, a tecla `s` em um vídeo HDR salva um AVIF em BT.2020/PQ, 10 bits, na
resolução já ampliada pelo LCEVC (3840×2160). Vídeo SDR continua em JPG. Só funciona se o
FFmpeg tiver um codificador AV1 (`--enable-libaom`), que o `build-msys2.sh` ainda não inclui.

---

## Verificando o build

```bash
dtvplus.com --no-config --version
dtvplus.com --vd=help | grep vvc
dtvplus.com --ad=help | grep mpegh
```

Esperado: `DTVPlus Player v0.42.0-dev-... (mpv)`, `vvc` na lista de decoders de vídeo
e `mpegh` na de áudio.

---

## Limitações conhecidas

- **Sem hwaccel para VVC no Windows.** O FFmpeg só tem VAAPI para VVC. Decode é
  sempre CPU, e um 1080p60 com LCEVC para 4K usa bastante CPU.
- **Pipeline Vulkan do LCEVC instável** (SEGV). Ver [Vulkan](#vulkan-opcional).
- **Auto-LCEVC restrito a VVC** por padrão. Ampliar é possível, mas não validado.
- **MPEG-H só em 5.1.** Stereo e 7.1 falham no decoder.
- **Testado com três arquivos.** VVC 1080p HDR10 + MPEG-H 5.1 (um de 3h29 e um de
  57 s) e um H.264 comum como controle negativo.
- **Sem code signing.** O Windows SmartScreen vai avisar que o instalador é de
  editor desconhecido.

---

## Licença e aviso legal

O mpv é licenciado sob GPLv2+ (ou LGPLv2.1+ dependendo das opções de build) e o
FFmpeg sob LGPLv2.1+/GPL. **Este build usa `--enable-nonfree`**, exigido pelo
`libmpeghdec`, o que torna o binário resultante **não redistribuível** nos termos das
licenças do FFmpeg e do mpv.

Consequência prática: o código-fonte e os patches deste repositório são publicados
para consulta e para quem quiser compilar na própria máquina. **O binário compilado
não deve ser redistribuído.** Se você baixou um instalador pronto, ele foi gerado
localmente por quem o publicou, para uso pessoal, e não acompanha garantia de licença
para redistribuição.

Componentes com licenças próprias embutidos no binário: LCEVCdec (V-Nova), mpeghdec
(Fraunhofer IIS), x264/x265 (GPL), libplacebo (LGPL).

Este projeto não é afiliado ao mpv, ao FFmpeg, à V-Nova, à Fraunhofer ou ao
@limaalef. "DTVPlus Player" é só o nome deste fork.

---

## Agradecimentos

A [@limaalef](https://github.com/limaalef) pela receita de build e pelo pyDTVTools,
sem os quais nada disso existiria. Ao time do mpv e ao time do FFmpeg, que fizeram
99% do trabalho. À V-Nova pelo LCEVCdec e à Fraunhofer pelo mpeghdec.
