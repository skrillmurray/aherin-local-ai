# Tests the choices the installer makes, without installing anything. Runs on any system with PowerShell 7:
#   pwsh tests/Test-Logic.ps1            (add -Network to test the downloader too)
param([switch]$Network, [string]$WritePresets)
Set-StrictMode -Version 2.0; $ErrorActionPreference = 'Stop'
$script = Join-Path $PSScriptRoot '../Install-AherinLocalAI.ps1'
$tokens = $null; $errors = $null
$ast = [Management.Automation.Language.Parser]::ParseFile($script, [ref]$tokens, [ref]$errors)
if ($errors.Count) { $errors; exit 1 }
# Load the functions and tables only, not the part that runs.
$OnWindows = $false; $Script:Fancy = $false; $Yes = $true; $InstallDir = ''
foreach ($n in $ast.EndBlock.Statements) {
    $isTable = $n -is [Management.Automation.Language.AssignmentStatementAst] -and $n.Left.Extent.Text -match '^\$(Catalog|Engines|EngineBuild|Node|RoamVersion|SignedFrom|OurSkills|MoreSkills|DocsPackage|DocsCode|DocsHint|QwenEyes|MuseEyes|Launcher|PiPlugins|PiPackages|PiPackagesFrom|PiMemory|PiPluginCode|SearxngCode|RoamPluginCode|AIApps|Glyphs|Blue|Good|Esc)$'
    if ($isTable -or $n -is [Management.Automation.Language.FunctionDefinitionAst]) { . ([scriptblock]::Create($n.Extent.Text)) }
}
. ([scriptblock]::Create(($ast.EndBlock.Statements | Where-Object { $_.Extent.Text -match '^\$(Blue|Good|Ice|White|Dim|Warn|Bad) = ' } | ForEach-Object { $_.Extent.Text }) -join "`n"))
$Script:failed = 0
function Check($What, $Got, $Want) { if ("$Got" -eq "$Want") { "ok    $What -> $Got" } else { $Script:failed++; "FAIL  $What -> $Got, expected $Want" } }

# Real PCs report a little less than the box says.
$cases = @(
    @(32, 64, 'muse-1.5-q6'), @(24, 32, 'muse-1.5-q4'), @(16, 32, 'qwen4-35b-q4'), @(16, 24, 'qwen4-35b-q3'), @(16, 16, 'qwen4-35b-q2'),
    @(12, 32, 'qwen4-35b-q3'), @(12, 16, 'qwen4-35b-q2-small'), @(12, 8, 'nanbeige-3b-q6'), @(8, 32, 'nanbeige-3b-q4'), @(8, 16, 'nanbeige-3b-q4'),
    @(8, 8, 'nanbeige-3b-q4'), @(6, 16, 'nanbeige-3b-q4'), @(4, 8, 'qwen3.5-4b-q4'), @(0, 32, 'qwen3.5-2b-q4'), @(0, 8, 'qwen3.5-2b-q4'), @(0, 4, 'qwen3.5-0.8b-q8'))
foreach ($c in $cases) {
    $v = [Math]::Max(0, $c[0] - 0.05); $r = $c[1] - 0.4
    $options = @(Get-Options $v $r | ForEach-Object { $_.Id }); $pick = (Get-Recommended $v $r).Id
    Check ('{0} GB card, {1} GB memory ({2} options)' -f $c[0], $c[1], $options.Count) $pick $c[2]
    if ($options -notcontains $pick) { $Script:failed++; "FAIL  the pick is not in the list: $($options -join ', ')" }
}
$cards = @(
    @('NVIDIA GeForce RTX 5080', '591.44', 'cuda-13.5'), @('NVIDIA GeForce RTX 5080', '572.16', 'vulkan'), @('NVIDIA GeForce RTX 3060', '560.94', 'cuda-12.4'),
    @('NVIDIA GeForce GTX 1080 Ti', '581.10', 'cuda-12.4'), @('NVIDIA GeForce GTX 1660', '581.10', 'cuda-13.5'), @('NVIDIA GeForce RTX 3060', '512.15', 'vulkan'),
    @('AMD Radeon RX 7800 XT', '32.0.21', 'vulkan'), @('Intel(R) Arc(TM) A770 Graphics', '32.0.101', 'vulkan'))
