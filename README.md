# Employee Attendance and Workforce Reporting (Data Engineering Project)

An end-to-end data engineering project: raw HR exports are profiled and cleaned with **Python**, moved through **Azure Data Factory**, modelled as a **star schema in Azure SQL Database**, analysed with **SQL**, and reported in **Power BI**.

![Overview page]<img width="2201" height="1238" alt="page1-overview" src="https://github.com/user-attachments/assets/87dc99c9-26c5-49b8-ac02-aa115e7b1167" />



---

## Business scenario

The HR team has employee, department and daily attendance exports. They want a monthly view of attendance, leave and late arrivals, with a department filter and trends over time.

## Project objective

Create a clean, validated reporting dataset using Python and SQL, model it for analysis, and build a Power BI report on top of it.

---

## Architecture

```
CSV source files
      |
      v
Azure Blob Storage  (raw container)
      |
      v
Python cleaning  (profile, standardise, validate)
      |
      v
Azure Blob Storage  (clean container)
      |
      v
Azure Data Factory pipeline  (copy activities, then stored procedure)
      |
      v
Azure SQL Database  (staging tables -> star schema)
      |
      v
Power BI report  (3 pages)
```

| Stage | Tool | Output |
|---|---|---|
| 1. Source understanding | Python (pandas) | `docs/data_quality_report.txt` |
| 2. Ingestion | Azure Blob Storage | Raw files in the `raw` container |
| 3. Transformation | Python (pandas) | Cleaned CSVs in `data/clean`, `docs/cleaning_log.txt` |
| 4. Orchestration | Azure Data Factory | Pipeline `pl_load_attendance` |
| 5. Warehouse | Azure SQL Database | Star schema (`sql/01_create_schema.sql`) |
| 6. Loading | ADF copy activities + stored procedure | Populated staging, dimensions and fact |
| 7. Business analysis | SQL | `sql/03_business_queries.sql` |
| 8. Visualization | Power BI | 3-page report |
| 9. Validation | Python and SQL | `docs/validation_report.md` |

![ADF pipeline]<img width="1920" height="855" alt="adf_pipeline1" src="https://github.com/user-attachments/assets/1aab2dfe-bc16-47a2-8dbe-17789655af43" />



The pipeline runs `copy_departments`, then `copy_employees`, then `copy_attendance` (each loads a staging table from the `clean` container), then the stored procedure `dbo.usp_load_warehouse`, which fills the dimensions and the fact table.

---

## Dataset

Synthetic practice data, three CSV files:

| File | Rows | Columns |
|---|---|---|
| `employees.csv` | 35 | employee_id, employee_name, department_id, joining_date |
| `departments.csv` | 5 | department_id, department_name |
| `attendance.csv` | 525 | employee_id, attendance_date, attendance_status, check_in_time |

Coverage: 35 employees, 5 departments (Engineering, Sales, Finance, Operations, HR), 15 days from 1 to 15 May 2026.

---

## Data quality findings

| Check | Result |
|---|---|
| Null values | 0 |
| Duplicate employee and date records | 0 |
| Employees with an unknown department | 0 |
| Attendance rows with an unknown employee | 0 |
| Invalid status values | 0 |
| Missing employee and date combinations | 0 (35 x 15 = 525 expected, 525 found) |
| Check-in time on ABSENT and LEAVE rows | 92 rows (impossible, set to NULL) |
| Check-in time against status | Times do not match statuses, so status is used as the source of truth |

## Cleaning rules and assumptions

| # | Rule |
|---|---|
| 1 | A missing employee and date record is added as status **MISSING**. It is never assumed to be ABSENT. |
| 2 | Weekends are kept. All 15 calendar days count as scheduled days. `Dim_Date.is_weekend` marks them. |
| 3 | LATE comes from the **status** column, not from the check-in time. |
| 4 | Check-in time is set to NULL for ABSENT, LEAVE and MISSING rows. |
| 5 | Text is trimmed, IDs and statuses are upper case, dates are `YYYY-MM-DD`, times are `HH:MM`. |
| 6 | Records dated before the joining date are removed. |

Full details: [docs/attendance_calculation.md](documents/attendance_calculation.md)

---

## Data model

![Star schema](documents/model_diagram.png)

| Table | Type | Grain |
|---|---|---|
| `Fact_Attendance` | Fact | One row per employee per date (`UNIQUE (employee_key, date_key)`) |
| `Dim_Employee` | Dimension | One row per employee |
| `Dim_Department` | Dimension | One row per department |
| `Dim_Date` | Dimension | One row per calendar day of 2026 |

Staging tables `stg.departments`, `stg.employees` and `stg.attendance` hold a plain copy of the cleaned CSVs before the stored procedure loads the star schema.

---

## Attendance calculation

```
Scheduled Days = number of attendance records
Attended Days  = PRESENT + LATE
Attendance %   = Attended Days / Scheduled Days x 100
```

Example for all employees: (391 PRESENT + 42 LATE) / 525 = **82.48%**.

PRESENT, LATE, ABSENT and LEAVE remain separate statuses, and each has its own percentage in the report.

