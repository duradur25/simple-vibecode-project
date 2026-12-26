# Manual test walkthrough for the Tasks API.
# 1. Start the server in another terminal:  python manage.py runserver
# 2. Run this script:                        powershell -ExecutionPolicy Bypass -File .\manual_test.ps1

$BaseUrl = "http://127.0.0.1:8000"
$script:Passed = 0
$script:Failed = 0

function Invoke-Api {
    param(
        [Parameter(Mandatory = $true)][string]$Method,
        [Parameter(Mandatory = $true)][string]$Path,
        [string]$Body
    )

    $params = @{
        Method = $Method
        Uri = "$BaseUrl$Path"
        UseBasicParsing = $true
    }
    if ($PSBoundParameters.ContainsKey("Body")) {
        $params.ContentType = "application/json"
        $params.Body = $Body
    }

    Write-Host ""
    Write-Host ">>> $Method $Path" -ForegroundColor Cyan
    if ($PSBoundParameters.ContainsKey("Body")) { Write-Host "    $Body" -ForegroundColor DarkGray }

    try {
        $response = Invoke-WebRequest @params
        $code = [int]$response.StatusCode
        $text = $response.Content
        Write-Host "<-- HTTP $code" -ForegroundColor Green
        if ($text) { Write-Host $text }
        return [pscustomobject]@{ StatusCode = $code; Content = $text }
    }
    catch {
        $resp = $_.Exception.Response
        if ($null -eq $resp) {
            Write-Host "<-- REQUEST FAILED: $($_.Exception.Message)" -ForegroundColor Red
            return [pscustomobject]@{ StatusCode = 0; Content = "" }
        }
        $code = [int]$resp.StatusCode
        $text = $_.ErrorDetails.Message
        if (-not $text -and $resp -is [System.Net.HttpWebResponse]) {
            $stream = $resp.GetResponseStream()
            if ($stream) {
                $reader = New-Object System.IO.StreamReader($stream)
                $text = $reader.ReadToEnd()
                $reader.Close()
            }
        }
        $color = if ($code -ge 500) { "Red" } else { "Yellow" }
        Write-Host "<-- HTTP $code" -ForegroundColor $color
        if ($text) { Write-Host $text }
        return [pscustomobject]@{ StatusCode = $code; Content = $text }
    }
}

function Assert-Status {
    param(
        [Parameter(Mandatory = $true)][string]$Label,
        [Parameter(Mandatory = $true)]$Response,
        [Parameter(Mandatory = $true)][int]$Expected
    )
    if ($Response.StatusCode -eq $Expected) {
        Write-Host "PASS: $Label (expected HTTP $Expected)" -ForegroundColor Green
        $script:Passed++
    }
    else {
        Write-Host "FAIL: $Label (expected HTTP $Expected, got $($Response.StatusCode))" -ForegroundColor Red
        $script:Failed++
    }
}

Write-Host "Checking server at $BaseUrl ..." -ForegroundColor Cyan
try {
    $null = Invoke-WebRequest -Uri "$BaseUrl/api/" -UseBasicParsing -TimeoutSec 3
}
catch {
    Write-Host "Server is not running. Start it first in another terminal:" -ForegroundColor Red
    Write-Host "  python manage.py runserver"
    exit 1
}

# --- 1. Read endpoints -------------------------------------------------------
$r = Invoke-Api -Method GET -Path "/api/"
Assert-Status "GET /api/ returns API info" $r 200

$r = Invoke-Api -Method GET -Path "/api/tasks/"
Assert-Status "GET /api/tasks/ lists tasks" $r 200

# --- 2. Create ---------------------------------------------------------------
$body1 = @{ title = "Manual test: buy milk"; description = "2 liters" } | ConvertTo-Json -Compress
$r = Invoke-Api -Method POST -Path "/api/tasks/" -Body $body1
Assert-Status "POST /api/tasks/ creates first task" $r 201
$task1 = $r.Content | ConvertFrom-Json
$id1 = $task1.id

$body2 = @{ title = "Manual test: walk dog" } | ConvertTo-Json -Compress
$r = Invoke-Api -Method POST -Path "/api/tasks/" -Body $body2
Assert-Status "POST /api/tasks/ creates second task" $r 201
$task2 = $r.Content | ConvertFrom-Json
$id2 = $task2.id

# --- 3. List + detail --------------------------------------------------------
$r = Invoke-Api -Method GET -Path "/api/tasks/"
Assert-Status "GET /api/tasks/ lists created tasks" $r 200

$r = Invoke-Api -Method GET -Path "/api/tasks/$id1/"
Assert-Status "GET /api/tasks/$id1/ returns one task" $r 200

# --- 4. Update ---------------------------------------------------------------
$r = Invoke-Api -Method PATCH -Path "/api/tasks/$id1/" -Body '{"completed":true}'
Assert-Status "PATCH /api/tasks/$id1/ marks task completed" $r 200

$putBody = @{ title = "Manual test: buy milk (updated)"; description = "1 liter"; completed = $false } | ConvertTo-Json -Compress
$r = Invoke-Api -Method PUT -Path "/api/tasks/$id1/" -Body $putBody
Assert-Status "PUT /api/tasks/$id1/ replaces task" $r 200

# --- 5. Validation errors (all 400) ------------------------------------------
$r = Invoke-Api -Method POST -Path "/api/tasks/" -Body '{"description":"No title here"}'
Assert-Status "POST without title is rejected" $r 400

$r = Invoke-Api -Method POST -Path "/api/tasks/" -Body '{"title":"X","completed":"yes"}'
Assert-Status "POST with non-boolean completed is rejected" $r 400

$r = Invoke-Api -Method POST -Path "/api/tasks/" -Body '{bad json'
Assert-Status "POST with invalid JSON is rejected" $r 400

$r = Invoke-Api -Method PUT -Path "/api/tasks/$id1/" -Body '{"completed":true}'
Assert-Status "PUT without title is rejected" $r 400

# --- 6. Not found + method not allowed ---------------------------------------
$r = Invoke-Api -Method GET -Path "/api/tasks/999999/"
Assert-Status "GET missing task returns 404" $r 404

$r = Invoke-Api -Method DELETE -Path "/api/tasks/"
Assert-Status "DELETE on collection returns 405" $r 405

# --- 7. Delete + verify ------------------------------------------------------
$r = Invoke-Api -Method DELETE -Path "/api/tasks/$id1/"
Assert-Status "DELETE /api/tasks/$id1/ removes task" $r 204

$r = Invoke-Api -Method GET -Path "/api/tasks/$id1/"
Assert-Status "GET deleted task returns 404" $r 404

# Cleanup the second task
if ($id2) {
    $null = Invoke-Api -Method DELETE -Path "/api/tasks/$id2/"
    Write-Host ""
    Write-Host "Cleaned up test task $id2." -ForegroundColor DarkGray
}

Write-Host ""
if ($script:Failed -eq 0) {
    Write-Host "All $($script:Passed) checks passed." -ForegroundColor Green
}
else {
    Write-Host "$($script:Failed) check(s) failed, $($script:Passed) passed." -ForegroundColor Red
    exit 1
}
