# Aherin Local AI

Turn a Windows gaming PC into a private AI workstation. The installer looks at your graphics card and memory, recommends a model that suits them, and sets everything up. Your prompts and files stay on your PC.

**Install:** open PowerShell and paste this line.

```powershell
iwr -useb https://raw.githubusercontent.com/skrillmurray/aherin-local-ai/main/install.ps1 | iex
```

![The installer scanning a PC and recommending a model](docs/preview.png)

*A `-CheckOnly` preview for a simulated PC with an 8 GB card and 16 GB of memory.*

## Install

You need Windows 10 (1809) or 11, 64-bit, and room for the model (1 to 32 GB).

1. Open PowerShell from the Start menu and paste the line at the top of this page.
2. Press Enter to take the recommended model, or type a number for another. Nothing is installed until you say yes.
3. If Pi's installer asks about Git Bash, press Enter to accept. Pi needs it to run commands.
4. When it finishes, open **Pi** on your desktop. Pi Roam opens in your browser, already signed in.

Prefer to look first? Download this project (**Code → Download ZIP**), unpack it and double-click **Install-AherinLocalAI.cmd**.

To see what it would do without changing anything:

```powershell
& ([scriptblock]::Create((iwr -useb https://raw.githubusercontent.com/skrillmurray/aherin-local-ai/main/install.ps1))) -CheckOnly
```

> [!WARNING]
> The Pi agent can run commands and change files without asking first. It starts in `PiWork` in your user folder. That is a starting place, not a wall: it can reach your other files too.

## What you get

