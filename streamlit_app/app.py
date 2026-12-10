import os
import numpy as np
import pandas as pd
import plotly.express as px
import plotly.graph_objects as go
import streamlit as st

# ---------------------------------------------------------------------------
# PAGE CONFIG & DEPI THEME STYLING
# ---------------------------------------------------------------------------
st.set_page_config(
    page_title="FAO Global Agricultural Intelligence | DEPI Team 139",
    page_icon="🌾",
    layout="wide",
    initial_sidebar_state="expanded",
)

DEPI_GREEN = "#047954"
DEPI_TEAL = "#0FAB7D"
DEPI_BLUE = "#336EA8"
DEPI_GOLD = "#D7B119"
DEPI_INK = "#0F172A"
DEPI_RED = "#DC2626"

st.markdown(
    f"""
    <style>
    .block-container {{
        padding-top: 1.2rem;
        padding-bottom: 2rem;
        max-width: 1400px;
    }}
    .hero-banner {{
        background: linear-gradient(120deg, {DEPI_GREEN} 0%, #065F46 55%, {DEPI_BLUE} 100%);
        padding: 1.4rem 1.8rem;
        border-radius: 14px;
        color: #FFFFFF;
        margin-bottom: 1.2rem;
        box-shadow: 0 6px 20px rgba(4, 121, 84, 0.16);
    }}
    .hero-badge {{
        display: inline-block;
        background: rgba(215, 177, 25, 0.22);
        border: 1px solid {DEPI_GOLD};
        color: #FEF08A;
        padding: 0.18rem 0.7rem;
        border-radius: 999px;
        font-size: 0.78rem;
        font-weight: 700;
        letter-spacing: 0.04em;
        margin-bottom: 0.45rem;
    }}
    .hero-title {{
        font-size: 1.85rem;
        font-weight: 800;
        margin: 0;
        line-height: 1.2;
    }}
    .hero-sub {{
        font-size: 0.96rem;
        opacity: 0.92;
        margin-top: 0.35rem;
        margin-bottom: 0;
    }}
    .kpi-card {{
        background: #FFFFFF;
        border: 1px solid #E2E8F0;
        border-top: 4px solid {DEPI_GREEN};
        border-radius: 12px;
        padding: 0.95rem 1.1rem;
        box-shadow: 0 2px 8px rgba(15, 23, 42, 0.04);
        height: 100%;
    }}
    .kpi-card.blue {{ border-top-color: {DEPI_BLUE}; }}
    .kpi-card.gold {{ border-top-color: {DEPI_GOLD}; }}
    .kpi-card.teal {{ border-top-color: {DEPI_TEAL}; }}
    .kpi-label {{
        font-size: 0.78rem;
        font-weight: 700;
        text-transform: uppercase;
        color: #64748B;
        letter-spacing: 0.04em;
    }}
    .kpi-value {{
        font-size: 1.75rem;
        font-weight: 800;
        color: {DEPI_INK};
        margin: 0.2rem 0;
    }}
    .kpi-delta {{
        font-size: 0.82rem;
        color: {DEPI_GREEN};
        font-weight: 600;
    }}
    .insight-box {{
        background: #ECFDF5;
        border-left: 5px solid {DEPI_GREEN};
        border-radius: 8px;
        padding: 0.9rem 1.1rem;
        margin-top: 0.6rem;
        margin-bottom: 0.8rem;
        color: #0F172A;
        font-size: 0.93rem;
    }}
    .insight-box.gold {{
        background: #FEFCE8;
        border-left-color: {DEPI_GOLD};
    }}
    .insight-box.blue {{
        background: #EFF6FF;
        border-left-color: {DEPI_BLUE};
    }}
    [data-testid="stSidebar"] {{
        background-color: #FFFFFF;
        border-right: 1px solid #E2E8F0;
    }}
    </style>
    """,
    unsafe_allow_html=True,
)


# ---------------------------------------------------------------------------
# DATA LOADING (CACHED & GOVERNED — 1.97 MB TOTAL)
# ---------------------------------------------------------------------------
DATA_DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "data")


@st.cache_data(show_spinner=False)
def load_all_data():
    country_recent = pd.read_csv(os.path.join(DATA_DIR, "country_crops_recent.csv.gz"))
    regions_yearly = pd.read_csv(os.path.join(DATA_DIR, "world_regions_yearly.csv.gz"))
    egypt_hist = pd.read_csv(os.path.join(DATA_DIR, "egypt_complete_history.csv.gz"))
    livestock = pd.read_csv(os.path.join(DATA_DIR, "livestock_bio.csv.gz"))
    forecast_hist = pd.read_csv(os.path.join(DATA_DIR, "forecast_historical_1961_2024.csv"))
    forecast_2030 = pd.read_csv(os.path.join(DATA_DIR, "FAO_Predictions_2025_2030.csv"))
    q_decade = pd.read_csv(os.path.join(DATA_DIR, "quality_by_decade.csv"))
    q_area = pd.read_csv(os.path.join(DATA_DIR, "quality_by_area.csv.gz"))
    q_item = pd.read_csv(os.path.join(DATA_DIR, "quality_by_item.csv"))
    return {
        "country_recent": country_recent,
        "regions_yearly": regions_yearly,
        "egypt_hist": egypt_hist,
        "livestock": livestock,
        "forecast_hist": forecast_hist,
        "forecast_2030": forecast_2030,
        "q_decade": q_decade,
        "q_area": q_area,
        "q_item": q_item,
    }


def fmt_num(val, suffix=""):
    if pd.isna(val):
        return "N/A"
    abs_v = abs(val)
    if abs_v >= 1e9:
        return f"{val/1e9:.2f}B{suffix}"
    if abs_v >= 1e6:
        return f"{val/1e6:.2f}M{suffix}"
    if abs_v >= 1e3:
        return f"{val/1e3:.1f}K{suffix}"
    return f"{val:,.1f}{suffix}"


def kpi_card(col, label, value, delta="", accent=""):
    col.markdown(
        f"""
        <div class="kpi-card {accent}">
            <div class="kpi-label">{label}</div>
            <div class="kpi-value">{value}</div>
            <div class="kpi-delta">{delta}</div>
        </div>
        """,
        unsafe_allow_html=True,
    )


def style_plotly(fig, height=400):
    fig.update_layout(
        height=height,
        margin=dict(l=20, r=20, t=42, b=24),
        paper_bgcolor="#FFFFFF",
        plot_bgcolor="#FFFFFF",
        font=dict(family="Segoe UI, sans-serif", color=DEPI_INK, size=12),
        title_font=dict(size=15, color=DEPI_INK),
    )
    fig.update_xaxes(showgrid=False, linecolor="#CBD5E1")
    fig.update_yaxes(gridcolor="#F1F5F9", linecolor="#CBD5E1")
    return fig


data = load_all_data()


