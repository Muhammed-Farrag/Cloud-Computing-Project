# STT Service Test - Upload audio file for transcription with AWS Transcribe

param([string]$Text = "Cloud computing is awesome")

Write-Host "STT Transcription Test with AWS Transcribe" -ForegroundColor Cyan
Write-Host ""

# Generate audio with TTS
Write-Host "Step 1: Generate audio with TTS..." -ForegroundColor Yellow
$body = @{ text = $Text; voice = "Joanna" } | ConvertTo-Json
$audio_file = "$env:TEMP\stt_test_$(Get-Random).mp3"

try {
    Invoke-WebRequest -Uri "http://localhost:8001/api/tts/synthesize" -Method POST -ContentType "application/json" -Body $body -OutFile $audio_file -ErrorAction Stop
    Write-Host "Audio generated: $(([math]::Round((Get-Item $audio_file).Length / 1KB, 2))) KB" -ForegroundColor Green
} catch {
    Write-Host "Error: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}

# Transcribe with STT
Write-Host "Step 2: Upload to STT for transcription..." -ForegroundColor Yellow

try {
    $uri = "http://localhost:8002/api/stt/transcribe"
    $fs = [System.IO.File]::OpenRead($audio_file)
    $fileName = [System.IO.Path]::GetFileName($audio_file)
    $boundary = [System.Guid]::NewGuid().ToString()
    
    $req = [System.Net.HttpWebRequest]::Create($uri)
    $req.Method = "POST"
    $req.ContentType = "multipart/form-data; boundary=$boundary"
    
    $bodyBytes = [System.Text.Encoding]::UTF8.GetBytes("--$boundary`r`nContent-Disposition: form-data; name=`"language`"`r`n`r`nen-US`r`n--$boundary`r`nContent-Disposition: form-data; name=`"audio`"; filename=`"$fileName`"`r`nContent-Type: audio/mpeg`r`n`r`n")
    $endBytes = [System.Text.Encoding]::UTF8.GetBytes("`r`n--$boundary--`r`n")
    
    $req.ContentLength = $bodyBytes.Length + $fs.Length + $endBytes.Length
    
    $rs = $req.GetRequestStream()
    $rs.Write($bodyBytes, 0, $bodyBytes.Length)
    
    $buf = New-Object byte[] 4096
    while (($read = $fs.Read($buf, 0, 4096)) -gt 0) { $rs.Write($buf, 0, $read) }
    
    $rs.Write($endBytes, 0, $endBytes.Length)
    $rs.Close()
    $fs.Close()
    
    $resp = $req.GetResponse()
    $respStream = $resp.GetResponseStream()
    $reader = New-Object System.IO.StreamReader($respStream)
    $respText = $reader.ReadToEnd()
    $reader.Close()
    $resp.Close()
    
    $result = $respText | ConvertFrom-Json
    
    Write-Host ""
    Write-Host "Original:     $Text" -ForegroundColor White
    Write-Host "Transcribed:  $($result.text)" -ForegroundColor Green
    Write-Host "Confidence:   $($result.confidence)" -ForegroundColor Gray
} catch {
    Write-Host "Error: $($_.Exception.Message)" -ForegroundColor Red
} finally {
    if (Test-Path $audio_file) { Remove-Item $audio_file -Force }
}
