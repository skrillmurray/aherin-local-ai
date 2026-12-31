# Installs the plugins for a big context into an empty folder, on Windows with Pi installed, and lets Pi load them.
#   powershell tests/Test-Plugins.ps1 <folder>
param([Parameter(Mandatory = $true)][string]$Folder)
Set-StrictMode -Version 2.0; $ErrorActionPreference = 'Stop'
$tokens = $null; $errors = $null
$ast = [Management.Automation.Language.Parser]::ParseFile((Resolve-Path "$PSScriptRoot\..\Install-AherinLocalAI.ps1"), [ref]$tokens, [ref]$errors)
foreach ($n in $ast.EndBlock.Statements) {
    if ($n -is [Management.Automation.Language.FunctionDefinitionAst] -or $n.Extent.Text -match '^\$(PiPlugins|PiPackages|PiPackagesFrom|PiMemory|SearxngCode|PiPluginCode|Esc|Blue|Good|Ice|White|Dim|Warn|Bad) = ') { . ([scriptblock]::Create($n.Extent.Text)) }
}
$Script:Fancy = $false
Install-PiPlugins $Folder 65536
$set = Get-Content "$Folder\settings.json" -Raw | ConvertFrom-Json; $set | ConvertTo-Json -Depth 5
if (@($set.packages).Count -ne 2 -or $set.compaction.reserveTokens -ne 16384) { throw 'Wrong Pi settings' }
$env:PI_CODING_AGENT_DIR = $Folder; $ErrorActionPreference = 'Continue'
$list = & pi list 2>&1 | Out-String; $list
foreach ($p in 'pi-subagents', 'superpowers') { if (-not $list.Contains($p)) { throw "Missing: $p" } }
Write-Text "$Folder\extensions\report.ts" @'
import { writeFileSync } from "node:fs";
import { join } from "node:path";
import { getAgentDir } from "@earendil-works/pi-coding-agent";
export default (pi) => pi.on("session_start", () => writeFileSync(join(getAgentDir(), "report.txt"),
	[...pi.getCommands().map((c) => "/" + c.name), ...pi.getAllTools().map((t) => t.name)].join(" ")));
'@
'' | pi -p '/session-name test' 2>&1 | Out-String
$have = (Get-Content "$Folder\report.txt" -Raw) -split ' '; "$have"
foreach ($w in '/plan', '/handoff', '/bookmark', '/session-name', '/commands', '/memory', 'todo', 'question', 'subagent') { if ($have -notcontains $w) { throw "Not loaded: $w" } }
# The SearXNG tool, on its own and as Pi starts it.
$script = "$Folder\searxng.mjs"; Write-Text $script $SearxngCode; $node = (Get-Command node.exe).Source
& $node "$PSScriptRoot\searxng.mjs" $script; if ($LASTEXITCODE) { throw 'The SearXNG tool failed' }
Set-WebSearch "$Folder\mcp.json" @{ Kind = 'searxng'; Url = 'http://127.0.0.1:9'; Results = 5; Safe = 0; Language = 'all'; Node = $node; Script = $script }
$list = & pi mcp list 2>&1 | Out-String; $list
if ($LASTEXITCODE -or -not $list.Contains('web_search')) { throw 'Pi could not start the SearXNG tool' }
exit 0
