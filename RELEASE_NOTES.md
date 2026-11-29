# DTVPlus Player v0.42.0-dtvplus.1

Primeira release pública do fork do mpv com LCEVC, VVC (H.266) e MPEG-H 3D Audio
para Windows.

Base: mpv `v0.42.0-dev-g33b4c0511` · libplacebo `v7.387.0` · build UCRT64 de 28/11/2026.

## O que tem nesta release

- **VVC / H.266 (`vvc1`)** — decoder nativo do FFmpeg, em CPU.
- **LCEVC (MPEG-5 Part 2)** — filtro `lcevc` via LCEVCdec, aplicado automaticamente
  em conteúdo VVC pelo script `lcevc-auto.lua`.
- **MPEG-H 3D Audio** — 5.1 a 48 kHz via mpeghdec.
- **HDR10 / BT.2020 / PQ preservado** — correção de colorimetria no `vd_lavc.c`,
  porque o decoder VVC deixa o frame como `unspecified` e o mpv caía em BT.709.
- **Instalador NSIS** com ícone, nome e desinstalador próprios.
- **Vulkan opcional** — `LCEVC_VULKAN=1` no build; padrão é CPU.

## Verificado nesta build

Rodado em dois arquivos VVC 1080p HDR10 + MPEG-H 5.1:

```
[lcevc_auto] LCEVC ativo: 1920x1080 -> 3840x2160
[vf] [in] 3840x2160 yuv420p10 bt.2020-ncl/bt.2020/pq/limited/display
AO: 48000Hz 5.1(side) 6ch s32
[vo/gpu-next/d3d11] Selected swapchain color space RGB_FULL_G2084_NONE_P2020
```

Controle negativo em H.264: nenhum filtro aplicado, cor permanece `bt.1886`.

## Limitações conhecidas

- Sem hwaccel para VVC no Windows (o FFmpeg só tem VAAPI). Decode sempre em CPU.
- Pipeline Vulkan do LCEVCdec compila mas dá SEGV em execução — por isso é opt-in.
- MPEG-H funciona em 5.1; stereo e 7.1 falham no decoder.
- Auto-LCEVC restrito a VVC por padrão.
- Sem code signing: o SmartScreen vai avisar de editor desconhecido.

## Aviso de licença

Este build usa `--enable-nonfree` (exigido pelo `libmpeghdec`), então o binário
**não é redistribuível**. Os artefatos aqui são para uso pessoal de quem os baixa;
o código-fonte e os patches ficam no repositório para consulta e build local.

## Créditos

Receita de build e base do ecossistema DTV+: [@limaalef](https://github.com/limaalef)
— [pyDTVTools](https://github.com/limaalef/pyDTVTools) e
[ffmpeg-autobuild-lcevc-mpegh](https://github.com/limaalef/ffmpeg-autobuild-lcevc-mpegh).
Player: [mpv](https://github.com/mpv-player/mpv). Decoders:
[FFmpeg](https://github.com/FFmpeg/FFmpeg), [LCEVCdec](https://github.com/v-novaltd/LCEVCdec),
[mpeghdec](https://github.com/Fraunhofer-IIS/mpeghdec).

Este projeto foi vibecoded — veja a seção correspondente no README.
