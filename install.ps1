# Antigravity 官方桌面版深度汉化包安装/还原脚本 (支持 2.31.0+ 自动解包 app.asar)
param(
    [ValidateSet('Install', 'Restore')]
    [string]$Action = 'Install',
    [switch]$Restart,
    [string]$AntigravityPath = "$env:LOCALAPPDATA\Programs\antigravity"
)

$ErrorActionPreference = "Stop"

$resourcesPath = Join-Path $AntigravityPath "resources"
$appDir = Join-Path $resourcesPath "app"
$asarPath = Join-Path $resourcesPath "app.asar"
$asarDisabledPath = Join-Path $resourcesPath "app.asar.disabled"
$asarUnpackedPath = Join-Path $resourcesPath "app.asar.unpacked"
$exePath = Join-Path $AntigravityPath "Antigravity.exe"
$scriptDir = $PSScriptRoot

if (-not (Test-Path $resourcesPath)) {
    Write-Error "未找到 Antigravity 安装目录: $resourcesPath`n请确认 Antigravity 是否安装在默认路径。"
    exit 1
}

function Stop-AntigravityIfNeeded {
    $procs = Get-Process -Name "Antigravity" -ErrorAction SilentlyContinue
    if ($procs) {
        if ($Restart) {
            Write-Host "[*] 正在关闭运行中的 Antigravity 进程以便切换 app.asar..." -ForegroundColor Yellow
            $procs | Stop-Process -Force -ErrorAction SilentlyContinue
            Get-Process -Name "language_server" -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
            Start-Sleep -Milliseconds 1200
            return $true
        } else {
            return $false
        }
    }
    return $true
}

function Test-FileLocked([string]$Path) {
    if (-not (Test-Path $Path)) { return $false }
    try {
        $fs = [System.IO.File]::Open($Path, 'Open', 'ReadWrite', 'None')
        $fs.Close()
        return $false
    } catch {
        return $true
    }
}

if ($Action -eq "Restore") {
    Write-Host "[*] 正在还原 Antigravity 原始英文环境..." -ForegroundColor Yellow
    $canSwap = Stop-AntigravityIfNeeded

    if (Test-Path $asarDisabledPath) {
        if (Test-Path $asarPath) { Remove-Item $asarPath -Force }
        Move-Item -Path $asarDisabledPath -Destination $asarPath -Force
        Write-Host "  -> 已恢复 app.asar" -ForegroundColor Green
    }

    $distPath = Join-Path $appDir "dist"
    if (Test-Path $distPath) {
        $preloadPath = Join-Path $distPath "preload.js"
        $preloadBak = Join-Path $distPath "preload.js.orig.bak"
        $menuPath = Join-Path $distPath "menu.js"
        $menuBak = Join-Path $distPath "menu.js.orig.bak"
        $mainPath = Join-Path $distPath "main.js"
        $mainBak = Join-Path $distPath "main.js.orig.bak"
        if (Test-Path $preloadBak) {
            Copy-Item -Path $preloadBak -Destination $preloadPath -Force
            Write-Host "  -> 已还原 preload.js" -ForegroundColor Green
        }
        if (Test-Path $menuBak) {
            Copy-Item -Path $menuBak -Destination $menuPath -Force
            Write-Host "  -> 已还原 menu.js" -ForegroundColor Green
        }
        if (Test-Path $mainBak) {
            Copy-Item -Path $mainBak -Destination $mainPath -Force
            Write-Host "  -> 已还原 main.js" -ForegroundColor Green
        }
    }

    if ($Restart -and (Test-Path $exePath)) {
        Start-Process -FilePath $exePath
        Write-Host "[✓] 还原完成并已重新启动 Antigravity！" -ForegroundColor Green
    } else {
        Write-Host "[✓] 还原完成！请重启 Antigravity。" -ForegroundColor Green
    }
    exit 0
}

Write-Host "=============================================" -ForegroundColor Cyan
Write-Host "   Antigravity 深度中文汉化包 (v3.11 · 适配 2.40+) 安装器" -ForegroundColor Cyan
Write-Host "=============================================" -ForegroundColor Cyan