foreach ($c in $cards) { Check "$($c[0]), driver $($c[1])" @(Get-EngineOrder @([pscustomobject]@{ Name = $c[0]; Driver = $c[1] }) 12)[0] $c[2] }
Check 'No card' @(Get-EngineOrder @() 0)[0] 'cpu'
foreach ($m in $Catalog) { foreach ($f in $m.Files) { if ($f.Sha -notmatch '^[0-9a-f]{64}$' -or $f.Commit -notmatch '^[0-9a-f]{40}$') { $Script:failed++; "FAIL  bad pin in $($m.Id)" } } }

# Pi Roam: its own copy of the model settings, and new chats start in the work folder.
$m = $Catalog | Where-Object { $_.Id -eq 'qwen3.5-0.8b-q8' }
$roam = (Get-PiModels $m 9931 16384 'abc123' | ConvertFrom-Json).providers.'this-pc'
Check 'Roam gets the key itself' $roam.apiKey 'abc123'
Check 'Pi gets the name of the key' (Get-PiModels $m 9931 16384 | ConvertFrom-Json).providers.'this-pc'.apiKey '$LLAMA_API_KEY'
$config = Get-RoamConfig 9941 'C:\Users\Jo O''Neil\PiWork' 'C:/p' | ConvertFrom-Json
$start = $config.kinds.'pi.sessions.defaults'.value.location
Check 'Roam port' $config.port 9941
Check 'Roam start folder' "$($start.kind) $($start.location.folder)" 'folder C:\Users\Jo O''Neil\PiWork'
Check 'Roam start machine' $start.location.machine.thing 'pi.environments.this-device'
$errors = $null; $null = [Management.Automation.Language.Parser]::ParseInput($Launcher.Replace('@PORT@', '9931'), [ref]$tokens, [ref]$errors)
Check 'The start script reads as PowerShell' $errors.Count 0
Check 'No brand in the start script' ($Launcher -match 'aherin') $false
Check 'No brand in the settings' (((Get-PiModels $m 9931 16384) + (Get-Preset $m '/x' 8)) -match 'aherin') $false
$icon = Join-Path ([IO.Path]::GetTempPath()) 'pi-test'; [IO.File]::WriteAllBytes("$icon.png", [byte[]](137, 80, 78, 71, 1, 2, 3))
New-PngIcon "$icon.png" "$icon.ico" 192; $b = [IO.File]::ReadAllBytes("$icon.ico"); Remove-Item "$icon.png", "$icon.ico"
Check 'Icon file' "$($b.Length) $($b[2]) $($b[6]) $($b[14]) $($b[18]) $($b[22])" '29 1 192 7 22 137'
foreach ($w in 40, 60, 80, 81, 120, 200) {
    $bar = Get-BarText 1 '100.0/100.0 GB  1,000 MB/s  99:59:59 left' $w
    Check "Bar fits a window $w wide" (($bar.Full.Length + $bar.Rest.Length + $bar.Tail.Length + 4) -lt $w) $true
}
$bar = Get-BarText 0.5 'x' 120; Check 'Half a bar' "$($bar.Full.Length) $($bar.Rest.Length)" '17 17'
# What is already on the PC.
$box = Join-Path ([IO.Path]::GetTempPath()) "already-$PID"; $lm = Join-Path $box 'lmstudio/maker/model'; $null = New-Item -ItemType Directory -Force $lm, "$box/ours"
[IO.File]::WriteAllText("$lm/a.gguf", 'same bytes'); $sha = (Get-FileHash "$lm/a.gguf").Hash
Check 'Finds a model another app downloaded' (Find-LocalCopy 'a.gguf' 10 @("$box/none", "$box/lmstudio")) (Get-Item "$lm/a.gguf").FullName
Check 'Ignores one of another size' (Find-LocalCopy 'a.gguf' 11 @("$box/lmstudio")) ''
Check 'Reuses it' (Use-LocalCopy "$lm/a.gguf" "$box/ours/a.gguf" $sha) $true
Check 'Same content, marked as verified' "$([IO.File]::ReadAllText("$box/ours/a.gguf")) $(Test-Path "$box/ours/a.gguf.verified")" 'same bytes True'
Check 'Refuses different content' "$(Use-LocalCopy "$lm/a.gguf" "$box/ours/b.gguf" ('0' * 64)) $(Test-Path "$box/ours/b.gguf")" 'False False'
Remove-Item "$box/ours/a.gguf"; Check 'The other app keeps its file' (Test-Path "$lm/a.gguf") $true
Write-Text "$box/ours/x.gguf" 'same bytes'; Write-Text "$box/ours/x.gguf.verified" "$sha`n"
Check 'Finds our own file under another name' (Find-OwnCopy "$box/ours" $sha 10) (Get-Item "$box/ours/x.gguf").FullName
Check 'Not when it is incomplete' (Find-OwnCopy "$box/ours" $sha 11) ''
foreach ($id in 'qwen4-35b-abliterated-q4', 'qwen4-35b-abliterated-q2') { Check "$id is offered on 8 GB, never picked" "$(@(Get-Options 7.95 31.6 | ForEach-Object { $_.Id }) -contains $id) $(@($Catalog | Where-Object { $_.Id -eq $id })[0].PickVram)" 'True 999' }
# Precise Qwen4 on 24 GB cards: offered, and the little that doesn't fit goes through the expert cache.
foreach ($ram in 31.6, 15.6) { Check "precise Qwen4 on 24 GB, $ram GB memory" (@(Get-Options 23.95 $ram | ForEach-Object { $_.Id }) -contains 'qwen4-35b-q4-xl') $true }
Check 'precise Qwen4 not on 16 GB' (@(Get-Options 15.95 31.6 | ForEach-Object { $_.Id }) -contains 'qwen4-35b-q4-xl') $false
foreach ($c in @('qwen4-35b-q4-xl', 23.95, $true), @('qwen4-35b-q4', 23.95, $false), @('qwen4-35b-q4-xl', 31.85, $false), @('qwen4-35b-q4', 15.95, $true)) {
    Check "precise: expert cache for $($c[0]) on $($c[1]) GB" ((Get-Preset ($Catalog | Where-Object { $_.Id -eq $c[0] }) '/x' $c[1]) -match 'moe-cache-fit') $c[2]
}
Check 'No earlier install' (Get-InstalledModel "$box/ours") ''
Write-Text "$box/ours/models.ini" "version = 1`n`n[nanbeige-3b-q4]`nload-on-startup = true`n"
Check 'Finds the earlier install' (Get-InstalledModel "$box/ours") 'nanbeige-3b-q4'
$running = @([pscustomobject]@{ Name = 'ollama'; Path = 'C:\x\ollama.exe' }, [pscustomobject]@{ Name = 'llama-server'; Path = 'C:\PiLocal\engine\llama-server.exe' }, [pscustomobject]@{ Name = 'LM Studio'; Path = $null }, [pscustomobject]@{ Name = 'LM Studio'; Path = $null }, [pscustomobject]@{ Name = 'notepad'; Path = 'C:\n.exe' })
Check 'Names other AI apps that run, not ours' ((Get-RunningAI $running 'C:\PiLocal') -join ', ') 'Ollama, LM Studio'
Remove-Item $box -Recurse

