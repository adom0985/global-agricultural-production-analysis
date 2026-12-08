-- FAO Agricultural Analytics (1961 - 2024)
-- Standalone SQL Queries for SSMS (SQL Server)
-- Database: FAO_Agriculture_DB
-- Tables used: Fact_Production, Dim_Area, Dim_Item, Dim_Element, Dim_Flag
-- Note: You can highlight and run any query on its own.

USE FAO_Agriculture_DB;


-- ============================================================
-- PILLAR 1: Who Produces What? (Market Share & Concentration)
-- ============================================================

-- 1.1 Top 10 producing countries for Wheat, Rice, and Maize in 2024
SELECT Item, global_rank, Area, total_production_tons
FROM (
    SELECT
        i.Item,
        a.Area,
        SUM(f.Value) AS total_production_tons,
        ROW_NUMBER() OVER (PARTITION BY i.Item ORDER BY SUM(f.Value) DESC) AS global_rank
    FROM Fact_Production f
    INNER JOIN Dim_Area a ON f.[Area Code] = a.[Area Code]
    INNER JOIN Dim_Item i ON f.[Item Code] = i.[Item Code]
    INNER JOIN Dim_Element e ON f.[Element Code] = e.[Element Code]
    WHERE e.Element = 'Production'
      AND f.[Year] = 2024
      AND i.Item IN ('Wheat', 'Rice', 'Maize (corn)')
      AND a.[Area Type] <> 'Region/Group'
      AND a.Area <> 'China'
      AND f.Value IS NOT NULL
    GROUP BY i.Item, a.Area
) AS ranked_countries
WHERE global_rank <= 10
ORDER BY Item, global_rank;


-- 1.2 Egypt's production and global rank for each individual crop in 2024
SELECT Item, egypt_production_tons, global_rank
FROM (
    SELECT
        i.Item,
        a.Area,
        SUM(f.Value) AS egypt_production_tons,
        ROW_NUMBER() OVER (PARTITION BY i.Item ORDER BY SUM(f.Value) DESC) AS global_rank
    FROM Fact_Production f
    INNER JOIN Dim_Area a ON f.[Area Code] = a.[Area Code]
    INNER JOIN Dim_Item i ON f.[Item Code] = i.[Item Code]
    INNER JOIN Dim_Element e ON f.[Element Code] = e.[Element Code]
    WHERE e.Element = 'Production'
      AND f.[Year] = 2024
      AND f.Unit = 't'
      AND i.[Item Type] = 'Primary'
      AND i.[CPC Code] IS NOT NULL
      AND i.[CPC Code] NOT LIKE 'F%'
      AND a.[Area Type] <> 'Region/Group'
      AND a.Area <> 'China'
      AND f.Value > 0
    GROUP BY i.Item, a.Area
) AS country_ranks
WHERE Area = 'Egypt'
ORDER BY egypt_production_tons DESC;


-- 1.3 Production concentration (Pareto): Top 5 countries % share of world production (2024)
SELECT
    t5.Item,
    t5.top5_tons,
    w.world_tons,
    (t5.top5_tons * 100.0 / w.world_tons) AS top5_share_pct
FROM (
    SELECT
        Item,
        SUM(country_tons) AS top5_tons
    FROM (
        SELECT
            i.Item,
            a.Area,
            SUM(f.Value) AS country_tons,
            ROW_NUMBER() OVER (PARTITION BY i.Item ORDER BY SUM(f.Value) DESC) AS rn
        FROM Fact_Production f
        INNER JOIN Dim_Area a ON f.[Area Code] = a.[Area Code]
        INNER JOIN Dim_Item i ON f.[Item Code] = i.[Item Code]
        INNER JOIN Dim_Element e ON f.[Element Code] = e.[Element Code]
        WHERE e.Element = 'Production'
          AND f.[Year] = 2024
          AND i.Item IN ('Wheat', 'Rice', 'Maize (corn)', 'Soya beans', 'Sugar cane', 'Potatoes')
          AND a.[Area Type] <> 'Region/Group'
          AND a.Area <> 'China'
          AND f.Value > 0
        GROUP BY i.Item, a.Area
    ) AS ranked
    WHERE rn <= 5
    GROUP BY Item
) AS t5
INNER JOIN (
    SELECT
        i.Item,
        SUM(f.Value) AS world_tons
    FROM Fact_Production f
    INNER JOIN Dim_Area a ON f.[Area Code] = a.[Area Code]
    INNER JOIN Dim_Item i ON f.[Item Code] = i.[Item Code]
    INNER JOIN Dim_Element e ON f.[Element Code] = e.[Element Code]
    WHERE e.Element = 'Production'
      AND f.[Year] = 2024
      AND a.Area = 'World'
      AND i.Item IN ('Wheat', 'Rice', 'Maize (corn)', 'Soya beans', 'Sugar cane', 'Potatoes')
      AND f.Value > 0
    GROUP BY i.Item
) AS w ON t5.Item = w.Item
ORDER BY top5_share_pct DESC;


