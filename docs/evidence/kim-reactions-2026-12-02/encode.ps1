param([string]$FfmpegPath,[string]$BeforeDir,[string]$AfterDir,[string]$OutputDir=$PSScriptRoot)
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Drawing
function Write-Banner([string]$Path,[int]$Width) {
    $bitmap=New-Object System.Drawing.Bitmap($Width,52)
    $graphics=[System.Drawing.Graphics]::FromImage($bitmap)
    $graphics.Clear([System.Drawing.Color]::FromArgb(20,26,30))
    $font=New-Object System.Drawing.Font('Arial',22)
    $graphics.DrawString('BEFORE - PR15 daae4ad',$font,[System.Drawing.Brushes]::White,20,8)
    $graphics.DrawString('AFTER - Kim reactions',$font,[System.Drawing.Brushes]::White,($Width/2+20),8)
    $bitmap.Save($Path,[System.Drawing.Imaging.ImageFormat]::Png)
    $font.Dispose(); $graphics.Dispose(); $bitmap.Dispose()
}
Write-Banner "$OutputDir/banner.png" 2560
Write-Banner "$OutputDir/banner-face.png" 1920
$ErrorActionPreference='Continue' # Windows PowerShell treats native stderr as error records.
& $FfmpegPath -y -framerate 30 -i "$BeforeDir/f%05d.jpg" -framerate 30 -i "$AfterDir/f%05d.jpg" -i "$OutputDir/banner.png" -filter_complex '[0:v][1:v]hstack=inputs=2,pad=iw:ih+52:0:52[v];[v][2:v]overlay=0:0[out]' -map '[out]' -c:v libx264 -crf 20 -pix_fmt yuv420p -movflags +faststart "$OutputDir/kim-before-after.mp4"
if($LASTEXITCODE -ne 0){throw 'Comparison encode failed'}
& $FfmpegPath -y -ss 8.9 -i "$OutputDir/kim-before-after.mp4" -i "$OutputDir/banner-face.png" -t 11.4 -filter_complex '[0:v]split=2[a][b];[a]crop=320:240:480:202,scale=960:720[l];[b]crop=320:240:1760:202,scale=960:720[r];[l][r]hstack=inputs=2,pad=iw:ih+52:0:52[v];[v][1:v]overlay=0:0[out]' -map '[out]' -c:v libx264 -crf 18 -pix_fmt yuv420p -movflags +faststart "$OutputDir/kim-face-before-after.mp4"
if($LASTEXITCODE -ne 0){throw 'Face encode failed'}
