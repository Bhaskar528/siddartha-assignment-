"""
trade_pipeline.py

End-to-end data pipeline:
- Read raw Excel
- Parse GOODS DESCRIPTION (regex/NLP-ish)
- Standardize units
- Feature engineer (Grand Total, Category/Sub-Category, Landed Cost)
- Export clean CSV for SQL/PowerBI

Run:
    python trade_pipeline.py input.xlsx output_clean.csv
"""

import sys
import re
import pandas as pd
from typing import Optional, Tuple

# ---------- 1. Helpers for text parsing ----------

MATERIAL_KEYWORDS = [
    "STEEL", "GLASS", "PLASTIC", "WOOD", "WOODEN",
    "ALUMINIUM", "ALUMINUM", "COPPER", "POLYHOUSE"
]

UNIT_NORMALIZATION_MAP = {
    "NOS": "PCS",
    "NO": "PCS",
    "PCS": "PCS",
    "PC": "PCS",
    "KGS": "KG",
    "KG": "KG",
    "KGS ": "KG",
    "SET": "SET",
    "SETS": "SET",
}

def safe_str(x) -> str:
    if isinstance(x, str):
        return x
    if pd.isna(x):
        return ""
    return str(x)

def extract_qty_and_price(goods_desc: str) -> Tuple[Optional[int], Optional[str], Optional[str], Optional[float]]:
    """
    From GOODS DESCRIPTION like:
      '... (QTY:600 PCS/USD 2.03 PER PCS)...'
      '... (QTY: 336000 SETS/USD 0.139 PER ...'
      '... (QTY: 1232 PCS/USD 6.6/PC)...'
      '... (QTY:70056 PCS/CNY:7.45 PER PCS)...'
    Return: (embedded_qty, embedded_qty_unit, currency, unit_price)
    """
    text = safe_str(goods_desc).upper()

    # 1) USD pattern with /USD
    m = re.search(r"QTY[: ]*([\d,]+)\s*([A-Z]+S?)\s*/\s*USD\s*([0-9]*\.?[0-9]+)", text, flags=re.I)
    if m:
        qty = int(m.group(1).replace(",", ""))
        unit = m.group(2).upper()
        price = float(m.group(3))
        return qty, unit, "USD", price

    # 2) USD pattern with 'USD 6.6/PC' (no slash before USD)
    m = re.search(r"QTY[: ]*([\d,]+)\s*([A-Z]+S?).*?USD\s*([0-9]*\.?[0-9]+)", text, flags=re.I)
    if m:
        qty = int(m.group(1).replace(",", ""))
        unit = m.group(2).upper()
        price = float(m.group(3))
        return qty, unit, "USD", price

    # 3) Non-USD (example CNY) – you can still extract quantity but ignore price
    m = re.search(r"QTY[: ]*([\d,]+)\s*([A-Z]+S?)", text, flags=re.I)
    if m:
        qty = int(m.group(1).replace(",", ""))
        unit = m.group(2).upper()
        return qty, unit, None, None

    return None, None, None, None


def extract_material(goods_desc: str) -> Optional[str]:
    text = safe_str(goods_desc).upper()
    for mat in MATERIAL_KEYWORDS:
        if mat in text:
            # normalization: WOOD + WOODEN → Wooden
            if mat in ("WOOD", "WOODEN"):
                return "Wooden"
            return mat.title()
    return None


def extract_capacity_spec(goods_desc: str) -> Optional[str]:
    """
    Try to capture capacity/spec patterns like:
      '10PCS SET', '2PCS SET', '3 PCS SET', '500ML', '750 ML', '16CM', etc.
    """
    text = safe_str(goods_desc)

    # 1) N PCS / N PCS SET
    m = re.search(r"(\d+\s*(?:PCS|PC|SETS?))", text, flags=re.I)
    if m:
        return m.group(1).strip().upper()

    # 2) volume/length style
    m = re.search(r"(\d+\s*(?:ML|L|LTR|MM|CM|INCH|IN))", text, flags=re.I)
    if m:
        return m.group(1).strip().upper()

    return None


