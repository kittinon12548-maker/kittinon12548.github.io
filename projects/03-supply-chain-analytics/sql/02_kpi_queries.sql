-- 02_kpi_queries.sql — Core Business KPI Queries (DuckDB SQL)


-- [Q1_Supplier_By_Tier]
-- Q1: ประสิทธิภาพซัพพลายเออร์แยกตาม Tier (แยก Grain ระดับ po_id และ po_line_id)
        WITH po_header AS (
            SELECT DISTINCT po_id, supplier_id, status, delay_days, is_on_time
            FROM fact_purchase
        ),
        po_metrics AS (
            SELECT
                supplier_id,
                COUNT(po_id) AS total_pos,
                COUNT(CASE WHEN status = 'Cancelled' THEN 1 END) * 100.0 / COUNT(po_id) AS cancel_rate_pct,
                AVG(CASE WHEN status = 'Delivered' THEN is_on_time END) * 100.0 AS on_time_rate_pct,
                AVG(CASE WHEN status = 'Delivered' THEN delay_days END) AS avg_delay_days
            FROM po_header
            GROUP BY supplier_id
        ),
        line_metrics AS (
            SELECT
                supplier_id,
                SUM(CASE WHEN status = 'Delivered' THEN is_otif END) * 100.0
                    / NULLIF(COUNT(CASE WHEN status = 'Delivered' THEN 1 END), 0) AS otif_pct,
                SUM(CASE WHEN status = 'Delivered' THEN qty_rejected END) * 100.0
                    / NULLIF(SUM(CASE WHEN status = 'Delivered' THEN qty_received END), 0) AS reject_rate_pct,
                SUM(CASE WHEN status = 'Delivered' THEN qty_rejected * unit_cost END) AS rejected_value
            FROM fact_purchase
            GROUP BY supplier_id
        )
        SELECT
            ds.tier,
            COUNT(DISTINCT ds.supplier_id) AS suppliers,
            ROUND(AVG(ds.quality_rating), 2) AS avg_quality_rating,
            ROUND(AVG(pm.on_time_rate_pct), 2) AS on_time_rate_pct,
            ROUND(AVG(lm.otif_pct), 2) AS otif_pct,
            ROUND(AVG(pm.avg_delay_days), 2) AS avg_delay_days,
            ROUND(AVG(lm.reject_rate_pct), 2) AS reject_rate_pct,
            ROUND(AVG(pm.cancel_rate_pct), 2) AS cancel_rate_pct,
            ROUND(SUM(lm.rejected_value), 2) AS total_rejected_value
        FROM dim_supplier ds
        JOIN po_metrics pm ON ds.supplier_id = pm.supplier_id
        JOIN line_metrics lm ON ds.supplier_id = lm.supplier_id
        GROUP BY ds.tier
        ORDER BY ds.tier;


-- [Q2_Inventory_By_ABC_And_Quarter]
-- Q2: ความเสี่ยงสต็อก (Below ROP vs Stockout) แยกตามกลุ่มสินค้า ABC และ Q4
        SELECT
            dp.abc_class,
            dd.is_q4,
            COUNT(*) AS snapshots,
            ROUND(SUM(fi.is_below_rop) * 100.0 / COUNT(*), 2) AS below_rop_pct,
            ROUND(SUM(fi.is_stockout) * 100.0 / COUNT(*), 2) AS stockout_pct,
            ROUND(AVG(fi.units_on_hand - fi.units_reserved), 1) AS avg_available_stock
        FROM fact_inventory fi
        JOIN dim_product dp ON fi.product_id = dp.product_id
        JOIN dim_date dd ON fi.snapshot_date = dd.date_key
        GROUP BY dp.abc_class, dd.is_q4
        ORDER BY dp.abc_class, dd.is_q4;


