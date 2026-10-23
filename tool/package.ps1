param([string]$OutputDirectory)
$ErrorActionPreference = 'Stop'
$nookraProjectRoot = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
if (-not $OutputDirectory) { $OutputDirectory = Join-Path $nookraProjectRoot 'dist' }
New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$nookraArchivePath = Join-Path $OutputDirectory ('Nookra-source-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '.zip')
Add-Type -AssemblyName System.IO.Compression.FileSystem
$nookraArchive = [System.IO.Compression.ZipFile]::Open($nookraArchivePath, [System.IO.Compression.ZipArchiveMode]::Create)
$nookraSkippedDirectories = @('node_modules','build','dist','.git','.dart_tool','.idea','.gradle','.kotlin','.tool-cache','.firebase','.symlinks','Pods','ephemeral')
function Add-NookraDirectory([string]$Directory) {
  foreach ($nookraItem in Get-ChildItem -LiteralPath $Directory -Force) {
    if ($nookraItem.PSIsContainer) {
      if ($nookraItem.Name -in $nookraSkippedDirectories -or ($nookraItem.Attributes -band [IO.FileAttributes]::ReparsePoint)) { continue }
      Add-NookraDirectory $nookraItem.FullName
      continue
    }
    $nookraRelative = $nookraItem.FullName.Substring($nookraProjectRoot.Length + 1).Replace('\', '/')
    $nookraExcludeFile = $nookraRelative -match '(^|/)(\.firebaserc|\.flutter-plugins-dependencies|local\.properties|key\.properties|\.env[^/]*|Generated\.xcconfig|flutter_export_environment\.sh|CLOUD_STATUS\.json)$|\.local\.(json|plist)$|service-account|\.jks$|\.keystore$|\.log$'
    if (-not $nookraExcludeFile) {
      [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile($nookraArchive,$nookraItem.FullName,$nookraRelative,[System.IO.Compression.CompressionLevel]::Optimal) | Out-Null
    }
  }
}
try { Add-NookraDirectory $nookraProjectRoot } finally { $nookraArchive.Dispose() }
Write-Output $nookraArchivePath
