# 🌾 Global Agricultural Production Analysis (1961–2030) — Live Streamlit App

**DEPI Graduation Project | Data Analytics & BI Track | Team ID: 139**  
**Team Members:** Adham Hagag (Team Leader) · Fares Alaa Wageeh · Yahya Reda Yahya · Omar Mohamed Ramadan

## Overview
Interactive 7-page Streamlit web application built on **100% real, governed UN FAO Crops & Livestock data (1961–2024, 4.21M rows)** with anti-double-counting governance (`Area Type` & `Item Type`) and **NumPy OLS 2025–2030 predictive scenarios**.

### Included Analytical Modules
1. **Global Overview & Market Concentration (CR5)** — World choropleth map, Pareto Top-10 concentration, Egypt global rank.
2. **Historical Dynamics & Shocks** — 64-year trajectories, multipliers, CAGR, and severe YoY climate shock detection.
3. **Land vs. Yield & Opportunity Quadrant** — Identifies the high-land/low-yield nations with maximum agritech upside.
4. **Livestock Bio-Productivity** — Exposes Egypt's productivity paradox (#6 eggs vs. #66 cow milk yield).
5. **Regions, Blocs & Egypt Spotlight** — Continental power shift (Asia vs. Europe), EU-27 vs. LDCs disparity, and full Egypt explorer.
6. **Data Governance & Quality Audit** — 4.21M-row Flag breakdown (`A/E/I/X/M`), historical reliability, and explicit data boundaries.
7. **2025–2030 Forecast & What-If Simulator** — OLS linear trends with 95% confidence bands + interactive agritech boost simulator.

## Run Locally
```bash
pip install -r requirements.txt
streamlit run app.py
```

## Deploy Free on Streamlit Community Cloud (2 Minutes)
1. Push this folder to `https://github.com/adom0985/global-agricultural-production-analysis`.
2. Visit [share.streamlit.io](https://share.streamlit.io) → **New app**.
3. Select repository `adom0985/global-agricultural-production-analysis`, branch `main`, main file path `streamlit_app/app.py` (or `app.py` if placed at root).
4. Click **Deploy** — live in ~60 seconds!
