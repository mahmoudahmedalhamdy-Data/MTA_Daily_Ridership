-- MTA RIDERSHIP ANALYSIS

-- Item 1: Database setup

USE master;
GO

IF DB_ID('MTA_Analysis_Depi') IS NULL
    Create DATABASE MTA_Analysis_Depi;
GO


USE MTA_Analysis_Depi;
GO

-- Item 2: Create the table and load the cleaned data


DROP TABLE IF EXISTS dbo.MTA_Cleaned_v2;
GO

CREATE TABLE dbo.MTA_Cleaned_v2 (
    Date                   DATE,
    Subways_Ridership      INT,
    Subways_Pct            INT,
    Buses_Ridership        INT,
    Buses_Pct              INT,
    LIRR_Ridership         INT,
    LIRR_Pct               INT,
    MetroNorth_Ridership   INT,
    MetroNorth_Pct         INT,
    AccessARide_Trips      INT,
    AccessARide_Pct        INT,
    BridgesTunnels_Traffic INT,
    BridgesTunnels_Pct     INT,
    StatenIsland_Ridership INT,
    StatenIsland_Pct       INT,
    SIR_NoService          BIT,
    Bus_IsModelled         BIT,
    DayOfMonth             TINYINT,
    Month                  TINYINT,
    Year                   SMALLINT,
    Quarter                TINYINT,
    Month_Name             VARCHAR(10),
    Day_Name               VARCHAR(10),
    DayOfWeek              TINYINT,
    IsWeekend              BIT,
    Holiday_Name           VARCHAR(50),
    IsHoliday              BIT,
    Covid_Period           VARCHAR(25)
);

BULK INSERT dbo.MTA_Cleaned_v2
FROM 'C:\Users\fsera\OneDrive\2. Learning Room\3. DEPI\2. R5\5. Project\1. Team Project\2. Working Files\2. MTA_SQL\MTA_Cleaned_v2.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, CODEPAGE = '65001');

-- Import validation: number of rows loaded
SELECT COUNT(*) AS Rows_Loaded
FROM dbo.MTA_Cleaned_v2;
GO

-- Item 3: Dataset coverage view
CREATE OR ALTER VIEW dbo.vw_Dataset_Coverage AS
SELECT
    COUNT(*) AS Total_Rows,
    COUNT(DISTINCT Date) AS Distinct_Dates,
    DATEDIFF(DAY, MIN(Date), MAX(Date)) + 1 AS Days_In_Range,
    MIN(Date) AS First_Date,
    MAX(Date) AS Last_Date
FROM dbo.MTA_Cleaned_v2;
GO

-- Item 4: Data-quality checks for each service-volume column
CREATE OR ALTER VIEW dbo.vw_Service_Data_Quality AS
SELECT
    'Subways_Ridership' AS Column_Name,
    COUNT(*) - COUNT(Subways_Ridership) AS Null_Count,
    SUM(CASE WHEN Subways_Ridership = 0 THEN 1 ELSE 0 END) AS Zero_Count,
    SUM(CASE WHEN Subways_Ridership < 0 THEN 1 ELSE 0 END) AS Negative_Count
FROM dbo.MTA_Cleaned_v2

UNION ALL

SELECT
    'Buses_Ridership',
    COUNT(*) - COUNT(Buses_Ridership),
    SUM(CASE WHEN Buses_Ridership = 0 THEN 1 ELSE 0 END),
    SUM(CASE WHEN Buses_Ridership < 0 THEN 1 ELSE 0 END)
FROM dbo.MTA_Cleaned_v2

UNION ALL

SELECT
    'LIRR_Ridership',
    COUNT(*) - COUNT(LIRR_Ridership),
    SUM(CASE WHEN LIRR_Ridership = 0 THEN 1 ELSE 0 END),
    SUM(CASE WHEN LIRR_Ridership < 0 THEN 1 ELSE 0 END)
FROM dbo.MTA_Cleaned_v2

UNION ALL

SELECT
    'MetroNorth_Ridership',
    COUNT(*) - COUNT(MetroNorth_Ridership),
    SUM(CASE WHEN MetroNorth_Ridership = 0 THEN 1 ELSE 0 END),
    SUM(CASE WHEN MetroNorth_Ridership < 0 THEN 1 ELSE 0 END)
FROM dbo.MTA_Cleaned_v2

UNION ALL

SELECT
    'AccessARide_Trips',
    COUNT(*) - COUNT(AccessARide_Trips),
    SUM(CASE WHEN AccessARide_Trips = 0 THEN 1 ELSE 0 END),
    SUM(CASE WHEN AccessARide_Trips < 0 THEN 1 ELSE 0 END)
