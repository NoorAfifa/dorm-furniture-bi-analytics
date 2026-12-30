# Deterministic synthetic dataset generator for B2B Institutional Furniture Analytics Portfolio
# Domain modeled on Dorm Furniture (Bengaluru) - 100% SYNTHETIC DATA (no real customer/price/financial records)

$ErrorActionPreference = "Stop"
$OutDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$rng = [System.Random]::new(20260901)

function Rand-Int([int]$min, [int]$max) { return $rng.Next($min, $max + 1) }
function Rand-Double([double]$min, [double]$max) { return $min + ($rng.NextDouble() * ($max - $min)) }
function Pick($arr) { return $arr[$rng.Next(0, $arr.Length)] }
function Pick-Weighted($items, $weights) {
    $total = 0
    foreach ($w in $weights) { $total += $w }
    $r = $rng.NextDouble() * $total
    $acc = 0
    for ($i = 0; $i -lt $items.Length; $i++) {
        $acc += $weights[$i]
        if ($r -le $acc) { return $items[$i] }
    }
    return $items[$items.Length - 1]
}
function Csv-Esc($val) {
    if ($null -eq $val) { return "" }
    $s = [string]$val
    if ($s.Contains(",") -or $s.Contains('"') -or $s.Contains("`n")) {
        return '"' + $s.Replace('"', '""') + '"'
    }
    return $s
}
function Write-CsvRows($path, $headers, $rows) {
    $sw = [System.IO.StreamWriter]::new($path, $false, [System.Text.UTF8Encoding]::new($false))
    $sw.WriteLine(($headers -join ","))
    foreach ($row in $rows) {
        $line = ($headers | ForEach-Object { Csv-Esc $row[$_] }) -join ","
        $sw.WriteLine($line)
    }
    $sw.Close()
    Write-Host "Wrote $($rows.Count) rows -> $path"
}

# 1. DIM_RAW_MATERIAL_INDEX (105 weeks: Jan 2024 - Jan 2026)
$startDate = [datetime]"2024-01-01"
$matRows = @()
$matLookup = @{}
$baseSteelPrice = 62.0
for ($w = 0; $w -lt 105; $w++) {
    $d = $startDate.AddDays($w * 7)
    $month = $d.Month
    # Realistic steel waves peaking in mid-2024 (Q2-Q3) and strongly in Q2-Q3 2025
    $wave = 0.0
    if ($d.Year -eq 2024 -and $month -ge 4 -and $month -le 8) { $wave = 7.5 + ($month - 4) * 1.6 }
    elseif ($d.Year -eq 2024 -and $month -ge 9) { $wave = 4.0 + ($month - 9) * 0.5 }
    elseif ($d.Year -eq 2025 -and $month -ge 3 -and $month -le 9) { $wave = 9.0 + ($month - 3) * 2.1 }
    elseif ($d.Year -eq 2025 -and $month -ge 10) { $wave = 14.0 - ($month - 10) * 1.2 }
    elseif ($d.Year -ge 2026) { $wave = 11.5 }

    $steelIdx = [math]::Round(100.0 + $wave + (Rand-Double (-1.8) 2.2), 2)
    $coatIdx = [math]::Round(100.0 + ($wave * 0.55) + (Rand-Double (-1.2) 1.8), 2)
    $freightIdx = [math]::Round(100.0 + ($w * 0.06) + (Rand-Double (-2.0) 2.5), 2)
    $steelPrice = [math]::Round($baseSteelPrice * ($steelIdx / 100.0), 2)

    $key = $d.ToString("yyyy-MM-dd")
    $matLookup[$w] = @{ steelIdx = $steelIdx; date = $key; price = $steelPrice }
    $matRows += [ordered]@{
        week_start_date = $key
        steel_index_base100 = $steelIdx
        powder_coat_index_base100 = $coatIdx
        freight_fuel_index_base100 = $freightIdx
        steel_price_per_kg_inr = $steelPrice
    }
}
function Get-SteelIndex([datetime]$dt) {
    $days = [math]::Floor(($dt - $startDate).TotalDays)
    $idx = [math]::Max(0, [math]::Min(104, [math]::Floor($days / 7)))
    return $matLookup[$idx].steelIdx
}

