# 🌾 Global Agricultural Production Analysis (1961–2030)

[![DEPI Graduation Project](https://img.shields.io/badge/DEPI-Team%20139-047954?style=for-the-badge)](https://github.com/adom0985/global-agricultural-production-analysis)
[![Data Scale](https://img.shields.io/badge/FAO%20Records-4.21M%2B%20Rows-336EA8?style=for-the-badge)](#data-architecture)
[![Live Web App](https://img.shields.io/badge/Live%20Application-Open%20Interactive%20App-0FAB7D?style=for-the-badge)](https://adom0985.github.io/global-agricultural-production-analysis/)
[![Forecast Horizon](https://img.shields.io/badge/Forecast-2025--2030%20(R%C2%B2%200.972)-D7B119?style=for-the-badge)](#2025-2030-predictive-analytics)
[![Full Demo Video](https://img.shields.io/badge/Demo%20Video-Watch%20final.mp4%20(10%3A00)-E11D48?style=for-the-badge)](https://github.com/adom0985/global-agricultural-production-analysis/releases/tag/v1.0-final)

> **🎓 Program:** Digital Egypt Pioneers Initiative (**DEPI Round 5**) — Data Analytics & Business Intelligence (**Team 139**)  
> **👨‍🏫 Mentor & Supervisor:** **Eng. Abdelrahman Ashour**  
> **👥 Team Members:** Adham Hagag (Team Leader) · Fares Alaa Wageeh · Yahya Reda Yahya · Omar Mohamed Ramadan

> **🚀 Live Interactive Application (9 Pages — Open Instantly, No Login Required):**  
> **https://adom0985.github.io/global-agricultural-production-analysis/**  
> **🎬 Full System Demo Video (`final.mp4` — 10:00 End-to-End Walkthrough):**  
> **Direct Download / Watch:** https://github.com/adom0985/global-agricultural-production-analysis/releases/download/v1.0-final/final.mp4  
> **GitHub Release Page:** https://github.com/adom0985/global-agricultural-production-analysis/releases/tag/v1.0-final · **In-Repo Copy:** [`video/final.mp4`](video/final.mp4) *(also embedded offline in Slide 10 of [`presentation/DEPI_Final_Presentation_Team139.pptx`](presentation/DEPI_Final_Presentation_Team139.pptx))*

An end-to-end governed Business Intelligence, Data Engineering, and Predictive Analytics platform analyzing **64 years (1961–2024)** of United Nations **FAO Crops & Livestock** statistics (**4,209,110 records**, **244 areas**, **312 commodities**), featuring a dedicated **Egypt Strategic Spotlight**, **2025–2030 OLS Forecasting**, and a **9-page interactive Web & Streamlit Application (including **Egypt Agricultural Performance** & **Grounded AI Data & Tech Assistant**) (including a dedicated **Egypt Agricultural Performance & 2025–2030 Action Plan** page)**.

---

## 🖼️ Project Infographic (DEPI Round 5 — MCIT)

![Project Infographic — Team 139](infographic/Project_Infographic_Team139.png)

- **High-Res Slide (`2560×1440 PNG`):** [`infographic/Project_Infographic_Team139.png`](infographic/Project_Infographic_Team139.png)
- **PowerPoint (`1-Slide 16:9 PPTX`):** [`infographic/Project_Infographic_Team139.pptx`](infographic/Project_Infographic_Team139.pptx)
- **PDF Export (`1-Page 16:9 PDF`):** [`infographic/Project_Infographic_Team139.pdf`](infographic/Project_Infographic_Team139.pdf)

---

## 🎯 Project Highlights & Key Findings

| Metric | Verified Result | Strategic Takeaway |
|---|---|---|
| **Governed Warehouse Scale** | `4,209,110` rows × `7` pruned cols (`0` duplicates) | 50% width reduction from 545 MB raw CSV via Star Schema |
| **Global Wheat (2024)** | **`798.5M t`** (`3.59x` since 1961) | Driven by `+234%` vertical yield efficiency vs. `+7.5%` land |
| **Pareto Supply Risk (CR5)** | **87.3%** Soybeans · **76.4%** Sugar Cane · **72.7%** Maize | Severe global supply concentration in Top-5 nations |
| **Continental Power Shift** | Asia `29.5% → 50.1%` · Europe `35.7% → 12.0%` | Global production center shifted decisively to Asia |
| **Egypt Crop Powerhouse** | `240.5M t` (`6.32x`) · Yield Ranks: **#3** Cane, **#4** Rice, **#9** Wheat | Egypt operates near the global crop yield frontier |
| **Egypt Livestock Paradox** | **#6** Egg Laying Rate (`356/hen`) vs. **#66** Milk/Cow (`2,982 kg`) | Dairy genetics & feed modernization is Egypt's #1 ROI gap |
| **Data Reliability Audit** | `43.65%` Official (`A`) · `42.26%` Estimated (`E`) · `2.24%` Missing (`M`) | 100% reconciliation of `94,355` nulls to `Flag = 'M'` |

---

## 🏗️ Data Architecture & ETL Pipeline

### Kimball Star Schema (`FAO_Agriculture_DB`)
![Star Schema Data Model](assets/data_model_diagram.png)

### End-to-End Transformation Pipeline
![ETL Pipeline Architecture](assets/etl_pipeline_architecture.png)

---

## 📊 Executive BI Dashboards (Power BI & Tableau)

![Power BI Executive Overview](assets/powerbi_overview_preview.png)

- **Power BI (`power_bi/`):** 7-page flagship PBIP report covering all 6 Analytical Pillars (`Overview & Egypt`, `History & Shocks`, `Land & Yield`, `Livestock`, `Regions & Blocs`, `Data Quality`) with **79–114 organized DAX measures**.
- **Tableau (`tableau/final_1.twbx`):** Packaged workbook with Hyper Extract, 2 Executive Dashboards & 9 Egypt/Global worksheets.

---

## 🔮 2025–2030 Predictive Analytics (NumPy OLS + 95% CI)

![2025-2030 Agricultural Forecasts](assets/forecast_2025_2030_chart.png)

| Series | Annual Slope | R² | 2024 Actual | 2030 Forecast (95% CI) |
|---|---|---|---|---|
| **World Wheat Production** | +8.72M t/yr | **0.972** | 798.5M t | **861.4M t** (807.4M–915.4M) |
| **Egypt Wheat Production** | +159.8K t/yr | **0.925** | 9.40M t | **10.89M t** (9.24M–12.53M) |
| **Egypt Maize Production** | +109.6K t/yr | **0.922** | 7.21M t | **9.02M t** (7.86M–10.17M) |
| **Egypt Rice Production** | +73.8K t/yr | 0.668* | 6.43M t | **6.66M t** (4.78M–8.55M) |
| **Egypt Wheat Yield** | +81.8 kg/ha/yr | **0.913** | 6,778 kg/ha | **7,938 kg/ha** (7,024–8,852) |

*\*Egypt Rice reflects post-2008 Nile water-conservation area caps, creating policy-driven oscillations transparently exposed by the model.*

---

## 📋 Comprehensive All-Tools Insights & Egypt Agricultural Performance Report (2025–2030)

![Egypt Agricultural Performance & Strategic Gaps](assets/egypt_performance_gap_chart.png)

A complete **7-page Official Executive Report** consolidating all verified observations, analytical insights, and actionable recommendations across **all 5 project tools** (SQL Server, Python EDA & OLS Forecasting, Power BI, Tableau, and Live Web/Streamlit App), featuring a dedicated **`Egypt Agricultural Performance`** section with a **6-Gap → Actionable Recommendation Matrix** and **2025–2030 National Implementation Roadmap**:

- **Official PDF Report:** [`docs/Comprehensive_Insights_Recommendations_Report_Team139.pdf`](docs/Comprehensive_Insights_Recommendations_Report_Team139.pdf)
- **Markdown Version:** [`docs/Comprehensive_Insights_Recommendations_Report_Team139.md`](docs/Comprehensive_Insights_Recommendations_Report_Team139.md)
- **Live Interactive Page 8:** Open **[Egypt Agricultural Performance](https://adom0985.github.io/global-agricultural-production-analysis/?page=p8)** directly inside the Live Web App (English & Arabic + 1-click PDF download).

---

## 🚀 Live Streamlit Web Application

Our 8-page interactive Streamlit application (`streamlit_app/app.py`) runs on **2.11 MB** of compressed, governed FAO data (zero double-counting) and includes an interactive **2025–2030 What-If Agritech Scenario Simulator**.

### Run Locally
```bash
pip install -r streamlit_app/requirements.txt
streamlit run streamlit_app/app.py
```

### Deploy on Streamlit Community Cloud
- **Repository:** `adom0985/global-agricultural-production-analysis`
- **Branch:** `main`
- **Main file path:** `streamlit_app/app.py`

---

## 📁 Repository Structure

```text
global-agricultural-production-analysis/
├── web_app/              # Deployed 9-page live interactive Web App (incl. Egypt Performance & AI Assistant) (incl. Page 8: Egypt Agricultural Performance) (GitHub Pages + Plotly.js)
├── streamlit_app/        # 8-page Streamlit Python web app + 2.11 MB governed FAO datasets
├── sql/                  # 23 analytical SQL queries (FAO_Insights_Queries.sql) on SQL Server Star Schema
├── python_eda/           # Comprehensive Jupyter EDA notebook
├── prediction/           # NumPy OLS 2025-2030 forecasting script, notebook & CSV
├── power_bi/             # Flagship PBIP report, Semantic Model, theme & page previews
├── tableau/              # Packaged Tableau workbook (final_1.twbx)
├── docs/                 # Unified Documentation PDF, Description, Data Engineering Report, Technical Stack Defense, Business Glossary (.xlsx) & Defense Guides
├── infographic/          # Official DEPI Round 5 Project Infographic (2560×1440 PNG, 16:9 PPTX & PDF)
├── presentation/         # Official DEPI Final Presentation (14 slides with embedded final.mp4 on Slide 10)
├── video/                # Full end-to-end project demo video (final.mp4 — 10:00 HD)
└── assets/               # Star Schema, ETL, Forecast & Dashboard visuals
```

---

## 👥 DEPI Unified Project Team — Team ID: 139
Built collaboratively using an **Agile Mob-Analytics & Live Pair-Programming** workflow with shared end-to-end ownership across all pipeline layers:

- **Adham Hagag** — *Team Leader & Main Presenter*
- **Fares Alaa Wageeh** — *Data Analytics & BI Team*
- **Yahya Reda Yahya** — *Data Analytics & BI Team*
- **Omar Mohamed Ramadan** — *Data Analytics & BI Team*