---

## SQL queries

`sql/03_business_queries.sql` uses `CASE` expressions, date functions and aggregation:

| Query | Question |
|---|---|
| Q1 | Monthly attendance percentage |
| Q2 | Department-wise leave |
| Q3 | Late-arrival counts by department and month |
| Q4 | Employee-level summary with an attendance rating |
| Q5 | Attendance percentage by weekday |
| Q6 | Daily trend |

---

## Power BI report

The report connects to Azure SQL Database in Import mode and has 3 pages, a synced department filter and navigation buttons.

### Page 1: Overview
KPI cards, daily attendance trend, status split, attendance by department and monthly attendance.

![Overview](screenshots/page1-overview.png)

### Page 2: Departments
A department table with data bars, status mix, leave and late by department, and a weekly trend.

![Departments](screenshots/page2-departments.png)

### Page 3: Employees
An employee table with ratings, the 5 lowest attendance rates, daily late, absent and leave days, and the status split.

![Employees](screenshots/page3-employees.png)

---

## Key insights

- Overall attendance is **82.48%** (433 of 525 employee days).
- **HR has the highest attendance (87.6%)** and **Engineering the lowest (79.3%)**.
- **Engineering has the most leave days (17)** and **Sales has the most late arrivals (13)**.
- The lowest day is **13 May (68.6%)** and the highest is **5 May (91.4%)**.
- Attendance falls across the weeks, from 84.8% in week 18 to 80.0% in week 20.
- 9 employees are rated Excellent (90% or more) and 5 are rated Critical (below 70%). Employees E018 and E022 are the lowest at 60%.

---

## Validation

| Check | Result |
|---|---|
| Rows in staging and in `Fact_Attendance` | 525 and 525 |
| Duplicate employee and date rows | 0 |
| Broken references and invalid statuses | 0 |
| Totals across CSV, SQL and Power BI | Identical (391 present, 42 late, 40 absent, 52 leave) |

Details: [docs/validation_report.md](docs/validation_report.md)

---

## How to run

### Prerequisites
- Python 3.10 or later with `pandas` (`pip install -r requirements.txt`)
- An Azure account with a storage account, an Azure SQL Database and a Data Factory
- Power BI Desktop

### Steps

1. **Profile the raw data**
   ```
   python scripts/01_profile.py
   ```
   Writes `docs/data_quality_report.txt`.

2. **Clean the data**
   ```
   python scripts/02_clean.py
   ```
   Reads `data/raw`, writes the cleaned files to `data/clean` and the log to `docs/cleaning_log.txt`. The script stops with an error if one record per employee per date is not met.

3. **Create the Azure resources:** one resource group containing a storage account (containers `raw` and `clean`), an Azure SQL Database and a Data Factory. Upload the raw files to `raw` and the cleaned files to `clean`.

4. **Create the warehouse.** In the SQL query editor, run in this order:
   - `sql/01_create_schema.sql` (tables, constraints and `Dim_Date`)
   - `sql/02_load_warehouse.sql` (creates the load procedure)

5. **Build the ADF pipeline.** Create linked services for the storage account and the SQL database. Add three copy activities (`clean` container to `stg.departments`, `stg.employees` and `stg.attendance`, each with a `TRUNCATE TABLE` pre-copy script), followed by a stored procedure activity that runs `dbo.usp_load_warehouse`. Run the pipeline.

6. **Validate and analyse.** Run `sql/04_validation_checks.sql` and `sql/03_business_queries.sql`.

7. **Open the report.** Open `report/Employee_Attendance_Report.pbix` in Power BI Desktop. Refreshing requires a live Azure SQL database and credentials.

---

## Notes and limitations

- The dataset covers one month (May 2026), so the monthly chart shows one column. The daily and weekly charts carry the trend.
- Python cleaning runs locally, before the files are uploaded. It is not executed inside Azure Data Factory.
- No passwords or connection strings are stored in this repository.

---

## Repository structure

```
.
├── README.md
├── requirements.txt
├── data/
│   ├── raw/          Original CSV files
│   └── clean/        Cleaned CSV files
├── scripts/
│   ├── 01_profile.py
│   └── 02_clean.py
├── sql/
│   ├── 01_create_schema.sql
│   ├── 02_load_warehouse.sql
│   ├── 03_business_queries.sql
│   └── 04_validation_checks.sql
├── docs/
│   ├── data_quality_report.txt
│   ├── cleaning_log.txt
│   ├── attendance_calculation.md
│   ├── validation_report.md
│   └── model_diagram.png
├── report/           Power BI file (.pbix)
└── screenshots/      Report and pipeline images
```

---

## Tools used

Python (pandas), Azure Blob Storage, Azure Data Factory, Azure SQL Database, SQL (T-SQL), Power BI (DAX), Git and GitHub.

---

## Author

**Uday Marathe**
Vadodara, Gujarat

- LinkedIn: [linkedin.com/in/uday-marathe](https://linkedin.com/in/uday-marathe)
- Email: udaymarathe00@gmail.com
- GitHub: [udaymarathe00](https://github.com/udaymarathe00)
