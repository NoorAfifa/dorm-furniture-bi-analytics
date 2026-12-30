-- ============================================================================
-- B2B INSTITUTIONAL QUOTE-TO-CASH, FACTORY BOTTLENECK & SLA ANALYTICS
-- Dialect: Standard SQL (PostgreSQL / DuckDB — minor tweaks for MySQL/SQL Server)
-- Dataset: 100% Synthetic Portfolio Data (Dorm Furniture Domain)
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 1. DATA CLEANING & DEDUPLICATION (fact_enquiries_raw -> enquiries_clean)
-- ----------------------------------------------------------------------------
WITH standardized AS (
    SELECT
        TRIM(enquiry_id) AS enquiry_id,
        enquiry_date, -- Parse mixed formats in Power Query / TO_DATE / TRY_CAST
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
            ELSE INITCAP(TRIM(city))
        END AS city_clean,
        TRIM(sku_id) AS sku_id,
        CASE
            WHEN lead_source IS NULL OR TRIM(lead_source) IN ('', 'NULL', 'N/A') THEN 'Unknown / Unattributed'
            ELSE INITCAP(TRIM(lead_source))
        END AS lead_source_clean,
        assigned_rep,
        estimated_units,
        estimated_value_inr,
        NULLIF(TRIM(CAST(first_response_hours AS VARCHAR)), '') AS first_response_hours_raw,
        pipeline_stage,
        lost_reason,
        ROW_NUMBER() OVER (PARTITION BY TRIM(enquiry_id) ORDER BY enquiry_id) AS rn
    FROM fact_enquiries_raw
)
SELECT *
FROM standardized
WHERE rn = 1;


-- ----------------------------------------------------------------------------
-- 2. SPEED-TO-LEAD CONVERSION FUNNEL (Altruist / B2B Sales Analytics Skill)
-- ----------------------------------------------------------------------------
WITH bucketed AS (
    SELECT
        enquiry_id,
        lead_source_clean,
        pipeline_stage,
        estimated_value_inr,
        CASE
            WHEN CAST(first_response_hours_raw AS DECIMAL(10,2)) < 2  THEN '1. Under 2 Hours'
            WHEN CAST(first_response_hours_raw AS DECIMAL(10,2)) < 12 THEN '2. 2 - 12 Hours'
            WHEN CAST(first_response_hours_raw AS DECIMAL(10,2)) < 24 THEN '3. 12 - 24 Hours'
            WHEN first_response_hours_raw IS NULL                      THEN '5. Missing SLA Log'
            ELSE '4. 24+ Hours'
        END AS response_bucket
    FROM enquiries_clean
)
SELECT
    response_bucket,
    COUNT(*) AS total_enquiries,
    SUM(CASE WHEN pipeline_stage = 'Won' THEN 1 ELSE 0 END) AS won_deals,
    ROUND(100.0 * SUM(CASE WHEN pipeline_stage = 'Won' THEN 1 ELSE 0 END) / COUNT(*), 2) AS win_rate_pct,
    ROUND(SUM(CASE WHEN pipeline_stage = 'Won' THEN estimated_value_inr ELSE 0 END) / 100000.0, 2) AS won_value_lakhs
FROM bucketed
GROUP BY response_bucket
ORDER BY response_bucket;


-- ----------------------------------------------------------------------------
-- 3. FACTORY STAGE BOTTLENECK ANALYSIS (Peak vs Off-Peak P50 & P90 Hours)
-- ----------------------------------------------------------------------------
WITH stages AS (
    SELECT is_peak_season, '1. Cutting' AS stage, cutting_hrs AS hrs FROM fact_orders_fulfillment WHERE supply_type = 'Manufactured'
    UNION ALL
    SELECT is_peak_season, '2. Welding', welding_hrs FROM fact_orders_fulfillment WHERE supply_type = 'Manufactured'
    UNION ALL
    SELECT is_peak_season, '3. Grinding', grinding_hrs FROM fact_orders_fulfillment WHERE supply_type = 'Manufactured'
    UNION ALL
    SELECT is_peak_season, '4. Powder Coating', powder_coating_hrs FROM fact_orders_fulfillment WHERE supply_type = 'Manufactured'
    UNION ALL
    SELECT is_peak_season, '5. Assembly', assembly_hrs FROM fact_orders_fulfillment WHERE supply_type = 'Manufactured'
    UNION ALL
    SELECT is_peak_season, '6. Quality Check', qc_hrs FROM fact_orders_fulfillment WHERE supply_type = 'Manufactured'
)
SELECT
    stage,
    CASE WHEN is_peak_season = 1 THEN 'Peak (May-Aug)' ELSE 'Off-Peak' END AS season,
    ROUND(AVG(hrs), 2) AS avg_hrs,
    ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY hrs), 2) AS p50_median_hrs,
    ROUND(PERCENTILE_CONT(0.9) WITHIN GROUP (ORDER BY hrs), 2) AS p90_tail_hrs