FROM dbo.MTA_Cleaned_v2

UNION ALL

SELECT
    'BridgesTunnels_Traffic',
    COUNT(*) - COUNT(BridgesTunnels_Traffic),
    SUM(CASE WHEN BridgesTunnels_Traffic = 0 THEN 1 ELSE 0 END),
    SUM(CASE WHEN BridgesTunnels_Traffic < 0 THEN 1 ELSE 0 END)
FROM dbo.MTA_Cleaned_v2

UNION ALL

SELECT
    'StatenIsland_Ridership',
    COUNT(*) - COUNT(StatenIsland_Ridership),
    SUM(CASE WHEN StatenIsland_Ridership = 0 THEN 1 ELSE 0 END),
    SUM(CASE WHEN StatenIsland_Ridership < 0 THEN 1 ELSE 0 END)
FROM dbo.MTA_Cleaned_v2;
GO

-- Item 5: Create a long-format view with one row per date and service

CREATE OR ALTER VIEW dbo.vw_Ridership_Long AS
SELECT
    m.Date,
    m.Year,
    m.Quarter,
    m.Month,
    m.Month_Name,
    m.DayOfWeek,
    m.Day_Name,
    m.IsWeekend,
    m.IsHoliday,
    m.Holiday_Name,
    m.Covid_Period,
    v.Service,
    v.Unit,
    v.Counts_People,
    v.Volume,
    v.Pct,
    CASE
        WHEN v.Service = 'Buses' AND m.Bus_IsModelled = 1 THEN 'Modelled estimate'
        WHEN v.Service = 'Staten Island Rwy' AND m.SIR_NoService = 1 THEN 'No service'
    END AS Data_Note
FROM dbo.MTA_Cleaned_v2 AS m
CROSS APPLY (VALUES
    ('Subways',           'Riders',          1, m.Subways_Ridership,      m.Subways_Pct),
    ('Buses',             'Riders',          1, m.Buses_Ridership,        m.Buses_Pct),
    ('LIRR',              'Riders',          1, m.LIRR_Ridership,         m.LIRR_Pct),
    ('Metro-North',       'Riders',          1, m.MetroNorth_Ridership,   m.MetroNorth_Pct),
    ('Access-A-Ride',     'Scheduled trips', 0, m.AccessARide_Trips,      m.AccessARide_Pct),
    ('Bridges & Tunnels', 'Vehicles',        0, m.BridgesTunnels_Traffic, m.BridgesTunnels_Pct),
    ('Staten Island Rwy', 'Riders',          1, m.StatenIsland_Ridership, m.StatenIsland_Pct)
) AS v(Service, Unit, Counts_People, Volume, Pct);
GO

-- Long-format view validation: number of generated rows
SELECT COUNT(*) AS View_Rows
FROM dbo.vw_Ridership_Long;
GO

-- Item 6: Average recovery percentage by year
CREATE OR ALTER VIEW dbo.vw_Yearly_Recovery AS
SELECT
    Year,
    AVG(CAST(Subways_Pct AS DECIMAL(10,2))) AS AvgPct_Subways,
    AVG(CAST(Buses_Pct AS DECIMAL(10,2))) AS AvgPct_Buses,
    AVG(CAST(LIRR_Pct AS DECIMAL(10,2))) AS AvgPct_LIRR,
    AVG(CAST(MetroNorth_Pct AS DECIMAL(10,2))) AS AvgPct_MetroNorth,
    AVG(CAST(AccessARide_Pct AS DECIMAL(10,2))) AS AvgPct_AccessARide,
    AVG(CAST(BridgesTunnels_Pct AS DECIMAL(10,2))) AS AvgPct_BridgesTunnels,
    AVG(CAST(StatenIsland_Pct AS DECIMAL(10,2))) AS AvgPct_StatenIsland
FROM dbo.MTA_Cleaned_v2
GROUP BY Year;
GO

