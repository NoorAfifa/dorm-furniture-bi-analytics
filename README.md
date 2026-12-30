# DORM FURNITURE — Manufacturing, Supply Chain & BI Analytics

> **Real Business Context vs. Simulated Data Disclaimer:**  
> This project is modeled on **[dormfurniture.in](https://dormfurniture.in)** — a real Bengaluru-based iron & steel furniture manufacturer (brand launched online in **2026**, own factory covering cutting, welding, grinding, assembly, painting, powder coating, and drilling).  
> Because private customer lists, wholesale pricing, and financial records are confidential, all **customer names, order volumes, prices, costs, steel indices, and SLA claim rows** in `data/` are **100% synthetically simulated** for analytics portfolio demonstration. Never treat simulated figures as actual DORM FURNITURE financials.

## 1. Real Business Context ([dormfurniture.in](https://dormfurniture.in))
- **Core Segments:** Hostels, PG accommodations, hospitals & healthcare facilities, hotels & lodges, colleges/educational institutions, corporate/government purchasing departments, and wholesale dealers.
- **Manufactured In-House:** Iron & steel cots, multi-tier/storage bunker beds, hospital beds, single/double/multi-sharing iron almirahs, steel storage lockers/wardrobes, and custom iron furniture.
- **Resold (Partner-Sourced — Never Described as Manufactured):** Mattresses and pillows supplied alongside beds for complete institutional room setups.
- **Factory Stages Modeled:** Cutting → Welding → Grinding → Powder Coating / Painting → Assembly → Quality Check → Dispatch.

## 2. Business Problem
Institutional furniture buyers generate high-volume bulk enquiries — yet teams often struggle with three hidden leaks:
1. **Slow first responses** quietly kill convertible bulk leads.
2. **Seasonal manufacturing bottlenecks** (May–Aug admission rush) break delivery SLAs.
3. **Steel price drift** between quote and production silently erodes gross margins.

This end-to-end project connects **enquiry → quotation → multi-stage factory production → post-delivery 30-day claims** inside one relational Star Schema.

---

## 3. Data Architecture (6-Table Star Schema)

```mermaid
flowchart LR
    RAW["fact_enquiries_raw.csv\n(2,450 dirty rows)"] -->|Power Query / SQL ETL| ENQ["enquiries_clean\n(2,400 unique rows)"]
    ACC["dim_accounts.csv\n(250 B2B buyers)"] --> ENQ
    ACC --> ORD["fact_orders_fulfillment.csv\n(1,110 won orders)"]
    PRD["dim_products.csv\n(22 SKUs: Mfg vs Resold)"] --> ORD
    MAT["dim_raw_material_index.csv\n(105 weekly index rows)"] --> ORD
    ORD --> SLA["fact_service_claims_sla.csv\n(504 post-delivery claims)"]
    ACC --> SLA
```

---

## 4. Verified Key Findings

| Area | Key Finding | Business Impact |
| :--- | :--- | :--- |
| **Data Hygiene** | **50** duplicate `enquiry_id`s, **126** blank/`NULL`/`N/A` lead sources, mixed date/city/segment formats | Prevented double-counted pipeline & skewed attribution |
| **Speed-to-Lead** | **`<2h`:** **65.3%** win rate vs **`24h+`:** **20.4%** (`2–12h`: 52.7%, `12–24h`: 34.6%) | **3.2×** higher conversion when responding under 2 hours |
| **Peak Bottlenecks** | **Welding:** `6.71h → 11.65h` (**1.74×**) & **Powder Coating:** `6.40h → 11.07h` (**1.73×**) | Peak SLA breaches jump **12.8×** (**7.7%** May–Aug vs **0.6%** off-peak) |
| **Margin Erosion** | Manufactured lines: **27.55% quoted vs 26.47% realised** (**₹67.14L erosion**); Resold: **7.50%** | Hospital (**₹22.20L**) & College (**₹19.27L**) tenders drive most leakage |
| **Claims Pareto** | Top 3 by volume = **62.3%** (`Powder Coat`, `Missing Hardware`, `Invoice/GST`) | **100% of all 61 SLA breaches** come from 3 causes (`Invoice/GST` 25, `Weld Defect` 20, `Powder Coat` 16) |

---

## 5. Business Recommendations
1. **Enforce a `<2-hour` first-response SLA** on WhatsApp & bulk web enquiries.
2. **Pre-position welding & powder-coating capacity** before May (extra shifts / batch scheduling).
3. **Cap Hospital & College tender quote validity at 14–15 days** with steel-index escalation clauses.
4. **Mandate transit edge-protection & pre-dispatch GST invoice checks** to eliminate the 3 breach drivers.

---

## 6. Folder Structure
```text
dorm-furniture-bi-analytics/
├── README.md                          ← You are here
├── data/
│   ├── DATA-DICTIONARY.md             ← Column guide & planted dirty-data list
│   ├── dim_accounts.csv               ← 250 B2B institutional accounts
│   ├── dim_products.csv               ← 22 SKUs (Manufactured vs Resold)
│   ├── dim_raw_material_index.csv     ← 105 weekly steel/coat/freight indices
│   ├── fact_enquiries_raw.csv         ← 2,450 dirty raw enquiries (ETL practice)
│   ├── fact_orders_fulfillment.csv    ← 1,110 won multi-stage orders
│   ├── fact_service_claims_sla.csv    ← 504 post-delivery 30-day SLA claims
│   └── generate_synthetic_data.ps1    ← Reproducible generator script
├── sql/
│   └── 01_mysql_complete_analysis.sql ← Working MySQL 8 queries (with plain-English comments)
├── python/
│   └── dorm_eda_and_validation.ipynb  ← Complete EDA, cleaning & Matplotlib charts notebook
└── excel-and-powerbi/
    └── STEP-BY-STEP-GUIDE.md          ← Power Query, DAX measures & 4-page dashboard wireframe
```

## 7. How to Run
- **Python (Google Colab / Jupyter):** Upload `python/dorm_eda_and_validation.ipynb` + the CSVs from `data/` and click **Run All**.
- **MySQL 8:** Import the 6 CSVs via Table Data Import Wizard into a `dorm_analytics` database, then run `sql/01_mysql_complete_analysis.sql`.
- **Excel / Power BI:** Follow `excel-and-powerbi/STEP-BY-STEP-GUIDE.md`.

---
**Author:** [Noor Afifa](https://www.linkedin.com/in/noor-afifa-7289b8249) · [Portfolio](https://noorafifa.github.io) · [GitHub](https://github.com/NoorAfifa)
