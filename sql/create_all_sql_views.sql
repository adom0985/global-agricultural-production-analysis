USE FAO_Agriculture_DB;
GO

-- =====================================================================
-- 1. P1: Global Producers & Market Share by Crop and Year
-- =====================================================================
CREATE OR ALTER VIEW dbo.vw_P1_Global_Producers AS
WITH CountryProd AS (
    SELECT 
        f.[Year],
        i.Item,
        i.[Item Type],
        a.Area,
        a.[Area Type],
        SUM(f.Value) AS Production_Tonnes
    FROM dbo.Fact_Production f
    JOIN dbo.Dim_Area a ON f.[Area Code] = a.[Area Code]
    JOIN dbo.Dim_Item i ON f.[Item Code] = i.[Item Code]
    JOIN dbo.Dim_Element e ON f.[Element Code] = e.[Element Code]
    WHERE e.Element = 'Production'
      AND f.Unit = 't'
      AND a.[Area Type] <> 'Region/Group'
      AND a.Area <> 'China'
    GROUP BY f.[Year], i.Item, i.[Item Type], a.Area, a.[Area Type]
),
WorldProd AS (
    SELECT f.[Year], i.Item, SUM(f.Value) AS World_Tonnes
    FROM dbo.Fact_Production f
    JOIN dbo.Dim_Area a ON f.[Area Code] = a.[Area Code]
    JOIN dbo.Dim_Item i ON f.[Item Code] = i.[Item Code]
    JOIN dbo.Dim_Element e ON f.[Element Code] = e.[Element Code]
    WHERE e.Element = 'Production' AND f.Unit = 't' AND a.Area = 'World'
    GROUP BY f.[Year], i.Item
)
SELECT 
    c.[Year],
    c.Item,
    c.[Item Type],
    c.Area,
    c.Production_Tonnes,
    w.World_Tonnes,
    ROUND(c.Production_Tonnes * 100.0 / NULLIF(w.World_Tonnes, 0), 2) AS Share_Of_World_Pct,
    DENSE_RANK() OVER (PARTITION BY c.[Year], c.Item ORDER BY c.Production_Tonnes DESC) AS Global_Rank
FROM CountryProd c
LEFT JOIN WorldProd w ON c.[Year] = w.[Year] AND c.Item = w.Item;
GO

-- =====================================================================
-- 2. P1: Egypt Production & Global Ranking Summary (All Years)
-- =====================================================================
CREATE OR ALTER VIEW dbo.vw_P1_Egypt_Rankings AS
SELECT 
    [Year],
    Item,
    [Item Type],
    Production_Tonnes AS Egypt_Tonnes,
    World_Tonnes,
    Share_Of_World_Pct,
    Global_Rank
FROM dbo.vw_P1_Global_Producers
WHERE Area = 'Egypt';
GO

-- =====================================================================
-- 3. P1: Market Concentration (Top 5 Countries Share % - CR5)
-- =====================================================================
CREATE OR ALTER VIEW dbo.vw_P1_Market_Concentration_CR5 AS
SELECT 
    [Year],
    Item,
    [Item Type],
    SUM(CASE WHEN Global_Rank <= 5 THEN Production_Tonnes ELSE 0 END) AS Top5_Tonnes,
    MAX(World_Tonnes) AS World_Tonnes,
    ROUND(SUM(CASE WHEN Global_Rank <= 5 THEN Production_Tonnes ELSE 0 END) * 100.0 / NULLIF(MAX(World_Tonnes), 0), 2) AS Top5_Share_CR5_Pct
FROM dbo.vw_P1_Global_Producers
GROUP BY [Year], Item, [Item Type];
GO

-- =====================================================================
-- 4. P2: Historical Crop Growth (1961 vs 2024 Multiplier & Growth %)
-- =====================================================================
CREATE OR ALTER VIEW dbo.vw_P2_Historical_Crop_Growth_1961_2024 AS
WITH CropBounds AS (
    SELECT 
        i.Item,
        i.[Item Type],
        MAX(CASE WHEN f.[Year] = 1961 THEN f.Value END) AS Prod_1961,
        MAX(CASE WHEN f.[Year] = 2024 THEN f.Value END) AS Prod_2024
    FROM dbo.Fact_Production f
    JOIN dbo.Dim_Area a ON f.[Area Code] = a.[Area Code]
    JOIN dbo.Dim_Item i ON f.[Item Code] = i.[Item Code]
    JOIN dbo.Dim_Element e ON f.[Element Code] = e.[Element Code]
    WHERE a.Area = 'World' AND e.Element = 'Production' AND f.Unit = 't' AND f.[Year] IN (1961, 2024)
    GROUP BY i.Item, i.[Item Type]
)
SELECT 
    Item,
    [Item Type],
    Prod_1961,
    Prod_2024,
    ROUND(Prod_2024 / NULLIF(Prod_1961, 0), 2) AS Growth_Multiplier_X,
    ROUND((Prod_2024 - Prod_1961) * 100.0 / NULLIF(Prod_1961, 0), 2) AS Growth_Pct