# 2. DIM_PRODUCTS (22 SKUs - STRICT Manufactured vs Resold accuracy, ALL prices/costs synthetic!)
$products = @(
    @{ sku="SKU-COT-01"; name="Single Square-Tube Iron Cot (6x3 ft)"; cat="Iron Cots"; sup="Manufactured"; price=4800; cost=3150; steel=26; moq=10; hrs=2.6; gst=18; warr=36 },
    @{ sku="SKU-COT-02"; name="Heavy-Duty Steel Hostel Cot (6.25x3 ft)"; cat="Steel Cots"; sup="Manufactured"; price=5400; cost=3550; steel=30; moq=10; hrs=3.0; gst=18; warr=36 },
    @{ sku="SKU-COT-03"; name="Folding Steel Emergency Cot"; cat="Steel Cots"; sup="Manufactured"; price=4200; cost=2800; steel=21; moq=15; hrs=2.4; gst=18; warr=24 },
    @{ sku="SKU-COT-04"; name="Hotel Upholstered Iron Platform Cot"; cat="Custom Iron Furniture"; sup="Manufactured"; price=11500; cost=7400; steel=34; moq=5; hrs=5.2; gst=18; warr=36 },
    @{ sku="SKU-COT-05"; name="Wood-Finish Panel Metal Cot (Single)"; cat="Iron Cots"; sup="Manufactured"; price=6800; cost=4550; steel=28; moq=8; hrs=3.6; gst=18; warr=36 },
    @{ sku="SKU-BNK-01"; name="2-Tier Standard Hostel Bunk Bed"; cat="Bunker Beds"; sup="Manufactured"; price=9600; cost=6300; steel=52; moq=8; hrs=5.4; gst=18; warr=36 },
    @{ sku="SKU-BNK-02"; name="3-Tier High-Density PG Bunk Bed"; cat="Bunker Beds"; sup="Manufactured"; price=14200; cost=9200; steel=76; moq=5; hrs=7.8; gst=18; warr=36 },
    @{ sku="SKU-BNK-03"; name="2-Tier Bunk Bed w/ Lockable Under-Storage"; cat="Bunker Beds"; sup="Manufactured"; price=13800; cost=9050; steel=68; moq=5; hrs=7.2; gst=18; warr=36 },
    @{ sku="SKU-HSP-01"; name="Fixed Tubular Hospital Ward Bed"; cat="Hospital Beds"; sup="Manufactured"; price=8900; cost=5950; steel=44; moq=5; hrs=4.8; gst=12; warr=24 },
    @{ sku="SKU-HSP-02"; name="Two-Crank Manual Fowler Hospital Bed"; cat="Hospital Beds"; sup="Manufactured"; price=15600; cost=10600; steel=60; moq=4; hrs=6.8; gst=12; warr=24 },
    @{ sku="SKU-HSP-03"; name="ICU Semi-Electric Hospital Bed Frame"; cat="Hospital Beds"; sup="Manufactured"; price=29500; cost=20500; steel=72; moq=2; hrs=9.2; gst=12; warr=24 },
    @{ sku="SKU-ALM-01"; name="Single-Door Iron Almirah (Wood Finish)"; cat="Iron Almirahs"; sup="Manufactured"; price=7600; cost=4950; steel=42; moq=6; hrs=4.4; gst=18; warr=36 },
    @{ sku="SKU-ALM-02"; name="2-Compartment Sharing Iron Almirah"; cat="Iron Almirahs"; sup="Manufactured"; price=10400; cost=6800; steel=58; moq=6; hrs=5.8; gst=18; warr=36 },
    @{ sku="SKU-ALM-03"; name="4-Compartment (2x2) Hostel Locker Almirah"; cat="Iron Almirahs"; sup="Manufactured"; price=12800; cost=8350; steel=66; moq=5; hrs=6.9; gst=18; warr=36 },
    @{ sku="SKU-STR-01"; name="6-Door Steel Institutional Staff Locker"; cat="Steel Storage Furniture"; sup="Manufactured"; price=13500; cost=8900; steel=64; moq=4; hrs=6.6; gst=18; warr=36 },
    @{ sku="SKU-STR-02"; name="Heavy-Duty Slotted Angle Storage Rack"; cat="Steel Storage Furniture"; sup="Manufactured"; price=5900; cost=3850; steel=36; moq=10; hrs=3.1; gst=18; warr=36 },
    @{ sku="SKU-CST-01"; name="Custom Steel Study Table + Chair Set"; cat="Custom Iron Furniture"; sup="Manufactured"; price=4600; cost=3050; steel=20; moq=15; hrs=2.9; gst=18; warr=24 },
    @{ sku="SKU-CST-02"; name="Custom Hostel Dining Bench (6-Seater)"; cat="Custom Iron Furniture"; sup="Manufactured"; price=8400; cost=5500; steel=40; moq=4; hrs=4.6; gst=18; warr=36 },
    @{ sku="SKU-MAT-01"; name="Standard High-Density Foam Mattress (6x3)"; cat="Mattresses"; sup="Resold"; price=2600; cost=2140; steel=0; moq=10; hrs=0.0; gst=18; warr=12 },
    @{ sku="SKU-MAT-02"; name="Coir + Foam Mix Institutional Mattress (6x3)"; cat="Mattresses"; sup="Resold"; price=3200; cost=2660; steel=0; moq=10; hrs=0.0; gst=18; warr=12 },
    @{ sku="SKU-MAT-03"; name="Waterproof Hospital Rexine Mattress"; cat="Mattresses"; sup="Resold"; price=3800; cost=3190; steel=0; moq=5; hrs=0.0; gst=18; warr=12 },
    @{ sku="SKU-PIL-01"; name="Institutional Microfiber Pillow (Pack of 2)"; cat="Pillows"; sup="Resold"; price=520; cost=425; steel=0; moq=20; hrs=0.0; gst=12; warr=6 }
)

