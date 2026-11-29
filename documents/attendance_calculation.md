# Attendance calculation and assumptions

## 1. Status definitions

| Status | Meaning | Counts as attended? |
|---|---|---|
| PRESENT | Employee worked the day on time | Yes |
| LATE | Employee worked the day but arrived late | Yes |
| ABSENT | Employee did not work and had no approved leave | No |
| LEAVE | Employee was on leave | No |
| MISSING | No attendance record exists for that employee and date (added by the cleaning script, never assumed to be ABSENT) | Not counted (see rule 1) |

PRESENT, ABSENT and LEAVE are always kept as separate statuses.

## 2. Formulas

```
Scheduled Days   = number of attendance records
Attended Days    = PRESENT + LATE
Attendance %     = Attended Days / Scheduled Days x 100
Late %           = LATE   / Scheduled Days x 100
Leave %          = LEAVE  / Scheduled Days x 100
Absent %         = ABSENT / Scheduled Days x 100
```

Worked example (all employees, 1 to 15 May 2026):

```
Scheduled Days = 35 employees x 15 days = 525
Attended Days  = 391 PRESENT + 42 LATE   = 433
Attendance %   = 433 / 525 x 100         = 82.48 %
```

| Status | Days | Share |
|---|---|---|
| PRESENT | 391 | 74.48 % |
| LATE | 42 | 8.00 % |
| LEAVE | 52 | 9.90 % |
| ABSENT | 40 | 7.62 % |
| **Total** | **525** | **100 %** |

## 3. Where the formula is implemented

| Layer | Implementation |
|---|---|
| SQL | `100.0 * SUM(CASE WHEN attendance_status IN ('PRESENT','LATE') THEN 1 ELSE 0 END) / COUNT(*)`, or `is_attended` in `dbo.Fact_Attendance` |
| DAX | `Attendance % = DIVIDE([Attended Days], [Scheduled Days])` where `Attended Days = [Present Days] + [Late Days]` |

## 4. Cleaning rules and assumptions

| # | Rule | Reason |
|---|---|---|
| 1 | A missing employee and date record is added with status **MISSING**. It is never treated as ABSENT. | A missing record could mean absent, on leave or a data gap, so no assumption is made. In this dataset there are **0** missing records. |
| 2 | Weekends are kept and all 15 calendar days count as scheduled days. `Dim_Date.is_weekend` marks Saturday and Sunday. | Every employee has a record on every day, including weekends, so the data treats them as working days. |
| 3 | LATE comes from the **status** column, not from the check-in time. | Check-in times do not match statuses (for example PRESENT rows with 09:45 and LATE rows with 09:00). |
| 4 | Check-in time is set to NULL for ABSENT, LEAVE and MISSING rows. | An absent or on-leave employee cannot have checked in. The raw value is kept in the raw file. 92 rows were changed. |
| 5 | Text is trimmed, IDs and statuses are upper case, dates are `YYYY-MM-DD`, times are `HH:MM`. | One format for SQL and Power BI. |
| 6 | Records dated before the employee's joining date are removed. | Nobody can attend before joining. 0 rows were affected. |

Note on rule 1: MISSING rows are not expected in this data. If they ever appear, `Scheduled Days` (DAX) and `COUNT(*)` (SQL) should be changed to count only rows where `attendance_status <> 'MISSING'`, so the percentage is not lowered by missing data.

## 5. Acceptance criteria

| Criterion | Result |
|---|---|
| One attendance record per employee per date | Yes. `UNIQUE (employee_key, date_key)` on the fact table, 0 duplicates found |
| Leave, present and absent stay distinguishable | Yes. Separate statuses and separate flag columns |
| Attendance percentage formula is documented | Yes, in this file |
