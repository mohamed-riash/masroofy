# Publishes the current version of Masroofy:
#   1. builds the signed release APK (arm64),
#   2. creates the GitHub release v<version> on the pushed HEAD commit, with
#      the CHANGELOG section as notes and the APK attached as masroofy.apk,
#   3. deploys the download page in download/ and version.json (which the
#      app checks for updates) to Firebase Hosting:
#      https://masroofyapp.web.app
#
#   powershell -File tool/release.ps1              # everything
#   powershell -File tool/release.ps1 -SkipBuild   # reuse the last APK
#   powershell -File tool/release.ps1 -PageOnly    # only redeploy the page
#   powershell -File tool/release.ps1 -Required    # older builds must update
#
# Before running: bump `version:` in pubspec.yaml and kAppVersion
# (lib/core/app_version.dart), add a
# CHANGELOG entry, commit and push. Android installs an update over the old
# app only when its versionCode is higher and it is signed with the same
# upload key (android/key.properties).
#
# Needs: flutter, firebase CLI (logged in), git with GitHub credentials.

param([switch]$SkipBuild, [switch]$PageOnly, [switch]$Required)

$ErrorActionPreference = 'Stop'
Set-Location (Join-Path $PSScriptRoot '..')

$repo = 'mohamed-riash/masroofy'
$apk = 'build/app/outputs/flutter-apk/app-release.apk'
$assetName = 'masroofy.apk'

$version = (Select-String -Path 'pubspec.yaml' -Pattern '^version:\s*([^+\s]+)').Matches[0].Groups[1].Value
$tag = "v$version"

function Get-GitHubToken {
  # Windows PowerShell mangles text piped into native commands (git then
  # reports "missing protocol field"), so feed git a file through cmd.
  $request = [IO.Path]::GetTempFileName()
  [IO.File]::WriteAllText($request, "protocol=https`nhost=github.com`n`n")
  try { $out = cmd /c "git credential fill < `"$request`"" }
  finally { Remove-Item $request }
  $line = $out | Where-Object { $_ -like 'password=*' } | Select-Object -First 1
  if (-not $line) { throw 'No GitHub credentials found in git credential manager.' }
  return $line.Substring('password='.Length)
}

# Release notes: this version's section of CHANGELOG.md (also in version.json).
$changelog = [IO.File]::ReadAllText((Resolve-Path 'CHANGELOG.md'), [Text.Encoding]::UTF8)
$m = [regex]::Match($changelog, "(?ms)^## $([regex]::Escape($version))\b[^\n]*\n(.*?)(?=^## |\z)")
if (-not $m.Success) { throw "CHANGELOG.md has no '## $version' section." }
$title = ($m.Value -split "`n")[0].TrimStart('#', ' ').Trim()
$notes = $m.Groups[1].Value.Trim()

if (-not $PageOnly) {
  if (-not (Test-Path 'android/key.properties')) {
    throw 'android/key.properties is missing: the APK would be signed with the debug key.'
  }
  if (git status --porcelain --untracked-files=no) {
    throw 'Commit your changes first: the release is created on the pushed HEAD commit.'
  }
  $head = (git rev-parse HEAD).Trim()
  git fetch -q origin
  if (-not (git branch -r --contains $head)) {
    throw "HEAD $head is not pushed to GitHub yet."
  }

  if (-not $SkipBuild) {
    # arm64 covers practically every phone that runs Android 7+, at about a
    # third of the size of a universal APK.
    flutter build apk --release --target-platform android-arm64
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
  }
  if (-not (Test-Path $apk)) { throw "$apk not found: run without -SkipBuild." }

  $headers = @{
    Authorization = "Bearer $(Get-GitHubToken)"
    Accept = 'application/vnd.github+json'
    'X-GitHub-Api-Version' = '2022-11-28'
  }
  [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

  try {
    $release = Invoke-RestMethod -Headers $headers "https://api.github.com/repos/$repo/releases/tags/$tag"
    Write-Host "Release $tag exists; replacing its APK."
  } catch {
    $body = @{ tag_name = $tag; target_commitish = $head; name = $title; body = $notes } | ConvertTo-Json
    $release = Invoke-RestMethod -Method Post -Headers $headers -ContentType 'application/json; charset=utf-8' `
      -Body ([Text.Encoding]::UTF8.GetBytes($body)) "https://api.github.com/repos/$repo/releases"
    Write-Host "Created release $tag."
  }

  foreach ($asset in $release.assets) {
    if ($asset.name -eq $assetName) {
      Invoke-RestMethod -Method Delete -Headers $headers "https://api.github.com/repos/$repo/releases/assets/$($asset.id)" | Out-Null
    }
  }
  $uploadUrl = $release.upload_url -replace '\{.*\}$', ''
  Invoke-RestMethod -Method Post -Headers $headers -ContentType 'application/vnd.android.package-archive' `
    -InFile $apk "${uploadUrl}?name=$assetName" | Out-Null
  Write-Host "Uploaded $assetName to $tag."
}

if (-not (Test-Path $apk)) { throw "$apk not found: the page shows its size and checksum." }

$sizeMb = '{0:N1}' -f ((Get-Item $apk).Length / 1MB)
$sha256 = (Get-FileHash $apk -Algorithm SHA256).Hash.ToLower()

$site = 'build/download_site'
if (Test-Path $site) { Remove-Item $site -Recurse -Force }
Copy-Item 'download' $site -Recurse

$page = (Resolve-Path (Join-Path $site 'index.html')).Path
$html = [IO.File]::ReadAllText($page, [Text.Encoding]::UTF8)
$html = $html.
  Replace('{{APK_URL}}', "https://github.com/$repo/releases/download/$tag/$assetName").
  Replace('{{RELEASES_URL}}', "https://github.com/$repo/releases").
  Replace('{{VERSION}}', $version).
  Replace('{{SIZE}}', $sizeMb).
  Replace('{{SHA256}}', $sha256).
  Replace('{{YEAR}}', (Get-Date).Year.ToString())
[IO.File]::WriteAllText($page, $html, (New-Object Text.UTF8Encoding $false))

# version.json: the app checks it at launch and in the background, and offers
# the update. min_version forces older builds to update: -Required sets it to
# this version; otherwise the live value carries over, so a required update
# stays required after later optional ones.
$minVersion = ''
if ($Required) {
  $minVersion = $version
} else {
  try {
    $live = Invoke-RestMethod 'https://masroofyapp.web.app/version.json'
    if ($live.min_version) { $minVersion = [string]$live.min_version }
  } catch {
    Write-Host 'No live version.json yet; min_version stays empty.'
  }
}
$manifest = [ordered]@{
  version = $version
  min_version = $minVersion
  url = 'https://masroofyapp.web.app'
  apk = "https://github.com/$repo/releases/download/$tag/$assetName"
  title = $title
  notes = $notes
} | ConvertTo-Json
[IO.File]::WriteAllText((Join-Path (Resolve-Path $site) 'version.json'), $manifest, (New-Object Text.UTF8Encoding $false))

firebase deploy --only hosting
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
Write-Host "Masroofy $version ($sizeMb MB) is live: https://masroofyapp.web.app"
