# 스프라이트 시트 → 개별 PNG 분할 스크립트
# 사용법: 프로젝트 폴더에서 powershell -ExecutionPolicy Bypass -File slice-sprites.ps1

Add-Type -AssemblyName System.Drawing
$dir = $PSScriptRoot
$outRoot = Join-Path $dir "sprites"

function Save-Crop($Source, [int]$X, [int]$Y, [int]$W, [int]$H, $Path) {
  if ($W -le 0 -or $H -le 0) { return }
  $rect = New-Object System.Drawing.Rectangle($X, $Y, $W, $H)
  $crop = $Source.Clone($rect, $Source.PixelFormat)
  $dir = Split-Path $Path -Parent
  if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
  $crop.Save($Path, [System.Drawing.Imaging.ImageFormat]::Png)
  $crop.Dispose()
}

# 파일 크기로 시트 식별 (1024x1024 원본 캐릭터 시트 제외)
$sheets = @{}
Get-ChildItem $dir -Filter "*.png" | ForEach-Object {
  $img = [System.Drawing.Bitmap]::FromFile($_.FullName)
  $key = "{0}x{1}" -f $img.Width, $img.Height
  if (-not $sheets.ContainsKey($key)) { $sheets[$key] = $_.FullName }
  $img.Dispose()
}

if (Test-Path $outRoot) { Remove-Item $outRoot -Recurse -Force }
$bbiaDir = Join-Path $outRoot "bbia"
$oreDir  = Join-Path $outRoot "ore"
New-Item -ItemType Directory -Path $bbiaDir, $oreDir -Force | Out-Null

# 1. 정면 310x530 — 위: 삐아, 아래: 오르
$front = [System.Drawing.Bitmap]::FromFile($sheets["310x530"])
$fh = [int]([math]::Floor($front.Height / 2))
Save-Crop $front 0 0 $front.Width $fh (Join-Path $bbiaDir "front.png")
Save-Crop $front 0 $fh $front.Width ($front.Height - $fh) (Join-Path $oreDir "front.png")
$front.Dispose()

# 2. 달리기 758x329 — 5열×2행 (위: 삐아, 아래: 오르)
$run = [System.Drawing.Bitmap]::FromFile($sheets["758x329"])
$cellW = [int]([math]::Floor($run.Width / 5))
$cellH = [int]([math]::Floor($run.Height / 2))
for ($c = 0; $c -lt 5; $c++) {
  $x = $c * $cellW
  $w = if ($c -eq 4) { $run.Width - $x } else { $cellW }
  Save-Crop $run $x 0 $w $cellH (Join-Path $bbiaDir "run_$c.png")
  Save-Crop $run $x $cellH $w ($run.Height - $cellH) (Join-Path $oreDir "run_$c.png")
}
$run.Dispose()

# 3. 회복 1347x185 — 6열 (0~2: 삐아, 3~5: 오르)
$rec = [System.Drawing.Bitmap]::FromFile($sheets["1347x185"])
$cellW = [int]([math]::Floor($rec.Width / 6))
for ($i = 0; $i -lt 3; $i++) {
  Save-Crop $rec ($i * $cellW) 0 $cellW $rec.Height (Join-Path $bbiaDir "recovery_$i.png")
  $c = $i + 3
  $x = $c * $cellW
  $w = if ($c -eq 5) { $rec.Width - $x } else { $cellW }
  Save-Crop $rec $x 0 $w $rec.Height (Join-Path $oreDir "recovery_$i.png")
}
$rec.Dispose()

# 4. 장애물 989x252 — 5열×2행 (위: 삐아, 아래: 오르)
$hit = [System.Drawing.Bitmap]::FromFile($sheets["989x252"])
$cellW = [int]([math]::Floor($hit.Width / 5))
$cellH = [int]([math]::Floor($hit.Height / 2))
for ($c = 0; $c -lt 5; $c++) {
  $x = $c * $cellW
  $w = if ($c -eq 4) { $hit.Width - $x } else { $cellW }
  Save-Crop $hit $x 0 $w $cellH (Join-Path $bbiaDir "hit_$c.png")
  Save-Crop $hit $x $cellH $w ($hit.Height - $cellH) (Join-Path $oreDir "hit_$c.png")
}
$hit.Dispose()

$count = (Get-ChildItem $outRoot -Recurse -Filter "*.png").Count
Write-Host "완료: sprites/ ($count files)"
