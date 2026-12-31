# Aherin Local AI

Turn a Windows gaming PC into a private AI workstation. The installer looks at your graphics card and memory, recommends a model that suits them, and sets everything up. Your prompts and files stay on your PC.

![The installer scanning a PC and recommending a model](docs/preview.png)

*A `-CheckOnly` preview for a simulated PC with an 8 GB card and 16 GB of memory.*

## Install

You need Windows 10 (1809) or 11, 64-bit, and room for the model (1 to 32 GB).

1. Download this project (**Code → Download ZIP**) and unpack it.
2. Double-click **Install-AherinLocalAI.cmd**.
3. Press Enter to take the recommended model, or type a number for another. Nothing changes until you say yes.
4. When it finishes, open **Aherin Local AI** on your desktop.

To see what it would do without changing anything, open PowerShell in the folder and run:

```powershell
powershell -ExecutionPolicy Bypass -File .\Install-AherinLocalAI.ps1 -CheckOnly
```

> [!WARNING]
> The Pi agent can run commands and change files without asking first. The shortcut opens it in `AherinAI` in your user folder. That is a starting place, not a wall: it can reach your other files too.

## What you get

| Part | What it does |
| --- | --- |
| [llama.cpp](https://github.com/ggml-org/llama.cpp) | Runs the model on your graphics card |
| A model | Picked for your PC, see below |
| [Pi](https://pi.dev) | The agent you talk to. It writes code, runs commands and works with files |

## Which model you get

The goal is the smartest model that writes 40 to 60 tokens per second. The installer measures the real speed at the end.

| Graphics card | Memory | Recommended |
| --- | --- | --- |
| 32 GB | 16 GB or more | Muse Glimmer 1.5 30B, 6-bit |
| 24 GB | 16 GB or more | Muse Glimmer 1.5 30B, 4-bit |
| 16 GB | 32 GB / 24 GB / 16 GB | Qwen4 35B, 4-bit / 3-bit / 2-bit |
| 12 GB | 24 GB or more / 16 GB | Qwen4 35B, 3-bit / smallest 2-bit |
| 12 GB | 8 GB | Nanbeige4.3 3B, 6-bit |
| 8 GB | 16 GB or more | Qwen4 35B, smallest 2-bit |
| 8 GB | 8 GB | Nanbeige4.3 3B, 4-bit |
| 6 GB | 8 GB or more | Nanbeige4.3 3B, 4-bit |
| 4 GB | 8 GB or more | Qwen3.5 4B |
| None | 8 GB or more | Qwen3.5 2B, below the speed goal on many PCs |
| None | Less than 8 GB | Qwen3.5 0.8B |

The picks follow scores and speeds published by [Hearthscale](https://hearthscale.com/blog/local-llm-for-coding) and each model maker's own settings. They have not all been measured with this installer yet. If yours is slow, [open an issue](../../issues) with your card, memory, model and speed.

## Options

| Option | What it does |
| --- | --- |
| `-CheckOnly` | Shows the plan and changes nothing |
| `-Model <id>` | Uses that model |
| `-InstallDir D:\LocalAI` | Puts the engine, model and settings there |
| `-Yes` | Takes the recommendation without asking |
| `-NoAnimation` | Skips the logo animation |
| `-SimulateVramGB 8 -SimulateRamGB 16` | With `-CheckOnly`, shows what another PC would get |

## Good to know

- **Gaming:** the model leaves the graphics card after 10 idle minutes. To free it at once, close the `llama-server` window in the taskbar.
- **Safety:** the server only listens on your own PC and needs a random key. The engine and models are pinned to exact versions and checked before use. Pi comes from its official installer.
- **Another model:** run the installer again and choose it.
- **Interrupted download:** run it again and it continues.

## Remove it

1. Close the `llama-server` window.
2. Delete `%LOCALAPPDATA%\AherinSystems\LocalAI` (or the folder the plan showed) and the desktop shortcut.
3. Keep or delete the `AherinAI` folder with your work.
4. To remove Pi: `npm uninstall -g @earendil-works/pi-coding-agent`

## Testing

```powershell
pwsh tests/Test-Logic.ps1 -Network
```

Every change also gets a full install of the smallest model on Windows, without a graphics card.

## License

The code is under the [MIT license](LICENSE). The Aherin Systems name and logo are not included in it: please replace them if you publish your own version. llama.cpp, Pi and the models have their own licenses.
