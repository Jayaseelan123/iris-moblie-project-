<#
End-to-end check of: sign-in -> backend API -> database -> API visibility.

Run it yourself with DEDICATED TEST ACCOUNTS. It asks for the password in your
terminal (or reads E2E_EMAIL / E2E_PASSWORD, and E2E_EMAIL_B / E2E_PASSWORD_B).

  powershell -ExecutionPolicy Bypass -File tool\e2e_verify.ps1
      Read-only: membership, record counts, API field names, anonymous access.

  ... -SecondAccount
      Also checks that a second account (another organization) cannot see
      the first account's Zone.

  ... -WriteTest
      Creates ONE Zone named "E2E-TEST <time>" the way the mobile app does,
      reads it back, updates its location, and looks for it in the web API.
      It does not delete anything. Remove the record yourself afterwards.

The result file holds status codes, record ids and field NAMES only: no
passwords, tokens or record contents.
#>
param(
  [switch]$SecondAccount,
  [switch]$WriteTest,
  [string]$Out = "reports\data_flow\e2e_results.json",
  # overridable so the script's own logic can be tested against a local mock
  [string]$ApiBase = 'https://hire-iris-ai.vercel.app/api/v1',
  [string]$SupabaseUrl = 'https://uhiadzpxxhbvqhhrukcw.supabase.co'
)

$ErrorActionPreference = 'Stop'
$api = $ApiBase
$sb = $SupabaseUrl
$key = 'sb_publishable_CrcVmPWvTaR5Izr4vCzvzA_9lNdEAjd'  # public client key
$results = New-Object System.Collections.ArrayList
$shapes = @{}

function Add-Result($id, $test, $status, $evidence) {
  [void]$results.Add([ordered]@{ id = $id; test = $test; status = $status; evidence = "$evidence" })
  "{0,-6} {1,-10} {2} :: {3}" -f $id, $status, $test, $evidence | Write-Host
}

function Invoke-Http($method, $url, $headers, $body) {
  $p = @{ Method = $method; Uri = $url; Headers = $headers; UseBasicParsing = $true; TimeoutSec = 30 }
  if ($null -ne $body) { $p.Body = ($body | ConvertTo-Json -Depth 6); $p.ContentType = 'application/json' }
  try {
    $r = Invoke-WebRequest @p
    $json = $null; if ($r.Content) { try { $json = $r.Content | ConvertFrom-Json } catch {} }
    return @{ code = [int]$r.StatusCode; json = $json; range = $r.Headers['Content-Range'] }
  } catch {
    $code = 0; if ($_.Exception.Response) { $code = [int]$_.Exception.Response.StatusCode }
    $json = $null; if ($_.ErrorDetails.Message) { try { $json = $_.ErrorDetails.Message | ConvertFrom-Json } catch {} }
    return @{ code = $code; json = $json; range = $null }
  }
}

# Field names and types of a response, never values.
function Get-Shape($node, $depth) {
  if ($null -eq $node) { return 'null' }
  if ($node -is [System.Array]) {
    if ($node.Count -eq 0) { return 'array(empty)' }
    return @{ 'array of' = (Get-Shape $node[0] ($depth + 1)) }
  }
  if ($node -is [System.Management.Automation.PSCustomObject]) {
    if ($depth -ge 4) { return 'object' }
    $o = [ordered]@{}
    foreach ($prop in $node.PSObject.Properties) { $o[$prop.Name] = Get-Shape $prop.Value ($depth + 1) }
    return $o
  }
  return $node.GetType().Name
}

function Read-Secret($envName, $prompt) {
  $v = [Environment]::GetEnvironmentVariable($envName)
  if ($v) { return $v }
  $s = Read-Host -Prompt $prompt -AsSecureString
  return [Runtime.InteropServices.Marshal]::PtrToStringAuto([Runtime.InteropServices.Marshal]::SecureStringToBSTR($s))
}

function Connect-Account($suffix, $label) {
  $email = [Environment]::GetEnvironmentVariable("E2E_EMAIL$suffix")
  if (-not $email) { $email = Read-Host -Prompt "$label test account email" }
  $password = Read-Secret "E2E_PASSWORD$suffix" "$label password"
  $r = Invoke-Http 'Post' "$sb/auth/v1/token?grant_type=password" @{ apikey = $key } @{ email = $email; password = $password }
  if ($r.code -ne 200) {
    # e.g. invalid_credentials or email_not_confirmed (never contains the password)
    $reason = @($r.json.error_code, $r.json.error, $r.json.msg | Where-Object { $_ })[0]
    return @{ ok = $false; code = $r.code; reason = "$reason" }
  }
  $h = @{ Authorization = "Bearer $($r.json.access_token)" }
  return @{ ok = $true; code = 200; userId = $r.json.user.id; api = $h; db = @{ apikey = $key; Authorization = "Bearer $($r.json.access_token)" } }
}