FROM CropBounds
WHERE Prod_1961 > 0 AND Prod_2024 > 0;
GO

-- =====================================================================
-- 5. P2: Agricultural Shocks & YoY Fluctuations (Country Level)
-- =====================================================================
CREATE OR ALTER VIEW dbo.vw_P2_Agricultural_Shocks_YoY AS
WITH Yearly AS (
    SELECT 
        a.Area,
        i.Item,
        f.[Year],
        f.Value AS Production_Tonnes,
        LAG(f.Value) OVER (PARTITION BY a.Area, i.Item ORDER BY f.[Year]) AS Prev_Year_Tonnes
    FROM dbo.Fact_Production f
    JOIN dbo.Dim_Area a ON f.[Area Code] = a.[Area Code]
    JOIN dbo.Dim_Item i ON f.[Item Code] = i.[Item Code]
    JOIN dbo.Dim_Element e ON f.[Element Code] = e.[Element Code]
    WHERE e.Element = 'Production' AND f.Unit = 't'
      AND a.[Area Type] = 'Country' AND i.[Item Type] = 'Primary'
)
SELECT 
    Area,
    Item,
    [Year],
    Prev_Year_Tonnes,
    Production_Tonnes,
    ROUND((Production_Tonnes - Prev_Year_Tonnes) * 100.0 / NULLIF(Prev_Year_Tonnes, 0), 2) AS YoY_Change_Pct,
    CASE 
        WHEN Prev_Year_Tonnes >= 1000000 AND (Production_Tonnes - Prev_Year_Tonnes) * 1.0 / NULLIF(Prev_Year_Tonnes, 0) <= -0.35 THEN 'Severe Collapse'
        WHEN Prev_Year_Tonnes >= 1000000 AND (Production_Tonnes - Prev_Year_Tonnes) * 1.0 / NULLIF(Prev_Year_Tonnes, 0) >= 0.50 THEN 'Major Boom'
        ELSE 'Normal'
    END AS Shock_Category
FROM Yearly
WHERE Prev_Year_Tonnes IS NOT NULL;
GO

-- =====================================================================
-- 6. P2: Egypt vs Regional Peers Agricultural Growth
-- =====================================================================
CREATE OR ALTER VIEW dbo.vw_P2_Egypt_vs_Regional_Peers AS
SELECT 
    a.Area,
    f.[Year],
    SUM(f.Value) AS Total_Primary_Tonnes
FROM dbo.Fact_Production f
JOIN dbo.Dim_Area a ON f.[Area Code] = a.[Area Code]
JOIN dbo.Dim_Item i ON f.[Item Code] = i.[Item Code]
JOIN dbo.Dim_Element e ON f.[Element Code] = e.[Element Code]
WHERE e.Element = 'Production' AND i.[Item Type] = 'Primary' AND f.Unit = 't'
  AND a.Area IN ('Egypt', 'Morocco', 'Algeria', 'Saudi Arabia', N'Türkiye', 'Tunisia')
GROUP BY a.Area, f.[Year];
GO

-- =====================================================================
-- 7. P3: Yield vs Harvested Area (Land vs Tech Drivers)
-- =====================================================================
CREATE OR ALTER VIEW dbo.vw_P3_Yield_vs_Area AS
SELECT 
    a.Area,
    a.[Area Type],
    i.Item,
    f.[Year],
    MAX(CASE WHEN e.Element = 'Production' AND f.Unit = 't' THEN f.Value END) AS Production_Tonnes,
    MAX(CASE WHEN e.Element = 'Area harvested' THEN f.Value END) AS Area_Harvested_Ha,
    MAX(CASE WHEN e.Element = 'Yield' AND f.Unit = 'kg/ha' THEN f.Value END) AS Yield_Kg_Per_Ha
