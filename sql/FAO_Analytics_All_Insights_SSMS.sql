-- =====================================================================
-- FAO Global Agricultural Analytics (1961 - 2024) - T-SQL for SSMS
-- Server: .\SQLEXPRESS | Database: FAO_Agriculture_DB
-- Covers all 6 Analytical Pillars & Core Business Questions
-- =====================================================================
USE FAO_Agriculture_DB;
GO

-- ---------------------------------------------------------------------
-- P1_Q1: Top 5 Global Producers for Wheat, Rice, Maize (2024)
-- ---------------------------------------------------------------------
WITH Ranked AS (
    SELECT 
        i.Item,
        a.Area,
        ROUND(SUM(f.Value), 0) AS Production_Tonnes,
        DENSE_RANK() OVER (PARTITION BY i.Item ORDER BY SUM(f.Value) DESC) AS Global_Rank
    FROM dbo.Fact_Production f
    JOIN dbo.Dim_Area a ON f.[Area Code] = a.[Area Code]
    JOIN dbo.Dim_Item i ON f.[Item Code] = i.[Item Code]
    JOIN dbo.Dim_Element e ON f.[Element Code] = e.[Element Code]
    WHERE e.Element = 'Production'
      AND f.[Year] = 2024
      AND i.Item IN ('Wheat', 'Rice', 'Maize (corn)')
      AND a.[Area Type] <> 'Region/Group'
      AND a.Area <> 'China'
    GROUP BY i.Item, a.Area
)
SELECT Item, Global_Rank, Area, Production_Tonnes
FROM Ranked
WHERE Global_Rank <= 5
ORDER BY Item, Global_Rank;
GO

-- ---------------------------------------------------------------------
-- P1_Q2: Egypt Production & Global Rank for Strategic Crops (2024)
-- ---------------------------------------------------------------------
WITH CountryProd AS (
    SELECT 
        i.Item,
        a.Area,
        SUM(f.Value) AS Production_Tonnes,
        DENSE_RANK() OVER (PARTITION BY i.Item ORDER BY SUM(f.Value) DESC) AS Global_Rank
    FROM dbo.Fact_Production f
    JOIN dbo.Dim_Area a ON f.[Area Code] = a.[Area Code]
    JOIN dbo.Dim_Item i ON f.[Item Code] = i.[Item Code]
    JOIN dbo.Dim_Element e ON f.[Element Code] = e.[Element Code]
    WHERE e.Element = 'Production'
      AND f.[Year] = 2024
      AND i.[Item Type] = 'Primary'
      AND a.[Area Type] <> 'Region/Group'
      AND a.Area <> 'China'
      AND f.Unit = 't'
    GROUP BY i.Item, a.Area
)
SELECT TOP 12 Item, ROUND(Production_Tonnes, 0) AS Egypt_Tonnes, Global_Rank
FROM CountryProd
WHERE Area = 'Egypt'
ORDER BY Production_Tonnes DESC;
GO

-- ---------------------------------------------------------------------
-- P1_Q3: Market Concentration - Top 5 Countries Share of World % (2024)
-- ---------------------------------------------------------------------
WITH CountryProd AS (
    SELECT 
        i.Item,
        a.Area,
        SUM(f.Value) AS Prod,
        DENSE_RANK() OVER (PARTITION BY i.Item ORDER BY SUM(f.Value) DESC) AS Rnk
    FROM dbo.Fact_Production f
    JOIN dbo.Dim_Area a ON f.[Area Code] = a.[Area Code]
    JOIN dbo.Dim_Item i ON f.[Item Code] = i.[Item Code]
    JOIN dbo.Dim_Element e ON f.[Element Code] = e.[Element Code]
    WHERE e.Element = 'Production'
      AND f.[Year] = 2024
      AND i.Item IN ('Wheat', 'Rice', 'Maize (corn)', 'Soya beans', 'Sugar cane', 'Potatoes')
      AND a.[Area Type] <> 'Region/Group'
      AND a.Area <> 'China'
    GROUP BY i.Item, a.Area
),
WorldProd AS (
    SELECT i.Item, SUM(f.Value) AS World_Tonnes
    FROM dbo.Fact_Production f
    JOIN dbo.Dim_Area a ON f.[Area Code] = a.[Area Code]
    JOIN dbo.Dim_Item i ON f.[Item Code] = i.[Item Code]
    JOIN dbo.Dim_Element e ON f.[Element Code] = e.[Element Code]
    WHERE e.Element = 'Production' AND f.[Year] = 2024 AND a.Area = 'World'
      AND i.Item IN ('Wheat', 'Rice', 'Maize (corn)', 'Soya beans', 'Sugar cane', 'Potatoes')
    GROUP BY i.Item
)
SELECT 
    c.Item,
    ROUND(SUM(CASE WHEN c.Rnk <= 5 THEN c.Prod ELSE 0 END), 0) AS Top5_Tonnes,
    ROUND(w.World_Tonnes, 0) AS World_Tonnes,
    ROUND(SUM(CASE WHEN c.Rnk <= 5 THEN c.Prod ELSE 0 END) * 100.0 / w.World_Tonnes, 2) AS Top5_Share_Pct