# Active organizations in an auth/me reply, as the app reads them.
function Get-ActiveOrganizations($meReply) {
  @($meReply.json.data.organizations | Where-Object { $_ -and (-not $_.status -or "$($_.status)".ToLower() -eq 'active') })
}

# Exact row count visible to a user, without downloading any rows.
function Get-Count($query, $headers) {
  $h = $headers.Clone(); $h.Prefer = 'count=exact'
  $r = Invoke-Http 'Head' "$sb/rest/v1/$query" $h $null
  $total = $null
  if ($r.range -and "$($r.range)" -match '/(\d+)$') { $total = [int]$Matches[1] }
  return @{ code = $r.code; count = $total }
}

function Save-Results {
  $dir = Split-Path -Parent $Out
  if ($dir -and -not (Test-Path $dir)) { New-Item -ItemType Directory -Force $dir | Out-Null }
  @{ ranAt = (Get-Date).ToString('o'); results = $results; apiShapes = $shapes } |
    ConvertTo-Json -Depth 12 | Out-File -Encoding utf8 $Out
  Write-Host "`nSaved to $Out"
}

# ---- anonymous access --------------------------------------------------------
foreach ($t in 'Zones', 'sites') {
  $r = Invoke-Http 'Head' "$sb/rest/v1/$($t)?select=id" @{ apikey = $key; Prefer = 'count=exact' } $null
  # Only an explicit refusal, or an explicit zero count, is a pass.
  $status = if ($r.code -in 401, 403) { 'PASS' }
    elseif ($r.code -in 200, 206 -and "$($r.range)" -match '/0$') { 'PASS' }
    elseif ($r.code -in 200, 206) { 'FAIL' }
    else { 'BLOCKED' }
  Add-Result "E-0" "Signed-out users cannot read $t" $status "HTTP $($r.code) range=$($r.range)"
}

# ---- sign-in -----------------------------------------------------------------
$a = Connect-Account '' 'First'
if (-not $a.ok) {
  Add-Result 'A-1' 'Sign in with test account' 'BLOCKED' "auth HTTP $($a.code) $($a.reason)"
  Save-Results; exit 2
}
Add-Result 'A-1' 'Sign in with test account' 'PASS' "user $($a.userId)"

$me = Invoke-Http 'Get' "$api/auth/me" $a.api $null
$shapes['GET auth/me'] = Get-Shape $me.json 0
Add-Result 'A-2' 'Backend accepts the app token (auth/me)' $(if ($me.code -eq 200) { 'PASS' } else { 'FAIL' }) "HTTP $($me.code) $($me.json.error.code)"

# A-3: membership as the app resolves it (backend auth/me, same as the web).
# Note: organization_members.user_id is public.users.id, NOT the sign-in id.
$user = $me.json.data.user
$appUserId = $user.id
$all = @($me.json.data.organizations | Where-Object { $_ })
$active = @(Get-ActiveOrganizations $me)
$listed = ($all | ForEach-Object { "$($_.id) role=$($_.roleId) status=$($_.status)" }) -join '; '
if ($me.code -ne 200) {
  Add-Result 'A-3' 'Active organization membership is returned' 'FAIL' "auth/me HTTP $($me.code)"
} elseif ($user.authUserId -and $user.authUserId -ne $a.userId) {
  Add-Result 'A-3' 'Active organization membership is returned' 'FAIL' 'auth/me returned a different account'
} elseif ($active.Count -eq 0) {
  Add-Result 'A-3' 'Active organization membership is returned' 'FAIL' "HTTP 200; $($all.Count) organization(s), none active. $listed"
} else {
  Add-Result 'A-3' 'Active organization membership is returned' 'PASS' "app user $appUserId (sign-in id $($a.userId)); $listed"
}
if ($me.code -ne 200 -or $active.Count -eq 0) { Save-Results; exit 1 }
$org = $active[0].id
$orgIds = ($all | ForEach-Object { $_.id }) -join ','

# A-3b: the same membership straight from the database (app fallback path).
$u = Invoke-Http 'Get' "$sb/rest/v1/users?select=id&auth_user_id=eq.$($a.userId)" $a.db $null
$dbUserId = @($u.json | Where-Object { $_.id })[0].id
$mine = Invoke-Http 'Get' "$sb/rest/v1/organization_members?select=organization_id,role_id,status&user_id=eq.$dbUserId" $a.db $null
$row = @($mine.json | Where-Object { $_.organization_id -eq $org })[0]
$old = Invoke-Http 'Get' "$sb/rest/v1/organization_members?select=organization_id&user_id=eq.$($a.userId)" $a.db $null
$oldCount = @($old.json | Where-Object { $_.organization_id }).Count
$ok = $dbUserId -and $dbUserId -eq $appUserId -and $row -and $row.status -eq 'active'
Add-Result 'A-3b' 'Database links sign-in id to the same membership' $(if ($ok) { 'PASS' } else { 'FAIL' }) "users HTTP $($u.code) id $dbUserId; members HTTP $($mine.code) status $($row.status) role $($row.role_id); old query by sign-in id returned $oldCount row(s)"
Add-Result 'A-3c' 'Backend and database agree on the role' $(if (-not $row) { 'BLOCKED' } elseif ($row.role_id -eq $active[0].roleId) { 'PASS' } else { 'FAIL' }) "backend $($active[0].roleId), database $($row.role_id)"