# ---------------------------------------------------------------------------
# SIDEBAR NAVIGATION & TEAM IDENTITY
# ---------------------------------------------------------------------------
with st.sidebar:
    st.markdown(
        f"""
        <div style="text-align:center; padding: 0.6rem 0 0.8rem 0; border-bottom: 2px solid {DEPI_GREEN}; margin-bottom: 0.8rem;">
            <div style="font-size: 2rem;">🌾</div>
            <div style="font-size: 1.05rem; font-weight: 800; color: {DEPI_GREEN};">FAO Agricultural Intelligence</div>
            <div style="font-size: 0.78rem; color: #64748B; font-weight: 600;">DEPI Graduation Project • Team ID: 139</div>
        </div>
        """,
        unsafe_allow_html=True,
    )

    page = st.radio(
        "Analytical Pillars",
        [
            "🏠 1. Global Overview & CR5",
            "📈 2. Historical Dynamics & Shocks",
            "🌱 3. Land vs. Yield & Opportunities",
            "🐄 4. Livestock Bio-Productivity",
            "🇪🇬 5. Regions, Blocs & Egypt Spotlight",
            "🛡️ 6. Data Governance & Quality",
            "🔮 7. 2025–2030 Forecast & Simulator",
            "🏆 8. Egypt Agricultural Performance",
        ],
        label_visibility="collapsed",
    )

    st.markdown("---")
    st.markdown("**Dataset Governance Summary**")
    st.caption("• Source: UN FAO (1961–2024 · 64 Years)")
    st.caption("• Warehouse: 4,209,110 Governed Rows")
    st.caption("• Anti-Double-Counting: Active (Primary Crops & Countries Isolated)")
    st.markdown("---")
    st.markdown("**Mentor & Supervisor**")
    st.caption("Eng. Abdelrahman Ashour")
    st.markdown("**DEPI Team 139**")
    st.caption("Adham Hagag (Team Leader)")
    st.caption("Fares Alaa · Yahya Reda · Omar Mohamed")
    st.markdown(
        "[📂 GitHub Repository](https://github.com/adom0985/global-agricultural-production-analysis)"
    )


# ---------------------------------------------------------------------------
# HERO BANNER
# ---------------------------------------------------------------------------
st.markdown(
    """
    <div class="hero-banner">
        <div class="hero-badge">DEPI GRADUATION PROJECT  •  TEAM 139  •  GOVERNED FAO ANALYTICS (1961–2030)</div>
        <div class="hero-title">Global Agricultural Production Analysis</div>
        <div class="hero-sub">6-Pillar Governed Business Intelligence, Egypt Strategic Benchmarking & 2025–2030 Predictive Simulation</div>
    </div>
    """,
    unsafe_allow_html=True,
)


# ===========================================================================
# PAGE 1: GLOBAL OVERVIEW & PARETO CR5
# ===========================================================================
if page.startswith("🏠"):
    df_cr = data["country_recent"]
    crops = sorted(df_cr[df_cr["Element"] == "Production"]["Item"].unique())
    default_crop_idx = crops.index("Wheat") if "Wheat" in crops else 0
    years = sorted(df_cr["Year"].unique(), reverse=True)

    f1, f2, f3 = st.columns([2.2, 1.2, 2.6])
    sel_crop = f1.selectbox("Select Primary Commodity", crops, index=default_crop_idx)
    sel_year = f2.selectbox("Benchmark Year", years, index=0)
    f3.markdown(
        '<div class="insight-box" style="margin-top:0.1rem; padding:0.55rem 0.9rem;">'
        '<b>Governance Active:</b> Excludes Regions & China Total aggregates to prevent double-counting.</div>',
        unsafe_allow_html=True,
    )

    sub = df_cr[
        (df_cr["Item"] == sel_crop) & (df_cr["Year"] == sel_year) &
        (df_cr["Element"] == "Production") & (df_cr["Unit"] == "t")
    ].copy()
    sub = sub.sort_values("Value", ascending=False).reset_index(drop=True)
    sub["Rank"] = sub.index + 1

    # World exact total from regions_yearly if available, else sum of countries
    world_df = data["regions_yearly"]
    w_match = world_df[
        (world_df["Area"] == "World") & (world_df["Item"] == sel_crop) &
        (world_df["Year"] == sel_year) & (world_df["Element"] == "Production")
    ]
    world_total = float(w_match["Value"].iloc[0]) if len(w_match) else float(sub["Value"].sum())
    top5_sum = float(sub.head(5)["Value"].sum())
    cr5_pct = (top5_sum / world_total * 100) if world_total > 0 else 0.0
    leader = sub.iloc[0] if len(sub) else None
    eg_row = sub[sub["Area"] == "Egypt"]

    c1, c2, c3, c4 = st.columns(4)
    kpi_card(c1, f"World {sel_crop} ({sel_year})", fmt_num(world_total, " t"), "Governed Area='World' Total", "")
    kpi_card(c2, "Market Risk Index (CR5)", f"{cr5_pct:.1f}%", "Top 5 Countries Share of World", "blue")
    kpi_card(
        c3,
        "#1 Global Producer",
        leader["Area"] if leader is not None else "N/A",
        fmt_num(leader["Value"], " t") if leader is not None else "",
        "teal",
    )
    if len(eg_row):
        kpi_card(
            c4,
            f"Egypt Rank ({sel_crop})",
            f"#{int(eg_row['Rank'].iloc[0])}",
            f"{fmt_num(eg_row['Value'].iloc[0], ' t')} ({eg_row['Value'].iloc[0]/world_total*100:.2f}% share)",
            "gold",
        )
    else:
        kpi_card(c4, f"Egypt ({sel_crop})", "Not Ranked", "No recorded production in year", "gold")

    st.markdown("<br>", unsafe_allow_html=True)
    col_map, col_pareto = st.columns([1.15, 1.0])

    with col_map:
        map_df = sub.copy()
        map_df["Map_Area"] = map_df["Area"].replace({
            "China, mainland": "China",
            "United States of America": "United States",
            "Russian Federation": "Russia",
            "Iran (Islamic Republic of)": "Iran",
            "Türkiye": "Turkey",
            "Viet Nam": "Vietnam",
        })
        fig_map = px.choropleth(
            map_df,
            locations="Map_Area",
            locationmode="country names",
            color="Value",
            hover_name="Area",
            hover_data={"Rank": True, "Value": ":,.0f", "Map_Area": False},
            color_continuous_scale=["#ECFDF5", "#34D399", "#0FAB7D", "#047954", "#064E3B"],
            title=f"Global Production Footprint — {sel_crop} ({sel_year})",
        )
        fig_map.update_geos(showframe=False, showcoastlines=True, coastlinecolor="#CBD5E1", projection_type="natural earth")
        style_plotly(fig_map, height=420)
        st.plotly_chart(fig_map, use_container_width=True)

    with col_pareto:
        top10 = sub.head(10).copy()
        top10["Share %"] = top10["Value"] / world_total * 100
        top10["Cum Share %"] = top10["Share %"].cumsum()
        fig_p = go.Figure()
        fig_p.add_trace(
            go.Bar(
                x=top10["Area"],
                y=top10["Value"] / 1e6,
                name="Production (M t)",
                marker_color=[DEPI_GOLD if a == "Egypt" else DEPI_GREEN for a in top10["Area"]],
                text=[f"{v/1e6:.1f}M" for v in top10["Value"]],
                textposition="outside",
            )
        )
        fig_p.add_trace(
            go.Scatter(
                x=top10["Area"],
                y=top10["Cum Share %"],
                name="Cumulative World %",
                yaxis="y2",
                mode="lines+markers",
                line=dict(color=DEPI_BLUE, width=2.8),
                marker=dict(size=7),
            )
        )
        fig_p.update_layout(
            title=f"Pareto Concentration (Top 10 Countries — {sel_crop})",
            yaxis=dict(title="Production (Million Tonnes)"),
            yaxis2=dict(title="Cumulative World Share (%)", overlaying="y", side="right", range=[0, 105]),
            legend=dict(orientation="h", yanchor="bottom", y=1.02, xanchor="right", x=1),
        )
        style_plotly(fig_p, height=420)
        st.plotly_chart(fig_p, use_container_width=True)

    # Bottom: CR5 Risk Benchmark across Major Commodities (2024)
    st.markdown("### Major Commodity Geopolitical Concentration (CR5 — 2024)")
    key_cr5_crops = ["Soya beans", "Sugar cane", "Maize (corn)", "Rice", "Wheat", "Potatoes", "Tomatoes"]
    cr5_rows = []
    for c_name in key_cr5_crops:
        cs = df_cr[(df_cr["Item"] == c_name) & (df_cr["Year"] == 2024) & (df_cr["Element"] == "Production")].sort_values("Value", ascending=False)
        wm = world_df[(world_df["Area"] == "World") & (world_df["Item"] == c_name) & (world_df["Year"] == 2024) & (world_df["Element"] == "Production")]
        wt = float(wm["Value"].iloc[0]) if len(wm) else float(cs["Value"].sum())
        if wt > 0 and len(cs) >= 5:
            cr5_rows.append({
                "Commodity": c_name,
                "CR5 Share (%)": round(cs.head(5)["Value"].sum() / wt * 100, 2),
                "Top Producer": cs.iloc[0]["Area"],
                "World 2024 (M t)": round(wt / 1e6, 1),
            })
    cr5_df = pd.DataFrame(cr5_rows).sort_values("CR5 Share (%)", ascending=True)
    fig_cr5 = px.bar(
        cr5_df,
        x="CR5 Share (%)",
        y="Commodity",
        orientation="h",
        text="CR5 Share (%)",
        hover_data=["Top Producer", "World 2024 (M t)"],
        color="CR5 Share (%)",
        color_continuous_scale=[DEPI_TEAL, DEPI_BLUE, DEPI_GOLD],
        title="Top-5 Country Control Across Strategic Global Commodities (2024)",
    )
    fig_cr5.update_traces(texttemplate="%{text:.1f}%", textposition="outside")
    fig_cr5.update_layout(coloraxis_showscale=False, xaxis_range=[0, 100])
    style_plotly(fig_cr5, height=340)
    st.plotly_chart(fig_cr5, use_container_width=True)