$prodRows = @()
$prodMap = @{}
foreach ($p in $products) {
    $prodMap[$p.sku] = $p
    $prodRows += [ordered]@{
        sku_id = $p.sku
        product_name = $p.name
        category = $p.cat
        supply_type = $p.sup
        std_unit_price_inr = $p.price
        std_unit_cost_inr = $p.cost
        steel_weight_kg = $p.steel
        std_moq = $p.moq
        std_factory_hours_per_unit = $p.hrs
        hsn_gst_rate_pct = $p.gst
        warranty_months = $p.warr
    }
}

# 3. DIM_ACCOUNTS (250 Fictional B2B Institutional Accounts)
$segments = @("PG / Hostel", "Hospital", "Hotel", "College / University", "Corporate")
$segWeights = @(42, 16, 15, 16, 11)
$cities = @("Bengaluru", "Mysuru", "Hubballi", "Mangaluru", "Tumakuru", "Belagavi", "Hosur", "Chennai")
$cityWeights = @(52, 12, 8, 7, 6, 5, 5, 5)
$blrZones = @("South Bengaluru", "East / Whitefield", "North / Yelahanka", "Koramangala / BTM", "Electronic City", "Central / Majestic")
$channels = @("Google Search", "WhatsApp Direct", "Referral", "IndiaMART", "Instagram", "Cold Outreach", "Website Bulk Form")
$chanWeights = @(22, 20, 14, 15, 10, 9, 10)
$sizeTiers = @("Small (10-30 beds)", "Medium (31-100 beds)", "Large (101-300 beds)", "Enterprise (300+ beds)")

$prefixesPG = @("GreenNest", "UrbanStay", "MetroHive", "CedarPark", "MapleLiving", "ComfortHub", "BrightHome", "Oakwood", "SilverKey", "NexGen", "PrimeBeds", "Skyline", "QuietCorner", "StudentVault")
$prefixesHosp = @("CareWell", "MercyPulse", "ArogyaLine", "VedaTrust", "SunRay", "HealPoint", "LifeBridge", "ClearMed", "HopeValley", "TrinityCare")
$prefixesHotel = @("SaffronInn", "AmberLodge", "DeccanStay", "HorizonSuites", "CrownNest", "PalmVista", "VerandaInn", "CivicSuites", "CrestHotel")
$prefixesEdu = @("Vidyapeeth", "Pioneer", "ApexScholars", "DeccanTech", "HorizonEdu", "NalandaPrep", "Beacon", "CrestField", "SouthernEdge")
$prefixesCorp = @("KaveriOps", "SouthGrid", "IndiCore", "TechBay", "MetroBuild", "VanguardWorks", "NexusInfra", "PulseLogistics")

$acctRows = @()
$acctMap = @{}
for ($i = 1; $i -le 250; $i++) {
    $id = "ACC-{0:D3}" -f $i
    $seg = Pick-Weighted $segments $segWeights
    $city = Pick-Weighted $cities $cityWeights
    $zone = if ($city -eq "Bengaluru") { Pick $blrZones } else { "Tier-2 / Outstation" }
    $chan = Pick-Weighted $channels $chanWeights
    $tier = switch ($seg) {
        "PG / Hostel" { Pick-Weighted $sizeTiers @(35, 45, 18, 2) }
        "Hospital" { Pick-Weighted $sizeTiers @(15, 35, 35, 15) }
        "Hotel" { Pick-Weighted $sizeTiers @(30, 45, 20, 5) }
        "College / University" { Pick-Weighted $sizeTiers @(5, 20, 45, 30) }
        default { Pick-Weighted $sizeTiers @(25, 40, 25, 10) }
    }
    $credit = switch ($seg) {
        "PG / Hostel" { Pick @(0, 7, 15) }
        "Hospital" { Pick @(15, 30, 45) }
        "College / University" { Pick @(30, 45, 60) }
        default { Pick @(15, 30) }
    }
    $name = switch ($seg) {
        "PG / Hostel" { "$(Pick $prefixesPG) $(Pick @('PG','Coliving','Residency','Hostel')) #$i" }
        "Hospital" { "$(Pick $prefixesHosp) $(Pick @('Hospital','Medical Centre','Clinic','Nursing Home')) #$i" }
        "Hotel" { "$(Pick $prefixesHotel) $(Pick @('Inn','Residency','Suites','Lodge')) #$i" }
        "College / University" { "$(Pick $prefixesEdu) $(Pick @('Campus Hostels','Institute','Academy','College')) #$i" }
        default { "$(Pick $prefixesCorp) $(Pick @('Corp Quarters','Staff Housing','Facility')) #$i" }
    }
    $firstSeen = $startDate.AddDays((Rand-Int (-180) 580)).ToString("yyyy-MM-dd")
    $acctObj = [ordered]@{
        account_id = $id
        account_name = $name
        segment = $seg
        city = $city
        zone_or_tier = $zone
        account_size_tier = $tier
        credit_terms_days = $credit
        first_seen_date = $firstSeen
        acquisition_channel = $chan
    }
    $acctMap[$id] = $acctObj
    $acctRows += $acctObj
}

