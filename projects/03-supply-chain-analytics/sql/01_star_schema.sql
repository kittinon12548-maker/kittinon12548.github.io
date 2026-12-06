-- =====================================================================
-- 01_star_schema.sql
-- Transform 11 Raw OLTP Tables -> Star Schema (6 Dimensions + 4 Facts)
-- Dialect: DuckDB SQL
-- =====================================================================

-- ---------------------------------------------------------------------
-- 1. DIMENSION TABLES (6 Tables)
-- ---------------------------------------------------------------------

-- 1.1 dim_date (สร้างปฏิทินกลางช่วง 2024-01-01 ถึง 2025-12-31)
CREATE OR REPLACE TABLE dim_date AS
SELECT
    d::DATE                                     AS date_key,
    EXTRACT(YEAR FROM d)::INT                   AS year,
    EXTRACT(QUARTER FROM d)::INT                AS quarter,
    'Q' || EXTRACT(QUARTER FROM d)::VARCHAR     AS quarter_label,
    EXTRACT(MONTH FROM d)::INT                  AS month,
    STRFTIME(d, '%b')                           AS month_name,
    STRFTIME(d, '%Y-%m')                        AS year_month,
    EXTRACT(WEEK FROM d)::INT                   AS week_of_year,
    CASE WHEN EXTRACT(MONTH FROM d) IN (10, 11, 12) THEN 1 ELSE 0 END AS is_q4
FROM generate_series(DATE '2024-01-01', DATE '2025-12-31', INTERVAL 1 DAY) AS t(d);

-- 1.2 dim_product
CREATE OR REPLACE TABLE dim_product AS
SELECT
    product_id,
    product_code,
    category,
    unit_weight_kg,
    standard_cost,
    list_price,
    abc_class,
    hazardous,
    shelf_life_days
FROM product;

-- 1.3 dim_supplier
CREATE OR REPLACE TABLE dim_supplier AS
SELECT
    supplier_id,
    supplier_name,
    country,
    tier,
    lead_time_days,
    quality_rating,
    CAST(onboard_date AS DATE) AS onboard_date,
    payment_terms_days,
    min_order_value,
    is_single_source
FROM supplier;

-- 1.4 dim_warehouse
CREATE OR REPLACE TABLE dim_warehouse AS
SELECT
    warehouse_id,
    warehouse_name,
    region,
    capacity_units,
    operating_cost_monthly,
    automation_level
FROM warehouse;

-- 1.5 dim_customer
CREATE OR REPLACE TABLE dim_customer AS
SELECT
    customer_id,
    customer_name,
    industry_segment,
    region,
    priority_tier,
    credit_limit,
    contract_type,
    since_year
FROM customer;

-- 1.6 dim_carrier
CREATE OR REPLACE TABLE dim_carrier AS
SELECT
    carrier_id,
    carrier_name,
    mode,
    cost_per_kg,
    avg_transit_days,
    co2_kg_per_km,
    reliability_score
FROM carrier;


-- ---------------------------------------------------------------------
-- 2. FACT TABLES (4 Tables)
-- ---------------------------------------------------------------------

-- 2.1 fact_purchase (ยุบ purchase_order_line + purchase_order)
CREATE OR REPLACE TABLE fact_purchase AS
SELECT
    pol.po_line_id,
    pol.po_id,
    CAST(po.order_date AS DATE)           AS order_date,
    po.supplier_id,
    pol.product_id,
    CAST(po.promised_date AS DATE)        AS promised_date,
    CAST(po.actual_delivery_date AS DATE) AS actual_delivery_date,
    po.status,
    po.expedited,
    pol.qty_ordered,
    pol.qty_received,
    pol.qty_rejected,
    pol.unit_cost,
    CASE
        WHEN po.status = 'Delivered'
        THEN DATEDIFF('day', CAST(po.promised_date AS DATE), CAST(po.actual_delivery_date AS DATE))
        ELSE NULL
    END AS delay_days,
    CASE
        WHEN po.status = 'Delivered' AND CAST(po.actual_delivery_date AS DATE) <= CAST(po.promised_date AS DATE) THEN 1
        WHEN po.status = 'Delivered' THEN 0
        ELSE NULL
    END AS is_on_time,
    CASE
        WHEN po.status = 'Delivered' AND pol.qty_received >= pol.qty_ordered THEN 1
        WHEN po.status = 'Delivered' THEN 0
        ELSE NULL
    END AS is_in_full,
    CASE
        WHEN po.status = 'Delivered'
             AND CAST(po.actual_delivery_date AS DATE) <= CAST(po.promised_date AS DATE)
             AND pol.qty_received >= pol.qty_ordered THEN 1
        WHEN po.status = 'Delivered' THEN 0
        ELSE NULL
    END AS is_otif
FROM purchase_order_line pol
LEFT JOIN purchase_order po ON pol.po_id = po.po_id;

-- 2.2 fact_shipment (ยุบ shipment_line + shipment)
CREATE OR REPLACE TABLE fact_shipment AS
SELECT
    sl.ship_line_id,
    sl.shipment_id,
    CAST(sh.ship_date AS DATE)     AS ship_date,
    sh.warehouse_id,
    sh.customer_id,
    sh.carrier_id,
    sl.product_id,
    CAST(sh.delivery_date AS DATE) AS delivery_date,
    sh.on_time_flag,
    sh.damaged_flag,
    sl.qty_shipped,
    sl.revenue,
    sl.freight_cost,
    DATEDIFF('day', CAST(sh.ship_date AS DATE), CAST(sh.delivery_date AS DATE)) AS actual_transit_days
FROM shipment_line sl
LEFT JOIN shipment sh ON sl.shipment_id = sh.shipment_id;

-- 2.3 fact_inventory (เพิ่ม Flag แยก Below ROP vs Stockout)
CREATE OR REPLACE TABLE fact_inventory AS
SELECT
    snapshot_id,
    CAST(snapshot_date AS DATE) AS snapshot_date,
    warehouse_id,
    product_id,
    units_on_hand,
    reorder_point,
    units_reserved,
    units_in_transit,
    CASE WHEN units_on_hand < reorder_point THEN 1 ELSE 0 END AS is_below_rop,
    CASE WHEN units_on_hand = 0 THEN 1 ELSE 0 END             AS is_stockout
FROM inventory_snapshot;

-- 2.4 fact_production (เปลี่ยนชื่อ plant_id -> warehouse_id เพื่อเชื่อม dim_warehouse)
CREATE OR REPLACE TABLE fact_production AS
SELECT
    production_id,
    CAST(run_date AS DATE) AS run_date,
    plant_id               AS warehouse_id,
    product_id,
    shift,
    units_produced,
    defect_count,
    downtime_min,
    labor_hours
FROM production_run;