# ===========================================================================
# PAGE 2: HISTORICAL DYNAMICS & SHOCKS
# ===========================================================================
elif page.startswith("📈"):
    df_ry = data["regions_yearly"]
    crops = sorted(df_ry[df_ry["Element"] == "Production"]["Item"].unique())
    areas_avail = sorted(df_ry["Area"].unique())

    c1, c2, c3 = st.columns([1.6, 2.4, 1.6])
    sel_crop = c1.selectbox("Commodity", crops, index=crops.index("Wheat") if "Wheat" in crops else 0)
    default_areas = [a for a in ["Egypt", "Morocco", "Algeria", "Saudi Arabia", "World"] if a in areas_avail]
    sel_areas = c2.multiselect("Countries / Regions to Compare", areas_avail, default=default_areas[:4])
    yr_range = c3.slider("Year Range", 1961, 2024, (1961, 2024))

    sub = df_ry[
        (df_ry["Item"] == sel_crop) &
        (df_ry["Element"] == "Production") &
        (df_ry["Area"].isin(sel_areas)) &
        (df_ry["Year"].between(yr_range[0], yr_range[1]))
    ].sort_values(["Area", "Year"])

    if len(sub):
        sub["YoY %"] = sub.groupby("Area")["Value"].pct_change() * 100
        shocks = sub[sub["YoY %"] <= -25].sort_values("YoY %")

        k1, k2, k3 = st.columns(3)
        # Multiplier for first selected non-World or World
        primary_a = sel_areas[0]
        pa = sub[sub["Area"] == primary_a]
        mult = (pa["Value"].iloc[-1] / pa["Value"].iloc[0]) if len(pa) >= 2 and pa["Value"].iloc[0] > 0 else np.nan
        n_yrs = (pa["Year"].iloc[-1] - pa["Year"].iloc[0]) if len(pa) >= 2 else 0
        cagr = ((mult ** (1 / n_yrs)) - 1) * 100 if pd.notna(mult) and n_yrs > 0 else np.nan
        kpi_card(k1, f"{primary_a} Multiplier", f"{mult:.2f}x" if pd.notna(mult) else "N/A", f"{yr_range[0]} → {yr_range[1]}", "")
        kpi_card(k2, f"{primary_a} Annual CAGR", f"{cagr:.2f}%" if pd.notna(cagr) else "N/A", "Compound Annual Growth Rate", "blue")
        worst = shocks.iloc[0] if len(shocks) else None
        kpi_card(
            k3,
            "Severe Shock Alert (≤ -25%)",
            f"{worst['YoY %']:.1f}%" if worst is not None else "None",
            f"{worst['Area']} ({int(worst['Year'])})" if worst is not None else "Stable across selected range",
            "gold",
        )

        st.markdown("<br>", unsafe_allow_html=True)
        col_l, col_r = st.columns([1.3, 1.0])
        with col_l:
            fig_t = px.line(
                sub,
                x="Year",
                y=sub["Value"] / 1e6,
                color="Area",
                color_discrete_sequence=[DEPI_GREEN, DEPI_BLUE, DEPI_GOLD, DEPI_TEAL, "#7C3AED", "#DC2626"],
                title=f"{sel_crop} Production Trajectory ({yr_range[0]}–{yr_range[1]})",
                labels={"y": "Production (Million Tonnes)"},
            )
            fig_t.update_traces(line=dict(width=2.6))
            style_plotly(fig_t, height=410)
            st.plotly_chart(fig_t, use_container_width=True)

        with col_r:
            fig_yoy = px.bar(
                sub.dropna(subset=["YoY %"]),
                x="Year",
                y="YoY %",
                color="Area",
                barmode="group",
                color_discrete_sequence=[DEPI_GREEN, DEPI_BLUE, DEPI_GOLD, DEPI_TEAL],
                title="Annual YoY Volatility & Climate Shock Events (%)",
            )
            fig_yoy.add_hline(y=-25, line_dash="dash", line_color=DEPI_RED, annotation_text="Shock Threshold (-25%)")
            style_plotly(fig_yoy, height=410)
            st.plotly_chart(fig_yoy, use_container_width=True)

        if len(shocks):
            st.markdown("#### Detected Severe Agricultural Shocks (YoY Drop ≥ 25%)")
            st.dataframe(
                shocks[["Area", "Year", "Value", "YoY %"]].head(12).style.format({"Value": "{:,.0f}", "YoY %": "{:.2f}%"}),
                use_container_width=True,
                hide_index=True,
            )
    else:
        st.info("Select at least one country/region to display historical trends.")


