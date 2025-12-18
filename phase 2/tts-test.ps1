# TTS Service Test - Simple version

param([string]$Text = "Hello world", [string]$Voice = "Joanna")

Write-Host "TTS Service Test" -ForegroundColor Cyan
Write-Host "Text: $Text" -ForegroundColor Yellow
Write-Host ""

# Create temp file
$audioFile = "$env:TEMP\tts_test_$(Get-Date -Format 'yyyyMMdd_HHmmss').wav"

# Prepare JSON body
$body = @{text = $Text; voice = $Voice} | ConvertTo-Json

Write-Host "Calling TTS service..." -ForegroundColor Yellow

try
{
    Invoke-WebRequest `
        -Uri "http://localhost:8001/api/tts/synthesize" `
        -Method POST `
        -ContentType "application/json" `
        -Body $body `
        -OutFile $audioFile `
        -ErrorAction Stop
    
    $fileSize = (Get-Item $audioFile).Length
    $fileSizeKB = [math]::Round($fileSize / 1KB, 2)
    
    Write-Host "Success! Audio file created: $fileSizeKB KB" -ForegroundColor Green
    Write-Host "File: $audioFile" -ForegroundColor Green
    Write-Host ""
    Write-Host "To play: Start-Process '$audioFile'" -ForegroundColor Cyan
}
catch
{
    Write-Host "Error: $($_.Exception.Message)" -ForegroundColor Red
    Write-Host ""
    Write-Host "Make sure TTS service is running on port 8001" -ForegroundColor Yellow
    exit 1
}