# 检查 app.asar 并解包到 resources\app
$needAsarSwap = $false
if (Test-Path $asarPath) {
    $needAsarSwap = $true
    $appDistCheck = Join-Path $appDir "dist\preload.js"
    $asarTime = (Get-Item $asarPath).LastWriteTime
    $needExtract = (-not (Test-Path $appDistCheck)) -or ((Get-Item $appDistCheck).LastWriteTime -lt $asarTime)
    if ($needExtract) {
        Write-Host "[*] 检测到新版 app.asar ($((Get-Item $asarPath).Length) 字节)，正在纯本地解包..." -ForegroundColor Yellow
        $unpacker = Join-Path $scriptDir "asar-unpack.js"
        $nodeCmd = Get-Command node -ErrorAction SilentlyContinue
        if ($nodeCmd) {
            & $nodeCmd.Source $unpacker $asarPath $appDir
        } elseif (Test-Path $exePath) {
            $prevEran = $env:ELECTRON_RUN_AS_NODE
            $env:ELECTRON_RUN_AS_NODE = "1"
            try {
                & $exePath $unpacker $asarPath $appDir
            } finally {
                if ($null -eq $prevEran) {
                    Remove-Item Env:\ELECTRON_RUN_AS_NODE -ErrorAction SilentlyContinue
                } else {
                    $env:ELECTRON_RUN_AS_NODE = $prevEran
                }
            }
        } else {
            Write-Error "未找到 Node.js 或 Antigravity.exe，无法解包 app.asar！"
            exit 1
        }
        if ($LASTEXITCODE -ne 0) {
            Write-Error "解包 app.asar 失败！"
            exit 1
        }
        if (Test-Path $asarUnpackedPath) {
            Copy-Item -Path (Join-Path $asarUnpackedPath "*") -Destination $appDir -Recurse -Force
            Write-Host "[*] 已合并 app.asar.unpacked 依赖文件。" -ForegroundColor Gray
        }
    } else {
        Write-Host "[*] resources\app 已是当前版本解包目录，直接执行汉化注入。" -ForegroundColor Gray
    }
} elseif (-not (Test-Path (Join-Path $appDir "dist"))) {
    Write-Error "未找到 resources\app\dist 或 resources\app.asar，无法继续。"
    exit 1
}

$distPath = Join-Path $appDir "dist"
$preloadPath = Join-Path $distPath "preload.js"
$preloadBak = Join-Path $distPath "preload.js.orig.bak"
$menuPath = Join-Path $distPath "menu.js"
$menuBak = Join-Path $distPath "menu.js.orig.bak"
$mainPath = Join-Path $distPath "main.js"
$mainBak = Join-Path $distPath "main.js.orig.bak"
$i18nDir = Join-Path $distPath "i18n"

# 1. 备份原始文件（若尚未备份或原文件刚由新版解包产生）
if (-not (Test-Path $preloadBak)) {
    Copy-Item -Path $preloadPath -Destination $preloadBak -Force
    Write-Host "[*] 已创建 preload.js 原始备份: preload.js.orig.bak" -ForegroundColor Gray
}
if (-not (Test-Path $menuBak)) {
    Copy-Item -Path $menuPath -Destination $menuBak -Force
    Write-Host "[*] 已创建 menu.js 原始备份: menu.js.orig.bak" -ForegroundColor Gray
}
if ((Test-Path $mainPath) -and (-not (Test-Path $mainBak))) {
    Copy-Item -Path $mainPath -Destination $mainBak -Force
    Write-Host "[*] 已创建 main.js 原始备份: main.js.orig.bak" -ForegroundColor Gray
}

# 2. 拷贝 i18n 模块文件
if (-not (Test-Path $i18nDir)) {
    New-Item -ItemType Directory -Path $i18nDir -Force | Out-Null
}
Copy-Item -Path (Join-Path $scriptDir "zh-CN.js") -Destination (Join-Path $i18nDir "zh-CN.js") -Force
Copy-Item -Path (Join-Path $scriptDir "menu.js") -Destination (Join-Path $i18nDir "menu.js") -Force
Write-Host "[*] 已更新 i18n 词典及菜单模块文件。" -ForegroundColor Green

