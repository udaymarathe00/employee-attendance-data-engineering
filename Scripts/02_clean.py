
from pathlib import Path
import pandas as pd

ROOT = Path(__file__).resolve().parent.parent
RAW, CLEAN, DOCS = ROOT / "data" / "raw", ROOT / "data" / "clean", ROOT / "docs"
for folder in (CLEAN, DOCS):
    folder.mkdir(parents=True, exist_ok=True)

VALID_STATUS = {"PRESENT", "ABSENT", "LEAVE", "LATE"}
log = []
def note(text):
    print(text)
    log.append(text)

emp = pd.read_csv(RAW / "employees.csv", dtype=str)
dep = pd.read_csv(RAW / "departments.csv", dtype=str)
att = pd.read_csv(RAW / "attendance.csv", dtype=str)
note(f"Loaded: employees={len(emp)}, departments={len(dep)}, attendance={len(att)}")

for df in (emp, dep, att):
    for col in df.columns:
        df[col] = df[col].str.strip()
emp["employee_id"] = emp["employee_id"].str.upper()
emp["department_id"] = emp["department_id"].str.upper()
dep["department_id"] = dep["department_id"].str.upper()
att["employee_id"] = att["employee_id"].str.upper()
att["attendance_status"] = att["attendance_status"].str.upper()
emp["joining_date"] = pd.to_datetime(emp["joining_date"], errors="coerce")
att["attendance_date"] = pd.to_datetime(att["attendance_date"], errors="coerce")
att["check_in_time"] = pd.to_datetime(att["check_in_time"], format="%H:%M", errors="coerce").dt.strftime("%H:%M")
note("Rule 5: trimmed text, uppercased IDs/status, standardised dates and times")

bad_status = ~att["attendance_status"].isin(VALID_STATUS)
bad_date = att["attendance_date"].isna()
bad_emp = ~att["employee_id"].isin(emp["employee_id"])
note(f"Removed rows: invalid status={bad_status.sum()}, bad date={bad_date.sum()}, unknown employee={bad_emp.sum()}")
att = att[~(bad_status | bad_date | bad_emp)]

before = len(att)
att = att.drop_duplicates(["employee_id", "attendance_date"], keep="first")
note(f"Duplicates on (employee_id, attendance_date) removed: {before - len(att)}")

att = att.merge(emp[["employee_id", "joining_date"]], on="employee_id", how="left")
pre_join = att["attendance_date"] < att["joining_date"]
note(f"Rule 6: rows before joining date removed: {pre_join.sum()}")
att = att[~pre_join].drop(columns="joining_date")

all_dates = pd.date_range(att["attendance_date"].min(), att["attendance_date"].max(), freq="D")
grid = pd.MultiIndex.from_product([emp["employee_id"], all_dates],
                                  names=["employee_id", "attendance_date"]).to_frame(index=False)
grid = grid.merge(emp[["employee_id", "joining_date"]], on="employee_id")
grid = grid[grid["attendance_date"] >= grid["joining_date"]].drop(columns="joining_date")
full = grid.merge(att, on=["employee_id", "attendance_date"], how="left")
missing = full["attendance_status"].isna()
full.loc[missing, "attendance_status"] = "MISSING"
note(f"Rule 1: missing employee-date records marked MISSING: {missing.sum()}")

no_checkin = full["attendance_status"].isin(["ABSENT", "LEAVE", "MISSING"])
note(f"Rule 4: check-in time set to NULL on {(no_checkin & full['check_in_time'].notna()).sum()} rows")
full.loc[no_checkin, "check_in_time"] = None

full = full.sort_values(["employee_id", "attendance_date"]).reset_index(drop=True)
full["attendance_date"] = full["attendance_date"].dt.strftime("%Y-%m-%d")
emp["joining_date"] = emp["joining_date"].dt.strftime("%Y-%m-%d")

assert not full.duplicated(["employee_id", "attendance_date"]).any(), "duplicate employee-date rows"
assert emp["department_id"].isin(dep["department_id"]).all(), "broken department reference"
assert full["employee_id"].isin(emp["employee_id"]).all(), "broken employee reference"
note("Validation passed: one record per employee per date, all references valid")

emp.to_csv(CLEAN / "employees_clean.csv", index=False)
dep.to_csv(CLEAN / "departments_clean.csv", index=False)
full.to_csv(CLEAN / "attendance_clean.csv", index=False)
note(f"Saved: employees_clean={len(emp)}, departments_clean={len(dep)}, attendance_clean={len(full)} rows")
note("Status counts after cleaning:")
note(full["attendance_status"].value_counts().to_string())

(DOCS / "cleaning_log.txt").write_text("\n".join(log), encoding="utf-8")
print(f"\nLog saved to {DOCS / 'cleaning_log.txt'}")
