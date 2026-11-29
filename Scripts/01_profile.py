
from pathlib import Path
import pandas as pd

ROOT = Path(__file__).resolve().parent.parent
RAW = ROOT / "data" / "raw"
OUT = ROOT / "docs" / "data_quality_report.txt"
VALID_STATUS = {"PRESENT", "ABSENT", "LEAVE", "LATE"}

emp = pd.read_csv(RAW / "employees.csv")
dep = pd.read_csv(RAW / "departments.csv")
att = pd.read_csv(RAW / "attendance.csv")

lines = []
def log(text=""):
    print(text)
    lines.append(str(text))

log("DATA QUALITY REPORT - Employee Attendance")
log("=" * 50)

for name, df in [("employees", emp), ("departments", dep), ("attendance", att)]:
    log(f"\n--- {name}.csv ---")
    log(f"Rows: {len(df)}   Columns: {len(df.columns)}")
    log("Column types:")
    log(df.dtypes.to_string())
    log("Null counts:")
    log(df.isna().sum().to_string())
    log(f"Fully duplicated rows: {df.duplicated().sum()}")

log("\n--- CHECK 1: duplicate keys ---")
log(f"Duplicate employee_id in employees: {emp['employee_id'].duplicated().sum()}")
log(f"Duplicate department_id in departments: {dep['department_id'].duplicated().sum()}")
dup_att = att.duplicated(["employee_id", "attendance_date"]).sum()
log(f"Duplicate (employee_id, attendance_date) in attendance: {dup_att}")

log("\n--- CHECK 2: broken references ---")
bad_dept = emp[~emp["department_id"].isin(dep["department_id"])]
log(f"Employees with unknown department_id: {len(bad_dept)}")
bad_emp = att[~att["employee_id"].isin(emp["employee_id"])]
log(f"Attendance rows with unknown employee_id: {len(bad_emp)}")

log("\n--- CHECK 3: status values ---")
log(att["attendance_status"].value_counts(dropna=False).to_string())
invalid = att[~att["attendance_status"].isin(VALID_STATUS)]
log(f"Invalid status rows: {len(invalid)}")

log("\n--- CHECK 4: dates ---")
dates = pd.to_datetime(att["attendance_date"], errors="coerce")
log(f"Unparseable dates: {dates.isna().sum()}")
log(f"Date range: {dates.min().date()} to {dates.max().date()}")
log(f"Distinct dates: {dates.nunique()}")
log("Rows by weekday (0=Mon ... 6=Sun):")
log(dates.dt.dayofweek.value_counts().sort_index().to_string())

log("\n--- CHECK 5: missing records ---")
expected = emp["employee_id"].nunique() * dates.nunique()
log(f"Expected rows (employees x dates): {expected}")
log(f"Actual rows: {len(att)}")
log(f"Missing employee-date combinations: {expected - len(att.drop_duplicates(['employee_id','attendance_date']))}")

log("\n--- CHECK 6: check-in time vs status ---")
log(att.groupby("attendance_status")["check_in_time"].value_counts().unstack(fill_value=0).to_string())
log("Note: ABSENT and LEAVE rows still carry a check_in_time.")

OUT.write_text("\n".join(lines), encoding="utf-8")
print(f"\nReport saved to {OUT}")
