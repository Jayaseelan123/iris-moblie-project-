# Read-only check that every column the app writes, and every status value it
# can send, exists in the live database. Uses the public key and limit=0, so it
# returns no rows and changes nothing. Exit code 1 if anything is missing.
$ErrorActionPreference = 'Stop'
$u = 'https://uhiadzpxxhbvqhhrukcw.supabase.co/rest/v1'
$h = @{ apikey = 'sb_publishable_CrcVmPWvTaR5Izr4vCzvzA_9lNdEAjd' }

function Test-Query($q) {
  try { Invoke-WebRequest -Uri "$u/$q&limit=0" -Headers $h -UseBasicParsing -TimeoutSec 20 | Out-Null; return 'OK' }
  catch {
    $p = ''; if ($_.Exception.Response) { $p = "$($_.Exception.Response.Headers['proxy-status'])" }
    # 42501: the value or column parsed, but signed-out users may not read the table.
    if ($p -match '42501') { return 'OK' }
    return "FAIL $p"
  }
}

$columns = [ordered]@{
  Zones             = 'id,organization_id,name,location,status,start_date,target_end_date,client_name,contract_value,created_by,created_at,updated_at'
  sites                = 'id,Zone_id,name,location,status,timezone,created_at,updated_at'
  client_invoices      = 'id,organization_id,Zone_id,invoice_number,client_name,title,base_amount,total_amount,paid_amount,status,sent_date,due_date'
  purchase_orders      = 'id,organization_id,Zone_id,site_id,po_number,total_amount,status,expected_delivery_date,notes'
  wage_payables        = 'id,organization_id,Zone_id,site_id,payable_number,net_amount,status,notes'
  subcontractor_claims = 'id,organization_id,Zone_id,site_id,claim_number,description,total_amount,status,submitted_by,submitted_at'
  vendors              = 'id,organization_id,name,category,contact_name,contact_email,contact_phone,tax_id,status,created_by,created_at,updated_at'
  materials            = 'id,name,unit,created_at,updated_at'
}
# Keep in step with lib/core/database/db_contract.dart
$statuses = [ordered]@{
  Zones             = 'active,planning,on_hold,completed,archived'
  sites                = 'active,completed,inactive'
  client_invoices      = 'draft,sent,partially_paid,paid,overdue,cancelled'
  purchase_orders      = 'draft,submitted,approved,rejected,cancelled,closed'
  wage_payables        = 'draft,submitted,approved,rejected,cancelled,settled'
  subcontractor_claims = 'draft,submitted,under_review,approved,rejected,closed'
  vendors              = 'active,inactive,suspended'
}

$categories = 'materials_supplier,equipment_rental,subcontractor,services,other'

$failed = 0
foreach ($t in $columns.Keys) {
  $r = Test-Query "$($t)?select=$($columns[$t])"
  if ($r -ne 'OK') { $failed++ }
  "columns  {0,-22} {1}" -f $t, $r
}
foreach ($t in $statuses.Keys) {
  $bad = @(foreach ($v in $statuses[$t].Split(',')) { if ((Test-Query "$($t)?select=id&status=eq.$v") -ne 'OK') { $v } })
  if ($bad.Count) { $failed++ }
  "statuses {0,-22} {1}" -f $t, $(if ($bad.Count) { "FAIL: $($bad -join ',')" } else { 'OK' })
}
$bad = @(foreach ($v in $categories.Split(',')) { if ((Test-Query "vendors?select=id&category=eq.$v") -ne 'OK') { $v } })
if ($bad.Count) { $failed++ }
"category {0,-22} {1}" -f 'vendors', $(if ($bad.Count) { "FAIL: $($bad -join ',')" } else { 'OK' })
"problems: $failed"
exit $(if ($failed) { 1 } else { 0 })