def extract_model(goods_desc: str) -> Tuple[Optional[str], Optional[str]]:
    """
    Heuristic to extract:
      - Model Number: code-like token (TH5170, 8001-2, RYX-02-020, SL-89, AM-969, etc.)
      - Model Name  : human-readable name around that token.

    Strategy:
      1) Look inside parentheses: (SL-89), (RYX-02-020)
      2) Else: first token that has both letters & digits near the start.
    """
    text = safe_str(goods_desc)
    upper = text.upper()

    # 1) Model-like code inside parentheses
    paren_match = re.search(r"\(([A-Z0-9-]{3,})\)", upper)
    if paren_match:
        model_number = paren_match.group(1)
        # Model name: text before '('
        name_part = text.split("(")[0].strip()
        return name_part, model_number

    # 2) First token with letters + digits near the beginning
    tokens = upper.split()
    original_tokens = text.split()
    model_number = None
    model_idx = None
    for i, t in enumerate(tokens[:5]):  # look in first 5 tokens
        if re.search(r"[A-Z]", t) and re.search(r"\d", t):
            model_number = t.strip(",()")
            model_idx = i
            break

    if model_number is None:
        return None, None

    # Model name: rest of the words until parenthesis or QTY
    model_name_tokens = original_tokens[model_idx:]
    name = []
    for tok in model_name_tokens:
        if tok.strip().upper().startswith("QTY"):
            break
        name.append(tok)
    model_name = " ".join(name).strip()

    return model_name or None, model_number


def normalize_unit(unit: str) -> Optional[str]:
    if unit is None:
        return None
    u = safe_str(unit).strip().upper()
    return UNIT_NORMALIZATION_MAP.get(u, u if u else None)


# ---------- 2. Category / Sub-Category Logic ----------

def derive_category(hsn_code, goods_desc: str, material: Optional[str]) -> Tuple[Optional[str], Optional[str]]:
    """
    Simple, extensible rule-based categorization.
    Customize/extend this mapping for your real data.
    """
    code_str = safe_str(hsn_code)
    text = safe_str(goods_desc).upper()
    mat = (material or "").upper()

    category = None
    sub_category = None

    # Example logic based on material
    if "GLASS" in text or code_str.startswith("70"):
        category = "Glass"
        if "BOROSILICATE" in text:
            sub_category = "Borosilicate Glassware"
        elif "OPAL" in text:
            sub_category = "Opalware"
        else:
            sub_category = "Other Glassware"

    elif "STEEL" in text or code_str.startswith("72") or code_str.startswith("73"):
        category = "Steel Household"
        if "SCRUBBER" in text:
            sub_category = "Scrubber"
        elif "CUTLERY" in text or "SPOON" in text or "FORK" in text:
            sub_category = "Cutlery & Holders"
        elif "TEA STRAINER" in text or "STRAINER" in text:
            sub_category = "Tea Strainer"
        elif "CLOTH STAND" in text or "DRYING RACK" in text:
            sub_category = "Cloth Stand / Drying Rack"
        elif "HANGER" in text:
            sub_category = "Hangers"
        elif "FRUIT BASKET" in text or "BASKET" in text:
            sub_category = "Baskets"
        else:
            sub_category = "Other Steel Articles"

    elif "WOOD" in text or "WOODEN" in text:
        category = "Wooden"
        if "SPOON" in text or "FORK" in text:
            sub_category = "Wooden Cutlery"
        else:
            sub_category = "Other Wooden Articles"

    # Fallback: use material only
    if category is None and mat:
        category = mat.title()
        sub_category = "Miscellaneous"

    return category, sub_category


# ---------- 3. Main transformation function ----------