-- 1.4 Top 15 most produced individual crops globally by volume in metric tons (2024)
SELECT TOP 15
    i.Item,
    SUM(f.Value) AS world_production_tons
FROM Fact_Production f
INNER JOIN Dim_Area a ON f.[Area Code] = a.[Area Code]
INNER JOIN Dim_Item i ON f.[Item Code] = i.[Item Code]
INNER JOIN Dim_Element e ON f.[Element Code] = e.[Element Code]
WHERE e.Element = 'Production'
  AND f.[Year] = 2024
  AND a.Area = 'World'
  AND i.[Item Type] = 'Primary'
  AND i.[CPC Code] IS NOT NULL
  AND i.[CPC Code] NOT LIKE 'F%'
  AND f.Unit = 't'
  AND f.Value IS NOT NULL
GROUP BY i.Item
ORDER BY world_production_tons DESC;


-- ============================================================
-- PILLAR 2: Temporal Evolution & Historical Dynamics
-- ============================================================

-- 2.1 Global Wheat Multiplier: How many times did world wheat production grow from 1961 to 2024?
SELECT
    wheat_1961_tons,
    wheat_2024_tons,
    (wheat_2024_tons / wheat_1961_tons) AS times_multiplied,
    ((wheat_2024_tons - wheat_1961_tons) * 100.0 / wheat_1961_tons) AS growth_pct
FROM (
    SELECT
        SUM(CASE WHEN f.[Year] = 1961 THEN f.Value ELSE 0 END) AS wheat_1961_tons,
        SUM(CASE WHEN f.[Year] = 2024 THEN f.Value ELSE 0 END) AS wheat_2024_tons
    FROM Fact_Production f
    INNER JOIN Dim_Area a ON f.[Area Code] = a.[Area Code]
    INNER JOIN Dim_Item i ON f.[Item Code] = i.[Item Code]
    INNER JOIN Dim_Element e ON f.[Element Code] = e.[Element Code]
    WHERE a.Area = 'World'
      AND i.Item = 'Wheat'
      AND e.Element = 'Production'
      AND f.[Year] IN (1961, 2024)
) AS wheat_summary
WHERE wheat_1961_tons > 0;


-- 2.2a Fastest-growing crops globally (1961 vs 2024, minimum 100k tons in 1961)
SELECT TOP 10
    p61.Item,
    p61.prod_1961,
    p24.prod_2024,
    ((p24.prod_2024 - p61.prod_1961) * 100.0 / p61.prod_1961) AS growth_pct
FROM (
    SELECT i.Item, SUM(f.Value) AS prod_1961
    FROM Fact_Production f
    INNER JOIN Dim_Area a ON f.[Area Code] = a.[Area Code]
    INNER JOIN Dim_Item i ON f.[Item Code] = i.[Item Code]
    INNER JOIN Dim_Element e ON f.[Element Code] = e.[Element Code]
    WHERE a.Area = 'World'
      AND e.Element = 'Production'
      AND f.Unit = 't'
      AND i.[Item Type] = 'Primary'
      AND i.[CPC Code] IS NOT NULL
      AND i.[CPC Code] NOT LIKE 'F%'
      AND f.[Year] = 1961
    GROUP BY i.Item
    HAVING SUM(f.Value) >= 100000
) AS p61
INNER JOIN (
    SELECT i.Item, SUM(f.Value) AS prod_2024
    FROM Fact_Production f
    INNER JOIN Dim_Area a ON f.[Area Code] = a.[Area Code]
    INNER JOIN Dim_Item i ON f.[Item Code] = i.[Item Code]
    INNER JOIN Dim_Element e ON f.[Element Code] = e.[Element Code]
    WHERE a.Area = 'World'
      AND e.Element = 'Production'
      AND f.Unit = 't'
      AND i.[Item Type] = 'Primary'
      AND i.[CPC Code] IS NOT NULL
      AND i.[CPC Code] NOT LIKE 'F%'
      AND f.[Year] = 2024
    GROUP BY i.Item
) AS p24 ON p61.Item = p24.Item
ORDER BY growth_pct DESC;


-- 2.2b Declining or stagnant crops globally (1961 vs 2024)
SELECT TOP 10
    p61.Item,
    p61.prod_1961,
    p24.prod_2024,
    ((p24.prod_2024 - p61.prod_1961) * 100.0 / p61.prod_1961) AS growth_pct,
    CASE
        WHEN p24.prod_2024 < p61.prod_1961 THEN 'Declining'
        ELSE 'Slow / Stagnant'
    END AS trend_status
