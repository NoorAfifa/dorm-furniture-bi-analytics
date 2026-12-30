-- ============================================================================
-- DORM FURNITURE — COMPLETE MYSQL 8 ANALYTICS SCRIPT
-- Dataset: 100% Synthetic Simulated Data (Portfolio Project by Noor Afifa)
-- Tip: Create database `dorm_analytics`, import all 6 CSVs, then run section by section!
-- ============================================================================

CREATE DATABASE IF NOT EXISTS dorm_analytics;
USE dorm_analytics;

-- ============================================================================
-- STEP 1: DATA CLEANING & DEDUPLICATION (fact_enquiries_raw -> enquiries_clean)
-- Goal: Remove 50 duplicate enquiry_ids, standardize city/segment/lead_source,
--       and keep NULL/blank response hours clearly visible instead of deleting rows.
-- ============================================================================
DROP TABLE IF EXISTS enquiries_clean;

CREATE TABLE enquiries_clean AS
WITH ranked AS (
    SELECT
        TRIM(enquiry_id) AS enquiry_id,
        enquiry_date,
        TRIM(account_id) AS account_id,
        CASE
            WHEN LOWER(TRIM(segment)) LIKE 'pg%' THEN 'PG / Hostel'
            WHEN LOWER(TRIM(segment)) LIKE 'hospital%' THEN 'Hospital'
            WHEN LOWER(TRIM(segment)) LIKE 'hotel%' THEN 'Hotel'
            WHEN LOWER(TRIM(segment)) LIKE 'college%' THEN 'College / University'
            WHEN LOWER(TRIM(segment)) LIKE 'corporate%' THEN 'Corporate'
            ELSE 'Other'
        END AS segment_clean,
        CASE
            WHEN LOWER(TRIM(city)) IN ('blr', 'bangalore', 'bengaluru') THEN 'Bengaluru'
            WHEN LOWER(TRIM(city)) IN ('mysore', 'mysuru') THEN 'Mysuru'
            WHEN LOWER(TRIM(city)) IN ('hubli', 'hubballi') THEN 'Hubballi'
            WHEN LOWER(TRIM(city)) IN ('mangalore', 'mangaluru') THEN 'Mangaluru'
            WHEN LOWER(TRIM(city)) IN ('tumkur', 'tumakuru') THEN 'Tumakuru'
            WHEN LOWER(TRIM(city)) IN ('belgaum', 'belagavi') THEN 'Belagavi'
            WHEN LOWER(TRIM(city)) = 'hosur' THEN 'Hosur'
            WHEN LOWER(TRIM(city)) = 'chennai' THEN 'Chennai'
            ELSE TRIM(city)
        END AS city_clean,
        TRIM(sku_id) AS sku_id,
        CASE
            WHEN lead_source IS NULL
              OR UPPER(TRIM(lead_source)) IN ('', 'NULL', 'N/A') THEN 'Unknown / Unattributed'
            WHEN LOWER(TRIM(lead_source)) = 'whatsapp direct' THEN 'WhatsApp Direct'
            WHEN LOWER(TRIM(lead_source)) = 'indiamart' THEN 'IndiaMART'
            WHEN LOWER(TRIM(lead_source)) = 'google search' THEN 'Google Search'
            WHEN LOWER(TRIM(lead_source)) = 'website bulk form' THEN 'Website Bulk Form'
            WHEN LOWER(TRIM(lead_source)) = 'cold outreach' THEN 'Cold Outreach'
            WHEN LOWER(TRIM(lead_source)) = 'referral' THEN 'Referral'
            WHEN LOWER(TRIM(lead_source)) = 'instagram' THEN 'Instagram'
            ELSE TRIM(lead_source)
        END AS lead_source_clean,
        TRIM(assigned_rep) AS assigned_rep,
        estimated_units,
        estimated_value_inr,
        NULLIF(TRIM(first_response_hours), '') AS first_response_hours_num,
        TRIM(is_qualified) AS is_qualified,
        TRIM(pipeline_stage) AS pipeline_stage,
        TRIM(lost_reason) AS lost_reason,
        ROW_NUMBER() OVER (
            PARTITION BY TRIM(enquiry_id)
            ORDER BY enquiry_id
        ) AS rn
    FROM fact_enquiries_raw
)
SELECT
    enquiry_id, enquiry_date, account_id, segment_clean, city_clean,
    sku_id, lead_source_clean, assigned_rep, estimated_units,
    estimated_value_inr,
    CAST(first_response_hours_num AS DECIMAL(10,2)) AS first_response_hours,
    is_qualified, pipeline_stage, lost_reason
