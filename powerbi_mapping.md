# Power BI Mapping — AIM+ FY30

**Sumber wireframe:** WF_1_*.svg, WF_2_*.svg, WF_3_*.svg, WF_4_*.svg, WF_5_*.svg, WF_6_*.svg, WF_7_*.svg  
**Sumber data:** Log_data_AIM__vs_Setting_Target.xlsx (Sheet1, 468 baris x 37 kolom)  
**Prototipe HTML:** `index.html` · 32 visual pada 7 halaman

Rantai pemetaan untuk setiap visual: **Visual HTML → Power BI Visual → Fact Table → Dimension → Measure → Interaction → DAX**.

---

## Halaman 1 · Executive Summary

**Tujuan.** Posisi nasional FY30: cakupan pengukuran, pencapaian terhadap threshold, sebaran per zona  
**Persona.** Country Director · National Office  
**Slicer.** Zone · Outcome · Area Program · Full Cycle · PEARL Review  
**Drillthrough keluar.** → 2 Indicator Analysis (Indicator) · → 3 Area Program (Zone)

| Visual HTML | Power BI Visual | Fact Table | Dimension | Measure | Interaction |
|---|---|---|---|---|---|
| `kpi-total-indicators`<br>Total Indicators (Card) | Card Visual | `Dim_Indicator` | Indicator | `Count Indicator` | Cross Filter |
| `kpi-total-ap`<br>Total Area Programs (Card) | Card Visual | `Dim_AP` | Area Program, Zone | `Count AP` | Cross Filter |
| `kpi-meet-threshold`<br>% Meet Threshold (Card) | Card Visual | `Fact_Indicator_Result` | Indicator, Area Program | `Cells Assessable`, `Cells Meeting`, `% Meet Threshold` | Cross Filter, Drill Through |
| `kpi-below-threshold`<br>% Below Threshold (Card) | Card Visual | `Fact_Indicator_Result` | Indicator, Area Program | `% Below Threshold` | Cross Filter, Drill Through |
| `kpi-avg-evaluation`<br>Average Evaluation (Card) | Card Visual | `Fact_Indicator_Result` | Indicator, Area Program | `Average Achievement` | Cross Filter |
| `kpi-avg-baseline`<br>Average Baseline (Card) | Card Visual | `Fact_Indicator_Result` | Indicator, Area Program | `Average Baseline` | Cross Filter |
| `gauge-national`<br>National Achievement Gauge (Gauge) | Gauge Visual | `Fact_Indicator_Result` | Indicator, Area Program, Zone | `Weighted Achievement %`, `Weighted Threshold %`, `Gap to Threshold` | Tooltip, Cross Filter |
| `donut-oc`<br>OC Distribution Donut (Donut Chart) | Donut Chart | `Dim_Indicator`, `Dim_Outcome` | OC, Outcome | `Count Indicator`, `% Meet Threshold` | Cross Filter, Cross Highlight |
| `stacked-zone`<br>Achievement by Zone (Stacked Bar) | Stacked Bar Chart | `Fact_Indicator_Result` | Zone, Area Program | `Cells Meeting`, `Cells Below`, `Cells Not Measured` | Cross Filter, Drill Through ke halaman 3 |
| `map-zone`<br>Zone Shape Map (Filled Map) | Shape Map | `Dim_Zone`, `Dim_Province` | Zone, Province | `% Meet Threshold`, `Count AP` | Cross Filter, Drill Through, Tooltip |
| `table-exception`<br>Indikator Terjauh dari Threshold (Table) | Table Visual | `Fact_Indicator_Result` | Indicator, OC | `% Meet Threshold`, `Average Achievement`, `Threshold %`, `Gap` | Drill Through ke halaman 2, Cross Filter |

### `kpi-total-indicators` — Total Indicators

| Blok | Isi |
|---|---|
| 1 Visual Name | Total Indicators |
| 2 Visual Type | Card |
| 3 Power BI Visual | **Card Visual** |
| 4 Data Source | `Dim_Indicator` |
| 5 Grain | Indicator Level |
| 6 Dimension | Indicator |
| 7 Measures | `Count Indicator` |
| 8 Relationship | `Dim_Indicator`, `Fact_Indicator_Result` |
| 10 Interaction | Cross Filter |
| 11 Tooltip | Indicator count · Indicator tanpa data |
| 12 Conditional Formatting | — |
| 13 Data Validation | Indicator kosong |
| 14 Business Rules | Indicator Archived tidak ditampilkan |

**9 DAX Measure**

```dax
Count Indicator = DISTINCTCOUNT ( Dim_Indicator[IndicatorKey] )
```

### `kpi-total-ap` — Total Area Programs

| Blok | Isi |
|---|---|
| 1 Visual Name | Total Area Programs |
| 2 Visual Type | Card |
| 3 Power BI Visual | **Card Visual** |
| 4 Data Source | `Dim_AP` |
| 5 Grain | Area Program Level |
| 6 Dimension | Area Program, Zone |
| 7 Measures | `Count AP` |
| 8 Relationship | `Dim_AP`, `Dim_Zone`, `Fact_Indicator_Result` |
| 10 Interaction | Cross Filter |
| 11 Tooltip | AP count · Zone count |
| 12 Conditional Formatting | — |
| 13 Data Validation | APCode duplikat (3413 dipakai 2 AP) · APCode NULL pada 2 AP |
| 14 Business Rules | APKey dipakai sebagai surrogate key, bukan APCode |

**9 DAX Measure**

```dax
Count AP = CALCULATE ( DISTINCTCOUNT ( Dim_AP[APKey] ), Dim_AP[APKey] <> "ID-NATIONAL" )
```

### `kpi-meet-threshold` — % Meet Threshold

| Blok | Isi |
|---|---|
| 1 Visual Name | % Meet Threshold |
| 2 Visual Type | Card |
| 3 Power BI Visual | **Card Visual** |
| 4 Data Source | `Fact_Indicator_Result` |
| 5 Grain | Indicator x AP Level |
| 6 Dimension | Indicator, Area Program |
| 7 Measures | `Cells Assessable`, `Cells Meeting`, `% Meet Threshold` |
| 8 Relationship | `Fact_Indicator_Result`, `Dim_Indicator`, `Dim_AP`, `Dim_Outcome`, `Dim_Date` |
| 10 Interaction | Cross Filter, Drill Through |
| 11 Tooltip | Cells assessable · Cells meeting · Cells below · Cells not measured |
| 12 Conditional Formatting | >= 60% Green · 30–59% Amber · < 30% Red — ambang belum disahkan PEARL |
| 13 Data Validation | DenominatorLOP = 0 → Not Measured, bukan 0% · Threshold = 0 → No Threshold, dikeluarkan dari KPI meet · EvaluationLOP > 1 → Outlier, dikeluarkan dari rata-rata · Province NOT_AVAILABLE di sumber → diturunkan dari AP Name · Baris IsNational dikeluarkan dari agregasi level AP |
| 14 Business Rules | Achievement hanya dihitung bila DenominatorLOP > 0 · Sel Not Measured tidak dihitung sebagai 0% · Meet threshold sadar polaritas: LowerIsBetter membalik tanda gap · Sel Outlier (> 100%) tidak dipakai untuk rata-rata dan ranking · 8 indikator berthreshold 0 dikeluarkan dari % Meet Threshold |

**9 DAX Measure**

```dax
% Meet Threshold =
VAR Assess =
    CALCULATE ( COUNTROWS ( Fact_Indicator_Result ),
        Fact_Indicator_Result[IsAssessable] = TRUE () )
VAR Meeting =
    CALCULATE ( COUNTROWS ( Fact_Indicator_Result ),
        Fact_Indicator_Result[IsAssessable] = TRUE (),
        Fact_Indicator_Result[Meet] = TRUE () )
RETURN DIVIDE ( Meeting, Assess )
```

### `kpi-below-threshold` — % Below Threshold