FROM (
    SELECT i.Item, SUM(f.Value) AS prod_1961
    FROM Fact_Production f
    INNER JOIN Dim_Area a ON f.[Area Code] = a.[Area Code]
    INNER JOIN Dim_Item i ON f.[Item Code] = i.[Item Code]
    INNER JOIN Dim_Element e ON f.[Element Code] = e.[Element Code]
    WHERE a.Area = 'World'
      AND e.Element = 'Production'
      AND f.Unit = 't'
      AND i.[Item Type] = 'Primary'
      AND i.[CPC Code] IS NOT NULL
      AND i.[CPC Code] NOT LIKE 'F%'
      AND f.[Year] = 1961
    GROUP BY i.Item
    HAVING SUM(f.Value) >= 100000
) AS p61
INNER JOIN (
    SELECT i.Item, SUM(f.Value) AS prod_2024
    FROM Fact_Production f
    INNER JOIN Dim_Area a ON f.[Area Code] = a.[Area Code]
    INNER JOIN Dim_Item i ON f.[Item Code] = i.[Item Code]
    INNER JOIN Dim_Element e ON f.[Element Code] = e.[Element Code]
    WHERE a.Area = 'World'
      AND e.Element = 'Production'
      AND f.Unit = 't'
      AND i.[Item Type] = 'Primary'
      AND i.[CPC Code] IS NOT NULL
      AND i.[CPC Code] NOT LIKE 'F%'
      AND f.[Year] = 2024
    GROUP BY i.Item
) AS p24 ON p61.Item = p24.Item
ORDER BY growth_pct ASC;


-- 2.3 Shocks & sudden fluctuations: Major year-over-year spikes or collapses in Wheat production
-- Uses a Self Join comparing each year (curr) with the previous year (prev)
SELECT TOP 25
    a.Area,
    curr.[Year] AS shock_year,
    prev.Value AS prev_year_tons,
    curr.Value AS current_year_tons,
    ((curr.Value - prev.Value) * 100.0 / prev.Value) AS yoy_change_pct,
    CASE
        WHEN curr.Value > prev.Value THEN 'Sudden Spike'
        ELSE 'Sudden Collapse'
    END AS shock_type
FROM Fact_Production curr
INNER JOIN Fact_Production prev
    ON curr.[Area Code] = prev.[Area Code]
   AND curr.[Item Code] = prev.[Item Code]
   AND curr.[Element Code] = prev.[Element Code]
   AND curr.[Year] = prev.[Year] + 1
INNER JOIN Dim_Area a ON curr.[Area Code] = a.[Area Code]
INNER JOIN Dim_Item i ON curr.[Item Code] = i.[Item Code]
INNER JOIN Dim_Element e ON curr.[Element Code] = e.[Element Code]
WHERE i.Item = 'Wheat'
  AND e.Element = 'Production'
  AND a.[Area Type] <> 'Region/Group'
  AND a.Area <> 'China'
  AND prev.Value >= 1000000
  AND curr.Value > 0
  AND (
      ((curr.Value - prev.Value) * 100.0 / prev.Value) <= -40
      OR ((curr.Value - prev.Value) * 100.0 / prev.Value) >= 80
  )
ORDER BY yoy_change_pct ASC;


-- 2.4 Egypt vs. Regional Peers: Who grew total agricultural production faster (1961 vs 2024)?
SELECT
    p61.Area,
    p61.prod_1961_tons,
    p24.prod_2024_tons,
    ((p24.prod_2024_tons - p61.prod_1961_tons) * 100.0 / p61.prod_1961_tons) AS growth_pct
FROM (
    SELECT a.Area, SUM(f.Value) AS prod_1961_tons
    FROM Fact_Production f
    INNER JOIN Dim_Area a ON f.[Area Code] = a.[Area Code]
    INNER JOIN Dim_Item i ON f.[Item Code] = i.[Item Code]
    INNER JOIN Dim_Element e ON f.[Element Code] = e.[Element Code]
    WHERE e.Element = 'Production'
      AND f.Unit = 't'
      AND i.[Item Type] = 'Primary'
      AND i.[CPC Code] IS NOT NULL
      AND i.[CPC Code] NOT LIKE 'F%'
      AND f.[Year] = 1961
      AND a.Area IN (
          'Egypt', 'Morocco', 'Algeria', 'Tunisia', 'Saudi Arabia',
          'Iraq', 'Jordan', 'Libya', 'Syrian Arab Republic', 'Lebanon', 'Yemen'
      )
    GROUP BY a.Area
    HAVING SUM(f.Value) > 0
) AS p61
INNER JOIN (
    SELECT a.Area, SUM(f.Value) AS prod_2024_tons
    FROM Fact_Production f
    INNER JOIN Dim_Area a ON f.[Area Code] = a.[Area Code]
    INNER JOIN Dim_Item i ON f.[Item Code] = i.[Item Code]
    INNER JOIN Dim_Element e ON f.[Element Code] = e.[Element Code]
    WHERE e.Element = 'Production'
      AND f.Unit = 't'
      AND i.[Item Type] = 'Primary'
      AND i.[CPC Code] IS NOT NULL
      AND i.[CPC Code] NOT LIKE 'F%'
      AND f.[Year] = 2024
      AND a.Area IN (
          'Egypt', 'Morocco', 'Algeria', 'Tunisia', 'Saudi Arabia',
          'Iraq', 'Jordan', 'Libya', 'Syrian Arab Republic', 'Lebanon', 'Yemen'
      )
    GROUP BY a.Area
) AS p24 ON p61.Area = p24.Area
ORDER BY growth_pct DESC;


