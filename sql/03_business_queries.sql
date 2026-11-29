SELECT d.year_month,
       COUNT(*)                                          AS scheduled_days,
       SUM(CAST(f.is_attended AS INT))                   AS attended_days,
       CAST(100.0 * SUM(CAST(f.is_attended AS INT)) / COUNT(*) AS DECIMAL(5,2)) AS attendance_pct
FROM dbo.Fact_Attendance f
JOIN dbo.Dim_Date d ON d.date_key = f.date_key
GROUP BY d.year_month
ORDER BY d.year_month;

SELECT dp.department_name,
       COUNT(*)                          AS scheduled_days,
       SUM(CAST(f.is_present AS INT))    AS present_days,
       SUM(CAST(f.is_late AS INT))       AS late_days,
       SUM(CAST(f.is_absent AS INT))     AS absent_days,
       SUM(CAST(f.is_leave AS INT))      AS leave_days,
       CAST(100.0 * SUM(CAST(f.is_leave AS INT)) / COUNT(*) AS DECIMAL(5,2)) AS leave_pct
FROM dbo.Fact_Attendance f
JOIN dbo.Dim_Employee e  ON e.employee_key = f.employee_key
JOIN dbo.Dim_Department dp ON dp.department_key = e.department_key
GROUP BY dp.department_name
ORDER BY leave_days DESC;

SELECT dp.department_name,
       d.year_month,
       SUM(CAST(f.is_late AS INT)) AS late_arrivals
FROM dbo.Fact_Attendance f
JOIN dbo.Dim_Employee e  ON e.employee_key = f.employee_key
JOIN dbo.Dim_Department dp ON dp.department_key = e.department_key
JOIN dbo.Dim_Date d ON d.date_key = f.date_key
GROUP BY dp.department_name, d.year_month
ORDER BY late_arrivals DESC;

SELECT e.employee_id,
       e.employee_name,
       dp.department_name,
       COUNT(*)                          AS scheduled_days,
       SUM(CAST(f.is_present AS INT))    AS present_days,
       SUM(CAST(f.is_late AS INT))       AS late_days,
       SUM(CAST(f.is_absent AS INT))     AS absent_days,
       SUM(CAST(f.is_leave AS INT))      AS leave_days,
       CAST(100.0 * SUM(CAST(f.is_attended AS INT)) / COUNT(*) AS DECIMAL(5,2)) AS attendance_pct,
       CASE
           WHEN 100.0 * SUM(CAST(f.is_attended AS INT)) / COUNT(*) >= 90 THEN 'Excellent'
           WHEN 100.0 * SUM(CAST(f.is_attended AS INT)) / COUNT(*) >= 80 THEN 'Good'
           WHEN 100.0 * SUM(CAST(f.is_attended AS INT)) / COUNT(*) >= 70 THEN 'Needs improvement'
           ELSE 'Critical'
       END AS attendance_rating
FROM dbo.Fact_Attendance f
JOIN dbo.Dim_Employee e  ON e.employee_key = f.employee_key
JOIN dbo.Dim_Department dp ON dp.department_key = e.department_key
GROUP BY e.employee_id, e.employee_name, dp.department_name
ORDER BY attendance_pct ASC, e.employee_id;

SELECT d.day_name,
       d.is_weekend,
       COUNT(*) AS scheduled_days,
       CAST(100.0 * SUM(CAST(f.is_attended AS INT)) / COUNT(*) AS DECIMAL(5,2)) AS attendance_pct
FROM dbo.Fact_Attendance f
JOIN dbo.Dim_Date d ON d.date_key = f.date_key
GROUP BY d.day_name, d.is_weekend
ORDER BY attendance_pct DESC;

SELECT d.full_date,
       d.day_name,
       CAST(100.0 * SUM(CAST(f.is_attended AS INT)) / COUNT(*) AS DECIMAL(5,2)) AS attendance_pct,
       SUM(CAST(f.is_late AS INT))   AS late_count,
       SUM(CAST(f.is_absent AS INT)) AS absent_count,
       SUM(CAST(f.is_leave AS INT))  AS leave_count
FROM dbo.Fact_Attendance f
JOIN dbo.Dim_Date d ON d.date_key = f.date_key
GROUP BY d.full_date, d.day_name
ORDER BY d.full_date;
