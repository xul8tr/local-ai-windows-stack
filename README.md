# Local AI on Windows

This repository provides a native Windows local-AI stack in `C:\AI`. It includes Goose Desktop 1.64.0, `llama-swap`, Basalt for `.basalt` models, `llama-server` for `.gguf` models, local voice, and optional tools.

The stack uses no Docker, WSL 2, or browser-based chat. Goose connects directly to `llama-swap` at `http://127.0.0.1:8085`, which starts the requested model and unloads the previous model from VRAM.

## Quick Start

Requirements:

- Windows 11
- Python 3.11 or newer
- Node.js LTS
- A current GPU driver
- Git and a .NET SDK are optional, for building `.exe` files

Installation:

1. Download or clone the repository.
2. Extract it outside OneDrive and outside directories containing non-ASCII characters or spaces. `C:\Temp\local-ai` is suitable.
3. Run `Install.bat`.
4. Choose the recommended preset or select optional modules.
5. Download a model when prompted, or run the model downloader later.

PowerShell installation:

```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1
```

Useful presets:

```powershell
Install.bat -Preset Base
Install.bat -Preset Recommended
Install.bat -Preset Full
```

## Starting and Stopping

- `C:\AI\Start-AI.bat` refreshes the model list, starts `llama-swap`, and opens Goose Desktop.
- `C:\AI\Stop-AI.bat` stops Goose, voice services, model engines, and optional modules.
- `C:\AI\Refresh-Models.bat` rebuilds the model list.

Ports used by the stack include `8085`, `18765`, `8088`–`8091`, and `8188`. Allow private-network access if Windows Firewall prompts.

## Hardware

Tested on Windows 11. 32 GB of RAM and 60 GB of free disk space are recommended.

| Hardware | Supported setup |
|---|---|
| NVIDIA RTX 50xx | All engines, including Basalt `.basalt` models |
| NVIDIA RTX 30/40 | Basalt is unsupported; use `llama-server` with `.gguf` |
| AMD Radeon | Use `llama-server` with the Vulkan build and `.gguf` |
| Intel/AMD integrated graphics | Use Vulkan `llama-server` with `.gguf` |
| Windows on Arm / NVIDIA N1X | Basalt provides an official `windows-arm64` build |

Basalt vision is enabled by `--vision dynamic`. Install FFmpeg 9.1 libraries are copied to `C:\AI\Engines\Basalt\bin\`. Select a Qwen4 model and attach an image or video to the Goose chat to use vision.

## AMD

The installer uses the NVIDIA CUDA build of llama.cpp. AMD Radeon users should replace `C:\AI\Engines\llama-server\` with the Vulkan build from the [llama.cpp releases](https://github.com/ggml-org/llama.cpp/releases).

Download `llama-bXXXXX-bin-win-vulkan-x64.zip`, extract it over `C:\AI\Engines\llama-server\`, then run `Refresh-Models.bat`.

## Models

List the verified model catalog:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\download-model.ps1 -List
```

Download a model by catalog name:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\download-model.ps1 -Model qwen4
```

Files:

- `.basalt` models are stored in `C:\AI\Models\Basalt`.
- `.gguf` models are stored in `C:\AI\Models\GGUF`.
- Vision models use the `mmproj` file placed beside the GGUF model.
- Downloads use aria2 when available and curl with resume support otherwise.

To install a custom model:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\download-model.ps1 -Repo author/repository -File model.gguf
```

## Optional Modules

| Module | Description | Disk space | Port | Flag |
|---|---|---:|---:|---|
| Base | llama-swap, Basalt, llama-server, Goose, voice bridge, skills | ~3–5 GB | 8085, 18765 | none |
| ComfyUI + Flux.1 Schnell | Local image generation | ~20–25 GB | 8188 | `-WithComfyUI` |
| KOMPAS-3D | Experimental KOMPAS MCP integration | ~0.3 GB | 8088 | `-WithKompas` |
| Voice Bot | Discord, VB-Cable, and Soundpad conversation bot | ~1.5 GB | 8089 | `-WithVoiceBot` |
| PC Voice Control | Voice control for applications and Windows | ~1.5 GB | 8090 | `-WithPCVoiceControl` |
| Google Colab | Google Colab notebook integration | ~0.5 GB | 8091 | `-WithColabMCP` |

Optional modules can be added later by rerunning `Install.bat` with the corresponding flag.

## Goose Desktop

The installer applies a patch to Goose Desktop 1.64.0. The patch adds:

- A floating Live Voice panel
- Microphone and assistant speech controls
- Automatic push-to-talk or voice-activity detection
- Model status and VRAM/RAM information
- A llama-swap panel
- Handoff and unload-LLM controls

The patch scripts remain in `files\Goose\scripts`. The repository does not contain a pre-patched `app.asar`.

## Troubleshooting

- **Goose cannot see a model:** Run `Refresh-Models.bat` and check `http://localhost:8085/ui/`.
- **Goose does not start:** Verify that the 1.64.0 patch completed successfully and rerun `Install.bat`.
- **Live Voice does not respond:** Check `http://127.0.0.1:18765/health` and `C:\AI\goose-voice\live_bridge.log`.
- **Context window error:** Start a new chat or reduce the context limit.
- **Port already in use:** Run `Stop-AI.bat`, then `Start-AI.bat`.
- **A model is slow:** Close GPU-intensive applications or choose a smaller model.