-- ============================================================
-- PILLAR 3: Land Utilization vs. Agricultural Yield
-- ============================================================

-- 3.1 Production Driver Decomposition (World & Egypt, 1961 vs 2024):
-- Did production grow because harvested area expanded or because yield improved?
SELECT
    d61.Area,
    d61.Item,
    d61.area_1961_ha,
    d24.area_2024_ha,
    ((d24.area_2024_ha - d61.area_1961_ha) * 100.0 / d61.area_1961_ha) AS area_growth_pct,
    d61.yield_1961_kg_ha,
    d24.yield_2024_kg_ha,
    ((d24.yield_2024_kg_ha - d61.yield_1961_kg_ha) * 100.0 / d61.yield_1961_kg_ha) AS yield_growth_pct,
    CASE
        WHEN ((d24.yield_2024_kg_ha - d61.yield_1961_kg_ha) * 100.0 / d61.yield_1961_kg_ha)
           > ((d24.area_2024_ha - d61.area_1961_ha) * 100.0 / d61.area_1961_ha)
        THEN 'Yield Driven (Vertical)'
        ELSE 'Area Driven (Horizontal)'
    END AS main_driver
FROM (
    SELECT
        a.Area,
        i.Item,
        SUM(CASE WHEN e.Element = 'Area harvested' THEN f.Value ELSE 0 END) AS area_1961_ha,
        SUM(CASE WHEN e.Element = 'Yield' THEN f.Value ELSE 0 END) AS yield_1961_kg_ha
    FROM Fact_Production f
    INNER JOIN Dim_Area a ON f.[Area Code] = a.[Area Code]
    INNER JOIN Dim_Item i ON f.[Item Code] = i.[Item Code]
    INNER JOIN Dim_Element e ON f.[Element Code] = e.[Element Code]
    WHERE a.Area IN ('World', 'Egypt')
      AND i.Item IN ('Wheat', 'Rice', 'Maize (corn)')
      AND e.Element IN ('Area harvested', 'Yield')
      AND f.[Year] = 1961
    GROUP BY a.Area, i.Item
) AS d61
INNER JOIN (
    SELECT
        a.Area,
        i.Item,
        SUM(CASE WHEN e.Element = 'Area harvested' THEN f.Value ELSE 0 END) AS area_2024_ha,
        SUM(CASE WHEN e.Element = 'Yield' THEN f.Value ELSE 0 END) AS yield_2024_kg_ha
    FROM Fact_Production f
    INNER JOIN Dim_Area a ON f.[Area Code] = a.[Area Code]
    INNER JOIN Dim_Item i ON f.[Item Code] = i.[Item Code]
    INNER JOIN Dim_Element e ON f.[Element Code] = e.[Element Code]
    WHERE a.Area IN ('World', 'Egypt')
      AND i.Item IN ('Wheat', 'Rice', 'Maize (corn)')
      AND e.Element IN ('Area harvested', 'Yield')
      AND f.[Year] = 2024
    GROUP BY a.Area, i.Item
) AS d24 ON d61.Area = d24.Area AND d61.Item = d24.Item
WHERE d61.area_1961_ha > 0
  AND d61.yield_1961_kg_ha > 0
ORDER BY d61.Area, d61.Item;


-- 3.2a Top 10 yield leaders for Wheat in 2024 (countries with at least 50,000 ha harvested)
SELECT TOP 10
    y.Area,
    y.yield_kg_ha,
    ar.area_harvested_ha
FROM (
    SELECT a.Area, f.Value AS yield_kg_ha
    FROM Fact_Production f
    INNER JOIN Dim_Area a ON f.[Area Code] = a.[Area Code]
    INNER JOIN Dim_Item i ON f.[Item Code] = i.[Item Code]
    INNER JOIN Dim_Element e ON f.[Element Code] = e.[Element Code]
    WHERE i.Item = 'Wheat'
      AND e.Element = 'Yield'
      AND f.[Year] = 2024
      AND a.[Area Type] <> 'Region/Group'
      AND a.Area <> 'China'
      AND f.Value > 0
) AS y
INNER JOIN (
    SELECT a.Area, f.Value AS area_harvested_ha
    FROM Fact_Production f
    INNER JOIN Dim_Area a ON f.[Area Code] = a.[Area Code]
    INNER JOIN Dim_Item i ON f.[Item Code] = i.[Item Code]
    INNER JOIN Dim_Element e ON f.[Element Code] = e.[Element Code]
    WHERE i.Item = 'Wheat'
      AND e.Element = 'Area harvested'
      AND f.[Year] = 2024
      AND a.[Area Type] <> 'Region/Group'
      AND a.Area <> 'China'
      AND f.Value >= 50000
) AS ar ON y.Area = ar.Area
ORDER BY y.yield_kg_ha DESC;