FROM dbo.Fact_Production f
JOIN dbo.Dim_Area a ON f.[Area Code] = a.[Area Code]
JOIN dbo.Dim_Item i ON f.[Item Code] = i.[Item Code]
JOIN dbo.Dim_Element e ON f.[Element Code] = e.[Element Code]
WHERE e.Element IN ('Production', 'Area harvested', 'Yield')
  AND i.[Item Type] = 'Primary'
GROUP BY a.Area, a.[Area Type], i.Item, f.[Year];
GO

-- =====================================================================
-- 8. P3: Opportunity Quadrant (2024 Large Area vs Low Yield)
-- =====================================================================
CREATE OR ALTER VIEW dbo.vw_P3_Opportunity_Quadrant_2024 AS
WITH WorldYield AS (
    SELECT Item, Yield_Kg_Per_Ha AS World_Avg_Yield
    FROM dbo.vw_P3_Yield_vs_Area
    WHERE [Year] = 2024 AND Area = 'World'
)
SELECT 
    y.Area,
    y.Item,
    y.Area_Harvested_Ha,
    y.Yield_Kg_Per_Ha,
    w.World_Avg_Yield,
    ROUND((y.Yield_Kg_Per_Ha - w.World_Avg_Yield) * 100.0 / NULLIF(w.World_Avg_Yield, 0), 2) AS Yield_Gap_vs_World_Pct
FROM dbo.vw_P3_Yield_vs_Area y
JOIN WorldYield w ON y.Item = w.Item
WHERE y.[Year] = 2024
  AND y.[Area Type] = 'Country'
  AND y.Area_Harvested_Ha >= 500000
  AND y.Yield_Kg_Per_Ha > 0;
GO

-- =====================================================================
-- 9. P4: Livestock Stocks & Bio-Productivity
-- =====================================================================
CREATE OR ALTER VIEW dbo.vw_P4_Livestock_Bio_Productivity AS
SELECT 
    a.Area,
    a.[Area Type],
    i.Item,
    e.Element,
    f.[Year],
    f.Unit,
    f.Value
FROM dbo.Fact_Production f
JOIN dbo.Dim_Area a ON f.[Area Code] = a.[Area Code]
JOIN dbo.Dim_Item i ON f.[Item Code] = i.[Item Code]
JOIN dbo.Dim_Element e ON f.[Element Code] = e.[Element Code]
WHERE e.Element IN ('Stocks', 'Producing Animals/Slaughtered', 'Milk Animals', 'Laying', 'Yield', 'Yield/Carcass Weight')
  AND (
      i.Item IN ('Cattle', 'Sheep', 'Goats', 'Chickens', 'Raw milk of cattle', 'Hen eggs in shell, fresh')
      OR e.Element = 'Yield/Carcass Weight'
  );
GO

-- =====================================================================
-- 10. P5: Continental Shares & Economic Blocs Comparison
-- =====================================================================
CREATE OR ALTER VIEW dbo.vw_P5_Regional_and_Blocs AS
SELECT 
    a.Area AS Region_Or_Bloc,
    i.Item,
    i.[Item Type],
    e.Element,
    f.[Year],
    f.Unit,
    f.Value
FROM dbo.Fact_Production f
JOIN dbo.Dim_Area a ON f.[Area Code] = a.[Area Code]
JOIN dbo.Dim_Item i ON f.[Item Code] = i.[Item Code]
JOIN dbo.Dim_Element e ON f.[Element Code] = e.[Element Code]
WHERE a.Area IN (
    'World', 'Asia', 'Americas', 'Europe', 'Africa', 'Oceania',
    'European Union (27)', 'Least Developed Countries (LDCs)', 'Small Island Developing States (SIDS)'
)
  AND e.Element IN ('Production', 'Area harvested', 'Yield');
GO

-- =====================================================================
-- 11. P6: Data Governance & Flag Quality Analytics
-- =====================================================================
CREATE OR ALTER VIEW dbo.vw_P6_Data_Governance_Quality AS
SELECT 
    dy.Decade,
    f.[Year],
    a.Area,
    a.[Area Type],
    df.Flag,
    df.Description AS Flag_Description,
    COUNT(*) AS Records_Count
FROM dbo.Fact_Production f
JOIN dbo.Dim_Area a ON f.[Area Code] = a.[Area Code]
JOIN dbo.Dim_Flag df ON f.Flag = df.Flag
JOIN dbo.Dim_Year dy ON f.[Year] = dy.[Year]
GROUP BY dy.Decade, f.[Year], a.Area, a.[Area Type], df.Flag, df.Description;
GO