# D: organization data is retrievable
foreach ($q in @(
    @{ id = 'D-1'; name = 'Zones'; query = "Zones?select=id&organization_id=eq.$org" },
    @{ id = 'D-2'; name = 'sites'; query = "sites?select=id,Zones!inner(organization_id)&Zones.organization_id=eq.$org" })) {
  $c = Get-Count $q.query $a.db
  Add-Result $q.id "Organization $($q.name) can be read" $(if ($c.code -in 200, 206) { 'PASS' } else { 'FAIL' }) "HTTP $($c.code), $($c.count) row(s)"
}

# E: nothing from organizations this user does not belong to (counts only)
foreach ($q in @(
    @{ id = 'E-3'; name = 'Zones'; query = "Zones?select=id&organization_id=not.in.($orgIds)" },
    @{ id = 'E-4'; name = 'sites'; query = "sites?select=id,Zones!inner(organization_id)&Zones.organization_id=not.in.($orgIds)" },
    @{ id = 'E-5'; name = 'memberships'; query = "organization_members?select=organization_id&organization_id=not.in.($orgIds)" })) {
  $c = Get-Count $q.query $a.db
  $status = if ($c.code -in 401, 403) { 'PASS' } elseif ($null -eq $c.count) { 'BLOCKED' } elseif ($c.count -eq 0) { 'PASS' } else { 'FAIL' }
  Add-Result $q.id "Other organizations' $($q.name) are not readable" $status "HTTP $($c.code), $($c.count) foreign row(s). A platform super admin may legitimately see them."
}

# ---- same records through the app path and the web API -----------------------
$db = Invoke-Http 'Get' "$sb/rest/v1/Zones?select=id&organization_id=eq.$org" $a.db $null
$dbIds = @($db.json | ForEach-Object { $_.id })
$web = Invoke-Http 'Get' "$api/Zones" $a.api $null
$shapes['GET Zones'] = Get-Shape $web.json 0
$webText = $web.json | ConvertTo-Json -Depth 12 -Compress
$missing = @($dbIds | Where-Object { $webText -notmatch $_ })
$st = if ($db.code -ne 200 -or $web.code -ne 200) { 'FAIL' } elseif ($dbIds.Count -eq 0) { 'BLOCKED' } elseif ($missing.Count) { 'FAIL' } else { 'PASS' }
Add-Result 'B-1' 'Zones the app reads also appear in the web API (first page)' $st "db HTTP $($db.code) count $($dbIds.Count); api HTTP $($web.code); not in api: $($missing.Count)"

$ZoneId = $dbIds | Select-Object -First 1
$siteRows = Invoke-Http 'Get' "$sb/rest/v1/sites?select=id,Zones!inner(organization_id)&Zones.organization_id=eq.$org&limit=1" $a.db $null
$siteId = @($siteRows.json)[0].id

# response field names, used to confirm request formats before wiring writes
$routes = @('notifications')
if ($ZoneId) { $routes += @('', '/dashboard', '/sites', '/members', '/budget', '/boq', '/estimates', '/takeoffs', '/specifications', '/documents', '/decisions', '/purchase-orders', '/wage-payables' | ForEach-Object { "Zones/$ZoneId$_" }) }
if ($siteId) { $routes += @('', '/members', '/expenses', '/attendance', '/daily-reports', '/progress', '/issues', '/rfis', '/materials', '/decisions', '/photos' | ForEach-Object { "sites/$siteId$_" }) }
$routes += "organizations/$org/invitations"
$n = 0
foreach ($route in $routes) {
  $n++
  $r = Invoke-Http 'Get' "$api/$route" $a.api $null
  $name = $route -replace [regex]::Escape("$ZoneId"), '{ZoneId}' -replace [regex]::Escape($org), '{orgId}'
  if ($siteId) { $name = $name -replace [regex]::Escape("$siteId"), '{siteId}' }
  $shapes["GET $name"] = Get-Shape $r.json 0
  Add-Result "B-R$n" "GET $name" $(if ($r.code -eq 200) { 'PASS' } else { 'FAIL' }) "HTTP $($r.code)"
}

