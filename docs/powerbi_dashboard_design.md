# PowerBI Dashboard Design – International Trade Pipeline

## Data Model

- **Source table:** `fact_trade_shipments` (import mode)
- Key fields:
  - Date: `shipment_date`, `shipment_year`
  - Financial: `total_value_inr`, `duty_paid_inr`, `grand_total_inr`, `landed_cost_per_unit_inr`
  - Dimensions: `hsn_code`, `category`, `sub_category`, `model_number_parsed`, `model_name_parsed`, `supplier_name`, `capacity_spec`, `unit_main_std`

Create basic date table (optional) and relate `Date[Date]` → `fact_trade_shipments[shipment_date]`.

---

## Page 1 – Macro Dashboard

**Visuals:**

1. **Line Chart – Total Imports vs Duty Paid (2017–2025)**
   - Axis: `shipment_year`
   - Values: sum of `total_value_inr`, sum of `duty_paid_inr` (2 measures)
   - Filters: global slicers for `Category`, `HSN Code`, `Supplier Name`

2. **Line / Area Chart – Grand Total**
   - Axis: `shipment_year`
   - Values: sum of `grand_total_inr`

3. **YoY Growth Heatmap**
   - Table/Matrix with:
     - Rows: `shipment_year`
     - Columns: metrics (`YoY Total Value %`, `YoY Duty Paid %`, `YoY Grand Total %`)
   - Define measures in PowerBI mirroring SQL YoY logic and use conditional formatting (color scale).

---

## Page 2 – Category Drill-Down

1. **Sunburst / TreeMap**
   - Levels:
     - Category → Sub_Category → Model (use `model_number_parsed` or `[model_number_parsed] & " - " & [model_name_parsed]`)
   - Values: sum of `grand_total_inr` or `total_value_inr`

2. **Supporting Table**
   - Columns: `category`, `sub_category`, `model_number_parsed`, `total_value_inr`, `quantity_main`
   - Enables detail inspection when selecting slices in the Sunburst/TreeMap.

---

## Page 3 – Supplier Analysis

1. **Bar Chart – Top Suppliers by Value**
   - Axis: `supplier_name`
   - Value: sum of `grand_total_inr`
   - Filter: Top N (e.g., Top 10)

2. **Supplier Status Matrix**
   - Use the supplier status logic from SQL:
     - Import as a field or recreate via a DAX calculated column:
       - "Long-standing Active", "New in 2025", "Churned before 2025"
   - Visual: Stacked bar by `supplier_status` / count of `supplier_name`.

3. **Year Slicer**
   - Slicer on `shipment_year` to compare supplier behaviour across years.

---

## Page 4 – Unit Economics & Capacity

1. **Scatter Plot – Capacity/Spec vs Per Unit Cost**
   - X-axis: `capacity_spec` (or a numeric version if applicable)
   - Y-axis: `landed_cost_per_unit_inr`
   - Details: `model_number_parsed`
   - Legend: `category` or `sub_category`

2. **Scatter Plot – Quantity vs Unit Price**
   - X-axis: `quantity_main`
   - Y-axis: `unit_price_inr`
   - Details: `model_number_parsed`
   - Tooltip: `supplier_name`, `hsn_code`

3. **Table – Duty Anomalies**
   - Use `duty_anomaly_flag = TRUE` as a filter
   - Show: `shipment_date`, `hsn_code`, `goods_description`, `total_value_inr`, `duty_paid_inr`, `duty_to_value_ratio`.

---

## Notes

- All core logic (parsing, categories, landed cost, anomaly flag) is **centralized in Python + SQL**, so PowerBI remains a thin reporting layer.
- As new Excel files arrive, just:
  1. Run `trade_pipeline.py` on the new file
  2. Load/append into `fact_trade_shipments`
  3. Refresh the PowerBI dataset