# Compaction has to leave room in small contexts: Pi's own numbers (16384 and 20000) are for big ones.
foreach ($c in @(16384, '4096 4096'), @(24576, '6144 6144'), @(65536, '16384 16384'), @(131072, '16384 20000')) {
    $k = Get-Compaction $c[0]; Check "Compaction at $($c[0])" "$($k.reserveTokens) $($k.keepRecentTokens)" $c[1]
}
$old = '{"theme":"dark","extensions":["C:/mine.ts"],"packages":["npm:mine","npm:pi-subagents@0.91.0"],"compaction":{"enabled":false}}'
$n = Get-PiSettings $old 24576 | ConvertFrom-Json
Check 'Pi settings keep what the person set' "$($n.theme) $($n.compaction.enabled) $($n.packages -join ',') $($n.extensions -join ',')" 'dark False npm:mine C:/mine.ts'
Check 'Pi settings get the compaction' "$($n.compaction.reserveTokens) $($n.compaction.keepRecentTokens)" '6144 6144'
Check 'Big packages stay with a big context' ((Get-PiSettings $old 65536 | ConvertFrom-Json).packages -join ',') 'npm:mine,npm:pi-subagents@0.91.0'
Check 'Unreadable Pi settings are replaced' ((Get-PiSettings '{oops' 16384 | ConvertFrom-Json).compaction.reserveTokens) 4096
$spot = Join-Path ([IO.Path]::GetTempPath()) "plugins-$PID"; $null = New-Item -ItemType Directory $spot
$made = Write-RoamPlugin $spot 24576
$null = Write-PiPlugins $spot; $files = @(Get-ChildItem "$spot/extensions" -File | ForEach-Object { $_.Name })
Check 'One file per Pi plugin, and the memory' "$($files.Count) $($files -contains 'plan-mode.ts') $($files -contains 'memory.ts')" '12 True True'
Check 'A plugin file loads the one in Pi' ((Get-Content "$spot/extensions/plan-mode.ts" -Raw).Contains('"plan-mode/index.ts"')) $true
Check 'Roam plugin' "$((Get-Content "$made/plugin.json" -Raw | ConvertFrom-Json).name) $((Get-Content "$made/worker.ts" -Raw) -match 'reserveTokens: 6144, keepRecentTokens: 6144, backgroundTokens: 0')" 'this-pc.compaction True'
$r = Get-RoamConfig 9941 'C:/w' $made | ConvertFrom-Json
Check 'Roam loads it' "$($r.plugins.sources -join ',') $($r.port)" "$made 9941"
Remove-Item $spot -Recurse
$exa = @{ Kind = 'exa' }; $own = @{ Kind = 'searxng'; Url = 'http://10.0.0.2:8080'; Results = 5; Safe = 1; Language = 'de'; Node = 'C:\n\node.exe'; Script = 'C:\x\searxng.mjs' }
$on = (Get-McpConfig '' $exa | ConvertFrom-Json).mcpServers.'web-search'
Check 'Exa search on' "$($on.url) $($on.exposure)" 'https://mcp.exa.ai/mcp direct'
$both = Get-McpConfig '{"mcpServers":{"mine":{"url":"http://x"}}}' $exa
Check 'Web search beside other servers' (($both | ConvertFrom-Json).mcpServers.PSObject.Properties.Name -join ',') 'mine,web-search'
Check 'Web search off again, the others stay' ((Get-McpConfig $both $null | ConvertFrom-Json).mcpServers.PSObject.Properties.Name -join ',') 'mine'
$set = Get-McpConfig $both $own; $on = ($set | ConvertFrom-Json).mcpServers.'web-search'
Check 'Own SearXNG replaces Exa' "$($on.command) $($on.args -join ' ') $([bool]$on.PSObject.Properties['url']) $([bool]$on.PSObject.Properties['env'])" 'C:\n\node.exe C:\x\searxng.mjs http://10.0.0.2:8080 5 1 de False False'
$back = Get-WebSearch $set; Check 'Own SearXNG remembered' "$($back.Kind) $($back.Url) $($back.Results) $($back.Safe) $($back.Language)" 'searxng http://10.0.0.2:8080 5 1 de'
Check 'Exa remembered' (Get-WebSearch $both).Kind 'exa'
foreach ($t in '', '{oops', '{"mcpServers":{}}') { Check "No web search in '$t'" ($null -eq (Get-WebSearch $t)) $true }
Check "Someone else's unreadable file stays" (Get-McpConfig '{oops' $exa) '{oops'
foreach ($c in @('192.168.1.5:8080', 'http://192.168.1.5:8080'), @(' https://s.example.com/search?q=a ', 'https://s.example.com'), @('https://example.com/searxng/', 'https://example.com/searxng'), @('ftp://x', ''), @('not an address', ''), @('', '')) {
    Check "SearXNG address '$($c[0])'" (Get-SearxngAddress $c[0]) $c[1]
}
foreach ($c in @(-1073741515, $true), @(-1073741511, $true), @(-1073741819, $true), @(0, $false), @(1, $false)) { Check "Engine code $($c[0]) points to a missing runtime" (Test-RuntimeMissing $c[0]) $c[1] }
# Several models side by side.
$big = $Catalog | Where-Object { $_.Id -eq 'qwen4-35b-q4' }; $small = $Catalog | Where-Object { $_.Id -eq 'nanbeige-3b-q4' }
$two = (Get-PiModels @($big, $small) 9931 @(65536, 24576) | ConvertFrom-Json).providers.'this-pc'.models
Check 'Pi lists both models' (($two | ForEach-Object { "$($_.id) $($_.contextWindow)" }) -join ', ') 'qwen4-35b-q4 65536, nanbeige-3b-q4 24576'
$ini = Get-Presets @($big, $small) '/x' 11.95
Check 'The engine knows both, and starts with the first' "$([regex]::Matches($ini, '(?m)^\[').Count) $([regex]::Matches($ini, 'load-on-startup').Count) $([regex]::Matches($ini, 'version = 1').Count) $($ini.IndexOf('[qwen4') -lt $ini.IndexOf('load-on') -and $ini.IndexOf('load-on') -lt $ini.IndexOf('[nanbeige'))" '2 1 1 True'
$n = Get-PiSettings '{"compaction":{"modelOverrides":{"other/x":{"reserveTokens":1},"this-pc/gone":{"reserveTokens":2}}}}' 65536 @{ 'nanbeige-3b-q4' = 24576; 'qwen4-35b-q4' = 65536 } | ConvertFrom-Json
Check 'Each model has its own compaction' "$($n.compaction.reserveTokens) $($n.compaction.modelOverrides.'this-pc/nanbeige-3b-q4'.reserveTokens) $(@($n.compaction.modelOverrides.PSObject.Properties.Name | Sort-Object) -join ',')" '16384 6144 other/x,this-pc/nanbeige-3b-q4,this-pc/qwen4-35b-q4'
$spot = Join-Path ([IO.Path]::GetTempPath()) "models-$PID"; $null = New-Item -ItemType Directory "$spot/models/nanbeige-3b-q4", "$spot/models/qwen3.5-0.8b-q8"
foreach ($m in @($small) + @($Catalog | Where-Object { $_.Id -eq 'qwen3.5-0.8b-q8' })) { foreach ($f in $m.Files) {
    $t = "$spot/models/$($m.Id)/$(Split-Path $f.Path -Leaf)"; $h = [IO.File]::Create($t); $h.SetLength($f.Size); $h.Close(); if ($m.Id -eq 'nanbeige-3b-q4') { Write-Text "$t.verified" $f.Sha } } }
