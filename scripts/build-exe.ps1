param(
    [string]$Version = "3.11",
    [string]$OutDir = ""
)

$ErrorActionPreference = "Stop"
$repoDir = Split-Path $PSScriptRoot -Parent
if ([string]::IsNullOrWhiteSpace($OutDir)) {
    $OutDir = Join-Path $repoDir "dist"
}
New-Item -ItemType Directory -Path $OutDir -Force | Out-Null

$csc = Join-Path $env:WINDIR "Microsoft.NET\Framework64\v4.0.30319\csc.exe"
if (-not (Test-Path $csc)) {
    Write-Error "未找到 .NET Framework 4.x csc.exe: $csc"
    exit 1
}

$srcCs = Join-Path $repoDir "src\SetupLauncher.cs"
$outExe = Join-Path $OutDir "Antigravity-Chinese-Pack-v$Version-Setup.exe"

$resFiles = @("install.ps1", "asar-unpack.js", "menu.js", "zh-CN.js")
$resArgs = @()
foreach ($rf in $resFiles) {
    $fp = Join-Path $repoDir $rf
    if (-not (Test-Path $fp)) {
        Write-Error "缺少打包资源文件: $fp"
        exit 1
    }
    $resArgs += "/resource:`"$fp`",$rf"
}

$cscArgs = @(
    "/nologo",
    "/target:exe",
    "/platform:anycpu",
    "/optimize+",
    "/utf8output",
    "/out:`"$outExe`""
) + $resArgs + @("`"$srcCs`"")

Write-Host "[*] 正在编译单文件安装包: $outExe" -ForegroundColor Cyan
& $csc @cscArgs
if ($LASTEXITCODE -ne 0) {
    Write-Error "csc.exe 编译失败！"
    exit 1
}

Write-Host "[✓] 打包完成: $outExe ($((Get-Item $outExe).Length) 字节)" -ForegroundColor Green