FROM CountryProd c
JOIN WorldProd w ON c.Item = w.Item
GROUP BY c.Item, w.World_Tonnes
ORDER BY Top5_Share_Pct DESC;
GO

-- ---------------------------------------------------------------------
-- P1_Q4: Top 10 Most Produced Primary Crops Globally (2024)
-- ---------------------------------------------------------------------
SELECT TOP 10
    i.Item,
    ROUND(SUM(f.Value) / 1000000.0, 2) AS World_Million_Tonnes
FROM dbo.Fact_Production f
JOIN dbo.Dim_Area a ON f.[Area Code] = a.[Area Code]
JOIN dbo.Dim_Item i ON f.[Item Code] = i.[Item Code]
JOIN dbo.Dim_Element e ON f.[Element Code] = e.[Element Code]
WHERE e.Element = 'Production'
  AND f.[Year] = 2024
  AND a.Area = 'World'
  AND i.[Item Type] = 'Primary'
  AND f.Unit = 't'
GROUP BY i.Item
ORDER BY World_Million_Tonnes DESC;
GO

-- ---------------------------------------------------------------------
-- P2_Q1: Global Wheat Production Multiplier (1961 vs 2024)
-- ---------------------------------------------------------------------
SELECT 
    ROUND(MAX(CASE WHEN f.[Year] = 1961 THEN f.Value END) / 1e6, 2) AS Wheat_1961_M_Tonnes,
    ROUND(MAX(CASE WHEN f.[Year] = 2024 THEN f.Value END) / 1e6, 2) AS Wheat_2024_M_Tonnes,
    ROUND(MAX(CASE WHEN f.[Year] = 2024 THEN f.Value END) / NULLIF(MAX(CASE WHEN f.[Year] = 1961 THEN f.Value END), 0), 2) AS Multiplier_X
FROM dbo.Fact_Production f
JOIN dbo.Dim_Area a ON f.[Area Code] = a.[Area Code]
JOIN dbo.Dim_Item i ON f.[Item Code] = i.[Item Code]
JOIN dbo.Dim_Element e ON f.[Element Code] = e.[Element Code]
WHERE a.Area = 'World' AND i.Item = 'Wheat' AND e.Element = 'Production' AND f.[Year] IN (1961, 2024);
GO

-- ---------------------------------------------------------------------
-- P2_Q2: Fastest Growing Primary Crops (1961 vs 2024, >1M Tonnes)
-- ---------------------------------------------------------------------
WITH CropBounds AS (
    SELECT 
        i.Item,
        MAX(CASE WHEN f.[Year] = 1961 THEN f.Value END) AS Prod_1961,
        MAX(CASE WHEN f.[Year] = 2024 THEN f.Value END) AS Prod_2024
    FROM dbo.Fact_Production f
    JOIN dbo.Dim_Area a ON f.[Area Code] = a.[Area Code]
    JOIN dbo.Dim_Item i ON f.[Item Code] = i.[Item Code]
    JOIN dbo.Dim_Element e ON f.[Element Code] = e.[Element Code]
    WHERE a.Area = 'World' AND e.Element = 'Production' AND i.[Item Type] = 'Primary' AND f.Unit = 't' AND f.[Year] IN (1961, 2024)
    GROUP BY i.Item
    HAVING MAX(CASE WHEN f.[Year] = 1961 THEN f.Value END) > 1000000
       AND MAX(CASE WHEN f.[Year] = 2024 THEN f.Value END) > 0
)
SELECT TOP 8
    Item,
    ROUND(Prod_1961 / 1e6, 2) AS M_Tonnes_1961,
    ROUND(Prod_2024 / 1e6, 2) AS M_Tonnes_2024,
    ROUND((Prod_2024 - Prod_1961) * 100.0 / Prod_1961, 1) AS Growth_Pct