# ===========================================================================
# PAGE 3: LAND VS YIELD & OPPORTUNITY QUADRANT
# ===========================================================================
elif page.startswith("🌱"):
    df_cr = data["country_recent"]
    crops = sorted(df_cr[df_cr["Element"] == "Yield"]["Item"].unique())
    c1, c2 = st.columns([1.8, 3.2])
    sel_crop = c1.selectbox("Select Crop for Yield vs. Land Analysis", crops, index=crops.index("Wheat") if "Wheat" in crops else 0)
    c2.markdown(
        '<div class="insight-box blue" style="margin-top:0.1rem; padding:0.55rem 0.9rem;">'
        '<b>Opportunity Quadrant:</b> Countries in the <b>Bottom-Right</b> hold above-average farmland yet below-average yield — highest global agritech upside!</div>',
        unsafe_allow_html=True,
    )

    y24 = df_cr[(df_cr["Item"] == sel_crop) & (df_cr["Year"] == 2024)]
    piv = y24.pivot_table(index="Area", columns="Element", values="Value", aggfunc="first").reset_index()

    if "Area harvested" in piv.columns and "Yield" in piv.columns:
        piv = piv.dropna(subset=["Area harvested", "Yield"])
        piv = piv[piv["Area harvested"] >= 50_000]  # Major producers (>=50k ha)
        avg_area = piv["Area harvested"].mean()
        avg_yield = piv["Yield"].mean()
        piv["Quadrant"] = np.where(
            (piv["Area harvested"] >= avg_area) & (piv["Yield"] < avg_yield),
            "Opportunity Zone (High Area, Low Yield)",
            np.where(
                (piv["Area harvested"] >= avg_area) & (piv["Yield"] >= avg_yield),
                "Global Powerhouses (High Area & Yield)",
                np.where(piv["Yield"] >= avg_yield, "Intensive Efficiency Leaders", "Small-Scale / Developing"),
            ),
        )
        opp_count = int((piv["Quadrant"] == "Opportunity Zone (High Area, Low Yield)").sum())
        eg_q = piv[piv["Area"] == "Egypt"]

        k1, k2, k3, k4 = st.columns(4)
        kpi_card(k1, "Major Producers (≥50k ha)", f"{len(piv)}", f"Analyzed for {sel_crop} (2024)", "")
        kpi_card(k2, "Avg Major-Producer Yield", f"{avg_yield:,.0f} kg/ha", "Benchmark Threshold", "blue")
        kpi_card(k3, "Opportunity Quadrant", f"{opp_count} Nations", "High Land + Below-Avg Yield", "gold")
        if len(eg_q):
            eg_y = float(eg_q["Yield"].iloc[0])
            eg_rk = int((piv["Yield"] > eg_y).sum() + 1)
            kpi_card(k4, f"Egypt {sel_crop} Yield", f"{eg_y:,.0f} kg/ha", f"Rank #{eg_rk} among major producers", "teal")
        else:
            kpi_card(k4, "Egypt Yield", "N/A", "Below 50k ha threshold", "teal")

        st.markdown("<br>", unsafe_allow_html=True)
        col1, col2 = st.columns([1.35, 1.0])
        with col1:
            fig_q = px.scatter(
                piv,
                x="Area harvested",
                y="Yield",
                size="Production" if "Production" in piv.columns else None,
                color="Quadrant",
                hover_name="Area",
                text=np.where(piv["Area"].isin(["Egypt", "Russian Federation", "China, mainland", "India", "United States of America", "France", "Kazakhstan", "Brazil"]), piv["Area"], ""),
                color_discrete_map={
                    "Opportunity Zone (High Area, Low Yield)": DEPI_GOLD,
                    "Global Powerhouses (High Area & Yield)": DEPI_GREEN,
                    "Intensive Efficiency Leaders": DEPI_TEAL,
                    "Small-Scale / Developing": "#94A3B8",
                },
                title=f"Global Opportunity Quadrant — {sel_crop} (2024, Producers ≥50k ha)",
                labels={"Area harvested": "Harvested Area (ha)", "Yield": "Crop Yield (kg/ha)"},
            )
            fig_q.add_vline(x=avg_area, line_dash="dash", line_color="#64748B")
            fig_q.add_hline(y=avg_yield, line_dash="dash", line_color="#64748B")
            fig_q.update_traces(textposition="top center", textfont_size=10)
            style_plotly(fig_q, height=440)
            st.plotly_chart(fig_q, use_container_width=True)

        with col2:
            top_y = piv.sort_values("Yield", ascending=False).head(12).sort_values("Yield", ascending=True)
            fig_ty = px.bar(
                top_y,
                x="Yield",
                y="Area",
                orientation="h",
                text=top_y["Yield"].map(lambda v: f"{v:,.0f}"),
                title=f"Top Yield Efficiency Leaders — {sel_crop} (kg/ha)",
            )
            fig_ty.update_traces(
                marker_color=[DEPI_GOLD if a == "Egypt" else DEPI_GREEN for a in top_y["Area"]],
                textposition="outside",
            )
            style_plotly(fig_ty, height=440)
            st.plotly_chart(fig_ty, use_container_width=True)
    else:
        st.info("Yield & Area harvested data not jointly available for this commodity.")


