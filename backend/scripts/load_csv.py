"""
CSV → MySQL インポートスクリプト
使い方: python scripts/load_csv.py --csv C:/work/opeAnyalyze/sampleData/MT8821C_Test_Data_Sample.csv
"""
import argparse
import csv
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent.parent))

from sqlalchemy import text
from app.database import get_engine


CREATE_TABLE_SQL = """
CREATE TABLE IF NOT EXISTS rf_test_data (
    Test_ID         VARCHAR(20)    NOT NULL,
    Timestamp       DATETIME,
    DUT_Model       VARCHAR(50),
    DUT_Serial      VARCHAR(50),
    Operator_ID     VARCHAR(20),
    Technology      VARCHAR(20),
    Band            VARCHAR(20),
    Bandwidth_MHz   DECIMAL(8,2),
    Channel_Position VARCHAR(20),
    UL_Frequency_MHz DECIMAL(12,3),
    DL_Frequency_MHz DECIMAL(12,3),
    Modulation      VARCHAR(20),
    RB_Allocation   VARCHAR(10),
    Temperature_C   DECIMAL(6,1),
    Supply_Voltage_V DECIMAL(5,2),
    Test_Item       VARCHAR(60),
    Measured_Value  DECIMAL(15,4),
    Unit            VARCHAR(20),
    Upper_Limit     DECIMAL(15,4),
    Lower_Limit     DECIMAL(15,4),
    Judgment        VARCHAR(10),
    PRIMARY KEY (Test_ID)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
"""

INSERT_SQL = """
INSERT INTO rf_test_data (
    Test_ID, Timestamp, DUT_Model, DUT_Serial, Operator_ID,
    Technology, Band, Bandwidth_MHz, Channel_Position,
    UL_Frequency_MHz, DL_Frequency_MHz, Modulation, RB_Allocation,
    Temperature_C, Supply_Voltage_V,
    Test_Item, Measured_Value, Unit, Upper_Limit, Lower_Limit, Judgment
) VALUES (
    :Test_ID, :Timestamp, :DUT_Model, :DUT_Serial, :Operator_ID,
    :Technology, :Band, :Bandwidth_MHz, :Channel_Position,
    :UL_Frequency_MHz, :DL_Frequency_MHz, :Modulation, :RB_Allocation,
    :Temperature_C, :Supply_Voltage_V,
    :Test_Item, :Measured_Value, :Unit, :Upper_Limit, :Lower_Limit, :Judgment
)
ON DUPLICATE KEY UPDATE
    Measured_Value = VALUES(Measured_Value),
    Judgment = VALUES(Judgment)
"""


def to_float(val: str):
    val = val.strip()
    if val == "" or val == "-":
        return None
    try:
        return float(val)
    except ValueError:
        return None


def load(csv_path: str, truncate: bool = False):
    engine = get_engine()
    with engine.begin() as conn:
        conn.execute(text(CREATE_TABLE_SQL))
        print("テーブル作成 / 確認 OK")

        if truncate:
            conn.execute(text("TRUNCATE TABLE rf_test_data"))
            print("既存データを削除しました")

        with open(csv_path, encoding="utf-8-sig") as f:
            reader = csv.DictReader(f)
            rows = list(reader)

        batch = []
        for row in rows:
            batch.append({
                "Test_ID":           row["Test_ID"].strip(),
                "Timestamp":         row["Timestamp"].strip() or None,
                "DUT_Model":         row["DUT_Model"].strip(),
                "DUT_Serial":        row["DUT_Serial"].strip(),
                "Operator_ID":       row["Operator_ID"].strip(),
                "Technology":        row["Technology"].strip(),
                "Band":              row["Band"].strip(),
                "Bandwidth_MHz":     to_float(row["Bandwidth_MHz"]),
                "Channel_Position":  row["Channel_Position"].strip(),
                "UL_Frequency_MHz":  to_float(row["UL_Frequency_MHz"]),
                "DL_Frequency_MHz":  to_float(row["DL_Frequency_MHz"]),
                "Modulation":        row["Modulation"].strip(),
                "RB_Allocation":     row["RB_Allocation"].strip() if row["RB_Allocation"].strip() != "-" else None,
                "Temperature_C":     to_float(row["Temperature_C"]),
                "Supply_Voltage_V":  to_float(row["Supply_Voltage_V"]),
                "Test_Item":         row["Test_Item"].strip(),
                "Measured_Value":    to_float(row["Measured_Value"]),
                "Unit":              row["Unit"].strip(),
                "Upper_Limit":       to_float(row["Upper_Limit"]),
                "Lower_Limit":       to_float(row["Lower_Limit"]),
                "Judgment":          row["Judgment"].strip(),
            })

        conn.execute(text(INSERT_SQL), batch)
        print(f"{len(batch)} 件をインポートしました")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--csv", required=True, help="CSVファイルパス")
    parser.add_argument("--truncate", action="store_true", help="既存データを削除してから投入")
    args = parser.parse_args()
    load(args.csv, args.truncate)