# ---- write test --------------------------------------------------------------
if ($WriteTest) {
  $id = [guid]::NewGuid().ToString()
  $now = (Get-Date).ToUniversalTime().ToString('o')
  $name = "E2E-TEST $((Get-Date).ToString('yyyyMMdd-HHmmss'))"
  $row = @{ id = $id; organization_id = $org; name = $name; location = 'E2E location'; status = 'active'
    contract_value = 1234; created_by = $appUserId; created_at = $now; updated_at = $now }
  $headers = $a.db.Clone(); $headers.Prefer = 'return=representation'
  $c = Invoke-Http 'Post' "$sb/rest/v1/Zones" $headers $row
  Add-Result 'A-4' 'Create Zone the way the app does' $(if ($c.code -eq 201) { 'PASS' } else { 'FAIL' }) "HTTP $($c.code) db code $($c.json.code) record $id"
  if ($c.code -eq 201) {
    $back = Invoke-Http 'Get' "$sb/rest/v1/Zones?select=*&id=eq.$id" $a.db $null
    $v = @($back.json)[0]
    $bad = @(foreach ($k in 'organization_id', 'name', 'location', 'status', 'created_by') { if ("$($v.$k)" -ne "$($row[$k])") { $k } })
    if ("$($v.contract_value)" -notmatch '^1234(\.0+)?$') { $bad += 'contract_value' }
    Add-Result 'A-5' 'Stored values match what was submitted' $(if ($bad.Count) { 'FAIL' } else { 'PASS' }) "mismatched: $($bad -join ',')"
    $w = Invoke-Http 'Get' "$api/Zones/$id" $a.api $null
    $seen = $w.code -eq 200 -and (($w.json | ConvertTo-Json -Depth 12) -match [regex]::Escape($name))
    Add-Result 'A-6' 'Web API returns the new record' $(if ($seen) { 'PASS' } else { 'FAIL' }) "HTTP $($w.code) record $id"
    $u = Invoke-Http 'Patch' "$sb/rest/v1/Zones?id=eq.$id" $headers @{ location = 'E2E location updated'; updated_at = (Get-Date).ToUniversalTime().ToString('o') }
    $changed = @($u.json).Count -eq 1 -and @($u.json)[0].location -eq 'E2E location updated'
    Add-Result 'C-1' 'Update the way the app does' $(if ($changed) { 'PASS' } else { 'FAIL' }) "HTTP $($u.code)"
    $w2 = Invoke-Http 'Get' "$api/Zones/$id" $a.api $null
    $seen2 = $w2.code -eq 200 -and (($w2.json | ConvertTo-Json -Depth 12) -match 'E2E location updated')
    Add-Result 'C-2' 'Web API shows the update' $(if ($seen2) { 'PASS' } else { 'FAIL' }) "HTTP $($w2.code)"
    $ZoneId = $id
    Write-Host "Open the web application and confirm '$name' is visible, then remove it."
  }
} else {
  Add-Result 'A-4' 'Create / update test' 'NOT TESTED' 'run with -WriteTest'
}

# ---- isolation ---------------------------------------------------------------
if ($SecondAccount -and $ZoneId) {
  $b = Connect-Account '_B' 'Second (different organization)'
  if (-not $b.ok) { Add-Result 'E-1' 'Second account sign-in' 'BLOCKED' "auth HTTP $($b.code) $($b.reason)" }
  else {
    $bm = Invoke-Http 'Get' "$api/auth/me" $b.api $null
    if ($bm.code -ne 200) {
      Add-Result 'E-1' 'Cross-organization isolation' 'BLOCKED' "second account auth/me HTTP $($bm.code)"
    } elseif (@(Get-ActiveOrganizations $bm | Where-Object { $_.id -eq $org }).Count) {
      Add-Result 'E-1' 'Cross-organization isolation' 'BLOCKED' 'second account belongs to the same organization'
    } else {
      $d = Invoke-Http 'Get' "$sb/rest/v1/Zones?select=id&id=eq.$ZoneId" $b.db $null
      $leak = $d.code -eq 200 -and @($d.json | Where-Object { $_.id }).Count -gt 0
      Add-Result 'E-1' 'Other organization cannot read the Zone from the database' $(if ($leak) { 'FAIL' } else { 'PASS' }) "HTTP $($d.code)"
      $w = Invoke-Http 'Get' "$api/Zones/$ZoneId" $b.api $null
      Add-Result 'E-2' 'Other organization is refused by the web API' $(if ($w.code -in 401, 403, 404) { 'PASS' } else { 'FAIL' }) "HTTP $($w.code)"
    }
  }
} else {
  Add-Result 'E-1' 'Cross-organization isolation' 'NOT TESTED' 'run with -SecondAccount'
}

Save-Results