# 3. 清理旧汉化标记（保留其他扩展注入块）并打包最新纯沙盒汉化引擎到 preload.js
$zhCNContent = Get-Content (Join-Path $scriptDir "zh-CN.js") -Raw -Encoding utf8
$zhCNContent = $zhCNContent.Replace('"use strict";', '')
$zhCNContent = [System.Text.RegularExpressions.Regex]::Replace($zhCNContent, 'module\.exports\s*=\s*\{[\s\S]*?\};?', '')

$preloadContent = Get-Content $preloadPath -Raw -Encoding utf8
$startMark = "/* __AG_CHINESE_PACK_START__ */"
$endMark = "/* __AG_CHINESE_PACK_END__ */"
$sIdx = $preloadContent.IndexOf($startMark)
$eIdx = $preloadContent.IndexOf($endMark)
if ($sIdx -ge 0 -and $eIdx -gt $sIdx) {
    $before = $preloadContent.Substring(0, $sIdx).TrimEnd()
    $after = $preloadContent.Substring($eIdx + $endMark.Length).TrimStart()
    $preloadContent = if ($after) { "$before`n`n$after" } else { $before }
} else {
    foreach ($oldMarker in @(
        "// ========================================================",
        "// Antigravity Chinese Localization Pack",
        "// Antigravity Chinese Localization Engine"
    )) {
        $idx = $preloadContent.IndexOf($oldMarker)
        if ($idx -ne -1) {
            $nextMarkerIdx = $preloadContent.IndexOf("/* __AG_", $idx + 1)
            if ($nextMarkerIdx -gt $idx) {
                $preloadContent = $preloadContent.Substring(0, $idx).TrimEnd() + "`n`n" + $preloadContent.Substring($nextMarkerIdx).TrimStart()
            } else {
                $preloadContent = $preloadContent.Substring(0, $idx).TrimEnd()
            }
            break
        }
    }
}

$bundleEngine = @"


