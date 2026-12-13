# Project Description — Global Agricultural Production Analysis (1961–2030)
**Program:** Digital Egypt Pioneers Initiative (DEPI Round 5) — Data Analytics & Business Intelligence Track  
**Team ID:** 139  
**Mentor & Supervisor:** Eng. Abdelrahman Ashour  
**Team Members:** Adham Hagag (Team Leader) · Fares Alaa Wageeh · Yahya Reda Yahya · Omar Mohamed Ramadan  
**GitHub Repository:** https://github.com/adom0985/global-agricultural-production-analysis  
**Live Application:** https://adom0985.github.io/global-agricultural-production-analysis/  
**Full Demo Video (`final.mp4` — 10:00):** https://github.com/adom0985/global-agricultural-production-analysis/releases/download/v1.0-final/final.mp4  
**GitHub Release (Video & Deliverables):** https://github.com/adom0985/global-agricultural-production-analysis/releases/tag/v1.0-final

---

## 📋 Ready-to-Paste Description (English — Recommended for DEPI Form & LMS)

**Global Agricultural Production Analysis (1961–2030)** is an end-to-end governed Business Intelligence and predictive analytics platform built on 64 years of United Nations FAO Crops & Livestock statistics (**4,209,110 records**, **244 countries/regions**, **312 commodities**, **545 MB raw CSV**).

Raw global agricultural data suffers from severe double-counting traps (overlapping country, regional, China-total, and aggregate-commodity rows) and inconsistent statistical reliability (**56.35%** non-official records). To solve this, Team 139 engineered a five-layer governed analytics architecture:

1. **Data Import & SQL Analytics (SQL Server / SSMS):** Imported the 545 MB dataset into `FAO_Agriculture_DB` as a Kimball Star Schema (`Fact_Production` pruned 50% from 14 to 7 columns + 5 conformed Dimensions: `Dim_Area`, `Dim_Item`, `Dim_Element`, `Dim_Flag`, `Dim_Year`) with strict anti-double-counting rules (`Area Type` & `Item Type`), **0 duplicate business keys**, and **23 analytical SQL queries** (`FAO_Insights_Queries.sql`).
2. **Programmatic Validation & 2025–2030 Forecasting (Python / Jupyter):** Built an automated `pyodbc` data audit and a **NumPy OLS Linear Regression** forecasting engine with **95% confidence bands** across 5 strategic series, achieving **R² = 0.913–0.972** on 4 of 5 series (projecting World Wheat to **861.4M t** and Egypt Wheat to **10.89M t** by 2030) while transparently exposing Egypt Rice's policy-driven volatility (**R² = 0.668**) following post-2008 Nile water-conservation caps.
3. **Enterprise BI Dashboards (Power BI PBIP & Tableau):** Delivered a 7-page executive Power BI solution (**79–114 organized DAX measures** across 6 folders) and a 9-sheet Tableau workbook answering **20 strategic questions across 6 Pillars**: Market Concentration (CR5), Historical Shocks, Land vs. Yield, Livestock Bio-Productivity, Economic Blocs, and Data Quality.
4. **Live Interactive Web Application (Streamlit):** Built a fast, cloud-ready **9-page interactive Web & Streamlit application** (including dedicated Egypt Agricultural Performance & Grounded AI Assistant pages) alongside a full **10-minute end-to-end demo video (`final.mp4`)** embedded in Slide 10 of the final presentation and archived in `video/final.mp4` powered by **2.11 MB** of compressed, governed FAO data featuring interactive world maps, Egypt benchmarking, Flag reliability audits, and a live **2025–2030 What-If Scenario Simulator**.

**Key Impact:** Revealed severe global supply concentration (Top-5 countries control **87.3%** of Soybeans and **76.4%** of Sugar Cane), Asia's continental surge (**29.5% → 50.1%**), and **Egypt's Strategic Productivity Paradox** — ranking globally elite in crop yields (**#3 Sugar Cane**, **#4 Rice**, **#9 Wheat** at 6,778 kg/ha) and Egg Laying Rate (**#6**), yet lagging at **#66 in Cow Milk Yield** (2,982 kg/cow), pinpointing dairy modernization as Egypt's highest-ROI agricultural opportunity.

---

## 📋 النسخة المختصرة (بالعربية — في حالة طلب وصف عربي)

**مشروع تحليل الإنتاج الزراعي العالمي (1961–2030)** هو منظومة متكاملة لتحليل البيانات والذكاء التنبؤي مبنية على 64 عاماً من بيانات منظمة الأغذية والزراعة للأمم المتحدة (**FAO**) بواقع **4.21 مليون سجل** تغطي **244 دولة وإقليماً** و**312 محصولاً ومنتجاً حيوانياً**.

عالج الفريق تحديات الازدواج الحسابي (**Double Counting**) وتفاوت موثوقية البيانات عبر بناء معمارية محوكمة من 5 طبقات: استيراد وهيكلة البيانات في **SQL Server Star Schema** مع **23 استعلاماً تحليلياً** (`FAO_Insights_Queries.sql`)، تحليل إحصائي ونموذج تنبؤ **Python (NumPy OLS)** حتى **2030** بفترات ثقة 95% (بدقة `R²` وصلت إلى `0.972` للقمح العالمي و`0.925` للقمح المصري)، لوحات تحكم تنفيذية بـ **Power BI** (7 صفحات و79–114 معادلة DAX) و**Tableau** (9 شاشات)، وتطبيق ويب حي تفاعلي من **9 صفحات** (GitHub Pages + Streamlit) يشمل محاكي سيناريوهات 2030 ومساعد ذكاء اصطناعي، مرفقاً بـ **فيديو ديمو كامل (`final.mp4` — 10 دقائق)** مُدمج داخل العرض التقديمي ومرفوع على GitHub. كشف المشروع عن **مفارقة الإنتاجية المصرية**: تفوق عالمي في إنتاجية المحاصيل (#3 قصب السكر، #4 الأرز، #9 القمح) والبيض (#6)، مقابل فجوة ضخمة في إنتاجية الألبان (#66 عالمياً بـ 2,982 كجم/بقرة) مما يحدد أولوية استثمارية واضحة للأمن الغذائي المصري.
