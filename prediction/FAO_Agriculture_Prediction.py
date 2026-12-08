# =====================================================================
# FAO Agricultural Production Prediction (2025 - 2030)
# Simple Python Analysis & Linear Trend Forecasting
# Libraries used (Course S33-S35): pandas, numpy, matplotlib, seaborn, pyodbc
# Database: FAO_Agriculture_DB (.\SQLEXPRESS)
# =====================================================================

import pandas as pd
import numpy as np
import matplotlib.pyplot as plt
import seaborn as sns
import pyodbc

# Clean chart styling (same as course notebook, with clean standard font)
sns.set_theme(style="whitegrid", palette="Set2")
plt.rcParams["font.sans-serif"] = ["DejaVu Sans", "Segoe UI", "Calibri"]
plt.rcParams["axes.unicode_minus"] = False
plt.rcParams["figure.figsize"] = (10, 5)


# ---------------------------------------------------------------------
# Step 1: Connect to SQL Server (FAO_Agriculture_DB) & Load Data
# Using try / except for error handling (from Session 7)
# ---------------------------------------------------------------------
query = """
SELECT
    a.Area,
    i.Item,
    e.Element,
    f.[Year],
    f.Unit,
    f.Value
FROM Fact_Production f
INNER JOIN Dim_Area a ON f.[Area Code] = a.[Area Code]
INNER JOIN Dim_Item i ON f.[Item Code] = i.[Item Code]
INNER JOIN Dim_Element e ON f.[Element Code] = e.[Element Code]
WHERE a.Area IN ('World', 'Egypt')
  AND i.Item IN ('Wheat', 'Rice', 'Maize (corn)')
  AND e.Element IN ('Production', 'Yield')
ORDER BY a.Area, i.Item, e.Element, f.[Year];
"""

try:
    conn = pyodbc.connect(
        "DRIVER={ODBC Driver 17 for SQL Server};"
        "SERVER=.\\SQLEXPRESS;"
        "DATABASE=FAO_Agriculture_DB;"
        "Trusted_Connection=yes;"
    )
    cursor = conn.cursor()
    cursor.execute(query)
    columns = [col[0] for col in cursor.description]
    rows = cursor.fetchall()
    df = pd.DataFrame.from_records(rows, columns=columns)
    conn.close()
    print("Connected to SQL Server (FAO_Agriculture_DB) successfully!")
except Exception as err:
    print("SQL Server connection failed:", err)
    raise


# ---------------------------------------------------------------------
# Step 2: Basic Exploration & Data Cleaning (Sessions 4, 5, 6)
# ---------------------------------------------------------------------
print("\n--- Dataset Overview ---")
print(f"Rows: {df.shape[0]}, Columns: {df.shape[1]}")
print(df.head())

print("\n--- Missing Values Check ---")
print(df.isnull().sum())

print("\n--- Duplicate Rows Check ---")
print("Duplicates:", df.duplicated().sum())

# Remove missing or non-positive values before modeling
df = df.dropna(subset=["Value"])
df = df[df["Value"] > 0].copy()
df["Year"] = df["Year"].astype(int)

print("\n--- Summary Statistics ---")
print(df.describe().round(2))


# ---------------------------------------------------------------------
# Step 3: Simple Prediction Function using NumPy Linear Trend
# Formula: Predicted_Value = slope * Year + intercept
# ---------------------------------------------------------------------
def predict_series(data, area_name, item_name, element_name, start_year=1961, future_years=None):
    if future_years is None:
        future_years = np.array([2025, 2026, 2027, 2028, 2029, 2030])

    # Filter the exact time series
    sub = data[
        (data["Area"] == area_name)
        & (data["Item"] == item_name)
        & (data["Element"] == element_name)
        & (data["Year"] >= start_year)
    ].sort_values("Year")

    x = sub["Year"].values
    y = sub["Value"].values
    unit = sub["Unit"].iloc[0]

    # Fit straight trend line: y = slope * x + intercept
    slope, intercept = np.polyfit(x, y, 1)

    # Calculate fitted values on past data to measure accuracy
    fitted_past = slope * x + intercept
    residuals = y - fitted_past
    std_error = np.std(residuals)
    mae = np.mean(np.abs(residuals))

    # R-squared (how well the trend line fits historical data, from 0 to 1)
    corr = np.corrcoef(x, y)[0, 1]
    r_squared = corr ** 2

    # Predict future years (2025 - 2030)
    pred_future = slope * future_years + intercept
    lower_bound = pred_future - 1.96 * std_error
    upper_bound = pred_future + 1.96 * std_error

    forecast_df = pd.DataFrame({
        "Area": area_name,
        "Item": item_name,
        "Element": element_name,
        "Unit": unit,
        "Year": future_years,
        "Predicted_Value": np.round(pred_future, 2),
        "Lower_Bound_95": np.round(lower_bound, 2),
        "Upper_Bound_95": np.round(upper_bound, 2),
    })

    metrics = {
        "Area": area_name,
        "Item": item_name,
        "Element": element_name,
        "Unit": unit,
        "Annual_Growth_Slope": round(slope, 2),
        "R_Squared": round(r_squared, 4),
        "MAE": round(mae, 2),
        "Actual_2024": round(y[-1], 2),
        "Predicted_2030": round(pred_future[-1], 2),
    }

    return sub, fitted_past, forecast_df, metrics


# ---------------------------------------------------------------------
# Step 4: Run Predictions for 5 Key Agricultural Series (2025 - 2030)
# ---------------------------------------------------------------------
targets = [
    ("World", "Wheat", "Production", 1961),
    ("Egypt", "Wheat", "Production", 1961),
    ("Egypt", "Rice", "Production", 1961),
    ("Egypt", "Maize (corn)", "Production", 1961),
    ("Egypt", "Wheat", "Yield", 1961),
]

