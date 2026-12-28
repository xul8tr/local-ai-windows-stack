<#
.SYNOPSIS
  Downloads a model from Hugging Face into the local AI model directory with resume support.

.DESCRIPTION
  .basalt files are stored in <Root>\Models\Basalt and .gguf files in <Root>\Models\GGUF.
  Если есть aria2c, загрузка идёт в несколько потоков и умеет продолжаться после обрыва.
  Если aria2c нет, используется встроенный curl.exe (тоже с докачкой).
  После загрузки автоматически запускается Router\sync-models.ps1.

  В скрипт встроен список проверенных моделей. Показать его: -List
  Скачать модель из списка по короткому имени: -Model <имя>

.EXAMPLE
  # Показать список моделей с короткими именами, размерами и командами:
  powershell -ExecutionPolicy Bypass -File .\scripts\download-model.ps1 -List

.EXAMPLE
  # Скачать модель из списка по короткому имени:
  powershell -ExecutionPolicy Bypass -File .\scripts\download-model.ps1 -Model qwen4

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\scripts\download-model.ps1 -Repo da-z/Qwen4-35B-A3B-Uncensored-NVFP4-Basalt -File Qwen4-35B-A3B-Uncensored-NVFP4.basalt

.EXAMPLE
  # Прямая ссылка на файл (кнопка "download" на странице файла на Hugging Face):
  powershell -ExecutionPolicy Bypass -File .\scripts\download-model.ps1 -Url "https://huggingface.co/<автор>/<репозиторий>/resolve/main/<файл>.gguf"

.EXAMPLE
  # Модель, разбитая на части, или модель с mmproj - положить в отдельную подпапку:
  powershell -ExecutionPolicy Bypass -File .\scripts\download-model.ps1 -Repo автор/репо -File модель-00001-of-00002.gguf -SubDir МояМодель
#>
[CmdletBinding()]
param(
    [string]$Repo,
    [string]$File,
    [string]$Url,
    [string]$Revision = 'main',
    [string]$Root = 'C:\AI',
    [string]$SubDir = '',
    [ValidateSet('auto', 'basalt', 'gguf')]
    [string]$Type = 'auto',
    [string]$Model = '',
    [switch]$List
)