FROM CropBounds
ORDER BY Growth_Pct DESC;
GO

-- ---------------------------------------------------------------------
-- P2_Q3: Agricultural Shocks - Sudden Wheat Collapses (YoY <= -40%)
-- ---------------------------------------------------------------------
WITH CountryYearly AS (
    SELECT 
        a.Area,
        f.[Year],
        f.Value AS Prod,
        LAG(f.Value) OVER (PARTITION BY a.Area ORDER BY f.[Year]) AS Prev_Prod
    FROM dbo.Fact_Production f
    JOIN dbo.Dim_Area a ON f.[Area Code] = a.[Area Code]
    JOIN dbo.Dim_Item i ON f.[Item Code] = i.[Item Code]
    JOIN dbo.Dim_Element e ON f.[Element Code] = e.[Element Code]
    WHERE i.Item = 'Wheat' AND e.Element = 'Production' AND a.[Area Type] = 'Country'
)
SELECT TOP 10
    Area,
    [Year],
    ROUND(Prev_Prod / 1e6, 2) AS Prev_M_Tonnes,
    ROUND(Prod / 1e6, 2) AS Curr_M_Tonnes,
    ROUND((Prod - Prev_Prod) * 100.0 / NULLIF(Prev_Prod, 0), 1) AS YoY_Change_Pct
FROM CountryYearly
WHERE Prev_Prod >= 2000000
  AND (Prod - Prev_Prod) * 1.0 / NULLIF(Prev_Prod, 0) <= -0.40
ORDER BY YoY_Change_Pct ASC;
GO

-- ---------------------------------------------------------------------
-- P2_Q4: Egypt vs Regional Peers Agricultural Growth (1961 vs 2024)
-- ---------------------------------------------------------------------
WITH RegProd AS (
    SELECT 
        a.Area,
        SUM(CASE WHEN f.[Year] = 1961 THEN f.Value ELSE 0 END) AS Prod_1961,
        SUM(CASE WHEN f.[Year] = 2024 THEN f.Value ELSE 0 END) AS Prod_2024
    FROM dbo.Fact_Production f
    JOIN dbo.Dim_Area a ON f.[Area Code] = a.[Area Code]
    JOIN dbo.Dim_Item i ON f.[Item Code] = i.[Item Code]
    JOIN dbo.Dim_Element e ON f.[Element Code] = e.[Element Code]
    WHERE e.Element = 'Production' AND i.[Item Type] = 'Primary' AND f.Unit = 't'
      AND a.Area IN ('Egypt', 'Morocco', 'Algeria', 'Saudi Arabia', N'Türkiye', 'Tunisia')
      AND f.[Year] IN (1961, 2024)
    GROUP BY a.Area
)
SELECT 
    Area,
    ROUND(Prod_1961 / 1e6, 2) AS M_Tonnes_1961,
    ROUND(Prod_2024 / 1e6, 2) AS M_Tonnes_2024,
    ROUND(Prod_2024 / NULLIF(Prod_1961, 0), 2) AS Growth_Multiplier_X
FROM RegProd
ORDER BY Growth_Multiplier_X DESC;
GO