| Blok | Isi |
|---|---|
| 1 Visual Name | % Below Threshold |
| 2 Visual Type | Card |
| 3 Power BI Visual | **Card Visual** |
| 4 Data Source | `Fact_Indicator_Result` |
| 5 Grain | Indicator x AP Level |
| 6 Dimension | Indicator, Area Program |
| 7 Measures | `% Below Threshold` |
| 8 Relationship | `Fact_Indicator_Result`, `Dim_Indicator`, `Dim_AP`, `Dim_Outcome`, `Dim_Date` |
| 10 Interaction | Cross Filter, Drill Through |
| 11 Tooltip | Cells below · Cells assessable |
| 12 Conditional Formatting | > 50% Red |
| 13 Data Validation | DenominatorLOP = 0 → Not Measured, bukan 0% · Threshold = 0 → No Threshold, dikeluarkan dari KPI meet · EvaluationLOP > 1 → Outlier, dikeluarkan dari rata-rata · Province NOT_AVAILABLE di sumber → diturunkan dari AP Name · Baris IsNational dikeluarkan dari agregasi level AP |
| 14 Business Rules | Achievement hanya dihitung bila DenominatorLOP > 0 · Sel Not Measured tidak dihitung sebagai 0% · Meet threshold sadar polaritas: LowerIsBetter membalik tanda gap · Sel Outlier (> 100%) tidak dipakai untuk rata-rata dan ranking · 8 indikator berthreshold 0 dikeluarkan dari % Meet Threshold |

**9 DAX Measure**

```dax
% Below Threshold = 1 - [% Meet Threshold]
```

### `kpi-avg-evaluation` — Average Evaluation

| Blok | Isi |
|---|---|
| 1 Visual Name | Average Evaluation |
| 2 Visual Type | Card |
| 3 Power BI Visual | **Card Visual** |
| 4 Data Source | `Fact_Indicator_Result` |
| 5 Grain | Indicator x AP Level |
| 6 Dimension | Indicator, Area Program |
| 7 Measures | `Average Achievement` |
| 8 Relationship | `Fact_Indicator_Result`, `Dim_Indicator`, `Dim_AP`, `Dim_Outcome`, `Dim_Date` |
| 10 Interaction | Cross Filter |
| 11 Tooltip | Cells measured · Cells excluded as outlier |
| 12 Conditional Formatting | — |
| 13 Data Validation | DenominatorLOP = 0 → Not Measured, bukan 0% · Threshold = 0 → No Threshold, dikeluarkan dari KPI meet · EvaluationLOP > 1 → Outlier, dikeluarkan dari rata-rata · Province NOT_AVAILABLE di sumber → diturunkan dari AP Name · Baris IsNational dikeluarkan dari agregasi level AP |
| 14 Business Rules | Achievement hanya dihitung bila DenominatorLOP > 0 · Sel Not Measured tidak dihitung sebagai 0% · Meet threshold sadar polaritas: LowerIsBetter membalik tanda gap · Sel Outlier (> 100%) tidak dipakai untuk rata-rata dan ranking · 8 indikator berthreshold 0 dikeluarkan dari % Meet Threshold · Rata-rata dihitung dari rasio per sel, bukan rasio dari total |

**9 DAX Measure**

```dax
Average Achievement =
AVERAGEX (
    FILTER ( Fact_Indicator_Result,
        Fact_Indicator_Result[IsMeasured] = TRUE ()
     && Fact_Indicator_Result[IsOutlier] = FALSE () ),
    DIVIDE ( Fact_Indicator_Result[NumeratorLOP], Fact_Indicator_Result[DenominatorLOP] ) )
```

### `kpi-avg-baseline` — Average Baseline

| Blok | Isi |
|---|---|
| 1 Visual Name | Average Baseline |
| 2 Visual Type | Card |
| 3 Power BI Visual | **Card Visual** |
| 4 Data Source | `Fact_Indicator_Result` |
| 5 Grain | Indicator x AP Level |
| 6 Dimension | Indicator, Area Program |
| 7 Measures | `Average Baseline` |
| 8 Relationship | `Fact_Indicator_Result`, `Dim_Indicator`, `Dim_AP`, `Dim_Outcome`, `Dim_Date` |
| 10 Interaction | Cross Filter |
| 11 Tooltip | Cells with baseline |
| 12 Conditional Formatting | — |
| 13 Data Validation | DenominatorLOP = 0 → Not Measured, bukan 0% · Threshold = 0 → No Threshold, dikeluarkan dari KPI meet · EvaluationLOP > 1 → Outlier, dikeluarkan dari rata-rata · Province NOT_AVAILABLE di sumber → diturunkan dari AP Name · Baris IsNational dikeluarkan dari agregasi level AP |
| 14 Business Rules | Achievement hanya dihitung bila DenominatorLOP > 0 · Sel Not Measured tidak dihitung sebagai 0% · Meet threshold sadar polaritas: LowerIsBetter membalik tanda gap · Sel Outlier (> 100%) tidak dipakai untuk rata-rata dan ranking · 8 indikator berthreshold 0 dikeluarkan dari % Meet Threshold |

**9 DAX Measure**

```dax
Average Baseline =
AVERAGEX (
    FILTER ( Fact_Indicator_Result, Fact_Indicator_Result[DenominatorBaseline] > 0 ),
    DIVIDE ( Fact_Indicator_Result[NumeratorBaseline],
             Fact_Indicator_Result[DenominatorBaseline] ) )
```

### `gauge-national` — National Achievement Gauge

| Blok | Isi |
|---|---|
| 1 Visual Name | National Achievement Gauge |
| 2 Visual Type | Gauge |
| 3 Power BI Visual | **Gauge Visual** |
| 4 Data Source | `Fact_Indicator_Result` |
| 5 Grain | National (weighted rollup) |
| 6 Dimension | Indicator, Area Program, Zone |
| 7 Measures | `Weighted Achievement %`, `Weighted Threshold %`, `Gap to Threshold` |
| 8 Relationship | `Fact_Indicator_Result`, `Dim_Indicator`, `Dim_AP`, `Dim_Outcome`, `Dim_Date` |
| 10 Interaction | Tooltip, Cross Filter |
| 11 Tooltip | Weighted achievement · Weighted threshold · Gap pp · Total numerator · Total denominator · Cells assessable |
| 12 Conditional Formatting | Achievement >= Weighted Threshold → Green · Achievement < Weighted Threshold → Red |
| 13 Data Validation | DenominatorLOP = 0 → Not Measured, bukan 0% · Threshold = 0 → No Threshold, dikeluarkan dari KPI meet · EvaluationLOP > 1 → Outlier, dikeluarkan dari rata-rata · Province NOT_AVAILABLE di sumber → diturunkan dari AP Name · Baris IsNational dikeluarkan dari agregasi level AP |
| 14 Business Rules | Achievement hanya dihitung bila DenominatorLOP > 0 · Sel Not Measured tidak dihitung sebagai 0% · Meet threshold sadar polaritas: LowerIsBetter membalik tanda gap · Sel Outlier (> 100%) tidak dipakai untuk rata-rata dan ranking · 8 indikator berthreshold 0 dikeluarkan dari % Meet Threshold · Threshold mengikuti bobot nasional (denominator sebagai bobot) · Numerator dipangkas ke denominator agar outlier tidak menaikkan rollup |

**9 DAX Measure**

```dax
Weighted Achievement % =
VAR T = FILTER ( Fact_Indicator_Result, Fact_Indicator_Result[IsAssessable] = TRUE () )
RETURN DIVIDE (
    SUMX ( T, MIN ( Fact_Indicator_Result[NumeratorLOP],
                    Fact_Indicator_Result[DenominatorLOP] ) ),
    SUMX ( T, Fact_Indicator_Result[DenominatorLOP] ) )

Weighted Threshold % =
VAR T = FILTER ( Fact_Indicator_Result, Fact_Indicator_Result[IsAssessable] = TRUE () )
RETURN DIVIDE (
    SUMX ( T, Fact_Indicator_Result[Threshold] * Fact_Indicator_Result[DenominatorLOP] ),
    SUMX ( T, Fact_Indicator_Result[DenominatorLOP] ) )

Gap to Threshold = ( [Weighted Achievement %] - [Weighted Threshold %] ) * 100
```

### `donut-oc` — OC Distribution Donut