$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
try { [Console]::OutputEncoding = [System.Text.Encoding]::UTF8 } catch { }
$Root = $Root.TrimEnd('\')
$MmprojFile = ''
$ExtraFiles = @()

# ---- Каталог проверенных моделей (репозитории и файлы сверены с Hugging Face) ----
# SizeGb - размер файла в ГБ, как его показывает Windows (ГиБ).
$Catalog = @(
    [pscustomobject]@{ Name = 'qwen4';             Group = 'Basalt (NVIDIA RTX 50xx)'; Vram = '16 GB'; SizeGb = 32.0; Repo = 'jesdga/Qwen4-35B-A3B-Basalt';                    File = 'Qwen4-35B-A3B-NVFP4.basalt';                    About = 'Recommended primary model: fast MoE, understands photos and videos' }
    [pscustomobject]@{ Name = 'qwen4-uncensored';  Group = 'Basalt (NVIDIA RTX 50xx)'; Vram = '16 GB'; SizeGb = 32.0; Repo = 'da-z/Qwen4-35B-A3B-Uncensored-NVFP4-Basalt';     File = 'Qwen4-35B-A3B-Uncensored-NVFP4.basalt';         About = 'The same Qwen4 without refusal filters' }
    [pscustomobject]@{ Name = 'qwen4-abliterated'; Group = 'Basalt (NVIDIA RTX 50xx)'; Vram = '16 GB'; SizeGb = 32.0; Repo = 'SC117/Qwen4-35B-A3B-abliterated-Basalt';         File = 'Qwen4-35B-A3B-abliterated-NVFP4.basalt';        About = 'Qwen4 with refusals removed using abliteration' }
    [pscustomobject]@{ Name = 'qwen4-gguf';         Group = 'Qwen4 in GGUF format (RTX 30/40, AMD/Intel via Vulkan, laptops with 32+ GB RAM)'; Vram = '24+ GB or RAM'; SizeGb = 32.8; Repo = 'omko-ai/Qwen4-35B-A3B-llama_cpp-GGUF'; File = 'Qwen4-35B-A3B-llama_cpp-Q4_K_M-35.2GB.gguf'; SubDir = 'Qwen4-35B-A3B-Q4_K_M'; Mmproj = 'mmproj-Qwen4-35B-A3B-llama_cpp-F16-0.9GB.gguf'; About = 'Qwen4 through llama-server, high quality (Q4_K_M), understands images' }
    [pscustomobject]@{ Name = 'qwen4-gguf-compact'; Group = 'Qwen4 in GGUF format (RTX 30/40, AMD/Intel via Vulkan, laptops with 32+ GB RAM)'; Vram = '16 GB'; SizeGb = 22.8; Repo = 'omko-ai/Qwen4-35B-A3B-llama_cpp-GGUF'; File = 'Qwen4-35B-A3B-llama_cpp-IQ2_XS-24.5GB.gguf'; SubDir = 'Qwen4-35B-A3B-IQ2_XS'; Mmproj = 'mmproj-Qwen4-35B-A3B-llama_cpp-F16-0.9GB.gguf'; About = 'Compact Qwen4 (IQ2_XS) for 16 GB VRAM; understands images' }
    [pscustomobject]@{ Name = 'qwen4-gguf-abliterated'; Group = 'Qwen4 in GGUF format (RTX 30/40, AMD/Intel via Vulkan, laptops with 32+ GB RAM)'; Vram = '24+ GB or RAM'; SizeGb = 29.8; Repo = 'huihui-ai/Huihui-Qwen4-35B-A3B-abliterated-GGUF'; File = 'unsloth/UD-IQ4_XS/Qwen4-35B-A3B-UD-IQ4_XS-00001-of-00002.gguf'; ExtraFiles = @('unsloth/UD-IQ4_XS/Qwen4-35B-A3B-UD-IQ4_XS-00002-of-00002.gguf'); SubDir = 'Huihui-Qwen4-35B-A3B-abliterated-UD-IQ4_XS'; Mmproj = 'unsloth/mmproj-BF16.gguf'; About = 'Huihui Qwen4 abliteration (Unsloth UD-IQ4_XS, 2 parts + mmproj); understands images' }
    [pscustomobject]@{ Name = 'qwen4-gguf-abliterated-compact'; Group = 'Qwen4 in GGUF format (RTX 30/40, AMD/Intel via Vulkan, laptops with 32+ GB RAM)'; Vram = '16 GB'; SizeGb = 22.8; Repo = 'huihui-ai/Huihui-Qwen4-35B-A3B-abliterated-GGUF'; File = 'unsloth/UD-IQ2_XS/Qwen4-35B-A3B-UD-IQ2_XS-00001-of-00002.gguf'; ExtraFiles = @('unsloth/UD-IQ2_XS/Qwen4-35B-A3B-UD-IQ2_XS-00002-of-00002.gguf'); SubDir = 'Huihui-Qwen4-35B-A3B-abliterated-UD-IQ2_XS'; Mmproj = 'unsloth/mmproj-BF16.gguf'; About = 'Compact Huihui Qwen4 abliteration (Unsloth UD-IQ2_XS, 2 parts + mmproj) for 16 GB VRAM' }
    [pscustomobject]@{ Name = 'qwen3-8b';          Group = 'GGUF, 8 GB VRAM';   Vram = '8 GB';  SizeGb = 4.7;  Repo = 'unsloth/Qwen3-8B-GGUF';                          File = 'Qwen3-8B-Q4_K_M.gguf';                          About = 'Compact everyday model; good Russian-language knowledge' }
    [pscustomobject]@{ Name = 'llama31-8b';        Group = 'GGUF, 8 GB VRAM';   Vram = '8 GB';  SizeGb = 4.6;  Repo = 'bartowski/Meta-Llama-3.1-8B-Instruct-GGUF';      File = 'Meta-Llama-3.1-8B-Instruct-Q4_K_M.gguf';        About = 'Lightweight chat model; best in English' }
    [pscustomobject]@{ Name = 'gemma3-12b';        Group = 'GGUF, 12 GB VRAM';  Vram = '12 GB'; SizeGb = 6.8;  Repo = 'unsloth/gemma-3-12b-it-GGUF';                    File = 'gemma-3-12b-it-Q4_K_M.gguf';                    About = 'Polished text generation and summaries from Google' }
    [pscustomobject]@{ Name = 'qwen3-14b';         Group = 'GGUF, 12 GB VRAM';  Vram = '12 GB'; SizeGb = 8.4;  Repo = 'unsloth/Qwen3-14B-GGUF';                         File = 'Qwen3-14B-Q4_K_M.gguf';                         About = 'Noticeably more capable than 8B with a good quality-size balance' }
    [pscustomobject]@{ Name = 'qwen3-14b-abliterated'; Group = 'GGUF, 12 GB VRAM'; Vram = '12 GB'; SizeGb = 8.4; Repo = 'bartowski/huihui-ai_Qwen3-14B-abliterated-GGUF'; File = 'huihui-ai_Qwen3-14B-abliterated-Q4_K_M.gguf'; About = 'Qwen3 14B with refusals removed (GGUF)' }
    [pscustomobject]@{ Name = 'mistral-small-24b'; Group = 'GGUF, 16 GB VRAM';  Vram = '16 GB'; SizeGb = 13.3; Repo = 'unsloth/Mistral-Small-24B-Instruct-2501-GGUF';   File = 'Mistral-Small-24B-Instruct-2501-Q4_K_M.gguf';   About = 'Large model for text and dialogue' }
    [pscustomobject]@{ Name = 'qwen3-30b-a3b';     Group = 'GGUF, 16 GB VRAM';  Vram = '16 GB'; SizeGb = 17.3; Repo = 'unsloth/Qwen3-30B-A3B-Instruct-2507-GGUF';       File = 'Qwen3-30B-A3B-Instruct-2507-Q4_K_M.gguf';       About = 'Fast MoE for systems without RTX 50xx (part may spill into RAM)' }
    [pscustomobject]@{ Name = 'qwen3-30b-a3b-q3';  Group = 'GGUF, 16 GB VRAM';  Vram = '16 GB'; SizeGb = 13.7; Repo = 'unsloth/Qwen3-30B-A3B-Instruct-2507-GGUF';       File = 'Qwen3-30B-A3B-Instruct-2507-Q3_K_M.gguf';       About = 'The same MoE with stronger compression for 16 GB systems' }
    [pscustomobject]@{ Name = 'qwen3-coder-30b';   Group = 'GGUF, 16-24 GB';           Vram = '16-24 GB'; SizeGb = 17.3; Repo = 'unsloth/Qwen3-Coder-30B-A3B-Instruct-GGUF';  File = 'Qwen3-Coder-30B-A3B-Instruct-Q4_K_M.gguf';      About = 'Fast MoE for programming' }
    [pscustomobject]@{ Name = 'qwen3-32b';         Group = 'GGUF, 24 GB VRAM';  Vram = '24 GB'; SizeGb = 18.4; Repo = 'unsloth/Qwen3-32B-GGUF';                         File = 'Qwen3-32B-Q4_K_M.gguf';                         About = 'Large dense model for strong reasoning and text' }
    [pscustomobject]@{ Name = 'qwen25-coder-32b';  Group = 'GGUF, 24 GB VRAM';  Vram = '24 GB'; SizeGb = 18.5; Repo = 'bartowski/Qwen2.5-Coder-32B-Instruct-GGUF';      File = 'Qwen2.5-Coder-32B-Instruct-Q4_K_M.gguf';        About = 'Strong coding model for software development' }
)

function Show-Catalog {
    Write-Host ""
    Write-Host "Проверенные модели. Скачать: .\scripts\download-model.ps1 -Model <имя>" -ForegroundColor Cyan
    $group = ''
    foreach ($m in $Catalog) {
        if ($m.Group -ne $group) {
            $group = $m.Group
            Write-Host ""
            Write-Host "  $group" -ForegroundColor Yellow
        }
        Write-Host ("    {0,-24} {1,6:N1} ГБ   {2}" -f $m.Name, $m.SizeGb, $m.About)
    }
    Write-Host ""
    Write-Host "Пример: powershell -ExecutionPolicy Bypass -File .\scripts\download-model.ps1 -Model qwen4"
    Write-Host "Basalt models work only on NVIDIA RTX 50xx. GGUF models work on other GPUs too."
    Write-Host ""
}

if ($List) { Show-Catalog; exit 0 }

if ($Model) {
    $pick = $Catalog | Where-Object { $_.Name -eq $Model.Trim().ToLower() } | Select-Object -First 1
    if (-not $pick) {
        Write-Host "Модель '$Model' не найдена в списке." -ForegroundColor Yellow
        Show-Catalog
        exit 1
    }
    $Repo = $pick.Repo
    $File = $pick.File
    $Url = ''
    if (-not $SubDir -and $pick.PSObject.Properties['SubDir'] -and $pick.SubDir) { $SubDir = $pick.SubDir }
    $MmprojFile = if ($pick.PSObject.Properties['Mmproj']) { [string]$pick.Mmproj } else { '' }
    $ExtraFiles = if ($pick.PSObject.Properties['ExtraFiles'] -and $pick.ExtraFiles) { @($pick.ExtraFiles) } else { @() }
    Write-Host ("Selected model: {0} - {1}" -f $pick.Name, $pick.About) -ForegroundColor Cyan
}

if (-not $Url) {
    if (-not $Repo -or -not $File) {
        Write-Host "Укажите -Model <имя>, либо -Repo и -File, либо -Url." -ForegroundColor Yellow
        Show-Catalog
        exit 1
    }
    $Repo = $Repo.Trim('/')
    $encFile = ($File -split '/' | ForEach-Object { [uri]::EscapeDataString($_) }) -join '/'
    $Url = "https://huggingface.co/$Repo/resolve/$Revision/$encFile"
}
if (-not $File) {
    $File = [uri]::UnescapeDataString(([uri]$Url).Segments[-1])
}
$FileName = Split-Path -Leaf ($File -replace '/', '\')

$ext = [System.IO.Path]::GetExtension($FileName).ToLower()
if ($Type -eq 'auto') {
    if ($ext -eq '.basalt') { $Type = 'basalt' }
    elseif ($ext -eq '.gguf') { $Type = 'gguf' }
    else {
        Write-Host "Не могу определить тип файла '$FileName'. Укажите -Type basalt или -Type gguf." -ForegroundColor Yellow
        exit 1
    }
}
$destDir = if ($Type -eq 'basalt') { Join-Path $Root 'Models\Basalt' } else { Join-Path $Root 'Models\GGUF' }
if ($SubDir) { $destDir = Join-Path $destDir $SubDir }
New-Item -ItemType Directory -Force -Path $destDir | Out-Null
$destFile = Join-Path $destDir $FileName

Write-Host "Ссылка:  $Url"
Write-Host "Куда:    $destFile"

if ((Test-Path $destFile) -and -not (Test-Path "$destFile.aria2") -and ((Get-Item $destFile).Length -gt 0)) {
    Write-Host "Файл уже скачан." -ForegroundColor Green
} else {
    $drive = (Get-Item $destDir).PSDrive
    if ($drive) { Write-Host ("Свободно на диске {0}: {1:N1} ГБ" -f $drive.Name, ($drive.Free / 1GB)) }

    $aria = Get-ChildItem -Path (Join-Path $Root 'Tools\aria2') -Filter aria2c.exe -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($aria) {
        Write-Host "Загрузка через aria2 (несколько потоков, с докачкой)..." -ForegroundColor Cyan
        & $aria.FullName --disable-ipv6=true --continue=true --max-connection-per-server=16 --split=16 --min-split-size=16M --file-allocation=none --auto-file-renaming=false --console-log-level=warn --summary-interval=10 --dir=$destDir --out=$FileName $Url
        if ($LASTEXITCODE -ne 0) {
            Write-Host "aria2 не смог скачать файл, пробую встроенный curl.exe..." -ForegroundColor Yellow
            & curl.exe -L --fail --retry 5 --retry-delay 3 -C - -o $destFile $Url
        }
        if ($LASTEXITCODE -ne 0) {
            Write-Host "Загрузка прервана. Запустите эту же команду ещё раз - она продолжится с места остановки." -ForegroundColor Yellow
            exit $LASTEXITCODE
        }
    } else {
        Write-Host "aria2c не найден, использую curl.exe (с докачкой)..." -ForegroundColor Cyan
        & curl.exe -L --fail --retry 5 --retry-delay 3 -C - -o $destFile $Url
        if ($LASTEXITCODE -ne 0) {
            Write-Host "Загрузка прервана. Запустите эту же команду ещё раз - она продолжится с места остановки." -ForegroundColor Yellow
            exit $LASTEXITCODE
        }
    }
    Write-Host ("Готово: {0:N2} ГБ" -f ((Get-Item $destFile).Length / 1GB)) -ForegroundColor Green
}

# Split GGUF models: download the remaining parts into the same subfolder
foreach ($extra in $ExtraFiles) {
    $encExtra = ($extra -split '/' | ForEach-Object { [uri]::EscapeDataString($_) }) -join '/'
    $extraUrl = "https://huggingface.co/$($pick.Repo)/resolve/$Revision/$encExtra"
    Write-Host ""
    Write-Host "Дополнительная часть модели: $extra" -ForegroundColor Cyan
    & $PSCommandPath -Url $extraUrl -SubDir $SubDir -Root $Root -Type $Type
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
}

# Vision models: download mmproj into the same subfolder (sync-models.ps1 attaches it with --mmproj)
if ($MmprojFile) {
    $encMm = ($MmprojFile -split '/' | ForEach-Object { [uri]::EscapeDataString($_) }) -join '/'
    $mmUrl = "https://huggingface.co/$($pick.Repo)/resolve/$Revision/$encMm"
    Write-Host ""
    Write-Host "Vision file (mmproj): $MmprojFile" -ForegroundColor Cyan
    & $PSCommandPath -Url $mmUrl -SubDir $SubDir -Root $Root -Type gguf
    if ($LASTEXITCODE -ne 0) {
        Write-Host "Could not download mmproj. The model will work without image understanding. Run the same command again." -ForegroundColor Yellow
    }
}

$sync = Join-Path $Root 'Router\sync-models.ps1'
if (Test-Path $sync) {
    Write-Host "Refreshing the model list..." -ForegroundColor Cyan
    & powershell -NoProfile -ExecutionPolicy Bypass -File $sync
} else {
    Write-Host "$sync was not found. Run Refresh-Models.bat after installation." -ForegroundColor Yellow
}
Write-Host "If llama-swap is already running, the new model will appear in llama-swap (http://localhost:8085/ui/) and in Goose."