# 4. FACT_ENQUIRIES_RAW (2,400 unique + 50 intentional duplicates + dirty values for Power Query ETL)
# 5. FACT_ORDERS_FULFILLMENT (All Won enquiries ~1,100-1,200)
# 6. FACT_SERVICE_CLAIMS_SLA (~650 post-delivery claims)

$enqClean = @()
$enqRaw = @()
$ordRows = @()
$claimRows = @()
$orderSeq = 1
$claimSeq = 1

$reps = @("Arjun K.", "Meera S.", "Rohan D.", "Priya N.", "Karthik R.", "Ananya M.")
$lostReasons = @("Price / Budget Mismatch", "Competitor Selected", "Project Delayed / Cancelled", "No Response After Follow-up", "Lead Time Too Long", "MOQ Not Met")
$rootCauses = @(
    "Powder Coat Scratches / Transit Damage",
    "Missing Hardware / Assembly Parts",
    "Invoice / GST Amount Discrepancy",
    "Weld Joint / Stability Defect",
    "Delayed Delivery Beyond Promised Date",
    "Incorrect Size / Finish Dispatched",
    "Resold Mattress Quality / Sizing Issue",
    "Documentation / Warranty Letter Delay"
)
$rootWeights = @(30, 22, 18, 9, 7, 5, 5, 4) # Top 3 = 70% (clean Pareto!)
$teams = @{
    "Powder Coat Scratches / Transit Damage" = "Finishing & Logistics"
    "Missing Hardware / Assembly Parts" = "Dispatch & Assembly"
    "Invoice / GST Amount Discrepancy" = "Billing & Finance"
    "Weld Joint / Stability Defect" = "Factory Quality Control"
    "Delayed Delivery Beyond Promised Date" = "Operations Planning"
    "Incorrect Size / Finish Dispatched" = "Dispatch & Assembly"
    "Resold Mattress Quality / Sizing Issue" = "Vendor Relations"
    "Documentation / Warranty Letter Delay" = "Accounts & Compliance"
}

$dirtyCityMap = @{
    "Bengaluru" = @("Bengaluru", "Bengaluru", "Bangalore", "Blr", "bengaluru", "BANGALORE", "Bengaluru ")
    "Mysuru" = @("Mysuru", "Mysuru", "mysore", "Mysore")
    "Hubballi" = @("Hubballi", "Hubli", "hubballi")
    "Mangaluru" = @("Mangaluru", "Mangalore")
    "Tumakuru" = @("Tumakuru", "Tumkur")
    "Belagavi" = @("Belagavi", "Belgaum")
    "Hosur" = @("Hosur", "hosur ")
    "Chennai" = @("Chennai", "chennai")
}
$dirtySegMap = @{
    "PG / Hostel" = @("PG / Hostel", "PG / Hostel", "PG/Hostel", "PG & Hostel", "pg / hostel")
    "Hospital" = @("Hospital", "Hospital", "hospital")
    "Hotel" = @("Hotel", "Hotel", "hotel ")
    "College / University" = @("College / University", "College / University", "College")
    "Corporate" = @("Corporate", "Corporate", "corporate")
}

$cutoffDate = [datetime]"2025-12-31"
$monthWeights = @(6, 7, 8, 9, 13, 14, 13, 12, 7, 4, 3, 4) # Strong May-Aug peak!