-- [Q3_Production_Shift_And_Automation]
-- Q3: อัตราของเสีย, Downtime และผลิตภาพ แยกตามกะทำงานและระดับ Automation
        SELECT
            dw.warehouse_name,
            dw.automation_level,
            fp.shift,
            COUNT(*) AS runs,
            ROUND(SUM(fp.defect_count) * 100.0 / NULLIF(SUM(fp.units_produced), 0), 2) AS defect_rate_pct,
            ROUND(AVG(fp.downtime_min), 1) AS avg_downtime_min,
            ROUND(SUM(fp.units_produced) / NULLIF(SUM(fp.labor_hours), 0), 2) AS units_per_labor_hr
        FROM fact_production fp
        JOIN dim_warehouse dw ON fp.warehouse_id = dw.warehouse_id
        GROUP BY dw.warehouse_name, dw.automation_level, fp.shift
        ORDER BY dw.automation_level, fp.shift;


-- [Q4_Profitability_By_Category]
-- Q4: โครงสร้างกำไรขั้นต้น (Gross Margin) vs กำไรสุทธิหลังหักค่าขนส่ง (Net Margin)
        SELECT
            dp.category,
            ROUND(SUM(fs.revenue), 2) AS total_revenue,
            ROUND(SUM(fs.qty_shipped * dp.standard_cost), 2) AS total_cogs,
            ROUND(SUM(fs.freight_cost), 2) AS total_freight,
            ROUND((SUM(fs.revenue) - SUM(fs.qty_shipped * dp.standard_cost)) * 100.0
                / NULLIF(SUM(fs.revenue), 0), 2) AS gross_margin_pct,
            ROUND((SUM(fs.revenue) - SUM(fs.qty_shipped * dp.standard_cost) - SUM(fs.freight_cost)) * 100.0
                / NULLIF(SUM(fs.revenue), 0), 2) AS net_margin_pct,
            ROUND(SUM(fs.freight_cost) * 100.0 / NULLIF(SUM(fs.revenue), 0), 2) AS freight_pct_of_rev
        FROM fact_shipment fs
        JOIN dim_product dp ON fs.product_id = dp.product_id
        GROUP BY dp.category
        ORDER BY net_margin_pct ASC;


-- [Q5_Logistics_ESG_By_Mode]
-- Q5: เปรียบเทียบต้นทุน เวลาส่ง ความตรงเวลา และ CO2 Proxy แยกตามโหมดขนส่ง
        WITH ship_header AS (
            SELECT DISTINCT shipment_id, carrier_id, on_time_flag, damaged_flag, actual_transit_days
            FROM fact_shipment
        ),
        header_agg AS (
            SELECT
                carrier_id,
                COUNT(shipment_id) AS total_shipments,
                AVG(actual_transit_days) AS actual_transit_days,
                AVG(on_time_flag) * 100.0 AS on_time_delivery_pct,
                AVG(damaged_flag) * 100.0 AS damaged_rate_pct
            FROM ship_header
            GROUP BY carrier_id
        ),
        line_agg AS (
            SELECT
                fs.carrier_id,
                SUM(fs.freight_cost) AS total_freight,
                SUM(fs.qty_shipped * dp.unit_weight_kg) AS total_weight_kg
            FROM fact_shipment fs
            JOIN dim_product dp ON fs.product_id = dp.product_id
            GROUP BY fs.carrier_id
        )
        SELECT
            dc.mode,
            dc.carrier_name,
            ha.total_shipments,
            ROUND(la.total_freight, 2) AS total_freight,
            ROUND(la.total_freight / NULLIF(la.total_weight_kg, 0), 2) AS actual_cost_per_kg,
            dc.cost_per_kg AS std_cost_per_kg,
            ROUND(ha.actual_transit_days, 2) AS actual_transit_days,
            ROUND(ha.on_time_delivery_pct, 2) AS on_time_delivery_pct,
            ROUND(ha.damaged_rate_pct, 2) AS damaged_rate_pct,
            ROUND(ha.total_shipments * dc.co2_kg_per_km, 2) AS co2_tons_per_1000km
        FROM dim_carrier dc
        JOIN header_agg ha ON dc.carrier_id = ha.carrier_id
        JOIN line_agg la ON dc.carrier_id = la.carrier_id
        ORDER BY co2_tons_per_1000km DESC;