-- 3.2b Where does Egypt rank globally in Yield (kg/ha) for key crops in 2024?
SELECT Item, yield_kg_ha, yield_rank
FROM (
    SELECT
        i.Item,
        a.Area,
        f.Value AS yield_kg_ha,
        ROW_NUMBER() OVER (PARTITION BY i.Item ORDER BY f.Value DESC) AS yield_rank
    FROM Fact_Production f
    INNER JOIN Dim_Area a ON f.[Area Code] = a.[Area Code]
    INNER JOIN Dim_Item i ON f.[Item Code] = i.[Item Code]
    INNER JOIN Dim_Element e ON f.[Element Code] = e.[Element Code]
    WHERE e.Element = 'Yield'
      AND f.Unit = 'kg/ha'
      AND f.[Year] = 2024
      AND i.Item IN ('Wheat', 'Rice', 'Maize (corn)', 'Sugar cane', 'Potatoes', 'Tomatoes', 'Oranges')
      AND a.[Area Type] <> 'Region/Group'
      AND a.Area <> 'China'
      AND f.Value > 0
) AS yield_ranks
WHERE Area = 'Egypt'
ORDER BY yield_rank ASC;


-- 3.3 Opportunity Quadrant (Wheat, 2024):
-- Countries with ABOVE-average harvested area but BELOW-average yield
SELECT
    ar.Area,
    ar.area_harvested_ha,
    y.yield_kg_ha
FROM (
    SELECT a.Area, f.Value AS area_harvested_ha
    FROM Fact_Production f
    INNER JOIN Dim_Area a ON f.[Area Code] = a.[Area Code]
    INNER JOIN Dim_Item i ON f.[Item Code] = i.[Item Code]
    INNER JOIN Dim_Element e ON f.[Element Code] = e.[Element Code]
    WHERE i.Item = 'Wheat'
      AND e.Element = 'Area harvested'
      AND f.[Year] = 2024
      AND a.[Area Type] <> 'Region/Group'
      AND a.Area <> 'China'
      AND f.Value > 0
) AS ar
INNER JOIN (
    SELECT a.Area, f.Value AS yield_kg_ha
    FROM Fact_Production f
    INNER JOIN Dim_Area a ON f.[Area Code] = a.[Area Code]
    INNER JOIN Dim_Item i ON f.[Item Code] = i.[Item Code]
    INNER JOIN Dim_Element e ON f.[Element Code] = e.[Element Code]
    WHERE i.Item = 'Wheat'
      AND e.Element = 'Yield'
      AND f.[Year] = 2024
      AND a.[Area Type] <> 'Region/Group'
      AND a.Area <> 'China'
      AND f.Value > 0
) AS y ON ar.Area = y.Area
WHERE ar.area_harvested_ha > (
    SELECT AVG(f2.Value)
    FROM Fact_Production f2
    INNER JOIN Dim_Area a2 ON f2.[Area Code] = a2.[Area Code]
    INNER JOIN Dim_Item i2 ON f2.[Item Code] = i2.[Item Code]
    INNER JOIN Dim_Element e2 ON f2.[Element Code] = e2.[Element Code]
    WHERE i2.Item = 'Wheat'
      AND e2.Element = 'Area harvested'
      AND f2.[Year] = 2024
      AND a2.[Area Type] <> 'Region/Group'
      AND a2.Area <> 'China'
      AND f2.Value > 0
)
AND y.yield_kg_ha < (
    SELECT AVG(f3.Value)
    FROM Fact_Production f3
    INNER JOIN Dim_Area a3 ON f3.[Area Code] = a3.[Area Code]
    INNER JOIN Dim_Item i3 ON f3.[Item Code] = i3.[Item Code]
    INNER JOIN Dim_Element e3 ON f3.[Element Code] = e3.[Element Code]
    WHERE i3.Item = 'Wheat'
      AND e3.Element = 'Yield'
      AND f3.[Year] = 2024
      AND a3.[Area Type] <> 'Region/Group'
      AND a3.Area <> 'China'
      AND f3.Value > 0
)
ORDER BY ar.area_harvested_ha DESC;


-- ============================================================
-- PILLAR 4: Livestock & Animal Bio-Productivity
-- ============================================================

-- 4.1 Regional livestock stock trends (Cattle, Sheep, Chickens) across 1961, 2000, and 2024
SELECT
    i.Item,
    a.Area AS region,
    f.Unit,
    SUM(CASE WHEN f.[Year] = 1961 THEN f.Value ELSE 0 END) AS stocks_1961,
    SUM(CASE WHEN f.[Year] = 2000 THEN f.Value ELSE 0 END) AS stocks_2000,
    SUM(CASE WHEN f.[Year] = 2024 THEN f.Value ELSE 0 END) AS stocks_2024
FROM Fact_Production f
INNER JOIN Dim_Area a ON f.[Area Code] = a.[Area Code]
INNER JOIN Dim_Item i ON f.[Item Code] = i.[Item Code]
INNER JOIN Dim_Element e ON f.[Element Code] = e.[Element Code]
WHERE e.Element = 'Stocks'
  AND i.Item IN ('Cattle', 'Sheep', 'Chickens')
  AND a.Area IN ('Africa', 'Asia', 'Europe', 'Americas', 'Oceania')
  AND f.[Year] IN (1961, 2000, 2024)