all_forecasts = []
all_metrics = []
series_results = {}

for area, item, elem, s_yr in targets:
    sub, fitted, fdf, met = predict_series(df, area, item, elem, start_year=s_yr)
    all_forecasts.append(fdf)
    all_metrics.append(met)
    series_results[(area, item, elem)] = (sub, fitted, fdf, met)

metrics_df = pd.DataFrame(all_metrics)
forecasts_all_df = pd.concat(all_forecasts, ignore_index=True)

print("\n=== Model Accuracy & 2030 Summary ===")
print(metrics_df.to_string(index=False))

print("\n=== Detailed Forecast Table (2025 - 2030) ===")
print(forecasts_all_df.to_string(index=False))

# Export results to CSV so it can be shared or opened in Excel / Power BI
forecasts_all_df.to_csv("FAO_Predictions_2025_2030.csv", index=False)
print("\nSaved forecast table to: FAO_Predictions_2025_2030.csv")


# ---------------------------------------------------------------------
# Step 5: Visualizations (Matplotlib & Seaborn — Sessions 5 & E2E)
# ---------------------------------------------------------------------

# Chart 1: World Wheat Production Forecast (1961 - 2030)
sub, fitted, fdf, met = series_results[("World", "Wheat", "Production")]
plt.figure(figsize=(10, 5))
plt.plot(sub["Year"], sub["Value"] / 1e6, color="#1f77b4", linewidth=2, label="Actual Production (1961-2024)")
plt.plot(sub["Year"], fitted / 1e6, color="#ff7f0e", linestyle=":", linewidth=1.8, label=f"Linear Trend (R² = {met['R_Squared']:.2f})")
plt.plot(fdf["Year"], fdf["Predicted_Value"] / 1e6, color="#d62728", linestyle="--", marker="o", linewidth=2.2, label="Forecast (2025-2030)")
plt.fill_between(fdf["Year"], fdf["Lower_Bound_95"] / 1e6, fdf["Upper_Bound_95"] / 1e6, color="#d62728", alpha=0.15, label="95% Confidence Range")
plt.axvline(x=2024, color="gray", linestyle="--", alpha=0.6)
plt.title("World Wheat Production Forecast (1961 - 2030)", fontsize=13, fontweight="bold")
plt.xlabel("Year")
plt.ylabel("Production (Million Tonnes)")
plt.legend()
plt.tight_layout()
plt.savefig("pred_chart1_world_wheat.png", dpi=150)
plt.close()

# Chart 2: Egypt Strategic Grains Forecast (Wheat, Rice, Maize — 2025 to 2030)
fig, axes = plt.subplots(1, 3, figsize=(16, 4.8))
grain_list = ["Wheat", "Rice", "Maize (corn)"]
colors = ["#0f766e", "#1d4ed8", "#d97706"]

for ax, grain, col in zip(axes, grain_list, colors):
    sub, fitted, fdf, met = series_results[("Egypt", grain, "Production")]
    ax.plot(sub["Year"], sub["Value"] / 1e6, color=col, linewidth=2, label="Actual (1961-2024)")
    ax.plot(fdf["Year"], fdf["Predicted_Value"] / 1e6, color="#dc2626", linestyle="--", marker="o", markersize=4, linewidth=2, label="Forecast (2025-2030)")
    ax.fill_between(fdf["Year"], fdf["Lower_Bound_95"] / 1e6, fdf["Upper_Bound_95"] / 1e6, color="#dc2626", alpha=0.15)
    ax.axvline(x=2024, color="gray", linestyle="--", alpha=0.5)
    ax.set_title(f"Egypt {grain}\n(R² = {met['R_Squared']:.2f} | 2030 ≈ {met['Predicted_2030']/1e6:.2f}M t)", fontsize=10.5, fontweight="bold")
    ax.set_xlabel("Year")
    ax.set_ylabel("Million Tonnes")
    ax.legend(fontsize=8)

plt.suptitle("Egypt Strategic Crops Production Forecast (1961 - 2030)", fontsize=13, fontweight="bold")
plt.tight_layout()
plt.savefig("pred_chart2_egypt_grains.png", dpi=150)
plt.close()

# Chart 3: Egypt Wheat Yield (kg/ha) Forecast (1961 - 2030)
sub, fitted, fdf, met = series_results[("Egypt", "Wheat", "Yield")]
plt.figure(figsize=(10, 5))
plt.plot(sub["Year"], sub["Value"], color="#059669", linewidth=2, label="Actual Yield (1961-2024)")
plt.plot(sub["Year"], fitted, color="#64748b", linestyle=":", linewidth=1.8, label=f"Linear Trend (R² = {met['R_Squared']:.2f})")
plt.plot(fdf["Year"], fdf["Predicted_Value"], color="#7c3aed", linestyle="--", marker="o", linewidth=2.2, label="Forecast (2025-2030)")
plt.fill_between(fdf["Year"], fdf["Lower_Bound_95"], fdf["Upper_Bound_95"], color="#7c3aed", alpha=0.15, label="95% Confidence Range")
plt.axvline(x=2024, color="gray", linestyle="--", alpha=0.6)
plt.title("Egypt Wheat Yield Forecast (kg per Hectare, 1961 - 2030)", fontsize=13, fontweight="bold")
plt.xlabel("Year")
plt.ylabel("Yield (kg/ha)")
plt.legend()
plt.tight_layout()
plt.savefig("pred_chart3_egypt_wheat_yield.png", dpi=150)
plt.close()

print("Saved 3 forecast charts: pred_chart1_world_wheat.png, pred_chart2_egypt_grains.png, pred_chart3_egypt_wheat_yield.png")