$startMark
// ========================================================
// === Antigravity Chinese Localization Engine v3.11    ===
// === Pure Sandboxed Bundle (Zero External Dependency) ===
// ========================================================
(function() {
  try {
    if (typeof window !== "undefined" && typeof window.__AGY_I18N_STOP__ === "function") {
      window.__AGY_I18N_STOP__();
    }
  } catch {}
$zhCNContent

  // 保护模型选择器、思考等级及外部扩展区域，避免影响下拉选项与扩展识别
  const THINKING_SELECTOR = '[data-testid="model-selector-trigger"], [data-testid="model-selector-panel"], [data-testid="model-selector-effort-group"], [data-testid="model-selector-effort-option"], [data-effort], [data-testid="model-selector-item"], [data-testid="model-selector-custom-item"], .ces-ag-section, .ces-ag-effort-row, .ces-set, .ces-inline, .ces-root, [data-ces-effort-row]';
  const THINKING_LABEL_RE = /^(Off|Low|Medium|High|Extra|Max|XHigh|Extra\s+High|Minimal)(\s+Thinking)?$/i;

  function translateText(text) {
    if (!text || typeof text !== "string") return text;
    const trimmed = text.trim();
    if (!trimmed) return text;

    // 0. 思考等级与模型触发标签永远保持原样
    if (THINKING_LABEL_RE.test(trimmed) || /^Select model,\s*current:/i.test(trimmed)) {
      return text;
    }

    // 1. 精确匹配
    if (dictionary[trimmed]) {
      return text.replace(trimmed, dictionary[trimmed]);
    }

    // 2. 大小写不敏感匹配
    const lower = trimmed.toLowerCase();
    if (dictionaryLower[lower]) {
      return text.replace(trimmed, dictionaryLower[lower]);
    }

    // 3. 动态正则规则匹配
    for (let i = 0; i < dynamicRegexRules.length; i++) {
      const rule = dynamicRegexRules[i];
      if (rule.regex.test(trimmed)) {
        const res = trimmed.replace(rule.regex, rule.replace);
        return text.replace(trimmed, res);
      }
    }

    // 4. 标点符号剥离与智能还原
    const puncMatch = trimmed.match(/^(.+?)([:\.\?!…]+|\.\.\.)$/);
    if (puncMatch) {
      const core = puncMatch[1].trim();
      const punc = puncMatch[2];
      const coreLower = core.toLowerCase();
      const coreTrans = dictionary[core] || dictionaryLower[coreLower] || coreWords[coreLower];
      if (coreTrans) {
        let zhPunc = punc;
        if (punc === ":") zhPunc = "：";
        else if (punc === "?") zhPunc = "？";
        else if (punc === "!") zhPunc = "！";
        else if (punc === ".") zhPunc = "。";
        return text.replace(trimmed, coreTrans + zhPunc);
      }
    }

    // 5. 简短核心词条匹配
    if (coreWords[lower]) {
      return text.replace(trimmed, coreWords[lower]);
    }

    return text;
  }

  function processNode(node) {
    if (!node) return;
    if (node.nodeType === 3) {
      const parent = node.parentElement;
      if (parent && parent.closest) {
        if (parent.closest("style, script, noscript, code, .shiki, .monaco-editor, .xterm, [data-no-translate]")) return;
        if (parent.closest(THINKING_SELECTOR)) return;
        if (parent.closest("pre, [data-testid='planner-response-text'], [data-testid='progress-update-response-text']") && !parent.closest("button, [role='button']")) return;
      }
      // 特殊处理卡片翻页计数器 ("Card " + m+1 + " of " + l)
      if (parent && parent.closest && parent.closest('[data-testid="card-deck-counter"]')) {
        if (node.textContent === "Card ") { node.textContent = "第 "; return; }
        if (node.textContent === " of ") { node.textContent = " / "; return; }
      }
      const val = node.textContent;
      const trans = translateText(val);
      if (trans !== val) node.textContent = trans;
      return;
    }
    if (node.nodeType === 1) {
      const tag = node.tagName;
      if (tag === "SCRIPT" || tag === "STYLE" || tag === "NOSCRIPT" || tag === "CODE") return;
      if (node.hasAttribute && node.hasAttribute("data-no-translate")) return;
      if (node.matches && node.matches(THINKING_SELECTOR)) return;
      if (node.closest && node.closest(THINKING_SELECTOR)) return;
      if (node.classList && (node.classList.contains("monaco-editor") || node.classList.contains("xterm") || node.classList.contains("shiki"))) return;

      if (node.placeholder) {
        const tp = translateText(node.placeholder);
        if (tp !== node.placeholder) node.placeholder = tp;
      }
      if (node.title) {
        const tt = translateText(node.title);
        if (tt !== node.title) node.title = tt;
      }
      if (node.getAttribute) {
        const aria = node.getAttribute("aria-label");
        if (aria) {
          const ta = translateText(aria);
          if (ta !== aria) node.setAttribute("aria-label", ta);
        }
        const alt = node.getAttribute("alt");
        if (alt) {
          const tal = translateText(alt);
          if (tal !== alt) node.setAttribute("alt", tal);
        }
      }

      const children = node.childNodes;
      for (let i = 0; i < children.length; i++) {
        processNode(children[i]);
      }
    }
  }

  let isObserving = false;
  const observer = new MutationObserver((mutations) => {
    for (let i = 0; i < mutations.length; i++) {
      const m = mutations[i];
      if (m.type === "childList") {
        const added = m.addedNodes;
        for (let j = 0; j < added.length; j++) processNode(added[j]);
      } else if (m.type === "characterData") {
        processNode(m.target);
      } else if (m.type === "attributes") {
        const el = m.target;
        if (el.matches && el.matches(THINKING_SELECTOR)) continue;
        if (el.closest && el.closest(THINKING_SELECTOR)) continue;
        const attr = m.attributeName;
        if (attr === "aria-label" && el.getAttribute) {
          const a = el.getAttribute("aria-label");
          const ta = translateText(a);
          if (ta !== a) el.setAttribute("aria-label", ta);
        } else if (attr === "title" && el.title) {
          const t = el.title;
          const tt = translateText(t);
          if (tt !== t) el.title = tt;
        } else if (attr === "placeholder" && el.placeholder) {
          const p = el.placeholder;
          const tp = translateText(p);
          if (tp !== p) el.placeholder = tp;
        }
      }
    }
  });

  function startTranslation() {
    if (typeof document === "undefined" || !document.body) return;
    processNode(document.body);
    if (!isObserving) {
      observer.observe(document.body, {
        childList: true,
        subtree: true,
        characterData: true,
        attributes: true,
        attributeFilter: ["title", "aria-label", "placeholder", "alt"]
      });
      isObserving = true;
    }
  }

  if (typeof window !== "undefined") {
    window.__AGY_I18N_STOP__ = function() {
      try { observer.disconnect(); isObserving = false; } catch {}
    };
  }

  if (typeof document !== "undefined") {
    if (document.readyState === "complete" || document.readyState === "interactive") {
      startTranslation();
    } else {
      document.addEventListener("DOMContentLoaded", startTranslation);
    }
    window.addEventListener("load", startTranslation);
    let checks = 0;
    const interval = setInterval(() => {
      startTranslation();
      checks++;
      if (checks > 12) clearInterval(interval);
    }, 500);
  }
})();
$endMark
"@

