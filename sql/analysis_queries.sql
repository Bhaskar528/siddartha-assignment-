-- analysis_queries.sql

------------------------------------------------------------
-- 1. Macro Growth Trends (YoY)
------------------------------------------------------------
WITH yearly AS (
    SELECT
        shipment_year AS year,
        SUM(total_value_inr)   AS total_value_inr,
        SUM(duty_paid_inr)     AS duty_paid_inr,
        SUM(grand_total_inr)   AS grand_total_inr
    FROM fact_trade_shipments
    GROUP BY shipment_year
)
SELECT
    year,
    total_value_inr,
    duty_paid_inr,
    grand_total_inr,
    ROUND(
        (total_value_inr - LAG(total_value_inr) OVER (ORDER BY year))
        / NULLIF(LAG(total_value_inr) OVER (ORDER BY year), 0) * 100
    ,2) AS yoy_total_value_pct,
    ROUND(
        (duty_paid_inr - LAG(duty_paid_inr) OVER (ORDER BY year))
        / NULLIF(LAG(duty_paid_inr) OVER (ORDER BY year), 0) * 100
    ,2) AS yoy_duty_paid_pct,
    ROUND(
        (grand_total_inr - LAG(grand_total_inr) OVER (ORDER BY year))
        / NULLIF(LAG(grand_total_inr) OVER (ORDER BY year), 0) * 100
    ,2) AS yoy_grand_total_pct
FROM yearly
ORDER BY year;


------------------------------------------------------------
-- 2. Pareto Analysis (Top 25 HSN by value + Others)
------------------------------------------------------------
WITH hsn_agg AS (
    SELECT
        hsn_code,
        SUM(total_value_inr) AS total_value_inr
    FROM fact_trade_shipments
    GROUP BY hsn_code
),
hsn_ranked AS (
    SELECT
        hsn_code,
        total_value_inr,
        RANK() OVER (ORDER BY total_value_inr DESC) AS rnk,
        SUM(total_value_inr) OVER () AS grand_total
    FROM hsn_agg
),
top_25 AS (
    SELECT
        hsn_code,
        total_value_inr,
        grand_total,
        (total_value_inr / grand_total) * 100 AS contribution_pct
    FROM hsn_ranked
    WHERE rnk <= 25
),
others AS (
    SELECT
        'OTHERS' AS hsn_code,
        SUM(total_value_inr) AS total_value_inr,
        MAX(grand_total) AS grand_total,
        (SUM(total_value_inr) / MAX(grand_total)) * 100 AS contribution_pct
    FROM hsn_ranked
    WHERE rnk > 25
)
SELECT * FROM top_25
UNION ALL
SELECT * FROM others
ORDER BY total_value_inr DESC;


------------------------------------------------------------
-- 3. Supplier Longevity: Active in 2025 vs Historical
------------------------------------------------------------

-- Active suppliers in 2025
WITH suppliers_by_year AS (
    SELECT
        supplier_name,
        shipment_year,
        COUNT(*) AS shipment_count
    FROM fact_trade_shipments
    WHERE supplier_name IS NOT NULL
    GROUP BY supplier_name, shipment_year
)
SELECT
    s.supplier_name,
    MAX(CASE WHEN s.shipment_year = 2025 THEN 1 ELSE 0 END) AS active_2025,
    MAX(CASE WHEN s.shipment_year < 2025 THEN 1 ELSE 0 END) AS active_historically,
    CASE
        WHEN MAX(CASE WHEN s.shipment_year = 2025 THEN 1 ELSE 0 END) = 1
             AND MAX(CASE WHEN s.shipment_year < 2025 THEN 1 ELSE 0 END) = 1
            THEN 'Long-standing Active'
        WHEN MAX(CASE WHEN s.shipment_year = 2025 THEN 1 ELSE 0 END) = 1
             AND MAX(CASE WHEN s.shipment_year < 2025 THEN 1 ELSE 0 END) = 0
            THEN 'New in 2025'
        WHEN MAX(CASE WHEN s.shipment_year = 2025 THEN 1 ELSE 0 END) = 0
             AND MAX(CASE WHEN s.shipment_year < 2025 THEN 1 ELSE 0 END) = 1
            THEN 'Churned before 2025'
        ELSE 'Inactive / Unknown'
    END AS supplier_status
FROM suppliers_by_year s
GROUP BY s.supplier_name
ORDER BY supplier_status, s.supplier_name;


------------------------------------------------------------
-- 4. Model-Level Unit Economics
------------------------------------------------------------

-- 4.1 Quantity vs Unit Price per model, per year
SELECT
    shipment_year,
    model_number_parsed,
    model_name_parsed,
    SUM(quantity_main) AS total_quantity,
    AVG(unit_price_inr) AS avg_unit_price_inr,
    AVG(unit_price_usd) AS avg_unit_price_usd
FROM fact_trade_shipments
GROUP BY shipment_year, model_number_parsed, model_name_parsed
ORDER BY shipment_year, model_number_parsed;


-- 4.2 Compare Unit Prices for same model across suppliers
SELECT
    shipment_year,
    model_number_parsed,
    supplier_name,
    AVG(unit_price_inr) AS avg_unit_price_inr,
    AVG(unit_price_usd) AS avg_unit_price_usd,
    COUNT(*) AS shipment_count
FROM fact_trade_shipments
WHERE model_number_parsed IS NOT NULL
GROUP BY shipment_year, model_number_parsed, supplier_name
ORDER BY model_number_parsed, shipment_year, supplier_name;


------------------------------------------------------------
-- 5. Capacity Analysis: which capacities drive highest volume
------------------------------------------------------------

SELECT
    capacity_spec,
    SUM(quantity_main) AS total_quantity,
    SUM(grand_total_inr) AS total_value_inr
FROM fact_trade_shipments
WHERE capacity_spec IS NOT NULL
GROUP BY capacity_spec
ORDER BY total_quantity DESC;


------------------------------------------------------------
-- 6. Cost & Duty Structure: Landed Cost per Unit + Anomalies
------------------------------------------------------------

-- 6.1 Landed Cost per Unit summary
SELECT
    shipment_year,
    category,
    sub_category,
    AVG(landed_cost_per_unit_inr) AS avg_landed_cost_per_unit_inr
FROM fact_trade_shipments
WHERE landed_cost_per_unit_inr IS NOT NULL
GROUP BY shipment_year, category, sub_category
ORDER BY shipment_year, category, sub_category;

-- 6.2 Transactions with anomalous duty structures
SELECT
    shipment_id,
    shipment_date,
    hsn_code,
    goods_description,
    total_value_inr,
    duty_paid_inr,
    duty_paid_inr / NULLIF(total_value_inr, 0) AS duty_to_value_ratio
FROM fact_trade_shipments
WHERE duty_anomaly_flag = TRUE
ORDER BY duty_to_value_ratio DESC;