FROM stages
GROUP BY stage, is_peak_season
ORDER BY stage, season;


-- ----------------------------------------------------------------------------
-- 4. QUOTE-TO-PRODUCTION STEEL MARGIN EROSION (Manufactured vs Resold Split)
-- ----------------------------------------------------------------------------
SELECT
    o.supply_type,
    a.segment,
    CASE
        WHEN o.quote_to_order_lag_days <= 7  THEN '1. Fast (0-7d)'
        WHEN o.quote_to_order_lag_days <= 18 THEN '2. Standard (8-18d)'
        ELSE '3. Delayed (19+d)'
    END AS quote_lag_band,
    COUNT(*) AS orders,
    ROUND(SUM(o.final_order_value_inr) / 100000.0, 2) AS revenue_lakhs,
    ROUND(100.0 * SUM(o.quoted_gross_margin_inr) / NULLIF(SUM(o.final_order_value_inr), 0), 2) AS quoted_margin_pct,
    ROUND(100.0 * SUM(o.actual_gross_margin_inr) / NULLIF(SUM(o.final_order_value_inr), 0), 2) AS actual_margin_pct,
    ROUND(SUM(o.quoted_gross_margin_inr - o.actual_gross_margin_inr) / 100000.0, 2) AS margin_erosion_lakhs
FROM fact_orders_fulfillment o
JOIN dim_accounts a ON o.account_id = a.account_id
GROUP BY o.supply_type, a.segment, quote_lag_band
ORDER BY margin_erosion_lakhs DESC;


-- ----------------------------------------------------------------------------
-- 5. PARETO 80/20 ROOT-CAUSE ATTRIBUTION FOR 30-DAY SLA BREACHES (Sagility Skill!)
-- ----------------------------------------------------------------------------
WITH cause_stats AS (
    SELECT
        root_cause_category,
        assigned_team,
        COUNT(*) AS total_tickets,
        SUM(CASE WHEN sla_status = 'Breached' THEN 1 ELSE 0 END) AS breached_tickets,
        ROUND(SUM(resolution_cost_inr), 2) AS total_resolution_cost_inr
    FROM fact_service_claims_sla
    GROUP BY root_cause_category, assigned_team
),
ranked AS (
    SELECT
        *,
        ROUND(100.0 * total_tickets / SUM(total_tickets) OVER (), 2) AS pct_of_tickets,
        ROUND(
            100.0 * SUM(total_tickets) OVER (ORDER BY total_tickets DESC ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW)
            / SUM(total_tickets) OVER (),
        2) AS cumulative_ticket_pct
    FROM cause_stats
)
SELECT *
FROM ranked
ORDER BY total_tickets DESC;


-- ----------------------------------------------------------------------------
-- 6. ACTIVE DAY-23+ SLA BREACH RISK WATCHLIST (Operational Daily Triage!)
-- ----------------------------------------------------------------------------
SELECT
    c.ticket_id,
    a.account_name,
    a.segment,
    c.root_cause_category,
    c.assigned_team,
    c.severity,
    c.ageing_days,
    c.sla_target_days - c.ageing_days AS days_remaining_or_overdue,
    c.escalation_count,
    c.claim_dispute_amount_inr,
    DENSE_RANK() OVER (ORDER BY c.ageing_days DESC, c.claim_dispute_amount_inr DESC) AS triage_priority_rank
FROM fact_service_claims_sla c
JOIN dim_accounts a ON c.account_id = a.account_id
WHERE c.ticket_status IN ('Open', 'Escalated')
  AND c.ageing_days >= 23
ORDER BY triage_priority_rank;