-- ---------------------------------------------------------------------
-- P3_Q1: Production Driver Decomposition - World Area vs Yield (1961 vs 2024)
-- ---------------------------------------------------------------------
SELECT 
    i.Item,
    ROUND(MAX(CASE WHEN f.[Year]=1961 AND e.Element='Area harvested' THEN f.Value END)/1e6, 2) AS Area_1961_MHa,
    ROUND(MAX(CASE WHEN f.[Year]=2024 AND e.Element='Area harvested' THEN f.Value END)/1e6, 2) AS Area_2024_MHa,
    ROUND((MAX(CASE WHEN f.[Year]=2024 AND e.Element='Area harvested' THEN f.Value END) - MAX(CASE WHEN f.[Year]=1961 AND e.Element='Area harvested' THEN f.Value END))*100.0 / MAX(CASE WHEN f.[Year]=1961 AND e.Element='Area harvested' THEN f.Value END), 1) AS Area_Growth_Pct,
    ROUND(MAX(CASE WHEN f.[Year]=1961 AND e.Element='Yield' THEN f.Value END), 0) AS Yield_1961_KgHa,
    ROUND(MAX(CASE WHEN f.[Year]=2024 AND e.Element='Yield' THEN f.Value END), 0) AS Yield_2024_KgHa,
    ROUND((MAX(CASE WHEN f.[Year]=2024 AND e.Element='Yield' THEN f.Value END) - MAX(CASE WHEN f.[Year]=1961 AND e.Element='Yield' THEN f.Value END))*100.0 / MAX(CASE WHEN f.[Year]=1961 AND e.Element='Yield' THEN f.Value END), 1) AS Yield_Growth_Pct
FROM dbo.Fact_Production f
JOIN dbo.Dim_Area a ON f.[Area Code] = a.[Area Code]
JOIN dbo.Dim_Item i ON f.[Item Code] = i.[Item Code]
JOIN dbo.Dim_Element e ON f.[Element Code] = e.[Element Code]
WHERE a.Area = 'World' AND i.Item IN ('Wheat', 'Rice', 'Maize (corn)')
  AND e.Element IN ('Area harvested', 'Yield') AND f.[Year] IN (1961, 2024)
GROUP BY i.Item;
GO

-- ---------------------------------------------------------------------
-- P3_Q2: Wheat Yield Leaders & Egypt Standing (2024, >=100k Ha)
-- ---------------------------------------------------------------------
WITH WheatStats AS (
    SELECT 
        a.Area,
        MAX(CASE WHEN e.Element = 'Area harvested' THEN f.Value END) AS Area_Ha,
        MAX(CASE WHEN e.Element = 'Yield' THEN f.Value END) AS Yield_KgHa
    FROM dbo.Fact_Production f
    JOIN dbo.Dim_Area a ON f.[Area Code] = a.[Area Code]
    JOIN dbo.Dim_Item i ON f.[Item Code] = i.[Item Code]
    JOIN dbo.Dim_Element e ON f.[Element Code] = e.[Element Code]
    WHERE i.Item = 'Wheat' AND f.[Year] = 2024 AND a.[Area Type] = 'Country'
      AND e.Element IN ('Area harvested', 'Yield')
    GROUP BY a.Area
    HAVING MAX(CASE WHEN e.Element = 'Area harvested' THEN f.Value END) >= 100000
),
Ranked AS (
    SELECT Area, ROUND(Area_Ha/1e6, 2) AS M_Ha, ROUND(Yield_KgHa, 0) AS Yield_KgHa,
           DENSE_RANK() OVER (ORDER BY Yield_KgHa DESC) AS Yield_Rank
    FROM WheatStats
)
SELECT * FROM Ranked
WHERE Yield_Rank <= 8 OR Area = 'Egypt'
ORDER BY Yield_Rank;
GO

-- ---------------------------------------------------------------------
-- P3_Q3: Opportunity Quadrant - Large Area (>=2M Ha) & Low Yield (<3500 Kg/Ha)
-- ---------------------------------------------------------------------
SELECT 
    a.Area,
    ROUND(MAX(CASE WHEN e.Element = 'Area harvested' THEN f.Value END) / 1e6, 2) AS Area_M_Ha,
    ROUND(MAX(CASE WHEN e.Element = 'Yield' THEN f.Value END), 0) AS Yield_KgHa
FROM dbo.Fact_Production f
JOIN dbo.Dim_Area a ON f.[Area Code] = a.[Area Code]
JOIN dbo.Dim_Item i ON f.[Item Code] = i.[Item Code]
JOIN dbo.Dim_Element e ON f.[Element Code] = e.[Element Code]
WHERE i.Item = 'Wheat' AND f.[Year] = 2024 AND a.[Area Type] = 'Country'
  AND e.Element IN ('Area harvested', 'Yield')