# ===========================================================================
# PAGE 4: LIVESTOCK BIO-PRODUCTIVITY
# ===========================================================================
elif page.startswith("🐄"):
    df_lv = data["livestock"]

    st.markdown(
        '<div class="insight-box gold">'
        '<b>Egypt Livestock Productivity Paradox (2024):</b> Egypt ranks <b>#6 globally</b> in Egg Laying Rate (356 eggs/hen) '
        'and <b>#37</b> in Cattle Carcass Weight (277 kg), yet drops to <b>#66</b> in Cow Milk Yield (2,982 kg/cow vs. 12,934 kg in Saudi Arabia & 13,725 kg in Israel). '
        'Closing this dairy bio-productivity gap is Egypt\'s highest-ROI agricultural opportunity.</div>',
        unsafe_allow_html=True,
    )

    metrics_map = {
        "Cow Milk Yield (kg/cow)": ("Raw milk of cattle", "Yield/Carcass Weight", "kg/An"),
        "Egg Laying Rate (eggs/hen)": ("Hen eggs in shell, fresh", "Yield", "No/An"),
        "Cattle Carcass Weight (kg/animal)": ("Meat of cattle with the bone, fresh or chilled", "Yield/Carcass Weight", "kg/An"),
    }
    sel_m = st.selectbox("Select Bio-Productivity Indicator (2024)", list(metrics_map.keys()))
    m_item, m_elem, m_unit = metrics_map[sel_m]

    sub = df_lv[
        (df_lv["Item"] == m_item) &
        (df_lv["Element"] == m_elem) &
        (df_lv["Unit"] == m_unit) &
        (df_lv["Year"] == 2024)
    ].copy()
    # Clean unit conversions if Yield is in 100mg/An or kg/An — inspect raw values directly
    sub = sub.sort_values("Value", ascending=False).reset_index(drop=True)
    sub["Rank"] = sub.index + 1

    eg_lv = sub[sub["Area"] == "Egypt"]
    world_med = sub["Value"].median() if len(sub) else np.nan
    top_country = sub.iloc[0] if len(sub) else None

    k1, k2, k3, k4 = st.columns(4)
    kpi_card(k1, "Global #1 Leader", top_country["Area"] if top_country is not None else "N/A",
             f"{top_country['Value']:,.1f} {top_country['Unit']}" if top_country is not None else "", "")
    kpi_card(k2, "Global Median", f"{world_med:,.1f}" if pd.notna(world_med) else "N/A", "Across reporting nations", "blue")
    if len(eg_lv):
        kpi_card(k3, "Egypt Value (2024)", f"{eg_lv['Value'].iloc[0]:,.1f}", f"Unit: {eg_lv['Unit'].iloc[0]}", "gold")
        kpi_card(k4, "Egypt Global Rank", f"#{int(eg_lv['Rank'].iloc[0])}", f"Out of {len(sub)} countries", "teal")
    else:
        kpi_card(k3, "Egypt Value", "N/A", "", "gold")
        kpi_card(k4, "Egypt Rank", "N/A", "", "teal")

    st.markdown("<br>", unsafe_allow_html=True)
    c1, c2 = st.columns(2)
    with c1:
        top15 = sub.head(15).copy()
        if len(eg_lv) and "Egypt" not in top15["Area"].values:
            top15 = pd.concat([top15.head(14), eg_lv], ignore_index=True)
        top15 = top15.sort_values("Value", ascending=True)
        fig_lv = px.bar(
            top15,
            x="Value",
            y="Area",
            orientation="h",
            text=top15["Value"].map(lambda v: f"{v:,.0f}"),
            title=f"Global Leaders vs. Egypt — {sel_m}",
        )
        fig_lv.update_traces(
            marker_color=[DEPI_GOLD if a == "Egypt" else DEPI_GREEN for a in top15["Area"]],
            textposition="outside",
        )
        style_plotly(fig_lv, height=430)
        st.plotly_chart(fig_lv, use_container_width=True)

    with c2:
        peers = ["Egypt", "Saudi Arabia", "Israel", "United States of America", "Netherlands", "Denmark", "Brazil", "India", "Morocco"]
        psub = sub[sub["Area"].isin(peers)].sort_values("Value", ascending=True)
        fig_p = px.bar(
            psub,
            x="Value",
            y="Area",
            orientation="h",
            text=psub["Value"].map(lambda v: f"{v:,.0f}"),
            title=f"Egypt vs. Regional & Global Benchmarks — {sel_m}",
        )
        fig_p.update_traces(
            marker_color=[DEPI_GOLD if a == "Egypt" else DEPI_BLUE for a in psub["Area"]],
            textposition="outside",
        )
        style_plotly(fig_p, height=430)
        st.plotly_chart(fig_p, use_container_width=True)


# ===========================================================================
# PAGE 5: REGIONS, BLOCS & EGYPT SPOTLIGHT
# ===========================================================================
elif page.startswith("🇪🇬"):
    df_ry = data["regions_yearly"]
    df_eg = data["egypt_hist"]

    tab1, tab2 = st.tabs(["🇪🇬 Egypt Complete Profile (1961–2024)", "🌍 Continental Shift & Economic Blocs"])

    with tab1:
        eg_crops = sorted(df_eg[df_eg["Is_Primary"] & (df_eg["Element"] == "Production")]["Item"].unique())
        sel_eg_crop = st.selectbox(
            "Inspect Any Egyptian Primary Commodity (Full 1961–2024 History)",
            eg_crops,
            index=eg_crops.index("Wheat") if "Wheat" in eg_crops else 0,
        )
        ec = df_eg[df_eg["Item"] == sel_eg_crop].sort_values("Year")
        ec_prod = ec[(ec["Element"] == "Production") & (ec["Unit"] == "t")]
        ec_yield = ec[ec["Element"] == "Yield"]
        ec_area = ec[ec["Element"] == "Area harvested"]

        k1, k2, k3, k4 = st.columns(4)
        p24 = ec_prod[ec_prod["Year"] == 2024]["Value"].iloc[0] if len(ec_prod[ec_prod["Year"] == 2024]) else np.nan
        p61 = ec_prod[ec_prod["Year"] == 1961]["Value"].iloc[0] if len(ec_prod[ec_prod["Year"] == 1961]) else np.nan
        mult = p24 / p61 if pd.notna(p24) and pd.notna(p61) and p61 > 0 else np.nan
        y24 = ec_yield[ec_yield["Year"] == 2024]["Value"].iloc[0] if len(ec_yield[ec_yield["Year"] == 2024]) else np.nan
        a24 = ec_area[ec_area["Year"] == 2024]["Value"].iloc[0] if len(ec_area[ec_area["Year"] == 2024]) else np.nan

        kpi_card(k1, f"Egypt {sel_eg_crop} (2024)", fmt_num(p24, " t"), "Latest Annual Production", "")
        kpi_card(k2, "64-Year Multiplier", f"{mult:.2f}x" if pd.notna(mult) else "N/A", "1961 → 2024 Growth", "gold")
        kpi_card(k3, "2024 Yield Efficiency", f"{y24:,.0f} kg/ha" if pd.notna(y24) else "N/A", "Vertical Productivity", "teal")
        kpi_card(k4, "2024 Harvested Area", fmt_num(a24, " ha") if pd.notna(a24) else "N/A", "Land Footprint", "blue")

        st.markdown("<br>", unsafe_allow_html=True)
        col_a, col_b = st.columns(2)
        with col_a:
            fig_ep = px.area(
                ec_prod,
                x="Year",
                y=ec_prod["Value"] / 1e6,
                title=f"Egypt {sel_eg_crop} — Production (1961–2024)",
                labels={"y": "Million Tonnes"},
            )
            fig_ep.update_traces(line_color=DEPI_GREEN, fillcolor="rgba(4,121,84,0.18)")
            style_plotly(fig_ep, height=380)
            st.plotly_chart(fig_ep, use_container_width=True)

        with col_b:
            if len(ec_yield):
                fig_ey = px.line(
                    ec_yield,
                    x="Year",
                    y="Value",
                    title=f"Egypt {sel_eg_crop} — Yield Trajectory (kg/ha)",
                    labels={"Value": "Yield (kg/ha)"},
                )
                fig_ey.update_traces(line=dict(color=DEPI_BLUE, width=2.8))
                style_plotly(fig_ey, height=380)
                st.plotly_chart(fig_ey, use_container_width=True)
            else:
                st.info("Yield series not applicable for this commodity.")

        st.download_button(
            f"⬇️ Download Egypt {sel_eg_crop} Historical CSV",
            ec.to_csv(index=False).encode("utf-8"),
            file_name=f"egypt_{sel_eg_crop.lower().replace(' ', '_')}_1961_2024.csv",
            mime="text/csv",
        )

    with tab2:
        conts = ["Asia", "Americas", "Europe", "Africa", "Oceania"]
        c_df = df_ry[(df_ry["Area"].isin(conts)) & (df_ry["Element"] == "Production")].groupby(["Year", "Area"], as_index=False)["Value"].sum()
        fig_c = px.area(
            c_df,
            x="Year",
            y=c_df["Value"] / 1e9,
            color="Area",
            color_discrete_sequence=[DEPI_GREEN, DEPI_BLUE, DEPI_GOLD, DEPI_TEAL, "#64748B"],
            title="Continental Agricultural Power Shift (1961–2024 — Top 35 Primary Commodities)",
            labels={"y": "Production (Billion Tonnes)"},
        )
        style_plotly(fig_c, height=400)
        st.plotly_chart(fig_c, use_container_width=True)

        blocs = ["European Union (27)", "Least Developed Countries", "Land Locked Developing Countries", "Small Island Developing States", "World"]
        b_crop = st.selectbox("Compare Bloc Yield Disparity (2024)", ["Wheat", "Maize (corn)", "Tomatoes", "Potatoes", "Rice"])
        b_df = df_ry[(df_ry["Area"].isin(blocs)) & (df_ry["Item"] == b_crop) & (df_ry["Element"] == "Yield") & (df_ry["Year"] == 2024)]
        fig_b = px.bar(
            b_df.sort_values("Value", ascending=True),
            x="Value",
            y="Area",
            orientation="h",
            text=b_df.sort_values("Value", ascending=True)["Value"].map(lambda v: f"{v:,.0f}"),
            title=f"Economic Bloc Yield Disparity — {b_crop} (2024, kg/ha)",
            color="Area",
            color_discrete_sequence=[DEPI_BLUE, DEPI_GOLD, DEPI_TEAL, DEPI_GREEN, "#64748B"],
        )
        fig_b.update_traces(textposition="outside")
        fig_b.update_layout(showlegend=False)
        style_plotly(fig_b, height=350)
        st.plotly_chart(fig_b, use_container_width=True)


