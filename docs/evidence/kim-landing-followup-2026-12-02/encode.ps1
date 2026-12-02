param([string]$FfmpegPath,[string]$BeforeDir,[string]$AfterDir,[string]$OutputDir=$PSScriptRoot)
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Drawing
function Banner([string]$Path,[int]$Width) {
    $bitmap=New-Object System.Drawing.Bitmap($Width,52)
    $graphics=[System.Drawing.Graphics]::FromImage($bitmap)
    $graphics.Clear([System.Drawing.Color]::FromArgb(20,26,30))
    $font=New-Object System.Drawing.Font('Arial',22)
    $graphics.DrawString('BEFORE - PR16 81d6ec2',$font,[System.Drawing.Brushes]::White,20,8)
    $graphics.DrawString('AFTER - landing follow-up',$font,[System.Drawing.Brushes]::White,($Width/2+20),8)
    $bitmap.Save($Path,[System.Drawing.Imaging.ImageFormat]::Png)
    $font.Dispose(); $graphics.Dispose(); $bitmap.Dispose()
}
Banner "$OutputDir/banner.png" 2560
Banner "$OutputDir/banner-shoes.png" 1920
$ErrorActionPreference='Continue'
& $FfmpegPath -y -framerate 30 -start_number 590 -i "$BeforeDir/f%05d.jpg" -framerate 30 -start_number 590 -i "$AfterDir/f%05d.jpg" -i "$OutputDir/banner.png" -filter_complex '[0:v][1:v]hstack=inputs=2,pad=iw:ih+52:0:52[v];[v][2:v]overlay=0:0[out]' -map '[out]' -c:v libx264 -crf 18 -pix_fmt yuv420p -movflags +faststart "$OutputDir/kim-landing-before-after.mp4"
if($LASTEXITCODE -ne 0){throw 'Main encode failed'}
& $FfmpegPath -y -ss 1.6 -i "$OutputDir/kim-landing-before-after.mp4" -i "$OutputDir/banner-shoes.png" -filter_complex '[0:v]split=2[a][b];[a]crop=512:320:384:272,scale=960:600[l];[b]crop=512:320:1664:272,scale=960:600[r];[l][r]hstack=inputs=2,pad=iw:ih+52:0:52[v];[v][1:v]overlay=0:0[out]' -map '[out]' -c:v libx264 -crf 18 -pix_fmt yuv420p -movflags +faststart "$OutputDir/kim-shoes-before-after.mp4"
if($LASTEXITCODE -ne 0){throw 'Shoe encode failed'}