| Blok | Isi |
|---|---|
| 1 Visual Name | OC Distribution Donut |
| 2 Visual Type | Donut Chart |
| 3 Power BI Visual | **Donut Chart** |
| 4 Data Source | `Dim_Indicator`, `Dim_Outcome` |
| 5 Grain | Outcome Level |
| 6 Dimension | OC, Outcome |
| 7 Measures | `Count Indicator`, `% Meet Threshold` |
| 8 Relationship | `Dim_Outcome`, `Dim_Indicator`, `Fact_Indicator_Result` |
| 10 Interaction | Cross Filter, Cross Highlight |
| 11 Tooltip | OC · Indicator count · Cells assessable · % Meet Threshold |
| 12 Conditional Formatting | Warna tetap per OC: OC1 oranye, OC2 biru, OC3 ungu, OC4 teal |
| 13 Data Validation | OC kosong |
| 14 Business Rules | Maksimal 5 irisan; di atas itu gunakan bar chart |

**9 DAX Measure**

```dax
Count Indicator by OC = CALCULATE ( DISTINCTCOUNT ( Dim_Indicator[IndicatorKey] ) )
```

### `stacked-zone` — Achievement by Zone

| Blok | Isi |
|---|---|
| 1 Visual Name | Achievement by Zone |
| 2 Visual Type | Stacked Bar |
| 3 Power BI Visual | **Stacked Bar Chart** |
| 4 Data Source | `Fact_Indicator_Result` |
| 5 Grain | Zone Level |
| 6 Dimension | Zone, Area Program |
| 7 Measures | `Cells Meeting`, `Cells Below`, `Cells Not Measured` |
| 8 Relationship | `Dim_Zone`, `Dim_AP`, `Fact_Indicator_Result` |
| 10 Interaction | Cross Filter, Drill Through ke halaman 3 |
| 11 Tooltip | Zone · AP count · Meet · Below · Not measured · % Meet |
| 12 Conditional Formatting | Meet hijau · Below merah · Not measured pola diagonal abu |
| 13 Data Validation | DenominatorLOP = 0 → Not Measured, bukan 0% · Threshold = 0 → No Threshold, dikeluarkan dari KPI meet · EvaluationLOP > 1 → Outlier, dikeluarkan dari rata-rata · Province NOT_AVAILABLE di sumber → diturunkan dari AP Name · Baris IsNational dikeluarkan dari agregasi level AP |
| 14 Business Rules | Achievement hanya dihitung bila DenominatorLOP > 0 · Sel Not Measured tidak dihitung sebagai 0% · Meet threshold sadar polaritas: LowerIsBetter membalik tanda gap · Sel Outlier (> 100%) tidak dipakai untuk rata-rata dan ranking · 8 indikator berthreshold 0 dikeluarkan dari % Meet Threshold · Not Measured ditampilkan sebagai kategori terpisah, tidak digabung ke Below |

**9 DAX Measure**

```dax
Cells Meeting = CALCULATE ( COUNTROWS ( Fact_Indicator_Result ),
    Fact_Indicator_Result[Meet] = TRUE () )
Cells Below = CALCULATE ( COUNTROWS ( Fact_Indicator_Result ),
    Fact_Indicator_Result[IsAssessable] = TRUE (), Fact_Indicator_Result[Meet] = FALSE () )
Cells Not Measured = CALCULATE ( COUNTROWS ( Fact_Indicator_Result ),
    Fact_Indicator_Result[IsMeasured] = FALSE () )
```

### `map-zone` — Zone Shape Map

| Blok | Isi |
|---|---|
| 1 Visual Name | Zone Shape Map |
| 2 Visual Type | Filled Map |
| 3 Power BI Visual | **Shape Map** |
| 4 Data Source | `Dim_Zone`, `Dim_Province` |
| 5 Grain | Zone Level |
| 6 Dimension | Zone, Province |
| 7 Measures | `% Meet Threshold`, `Count AP` |
| 8 Relationship | `Dim_Zone`, `Dim_Province`, `Dim_AP`, `Fact_Indicator_Result` |
| 10 Interaction | Cross Filter, Drill Through, Tooltip |
| 11 Tooltip | Zone · Province · % Meet · AP count · Cells assessable |
| 12 Conditional Formatting | Skala berurut: intensitas warna mengikuti % Meet |
| 13 Data Validation | Province NOT_AVAILABLE di dataset sumber · ProvinceBPS diturunkan, perlu konfirmasi PEARL |
| 14 Business Rules | Filled Map provinsi hanya boleh dipakai setelah kolom Province dan kode BPS disahkan |

> Pengganti aktif untuk Filled Map Indonesia yang diblokir.

**9 DAX Measure**

```dax
% Meet Threshold (Zone) = [% Meet Threshold]  // dievaluasi pada konteks Zone
```

### `table-exception` — Indikator Terjauh dari Threshold

| Blok | Isi |
|---|---|
| 1 Visual Name | Indikator Terjauh dari Threshold |
| 2 Visual Type | Table |
| 3 Power BI Visual | **Table Visual** |
| 4 Data Source | `Fact_Indicator_Result` |
| 5 Grain | Indicator Level |
| 6 Dimension | Indicator, OC |
| 7 Measures | `% Meet Threshold`, `Average Achievement`, `Threshold %`, `Gap` |
| 8 Relationship | `Fact_Indicator_Result`, `Dim_Indicator`, `Dim_AP`, `Dim_Outcome`, `Dim_Date` |
| 10 Interaction | Drill Through ke halaman 2, Cross Filter |
| 11 Tooltip | Indicator · OC · Threshold · Evaluation · Meet/Assessable · % Meet · AP measured |
| 12 Conditional Formatting | % Meet < 30% → teks merah |
| 13 Data Validation | DenominatorLOP = 0 → Not Measured, bukan 0% · Threshold = 0 → No Threshold, dikeluarkan dari KPI meet · EvaluationLOP > 1 → Outlier, dikeluarkan dari rata-rata · Province NOT_AVAILABLE di sumber → diturunkan dari AP Name · Baris IsNational dikeluarkan dari agregasi level AP |
| 14 Business Rules | Achievement hanya dihitung bila DenominatorLOP > 0 · Sel Not Measured tidak dihitung sebagai 0% · Meet threshold sadar polaritas: LowerIsBetter membalik tanda gap · Sel Outlier (> 100%) tidak dipakai untuk rata-rata dan ranking · 8 indikator berthreshold 0 dikeluarkan dari % Meet Threshold |

**9 DAX Measure**

```dax
Gap pp = ( [Average Achievement] - [Threshold %] ) * 100
```

---

## Halaman 2 · Indicator Analysis

**Tujuan.** Matriks 26 indikator, dekomposisi penyebab gap, sebaran evaluasi terhadap threshold  
**Persona.** PEARL Team · Technical Specialist  
**Slicer.** Outcome · Indicator · Zone · Threshold · Measurement Status  
**Drillthrough keluar.** → 3 Area Program (Indicator) · → 6 Gap Analysis (Indicator + OC) · → 7 Data Quality (Source Sheet + Row)

| Visual HTML | Power BI Visual | Fact Table | Dimension | Measure | Interaction |
|---|---|---|---|---|---|
| `matrix-indicator`<br>Indicator Matrix (Matrix) | Matrix Visual | `Fact_Indicator_Result` | OC, Indicator | `Average Achievement`, `Threshold %`, `Gap`, `Cells Meeting`, `Cells Assessable`, `Count AP Measured` | Cross Filter, Cross Highlight, Drill Through, Tooltip |
| `decomp-tree`<br>Gap Decomposition Tree (Decomposition Tree) | Decomposition Tree | `Fact_Indicator_Result` | OC, Zone, Area Program, Indicator | `% Below Threshold`, `Cells Below` | Cross Filter, Drill Through |
| `scatter-eval-thr`<br>Evaluation vs Threshold Scatter (Scatter Plot) | Scatter Chart | `Fact_Indicator_Result` | Indicator, OC | `Average Achievement`, `Threshold %`, `Sum Denominator` | Cross Highlight, Lasso Select, Tooltip |

### `matrix-indicator` — Indicator Matrix