GROUP BY i.Item, a.Area, f.Unit
ORDER BY i.Item, stocks_2024 DESC;


-- 4.2 Single-animal productivity (2024): Top 5 countries + Egypt
-- Covers milk yield per cow (kg/An), eggs per chicken (No/An), and cattle carcass weight (kg/An)
SELECT Item, Unit, global_rank, Area, productivity_value
FROM (
    SELECT
        i.Item,
        f.Unit,
        a.Area,
        f.Value AS productivity_value,
        ROW_NUMBER() OVER (PARTITION BY i.Item ORDER BY f.Value DESC) AS global_rank
    FROM Fact_Production f
    INNER JOIN Dim_Area a ON f.[Area Code] = a.[Area Code]
    INNER JOIN Dim_Item i ON f.[Item Code] = i.[Item Code]
    INNER JOIN Dim_Element e ON f.[Element Code] = e.[Element Code]
    WHERE f.[Year] = 2024
      AND a.[Area Type] <> 'Region/Group'
      AND a.Area <> 'China'
      AND f.Value > 0
      AND (
          (i.Item = 'Raw milk of cattle' AND e.Element = 'Yield/Carcass Weight' AND f.Unit = 'kg/An')
          OR (i.Item = 'Hen eggs in shell, fresh' AND e.Element = 'Yield' AND f.Unit = 'No/An')
          OR (i.Item = 'Meat of cattle with the bone, fresh or chilled' AND e.Element = 'Yield/Carcass Weight' AND f.Unit = 'kg/An')
      )
) AS animal_ranks
WHERE global_rank <= 5 OR Area = 'Egypt'
ORDER BY Item, global_rank;


-- 4.3 Horizontal vs. Vertical Growth in Dairy (Raw milk of cattle, 1990 vs 2024):
-- Expanding number of cows (Horizontal) vs improving milk per cow (Vertical)
SELECT TOP 20
    d90.Area,
    d90.cows_1990,
    d24.cows_2024,
    ((d24.cows_2024 - d90.cows_1990) * 100.0 / d90.cows_1990) AS herd_growth_pct,
    d90.milk_per_cow_1990,
    d24.milk_per_cow_2024,
    ((d24.milk_per_cow_2024 - d90.milk_per_cow_1990) * 100.0 / d90.milk_per_cow_1990) AS yield_growth_pct,
    CASE
        WHEN ((d24.milk_per_cow_2024 - d90.milk_per_cow_1990) * 100.0 / d90.milk_per_cow_1990)
           > ((d24.cows_2024 - d90.cows_1990) * 100.0 / d90.cows_1990)
        THEN 'Vertical (Efficiency)'
        ELSE 'Horizontal (More Animals)'
    END AS growth_strategy
FROM (
    SELECT
        a.Area,
        SUM(CASE WHEN e.Element = 'Milk Animals' THEN f.Value ELSE 0 END) AS cows_1990,
        SUM(CASE WHEN e.Element = 'Yield/Carcass Weight' THEN f.Value ELSE 0 END) AS milk_per_cow_1990
    FROM Fact_Production f
    INNER JOIN Dim_Area a ON f.[Area Code] = a.[Area Code]
    INNER JOIN Dim_Item i ON f.[Item Code] = i.[Item Code]
    INNER JOIN Dim_Element e ON f.[Element Code] = e.[Element Code]
    WHERE i.Item = 'Raw milk of cattle'
      AND e.Element IN ('Milk Animals', 'Yield/Carcass Weight')
      AND f.[Year] = 1990
      AND a.[Area Type] <> 'Region/Group'
      AND a.Area <> 'China'
    GROUP BY a.Area
) AS d90
INNER JOIN (
    SELECT
        a.Area,
        SUM(CASE WHEN e.Element = 'Milk Animals' THEN f.Value ELSE 0 END) AS cows_2024,
        SUM(CASE WHEN e.Element = 'Yield/Carcass Weight' THEN f.Value ELSE 0 END) AS milk_per_cow_2024
    FROM Fact_Production f
    INNER JOIN Dim_Area a ON f.[Area Code] = a.[Area Code]
    INNER JOIN Dim_Item i ON f.[Item Code] = i.[Item Code]
    INNER JOIN Dim_Element e ON f.[Element Code] = e.[Element Code]
    WHERE i.Item = 'Raw milk of cattle'
      AND e.Element IN ('Milk Animals', 'Yield/Carcass Weight')
      AND f.[Year] = 2024
      AND a.[Area Type] <> 'Region/Group'
      AND a.Area <> 'China'
    GROUP BY a.Area
) AS d24 ON d90.Area = d24.Area
WHERE d90.cows_1990 >= 1000000
  AND d90.milk_per_cow_1990 > 0
  AND d24.cows_2024 > 0
ORDER BY d24.cows_2024 DESC;


-- ============================================================
-- PILLAR 5: Regional Disparities & Economic Blocs
-- ============================================================

