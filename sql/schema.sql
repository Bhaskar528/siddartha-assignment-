-- schema.sql

CREATE TABLE fact_trade_shipments (
    shipment_id           BIGSERIAL PRIMARY KEY,
    port_code             VARCHAR(20),
    shipment_date         DATE,
    shipment_year         INT,
    iec                   VARCHAR(20),
    hsn_code              VARCHAR(20),
    goods_description     TEXT,

    -- Parsed fields
    model_name_parsed     TEXT,
    model_number_parsed   VARCHAR(100),
    capacity_spec         VARCHAR(100),
    material_type         VARCHAR(50),

    embedded_qty          NUMERIC,
    embedded_qty_unit_raw VARCHAR(20),
    embedded_qty_unit_std VARCHAR(20),
    embedded_currency     VARCHAR(10),
    embedded_unit_price_usd NUMERIC(18,6),

    -- Original numeric fields
    quantity_main         NUMERIC,
    unit_main_raw         VARCHAR(20),
    unit_main_std         VARCHAR(20),
    unit_price_inr        NUMERIC(18,6),
    total_value_inr       NUMERIC(18,2),
    unit_price_usd        NUMERIC(18,6),
    total_value_usd       NUMERIC(18,2),
    duty_paid_inr         NUMERIC(18,2),

    -- Feature engineered
    grand_total_inr       NUMERIC(18,2),
    landed_cost_per_unit_inr NUMERIC(18,6),
    duty_anomaly_flag     BOOLEAN,

    -- Categorization
    category              VARCHAR(100),
    sub_category          VARCHAR(100),

    -- Optional: Suppliers, HSN Description (if present in raw)
    supplier_name         TEXT,
    supplier_address      TEXT,
    hsn_description       TEXT
);