| Blok | Isi |
|---|---|
| 1 Visual Name | Indicator Matrix |
| 2 Visual Type | Matrix |
| 3 Power BI Visual | **Matrix Visual** |
| 4 Data Source | `Fact_Indicator_Result` |
| 5 Grain | Indicator Level |
| 6 Dimension | OC, Indicator |
| 7 Measures | `Average Achievement`, `Threshold %`, `Gap`, `Cells Meeting`, `Cells Assessable`, `Count AP Measured` |
| 8 Relationship | `Fact_Indicator_Result`, `Dim_Indicator`, `Dim_AP`, `Dim_Outcome`, `Dim_Date` |
| 10 Interaction | Cross Filter, Cross Highlight, Drill Through, Tooltip |
| 11 Tooltip | Indicator name · OC · Unit · Polarity · Evaluation · Threshold · Gap · Numerator · Denominator · AP measured · AP not measured · Source sheet |
| 12 Conditional Formatting | Gap >= 0 → data bar hijau · Gap < 0 → data bar merah · Indicator tanpa data → pola diagonal, bukan 0% |
| 13 Data Validation | DenominatorLOP = 0 → Not Measured, bukan 0% · Threshold = 0 → No Threshold, dikeluarkan dari KPI meet · EvaluationLOP > 1 → Outlier, dikeluarkan dari rata-rata · Province NOT_AVAILABLE di sumber → diturunkan dari AP Name · Baris IsNational dikeluarkan dari agregasi level AP · 3 indikator tanpa data di seluruh AP: OIOS-27, C3A-027632, C5G-027623 |
| 14 Business Rules | Achievement hanya dihitung bila DenominatorLOP > 0 · Sel Not Measured tidak dihitung sebagai 0% · Meet threshold sadar polaritas: LowerIsBetter membalik tanda gap · Sel Outlier (> 100%) tidak dipakai untuk rata-rata dan ranking · 8 indikator berthreshold 0 dikeluarkan dari % Meet Threshold · Indicator dengan target kosong ditampilkan abu, bukan merah |

**9 DAX Measure**

```dax
Count AP Measured = CALCULATE ( DISTINCTCOUNT ( Fact_Indicator_Result[APKey] ),
    Fact_Indicator_Result[IsMeasured] = TRUE () )

Gap Bar = [Average Achievement] * 100 - [Threshold %] * 100
```

### `decomp-tree` — Gap Decomposition Tree

| Blok | Isi |
|---|---|
| 1 Visual Name | Gap Decomposition Tree |
| 2 Visual Type | Decomposition Tree |
| 3 Power BI Visual | **Decomposition Tree** |
| 4 Data Source | `Fact_Indicator_Result` |
| 5 Grain | Hierarchical |
| 6 Dimension | OC, Zone, Area Program, Indicator |
| 7 Measures | `% Below Threshold`, `Cells Below` |
| 8 Relationship | `Fact_Indicator_Result`, `Dim_Indicator`, `Dim_AP`, `Dim_Outcome`, `Dim_Date`, `Dim_Zone` |
| 10 Interaction | Cross Filter, Drill Through |
| 11 Tooltip | Level · Value · Cells below · Cells assessable |
| 12 Conditional Formatting | Node dengan kontribusi terbesar disorot |
| 13 Data Validation | Province dihapus dari hierarki karena kolom kosong |
| 14 Business Rules | Hierarki: OC → Zone → Area Program → Indicator |

**9 DAX Measure**

```dax
% Below Threshold = 1 - [% Meet Threshold]
```

### `scatter-eval-thr` — Evaluation vs Threshold Scatter

| Blok | Isi |
|---|---|
| 1 Visual Name | Evaluation vs Threshold Scatter |
| 2 Visual Type | Scatter Plot |
| 3 Power BI Visual | **Scatter Chart** |
| 4 Data Source | `Fact_Indicator_Result` |
| 5 Grain | Indicator Level |
| 6 Dimension | Indicator, OC |
| 7 Measures | `Average Achievement`, `Threshold %`, `Sum Denominator` |
| 8 Relationship | `Fact_Indicator_Result`, `Dim_Indicator`, `Dim_AP`, `Dim_Outcome`, `Dim_Date` |
| 10 Interaction | Cross Highlight, Lasso Select, Tooltip |
| 11 Tooltip | Indicator · Threshold · Evaluation · Denominator · AP measured |
| 12 Conditional Formatting | Di atas garis paritas → hijau · Di bawah → merah |
| 13 Data Validation | Indikator berthreshold 0 dikeluarkan dari plot |
| 14 Business Rules | X = Threshold, Y = Evaluation, ukuran bubble = Denominator LOP |

**9 DAX Measure**

```dax
Sum Denominator = SUM ( Fact_Indicator_Result[DenominatorLOP] )
```

---

## Halaman 3 · Area Program Performance

**Tujuan.** Peringkat 17 Area Program dan heatmap AP x Outcome dengan conditional formatting  
**Persona.** Area Program Manager · National Office  
**Slicer.** Zone · Outcome · Full Cycle · PEARL Review · Min Cells Assessable  
**Drillthrough keluar.** → 5 OC Dashboard (AP + Outcome)

| Visual HTML | Power BI Visual | Fact Table | Dimension | Measure | Interaction |
|---|---|---|---|---|---|
| `rank-top`<br>Top Area Program Ranking (Bar Chart) | Clustered Bar Chart | `Fact_Indicator_Result` | Area Program, Zone | `% Meet Threshold`, `Average Achievement`, `Rank AP` | Cross Filter, Cross Highlight, Drill Through |
| `rank-bottom`<br>Bottom Area Program Ranking (Bar Chart) | Clustered Bar Chart | `Fact_Indicator_Result` | Area Program, Zone | `% Meet Threshold`, `Average Achievement`, `Rank AP` | Cross Filter, Drill Through |
| `heatmap-ap-oc`<br>Heatmap Area Program x Outcome (Heatmap Matrix) | Matrix Visual | `Fact_Indicator_Result` | Area Program, OC, Zone | `% Meet Threshold`, `Cells Meeting`, `Cells Assessable` | Cross Filter, Drill Through ke halaman 5, Tooltip |

### `rank-top` — Top Area Program Ranking

| Blok | Isi |
|---|---|
| 1 Visual Name | Top Area Program Ranking |
| 2 Visual Type | Bar Chart |
| 3 Power BI Visual | **Clustered Bar Chart** |
| 4 Data Source | `Fact_Indicator_Result` |
| 5 Grain | Area Program Level |
| 6 Dimension | Area Program, Zone |
| 7 Measures | `% Meet Threshold`, `Average Achievement`, `Rank AP` |
| 8 Relationship | `Dim_AP`, `Dim_Zone`, `Fact_Indicator_Result` |
| 10 Interaction | Cross Filter, Cross Highlight, Drill Through |
| 11 Tooltip | AP · Zone · Meet/Assessable · Evaluation · Baseline · PEARL Review |
| 12 Conditional Formatting | Bar hijau untuk Top-N |
| 13 Data Validation | AP dengan Cells Assessable < 3 dikecualikan dari ranking |
| 14 Business Rules | Peringkat adalah urutan visual, bukan penilaian kinerja Area Program |

**9 DAX Measure**

```dax
Rank AP =
IF ( [Cells Assessable] >= 3,
     RANKX ( ALLSELECTED ( Dim_AP[AP] ), [% Meet Threshold], , DESC, DENSE ) )
```

### `rank-bottom` — Bottom Area Program Ranking

| Blok | Isi |
|---|---|
| 1 Visual Name | Bottom Area Program Ranking |
| 2 Visual Type | Bar Chart |
| 3 Power BI Visual | **Clustered Bar Chart** |
| 4 Data Source | `Fact_Indicator_Result` |
| 5 Grain | Area Program Level |
| 6 Dimension | Area Program, Zone |
| 7 Measures | `% Meet Threshold`, `Average Achievement`, `Rank AP` |
| 8 Relationship | `Dim_AP`, `Dim_Zone`, `Fact_Indicator_Result` |
| 10 Interaction | Cross Filter, Drill Through |
| 11 Tooltip | AP · Zone · Meet/Assessable · Evaluation · Not measured |
| 12 Conditional Formatting | Bar merah untuk Bottom-N |
| 13 Data Validation | AP dengan Cells Assessable < 3 dikecualikan |
| 14 Business Rules | Angka rendah dapat berarti kebutuhan tinggi, bukan kegagalan program |

**9 DAX Measure**

```dax
Rank AP Asc = RANKX ( ALLSELECTED ( Dim_AP[AP] ), [% Meet Threshold], , ASC, DENSE )
```

### `heatmap-ap-oc` — Heatmap Area Program x Outcome