GROUP BY a.Area
HAVING MAX(CASE WHEN e.Element = 'Area harvested' THEN f.Value END) >= 2000000
   AND MAX(CASE WHEN e.Element = 'Yield' THEN f.Value END) < 3500
ORDER BY Area_M_Ha DESC;
GO

-- ---------------------------------------------------------------------
-- P4_Q1: Regional Cattle Stock Evolution (1961 vs 2024)
-- ---------------------------------------------------------------------
SELECT 
    a.Area AS Region,
    ROUND(MAX(CASE WHEN f.[Year] = 1961 THEN f.Value END) / 1e6, 2) AS Cattle_1961_M,
    ROUND(MAX(CASE WHEN f.[Year] = 2024 THEN f.Value END) / 1e6, 2) AS Cattle_2024_M,
    ROUND((MAX(CASE WHEN f.[Year] = 2024 THEN f.Value END) - MAX(CASE WHEN f.[Year] = 1961 THEN f.Value END))*100.0 / MAX(CASE WHEN f.[Year] = 1961 THEN f.Value END), 1) AS Growth_Pct
FROM dbo.Fact_Production f
JOIN dbo.Dim_Area a ON f.[Area Code] = a.[Area Code]
JOIN dbo.Dim_Item i ON f.[Item Code] = i.[Item Code]
JOIN dbo.Dim_Element e ON f.[Element Code] = e.[Element Code]
WHERE i.Item = 'Cattle' AND e.Element = 'Stocks'
  AND a.Area IN ('Asia', 'Americas', 'Africa', 'Europe', 'Oceania', 'World')
  AND f.[Year] IN (1961, 2024)
GROUP BY a.Area
ORDER BY Cattle_2024_M DESC;
GO

-- ---------------------------------------------------------------------
-- P4_Q2: Bio-Productivity - Eggs & Carcass Weight (World vs Egypt vs USA, 2023)
-- ---------------------------------------------------------------------
SELECT 
    a.Area,
    i.Item,
    e.Element,
    f.Unit,
    ROUND(f.Value, 1) AS Productivity_Val
FROM dbo.Fact_Production f
JOIN dbo.Dim_Area a ON f.[Area Code] = a.[Area Code]
JOIN dbo.Dim_Item i ON f.[Item Code] = i.[Item Code]
JOIN dbo.Dim_Element e ON f.[Element Code] = e.[Element Code]
WHERE f.[Year] = 2023
  AND a.Area IN ('World', 'Egypt', 'United States of America')
  AND (
      (i.Item = 'Hen eggs in shell, fresh' AND e.Element = 'Yield')
      OR (i.Item = 'Meat of cattle with the bone, fresh or chilled' AND e.Element = 'Yield/Carcass Weight')
  )
ORDER BY i.Item, Productivity_Val DESC;
GO

-- ---------------------------------------------------------------------
-- P5_Q1: Continental Shift in Total Agricultural Production (1961 vs 2024)
-- ---------------------------------------------------------------------
WITH Reg AS (
    SELECT 
        a.Area AS Continent,
        SUM(CASE WHEN f.[Year] = 1961 THEN f.Value ELSE 0 END) AS Prod_1961,
        SUM(CASE WHEN f.[Year] = 2024 THEN f.Value ELSE 0 END) AS Prod_2024
    FROM dbo.Fact_Production f
    JOIN dbo.Dim_Area a ON f.[Area Code] = a.[Area Code]
    JOIN dbo.Dim_Item i ON f.[Item Code] = i.[Item Code]
    JOIN dbo.Dim_Element e ON f.[Element Code] = e.[Element Code]
    WHERE e.Element = 'Production' AND i.[Item Type] = 'Primary' AND f.Unit = 't'
      AND a.Area IN ('Asia', 'Americas', 'Europe', 'Africa', 'Oceania')
      AND f.[Year] IN (1961, 2024)
    GROUP BY a.Area
),
Tot AS (
    SELECT SUM(Prod_1961) AS T61, SUM(Prod_2024) AS T24 FROM Reg
)
SELECT 
    r.Continent,
    ROUND(r.Prod_1961 * 100.0 / t.T61, 1) AS Share_1961_Pct,
    ROUND(r.Prod_2024 * 100.0 / t.T24, 1) AS Share_2024_Pct,
    ROUND((r.Prod_2024 * 100.0 / t.T24) - (r.Prod_1961 * 100.0 / t.T61), 1) AS Shift_Pts