for ($e = 1; $e -le 2400; $e++) {
    $enqId = "ENQ-{0:D5}" -f $e
    $year = Pick-Weighted @(2024, 2025) @(47, 53)
    $month = Pick-Weighted @(1..12) $monthWeights
    $maxDay = [datetime]::DaysInMonth($year, $month)
    $day = Rand-Int 1 $maxDay
    $enqDate = [datetime]::new($year, $month, $day)
    $isPeak = ($month -ge 5 -and $month -le 8)

    $acctId = "ACC-{0:D3}" -f (Rand-Int 1 250)
    $acct = $acctMap[$acctId]
    $seg = $acct.segment

    # Pick realistic SKU based on segment
    $eligible = switch ($seg) {
        "Hospital" { @("SKU-HSP-01","SKU-HSP-02","SKU-HSP-03","SKU-MAT-03","SKU-PIL-01","SKU-ALM-01","SKU-STR-01") }
        "College / University" { @("SKU-BNK-01","SKU-BNK-02","SKU-COT-02","SKU-ALM-03","SKU-CST-01","SKU-CST-02","SKU-MAT-01") }
        "Hotel" { @("SKU-COT-04","SKU-COT-05","SKU-MAT-02","SKU-PIL-01","SKU-ALM-01","SKU-STR-02") }
        "Corporate" { @("SKU-STR-01","SKU-STR-02","SKU-CST-01","SKU-CST-02","SKU-COT-03","SKU-ALM-02") }
        default { @("SKU-COT-01","SKU-COT-02","SKU-BNK-01","SKU-BNK-02","SKU-BNK-03","SKU-ALM-02","SKU-ALM-03","SKU-MAT-01","SKU-MAT-02","SKU-PIL-01") }
    }
    $sku = Pick $eligible
    $p = $prodMap[$sku]

    $chan = Pick-Weighted $channels $chanWeights
    $estUnits = switch ($acct.account_size_tier) {
        "Small (10-30 beds)" { Rand-Int $p.moq 32 }
        "Medium (31-100 beds)" { Rand-Int ([math]::Max($p.moq, 18)) 85 }
        "Large (101-300 beds)" { Rand-Int ([math]::Max($p.moq, 45)) 180 }
        default { Rand-Int ([math]::Max($p.moq, 90)) 260 }
    }
    $estVal = $estUnits * $p.price
    $rep = Pick $reps

    # Speed-to-lead strongly drives conversion!
    $respBucket = Pick-Weighted @(1, 2, 3, 4) @(30, 31, 21, 18)
    $respHrs = switch ($respBucket) {
        1 { [math]::Round((Rand-Double 0.2 1.95), 2) }
        2 { [math]::Round((Rand-Double 2.0 11.9), 2) }
        3 { [math]::Round((Rand-Double 12.0 23.9), 2) }
        default { [math]::Round((Rand-Double 24.0 96.0), 2) }
    }
    $winProb = switch ($respBucket) {
        1 { 0.62 }
        2 { 0.48 }
        3 { 0.30 }
        default { 0.16 }
    }
    if ($chan -eq "Referral") { $winProb += 0.12 }
    elseif ($chan -eq "WhatsApp Direct") { $winProb += 0.05 }
    elseif ($chan -eq "Cold Outreach") { $winProb -= 0.07 }
    if ($seg -eq "Hospital" -or $seg -eq "College / University") { $winProb += 0.04 }
    $winProb = [math]::Max(0.08, [math]::Min(0.88, $winProb))

    $isWon = ($rng.NextDouble() -lt $winProb)
    $isQualified = $isWon -or ($rng.NextDouble() -lt 0.72)
    $stage = if ($isWon) { "Won" } elseif ($isQualified) { "Quoted - Lost" } else { "Unqualified" }
    $lostReason = if ($isWon) { "" } elseif ($isQualified) { Pick $lostReasons } else { "Low Volume / Out of Scope" }

    # Dirty staging variants for ETL practice
    $rawDate = switch (Rand-Int 1 10) {
        { $_ -le 6 } { $enqDate.ToString("yyyy-MM-dd") }
        { $_ -le 8 } { $enqDate.ToString("dd/MM/yyyy") }
        default { $enqDate.ToString("dd-MMM-yy") }
    }
    $rawCity = if ($rng.NextDouble() -lt 0.32) { Pick $dirtyCityMap[$acct.city] } else { $acct.city }
    $rawSeg = if ($rng.NextDouble() -lt 0.25) { Pick $dirtySegMap[$seg] } else { $seg }
    $rawChan = if ($rng.NextDouble() -lt 0.06) { Pick @("", "NULL", "N/A") }
               elseif ($rng.NextDouble() -lt 0.22) { " $($chan.ToLower()) " }
               else { $chan }
    $rawResp = if ($rng.NextDouble() -lt 0.04) { "" } else { [string]$respHrs }

    $rawRow = [ordered]@{
        enquiry_id = $enqId
        enquiry_date = $rawDate
        account_id = $acctId
        segment = $rawSeg
        city = $rawCity
        sku_id = $sku
        lead_source = $rawChan
        assigned_rep = $rep
        estimated_units = $estUnits
        estimated_value_inr = $estVal
        first_response_hours = $rawResp
        is_qualified = $(if ($isQualified) { "Yes" } else { "No" })
        pipeline_stage = $stage
        lost_reason = $lostReason
    }
    $enqRaw += $rawRow

    # Create 50 intentional duplicate records
    if ($e % 48 -eq 0) {
        $dup = [ordered]@{}
        foreach ($k in $rawRow.Keys) { $dup[$k] = $rawRow[$k] }
        if ($rng.NextDouble() -lt 0.5) { $dup.lead_source = "  " + ([string]$dup.lead_source).ToUpper() }
        $enqRaw += $dup
    }

    if ($isWon) {
        $ordId = "ORD-{0:D5}" -f $orderSeq
        $orderSeq++

        $quoteLagFromEnq = Rand-Int 0 2
        $quoteDate = $enqDate.AddDays($quoteLagFromEnq)
        # Hospitals & Colleges have slower approval committees (drives steel index margin erosion!)
        $quoteToOrderLag = switch ($seg) {
            "Hospital" { Rand-Int 10 38 }
            "College / University" { Rand-Int 12 42 }
            "Corporate" { Rand-Int 6 24 }
            "Hotel" { Rand-Int 4 20 }
            default { Rand-Int 2 16 }
        }
        $ordDate = $quoteDate.AddDays($quoteToOrderLag)
        if ($ordDate -gt $cutoffDate) { $ordDate = $cutoffDate }

        $actualUnits = [math]::Max($p.moq, [math]::Round($estUnits * (Rand-Double 0.85 1.15)))
        # Bulk discount slightly higher for Hospitals / Colleges & Resold bundles
        $disc = if ($actualUnits -ge 100) { Rand-Double 0.06 0.12 }
                elseif ($actualUnits -ge 50) { Rand-Double 0.03 0.07 }
                else { Rand-Double 0.00 0.04 }
        if ($seg -eq "Hospital" -or $seg -eq "College / University") { $disc += Rand-Double 0.01 0.04 }
        if ($p.sup -eq "Resold") { $disc += 0.02 }
        $disc = [math]::Round([math]::Min(0.16, $disc), 4)

        $quotedPrice = $p.price
        $grossVal = [math]::Round($actualUnits * $quotedPrice, 2)
        $finalVal = [math]::Round($grossVal * (1.0 - $disc), 2)

        $qSteelIdx = Get-SteelIndex $quoteDate
        $prodStart = $ordDate.AddDays((Rand-Int 1 3))
        $pSteelIdx = Get-SteelIndex $prodStart

        $quotedUnitCost = $p.cost
        $steelDriftRatio = $pSteelIdx / $qSteelIdx
        $steelShareOfCost = if ($p.sup -eq "Manufactured") { 0.58 } else { 0.0 }
        $actualUnitCost = [math]::Round($quotedUnitCost * (1.0 + ($steelShareOfCost * ($steelDriftRatio - 1.0)) + (Rand-Double (-0.015) 0.025)), 2)

        # Factory stage times (hours)
        $ordPeak = ($ordDate.Month -ge 5 -and $ordDate.Month -le 8)
        $congestion = if ($ordPeak) { Rand-Double 1.38 1.95 } else { Rand-Double 0.88 1.18 }
        $rework = ($p.sup -eq "Manufactured") -and ($rng.NextDouble() -lt $(if ($ordPeak) { 0.16 } else { 0.06 }))

        if ($p.sup -eq "Manufactured") {
            $batchFactor = [math]::Pow(($actualUnits / 12.0), 0.72)
            $cutting = [math]::Round($p.hrs * 0.14 * $batchFactor * (Rand-Double 0.85 1.25), 2)
            # BOTTLENECK: Welding & Powder Coating spike dramatically during peak season!
            $welding = [math]::Round($p.hrs * 0.30 * $batchFactor * $congestion * (Rand-Double 0.90 1.35), 2)
            $grinding = [math]::Round($p.hrs * 0.14 * $batchFactor * (Rand-Double 0.85 1.20), 2)
            $coating = [math]::Round($p.hrs * 0.24 * $batchFactor * ($congestion * 1.15) * (Rand-Double 0.90 1.40), 2)
            $assembly = [math]::Round($p.hrs * 0.11 * $batchFactor * (Rand-Double 0.85 1.20), 2)
            $qc = [math]::Round($p.hrs * 0.07 * $batchFactor * (Rand-Double 0.80 1.30), 2)
            if ($rework) {
                $welding = [math]::Round($welding * 1.25, 2)
                $coating = [math]::Round($coating * 1.32, 2)
            }
            $totalHrs = $cutting + $welding + $grinding + $coating + $assembly + $qc
            $queueOverhead = if ($ordPeak) { Rand-Int 4 10 } else { Rand-Int 1 3 }
            $totalMfgDays = [math]::Max(2, [math]::Ceiling($totalHrs / 14.0) + $queueOverhead)
            $promisedSla = if ($actualUnits -ge 100) { 21 } elseif ($actualUnits -ge 40) { 16 } else { 12 }
        } else {
            # Resold items: zero in-house factory hours! Supplier sourcing + dispatch only
            $cutting = 0; $welding = 0; $grinding = 0; $coating = 0; $assembly = 0; $qc = 0
            $totalMfgDays = Rand-Int 2 6 # Supplier procurement lag
            $promisedSla = 10
        }

        $transitDays = if ($acct.city -eq "Bengaluru") { Rand-Int 1 2 } else { Rand-Int 2 5 }
        $actualDelivDays = $totalMfgDays + $transitDays
        $promisedDelivDate = $ordDate.AddDays($promisedSla)
        $actualDelivDate = $ordDate.AddDays($actualDelivDays)
        $delayDays = $actualDelivDays - $promisedSla
        $slaBreach = if ($delayDays -gt 0) { 1 } else { 0 }

        $reworkCost = if ($rework) { [math]::Round($finalVal * (Rand-Double 0.03 0.075), 2) } else { 0.0 }
        $quotedGM = [math]::Round($finalVal - ($actualUnits * $quotedUnitCost), 2)
        $actualGM = [math]::Round($finalVal - ($actualUnits * $actualUnitCost) - $reworkCost, 2)

        $payStatus = Pick-Weighted @("Paid", "Partial", "Overdue") @(84, 9, 7)
        $daysToPay = if ($payStatus -eq "Paid") { $acct.credit_terms_days + (Rand-Int (-5) 14) }
                     elseif ($payStatus -eq "Partial") { $acct.credit_terms_days + (Rand-Int 15 45) }
                     else { $acct.credit_terms_days + (Rand-Int 35 90) }
        $daysToPay = [math]::Max(0, $daysToPay)

        $ordRows += [ordered]@{
            order_id = $ordId
            enquiry_id = $enqId
            account_id = $acctId
            sku_id = $sku
            supply_type = $p.sup
            quote_date = $quoteDate.ToString("yyyy-MM-dd")
            order_confirmed_date = $ordDate.ToString("yyyy-MM-dd")
            quote_to_order_lag_days = $quoteToOrderLag
            order_units = $actualUnits
            unit_quoted_price_inr = $quotedPrice
            discount_pct = $disc
            gross_order_value_inr = $grossVal
            final_order_value_inr = $finalVal
            quoted_steel_index = $qSteelIdx
            production_steel_index = $pSteelIdx
            quoted_unit_cost_inr = $quotedUnitCost
            actual_unit_cost_inr = $actualUnitCost
            quoted_gross_margin_inr = $quotedGM
            actual_gross_margin_inr = $actualGM
            cutting_hrs = $cutting
            welding_hrs = $welding
            grinding_hrs = $grinding
            powder_coating_hrs = $coating
            assembly_hrs = $assembly
            qc_hrs = $qc
            total_mfg_days = $totalMfgDays
            dispatch_transit_days = $transitDays
            promised_sla_days = $promisedSla
            actual_delivery_days = $actualDelivDays
            promised_delivery_date = $promisedDelivDate.ToString("yyyy-MM-dd")
            actual_delivery_date = $actualDelivDate.ToString("yyyy-MM-dd")
            sla_breach_flag = $slaBreach
            delay_days = $delayDays
            rework_flag = $(if ($rework) { 1 } else { 0 })
            rework_cost_inr = $reworkCost
            payment_status = $payStatus
            days_to_payment = $daysToPay
            is_peak_season = $(if ($ordPeak) { 1 } else { 0 })
        }

        # Generate post-delivery claim/grievance tickets (~56% of late/rework orders, ~48% of normal)
        $claimProb = if ($slaBreach -eq 1 -or $rework) { 0.72 } else { 0.42 }
        if ($claimSeq -le 655 -and $rng.NextDouble() -lt $claimProb) {
            $tktId = "TKT-{0:D5}" -f $claimSeq
            $claimSeq++
            $opened = $actualDelivDate.AddDays((Rand-Int 1 18))
            $rc = if ($p.sup -eq "Resold" -and $rng.NextDouble() -lt 0.35) { "Resold Mattress Quality / Sizing Issue" }
                  elseif ($slaBreach -eq 1 -and $rng.NextDouble() -lt 0.25) { "Delayed Delivery Beyond Promised Date" }
                  else { Pick-Weighted $rootCauses $rootWeights }
            $sev = switch ($rc) {
                "Weld Joint / Stability Defect" { Pick @("High", "Critical") }
                "Invoice / GST Amount Discrepancy" { Pick @("Medium", "High") }
                "Powder Coat Scratches / Transit Damage" { Pick @("Medium", "High", "Critical") }
                default { Pick @("Low", "Medium", "High") }
            }
            $isOpen = ($opened -ge [datetime]"2025-11-28") -and ($rng.NextDouble() -lt 0.55)
            $slaTarget = 30
            if ($isOpen) {
                $age = [math]::Max(1, [math]::Floor(($cutoffDate - $opened).TotalDays) + (Rand-Int 0 6))
                if ($age -gt 38) { $age = 34 }
                $status = if ($age -ge 23) { "Escalated" } else { "Open" }
                $closedStr = ""
                $slaStatus = if ($age -gt $slaTarget) { "Breached" }
                             elseif ($age -ge 23) { "At Risk (23-30d)" }
                             else { "Within SLA" }
                $csat = ""
            } else {
                $age = switch ($rc) {
                    "Powder Coat Scratches / Transit Damage" { Rand-Int 9 36 }
                    "Invoice / GST Amount Discrepancy" { Rand-Int 11 39 }
                    "Missing Hardware / Assembly Parts" { Rand-Int 3 22 }
                    "Weld Joint / Stability Defect" { Rand-Int 14 42 }
                    default { Rand-Int 4 28 }
                }
                $closedStr = $opened.AddDays($age).ToString("yyyy-MM-dd")
                $status = "Closed"
                $slaStatus = if ($age -le $slaTarget) { "Met" } else { "Breached" }
                $csat = if ($age -le 12) { Pick @(4, 5, 5) }
                        elseif ($age -le 24) { Pick @(3, 4, 4) }
                        elseif ($age -le 30) { Pick @(2, 3, 4) }
                        else { Pick @(1, 2, 2, 3) }
            }
            $disputeAmt = if ($rc -eq "Invoice / GST Amount Discrepancy") { [math]::Round($finalVal * (Rand-Double 0.03 0.14), 2) }
                          elseif ($rc -eq "Powder Coat Scratches / Transit Damage" -or $rc -eq "Weld Joint / Stability Defect") { [math]::Round($finalVal * (Rand-Double 0.02 0.09), 2) }
                          else { [math]::Round($finalVal * (Rand-Double 0.005 0.03), 2) }
            $resCost = if ($status -eq "Closed") { [math]::Round($disputeAmt * (Rand-Double 0.25 0.85), 2) } else { 0.0 }
            $fcr = if ($age -le 4) { 1 } else { 0 }
            $escalations = if ($age -gt 25) { Rand-Int 2 4 } elseif ($age -gt 14) { Rand-Int 0 2 } else { 0 }
            $touches = [math]::Max(1, [math]::Ceiling($age / 4.5) + $escalations)

            $claimRows += [ordered]@{
                ticket_id = $tktId
                order_id = $ordId
                account_id = $acctId
                sku_id = $sku
                opened_date = $opened.ToString("yyyy-MM-dd")
                closed_date = $closedStr
                ticket_status = $status
                ageing_days = $age
                sla_target_days = $slaTarget
                sla_status = $slaStatus
                root_cause_category = $rc
                severity = $sev
                assigned_team = $teams[$rc]
                claim_dispute_amount_inr = $disputeAmt
                resolution_cost_inr = $resCost
                first_contact_resolution_flag = $fcr
                escalation_count = $escalations
                csat_score_1to5 = $csat
                outreach_touches = $touches
            }
        }
    }
}