-- Item 7: Yearly profile by service - Working Days versus Off Days
CREATE OR ALTER VIEW dbo.vw_Yearly_Working_OffDay_Profile AS
SELECT
    Year,
    Service,
    Unit,
    AVG(CASE WHEN IsWeekend = 0 AND IsHoliday = 0
             THEN CAST(Volume AS DECIMAL(18,2)) END) AS AvgDailyVolume_WorkingDays,
    MIN(CASE WHEN IsWeekend = 0 AND IsHoliday = 0 THEN Volume END) AS MinDailyVolume_WorkingDays,
    MAX(CASE WHEN IsWeekend = 0 AND IsHoliday = 0 THEN Volume END) AS MaxDailyVolume_WorkingDays,
    AVG(CASE WHEN IsWeekend = 0 AND IsHoliday = 0
             THEN CAST(Pct AS DECIMAL(10,2)) END) AS AvgPct_WorkingDays,
    SUM(CASE WHEN IsWeekend = 0 AND IsHoliday = 0 THEN 1 ELSE 0 END) AS Working_Days,
    AVG(CASE WHEN IsWeekend = 1 OR IsHoliday = 1
             THEN CAST(Volume AS DECIMAL(18,2)) END) AS AvgDailyVolume_OffDays,
    MIN(CASE WHEN IsWeekend = 1 OR IsHoliday = 1 THEN Volume END) AS MinDailyVolume_OffDays,
    MAX(CASE WHEN IsWeekend = 1 OR IsHoliday = 1 THEN Volume END) AS MaxDailyVolume_OffDays,
    AVG(CASE WHEN IsWeekend = 1 OR IsHoliday = 1
             THEN CAST(Pct AS DECIMAL(10,2)) END) AS AvgPct_OffDays,
    SUM(CASE WHEN IsWeekend = 1 OR IsHoliday = 1 THEN 1 ELSE 0 END) AS Off_Days
FROM dbo.vw_Ridership_Long
GROUP BY Year, Service, Unit;
GO

-- Item 8: Monthly profile by service - Working Days versus Off Days
CREATE OR ALTER VIEW dbo.vw_Monthly_Working_OffDay_Profile AS
SELECT
    Year,
    Month,
    Month_Name,
    Service,
    Unit,
    AVG(CASE WHEN IsWeekend = 0 AND IsHoliday = 0
             THEN CAST(Volume AS DECIMAL(18,2)) END) AS AvgDailyVolume_WorkingDays,
    MIN(CASE WHEN IsWeekend = 0 AND IsHoliday = 0 THEN Volume END) AS MinDailyVolume_WorkingDays,
    MAX(CASE WHEN IsWeekend = 0 AND IsHoliday = 0 THEN Volume END) AS MaxDailyVolume_WorkingDays,
    AVG(CASE WHEN IsWeekend = 0 AND IsHoliday = 0
             THEN CAST(Pct AS DECIMAL(10,2)) END) AS AvgPct_WorkingDays,
    SUM(CASE WHEN IsWeekend = 0 AND IsHoliday = 0 THEN 1 ELSE 0 END) AS Working_Days,
    AVG(CASE WHEN IsWeekend = 1 OR IsHoliday = 1
             THEN CAST(Volume AS DECIMAL(18,2)) END) AS AvgDailyVolume_OffDays,
    MIN(CASE WHEN IsWeekend = 1 OR IsHoliday = 1 THEN Volume END) AS MinDailyVolume_OffDays,
    MAX(CASE WHEN IsWeekend = 1 OR IsHoliday = 1 THEN Volume END) AS MaxDailyVolume_OffDays,
    AVG(CASE WHEN IsWeekend = 1 OR IsHoliday = 1
             THEN CAST(Pct AS DECIMAL(10,2)) END) AS AvgPct_OffDays,
    SUM(CASE WHEN IsWeekend = 1 OR IsHoliday = 1 THEN 1 ELSE 0 END) AS Off_Days
FROM dbo.vw_Ridership_Long
GROUP BY Year, Month, Month_Name, Service, Unit;
GO

-- Item 9: Working Days versus Off Days recovery in 2024
CREATE OR ALTER VIEW dbo.vw_Working_OffDay_Recovery_2024 AS
SELECT
    Service,
    AVG(CASE WHEN IsWeekend = 0 AND IsHoliday = 0
             THEN CAST(Pct AS DECIMAL(10,2)) END) AS AvgPct_WorkingDays,
    AVG(CASE WHEN IsWeekend = 1 OR IsHoliday = 1
             THEN CAST(Pct AS DECIMAL(10,2)) END) AS AvgPct_OffDays,
    AVG(CASE WHEN IsWeekend = 1 OR IsHoliday = 1
             THEN CAST(Pct AS DECIMAL(10,2)) END)
      - AVG(CASE WHEN IsWeekend = 0 AND IsHoliday = 0
                 THEN CAST(Pct AS DECIMAL(10,2)) END) AS Gap_Points
FROM dbo.vw_Ridership_Long
WHERE Year = 2024
GROUP BY Service;
GO