# ===========================================================================
# PAGE 6: DATA GOVERNANCE & QUALITY AUDIT
# ===========================================================================
elif page.startswith("🛡️"):
    q_dec = data["q_decade"]
    q_area = data["q_area"]
    q_item = data["q_item"]

    flag_labels = {
        "A": "A · Official Figure",
        "E": "E · Estimated Value",
        "I": "I · Imputed by Agency",
        "X": "X · External Org.",
        "M": "M · Missing (Data Cannot Exist)",
    }
    totals = q_dec.groupby("Flag", as_index=False)["Count"].sum()
    grand_total = int(totals["Count"].sum())
    off_cnt = int(totals[totals["Flag"] == "A"]["Count"].sum())
    est_cnt = int(totals[totals["Flag"] == "E"]["Count"].sum())
    mis_cnt = int(totals[totals["Flag"] == "M"]["Count"].sum())

    k1, k2, k3, k4 = st.columns(4)
    kpi_card(k1, "Total Audited Records", f"{grand_total:,}", "100% of FAO Fact_Production", "")
    kpi_card(k2, "Official Reliability (Flag A)", f"{off_cnt/grand_total*100:.2f}%", f"{off_cnt:,} official rows", "teal")
    kpi_card(k3, "Estimated Share (Flag E)", f"{est_cnt/grand_total*100:.2f}%", f"{est_cnt:,} FAO estimates", "gold")
    kpi_card(k4, "Verified Missing (Flag M)", f"{mis_cnt/grand_total*100:.2f}%", f"{mis_cnt:,} exact Nulls (0 silent loss)", "blue")

    st.markdown("<br>", unsafe_allow_html=True)
    c1, c2 = st.columns([1.0, 1.25])
    with c1:
        totals["Label"] = totals["Flag"].map(flag_labels).fillna(totals["Flag"])
        fig_d = px.pie(
            totals,
            names="Label",
            values="Count",
            hole=0.52,
            color="Flag",
            color_discrete_map={"A": DEPI_GREEN, "E": DEPI_GOLD, "I": DEPI_BLUE, "X": DEPI_TEAL, "M": "#94A3B8"},
            title="Global Data Quality Flag Distribution (4.21M Rows)",
        )
        style_plotly(fig_d, height=390)
        st.plotly_chart(fig_d, use_container_width=True)

    with c2:
        dec_piv = q_dec.pivot_table(index="Decade", columns="Flag", values="Count", aggfunc="sum", fill_value=0)
        dec_piv["Official %"] = dec_piv["A"] / dec_piv.sum(axis=1) * 100
        dec_df = dec_piv.reset_index()
        fig_dt = px.line(
            dec_df,
            x="Decade",
            y="Official %",
            markers=True,
            text=dec_df["Official %"].map(lambda v: f"{v:.1f}%"),
            title="Official Statistical Reporting Reliability by Decade (1960s–2020s)",
        )
        fig_dt.update_traces(line=dict(color=DEPI_GREEN, width=3), marker=dict(size=9), textposition="top center")
        fig_dt.update_yaxes(range=[36, 54])
        style_plotly(fig_dt, height=390)
        st.plotly_chart(fig_dt, use_container_width=True)

    st.markdown(
        '<div class="insight-box blue">'
        '<b>Explicit Analytical Boundaries (Scientific Honesty):</b> This governed dataset measures physical agricultural production, harvested area, crop yield, and livestock counts/bio-productivity. '
        'It intentionally does <b>NOT</b> contain market prices, trade (imports/exports), domestic consumption, population, or meteorological rainfall series — ensuring zero unverified claims on food self-sufficiency or pricing.</div>',
        unsafe_allow_html=True,
    )

    # Country Reliability Explorer
    a_piv = q_area.pivot_table(index="Area", columns="Flag", values="Count", aggfunc="sum", fill_value=0)
    a_piv["Total"] = a_piv.sum(axis=1)
    a_piv["Official %"] = a_piv.get("A", 0) / a_piv["Total"] * 100
    a_piv = a_piv[a_piv["Total"] >= 1000].reset_index()

    col_low, col_hi = st.columns(2)
    with col_low:
        low10 = a_piv.sort_values("Official %").head(10)
        fig_l = px.bar(
            low10, x="Official %", y="Area", orientation="h",
            text=low10["Official %"].map(lambda v: f"{v:.1f}%"),
            title="Lowest Official Reporting Reliability (Highest Estimate Reliance)",
        )
        fig_l.update_traces(marker_color=DEPI_GOLD, textposition="outside")
        style_plotly(fig_l, height=360)
        st.plotly_chart(fig_l, use_container_width=True)

    with col_hi:
        hi10 = a_piv.sort_values("Official %", ascending=False).head(10).sort_values("Official %")
        fig_h = px.bar(
            hi10, x="Official %", y="Area", orientation="h",
            text=hi10["Official %"].map(lambda v: f"{v:.1f}%"),
            title="Highest Official Reporting Reliability Countries",
        )
        fig_h.update_traces(marker_color=DEPI_GREEN, textposition="outside")
        style_plotly(fig_h, height=360)
        st.plotly_chart(fig_h, use_container_width=True)