Write-CsvRows (Join-Path $OutDir "dim_raw_material_index.csv") @("week_start_date","steel_index_base100","powder_coat_index_base100","freight_fuel_index_base100","steel_price_per_kg_inr") $matRows
Write-CsvRows (Join-Path $OutDir "dim_products.csv") @("sku_id","product_name","category","supply_type","std_unit_price_inr","std_unit_cost_inr","steel_weight_kg","std_moq","std_factory_hours_per_unit","hsn_gst_rate_pct","warranty_months") $prodRows
Write-CsvRows (Join-Path $OutDir "dim_accounts.csv") @("account_id","account_name","segment","city","zone_or_tier","account_size_tier","credit_terms_days","first_seen_date","acquisition_channel") $acctRows
Write-CsvRows (Join-Path $OutDir "fact_enquiries_raw.csv") @("enquiry_id","enquiry_date","account_id","segment","city","sku_id","lead_source","assigned_rep","estimated_units","estimated_value_inr","first_response_hours","is_qualified","pipeline_stage","lost_reason") $enqRaw
Write-CsvRows (Join-Path $OutDir "fact_orders_fulfillment.csv") @("order_id","enquiry_id","account_id","sku_id","supply_type","quote_date","order_confirmed_date","quote_to_order_lag_days","order_units","unit_quoted_price_inr","discount_pct","gross_order_value_inr","final_order_value_inr","quoted_steel_index","production_steel_index","quoted_unit_cost_inr","actual_unit_cost_inr","quoted_gross_margin_inr","actual_gross_margin_inr","cutting_hrs","welding_hrs","grinding_hrs","powder_coating_hrs","assembly_hrs","qc_hrs","total_mfg_days","dispatch_transit_days","promised_sla_days","actual_delivery_days","promised_delivery_date","actual_delivery_date","sla_breach_flag","delay_days","rework_flag","rework_cost_inr","payment_status","days_to_payment","is_peak_season") $ordRows
Write-CsvRows (Join-Path $OutDir "fact_service_claims_sla.csv") @("ticket_id","order_id","account_id","sku_id","opened_date","closed_date","ticket_status","ageing_days","sla_target_days","sla_status","root_cause_category","severity","assigned_team","claim_dispute_amount_inr","resolution_cost_inr","first_contact_resolution_flag","escalation_count","csat_score_1to5","outreach_touches") $claimRows
Write-Host "DONE! All synthetic portfolio CSV files created."