$finalPreload = $preloadContent + $bundleEngine + "`n"
[System.IO.File]::WriteAllText($preloadPath, $finalPreload, [System.Text.Encoding]::UTF8)
Write-Host "[*] 已将汉化引擎打包至 preload.js。" -ForegroundColor Green

# 4. 安全更新 menu.js
$menuContent = Get-Content $menuPath -Raw -Encoding utf8
foreach ($oldMenuMarker in @(
    "// Antigravity Chinese Localization Pack - Menu & Dialogs",
    "// Antigravity Chinese Localization Engine - Menu"
)) {
    $idxMenu = $menuContent.IndexOf($oldMenuMarker)
    if ($idxMenu -ne -1) {
        $menuContent = $menuContent.Substring(0, $idxMenu).TrimEnd()
        break
    }
}

$menuHook = @"


// Antigravity Chinese Localization Pack - Menu & Dialogs
try {
  require('./i18n/menu.js');
} catch (e) {
  console.error('[i18n] Failed to hook Chinese menu localization:', e);
}
"@

$finalMenu = $menuContent + $menuHook + "`n"
[System.IO.File]::WriteAllText($menuPath, $finalMenu, [System.Text.Encoding]::UTF8)
Write-Host "[*] 已挂载主进程菜单与对话框汉化模块至 menu.js。" -ForegroundColor Green

# 5. 切换 app.asar -> app.asar.disabled（让 Electron 加载解包后的 resources\app）
if ($needAsarSwap) {
    $stopped = Stop-AntigravityIfNeeded
    if ($stopped -and (-not (Test-FileLocked $asarPath))) {
        if (Test-Path $asarDisabledPath) { Remove-Item $asarDisabledPath -Force }
        Move-Item -Path $asarPath -Destination $asarDisabledPath -Force
        Write-Host "[*] 已将 app.asar 重命名为 app.asar.disabled（已激活汉化目录）。" -ForegroundColor Green
    } else {
        Write-Host "=============================================" -ForegroundColor Yellow
        Write-Host "[!] 解包与汉化补丁已准备就绪，但当前 Antigravity 正在运行并锁定了 app.asar。" -ForegroundColor Yellow
        Write-Host "    请关闭 Antigravity 后运行以下脚本（或直接双击 一键汉化并重启.bat）完成切换：" -ForegroundColor Yellow
        Write-Host "    powershell -ExecutionPolicy Bypass -File `"$PSCommandPath`" -Restart" -ForegroundColor White
        Write-Host "=============================================" -ForegroundColor Yellow
        exit 0
    }
}

Write-Host "=============================================" -ForegroundColor Cyan
Write-Host "[✓] Antigravity 深度汉化包安装成功！" -ForegroundColor Green
if ($Restart -and (Test-Path $exePath)) {
    Write-Host "[*] 正在重新启动 Antigravity..." -ForegroundColor Cyan
    Stop-AntigravityIfNeeded | Out-Null
    Start-Process -FilePath $exePath
} else {
    Write-Host "    请重启 Antigravity（或运行中的窗口按 Ctrl+R）即可体验完整中文界面。" -ForegroundColor Cyan
}
Write-Host "=============================================" -ForegroundColor Cyan
