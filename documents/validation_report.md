# Validation report

Run on Azure SQL Database `sqldb-attendance`, May 2026 data (35 employees, 15 days).

## 1. Integrity checks (SQL)

| Check | Result | Expected |
|---|---|---|
| Rows in staging (`stg.attendance`) | 525 | 525 |
| Rows in `Fact_Attendance` | 525 | 525 |
| Duplicate employee and date rows | 0 | 0 |
| Employees without a department | 0 | 0 |
| Fact rows without an employee | 0 | 0 |
| Fact rows without a date | 0 | 0 |
| Invalid status values | 0 | 0 |

## 2. Reconciliation across stages

| Stage | Total | Present | Late | Absent | Leave | Attendance % |
|---|---|---|---|---|---|---|
| Source CSV (profiling report) | 525 | 391 | 42 | 40 | 52 | 82.48 |
| Azure SQL `Fact_Attendance` | 525 | 391 | 42 | 40 | 52 | 82.48 |
| Power BI (Departments page, total row) | 525 | 391 | 42 | 40 | 52 | 82.5 |

The totals are identical at every stage. Power BI shows the percentage rounded to one decimal.

## 3. Department check (SQL and Power BI)

| Department | Days | Present | Late | Absent | Leave | Attendance % |
|---|---|---|---|---|---|---|
| Engineering | 150 | 114 | 5 | 14 | 17 | 79.3 |
| Finance | 60 | 46 | 5 | 7 | 2 | 85.0 |
| HR | 105 | 81 | 11 | 3 | 10 | 87.6 |
| Operations | 105 | 77 | 8 | 5 | 15 | 81.0 |
| Sales | 105 | 73 | 13 | 11 | 8 | 81.9 |

## 4. Evidence

- `screenshots/validation_sql.png`: result of the integrity checks
- `docs/data_quality_report.txt`: profiling output
- `docs/cleaning_log.txt`: what the cleaning script changed
