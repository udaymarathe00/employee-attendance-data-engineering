SELECT 'Rows in staging (stg.attendance)'   AS check_name, COUNT(*) AS value FROM stg.attendance
UNION ALL SELECT 'Rows in Fact_Attendance',            COUNT(*) FROM dbo.Fact_Attendance
UNION ALL SELECT 'Duplicate employee-date rows',
    COUNT(*) FROM (SELECT employee_key, date_key FROM dbo.Fact_Attendance GROUP BY employee_key, date_key HAVING COUNT(*) > 1) d
UNION ALL SELECT 'Employees without a department',
    COUNT(*) FROM dbo.Dim_Employee e LEFT JOIN dbo.Dim_Department d ON d.department_key = e.department_key WHERE d.department_key IS NULL
UNION ALL SELECT 'Fact rows without an employee',
    COUNT(*) FROM dbo.Fact_Attendance f LEFT JOIN dbo.Dim_Employee e ON e.employee_key = f.employee_key WHERE e.employee_key IS NULL
UNION ALL SELECT 'Fact rows without a date',
    COUNT(*) FROM dbo.Fact_Attendance f LEFT JOIN dbo.Dim_Date d ON d.date_key = f.date_key WHERE d.date_key IS NULL
UNION ALL SELECT 'Invalid status values',
    COUNT(*) FROM dbo.Fact_Attendance WHERE attendance_status NOT IN ('PRESENT','LATE','ABSENT','LEAVE','MISSING');

SELECT
    COUNT(*)                                                       AS total_rows,
    SUM(CASE WHEN attendance_status = 'PRESENT' THEN 1 ELSE 0 END) AS present_days,
    SUM(CASE WHEN attendance_status = 'LATE'    THEN 1 ELSE 0 END) AS late_days,
    SUM(CASE WHEN attendance_status = 'ABSENT'  THEN 1 ELSE 0 END) AS absent_days,
    SUM(CASE WHEN attendance_status = 'LEAVE'   THEN 1 ELSE 0 END) AS leave_days,
    CAST(100.0 * SUM(CASE WHEN attendance_status IN ('PRESENT','LATE') THEN 1 ELSE 0 END) / COUNT(*) AS DECIMAL(5,2)) AS attendance_pct
FROM dbo.Fact_Attendance;