FROM ranked
WHERE rn = 1;

-- Verify cleaning: expect 2,400 clean rows (50 duplicates removed) & 126 Unknown lead sources
SELECT COUNT(*) AS raw_rows FROM fact_enquiries_raw;
SELECT COUNT(*) AS clean_rows FROM enquiries_clean;
SELECT COUNT(*) AS unknown_lead_sources
FROM enquiries_clean
WHERE lead_source_clean = 'Unknown / Unattributed';

-- Data integrity rule check: Resold SKUs MUST have 0 factory hours (expect 0 rows)
SELECT COUNT(*) AS resold_with_factory_hours
FROM fact_orders_fulfillment
WHERE supply_type = 'Resold'
  AND (welding_hrs > 0 OR powder_coating_hrs > 0 OR cutting_hrs > 0);


-- ============================================================================
-- STEP 2: SPEED-TO-LEAD CONVERSION FUNNEL
-- Expected: <2h = 65.3% | 2-12h = 52.7% | 12-24h = 34.6% | 24h+ = 20.4%
-- ============================================================================
WITH bucketed AS (
    SELECT
        enquiry_id,
        pipeline_stage,
        estimated_value_inr,
        CASE
            WHEN first_response_hours IS NULL THEN '5. Missing SLA Log'
            WHEN first_response_hours < 2     THEN '1. Under 2 Hours'
            WHEN first_response_hours < 12    THEN '2. 2 - 12 Hours'
            WHEN first_response_hours < 24    THEN '3. 12 - 24 Hours'
            ELSE '4. 24+ Hours'
        END AS response_bucket
    FROM enquiries_clean
)
SELECT
    response_bucket,
    COUNT(*) AS total_enquiries,
    SUM(CASE WHEN pipeline_stage = 'Won' THEN 1 ELSE 0 END) AS won_orders,
    ROUND(100.0 * SUM(CASE WHEN pipeline_stage = 'Won' THEN 1 ELSE 0 END) / COUNT(*), 1) AS win_rate_pct
FROM bucketed
GROUP BY response_bucket
ORDER BY response_bucket;


-- ============================================================================
-- STEP 3: FACTORY STAGE BOTTLENECKS (AVG + MEDIAN P50 + P90 IN MYSQL 8!)
-- Note: MySQL 8 doesn't have PERCENTILE_CONT(), so we use ROW_NUMBER() + COUNT()!
-- Expected: Welding (~1.74x) & Powder Coating (~1.73x) spike in Peak (May-Aug).
-- ============================================================================
WITH unpivoted AS (
    SELECT is_peak_season, '1. Cutting' AS stage, cutting_hrs AS hrs FROM fact_orders_fulfillment WHERE supply_type = 'Manufactured'
    UNION ALL SELECT is_peak_season, '2. Welding', welding_hrs FROM fact_orders_fulfillment WHERE supply_type = 'Manufactured'
    UNION ALL SELECT is_peak_season, '3. Grinding', grinding_hrs FROM fact_orders_fulfillment WHERE supply_type = 'Manufactured'
    UNION ALL SELECT is_peak_season, '4. Powder Coating', powder_coating_hrs FROM fact_orders_fulfillment WHERE supply_type = 'Manufactured'
    UNION ALL SELECT is_peak_season, '5. Assembly', assembly_hrs FROM fact_orders_fulfillment WHERE supply_type = 'Manufactured'
    UNION ALL SELECT is_peak_season, '6. Quality Check', qc_hrs FROM fact_orders_fulfillment WHERE supply_type = 'Manufactured'
),
ordered AS (
    SELECT
        stage,
        is_peak_season,
        hrs,
        ROW_NUMBER() OVER (PARTITION BY stage, is_peak_season ORDER BY hrs) AS rn,
        COUNT(*)     OVER (PARTITION BY stage, is_peak_season) AS cnt
    FROM unpivoted
)
SELECT
    stage,
    CASE WHEN is_peak_season = 1 THEN 'Peak (May-Aug)' ELSE 'Off-Peak' END AS season,
    ROUND(AVG(hrs), 2) AS avg_hrs,
    ROUND(AVG(CASE WHEN rn IN (FLOOR((cnt + 1) / 2), CEIL((cnt + 1) / 2)) THEN hrs END), 2) AS p50_median_hrs,
    ROUND(MAX(CASE WHEN rn = CEIL(cnt * 0.90) THEN hrs END), 2) AS p90_tail_hrs