-- 5.1 Continental share of global agricultural production: 1961 vs 2024
SELECT
    r.continent,
    (r.prod_1961 * 100.0 / w.world_1961) AS share_1961_pct,
    (r.prod_2024 * 100.0 / w.world_2024) AS share_2024_pct,
    ((r.prod_2024 * 100.0 / w.world_2024) - (r.prod_1961 * 100.0 / w.world_1961)) AS share_shift_pct
FROM (
    SELECT
        a.Area AS continent,
        SUM(CASE WHEN f.[Year] = 1961 THEN f.Value ELSE 0 END) AS prod_1961,
        SUM(CASE WHEN f.[Year] = 2024 THEN f.Value ELSE 0 END) AS prod_2024
    FROM Fact_Production f
    INNER JOIN Dim_Area a ON f.[Area Code] = a.[Area Code]
    INNER JOIN Dim_Item i ON f.[Item Code] = i.[Item Code]
    INNER JOIN Dim_Element e ON f.[Element Code] = e.[Element Code]
    WHERE e.Element = 'Production'
      AND f.Unit = 't'
      AND i.[Item Type] = 'Primary'
      AND i.[CPC Code] IS NOT NULL
      AND i.[CPC Code] NOT LIKE 'F%'
      AND f.[Year] IN (1961, 2024)
      AND a.Area IN ('Asia', 'Africa', 'Europe', 'Americas', 'Oceania')
    GROUP BY a.Area
) AS r
CROSS JOIN (
    SELECT
        SUM(CASE WHEN f.[Year] = 1961 THEN f.Value ELSE 0 END) AS world_1961,
        SUM(CASE WHEN f.[Year] = 2024 THEN f.Value ELSE 0 END) AS world_2024
    FROM Fact_Production f
    INNER JOIN Dim_Area a ON f.[Area Code] = a.[Area Code]
    INNER JOIN Dim_Item i ON f.[Item Code] = i.[Item Code]
    INNER JOIN Dim_Element e ON f.[Element Code] = e.[Element Code]
    WHERE e.Element = 'Production'
      AND f.Unit = 't'
      AND i.[Item Type] = 'Primary'
      AND i.[CPC Code] IS NOT NULL
      AND i.[CPC Code] NOT LIKE 'F%'
      AND f.[Year] IN (1961, 2024)
      AND a.Area = 'World'
) AS w
WHERE w.world_1961 > 0 AND w.world_2024 > 0
ORDER BY share_2024_pct DESC;


-- 5.2 Productivity gap: European Union (27) vs. Least Developed Countries (LDCs) in 2024
SELECT
    Item,
    eu_yield_kg_ha,
    ldc_yield_kg_ha,
    (eu_yield_kg_ha / ldc_yield_kg_ha) AS eu_to_ldc_ratio
FROM (
    SELECT
        i.Item,
        SUM(CASE WHEN a.Area = 'European Union (27)' THEN f.Value ELSE 0 END) AS eu_yield_kg_ha,
        SUM(CASE WHEN a.Area = 'Least Developed Countries (LDCs)' THEN f.Value ELSE 0 END) AS ldc_yield_kg_ha
    FROM Fact_Production f
    INNER JOIN Dim_Area a ON f.[Area Code] = a.[Area Code]
    INNER JOIN Dim_Item i ON f.[Item Code] = i.[Item Code]
    INNER JOIN Dim_Element e ON f.[Element Code] = e.[Element Code]
    WHERE e.Element = 'Yield'
      AND f.Unit = 'kg/ha'
      AND f.[Year] = 2024
      AND a.Area IN ('European Union (27)', 'Least Developed Countries (LDCs)')
      AND i.Item IN ('Wheat', 'Rice', 'Maize (corn)', 'Potatoes', 'Barley', 'Tomatoes')
    GROUP BY i.Item
) AS bloc_yields
WHERE ldc_yield_kg_ha > 0
ORDER BY eu_to_ldc_ratio DESC;


-- 5.3 Small Island Developing States (SIDS): Top commodities they rely on in 2024
SELECT TOP 15
    i.Item,
    SUM(f.Value) AS sids_production_tons,
    (SUM(f.Value) * 100.0 / (
        SELECT SUM(f2.Value)
        FROM Fact_Production f2
        INNER JOIN Dim_Area a2 ON f2.[Area Code] = a2.[Area Code]
        INNER JOIN Dim_Item i2 ON f2.[Item Code] = i2.[Item Code]
        INNER JOIN Dim_Element e2 ON f2.[Element Code] = e2.[Element Code]
        WHERE a2.Area = 'Small Island Developing States (SIDS)'
          AND e2.Element = 'Production'
          AND f2.Unit = 't'
          AND i2.[Item Type] = 'Primary'
          AND i2.[CPC Code] IS NOT NULL
          AND i2.[CPC Code] NOT LIKE 'F%'
          AND f2.[Year] = 2024
          AND f2.Value > 0
    )) AS share_of_sids_pct