| Blok | Isi |
|---|---|
| 1 Visual Name | Heatmap Area Program x Outcome |
| 2 Visual Type | Heatmap Matrix |
| 3 Power BI Visual | **Matrix Visual** |
| 4 Data Source | `Fact_Indicator_Result` |
| 5 Grain | AP x Outcome Level |
| 6 Dimension | Area Program, OC, Zone |
| 7 Measures | `% Meet Threshold`, `Cells Meeting`, `Cells Assessable` |
| 8 Relationship | `Fact_Indicator_Result`, `Dim_Indicator`, `Dim_AP`, `Dim_Outcome`, `Dim_Date`, `Dim_Zone` |
| 10 Interaction | Cross Filter, Drill Through ke halaman 5, Tooltip |
| 11 Tooltip | AP · OC · % Meet · Meet · Assessable · Not measured · PEARL Reviewed |
| 12 Conditional Formatting | >= 60% hijau · 30–59% amber · < 30% merah · BLANK → pola diagonal "tidak diukur" |
| 13 Data Validation | DenominatorLOP = 0 → Not Measured, bukan 0% · Threshold = 0 → No Threshold, dikeluarkan dari KPI meet · EvaluationLOP > 1 → Outlier, dikeluarkan dari rata-rata · Province NOT_AVAILABLE di sumber → diturunkan dari AP Name · Baris IsNational dikeluarkan dari agregasi level AP |
| 14 Business Rules | Achievement hanya dihitung bila DenominatorLOP > 0 · Sel Not Measured tidak dihitung sebagai 0% · Meet threshold sadar polaritas: LowerIsBetter membalik tanda gap · Sel Outlier (> 100%) tidak dipakai untuk rata-rata dan ranking · 8 indikator berthreshold 0 dikeluarkan dari % Meet Threshold · BLANK tidak boleh dirender sebagai 0% |

**9 DAX Measure**

```dax
Heat Value =
IF ( [Cells Assessable] = 0, BLANK (), [% Meet Threshold] )
```

---

## Halaman 4 · Province Dashboard

**Tujuan.** Drill Province → Area Program → Indicator. Province diblokir di dataset sumber  
**Persona.** Country Director · National Office  
**Slicer.** Province · Zone · Area Program · Outcome · Indicator  
**Drillthrough keluar.** → 3 Area Program (Province)

| Visual HTML | Power BI Visual | Fact Table | Dimension | Measure | Interaction |
|---|---|---|---|---|---|
| `map-province` ⛔<br>Filled Map Indonesia (Filled Map) | Filled Map | `Dim_Province` | Province, ProvinceBPS | `% Meet Threshold`, `Count AP` | Cross Filter, Drill Through, Tooltip |
| `drill-hierarchy`<br>Drill Hierarchy Status (Table) | Table Visual | `Dim_Indicator`, `Dim_AP`, `Dim_Zone`, `Dim_Province`, `Dim_Outcome`, `Dim_Date`, `Dim_MeasurementStatus`, `Dim_ReviewStatus`, `Dim_Unit`, `Dim_Lineage` | Province, Zone, Area Program, Indicator | `Fill Rate` | Tooltip |
| `bullet-zone`<br>Zone vs National Threshold (Bullet Chart) | KPI Visual | `Fact_Indicator_Result` | Zone | `% Meet Threshold`, `Weighted Threshold %` | Cross Filter, Tooltip |

### `map-province` — Filled Map Indonesia

| Blok | Isi |
|---|---|
| 1 Visual Name | Filled Map Indonesia |
| 2 Visual Type | Filled Map |
| 3 Power BI Visual | **Filled Map** |
| 4 Data Source | `Dim_Province` |
| 5 Grain | Province Level |
| 6 Dimension | Province, ProvinceBPS |
| 7 Measures | `% Meet Threshold`, `Count AP` |
| 8 Relationship | `Dim_Province`, `Dim_AP`, `Fact_Indicator_Result` |
| 10 Interaction | Cross Filter, Drill Through, Tooltip |
| 11 Tooltip | Province · BPS code · % Meet · AP count · Cells assessable |
| 12 Conditional Formatting | Skala berurut mengikuti % Meet |
| 13 Data Validation | BLOCKED: kolom Province terisi 0% di dataset sumber · ProvinceBPS diturunkan dari AP Name — perlu konfirmasi |
| 14 Business Rules | Filled Map hanya boleh dirilis setelah Province dan BPS code disahkan PEARL |

> Diblokir di dataset sumber. Prototipe HTML memakai Province turunan.

**9 DAX Measure**

```dax
% Meet Threshold (Province) = [% Meet Threshold]  // konteks Province
```

### `drill-hierarchy` — Drill Hierarchy Status

| Blok | Isi |
|---|---|
| 1 Visual Name | Drill Hierarchy Status |
| 2 Visual Type | Table |
| 3 Power BI Visual | **Table Visual** |
| 4 Data Source | `Dim_Indicator`, `Dim_AP`, `Dim_Zone`, `Dim_Province`, `Dim_Outcome`, `Dim_Date`, `Dim_MeasurementStatus`, `Dim_ReviewStatus`, `Dim_Unit`, `Dim_Lineage` |
| 5 Grain | Metadata |
| 6 Dimension | Province, Zone, Area Program, Indicator |
| 7 Measures | `Fill Rate` |
| 8 Relationship | `Dim_Indicator`, `Dim_AP`, `Dim_Zone`, `Dim_Province`, `Dim_Outcome`, `Dim_Date`, `Dim_MeasurementStatus`, `Dim_ReviewStatus`, `Dim_Unit`, `Dim_Lineage` |
| 10 Interaction | Tooltip |
| 11 Tooltip | Level · Fill rate · Distinct values · Status |
| 12 Conditional Formatting | 0% → merah BLOCKED · > 0% → hijau SIAP |
| 13 Data Validation | Province 0% · Indicator Type 0% · Workbook Version 0% |
| 14 Business Rules | Rantai drill dimulai dari Zone selama Province belum tersedia |

**9 DAX Measure**

```dax
Fill Rate = DIVIDE ( COUNTA ( Column ), COUNTROWS ( Table ) )
```

### `bullet-zone` — Zone vs National Threshold

| Blok | Isi |
|---|---|
| 1 Visual Name | Zone vs National Threshold |
| 2 Visual Type | Bullet Chart |
| 3 Power BI Visual | **KPI Visual** |
| 4 Data Source | `Fact_Indicator_Result` |
| 5 Grain | Zone Level |
| 6 Dimension | Zone |
| 7 Measures | `% Meet Threshold`, `Weighted Threshold %` |
| 8 Relationship | `Dim_Zone`, `Fact_Indicator_Result` |
| 10 Interaction | Cross Filter, Tooltip |
| 11 Tooltip | Zone · AP count · Cells assessable · Meet · Not measured · % Meet · National threshold |
| 12 Conditional Formatting | Bar melewati garis target → hijau · Tidak melewati → merah |
| 13 Data Validation | DenominatorLOP = 0 → Not Measured, bukan 0% · Threshold = 0 → No Threshold, dikeluarkan dari KPI meet · EvaluationLOP > 1 → Outlier, dikeluarkan dari rata-rata · Province NOT_AVAILABLE di sumber → diturunkan dari AP Name · Baris IsNational dikeluarkan dari agregasi level AP |
| 14 Business Rules | Achievement hanya dihitung bila DenominatorLOP > 0 · Sel Not Measured tidak dihitung sebagai 0% · Meet threshold sadar polaritas: LowerIsBetter membalik tanda gap · Sel Outlier (> 100%) tidak dipakai untuk rata-rata dan ranking · 8 indikator berthreshold 0 dikeluarkan dari % Meet Threshold · Bullet chart dipilih karena membandingkan satu nilai terhadap satu target |

**9 DAX Measure**

```dax
Zone Bullet Value = [% Meet Threshold]
Zone Bullet Target = CALCULATE ( [Weighted Threshold %], ALL ( Dim_Zone ) )
```

---

## Halaman 5 · OC Dashboard

**Tujuan.** Empat outcome berdampingan: indikator, threshold, gap. Trend diblokir (satu FY)  
**Persona.** Technical Specialist · PEARL Team  
**Slicer.** Outcome · Zone · Area Program · Measurement Status · Fiscal Year  
**Drillthrough keluar.** → 2 Indicator Analysis (Indicator)