FROM ordered
GROUP BY stage, is_peak_season
ORDER BY stage, season;

-- Delivery SLA breach rate: Peak (7.7%) vs Off-Peak (0.6%) = 12.8x jump!
SELECT
    CASE WHEN is_peak_season = 1 THEN 'Peak (May-Aug)' ELSE 'Off-Peak' END AS season,
    COUNT(*) AS orders,
    SUM(sla_breach_flag) AS late_orders,
    ROUND(100.0 * SUM(sla_breach_flag) / COUNT(*), 1) AS sla_breach_pct
FROM fact_orders_fulfillment
GROUP BY is_peak_season;


-- ============================================================================
-- STEP 4: STEEL-INDEX MARGIN EROSION (MANUFACTURED vs RESOLD + BY SEGMENT)
-- Expected Manufactured: 27.55% quoted vs 26.47% actual (₹67.14L erosion)
-- Expected Resold:       7.50% actual margin
-- ============================================================================
SELECT
    supply_type,
    COUNT(*) AS orders,
    ROUND(SUM(final_order_value_inr) / 100000, 2) AS revenue_lakhs,
    ROUND(100.0 * SUM(quoted_gross_margin_inr) / SUM(final_order_value_inr), 2) AS quoted_gm_pct,
    ROUND(100.0 * SUM(actual_gross_margin_inr) / SUM(final_order_value_inr), 2) AS actual_gm_pct,
    ROUND(SUM(quoted_gross_margin_inr - actual_gross_margin_inr) / 100000, 2) AS margin_erosion_lakhs
FROM fact_orders_fulfillment
GROUP BY supply_type;

SELECT
    a.segment,
    COUNT(*) AS orders,
    ROUND(SUM(o.final_order_value_inr) / 100000, 1) AS rev_lakhs,
    ROUND(100.0 * SUM(o.quoted_gross_margin_inr) / SUM(o.final_order_value_inr), 2) AS quoted_gm_pct,
    ROUND(100.0 * SUM(o.actual_gross_margin_inr) / SUM(o.final_order_value_inr), 2) AS actual_gm_pct,
    ROUND(SUM(o.quoted_gross_margin_inr - o.actual_gross_margin_inr) / 100000, 2) AS erosion_lakhs
FROM fact_orders_fulfillment o
JOIN dim_accounts a ON o.account_id = a.account_id
WHERE o.supply_type = 'Manufactured'
GROUP BY a.segment
ORDER BY erosion_lakhs DESC;


-- ============================================================================
-- STEP 5: POST-DELIVERY 30-DAY CLAIMS PARETO (VOLUME vs SLA BREACHES)
-- Twist: Top 3 by volume = 62.3%, but 100% of 61 breaches come from 3 causes!
-- ============================================================================
WITH cause_stats AS (
    SELECT
        root_cause_category,
        COUNT(*) AS total_tickets,
        SUM(CASE WHEN sla_status = 'Breached' THEN 1 ELSE 0 END) AS breached_tickets
    FROM fact_service_claims_sla
    GROUP BY root_cause_category
)
SELECT
    root_cause_category,
    total_tickets,
    ROUND(100.0 * total_tickets / SUM(total_tickets) OVER (), 1) AS pct_of_tickets,
    ROUND(100.0 * SUM(total_tickets) OVER (
        ORDER BY total_tickets DESC
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) / SUM(total_tickets) OVER (), 1) AS cumulative_pct,
    breached_tickets
FROM cause_stats
ORDER BY total_tickets DESC;


-- ============================================================================
-- STEP 6: ACTIVE OPEN / ESCALATED CLAIMS WATCHLIST (DAILY OPS TRIAGE)
-- ============================================================================
SELECT
    c.ticket_id,
    a.account_name,
    a.segment,
    c.root_cause_category,
    c.ticket_status,
    c.ageing_days,
    c.sla_target_days - c.ageing_days AS days_left,
    c.claim_dispute_amount_inr,
    DENSE_RANK() OVER (ORDER BY c.ageing_days DESC, c.claim_dispute_amount_inr DESC) AS priority_rank
FROM fact_service_claims_sla c
JOIN dim_accounts a ON c.account_id = a.account_id
WHERE c.ticket_status IN ('Open', 'Escalated')
ORDER BY priority_rank;