# ===========================================================================
# PAGE 7: 2025-2030 FORECAST & WHAT-IF SIMULATOR
# ===========================================================================
elif page.startswith("🔮"):
    f_hist = data["forecast_hist"]
    f_pred = data["forecast_2030"]

    series_meta = {
        "World · Wheat Production (t)": ("World", "Wheat", "Production", 0.9716, 21_966_360, "+8.72M t/yr"),
        "Egypt · Wheat Production (t)": ("Egypt", "Wheat", "Production", 0.9248, 677_876, "+159.8K t/yr"),
        "Egypt · Maize (corn) Production (t)": ("Egypt", "Maize (corn)", "Production", 0.9219, 424_134, "+109.6K t/yr"),
        "Egypt · Rice Production (t)": ("Egypt", "Rice", "Production", 0.6676, 761_877, "+73.8K t/yr"),
        "Egypt · Wheat Yield (kg/ha)": ("Egypt", "Wheat", "Yield", 0.9130, 397.4, "+81.8 kg/ha/yr"),
    }

    c1, c2 = st.columns([2.0, 2.0])
    sel_s = c1.selectbox("Select Forecast Series (NumPy OLS 1961–2024 → 2030)", list(series_meta.keys()))
    boost_pct = c2.slider(
        "🚀 What-If Agritech / Policy Scenario Boost by 2030 (%)",
        min_value=-15,
        max_value=25,
        value=0,
        step=1,
        help="Simulate policy, irrigation, or genetics intervention impact on the 2025–2030 baseline trajectory.",
    )

    area, item, elem, r2, mae, slope_str = series_meta[sel_s]
    h_df = f_hist[(f_hist["Area"] == area) & (f_hist["Item"] == item) & (f_hist["Element"] == elem)].sort_values("Year")
    p_df = f_pred[(f_pred["Area"] == area) & (f_pred["Item"] == item) & (f_pred["Element"] == elem)].sort_values("Year").copy()

    # Apply progressive scenario boost from 2025 to 2030
    steps = np.linspace(1 / 6, 1.0, len(p_df))
    p_df["Scenario_Value"] = p_df["Predicted_Value"] * (1 + (boost_pct / 100.0) * steps)

    unit_div = 1e6 if elem == "Production" else 1.0
    unit_lbl = "Million Tonnes" if elem == "Production" else "kg/ha"
    act_2024 = float(h_df[h_df["Year"] == 2024]["Value"].iloc[0]) if len(h_df) else np.nan
    pred_2030 = float(p_df[p_df["Year"] == 2030]["Predicted_Value"].iloc[0])
    scen_2030 = float(p_df[p_df["Year"] == 2030]["Scenario_Value"].iloc[0])

    k1, k2, k3, k4 = st.columns(4)
    kpi_card(k1, "Model Accuracy (R²)", f"{r2:.3f}", f"Slope: {slope_str}", "" if r2 >= 0.9 else "gold")
    kpi_card(k2, "2024 Actual", fmt_num(act_2024, " t" if elem == "Production" else " kg/ha"), "Latest Observed FAO Data", "blue")
    kpi_card(k3, "2030 OLS Baseline", fmt_num(pred_2030, " t" if elem == "Production" else " kg/ha"), f"MAE: {fmt_num(mae)}", "teal")
    kpi_card(
        k4,
        f"2030 Scenario ({boost_pct:+d}%)",
        fmt_num(scen_2030, " t" if elem == "Production" else " kg/ha"),
        f"Delta: {fmt_num(scen_2030 - pred_2030, ' t' if elem == 'Production' else ' kg/ha')}",
        "gold",
    )

    st.markdown("<br>", unsafe_allow_html=True)
    fig_f = go.Figure()
    # Historical
    fig_f.add_trace(
        go.Scatter(
            x=h_df["Year"],
            y=h_df["Value"] / unit_div,
            mode="lines",
            name="Historical Actual (1961–2024)",
            line=dict(color=DEPI_BLUE, width=2.4),
        )
    )
    # 95% CI Ribbon
    fig_f.add_trace(
        go.Scatter(
            x=list(p_df["Year"]) + list(p_df["Year"][::-1]),
            y=list(p_df["Upper_Bound_95"] / unit_div) + list((p_df["Lower_Bound_95"] / unit_div)[::-1]),
            fill="toself",
            fillcolor="rgba(15, 171, 125, 0.18)",
            line=dict(color="rgba(255,255,255,0)"),
            name="95% Confidence Band",
        )
    )
    # OLS Baseline Forecast
    fig_f.add_trace(
        go.Scatter(
            x=p_df["Year"],
            y=p_df["Predicted_Value"] / unit_div,
            mode="lines+markers",
            name="OLS Baseline Forecast (2025–2030)",
            line=dict(color=DEPI_GREEN, width=3, dash="dash"),
            marker=dict(size=7),
        )
    )
    # Interactive Scenario Curve if non-zero
    if boost_pct != 0:
        fig_f.add_trace(
            go.Scatter(
                x=p_df["Year"],
                y=p_df["Scenario_Value"] / unit_div,
                mode="lines+markers",
                name=f"What-If Scenario ({boost_pct:+d}% by 2030)",
                line=dict(color=DEPI_GOLD, width=3.2),
                marker=dict(size=8, symbol="diamond"),
            )
        )

    fig_f.add_vline(x=2024.5, line_dash="dot", line_color="#64748B", annotation_text="Forecast Horizon →")
    fig_f.update_layout(
        title=f"{sel_s} — 64-Year History & 2025–2030 OLS Projection",
        yaxis_title=unit_lbl,
        xaxis_title="Year",
        legend=dict(orientation="h", yanchor="bottom", y=1.02, xanchor="right", x=1),
    )
    style_plotly(fig_f, height=440)
    st.plotly_chart(fig_f, use_container_width=True)

    if item == "Rice":
        st.markdown(
            '<div class="insight-box gold">'
            '<b>Domain Discovery — Why Egypt Rice Shows R² = 0.668:</b> Unlike Wheat (R²=0.925) and Maize (R²=0.922), '
            'post-2008 Nile water-conservation regulations deliberately capped Egypt\'s rice cultivation area — creating policy-driven oscillations that our model exposes transparently.</div>',
            unsafe_allow_html=True,
        )

    st.markdown("#### 2025–2030 Forecast Data Table (with 95% Confidence Bounds)")
    disp_cols = ["Year", "Predicted_Value", "Lower_Bound_95", "Upper_Bound_95"]
    if boost_pct != 0:
        disp_cols.append("Scenario_Value")
    st.dataframe(
        p_df[disp_cols].style.format({c: "{:,.2f}" for c in disp_cols if c != "Year"}),
        use_container_width=True,
        hide_index=True,
    )
    st.download_button(
        "⬇️ Download Full 2025–2030 Predictions CSV",
        f_pred.to_csv(index=False).encode("utf-8"),
        file_name="FAO_Predictions_2025_2030.csv",
        mime="text/csv",
    )