Check 'Finds finished models only' ((Get-InstalledModels $spot | ForEach-Object { $_.Id }) -join ',') 'nanbeige-3b-q4'
Check 'None in an empty folder' @(Get-InstalledModels "$spot/none").Count 0
Remove-Item $spot -Recurse
$text = $Launcher.Replace('@LLAMA@', "C:\Jo O''Neil\llama-server.exe").Replace('@NODE@', '')
Check 'Reads the start script back' "$(Get-LauncherValue $text 'llama') [$(Get-LauncherValue $text 'node')]" "C:\Jo O'Neil\llama-server.exe []"
Check 'One model on the card at a time' ($Launcher -match '--models-max 1 ') $true
# Reading images: an extra file, only when asked for.
$muse = $Catalog | Where-Object { $_.Id -eq 'muse-1.5-q4' }; $tiny = $Catalog | Where-Object { $_.Id -eq 'qwen3.5-0.8b-q8' }
Check 'Models that can read images' ((@($Catalog | Where-Object { $_.ContainsKey('Eyes') }) | ForEach-Object { $_.Family } | Sort-Object -Unique) -join ',') 'muse,qwen35,qwen4'
Check 'Every Qwen4 and Muse can' @($Catalog | Where-Object { @('muse', 'qwen4') -contains $_.Family -and -not $_.ContainsKey('Eyes') }).Count 0
foreach ($m in @($Catalog | Where-Object { $_.ContainsKey('Eyes') })) { if ($m.Eyes.Sha -notmatch '^[0-9a-f]{64}$' -or $m.Eyes.Commit -notmatch '^[0-9a-f]{40}$') { $Script:failed++; "FAIL  bad image pin in $($m.Id)" } }
Check 'Asked only for the larger models' "$(Test-AskImages $big) $(Test-AskImages $muse) $(Test-AskImages $tiny) $(Test-AskImages $small)" 'True True False False'
Check 'Files without images' "$(@(Get-PickFiles $big $false).Count) $(@(Get-PickFiles $small $true).Count)" '2 2'
Check 'Files with images' "$(@(Get-PickFiles $big $true).Count) $(@(Get-PickFiles $big $true)[2].Path)" '3 mmproj-BF16.gguf'
Check 'The engine gets the image reader' "$((Get-Preset $big '/x' 23.95 $true) -match '(?m)^mmproj = /x/mmproj-BF16\.gguf$') $((Get-Preset $big '/x' 23.95) -match 'mmproj')" 'True False'
Check 'Regular 4-bit with images still fits a 24 GB card' ((Get-Preset $big '/x' 23.95 $true) -match 'moe-cache-fit') $false
$both = (Get-PiModels @($big, $small) 9931 @(65536, 24576) 'k' @('qwen4-35b-q4') | ConvertFrom-Json).providers.'this-pc'.models
Check 'Pi knows which model reads images' "$($both[0].input -join '+') $($both[1].input -join '+')" 'text+image text'
$ini = Get-Presets @($small, $big) '/x' 11.95 @('qwen4-35b-q4')
Check 'Only that one in the engine list' "$([regex]::Matches($ini, 'mmproj = ').Count) $($ini.IndexOf('mmproj') -gt $ini.IndexOf('[qwen4'))" '1 True'
$spot = Join-Path ([IO.Path]::GetTempPath()) "eyes-$PID"; $null = New-Item -ItemType Directory "$spot/models/qwen4-35b-q4"
Write-Text "$spot/models.ini" $ini; Check 'Not on while its file is missing' @(Get-ImageModels $spot).Count 0
$t = "$spot/models/qwen4-35b-q4/mmproj-BF16.gguf"; $h = [IO.File]::Create($t); $h.SetLength($big.Eyes.Size); $h.Close(); Write-Text "$t.verified" $big.Eyes.Sha
Check 'Remembered by the next run' ((Get-ImageModels $spot) -join ',') 'qwen4-35b-q4'
Write-Text "$spot/models.ini" (Get-Presets @($small, $big) '/x' 11.95); Check 'Off stays off, though the file is there' @(Get-ImageModels $spot).Count 0
Remove-Item $spot -Recurse
# Skills
Check 'Skills for a small model' ((Get-SkillNames 24576 $true) -join ',') 'documents,web-and-video'
Check 'Skills for a big model' ((Get-SkillNames 65536 $true) -join ',') 'documents,web-and-video,frontend-design,grilling,teach,humanizer'
Check 'Without the document tools' "$(@(Get-SkillNames 24576 $false).Count) $((Get-SkillNames 65536 $false) -join ',')" '0 frontend-design,grilling,teach,humanizer'
foreach ($n in $OurSkills.Keys) { Check "The skill $n has its head" ($OurSkills[$n] -match "^---\r?\nname: $n\r?\ndescription: .{40,300}\r?\n---") $true }
foreach ($n in $MoreSkills.Keys) { $k = $MoreSkills[$n]; Check "The skill $n is pinned, with its license" "$($k.Commit -match '^[0-9a-f]{40}$') $(@($k.Files.Values | Where-Object { $_[1] -notmatch '^[0-9a-f]{64}$' }).Count) $(@($k.Files.Keys | Where-Object { $_ -like 'LICENSE*' }).Count)" 'True 0 1' }
$spot = Join-Path ([IO.Path]::GetTempPath()) "skills-$PID"; $null = New-Item -ItemType Directory "$spot/to/documents", "$spot/to/mine"; Write-Text "$spot/to/documents/SKILL.md" 'my own'
$made = Install-Skills $spot @('documents', 'web-and-video'); Set-Skills "$spot/skills" "$spot/to" $made
Check "The person's own skill of the same name stays" "$(Get-Content "$spot/to/documents/SKILL.md" -Raw) $(Test-Path "$spot/to/web-and-video/SKILL.md")" 'my own True'
Set-Skills "$spot/skills" "$spot/to" @(); Check 'Ours go away again, theirs stay' ((Get-ChildItem "$spot/to" | ForEach-Object { $_.Name } | Sort-Object) -join ',') 'documents,mine'
Write-DocsCommand $spot "C:\Jo O'Neil\node.exe"
Check 'The command for Git Bash' ([IO.File]::ReadAllText("$spot/bin/pi-docs").StartsWith("#!/bin/sh`nexec 'C:/Jo O'\''Neil/node.exe' '")) $true
Remove-Item $spot -Recurse
$null = New-Item -ItemType Directory $spot; $f = "$spot/APPEND_SYSTEM.md"; Set-DocsHint $spot $true; $one = Test-Path $f; Set-DocsHint $spot $false; $two = Test-Path $f; Write-Text $f 'mine'; Set-DocsHint $spot $true
Check 'The reminder comes and goes, the own one stays' "$one $two $([IO.File]::ReadAllText($f))" 'True False mine'; Remove-Item $spot -Recurse
Check 'The start script finds it' $Launcher.Contains('$env:Path = "$dir\bin;$env:Path"') $true
Check 'No brand in the skills' ((($OurSkills.Values -join '') + $DocsCode) -match 'aherin') $false
# Smart App Control blocks files without a signature, so it gets Unsloth's signed build.
$amd = @([pscustomobject]@{ Name = 'AMD Radeon RX 7900 XTX'; VramGB = 24; Driver = '32.0.1' }); $nv = @([pscustomobject]@{ Name = 'NVIDIA GeForce RTX 3070'; VramGB = 8; Driver = '621.47' })
Check 'AMD' ((Get-EngineOrder $amd 24) -join ',') 'vulkan,signed-vulkan,cpu,signed-cpu'
Check 'AMD with Smart App Control' ((Get-EngineOrder $amd 24 $true) -join ',') 'signed-vulkan,signed-cpu'
Check 'NVIDIA with Smart App Control' ((Get-EngineOrder $nv 8 $true) -join ',') 'signed-vulkan,signed-cpu'
Check 'No card with Smart App Control' ((Get-EngineOrder @() 0 $true) -join ',') 'signed-cpu'
foreach ($e in Get-EngineOrder $nv 8) { Check "The engine $e is in the table" $Engines.ContainsKey($e) $true }
# Windows can't find programs once the search path is too long.
Check 'The search path has nothing twice' (Join-SearchPath @('C:\A;C:\B\', $null, 'c:\a;C:\C;;C:\b')) 'C:\A;C:\B\;C:\C'
Check 'No brand in the plugins' (($PiMemory + $RoamPluginCode) -match 'aherin') $false

Check 'Node pin' ($Node.Sha -match '^[0-9a-f]{64}$') $true

if ($WritePresets) {
    foreach ($m in $Catalog) { foreach ($v in 0, 4, 6, 8, 12, 16, 24, 32) { Write-Text (Join-Path $WritePresets "$($m.Id)_$v.ini") (Get-Preset $m "/models/$($m.Id)" $v) }
        Write-Text (Join-Path $WritePresets "$($m.Id).models.json") (Get-PiModels $m 21095 (Get-ContextSize $m 0)) }
}
if ($Network) {
    $u = 'https://huggingface.co/ggml-org/models/resolve/main/tinyllamas/stories260K.gguf'
    $dir = Join-Path ([IO.Path]::GetTempPath()) 'aherin test'; if (Test-Path $dir) { Remove-Item $dir -Recurse }; $null = New-Item -ItemType Directory $dir
    $ref = Join-Path $dir 'ref'; & curl -sL -o $ref $u; $size = (Get-Item $ref).Length; $sha = (Get-FileHash $ref).Hash; $f = Join-Path $dir 'm.gguf'
    $made = Install-Skills $dir @($MoreSkills.Keys); Check 'Skills by others download' ($made -join ',') 'frontend-design,grilling,teach,humanizer'
    Get-ModelFile $u $f $size $sha; Check 'Fresh download' (Get-FileHash $f).Hash $sha
    Remove-Item $f, "$f.verified"; [IO.File]::WriteAllBytes("$f.part", [IO.File]::ReadAllBytes($ref)[0..99999])
    Get-ModelFile $u $f $size $sha; Check 'Resumed download' (Get-FileHash $f).Hash $sha
    Remove-Item "$f.verified"; $b = [IO.File]::ReadAllBytes($f); $b[5] = $b[5] -bxor 1; [IO.File]::WriteAllBytes($f, $b)
    $caught = $false; try { Get-ModelFile $u $f $size $sha } catch { $caught = $true }
    Check 'Damaged file refused' $caught $true; Check 'Damaged file deleted' ((Test-Path $f) -or (Test-Path "$f.part")) $false
    $slow = Join-Path $dir 'slow'; $p = Start-Process curl -PassThru -ArgumentList "--silent --location --limit-rate 100k --output `"$slow`" $u"; $null = $p.Handle
    $seen = @(for ($i = 0; $i -lt 6; $i++) { Start-Sleep 1; Get-OpenLength $slow }); $p.WaitForExit()
    Check 'A running download is seen to grow' ($seen[5] -gt $seen[2] -and $seen[2] -gt 0) $true
    Remove-Item $dir -Recurse
}
''; if ($Script:failed) { "$($Script:failed) failed"; exit 1 }; 'All passed'
