DROP TABLE IF EXISTS dbo.Fact_Attendance;
DROP TABLE IF EXISTS dbo.Dim_Employee;
DROP TABLE IF EXISTS dbo.Dim_Department;
DROP TABLE IF EXISTS dbo.Dim_Date;
DROP TABLE IF EXISTS stg.attendance;
DROP TABLE IF EXISTS stg.employees;
DROP TABLE IF EXISTS stg.departments;

IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = 'stg')
    EXEC('CREATE SCHEMA stg');

CREATE TABLE stg.departments (
    department_id    VARCHAR(10),
    department_name  VARCHAR(100)
);

CREATE TABLE stg.employees (
    employee_id    VARCHAR(10),
    employee_name  VARCHAR(100),
    department_id  VARCHAR(10),
    joining_date   DATE
);

CREATE TABLE stg.attendance (
    employee_id        VARCHAR(10),
    attendance_date    DATE,
    attendance_status  VARCHAR(10),
    check_in_time      TIME NULL
);

CREATE TABLE dbo.Dim_Department (
    department_key   INT IDENTITY(1,1) CONSTRAINT PK_Dim_Department PRIMARY KEY,
    department_id    VARCHAR(10)  NOT NULL CONSTRAINT UQ_Dim_Department_id UNIQUE,
    department_name  VARCHAR(100) NOT NULL
);

CREATE TABLE dbo.Dim_Employee (
    employee_key    INT IDENTITY(1,1) CONSTRAINT PK_Dim_Employee PRIMARY KEY,
    employee_id     VARCHAR(10)  NOT NULL CONSTRAINT UQ_Dim_Employee_id UNIQUE,
    employee_name   VARCHAR(100) NOT NULL,
    department_key  INT NOT NULL
        CONSTRAINT FK_Dim_Employee_Department REFERENCES dbo.Dim_Department(department_key),
    joining_date    DATE NOT NULL
);

CREATE TABLE dbo.Dim_Date (
    date_key       INT      NOT NULL CONSTRAINT PK_Dim_Date PRIMARY KEY,
    full_date      DATE     NOT NULL CONSTRAINT UQ_Dim_Date_full UNIQUE,
    [year]         SMALLINT NOT NULL,
    month_number   TINYINT  NOT NULL,
    month_name     VARCHAR(20) NOT NULL,
    year_month     CHAR(7)  NOT NULL,
    day_of_month   TINYINT  NOT NULL,
    day_name       VARCHAR(20) NOT NULL,
    week_of_year   TINYINT  NOT NULL,
    is_weekend     BIT      NOT NULL
);

CREATE TABLE dbo.Fact_Attendance (
    attendance_key     INT IDENTITY(1,1) CONSTRAINT PK_Fact_Attendance PRIMARY KEY,
    employee_key       INT NOT NULL
        CONSTRAINT FK_Fact_Employee REFERENCES dbo.Dim_Employee(employee_key),
    date_key           INT NOT NULL
        CONSTRAINT FK_Fact_Date REFERENCES dbo.Dim_Date(date_key),
    attendance_status  VARCHAR(10) NOT NULL
        CONSTRAINT CK_Fact_Status CHECK (attendance_status IN ('PRESENT','LATE','ABSENT','LEAVE','MISSING')),
    check_in_time      TIME NULL,
    is_present         BIT NOT NULL,
    is_late            BIT NOT NULL,
    is_absent          BIT NOT NULL,
    is_leave           BIT NOT NULL,
    is_attended        BIT NOT NULL,

    CONSTRAINT UQ_Fact_Employee_Date UNIQUE (employee_key, date_key)
);

WITH d AS (
    SELECT CAST('2026-01-01' AS DATE) AS full_date
    UNION ALL
    SELECT DATEADD(DAY, 1, full_date) FROM d WHERE full_date < '2026-12-31'
)
INSERT INTO dbo.Dim_Date
    (date_key, full_date, [year], month_number, month_name, year_month,
     day_of_month, day_name, week_of_year, is_weekend)
SELECT
    YEAR(full_date) * 10000 + MONTH(full_date) * 100 + DAY(full_date),
    full_date,
    YEAR(full_date),
    MONTH(full_date),
    DATENAME(MONTH, full_date),
    CONVERT(CHAR(7), full_date, 120),
    DAY(full_date),
    DATENAME(WEEKDAY, full_date),
    DATEPART(ISO_WEEK, full_date),
    CASE WHEN DATENAME(WEEKDAY, full_date) IN ('Saturday','Sunday') THEN 1 ELSE 0 END
FROM d
OPTION (MAXRECURSION 400);

SELECT 'Dim_Date rows' AS check_name, COUNT(*) AS value FROM dbo.Dim_Date
UNION ALL SELECT 'Tables created (should be 7)',
       COUNT(*) FROM sys.tables WHERE name IN
       ('departments','employees','attendance','Dim_Department','Dim_Employee','Dim_Date','Fact_Attendance');