| Part | What it does |
| --- | --- |
| [llama.cpp](https://github.com/ggml-org/llama.cpp) | Runs the model on your graphics card |
| A model | Picked for your PC, see below |
| [Pi](https://pi.dev) | The agent you talk to. It writes code, runs commands and works with files |
| [Pi Roam](https://www.npmjs.com/package/@earendil-works/pi-roam) | Pi as a page in your browser: chats, projects, files and terminals |

You get two shortcuts. **Pi** opens Pi Roam in the browser. **Pi (terminal)** opens Pi in a terminal, which uses less memory. Each keeps its own chats.

Pi Roam's makers call its Windows version "in progress". SSH hosts don't work there yet, for example. If it can't start, the main shortcut opens Pi in the terminal instead.

## Which model you get

The goal is the smartest model that writes 40 to 60 tokens per second. The installer measures the real speed at the end.

| Graphics card | Memory | Recommended |
| --- | --- | --- |
| 32 GB | 16 GB or more | Muse Glimmer 1.5 30B, 6-bit |
| 24 GB | 16 GB or more | Muse Glimmer 1.5 30B, 4-bit |
| 16 GB | 32 GB / 24 GB / 16 GB | Qwen4 35B, 4-bit / 3-bit / 2-bit |
| 12 GB | 24 GB or more / 16 GB | Qwen4 35B, 3-bit / smallest 2-bit |
| 12 GB | 8 GB | Nanbeige4.3 3B, 6-bit |
| 8 GB | 8 GB or more | Nanbeige4.3 3B, 4-bit |
| 6 GB | 8 GB or more | Nanbeige4.3 3B, 4-bit |
| 4 GB | 8 GB or more | Qwen3.5 4B |
| None | 8 GB or more | Qwen3.5 2B, below the speed goal on many PCs |
| None | Less than 8 GB | Qwen3.5 0.8B |

Cards with 24 GB or more can also choose **Qwen4 35B, precise 4-bit**. Muse stays the recommendation there because it solves more of the coding test.

Two more are in the list but never recommended: **Qwen4 35B abliterated**, 4-bit and 2-bit, for 8 GB cards and up. They are [SC117's changed version](https://huggingface.co/SC117/Qwen4-35B-A3B-abliterated-UD-GGUF) of Qwen4, which refuses far fewer requests. That also means fewer safety limits, so check what it tells you and what it runs.

On 8 GB cards, Qwen4 is smarter but can be very slow: it wrote 5 tokens per second on the first RTX 3070 it was tried on. It stays in the list as a choice.

The picks follow scores and speeds published by [Hearthscale](https://hearthscale.com/blog/local-llm-for-coding) and each model maker's own settings. They have not all been measured with this installer yet. If yours is slow, [open an issue](../../issues) with your card, memory, model and speed.

## Images

Qwen4 and Muse can read images: ask about a screenshot, a photo or a diagram. The installer asks if you want this. It is an extra download of 0.9 GB for Qwen4 or 1.7 GB for Muse, and it uses some of the graphics card's memory, so a model that only just fits can get slower.

In Pi Roam, use **Attach files**. In Pi (terminal), write `@` and the file name, or ask it to look at a picture in the folder.

Already have a model? Run the installer again, choose **1**, and say yes to images. It only downloads the extra file.

## Plugins

Long chats are shortened in time for your model's context, in both the browser and the terminal. Pi's own setting is made for big cloud models: with a small model, chats outgrow it or get shortened after every answer.

**Pi (terminal)** also gets these plugins. Together they take about 600 tokens of the model's context:

| Plugin | What it does |
| --- | --- |
| memory | Remembers facts from one chat to the next. `/memory` shows them |
| plan-mode | `/plan` looks and plans first, without changing files |
| todo, question | The model keeps a to-do list, and asks you when something is unclear |
| git-checkpoint | In a Git folder, offers to restore the code when you go back in a chat |
| permission-gate | Asks before `rm -rf`, `sudo` and similar. It does not catch every risky command |
| protected-paths | Keeps Pi's edit tools out of `.env`, `.git` and `node_modules` |
| handoff | `/handoff <task>` starts a fresh chat with what matters from this one |
| inline-bash, bookmark, session-name, commands | Small helpers: `!{command}` in a message, `/bookmark`, `/session-name`, `/commands` |

Models with a context of 65,536 tokens or more (Muse, and Qwen4 on cards with 12 GB and up) also get [pi-subagents](https://github.com/nicobailon/pi-subagents) and [superpowers](https://github.com/obra/superpowers). They take about 4,600 tokens more, too many for the small models. Pi Roam can't load terminal plugins, but has subagents and more of its own.

To switch plugins off, run `$env:PI_CODING_AGENT_DIR = "$env:LOCALAPPDATA\PiLocal\App\pi"; pi config` in PowerShell.

## Skills

Skills are instructions the model reads only when a task needs them. Just ask, for example "make a Word letter to my landlord" or "what does this PDF say about the deposit?".

| Skill | What it adds |
| --- | --- |
| documents | Reads and makes PDF, Word, Excel and PowerPoint files, joins PDFs, and turns pages into pictures |
| web-and-video | Reads a web page, takes a screenshot of one, and gets what is said in a YouTube video |
| [frontend-design](https://github.com/anthropics/skills) | Better looking web pages |
| [grilling](https://github.com/mattpocock/skills) | Asks you hard questions about a plan. Say "grill me" |
| [teach](https://github.com/mattpocock/skills) | `/skill:teach <topic>` in the terminal: lessons over several sessions |
| [humanizer](https://github.com/blader/humanizer) | Edits text that sounds like AI wrote it |

The first two come with every model, the others with a context of 65,536 tokens or more. They work without Python or Microsoft Office, and use Microsoft Edge to make PDFs. They take about 140 MB.

Good to know: formulas in new Excel files get their results when you open the file. The model can't edit a Word file in place. It writes a new one, which loses special formatting. Reading scans needs [images](#images) turned on.

## Web search

With the same larger models, the installer offers web search, in both the browser and the terminal. It is off unless you choose one:

- **Your own [SearXNG](https://docs.searxng.org) server.** It asks for the address, checks that it answers, then asks how many results to give, how strict safe search is, and the language. The server must allow JSON: `json` under `search.formats` in its `settings.yml`. Servers behind a sign-in don't work yet.
- **[Exa](https://exa.ai)'s public server.** No account needed, but use is limited. Your searches and the pages the model opens go to Exa.

The model and your chats stay on your PC, apart from what the model puts in a search. Run the installer again to change your answer.

Smaller models don't get it, because one search can fill a fifth of their context or more.

## Options

| Option | What it does |
| --- | --- |
| `-CheckOnly` | Shows the plan and changes nothing |
| `-Model <id>` | Uses that model |
| `-InstallDir D:\LocalAI` | Puts the engine, model and settings there |
| `-Yes` | Takes the recommendation without asking |
| `-Images` | Lets the model read images without asking |
| `-WebSearch` | Turns on web search through Exa without asking, on larger models |
| `-SearxngUrl <address>` | The same through your own SearXNG server |
| `-PluginsOnly` | With a finished install, only sets up plugins, web search and settings |
| `-NoAnimation` | Skips the logo animation |
| `-SimulateVramGB 8 -SimulateRamGB 16` | With `-CheckOnly`, shows what another PC would get |

## Good to know

- **Gaming:** the model leaves the graphics card after 10 idle minutes. To free it at once, close the `llama-server` window in the taskbar.
- **Safety:** the server only listens on your own PC and needs a random key. The engine and models are pinned to exact versions and checked before use. Pi comes from its official installer, and Pi Roam from npm at a fixed version. Pi Roam also listens on your own PC only, and opens with a one-time link.
- **Smart App Control:** this Windows 11 protection blocks files without a signature, and llama.cpp's own files have none. When it is on, the installer uses [Unsloth's signed build](https://github.com/unslothai/llama.cpp) of the same engine, so you can leave the protection on. On NVIDIA cards that build uses Vulkan here, which can be slower.
- **Stop everything:** run `powershell -ExecutionPolicy Bypass -File "$env:LOCALAPPDATA\PiLocal\App\Start-Pi.ps1" -Stop` in PowerShell. Use your own folder if the plan showed another one.
- **Another browser:** the same command with `-ShowLink` instead of `-Stop` prints a sign-in link to paste there.
- **Another model:** run the installer again. It sees your model and offers to keep it and update the rest, to add another one or switch, or to go straight to plugins and web search.
- **Several models:** every model you downloaded shows up in Pi and Pi Roam. Pi starts with the one you chose last; type `/model` in the terminal, or use the model menu in the browser, to change. Only one is on the graphics card at a time, so the first answer after a change takes longer. To remove one, delete its folder in `%LOCALAPPDATA%\PiLocal\App\models` and run the installer again.
- **Already installed:** the installer finds its earlier install, and tells you if Ollama, LM Studio or another AI app is running. If LM Studio or Hugging Face tools already downloaded the exact same model file, it uses that copy.
- **Interrupted download:** run it again and it continues.

## Remove it

1. Stop everything, as above.
2. Delete `%LOCALAPPDATA%\PiLocal` and both desktop shortcuts. This also deletes your Pi Roam chats. If the plan showed another folder, delete that too.
3. Keep or delete the `PiWork` folder with your work.
4. To remove Pi too, delete `.pi` in your user folder. This also deletes its settings and terminal chats, including those of a Pi you had before. If Pi was installed with npm: `npm uninstall -g @earendil-works/pi-coding-agent`

## Testing

```powershell
pwsh tests/Test-Logic.ps1 -Network
```

Every change also gets a full install of the smallest model on Windows, without a graphics card, and a chat through Pi Roam in Edge.

## License

The four skills by others keep their own licenses (Apache 2.0 and MIT), which are saved beside them.

The code is under the [MIT license](LICENSE). The Aherin Systems name and logo are not included in it: please replace them if you publish your own version. llama.cpp, Pi and the models have their own licenses.
