# Data Dictionary — Synthetic Portfolio Dataset

> **Disclaimer & Real Domain Reference:** Product categories, factory workflow stages (`Cutting → Welding → Grinding → Powder Coating → Assembly → QC`), and the **`Manufactured` vs. `Resold` (partner-sourced mattresses & pillows)** split reflect the real business model of **[dormfurniture.in](https://dormfurniture.in)** (Bengaluru, brand launched online in **2026**). Every **account name, price, cost, GST slab, order volume, margin, and SLA claim row** inside these 6 CSVs is **100% synthetically generated** using [generate_synthetic_data.ps1](file:///c:/Users/Shahrukh/Desktop/DORM%20FURNITURE%20DIGITAL%20GROWTH/09-Career-Portfolio/flagship-project-dorm-operations/data/generate_synthetic_data.ps1) — never treat simulated values as actual company pricing or financials.

---

## Table 1: `dim_accounts.csv` (250 rows)
- `account_id` (PK): Unique account identifier (`ACC-001`..`ACC-250`)
- `account_name`: Fictional B2B institutional name
- `segment`: `PG / Hostel`, `Hospital`, `Hotel`, `College / University`, `Corporate`
- `city` / `zone_or_tier`: Bengaluru zones + Karnataka/South India outstation cities
- `account_size_tier`: Bed/capacity band (`Small`, `Medium`, `Large`, `Enterprise`)
- `credit_terms_days`: Contractual payment terms (`0` to `60`)
- `acquisition_channel`: Original buyer source

## Table 2: `dim_products.csv` (22 rows)
- `sku_id` (PK): Product SKU code
- `supply_type`: **`Manufactured`** (in-house iron/steel furniture) vs **`Resold`** (mattresses & pillows — zero factory hours!)
- `std_unit_price_inr` / `std_unit_cost_inr`: Standard list price & baseline unit cost *(synthetic)*
- `steel_weight_kg`: Raw steel mass per unit (`0` for resold items)
- `std_factory_hours_per_unit`: Baseline fabrication hours (`0.0` for resold items)
- `hsn_gst_rate_pct`: Illustrative GST slab (`12%` or `18%` — *verify before real business use*)

## Table 3: `dim_raw_material_index.csv` (105 rows)
- `week_start_date` (PK): Weekly date grain (Jan 2024 – Jan 2026)
- `steel_index_base100`: Simulated MS steel price index (spikes mid-2024 and mid-2025)
- `powder_coat_index_base100` / `freight_fuel_index_base100`: Secondary input indices
- `steel_price_per_kg_inr`: Illustrative weekly ₹/kg steel price

## Table 4: `fact_enquiries_raw.csv` (2,450 rows — **INTENTIONALLY DIRTY STAGING TABLE**)
> Clean this table in **Excel Power Query** or **SQL** before joining to downstream tables!

Planted data-quality issues to catch & document:
1. **50 duplicate `enquiry_id` rows** (exact and slight uppercase/whitespace variations)
2. **Mixed date formats** (`YYYY-MM-DD`, `DD/MM/YYYY`, `DD-MMM-YY`)
3. **Inconsistent `city` spellings** (`Blr`, `Bangalore`, `bengaluru`, `BANGALORE`, `Mysore`, `Hubli`, `Tumkur`, `Belgaum`, trailing spaces)
4. **Inconsistent `segment` labels** (`PG/Hostel`, `PG & Hostel`, `pg / hostel`, lowercase/spaces)
5. **Missing/dirty `lead_source`** (`""`, `"NULL"`, `"N/A"`, lowercase + whitespace)
6. **Missing `first_response_hours`** (~4% blank rows)

## Table 5: `fact_orders_fulfillment.csv` (1,110 rows)
- Links to `enquiry_id`, `account_id`, `sku_id`
- **Financial & Steel Margin Fields:** `quote_to_order_lag_days`, `quoted_steel_index`, `production_steel_index`, `quoted_gross_margin_inr`, `actual_gross_margin_inr`, `rework_cost_inr`
- **7-Stage Factory Hours:** `cutting_hrs`, `welding_hrs`, `grinding_hrs`, `powder_coating_hrs`, `assembly_hrs`, `qc_hrs` *(all `0` for `Resold` SKUs!)*
- **Delivery & SLA:** `promised_sla_days`, `actual_delivery_days`, `sla_breach_flag` (`1`/`0`), `delay_days`, `is_peak_season` (`1` = May–Aug)

## Table 6: `fact_service_claims_sla.csv` (504 rows)
- Mirrors a **30-day Resolution Team SLA** workflow: `opened_date`, `closed_date`, `ticket_status` (`Closed`, `Open`, `Escalated`), `ageing_days`, `sla_target_days` (`30`), `sla_status` (`Met`, `Breached`, `At Risk (23-30d)`, `Within SLA`)
- **Diagnostics:** `root_cause_category`, `severity`, `assigned_team`, `claim_dispute_amount_inr`, `resolution_cost_inr`, `first_contact_resolution_flag`, `escalation_count`, `csat_score_1to5`, `outreach_touches`