# ===========================================================================
# PAGE 8: EGYPT AGRICULTURAL PERFORMANCE & ALL-TOOLS EXECUTIVE REPORT
# ===========================================================================
elif page.startswith("🏆"):
    st.markdown(
        "### 🇪🇬 Egypt Agricultural Performance — Strategic Gaps, All-Tools Insights & 2025–2030 Action Plan"
    )
    st.caption(
        "Synthesizes verified findings across SQL Server, Python OLS AI, Power BI, Tableau & Live Web App "
        "into concrete, executable recommendations for Egypt (2025–2030)."
    )

    # Offer PDF download if present in repo docs
    pdf_report_path = os.path.join(
        os.path.dirname(os.path.abspath(__file__)),
        "..", "docs", "Comprehensive_Insights_Recommendations_Report_Team139.pdf"
    )
    if os.path.exists(pdf_report_path):
        with open(pdf_report_path, "rb") as _pf:
            st.download_button(
                "📄 Download Full Official Insights & Recommendations Report (PDF)",
                _pf.read(),
                file_name="Comprehensive_Insights_Recommendations_Report_Team139.pdf",
                mime="application/pdf",
            )

    c1, c2, c3, c4 = st.columns(4)
    c1.metric("Top-10 Global Efficiency", "#3 · #4 · #6 · #9", "Cane · Rice · Eggs · Wheat")
    c2.metric("Cow Milk Yield Paradox", "2,982 kg/cow (#66)", "-4.34x vs Saudi Arabia (#2)", delta_color="inverse")
    c3.metric("Sugar Beet vs. Cane (2024)", "13.88M > 13.31M t", "Water-Smart Structural Win")
    c4.metric("2030 Egypt Wheat OLS", "10.89M t · 7,938 kg/ha", "R² = 0.925 / 0.913")

    col_l, col_r = st.columns(2)
    with col_l:
        dairy_df = pd.DataFrame({
            "Country": ["Egypt (#66)", "Netherlands (#12)", "Denmark (#5)", "USA (#4)", "Saudi Arabia (#2)"],
            "Yield_kg_per_cow": [2982, 9396, 10483, 10961, 12934],
            "Color": ["#B91C1C", "#2563EB", "#1D4ED8", "#0F766E", "#047857"],
        })
        fig_d = px.bar(
            dairy_df, x="Yield_kg_per_cow", y="Country", orientation="h",
            title="Egypt Cow Milk Yield Gap vs. MENA & Global Peers (2024)",
            text="Yield_kg_per_cow",
        )
        fig_d.update_traces(marker_color=dairy_df["Color"], texttemplate="%{text:,.0f} kg", textposition="outside")
        fig_d.add_vline(x=5500, line_dash="dash", line_color="#D97706", annotation_text="2030 Practical Target (5,500 kg)")
        fig_d.update_layout(xaxis_range=[0, 15500], height=350, margin=dict(t=45, b=20))
        st.plotly_chart(fig_d, use_container_width=True)

    with col_r:
        eg_all = data["egypt_hist"]
        sug = eg_all[(eg_all["Element"] == "Production") & (eg_all["Item"].isin(["Sugar beet", "Sugar cane"]))].copy()
        sug["Value_M"] = sug["Value"] / 1e6
        fig_s = px.line(
            sug, x="Year", y="Value_M", color="Item",
            title="Egypt Water-Smart Shift: Sugar Beet Surpasses Cane (1961–2024)",
            color_discrete_map={"Sugar beet": "#047857", "Sugar cane": "#B45309"},
            labels={"Value_M": "Production (Million Tonnes)"},
        )
        fig_s.update_layout(height=350, margin=dict(t=45, b=20))
        st.plotly_chart(fig_s, use_container_width=True)

    st.markdown("#### 🎯 Gap → Actionable Recommendation Matrix for Egypt (2025–2030)")
    gaps_df = pd.DataFrame([
        ("GAP 01 · CRITICAL", "Cow Milk Yield Paradox (#66)", "2,982 kg/cow vs. #2 Saudi Arabia 12,934 kg (4.34x gap in same arid climate).", "Scale Holstein/crossbreed AI genetics, balanced TMR silage hubs & village cold-chains.", "4,800–5,500 kg/cow (+60–85%) → 7.7M–8.9M t milk, 0 extra land."),
        ("GAP 02 · CRITICAL", "Wheat Yield Plateau & CR5 Risk", "#9 yield (6,778 kg/ha) plateaued since 2017 (6,860); CR5 = 54.8% globally.", "Mandate Misr/Sakha heat-tolerant cultivars, raised-bed planting (-20% water) & multi-corridor silos.", "Hit OLS 7,938 kg/ha & 10.89M t (+1.49M t) by 2030."),
        ("GAP 03 · HIGH", "Feed Input Concentration (CR5)", "Soybeans CR5 = 87.3%, Maize = 72.7%; protects Egypt #6 egg laying rate.", "Guaranteed-price contract farming for yellow maize & soybean intercropping + hybrid seeds.", "Reach 9.02M t Maize (+25% vs. 2024) by 2030."),
        ("GAP 04 · HIGH", "Water-Capped Rice (R²=0.668)", "#4 global yield (9,132 kg/ha), capped from 745k ha (2008) to 704k ha (2024).", "100% short-duration Sakha Super 300 (115d) + Alternate Wetting & Drying (AWD) + laser leveling.", "Hold 6.66M–7.0M t rice on <=650k ha; save 1.5–2.0B m³ water/yr."),
        ("GAP 05 · SCALE", "Sugar Cane → Sugar Beet Shift", "Sugar Beet (13.88M t) overtook water-heavy Sugar Cane (13.31M t) in 2024.", "Expand Sugar Beet on northern/reclaimed lands; convert Upper Egypt cane to subsurface drip.", ">90% sugar self-sufficiency with -20–30% sugar water use."),
        ("GAP 06 · GOVERNANCE", "1–2 Yr Official Flag Lag", "62.76% historical Flag 'A', yet 2024 headline crops still E/I/X.", "Link MALR Digital Farmer Card to governed SQL/FAOSTAT API + Sentinel-2 telemetry + Flag badges.", ">85% recent-year Flag 'A' coverage within 6 months of harvest."),
    ], columns=["Priority", "Identified Gap", "Verified FAO Evidence", "Actionable Recommendation (What To Do)", "2025–2030 Expected Impact"])
    st.dataframe(gaps_df, use_container_width=True, hide_index=True)

    st.markdown("#### 🛠️ All-Tools Observations, Insights & Technical Recommendations (5 Layers)")
    tools_df = pd.DataFrame([
        ("SQL Server", "Eliminated 4.5x double-counting (798.5M vs 3.60B t Wheat); 0 dupes; 94,355 NULLs = Flag 'M'.", "Enforce 11 SQL Views as single governed source; automate FAOSTAT ingestion."),
        ("Python OLS AI", "R² = 0.913–0.972 on 4/5 series; exposed post-2008 Rice cap (R²=0.668) & 2017 Wheat plateau.", "Always publish 95% CI bands; upgrade Rice to ARIMAX with Nile water quotas."),
        ("Power BI (PBIP)", "79–114 DAX measures across 6 pillars; CR5 87.3% Soybeans; Asia 29.5%→50.1%; +234% Yield.", "Mandate Official Flag Trust Badges on every KPI tile; enable incremental refresh."),
        ("Tableau (.twbx)", "Hyper storytelling maps & MENA benchmarking (+457% Egypt crop growth vs #66 dairy).", "Pair Power BI semantic governance with Tableau executive briefings & Simulator links."),
        ("Live Web App", "100% cross-tool reconciliation (798.5M t Wheat); bilingual EN/AR + 2030 What-If Simulator.", "Host Egypt Agricultural Performance hub live with 1-click PDF/CSV executive exports."),
    ], columns=["Tool / Layer", "Verified Observations & Insights", "Technical Recommendation"])
    st.dataframe(tools_df, use_container_width=True, hide_index=True)
