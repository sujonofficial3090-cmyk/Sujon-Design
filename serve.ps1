param(
    [int]$Port = 8080
)

$Root = $PSScriptRoot
$Listener = New-Object System.Net.HttpListener
$Listener.Prefixes.Add("http://localhost:$Port/")
$Listener.Start()

Write-Host "Serving Babs' Vakwerkhuis clone at http://localhost:$Port/" -ForegroundColor Green
Write-Host "Press Ctrl+C to stop."

$MimeTypes = @{
    '.html' = 'text/html; charset=utf-8'
    '.css'  = 'text/css; charset=utf-8'
    '.js'   = 'application/javascript; charset=utf-8'
    '.json' = 'application/json; charset=utf-8'
    '.svg'  = 'image/svg+xml'
    '.png'  = 'image/png'
    '.jpg'  = 'image/jpeg'
    '.jpeg' = 'image/jpeg'
    '.webp' = 'image/webp'
    '.ico'  = 'image/x-icon'
    '.woff' = 'font/woff'
    '.woff2'= 'font/woff2'
}

try {
    while ($Listener.IsListening) {
        $Context = $Listener.GetContext()
        $Request = $Context.Request
        $Response = $Context.Response

        $RelPath = [Uri]::UnescapeDataString($Request.Url.AbsolutePath.TrimStart('/'))
        $LocalPath = Join-Path $Root ($RelPath -replace '/', '\')

        if (Test-Path $LocalPath -PathType Container) {
            $LocalPath = Join-Path $LocalPath 'index.html'
        }

        if (Test-Path $LocalPath -PathType Leaf) {
            $Ext = [System.IO.Path]::GetExtension($LocalPath).ToLowerInvariant()
            $Response.ContentType = if ($MimeTypes.ContainsKey($Ext)) { $MimeTypes[$Ext] } else { 'application/octet-stream' }
            $Bytes = [System.IO.File]::ReadAllBytes($LocalPath)
            $Response.ContentLength64 = $Bytes.Length
            $Response.StatusCode = 200
            $Response.OutputStream.Write($Bytes, 0, $Bytes.Length)
        } else {
            $Response.StatusCode = 404
            $NotFound = [System.Text.Encoding]::UTF8.GetBytes("404 Not Found: $RelPath")
            $Response.OutputStream.Write($NotFound, 0, $NotFound.Length)
        }

        $Response.OutputStream.Close()
    }
} finally {
    $Listener.Stop()
}
