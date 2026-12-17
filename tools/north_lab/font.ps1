$ErrorActionPreference = 'Stop'
$zipFile = Join-Path $PSScriptRoot 'source/fusion-pixel-12.zip'
$art = Join-Path $PSScriptRoot 'art'
$version = '2026.11.10'
if (-not (Test-Path -LiteralPath $zipFile)) {
    $url = "https://github.com/TakWolf/fusion-pixel-font/releases/download/$version/fusion-pixel-font-12px-monospaced-ttf-v$version.zip"
    Invoke-WebRequest -Uri $url -OutFile $zipFile -UseBasicParsing
}
if ((Get-FileHash -LiteralPath $zipFile).Hash -ne '2D13900C20B57A01C00EEA13B1F050A96A3392D1DB7FBF2B1B6B8AEE59CA7859') {
    throw 'Unexpected Fusion Pixel Font archive'
}
Add-Type -AssemblyName System.IO.Compression.FileSystem
$zip = [IO.Compression.ZipFile]::OpenRead($zipFile)
try {
    foreach ($name in @('fusion-pixel-12px-monospaced-zh_hans.ttf','OFL.txt','LICENSES/ark-pixel/OFL.txt','LICENSES/cubic-11/OFL.txt','LICENSES/galmuri/LICENSE.txt')) {
        $target = Join-Path $art $name
        [IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($target)) | Out-Null
        [IO.Compression.ZipFileExtensions]::ExtractToFile($zip.GetEntry($name),$target,$true)
    }
} finally {
    $zip.Dispose()
}