FROM Reg r CROSS JOIN Tot t
ORDER BY Share_2024_Pct DESC;
GO

-- ---------------------------------------------------------------------
-- P5_Q2: Economic Blocs Yield Gap - EU (27) vs LDCs (2024)
-- ---------------------------------------------------------------------
SELECT 
    a.Area AS Economic_Bloc,
    i.Item,
    ROUND(f.Value, 0) AS Yield_KgHa
FROM dbo.Fact_Production f
JOIN dbo.Dim_Area a ON f.[Area Code] = a.[Area Code]
JOIN dbo.Dim_Item i ON f.[Item Code] = i.[Item Code]
JOIN dbo.Dim_Element e ON f.[Element Code] = e.[Element Code]
WHERE f.[Year] = 2024 AND e.Element = 'Yield'
  AND a.Area IN ('European Union (27)', 'Least Developed Countries (LDCs)')
  AND i.Item IN ('Wheat', 'Maize (corn)', 'Rice', 'Potatoes')
ORDER BY i.Item, Yield_KgHa DESC;
GO

-- ---------------------------------------------------------------------
-- P5_Q3: Small Island Developing States (SIDS) Top Commodities (2024)
-- ---------------------------------------------------------------------
SELECT TOP 6
    i.Item,
    ROUND(SUM(f.Value) / 1e6, 2) AS SIDS_Million_Tonnes
FROM dbo.Fact_Production f
JOIN dbo.Dim_Area a ON f.[Area Code] = a.[Area Code]
JOIN dbo.Dim_Item i ON f.[Item Code] = i.[Item Code]
JOIN dbo.Dim_Element e ON f.[Element Code] = e.[Element Code]
WHERE a.Area = 'Small Island Developing States (SIDS)'
  AND f.[Year] = 2024 AND e.Element = 'Production' AND i.[Item Type] = 'Primary' AND f.Unit = 't'
GROUP BY i.Item
ORDER BY SIDS_Million_Tonnes DESC;
GO

-- ---------------------------------------------------------------------
-- P6_Q1: Data Governance - Decades Reliability Evolution (Official %)
-- ---------------------------------------------------------------------
SELECT 
    dy.Decade,
    COUNT(*) AS Total_Records,
    SUM(CASE WHEN df.Flag = 'A' THEN 1 ELSE 0 END) AS Official_Records,
    ROUND(SUM(CASE WHEN df.Flag = 'A' THEN 1.0 ELSE 0 END) * 100.0 / COUNT(*), 2) AS Official_Pct,
    ROUND(SUM(CASE WHEN df.Flag IN ('E', 'I') THEN 1.0 ELSE 0 END) * 100.0 / COUNT(*), 2) AS Estimated_Imputed_Pct
FROM dbo.Fact_Production f
JOIN dbo.Dim_Flag df ON f.Flag = df.Flag
JOIN dbo.Dim_Year dy ON f.[Year] = dy.[Year]
GROUP BY dy.Decade
ORDER BY dy.Decade;
GO

-- ---------------------------------------------------------------------
-- P6_Q2: Countries Most Dependent on Estimated/Imputed Data (2015-2024)
-- ---------------------------------------------------------------------
SELECT TOP 8
    a.Area,
    COUNT(*) AS Total_Records,
    ROUND(SUM(CASE WHEN f.Flag = 'A' THEN 1.0 ELSE 0 END) * 100.0 / COUNT(*), 1) AS Official_Pct,
    ROUND(SUM(CASE WHEN f.Flag IN ('E', 'I') THEN 1.0 ELSE 0 END) * 100.0 / COUNT(*), 1) AS Estimated_Imputed_Pct
FROM dbo.Fact_Production f
JOIN dbo.Dim_Area a ON f.[Area Code] = a.[Area Code]
WHERE f.[Year] >= 2015 AND a.[Area Type] = 'Country'
GROUP BY a.Area
HAVING COUNT(*) >= 500
ORDER BY Estimated_Imputed_Pct DESC;
GO