| Visual HTML | Power BI Visual | Fact Table | Dimension | Measure | Interaction |
|---|---|---|---|---|---|
| `kpi-oc`<br>OC Summary Cards (Card) | Multi-row Card | `Fact_Indicator_Result` | OC | `% Meet Threshold`, `Count Indicator`, `Cells Assessable`, `Cells Not Measured` | Cross Filter |
| `bullet-oc-indicator`<br>Indicator Bullet by Outcome (Bullet Chart) | KPI Visual | `Fact_Indicator_Result` | OC, Indicator | `Average Achievement`, `Threshold %`, `Average Baseline`, `Cells Meeting` | Cross Filter, Tooltip, Drill Through |
| `trend-oc` ⛔<br>Trend per Outcome FY26 to FY30 (Line Chart) | Line Chart / Ribbon Chart | `Fact_Indicator_Result`, `Dim_Date` | OC, FY | `% Meet Threshold`, `Average Achievement` | Cross Filter, Tooltip |

### `kpi-oc` — OC Summary Cards

| Blok | Isi |
|---|---|
| 1 Visual Name | OC Summary Cards |
| 2 Visual Type | Card |
| 3 Power BI Visual | **Multi-row Card** |
| 4 Data Source | `Fact_Indicator_Result` |
| 5 Grain | Outcome Level |
| 6 Dimension | OC |
| 7 Measures | `% Meet Threshold`, `Count Indicator`, `Cells Assessable`, `Cells Not Measured` |
| 8 Relationship | `Fact_Indicator_Result`, `Dim_Indicator`, `Dim_AP`, `Dim_Outcome`, `Dim_Date` |
| 10 Interaction | Cross Filter |
| 11 Tooltip | OC · Indicator count · Meet · Below · Not measured |
| 12 Conditional Formatting | Aksen warna tetap per OC |
| 13 Data Validation | DenominatorLOP = 0 → Not Measured, bukan 0% · Threshold = 0 → No Threshold, dikeluarkan dari KPI meet · EvaluationLOP > 1 → Outlier, dikeluarkan dari rata-rata · Province NOT_AVAILABLE di sumber → diturunkan dari AP Name · Baris IsNational dikeluarkan dari agregasi level AP |
| 14 Business Rules | Achievement hanya dihitung bila DenominatorLOP > 0 · Sel Not Measured tidak dihitung sebagai 0% · Meet threshold sadar polaritas: LowerIsBetter membalik tanda gap · Sel Outlier (> 100%) tidak dipakai untuk rata-rata dan ranking · 8 indikator berthreshold 0 dikeluarkan dari % Meet Threshold |

**9 DAX Measure**

```dax
% Meet Threshold (OC) = [% Meet Threshold]  // konteks Outcome
```

### `bullet-oc-indicator` — Indicator Bullet by Outcome

| Blok | Isi |
|---|---|
| 1 Visual Name | Indicator Bullet by Outcome |
| 2 Visual Type | Bullet Chart |
| 3 Power BI Visual | **KPI Visual** |
| 4 Data Source | `Fact_Indicator_Result` |
| 5 Grain | Indicator Level |
| 6 Dimension | OC, Indicator |
| 7 Measures | `Average Achievement`, `Threshold %`, `Average Baseline`, `Cells Meeting` |
| 8 Relationship | `Fact_Indicator_Result`, `Dim_Indicator`, `Dim_AP`, `Dim_Outcome`, `Dim_Date` |
| 10 Interaction | Cross Filter, Tooltip, Drill Through |
| 11 Tooltip | Indicator · Evaluation · Threshold · Baseline · Meet/Assessable · Polarity |
| 12 Conditional Formatting | Evaluation >= Threshold → hijau · < Threshold → merah · Tidak diukur → pola diagonal |
| 13 Data Validation | DenominatorLOP = 0 → Not Measured, bukan 0% · Threshold = 0 → No Threshold, dikeluarkan dari KPI meet · EvaluationLOP > 1 → Outlier, dikeluarkan dari rata-rata · Province NOT_AVAILABLE di sumber → diturunkan dari AP Name · Baris IsNational dikeluarkan dari agregasi level AP |
| 14 Business Rules | Achievement hanya dihitung bila DenominatorLOP > 0 · Sel Not Measured tidak dihitung sebagai 0% · Meet threshold sadar polaritas: LowerIsBetter membalik tanda gap · Sel Outlier (> 100%) tidak dipakai untuk rata-rata dan ranking · 8 indikator berthreshold 0 dikeluarkan dari % Meet Threshold · Small multiples memakai skala X identik 0–100% di keempat panel |

**9 DAX Measure**

```dax
Bullet Value  = [Average Achievement]
Bullet Target = [Threshold %]
Bullet Marker = [Average Baseline]
```

### `trend-oc` — Trend per Outcome FY26 to FY30

| Blok | Isi |
|---|---|
| 1 Visual Name | Trend per Outcome FY26 to FY30 |
| 2 Visual Type | Line Chart |
| 3 Power BI Visual | **Line Chart / Ribbon Chart** |
| 4 Data Source | `Fact_Indicator_Result`, `Dim_Date` |
| 5 Grain | Outcome x Fiscal Year |
| 6 Dimension | OC, FY |
| 7 Measures | `% Meet Threshold`, `Average Achievement` |
| 8 Relationship | `Fact_Indicator_Result`, `Dim_Indicator`, `Dim_AP`, `Dim_Outcome`, `Dim_Date` |
| 10 Interaction | Cross Filter, Tooltip |
| 11 Tooltip | OC · FY · Achievement · Change vs previous FY |
| 12 Conditional Formatting | Naik → hijau · Turun → merah |
| 13 Data Validation | BLOCKED: kolom Year hanya memuat FY30 (468 dari 468 baris) |
| 14 Business Rules | Trend tidak boleh dirender dari satu titik pengukuran |

> Diblokir. Dim_Date sudah disiapkan agar FY26 dapat di-append.

**9 DAX Measure**

```dax
// Membutuhkan minimal 2 titik pengukuran
Achievement YoY = [Average Achievement]
    - CALCULATE ( [Average Achievement], PREVIOUSYEAR ( Dim_Date[Date] ) )
```

---

## Halaman 6 · Gap Analysis

**Tujuan.** Kuadran baseline terhadap evaluasi dan dekomposisi selisih baseline ke evaluasi  
**Persona.** PEARL Team · Technical Specialist · Country Director  
**Slicer.** Outcome · Zone · Indicator · Quadrant · Outlier  
**Drillthrough keluar.** → 3 Area Program (Quadrant + Zone)

| Visual HTML | Power BI Visual | Fact Table | Dimension | Measure | Interaction |
|---|---|---|---|---|---|
| `scatter-quadrant`<br>Quadrant Analysis Baseline x Evaluation (Scatter Quadrant) | Scatter Chart | `Fact_Indicator_Result` | Indicator, Area Program, Zone, OC | `Average Baseline`, `Average Achievement`, `Threshold %`, `Quadrant` | Cross Highlight, Lasso Select, Tooltip, Drill Through |
| `waterfall-gap`<br>Waterfall Baseline to Evaluation (Waterfall) | Waterfall Chart | `Fact_Indicator_Result` | OC | `Average Baseline`, `Average Achievement`, `Weighted Contribution` | Cross Filter, Tooltip |
| `table-quadrant-action`<br>Tindak Lanjut per Kuadran (Table) | Table Visual | `Fact_Indicator_Result` | Quadrant | `Cells Assessable` | Cross Filter, Drill Through ke halaman 3 |
| `small-multiples-zone`<br>Distribusi Kuadran per Zone (Small Multiples) | Scatter Chart (Small Multiples) | `Fact_Indicator_Result` | Zone, Area Program, Indicator | `Average Baseline`, `Average Achievement`, `% Meet Threshold` | Cross Filter, Sync Slicer |

### `scatter-quadrant` — Quadrant Analysis Baseline x Evaluation