def transform_dataframe(df_raw: pd.DataFrame) -> pd.DataFrame:
    df = df_raw.copy()

    # Ensure consistent column names (adapt if your provider changes them)
    # Expected columns based on sample:
    # 'DATE', 'HS CODE', 'GOODS DESCRIPTION', 'QUANTITY', 'UNIT',
    # 'UNIT PRICE_INR', 'TOTAL VALUE_INR', 'DUTY PAID_INR', 'UNIT PRICE_USD'
    # If any rename is needed, do here.

    # 1) Parse GOODS DESCRIPTION
    print("Parsing GOODS DESCRIPTION...")
    embedded_qty = []
    embedded_unit = []
    embedded_currency = []
    embedded_unit_price = []
    material_list = []
    capacity_list = []
    model_name_list = []
    model_number_list = []

    for desc in df["GOODS DESCRIPTION"]:
        qty, unit, curr, price = extract_qty_and_price(desc)
        embedded_qty.append(qty)
        embedded_unit.append(unit)
        embedded_currency.append(curr)
        embedded_unit_price.append(price)

        material = extract_material(desc)
        material_list.append(material)

        capacity = extract_capacity_spec(desc)
        capacity_list.append(capacity)

        m_name, m_num = extract_model(desc)
        model_name_list.append(m_name)
        model_number_list.append(m_num)

    df["embedded_qty"] = embedded_qty
    df["embedded_qty_unit_raw"] = embedded_unit
    df["embedded_currency"] = embedded_currency
    df["embedded_unit_price_usd"] = embedded_unit_price
    df["material_type"] = material_list
    df["capacity_spec"] = capacity_list
    df["model_name_parsed"] = model_name_list
    df["model_number_parsed"] = model_number_list

    # 2) Unit standardization
    print("Standardizing units...")
    df["unit_main_std"] = df["UNIT"].apply(normalize_unit)
    df["embedded_qty_unit_std"] = df["embedded_qty_unit_raw"].apply(normalize_unit)

    # 3) Feature Engineering: Grand Total
    print("Computing Grand Total and Landed Cost...")
    df["Grand_Total_INR"] = df["TOTAL VALUE_INR"] + df["DUTY PAID_INR"]

    # Landed Cost per unit (based on main QUANTITY)
    def landed_cost_per_unit(row):
        qty = row.get("QUANTITY")
        if qty is None or pd.isna(qty) or qty == 0:
            return None
        return row["Grand_Total_INR"] / qty

    df["Landed_Cost_Per_Unit_INR"] = df.apply(landed_cost_per_unit, axis=1)

    # 4) Category & Sub-Category
    print("Deriving Category and Sub-Category...")
    categories = []
    subcats = []
    for _, row in df.iterrows():
        cat, sub = derive_category(row.get("HS CODE"), row.get("GOODS DESCRIPTION"), row.get("material_type"))
        categories.append(cat)
        subcats.append(sub)
    df["Category"] = categories
    df["Sub_Category"] = subcats

    # 5) Duty structure anomaly flag (simple rule-based)
    print("Flagging duty anomalies...")
    def duty_anomaly_flag(row):
        total_value = row.get("TOTAL VALUE_INR")
        duty = row.get("DUTY PAID_INR")
        if not total_value or total_value == 0 or pd.isna(total_value) or pd.isna(duty):
            return False
        ratio = duty / total_value
        # Example thresholds – tune as needed
        if ratio > 0.5 or ratio < 0.05:
            return True
        return False

    df["duty_anomaly_flag"] = df.apply(duty_anomaly_flag, axis=1)

    # 6) Standardize DATE to datetime and add Year
    print("Converting DATE to datetime...")
    df["shipment_date"] = pd.to_datetime(df["DATE"])
    df["shipment_year"] = df["shipment_date"].dt.year

    return df


# ---------- 4. CLI entrypoint ----------

def main():
    if len(sys.argv) < 3:
        print("Usage: python trade_pipeline.py input.xlsx output_clean.csv")
        sys.exit(1)

    input_path = sys.argv[1]
    output_path = sys.argv[2]

    print(f"Reading: {input_path}")
    df_raw = pd.read_excel(input_path, sheet_name="Sheet1")
    df_clean = transform_dataframe(df_raw)

    print(f"Writing cleaned data to: {output_path}")
    df_clean.to_csv(output_path, index=False)
    print("Done.")

if __name__ == "__main__":
    main()
