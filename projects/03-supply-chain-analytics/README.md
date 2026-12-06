# Supply Chain & Manufacturing Analytics

> **หมายเหตุ:** ข้อมูลและตัวเลขทั้งหมดในโปรเจกต์นี้มาจากชุดข้อมูลจำลอง (**Meridian Supply Chain Dataset**) จัดทำขึ้นเพื่อฝึกกระบวนการวิเคราะห์ข้อมูลและการสร้างแบบจำลองทางธุรกิจ ไม่ใช่ข้อมูลจากโรงงานหรือบริษัทจริง

โปรเจกต์วิเคราะห์ข้อมูลห่วงโซ่อุปทานและกระบวนการผลิตแบบ End-to-End ด้วย **SQL (DuckDB), Python และ Power BI** จากชุดข้อมูลแบบ Relational Database 11 ตาราง (~45,000 แถว ช่วงปี 2024–2025) ครอบคลุมตั้งแต่การแปลงโครงสร้างข้อมูลเป็น Star Schema การทดสอบสมมติฐานทางสถิติ ไปจนถึงการสร้าง Interactive Dashboard และตัวจำลองสถานการณ์ลดต้นทุน (What-If Simulation)

- **GitHub Pages (Web Showcase):** [kittinon12548-maker.github.io/kittinon12548.github.io/projects/03-supply-chain-analytics/](https://kittinon12548-maker.github.io/kittinon12548.github.io/projects/03-supply-chain-analytics/) *(ไฟล์ [index.html](index.html))*
- **เครื่องมือที่ใช้:** SQL (DuckDB), Python (Pandas, SciPy, Matplotlib), Power BI (DAX)
- **ที่มาข้อมูล:** [Meridian Supply Chain Dataset (Kaggle)](https://www.kaggle.com/datasets/nadhirmazariboufares/supply-chain-dataset) โดย **Nadhir Mazari Boufares** (สัญญาอนุญาต **MIT License**)
- **นิยามสูตร KPI:** ดูรายละเอียดการคำนวณทั้งหมดใน [`docs/kpi_dictionary.md`](docs/kpi_dictionary.md)

---

## 1. โจทย์ธุรกิจทั้ง 5 ข้อ (Business Questions)

| # | หัวข้อ | คำถามหลักที่ต้องการหาคำตอบ | ตัวชี้วัดหลัก (KPIs) |
| :-: | :--- | :--- | :--- |
| **Q1** | **Procurement** | เกรดซัพพลายเออร์ (`Tier`) กับคะแนน `Quality Rating` สะท้อนผลงานส่งมอบและคุณภาพสินค้าจริงไหม? | On-Time Rate, OTIF, Avg Delay, Reject Rate, Cancellation Rate |
| **Q2** | **Inventory** | ช่วง Q4 สต็อกขาดหนักขึ้นจริงหรือไม่ และสินค้ากลุ่ม ABC ไหนได้รับผลกระทบมากที่สุด? | Below ROP Rate, Stockout Rate, Available Stock |
| **Q3** | **Production** | กะการทำงาน (กลางวัน vs. กลางคืน) และระดับ Automation ของโรงงาน ส่งผลต่อของเสียกับเวลาเครื่องจักรหยุดทำงานไหม? | Defect Rate, Avg Downtime, Units per Labor Hour |
| **Q4** | **Profitability** | เมื่อหักค่าขนส่งขาออก (`Freight Cost`) ออกจากกำไรขั้นต้นแล้ว มีหมวดสินค้าใดขายแล้วขาดทุนสุทธิไหม? | COGS, Gross Margin %, Net Margin % (After Freight) |
| **Q5** | **Logistics & ESG** | การขนส่งแต่ละโหมด (Air, Road, Rail, Sea) คุ้มค่าแค่ไหนทั้งด้านต้นทุน เวลา และ CO2 หากย้ายโหมดขนส่งจะลดค่าใช้จ่ายได้เท่าไร? | Actual Cost/kg, Transit Days, On-Time Delivery %, CO2 Proxy |

---

## 2. ขั้นตอนการทำงาน (Workflow)

| เฟส | สิ่งที่ทำ | ไฟล์หลักที่ได้ | สถานะ |
| :-: | :--- | :--- | :---: |
| **Phase 1** | วางแผน กำหนดโจทย์ 5 ข้อ ล็อกสูตร KPI และออกแบบ Star Schema | `README.md`, `docs/kpi_dictionary.md` | เสร็จแล้ว |
| **Phase 2** | ทำ ETL ด้วย DuckDB SQL แปลง 11 ตารางดิบเป็น Star Schema 10 ตาราง (ยุบ Header+Line, สร้าง `dim_date`, เชื่อม `plant_id -> warehouse_id`) | `sql/01_star_schema.sql`, `notebooks/01_etl_star_schema.ipynb`, `data/processed/` | เสร็จแล้ว |
| **Phase 3** | เขียน SQL และ Python ทำ EDA, ทดสอบสถิติ (Spearman, Chi-Square, Welch's T-Test) และทำ What-If Simulation | `sql/02_kpi_queries.sql`, `notebooks/02_eda_insights.ipynb`, `assets/01–04_*.png` | เสร็จแล้ว |
| **Phase 4** | นำ 10 ตารางเข้า Power BI เชื่อมความสัมพันธ์ 14 เส้น เขียนสูตร DAX และสร้าง Dashboard 4 หน้าพร้อม What-If Simulator | `supply_chain_analytics.pbix`, `assets/dashboard_*.png`, `assets/star_schema_model.png` | เสร็จแล้ว |
| **Phase 5** | สรุปผลและจัดทำเอกสารประกอบ Repository | `README.md`, `index.html`, `requirements.txt` | เสร็จแล้ว |

---

## 3. โครงสร้างข้อมูล (Star Schema)

แปลงตารางดิบ 11 ตารางเป็น **6 Dimension Tables** (`dim_date`, `dim_product`, `dim_supplier`, `dim_warehouse`, `dim_customer`, `dim_carrier`) และ **4 Fact Tables** (`fact_purchase`, `fact_shipment`, `fact_inventory`, `fact_production`) เชื่อมแบบ One-to-Many (`1:*`) ครบ 14 เส้น โดยเก็บ `po_id` และ `shipment_id` ไว้เป็น Degenerate Dimension เพื่อคำนวณ KPI ระดับใบเอกสารได้โดยไม่นับซ้ำ พร้อมแยกตาราง `_Measures` และพารามิเตอร์ `Air to Rail Shift %` สำหรับการจำลองสถานการณ์

```mermaid
erDiagram
    dim_date ||--o{ fact_purchase : "order_date"
    dim_date ||--o{ fact_shipment : "ship_date"
    dim_date ||--o{ fact_inventory : "snapshot_date"
    dim_date ||--o{ fact_production : "run_date"

    dim_product ||--o{ fact_purchase : "product_id"
    dim_product ||--o{ fact_shipment : "product_id"
    dim_product ||--o{ fact_inventory : "product_id"
    dim_product ||--o{ fact_production : "product_id"

    dim_supplier ||--o{ fact_purchase : "supplier_id"
    dim_warehouse ||--o{ fact_shipment : "warehouse_id"
    dim_warehouse ||--o{ fact_inventory : "warehouse_id"
    dim_warehouse ||--o{ fact_production : "plant_id -> warehouse_id"

    dim_customer ||--o{ fact_shipment : "customer_id"
    dim_carrier ||--o{ fact_shipment : "carrier_id"
```

![Power BI Star Schema Model](assets/star_schema_model.png)

---

## 4. Power BI Dashboard

ออกแบบทั้งหมด 4 หน้า รวมสูตร DAX ไว้ในตาราง `_Measures` และสร้างสไลเดอร์ `Air to Rail Shift %` ในหน้าสุดท้ายเพื่อให้ผู้ใช้งานปรับสัดส่วนการย้ายโหมดขนส่งและดูผลลัพธ์แบบเรียลไทม์ได้

| 1. Executive Overview | 2. Procurement & Inventory |
| :---: | :---: |
| ![Executive Overview](assets/dashboard_01_executive.png) | ![Procurement & Inventory](assets/dashboard_02_procurement_inventory.png) |

| 3. Production & Profitability | 4. Logistics & ESG Simulator |
| :---: | :---: |
| ![Production & Profitability](assets/dashboard_03_production_profitability.png) | ![Logistics & ESG Simulator](assets/dashboard_04_logistics_esg.png) |

---

## 5. ผลการวิเคราะห์หลัก (Key Findings)

ตัวเลขด้านล่างอ้างอิงให้ตรงกันกับผลคำนวณใน Power BI Dashboard (รายได้รวม `$327.23M`, กำไรสุทธิหลังหักค่าขนส่ง `$116.87M`, Net Margin `35.72%`, OTIF รวม `41.12%`, Stockout รวม `4.93%` และ CO2 รวม `850.72` ตันต่อระยะทางอ้างอิง 1,000 กม.)

- **Q1 ซัพพลายเออร์ (คะแนน Rating ไม่ตรงกับผลงานจริง):** จากการทดสอบทางสถิติพบว่า `quality_rating` ไม่มีความสัมพันธ์อย่างมีนัยสำคัญกับอัตราของเสีย ($p = 0.251$) หรือการส่งตรงเวลา ($p = 0.709$) และในผลคำนวณจาก Dashboard (ใบสั่งซื้อทั้งหมด 3,000 ใบ, Reject รวม `2.42%`, Cancellation รวม `6.43%`) พบว่า **Tier B ทำ OTIF ได้ดีกว่า Tier A** (`43.97%` เทียบกับ `42.17%` และ On-Time `45.12%` เทียบกับ `42.60%`) ส่วน **Tier C ต่ำที่สุดที่ `29.91%`** พร้อมอัตราการยกเลิก PO สูงสุดที่ `7.61%`
- **Q2 สต็อกสินค้า (Q4 สต็อกขาดพุ่ง โดยเฉพาะกลุ่ม B กับ C):** ช่วงไตรมาส 4 อัตราสต็อกขาดเพิ่มขึ้นอย่างมีนัยสำคัญ ($p < 0.0001$) จาก `4.20%` ในช่วง Non-Q4 เป็น `7.16%` ในช่วง Q4 โดยกลุ่ม A ยังคุมได้ดี (`2.85%` เป็น `3.21%`) แต่กลุ่มที่พุ่งหนักคือ **กลุ่ม B (`4.96%` เป็น `9.40%`) และกลุ่ม C (`4.70%` เป็น `8.60%`)** นอกจากนี้สัดส่วนสินค้าต่ำกว่า ROP ยังไต่ระดับสะสมตลอด 2 ปี จาก `~7%` ต้นปี 2024 ไปแตะ `~25%` ปลายปี 2025 (เฉลี่ยรวม `18.43%` โดยคลัง `WH-1` และ `WH-4` เสี่ยงสูงสุดที่ `21.74%` และ `19.90%`)
- **Q3 การผลิต (กะทำงานกับ Automation แทบไม่ต่างกันในชุดข้อมูลนี้):** ภาพรวมอัตราของเสียอยู่ที่ `2.13%`, Downtime เฉลี่ย `89.6` นาที และผลิตภาพ `11.85` หน่วย/ชั่วโมงแรงงาน การทดสอบสมมติฐานพบว่ากะกลางวันกับกะกลางคืนมีอัตราของเสียไม่ต่างกันทางสถิติ ($p = 0.432$) และโรงงาน High Automation (`WH-1`, `WH-4`) มีของเสีย `2.10%` กับ Downtime `89.3–89.5` นาที ซึ่งแทบไม่ต่างจาก Low Automation (`WH-3`: ของเสีย `2.11%`, Downtime `90.0` นาที) และ Medium Automation (`WH-2`: ของเสีย `2.20%`, Downtime `89.6` นาที)
- **Q4 กำไรรายหมวดสินค้า (Fasteners ขาดทุนเพราะค่าขนส่ง):** หมวด **Fasteners** ทำ Gross Margin สูงสุดในบริษัท (`46.35%` จากยอดขาย `$4.58M` และ COGS `$2.46M`) แต่เจอค่าขนส่ง `$5.46M` คิดเป็น **`119.26%` ของยอดขาย** ส่งผลให้ **Net Margin ติดลบ `-72.92%`** (ขาดทุนสุทธิ `-$3.34M`) ขณะที่หมวดหลักอย่าง Electronics (`39.69%`) และ Hydraulics (`38.71%`) ยังทำกำไรสุทธิได้ดี *(ตัวเลขค่าขนส่งที่สูงเกินยอดขายเป็นลักษณะเฉพาะของข้อมูลจำลองชุดนี้)*
- **Q5 ขนส่งและคาร์บอน (Air กินงบและปล่อย CO2 หนักสุด):** จากทั้งหมด `4,500` เที่ยว การส่งทาง **Air (`CARR-3`)** มีสัดส่วนเพียง **`25.0%` (`1,125` เที่ยว)** แต่กินงบค่าขนส่งถึง **`76.24%` (`$16.07M` จาก `$21.08M`)** ที่ต้นทุน `$2.6`/กก. และปล่อย CO2 **`79.34%` (`675.00` จาก `850.72` ตัน)** ทั้งที่ใช้เวลาส่งเฉลี่ย `5.07` วัน ช้ากว่า **Rail (`CARR-2`: `4.90` วัน, `$0.3`/กก., CO2 `32.94` ตัน)** และ **Road (`CARR-1`: `4.92` วัน)** *(ในโลกจริงเครื่องบินไม่น่าช้ากว่ารถไฟ นี่เป็นผลจากโครงสร้างข้อมูลจำลอง)*
  - **What-If Simulation:** หากจำลองย้ายเที่ยวส่งทาง Air ไป Rail **50% (`562` เที่ยว)** คาดว่าจะช่วยลดค่าขนส่งได้ราว **`$7.26M`** และลดการปล่อย CO2 ได้ **`320.62` ตัน** (ต่อระยะทางอ้างอิง 1,000 กม.)
  - **สมมติฐานของการจำลอง:** คำนวณโดยสมมติว่า (1) ต้นทุนต่อเที่ยวของ Rail หลังรับปริมาณเพิ่มยังคงเท่ากับค่าเฉลี่ยปัจจุบัน ไม่มีค่าใช้จ่ายส่วนเพิ่มด้านกำลังขนส่ง และ (2) สินค้าที่ส่งทาง Air ทุกประเภทสามารถย้ายไปลง Rail แทนได้ทั้งหมด

### กราฟสรุปผลจาก Python (EDA Visuals)

| Supplier Rating vs. Reject Rate (Q1) | Inventory Risk Trend in Q4 (Q2) |
| :---: | :---: |
| ![Q1 Supplier](assets/01_supplier_rating_vs_reject.png) | ![Q2 Inventory](assets/02_inventory_q4_stockout.png) |

| Gross vs. Net Margin by Category (Q4) | Freight Cost & CO2 by Mode (Q5) |
| :---: | :---: |
| ![Q4 Profitability](assets/03_profitability_margin_gap.png) | ![Q5 Logistics](assets/04_logistics_cost_vs_co2.png) |

---

## 6. ข้อเสนอแนะเชิงธุรกิจ (Recommendations)

1. **จำกัดการใช้ Air แล้วโยกสินค้าหนักไปลง Rail/Road:** เก็บการส่งทางอากาศไว้เฉพาะออเดอร์เร่งด่วนที่ Margin สูง ส่วนสินค้าทั่วไปโดยเฉพาะหมวด Fasteners ควรย้ายไปส่งทางรถไฟหรือรถบรรทุกแทน จากการจำลองย้าย 50% คาดว่าจะลดงบขนส่งรวมได้ราว ~$7.26M ลด CO2 ได้ 320.62 ตัน และ**มีแนวโน้มช่วยลดการขาดทุนในหมวด Fasteners ได้มาก**
2. **เติม Safety Stock ล่วงหน้าก่อนเข้า Q4:** ปรับจุดสั่งซื้อซ้ำ (ROP) ตั้งแต่ปลาย Q3 โดยโฟกัสสินค้ากลุ่ม B และ C ที่คลัง `WH-1` กับ `WH-4` เพื่อกันสต็อกขาดช่วงปลายปีและชะลอแนวโน้ม Below ROP ที่สะสมขึ้นต่อเนื่อง
3. **เปลี่ยนเกณฑ์ประเมินซัพพลายเออร์:** เลิกยึดติดกับ `quality_rating` เดิม แล้วหันมาประเมินด้วย `OTIF %` และ `Cancellation Rate %` จริงแทน พร้อมพิจารณาลดสัดส่วนการสั่งซื้อจาก Tier C
4. **ตรวจเช็กความคุ้มค่าของระบบ Automation:** ก่อนตัดสินใจขยายการลงทุน ควรตรวจสอบสาเหตุที่โรงงาน High Automation (`WH-1`, `WH-4`) ยังมี Downtime เฉลี่ยเกือบ 90 นาที/รอบ และอัตราของเสียไม่ลดลงเมื่อเทียบกับโรงงาน Low Automation

---

## 7. ข้อจำกัดและหมายเหตุข้อมูล (Limitations & Data Notes)

### ข้อจำกัด (Limitations)
- **เป็นรูปแบบที่ฝังไว้ในข้อมูลจำลอง:** ชุดข้อมูลนี้สร้างขึ้นเพื่อฝึกวิเคราะห์ ข้อค้นพบบางประเด็น (เช่น หมวดสินค้าที่ค่าขนส่งเกินยอดขาย ซัพพลายเออร์ที่ส่งล่าช้า หรือ Air ที่ช้ากว่า Rail) เป็นแพตเทิร์นที่ผู้สร้างข้อมูลกำหนดไว้ จึงไม่สามารถนำไปสรุปอ้างอิงกับโรงงานจริงได้โดยตรง
- **ข้อจำกัดของ What-If Simulation:** ตัวเลขที่จำลองยังไม่ได้คำนวณรวมข้อจำกัดด้านความจุขบวนรถไฟ (Capacity), ข้อตกลงเวลาส่งกับลูกค้า (SLA) หรือสินค้าที่มีเงื่อนไขต้องส่งด่วนเป็นพิเศษ

### หมายเหตุการจัดการข้อมูล (Data Notes)
- **Weighted Ratio & Granularity:** อัตราส่วนใน Power BI คำนวณแบบถ่วงน้ำหนัก (`SUM(ตัวเศษ) / SUM(ตัวส่วน)`) บนตาราง Fact ระดับรายการ (Line-level) เพื่อให้สอดคล้องกับการ Filter ตามสินค้าและช่วงเวลา ตัวเลขบางตัว (เช่น OTIF และ Defect Rate) จึงอาจต่างจากผลสรุประดับใบเอกสารใน SQL/EDA เพียงระดับทศนิยม แต่ข้อสรุปเชิงธุรกิจตรงกันทั้งหมด
- **Cancelled POs:** ตัดใบสั่งซื้อสถานะ `Cancelled` (193 ใบ / 478 แถว) ออกก่อนคำนวณ Lead Time และ OTIF แล้วแยกวัดเป็น `Cancellation Rate` ต่างหาก
- **Key Mapping:** เชื่อม `production_run.plant_id` เข้ากับ `dim_warehouse.warehouse_id` (รหัส 1–4 ตรงกัน) เพื่อวิเคราะห์เทียบผลผลิตตามระดับ Automation
- **COGS & CO2 Proxy:** ใช้ `standard_cost` คำนวณ COGS เนื่องจากไม่มีข้อมูล Lot สำหรับทำ FIFO และใช้ระยะทางอ้างอิงคงที่ 1,000 กม./เที่ยว ในการเปรียบเทียบสัดส่วน CO2 ระหว่างแต่ละโหมด

---

## 8. โครงสร้างโฟลเดอร์ (Repository Structure)

```text
03-supply-chain-analytics/
├── assets/                          # กราฟ EDA (01–04), ภาพ Dashboard (4 หน้า) และ Star Schema
├── data/
│   ├── raw/                         # ไฟล์ CSV ดิบ 11 ตารางจาก Kaggle
│   └── processed/                   # ไฟล์ CSV แบบ Star Schema 10 ตาราง
├── docs/
│   └── kpi_dictionary.md            # นิยามและสูตรคำนวณ KPI
├── notebooks/
│   ├── 01_etl_star_schema.ipynb     # รัน ETL แปลงข้อมูลด้วย DuckDB
│   └── 02_eda_insights.ipynb        # ทำ EDA, Hypothesis Testing และ What-If Simulation
├── sql/
│   ├── 01_star_schema.sql           # สคริปต์สร้าง 10 ตาราง Star Schema
│   └── 02_kpi_queries.sql           # สคริปต์ Query ตอบโจทย์ Q1–Q5
├── index.html                       # หน้า Web Showcase สำหรับ GitHub Pages
├── supply_chain_analytics.pbix      # ไฟล์ Power BI Dashboard 4 หน้า
├── requirements.txt                 # รายการไลบรารี Python ที่ต้องติดตั้ง
└── README.md
```

---

## 9. วิธีรันโปรเจกต์ (How to Run)

1. ติดตั้งไลบรารี Python ที่จำเป็น:
   ```bash
   pip install -r requirements.txt
   ```
2. รัน [`notebooks/01_etl_star_schema.ipynb`](notebooks/01_etl_star_schema.ipynb) เพื่อเรียกใช้ [`sql/01_star_schema.sql`](sql/01_star_schema.sql) แปลงไฟล์ดิบ 11 ตารางไปเก็บไว้ใน `data/processed/`
3. รัน [`notebooks/02_eda_insights.ipynb`](notebooks/02_eda_insights.ipynb) เพื่อทดสอบสมมติฐาน Q1–Q5 สร้างไฟล์ [`sql/02_kpi_queries.sql`](sql/02_kpi_queries.sql) และส่งออกกราฟลง `assets/`
4. เปิดไฟล์ `supply_chain_analytics.pbix` ด้วย Power BI Desktop เพื่อดู Dashboard ทั้ง 4 หน้าและลองปรับสไลเดอร์ `Air to Rail Shift %` ในหน้าสุดท้าย