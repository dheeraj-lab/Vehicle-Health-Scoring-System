$ErrorActionPreference = 'Stop'
$InstallDir = "C:\src"

if (-Not (Test-Path -Path $InstallDir)) {
    New-Item -ItemType Directory -Force -Path $InstallDir | Out-Null
}

$ZipPath = "$InstallDir\flutter.zip"

Write-Host "Downloading Flutter SDK... This may take a few minutes."
# Using a specific stable release URL
Invoke-WebRequest -Uri "https://storage.googleapis.com/flutter_infra_release/releases/stable/windows/flutter_windows_3.24.0-stable.zip" -OutFile $ZipPath

Write-Host "Extracting Flutter SDK..."
Expand-Archive -Path $ZipPath -DestinationPath $InstallDir -Force

Write-Host "Setting Environment Variables..."
$FlutterBin = "$InstallDir\flutter\bin"

# Update persistent User Path
$UserPath = [Environment]::GetEnvironmentVariable("Path", "User")
if ($UserPath -notmatch [regex]::Escape($FlutterBin)) {
    $NewUserPath = "$UserPath;$FlutterBin"
    [Environment]::SetEnvironmentVariable("Path", $NewUserPath, "User")
}

# Update current session Path
$env:Path += ";$FlutterBin"

Write-Host "Cleaning up zip file..."
Remove-Item -Path $ZipPath -Force

Write-Host "Initializing Flutter..."
# This will download the dart sdk and initialize the flutter tool
flutter doctor

Write-Host "Navigating to project and running tests..."
Set-Location "c:\Users\dheer\Downloads\Vhs System"
flutter pub get
flutter test