| Blok | Isi |
|---|---|
| 1 Visual Name | Quadrant Analysis Baseline x Evaluation |
| 2 Visual Type | Scatter Quadrant |
| 3 Power BI Visual | **Scatter Chart** |
| 4 Data Source | `Fact_Indicator_Result` |
| 5 Grain | Indicator x AP Level |
| 6 Dimension | Indicator, Area Program, Zone, OC |
| 7 Measures | `Average Baseline`, `Average Achievement`, `Threshold %`, `Quadrant` |
| 8 Relationship | `Fact_Indicator_Result`, `Dim_Indicator`, `Dim_AP`, `Dim_Outcome`, `Dim_Date`, `Dim_Zone` |
| 10 Interaction | Cross Highlight, Lasso Select, Tooltip, Drill Through |
| 11 Tooltip | Indicator · AP · Zone · Baseline · Evaluation · Threshold · Gap · Quadrant |
| 12 Conditional Formatting | Meet threshold → hijau · Below → merah · Di bawah garis diagonal → tandai untuk audit data |
| 13 Data Validation | DenominatorLOP = 0 → Not Measured, bukan 0% · Threshold = 0 → No Threshold, dikeluarkan dari KPI meet · EvaluationLOP > 1 → Outlier, dikeluarkan dari rata-rata · Province NOT_AVAILABLE di sumber → diturunkan dari AP Name · Baris IsNational dikeluarkan dari agregasi level AP |
| 14 Business Rules | Achievement hanya dihitung bila DenominatorLOP > 0 · Sel Not Measured tidak dihitung sebagai 0% · Meet threshold sadar polaritas: LowerIsBetter membalik tanda gap · Sel Outlier (> 100%) tidak dipakai untuk rata-rata dan ranking · 8 indikator berthreshold 0 dikeluarkan dari % Meet Threshold · Kuadran adalah pola teramati, bukan penilaian kinerja AP |

**9 DAX Measure**

```dax
Quadrant =
VAR B = [Average Baseline] * 100
VAR E = [Average Achievement] * 100
RETURN SWITCH ( TRUE (),
    B >= 50 && E >= 50, "Q1 Sustain",
    B <  50 && E >= 50, "Q2 Improved",
    B <  50 && E <  50, "Q3 Priority",
    "Q4 Regression" )
```

### `waterfall-gap` — Waterfall Baseline to Evaluation

| Blok | Isi |
|---|---|
| 1 Visual Name | Waterfall Baseline to Evaluation |
| 2 Visual Type | Waterfall |
| 3 Power BI Visual | **Waterfall Chart** |
| 4 Data Source | `Fact_Indicator_Result` |
| 5 Grain | Outcome Level |
| 6 Dimension | OC |
| 7 Measures | `Average Baseline`, `Average Achievement`, `Weighted Contribution` |
| 8 Relationship | `Fact_Indicator_Result`, `Dim_Indicator`, `Dim_AP`, `Dim_Outcome`, `Dim_Date` |
| 10 Interaction | Cross Filter, Tooltip |
| 11 Tooltip | OC · Raw delta pp · Weighted contribution pp · Cells assessable |
| 12 Conditional Formatting | Kontribusi positif → warna OC · Negatif → merah |
| 13 Data Validation | DenominatorLOP = 0 → Not Measured, bukan 0% · Threshold = 0 → No Threshold, dikeluarkan dari KPI meet · EvaluationLOP > 1 → Outlier, dikeluarkan dari rata-rata · Province NOT_AVAILABLE di sumber → diturunkan dari AP Name · Baris IsNational dikeluarkan dari agregasi level AP |
| 14 Business Rules | Achievement hanya dihitung bila DenominatorLOP > 0 · Sel Not Measured tidak dihitung sebagai 0% · Meet threshold sadar polaritas: LowerIsBetter membalik tanda gap · Sel Outlier (> 100%) tidak dipakai untuk rata-rata dan ranking · 8 indikator berthreshold 0 dikeluarkan dari % Meet Threshold · Kontribusi dibobot jumlah sel agar total rekonsiliasi dengan rata-rata evaluasi · Nilai > 100% dipangkas ke 100% sebelum dirata-rata |

**9 DAX Measure**

```dax
Weighted Contribution =
VAR NAll   = CALCULATE ( COUNTROWS ( Fact_Indicator_Result ),
                 ALL ( Dim_Outcome ), Fact_Indicator_Result[IsAssessable] = TRUE () )
VAR NOc    = [Cells Assessable]
VAR DeltaOc = [Average Achievement] - [Average Baseline]
RETURN DeltaOc * DIVIDE ( NOc, NAll ) * 100
```

### `table-quadrant-action` — Tindak Lanjut per Kuadran

| Blok | Isi |
|---|---|
| 1 Visual Name | Tindak Lanjut per Kuadran |
| 2 Visual Type | Table |
| 3 Power BI Visual | **Table Visual** |
| 4 Data Source | `Fact_Indicator_Result` |
| 5 Grain | Quadrant Level |
| 6 Dimension | Quadrant |
| 7 Measures | `Cells Assessable` |
| 8 Relationship | `Fact_Indicator_Result`, `Dim_Indicator`, `Dim_AP`, `Dim_Outcome`, `Dim_Date` |
| 10 Interaction | Cross Filter, Drill Through ke halaman 3 |
| 11 Tooltip | Quadrant · Cells · Action · Owner |
| 12 Conditional Formatting | Warna baris mengikuti kuadran |
| 13 Data Validation | — |
| 14 Business Rules | Setiap kuadran memiliki pemilik tindak lanjut yang ditetapkan |

**9 DAX Measure**

```dax
Cells by Quadrant = CALCULATE ( COUNTROWS ( Fact_Indicator_Result ) )
```

### `small-multiples-zone` — Distribusi Kuadran per Zone

| Blok | Isi |
|---|---|
| 1 Visual Name | Distribusi Kuadran per Zone |
| 2 Visual Type | Small Multiples |
| 3 Power BI Visual | **Scatter Chart (Small Multiples)** |
| 4 Data Source | `Fact_Indicator_Result` |
| 5 Grain | Zone x Indicator x AP |
| 6 Dimension | Zone, Area Program, Indicator |
| 7 Measures | `Average Baseline`, `Average Achievement`, `% Meet Threshold` |
| 8 Relationship | `Fact_Indicator_Result`, `Dim_Indicator`, `Dim_AP`, `Dim_Outcome`, `Dim_Date`, `Dim_Zone` |
| 10 Interaction | Cross Filter, Sync Slicer |
| 11 Tooltip | Zone · Cells · % Meet · Quadrant distribution |
| 12 Conditional Formatting | Warna titik mengikuti Zone |
| 13 Data Validation | — |
| 14 Business Rules | Skala X dan Y identik di keempat panel agar posisi antar zona dapat dibandingkan |

**9 DAX Measure**

```dax
Sama dengan Quadrant, dievaluasi pada konteks Zone
```

---

## Halaman 7 · Data Quality

**Tujuan.** Kelengkapan kolom, sel tidak terukur, nilai duplikat, cakupan formula sumber  
**Persona.** PEARL Team · National Office  
**Slicer.** Column · Source Sheet · Zone · PEARL Review · Severity  
**Drillthrough keluar.** → source cell di workbook asal

| Visual HTML | Power BI Visual | Fact Table | Dimension | Measure | Interaction |
|---|---|---|---|---|---|
| `kpi-dq`<br>Data Quality Cards (Card) | Card Visual | `Fact_Indicator_Result`, `Dim_Indicator`, `Dim_AP`, `Dim_Zone`, `Dim_Province`, `Dim_Outcome`, `Dim_Date`, `Dim_MeasurementStatus`, `Dim_ReviewStatus`, `Dim_Unit`, `Dim_Lineage` | Column | `Measurement Coverage %`, `Empty Columns`, `Duplicate Rows`, `Outlier Count` | Cross Filter |
| `heatmap-column-fill`<br>Kelengkapan Kolom (Heatmap Matrix) | Matrix Visual | `Meta_ColumnProfile` | Column Name | `Fill Rate`, `Distinct Count` | Cross Filter |
| `table-duplicates`<br>Nilai Identik pada Indikator Berbeda (Table) | Table Visual | `Fact_Indicator_Result` | Area Program, Indicator | `Duplicate Cluster Count`, `Duplicate Row Count` | Drill Through ke source cell, Tooltip |
| `kpi-coverage`<br>Workbook Formula dan Source Coverage (Card) | Multi-row Card | `Dim_Lineage` | Source Sheet, Source Range | `Formula Coverage %`, `IFERROR Pattern Count`, `Source Sheet Count` | Tooltip |
| `table-issues`<br>Issue Register (Table) | Table Visual | `Meta_IssueRegister` | Severity, Finding | `Issue Count by Severity` | Cross Filter, Export to Excel |

