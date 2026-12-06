# Metric Definitions & Calculation Rules

บันทึกนิยามตัวชี้วัดและข้อตกลงในการคำนวณ เพื่อให้ตัวเลขใน SQL, Python และ Power BI ตรงกันทั้งหมด

## หลักการคำนวณกลาง (Global Rules)
- **ใช้ Weighted Ratio เสมอ:** อัตราส่วนทั้งหมด (Reject Rate, Defect Rate, Margin %) คำนวณด้วย `SUM(ตัวเศษ) / SUM(ตัวส่วน)` ไม่ใช้ค่าเฉลี่ยของ % รายแถว เพื่อไม่ให้ล็อตเล็กมีน้ำหนักเท่าล็อตใหญ่
- **ช่วงเวลาข้อมูล:** 2024-01-01 ถึง 2025-12-30 (อ้างอิงแกนเวลาจาก `dim_date`)

---
## นิยามตัวชี้วัดหลัก

### 1. Procurement (`purchase_order` + `purchase_order_line`)
- **On-Time Rate** (Grain: `po_id`)
  - สูตร: `COUNT(actual_delivery_date <= promised_date) / COUNT(delivered_po)`
  - *Note:* ตัด `status = 'Cancelled'` ออก (193 ใบ, ไม่มีวันรับสินค้า) และแยกดูเป็น `Cancellation Rate` ต่างหาก
- **OTIF** (Grain: `po_line_id`)
  - สูตร: รายการที่ส่งตรงเวลา **และ** `qty_received >= qty_ordered` หารด้วยรายการที่ส่งมอบทั้งหมด
- **Reject Rate** (Grain: `po_line_id`)
  - สูตร: `SUM(qty_rejected) / SUM(qty_received)` (ใช้ยอดรับจริงเป็นตัวหาร ไม่ใช่ยอดสั่งซื้อ เพราะของที่ยังไม่ส่งไม่ควรถูกนับเป็นฐานตรวจคุณภาพ)

### 2. Inventory (`inventory_snapshot`)
- **Below ROP Rate vs. Stockout Rate** (Grain: `snapshot_id` รายสัปดาห์/คลัง/สินค้า)
  - แยกวัด 2 ระดับ: `units_on_hand < reorder_point` (เริ่มเสี่ยง) กับ `units_on_hand = 0` (ของหมดคลังจริง)

### 3. Production (`production_run`)
- **Defect Rate:** `SUM(defect_count) / SUM(units_produced)`
- **Productivity:** `SUM(units_produced) / SUM(labor_hours)`
- *Note:* เชื่อม `plant_id` เข้ากับ `warehouse.warehouse_id` (รหัส 1–4 ตรงกัน) เพื่อวิเคราะห์เทียบตาม `automation_level`

### 4. Profitability (`shipment_line` + `product`)
- **COGS:** `SUM(qty_shipped * product.standard_cost)`
  - *Trade-off:* ใช้ `standard_cost` จากตาราง `product` แทนต้นทุนรับซื้อจริง (`purchase_order_line.unit_cost`) เนื่องจากชุดข้อมูลไม่มี Lot Tracking สำหรับคำนวณแบบ FIFO/Weighted Avg Cost
- **Net Margin (After Freight):** `(SUM(revenue) - COGS - SUM(freight_cost)) / SUM(revenue)`
  - *Why:* ใช้ตรวจสอบว่าหมวดสินค้าที่มี Gross Margin ดี โดนค่าขนส่งดึงจนขาดทุนหรือไม่

### 5. Logistics & ESG (`shipment` + `carrier`)
- **Actual Cost per kg:** `SUM(freight_cost) / SUM(qty_shipped * unit_weight_kg)` (ใช้วัดเทียบกับเรทมาตรฐาน `carrier.cost_per_kg`)
- **CO₂ Proxy (Tons / 1,000 km):** `COUNT(shipment_id) * carrier.co2_kg_per_km`
  - *Limitation:* ข้อมูลไม่มีระยะทางจริงของแต่ละเส้นทาง (km) จึงใช้สมมติฐานระยะทางอ้างอิงคงที่ 1,000 km/เที่ยว เพื่อเทียบสัดส่วนการปล่อยคาร์บอนระหว่างโหมดขนส่ง (Road, Rail, Air, Sea)