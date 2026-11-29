CREATE OR ALTER PROCEDURE dbo.usp_load_warehouse
AS
BEGIN
    SET NOCOUNT ON;

    MERGE dbo.Dim_Department AS t
    USING (SELECT DISTINCT department_id, department_name FROM stg.departments) AS s
        ON t.department_id = s.department_id
    WHEN MATCHED AND t.department_name <> s.department_name THEN
        UPDATE SET department_name = s.department_name
    WHEN NOT MATCHED THEN
        INSERT (department_id, department_name)
        VALUES (s.department_id, s.department_name);

    MERGE dbo.Dim_Employee AS t
    USING (
        SELECT e.employee_id, e.employee_name, d.department_key, e.joining_date
        FROM stg.employees e
        JOIN dbo.Dim_Department d ON d.department_id = e.department_id
    ) AS s
        ON t.employee_id = s.employee_id
    WHEN MATCHED THEN
        UPDATE SET employee_name  = s.employee_name,
                   department_key = s.department_key,
                   joining_date   = s.joining_date
    WHEN NOT MATCHED THEN
        INSERT (employee_id, employee_name, department_key, joining_date)
        VALUES (s.employee_id, s.employee_name, s.department_key, s.joining_date);

    TRUNCATE TABLE dbo.Fact_Attendance;

    INSERT INTO dbo.Fact_Attendance
        (employee_key, date_key, attendance_status, check_in_time,
         is_present, is_late, is_absent, is_leave, is_attended)
    SELECT
        e.employee_key,
        d.date_key,
        s.attendance_status,
        s.check_in_time,
        CASE WHEN s.attendance_status = 'PRESENT' THEN 1 ELSE 0 END,
        CASE WHEN s.attendance_status = 'LATE'    THEN 1 ELSE 0 END,
        CASE WHEN s.attendance_status = 'ABSENT'  THEN 1 ELSE 0 END,
        CASE WHEN s.attendance_status = 'LEAVE'   THEN 1 ELSE 0 END,
        CASE WHEN s.attendance_status IN ('PRESENT','LATE') THEN 1 ELSE 0 END
    FROM stg.attendance s
    JOIN dbo.Dim_Employee e ON e.employee_id = s.employee_id
    JOIN dbo.Dim_Date     d ON d.full_date   = s.attendance_date;

    IF (SELECT COUNT(*) FROM dbo.Fact_Attendance) <> (SELECT COUNT(*) FROM stg.attendance)
        THROW 50001, 'Load check failed: Fact_Attendance rows do not match stg.attendance rows.', 1;
END;