### `kpi-dq` — Data Quality Cards

| Blok | Isi |
|---|---|
| 1 Visual Name | Data Quality Cards |
| 2 Visual Type | Card |
| 3 Power BI Visual | **Card Visual** |
| 4 Data Source | `Fact_Indicator_Result`, `Dim_Indicator`, `Dim_AP`, `Dim_Zone`, `Dim_Province`, `Dim_Outcome`, `Dim_Date`, `Dim_MeasurementStatus`, `Dim_ReviewStatus`, `Dim_Unit`, `Dim_Lineage` |
| 5 Grain | Dataset Level |
| 6 Dimension | Column |
| 7 Measures | `Measurement Coverage %`, `Empty Columns`, `Duplicate Rows`, `Outlier Count` |
| 8 Relationship | `Fact_Indicator_Result`, `Dim_Indicator`, `Dim_AP`, `Dim_Zone`, `Dim_Province`, `Dim_Outcome`, `Dim_Date`, `Dim_MeasurementStatus`, `Dim_ReviewStatus`, `Dim_Unit`, `Dim_Lineage` |
| 10 Interaction | Cross Filter |
| 11 Tooltip | Metric · Value · Threshold · Severity |
| 12 Conditional Formatting | Coverage < 80% → merah · Empty columns > 0 → merah |
| 13 Data Validation | Province, Indicator Type, Workbook Version terisi 0% |
| 14 Business Rules | Halaman ini bertindak sebagai gate: sel bermasalah tidak boleh disimpulkan |

**9 DAX Measure**

```dax
Measurement Coverage % =
DIVIDE (
    CALCULATE ( COUNTROWS ( Fact_Indicator_Result ),
        Fact_Indicator_Result[IsMeasured] = TRUE () ),
    CALCULATE ( COUNTROWS ( Fact_Indicator_Result ),
        Fact_Indicator_Result[IsNational] = FALSE () ) )
```

### `heatmap-column-fill` — Kelengkapan Kolom

| Blok | Isi |
|---|---|
| 1 Visual Name | Kelengkapan Kolom |
| 2 Visual Type | Heatmap Matrix |
| 3 Power BI Visual | **Matrix Visual** |
| 4 Data Source | `Meta_ColumnProfile` |
| 5 Grain | Column Level |
| 6 Dimension | Column Name |
| 7 Measures | `Fill Rate`, `Distinct Count` |
| 8 Relationship | `Meta_ColumnProfile` |
| 10 Interaction | Cross Filter |
| 11 Tooltip | Column · Fill rate · Distinct count · Data type |
| 12 Conditional Formatting | 0% → merah · < 100% → amber · 100% → hijau · Distinct = 1 → tandai kolom konstan |
| 13 Data Validation | Kolom konstan: Unit, Year, Mapping Status |
| 14 Business Rules | Kolom kosong 100% tidak di-load ke model |

**9 DAX Measure**

```dax
Fill Rate = DIVIDE ( [Non Blank Rows], [Total Rows] )
```

### `table-duplicates` — Nilai Identik pada Indikator Berbeda

| Blok | Isi |
|---|---|
| 1 Visual Name | Nilai Identik pada Indikator Berbeda |
| 2 Visual Type | Table |
| 3 Power BI Visual | **Table Visual** |
| 4 Data Source | `Fact_Indicator_Result` |
| 5 Grain | AP x Numerator x Denominator |
| 6 Dimension | Area Program, Indicator |
| 7 Measures | `Duplicate Cluster Count`, `Duplicate Row Count` |
| 8 Relationship | `Fact_Indicator_Result`, `Dim_AP`, `Dim_Indicator` |
| 10 Interaction | Drill Through ke source cell, Tooltip |
| 11 Tooltip | AP · Numerator · Denominator · Indicators colliding · Source sheet · Source range |
| 12 Conditional Formatting | Klaster duplikat → baris merah |
| 13 Data Validation | 25 baris di 6 AP bernilai identik untuk indikator berbeda |
| 14 Business Rules | Sel dalam klaster duplikat ditandai tidak dapat dipakai sampai rekonsiliasi selesai |

**9 DAX Measure**

```dax
Duplicate Row Count =
COUNTROWS (
    FILTER (
        SUMMARIZE ( Fact_Indicator_Result,
            Fact_Indicator_Result[APKey],
            Fact_Indicator_Result[NumeratorLOP],
            Fact_Indicator_Result[DenominatorLOP],
            "Cnt", COUNTROWS ( Fact_Indicator_Result ) ),
        [Cnt] > 1 && Fact_Indicator_Result[DenominatorLOP] > 0 ) )
```

### `kpi-coverage` — Workbook Formula dan Source Coverage

| Blok | Isi |
|---|---|
| 1 Visual Name | Workbook Formula dan Source Coverage |
| 2 Visual Type | Card |
| 3 Power BI Visual | **Multi-row Card** |
| 4 Data Source | `Dim_Lineage` |
| 5 Grain | Source Sheet Level |
| 6 Dimension | Source Sheet, Source Range |
| 7 Measures | `Formula Coverage %`, `IFERROR Pattern Count`, `Source Sheet Count` |
| 8 Relationship | `Dim_Lineage`, `Fact_Indicator_Result` |
| 10 Interaction | Tooltip |
| 11 Tooltip | Metric · Value · Interpretation |
| 12 Conditional Formatting | Pola IFERROR → merah karena mengubah data hilang menjadi 0 |
| 13 Data Validation | 466 dari 468 baris memakai IFERROR(...,0) |
| 14 Business Rules | Pola IFERROR(...,0) harus diganti menjadi BLANK() di workbook sumber |

**9 DAX Measure**

```dax
IFERROR Pattern Count =
CALCULATE ( COUNTROWS ( Fact_Indicator_Result ),
    CONTAINSSTRING ( RELATED ( Dim_Lineage[EvaluationFormula] ), "IFERROR" ) )
```

### `table-issues` — Issue Register

| Blok | Isi |
|---|---|
| 1 Visual Name | Issue Register |
| 2 Visual Type | Table |
| 3 Power BI Visual | **Table Visual** |
| 4 Data Source | `Meta_IssueRegister` |
| 5 Grain | Issue Level |
| 6 Dimension | Severity, Finding |
| 7 Measures | `Issue Count by Severity` |
| 8 Relationship | `Meta_IssueRegister` |
| 10 Interaction | Cross Filter, Export to Excel |
| 11 Tooltip | Severity · Finding · Impact · Action · Owner · Blocking |
| 12 Conditional Formatting | KRITIS merah · TINGGI amber · SEDANG abu |
| 13 Data Validation | — |
| 14 Business Rules | Issue KRITIS memblokir rilis model Power BI |

**9 DAX Measure**

```dax
Issue Count = COUNTROWS ( Meta_IssueRegister )
```

---

## Visual yang Diblokir

| Visual | Alasan | Jalan keluar |
|---|---|---|
| Filled Map Indonesia (Province) | Kolom Province terisi 0% di sumber | Province diturunkan dari AP Name; Zone Shape Map sebagai pengganti |
| Trend / Ribbon Chart | Kolom Year hanya FY30 | Perbandingan Baseline vs Evaluation pada baris yang sama |
| OC 5 | Dataset hanya memuat OC 1 sampai OC 4 | — |

## Slicer Global (Sync Slicer aktif di seluruh halaman)

| Slicer | Field | Tabel | Tipe | Sync |
|---|---|---|---|---|
| Zone | `Zone` | `Dim_Zone` | dropdown | Ya |
| Outcome | `OC` | `Dim_Outcome` | dropdown | Ya |
| Area Program | `AP` | `Dim_AP` | dropdown | Ya |
| Indicator | `IndicatorCode` | `Dim_Indicator` | dropdown | Ya |
| Measurement Status | `MeasurementStatus` | `Dim_MeasurementStatus` | dropdown | Ya |
| PEARL Review | `PEARLReview` | `Dim_ReviewStatus` | dropdown | Ya |