# Simple Static Web Server in PowerShell

$port = 5500
$localDir = Resolve-Path .
$url = "http://localhost:$port/"

$listener = New-Object System.Net.HttpListener
$listener.Prefixes.Add($url)

try {
    $listener.Start()
    Write-Host "==============================================" -ForegroundColor Cyan
    Write-Host "  PowerShell 輕量級靜態網頁伺服器已啟動" -ForegroundColor Green
    Write-Host "  正在監聽: $url" -ForegroundColor Green
    Write-Host "  專案目錄: $localDir" -ForegroundColor White
    Write-Host "  請在瀏覽器中開啟: $url" -ForegroundColor Yellow
    Write-Host "  按 Ctrl+C 可以停止伺服器" -ForegroundColor Cyan
    Write-Host "==============================================" -ForegroundColor Cyan

    while ($listener.IsListening) {
        $context = $listener.GetContext()
        $request = $context.Request
        $response = $context.Response

        $rawPath = $request.Url.LocalPath
        if ($rawPath -eq "/") {
            $rawPath = "/login.html"
        }

        # Normalize file path
        $filePath = Join-Path $localDir $rawPath.Replace("/", "\")

        # Basic security check to prevent directory traversal
        if (-not $filePath.StartsWith($localDir)) {
            $response.StatusCode = 403
            $response.Close()
            continue
        }

        if (Test-Path $filePath -PathType Leaf) {
            $ext = [System.IO.Path]::GetExtension($filePath).ToLower()
            $mime = switch ($ext) {
                ".html" { "text/html; charset=utf-8" }
                ".css"  { "text/css" }
                ".js"   { "application/javascript" }
                ".png"  { "image/png" }
                ".jpg"  { "image/jpeg" }
                ".jpeg" { "image/jpeg" }
                ".gif"  { "image/gif" }
                ".svg"  { "image/svg+xml" }
                ".ico"  { "image/x-icon" }
                default { "application/octet-stream" }
            }

            $bytes = [System.IO.File]::ReadAllBytes($filePath)
            $response.ContentType = $mime
            $response.ContentLength64 = $bytes.Length
            $response.OutputStream.Write($bytes, 0, $bytes.Length)
            Write-Host "200 OK: $rawPath ($mime)" -ForegroundColor Green
        } else {
            $response.StatusCode = 404
            $errBytes = [System.Text.Encoding]::UTF8.GetBytes("404 Not Found: $rawPath")
            $response.ContentType = "text/plain; charset=utf-8"
            $response.ContentLength64 = $errBytes.Length
            $response.OutputStream.Write($errBytes, 0, $errBytes.Length)
            Write-Host "404 Not Found: $rawPath" -ForegroundColor Red
        }
        $response.Close()
    }
} catch {
    Write-Host "伺服器發生錯誤: $_" -ForegroundColor Red
} finally {
    if ($listener -and $listener.IsListening) {
        $listener.Stop()
    }
}