-- Item 10: Average recovery percentage from 1 August 2024 onward
CREATE OR ALTER VIEW dbo.vw_Recovery_Since_Aug2024 AS
SELECT
    Service,
    AVG(CASE WHEN IsWeekend = 0 AND IsHoliday = 0
             THEN CAST(Pct AS DECIMAL(10,2)) END) AS AvgPct_WorkingDays,
    AVG(CASE WHEN IsWeekend = 1 OR IsHoliday = 1
             THEN CAST(Pct AS DECIMAL(10,2)) END) AS AvgPct_OffDays,
    AVG(CASE WHEN IsWeekend = 1 OR IsHoliday = 1
             THEN CAST(Pct AS DECIMAL(10,2)) END)
      - AVG(CASE WHEN IsWeekend = 0 AND IsHoliday = 0
                 THEN CAST(Pct AS DECIMAL(10,2)) END) AS Gap_Points
FROM dbo.vw_Ridership_Long
WHERE Date >= '2024-08-01'
GROUP BY Service;
GO

-- Item 11: First month each service reached 50%, 75%, and 90% recovery on Working Days
CREATE OR ALTER VIEW dbo.vw_Recovery_Milestones_WorkingDays AS
WITH monthly_working AS (
    SELECT
        Service,
        DATEFROMPARTS(Year, Month, 1) AS MonthStart,
        AVG(CAST(Pct AS DECIMAL(10,2))) AS AvgPct
    FROM dbo.vw_Ridership_Long
    WHERE IsWeekend = 0
      AND IsHoliday = 0
      AND Date >= '2020-06-08'
    GROUP BY Service, Year, Month
)
SELECT
    Service,
    MIN(CASE WHEN AvgPct >= 50 THEN MonthStart END) AS First_50,
    MIN(CASE WHEN AvgPct >= 75 THEN MonthStart END) AS First_75,
    MIN(CASE WHEN AvgPct >= 90 THEN MonthStart END) AS First_90
FROM monthly_working
GROUP BY Service;
GO

-- Item 12: First month each service reached 50%, 75%, and 90% recovery on Off Days
CREATE OR ALTER VIEW dbo.vw_Recovery_Milestones_OffDays AS
WITH monthly_off_days AS (
    SELECT
        Service,
        DATEFROMPARTS(Year, Month, 1) AS MonthStart,
        AVG(CAST(Pct AS DECIMAL(10,2))) AS AvgPct
    FROM dbo.vw_Ridership_Long
    WHERE (IsWeekend = 1 OR IsHoliday = 1)
      AND Date >= '2020-06-08'
    GROUP BY Service, Year, Month
)
SELECT
    Service,
    MIN(CASE WHEN AvgPct >= 50 THEN MonthStart END) AS First_50,
    MIN(CASE WHEN AvgPct >= 75 THEN MonthStart END) AS First_75,
    MIN(CASE WHEN AvgPct >= 90 THEN MonthStart END) AS First_90
FROM monthly_off_days
GROUP BY Service;
GO

-- Item 13: Actual trips, estimated normal trips, and the gap versus baseline
CREATE OR ALTER VIEW dbo.vw_Annual_Recovery_Gap AS
SELECT
    Year,
    SUM(CAST(Volume AS BIGINT)) AS Actual_Trips,
    SUM(Volume * 100.0 / Pct) AS Normal_Trips,
    SUM(Volume * 100.0 / Pct) - SUM(CAST(Volume AS BIGINT)) AS Missing_Trips,
    ROUND(100.0 * SUM(CAST(Volume AS BIGINT)) / SUM(Volume * 100.0 / Pct), 1) AS Recovered_Pct
FROM dbo.vw_Ridership_Long
WHERE Counts_People = 1
  AND Pct > 0
GROUP BY Year;
GO

-- Item 14: Share of total ridership by service and year
CREATE OR ALTER VIEW dbo.vw_Annual_Ridership_Share AS
WITH yearly AS (
    SELECT
        Year,
        Service,
        SUM(CAST(Volume AS BIGINT)) AS Riders
    FROM dbo.vw_Ridership_Long
    WHERE Counts_People = 1
    GROUP BY Year, Service
),
yearly_totals AS (
    SELECT
        Year,
        SUM(Riders) AS Total_Ridership
    FROM yearly
    GROUP BY Year
)
SELECT
    y.Year,
    y.Service,
    y.Riders,
    t.Total_Ridership,
    ROUND(100.0 * y.Riders / t.Total_Ridership, 1) AS Ridership_Share_Pct
FROM yearly AS y
INNER JOIN yearly_totals AS t
    ON y.Year = t.Year;
GO