FROM Fact_Production f
INNER JOIN Dim_Area a ON f.[Area Code] = a.[Area Code]
INNER JOIN Dim_Item i ON f.[Item Code] = i.[Item Code]
INNER JOIN Dim_Element e ON f.[Element Code] = e.[Element Code]
WHERE a.Area = 'Small Island Developing States (SIDS)'
  AND e.Element = 'Production'
  AND f.Unit = 't'
  AND i.[Item Type] = 'Primary'
  AND i.[CPC Code] IS NOT NULL
  AND i.[CPC Code] NOT LIKE 'F%'
  AND f.[Year] = 2024
  AND f.Value > 0
GROUP BY i.Item
ORDER BY sids_production_tons DESC;


-- ============================================================
-- PILLAR 6: Data Quality & Governance Analytics
-- ============================================================

-- 6.1 National data reliability: Countries relying most on estimates/imputed data vs official figures
-- Flag A = Official, Flag E = Estimated, Flag I = Imputed
SELECT TOP 20
    a.Area,
    COUNT(*) AS total_records,
    SUM(CASE WHEN f.Flag = 'A' THEN 1 ELSE 0 END) AS official_records,
    SUM(CASE WHEN f.Flag IN ('E', 'I') THEN 1 ELSE 0 END) AS estimated_or_imputed_records,
    (SUM(CASE WHEN f.Flag IN ('E', 'I') THEN 1 ELSE 0 END) * 100.0 / COUNT(*)) AS estimated_pct
FROM Fact_Production f
INNER JOIN Dim_Area a ON f.[Area Code] = a.[Area Code]
INNER JOIN Dim_Flag fl ON f.Flag = fl.Flag
WHERE a.[Area Type] <> 'Region/Group'
  AND a.Area <> 'China'
GROUP BY a.Area
HAVING COUNT(*) >= 1000
ORDER BY estimated_pct DESC;


-- 6.2 Historical quality improvement: Share of official reporting (Flag A) across decades
SELECT
    decade,
    COUNT(*) AS total_records,
    SUM(CASE WHEN Flag = 'A' THEN 1 ELSE 0 END) AS official_records,
    (SUM(CASE WHEN Flag = 'A' THEN 1 ELSE 0 END) * 100.0 / COUNT(*)) AS official_pct
FROM (
    SELECT
        f.Flag,
        CASE
            WHEN f.[Year] BETWEEN 1961 AND 1969 THEN '1960s'
            WHEN f.[Year] BETWEEN 1970 AND 1979 THEN '1970s'
            WHEN f.[Year] BETWEEN 1980 AND 1989 THEN '1980s'
            WHEN f.[Year] BETWEEN 1990 AND 1999 THEN '1990s'
            WHEN f.[Year] BETWEEN 2000 AND 2009 THEN '2000s'
            WHEN f.[Year] BETWEEN 2010 AND 2019 THEN '2010s'
            ELSE '2020s'
        END AS decade
    FROM Fact_Production f
    INNER JOIN Dim_Area a ON f.[Area Code] = a.[Area Code]
    WHERE a.[Area Type] <> 'Region/Group'
      AND a.Area <> 'China'
) AS by_decade
GROUP BY decade
ORDER BY decade ASC;


-- 6.3a Missing or imputed data by Country (Flag M / NULL value / Flag I)
SELECT TOP 15
    a.Area,
    COUNT(*) AS total_records,
    SUM(CASE WHEN f.Value IS NULL OR f.Flag = 'M' THEN 1 ELSE 0 END) AS missing_records,
    SUM(CASE WHEN f.Flag = 'I' THEN 1 ELSE 0 END) AS imputed_records,
    (SUM(CASE WHEN f.Value IS NULL OR f.Flag IN ('M', 'I') THEN 1 ELSE 0 END) * 100.0 / COUNT(*)) AS missing_or_imputed_pct
FROM Fact_Production f
INNER JOIN Dim_Area a ON f.[Area Code] = a.[Area Code]
WHERE a.[Area Type] <> 'Region/Group'
  AND a.Area <> 'China'
GROUP BY a.Area
HAVING COUNT(*) >= 1000
ORDER BY missing_or_imputed_pct DESC;


-- 6.3b Missing or imputed data by Crop / Item
SELECT TOP 15
    i.Item,
    COUNT(*) AS total_records,
    SUM(CASE WHEN f.Value IS NULL OR f.Flag = 'M' THEN 1 ELSE 0 END) AS missing_records,
    SUM(CASE WHEN f.Flag = 'I' THEN 1 ELSE 0 END) AS imputed_records,
    (SUM(CASE WHEN f.Value IS NULL OR f.Flag IN ('M', 'I') THEN 1 ELSE 0 END) * 100.0 / COUNT(*)) AS missing_or_imputed_pct
FROM Fact_Production f
INNER JOIN Dim_Item i ON f.[Item Code] = i.[Item Code]
INNER JOIN Dim_Area a ON f.[Area Code] = a.[Area Code]
WHERE a.[Area Type] <> 'Region/Group'
  AND a.Area <> 'China'
  AND i.[Item Type] = 'Primary'
  AND i.[CPC Code] IS NOT NULL
  AND i.[CPC Code] NOT LIKE 'F%'
GROUP BY i.Item
HAVING COUNT(*) >= 500
ORDER BY missing_or_imputed_pct DESC;
