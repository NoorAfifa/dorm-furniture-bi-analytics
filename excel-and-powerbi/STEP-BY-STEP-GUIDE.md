# Excel & Power BI Step-by-Step Build Guide — DORM FURNITURE

> Use this simple checklist to build the Excel cleaning layer and the 4-page Power BI dashboard **without getting overwhelmed**.

---

## Part A: Excel Power Query Cleaning (15–20 Minutes)
1. Open a blank Excel workbook → **Data → Get Data → From File → From Text/CSV** → select `data/fact_enquiries_raw.csv` → click **Transform Data**.
2. In Power Query, apply these **5 clean steps** (Excel records them automatically in *Applied Steps*):
   - **Trim & Clean:** Right-click `enquiry_id`, `city`, `segment`, `lead_source` → **Transform → Trim**.
   - **Remove Duplicates:** Select `enquiry_id` → **Home → Remove Rows → Remove Duplicates** *(removes exact 50 dupes → `2,400` rows left!)*.
   - **Replace Values:** Standardise `city` (`Blr`, `Bangalore`, `bengaluru` → `Bengaluru`; `mysore` → `Mysuru`; `hubli` → `Hubballi`; `mangalore` → `Mangaluru`; `tumkur` → `Tumakuru`; `belgaum` → `Belagavi`).
   - **Fix `lead_source`:** Replace `""`, `"NULL"`, `"N/A"` with `"Unknown / Unattributed"`, then **Transform → Capitalize Each Word**.
   - **Change Type:** Set `first_response_hours` to **Decimal Number** and `enquiry_date` to **Date (Using Locale: English India / UK)**.
3. Click **Close & Load To… → Table** on a sheet named `enquiries_clean`.
4. Insert a **PivotTable** on `enquiries_clean` → check `Count of enquiry_id` = **`2,400`** and `Unknown / Unattributed` = **`126`**!

---

## Part B: Power BI Star Schema Model (10 Minutes)
1. Open **Power BI Desktop** (free on Windows) → **Get Data → Text/CSV** and import all 6 CSVs (for `fact_enquiries_raw.csv`, copy the same 5 Power Query steps above!).
2. Switch to **Model View** and verify these **1-to-Many (`1 → *`)** relationships:
   - `dim_accounts[account_id]` **1 → \*** `enquiries_clean[account_id]`
   - `dim_accounts[account_id]` **1 → \*** `fact_orders_fulfillment[account_id]`
   - `dim_accounts[account_id]` **1 → \*** `fact_service_claims_sla[account_id]`
   - `dim_products[sku_id]` **1 → \*** `fact_orders_fulfillment[sku_id]`
   - `fact_orders_fulfillment[order_id]` **1 → \*** `fact_service_claims_sla[order_id]`

---

## Part C: Copy-Paste DAX Measures (Create a `_Measures` Table)
```dax
Total Won Orders = COUNTROWS(fact_orders_fulfillment)

Total Revenue (Lakhs) =
DIVIDE(SUM(fact_orders_fulfillment[final_order_value_inr]), 100000)

Quoted GM % =
DIVIDE(
    SUM(fact_orders_fulfillment[quoted_gross_margin_inr]),
    SUM(fact_orders_fulfillment[final_order_value_inr])
)

Actual GM % =
DIVIDE(
    SUM(fact_orders_fulfillment[actual_gross_margin_inr]),
    SUM(fact_orders_fulfillment[final_order_value_inr])
)

Margin Erosion (Lakhs) =
DIVIDE(
    SUM(fact_orders_fulfillment[quoted_gross_margin_inr]) -
    SUM(fact_orders_fulfillment[actual_gross_margin_inr]),
    100000
)

SLA Breach Rate % =
DIVIDE(
    SUM(fact_orders_fulfillment[sla_breach_flag]),
    COUNTROWS(fact_orders_fulfillment)
)

Active Day-23+ Claims =
CALCULATE(
    COUNTROWS(fact_service_claims_sla),
    fact_service_claims_sla[ticket_status] IN {"Open", "Escalated"},
    fact_service_claims_sla[ageing_days] >= 23
)
```

---

## Part D: 4-Page Dashboard Layout (Theme: `#6B2737` Burgundy · `#F4F1EB` Off-White · `#292A2C` Charcoal)
- **Page 1 — Executive Pulse:** 4 KPI cards (`Revenue`, `Actual GM %`, `Margin Erosion`, `SLA Breach Rate %`) + Monthly trend line + `Manufactured` vs `Resold` bar comparison.
- **Page 2 — Speed-to-Lead Funnel:** Bar chart of Win Rate by Response Bucket (`<2h: 65.3%` → `24h+: 20.4%`) + Segment slicer (`Hospital`, `College`, `PG/Hostel`, `Hotel`, `Corporate`).
- **Page 3 — Factory Bottlenecks:** Clustered bar of Avg Stage Hours split by `Peak` vs `Off-Peak` (highlight `Welding 1.74×` & `Powder Coating 1.73×`) + Margin Erosion by Segment table.
- **Page 4 — Claims Pareto & SLA Triage:** Combo chart (Ticket count + Cumulative %) + Toggle/Bar of `Breached Tickets` (proving **100% of 61 breaches come from 3 causes**!) + Active Queue table.

Export screenshots into a `screenshots/` folder and embed them at the top of `README.md`!
