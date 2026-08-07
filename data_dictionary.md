# Data Dictionary — AIM+ FY30

**Dataset:** `dataset.json` · 468 baris · 48 kolom  
**Sumber:** Log_data_AIM__vs_Setting_Target.xlsx (Sheet1, 468 baris x 37 kolom)

Kolom bertanda ⚠ memerlukan tindakan sebelum model Power BI dirilis.

| Field | Tipe Data | Deskripsi | Source Table | Nullable | Fill | Contoh | Klasifikasi |
|---|---|---|---|---|---|---|---|
| ⚠ `FactKey` | text | Kunci gabungan Indicator|Zone|AP|FY dari workbook sumber. Kardinalitas 100% — jangan di-load ke model. | `Fact_Indicator_Result` | Tidak | 100.0% | `OIOS-160|PAPUA|BIAK-03413|FY30` | Degenerate |
| ⚠ `FY` | text | Tahun fiskal. Hanya FY30 di dataset ini sehingga trend tidak dapat dibangun. | `Dim_Date` | Tidak | 100.0% | `FY30` | Dimension |
| `GeographyLevel` | text | Area Program atau National. Penanda grain campur. | `Dim_AP` | Tidak | 100.0% | `Area Program` | Dimension |
| `IndicatorKey` | text | Kunci indikator OIOS. 26 nilai. | `Dim_Indicator` | Tidak | 100.0% | `OIOS-160` | Dimension |
| `IndicatorCode` | text | Kode indikator yang ditampilkan ke pengguna. | `Dim_Indicator` | Tidak | 100.0% | `OIOS 160` | Dimension |
| `IndicatorName` | text | Nama lengkap indikator OIOS. | `Dim_Indicator` | Tidak | 100.0% | `OIOS 160: Prevalence of underweight in c` | Dimension |
| `OC` | text | Outcome OC 1 sampai OC 4. Tidak ada OC 5 di dataset. | `Dim_Outcome` | Tidak | 100.0% | `OC 1` | Dimension |
| ⚠ `Unit` | text | Satuan indikator. DIKOREKSI: OIOS 2 dan OIOS 3 adalah Number, bukan %. | `Dim_Unit` | Tidak | 100.0% | `%` | Dimension |
| `UnitSource` | text | SOURCE bila dari file asli, CORRECTED bila diperbaiki saat ETL. | `Meta_ColumnProfile` | Tidak | 100.0% | `SOURCE` | Metadata |
| `Polarity` | text | HigherIsBetter atau LowerIsBetter. Menentukan arah gap dan pewarnaan RAG. | `Dim_Indicator` | Tidak | 100.0% | `LowerIsBetter` | Dimension |
| `APKey` | text | Kunci Area Program. Surrogate key yang direkomendasikan. Termasuk ID-NATIONAL. | `Dim_AP` | Tidak | 100.0% | `PAPUA|BIAK-03413` | Dimension |
| `AP` | text | Nama Area Program. 17 nilai pada baris AP. | `Dim_AP` | Ya | 94.4% | `Biak` | Dimension |
| ⚠ `APCode` | text | Kode AP numerik. TIDAK VALID sebagai kunci: 3413 dipakai dua AP, 2 AP tanpa kode. | `Dim_AP` | Ya | 83.3% | `3413` | Dimension |
| `APDisplayName` | text | Nama tampilan AP dengan kode. | `Dim_AP` | Ya | 94.4% | `Biak -03413` | Dimension |
| `Zone` | text | Zona WVI: NTT, Sambawa, Kalbar, Papua. | `Dim_Zone` | Ya | 94.4% | `Papua` | Dimension |
| ⚠ `Province` | text | Nama provinsi. DITURUNKAN dari AP Name — kolom asli terisi 0%. | `Dim_Province` | Ya | 94.4% | `Papua` | Dimension |
| ⚠ `ProvinceBPS` | text | Kode provinsi BPS 2 digit. Diturunkan, perlu konfirmasi PEARL. | `Dim_Province` | Ya | 94.4% | `94` | Dimension |
| `ProvinceSource` | text | DERIVED_FROM_AP_NAME atau NOT_AVAILABLE. | `Meta_ColumnProfile` | Tidak | 100.0% | `DERIVED_FROM_AP_NAME` | Metadata |
| `FullCycle` | text | Yes, No, atau National Full Cycle. | `Dim_AP` | Tidak | 100.0% | `Yes` | Dimension |
| `PEARLReview` | text | Reviewed atau Pending. Null pada baris nasional. | `Dim_ReviewStatus` | Ya | 94.4% | `Pending` | Dimension |
| `NumeratorLOP` | decimal number | Numerator Life of Project. Pembilang evaluasi. | `Fact_Indicator_Result` | Tidak | 100.0% | `0.0` | Fact |
| ⚠ `DenominatorLOP` | decimal number | Denominator Life of Project. NILAI 0 BERARTI TIDAK DIUKUR, bukan nol sebenarnya. | `Fact_Indicator_Result` | Tidak | 100.0% | `0.0` | Fact |
| `NumeratorBaseline` | decimal number | Numerator baseline. | `Fact_Indicator_Result` | Tidak | 100.0% | `0.0` | Fact |
| `DenominatorBaseline` | decimal number | Denominator baseline. 0 berarti baseline tidak diukur. | `Fact_Indicator_Result` | Tidak | 100.0% | `0.0` | Fact |
| `EvaluationLOP` | decimal number | Rasio numerator dibagi denominator. Harus dihitung ulang di DAX, tidak disimpan. | `— (measure, tidak disimpan)` | Ya | 58.3% | `0.195429` | Measure (hitung DAX) |
| `Baseline` | decimal number | Rasio baseline. Harus dihitung ulang di DAX. | `— (measure, tidak disimpan)` | Ya | 53.4% | `0.315873` | Measure (hitung DAX) |
| `Threshold` | decimal number | Threshold indikator dalam proporsi 0–1. Nilai 0 berarti belum ditetapkan. | `Fact_Indicator_Result` | Tidak | 100.0% | `0.0` | Fact |
| `Target` | decimal number | Sinonim Threshold, disediakan agar pemetaan istilah Power BI konsisten. | `Fact_Indicator_Result` | Tidak | 100.0% | `0.0` | Fact |
| `Achievement` | decimal number | Evaluasi dalam persen. Turunan untuk kenyamanan prototipe. | `— (measure, tidak disimpan)` | Ya | 58.3% | `19.54` | Measure (hitung DAX) |
| `ThresholdPct` | decimal number | Threshold dalam persen. | `Fact_Indicator_Result` | Tidak | 100.0% | `0.0` | Fact |
| `BaselinePct` | decimal number | Baseline dalam persen. | `— (measure, tidak disimpan)` | Ya | 53.4% | `31.59` | Measure (hitung DAX) |
| `Gap` | decimal number | Selisih evaluasi terhadap threshold dalam poin persentase, SUDAH sadar polaritas. | `— (measure, tidak disimpan)` | Ya | 56.8% | `-2.54` | Measure (hitung DAX) |
| `Meet` | boolean | True bila memenuhi threshold sesuai polaritas. Null bila tidak dapat dinilai. | `— (measure, tidak disimpan)` | Ya | 56.8% | `False` | Measure (hitung DAX) |
| `Status` | text | Sinonim MeasurementStatus. | `Dim_MeasurementStatus` | Tidak | 100.0% | `Not Measured` | Dimension |
| `MeasurementStatus` | text | Measured, Not Measured, No Threshold, atau Outlier. | `Dim_MeasurementStatus` | Tidak | 100.0% | `Not Measured` | Dimension |
| `AchievementBand` | text | Band 0–19%, 20–39%, 40–59%, 60–79%, 80–100%, atau Not Measured. | `Dim_Band` | Tidak | 100.0% | `Not Measured` | Dimension |
| `GapCategory` | text | Meet or Above, Gap 0–10 pp, Gap 10–30 pp, Gap > 30 pp, atau Not Assessable. | `Dim_Band` | Tidak | 100.0% | `Not Assessable` | Dimension |
| ⚠ `IsNational` | boolean | True untuk 26 baris ID-NATIONAL. Wajib dikecualikan dari agregasi AP. | `Fact_Indicator_Result` | Tidak | 100.0% | `False` | Flag |
| `IsMeasured` | boolean | True bila DenominatorLOP > 0. | `Fact_Indicator_Result` | Tidak | 100.0% | `False` | Flag |
| `HasThreshold` | boolean | True bila Threshold > 0. | `Fact_Indicator_Result` | Tidak | 100.0% | `False` | Flag |
| `IsAssessable` | boolean | True bila terukur, berthreshold, dan bukan outlier. Dasar KPI % Meet Threshold. | `Fact_Indicator_Result` | Tidak | 100.0% | `False` | Flag |
| `IsOutlier` | boolean | True bila evaluasi atau baseline melebihi 100%. | `Fact_Indicator_Result` | Tidak | 100.0% | `False` | Flag |
| `SourceSheet` | text | Sheet asal di workbook sumber. | `Dim_Lineage` | Tidak | 100.0% | `IND160 Dashboard` | Dimension |
| `SourceRow` | whole number | Baris asal di workbook sumber. | `Dim_Lineage` | Tidak | 100.0% | `6` | Dimension |
| `SourceRange` | text | Rentang sel asal. | `Dim_Lineage` | Tidak | 100.0% | `A6:K6` | Dimension |
| `EvaluationSourceCell` | text | Sel formula evaluasi di workbook sumber. | `Dim_Lineage` | Tidak | 100.0% | `D6` | Dimension |
| ⚠ `EvaluationFormula` | text | Formula Excel asli. Pola IFERROR(...,0) adalah akar masalah nol palsu. | `Dim_Lineage` | Tidak | 100.0% | `'=IFERROR(B6/C6,0)` | Dimension |
| ⚠ `MappingStatus` | text | Selalu Mapped. Kolom konstan tanpa daya pembeda. | `Dim_Lineage` | Tidak | 100.0% | `Mapped` | Dimension |

## Klasifikasi Ringkas

| Klasifikasi | Jumlah kolom | Perlakuan di model |
|---|---|---|
| Dimension | 27 | Pindah ke tabel dimensi |
| Fact | 7 | Disimpan di Fact_Indicator_Result |
| Measure (hitung DAX) | 6 | TIDAK disimpan — dihitung ulang di DAX |
| Flag | 5 | Kolom terhitung di fakta |
| Metadata | 2 | Tabel metadata terpisah |
| Degenerate | 1 | Jangan di-load |

## Kolom yang Digunakan Visual Mana

| Field / Measure | Digunakan oleh visual |
|---|---|
| `% Below Threshold` | % Below Threshold, Gap Decomposition Tree |
| `% Meet Threshold` | % Meet Threshold, Bottom Area Program Ranking, Distribusi Kuadran per Zone, Filled Map Indonesia, Heatmap Area Program x Outcome, Indikator Terjauh dari Threshold, OC Distribution Donut, OC Summary Cards, Top Area Program Ranking, Trend per Outcome FY26 to FY30, Zone Shape Map, Zone vs National Threshold |
| `Area Program` | % Below Threshold, % Meet Threshold, Achievement by Zone, Average Baseline, Average Evaluation, Bottom Area Program Ranking, Distribusi Kuadran per Zone, Drill Hierarchy Status, Gap Decomposition Tree, Heatmap Area Program x Outcome, National Achievement Gauge, Nilai Identik pada Indikator Berbeda, Quadrant Analysis Baseline x Evaluation, Top Area Program Ranking, Total Area Programs |
| `Average Achievement` | Average Evaluation, Bottom Area Program Ranking, Distribusi Kuadran per Zone, Evaluation vs Threshold Scatter, Indicator Bullet by Outcome, Indicator Matrix, Indikator Terjauh dari Threshold, Quadrant Analysis Baseline x Evaluation, Top Area Program Ranking, Trend per Outcome FY26 to FY30, Waterfall Baseline to Evaluation |
| `Average Baseline` | Average Baseline, Distribusi Kuadran per Zone, Indicator Bullet by Outcome, Quadrant Analysis Baseline x Evaluation, Waterfall Baseline to Evaluation |
| `Cells Assessable` | % Meet Threshold, Heatmap Area Program x Outcome, Indicator Matrix, OC Summary Cards, Tindak Lanjut per Kuadran |
| `Cells Below` | Achievement by Zone, Gap Decomposition Tree |
| `Cells Meeting` | % Meet Threshold, Achievement by Zone, Heatmap Area Program x Outcome, Indicator Bullet by Outcome, Indicator Matrix |
| `Cells Not Measured` | Achievement by Zone, OC Summary Cards |
| `Column` | Data Quality Cards |
| `Column Name` | Kelengkapan Kolom |
| `Count AP` | Filled Map Indonesia, Total Area Programs, Zone Shape Map |
| `Count AP Measured` | Indicator Matrix |
| `Count Indicator` | OC Distribution Donut, OC Summary Cards, Total Indicators |
| `Distinct Count` | Kelengkapan Kolom |
| `Duplicate Cluster Count` | Nilai Identik pada Indikator Berbeda |
| `Duplicate Row Count` | Nilai Identik pada Indikator Berbeda |
| `Duplicate Rows` | Data Quality Cards |
| `Empty Columns` | Data Quality Cards |
| `FY` | Trend per Outcome FY26 to FY30 |
| `Fill Rate` | Drill Hierarchy Status, Kelengkapan Kolom |
| `Finding` | Issue Register |
| `Formula Coverage %` | Workbook Formula dan Source Coverage |
| `Gap` | Indicator Matrix, Indikator Terjauh dari Threshold |
| `Gap to Threshold` | National Achievement Gauge |
| `IFERROR Pattern Count` | Workbook Formula dan Source Coverage |
| `Indicator` | % Below Threshold, % Meet Threshold, Average Baseline, Average Evaluation, Distribusi Kuadran per Zone, Drill Hierarchy Status, Evaluation vs Threshold Scatter, Gap Decomposition Tree, Indicator Bullet by Outcome, Indicator Matrix, Indikator Terjauh dari Threshold, National Achievement Gauge, Nilai Identik pada Indikator Berbeda, Quadrant Analysis Baseline x Evaluation, Total Indicators |
| `Issue Count by Severity` | Issue Register |
| `Measurement Coverage %` | Data Quality Cards |
| `OC` | Evaluation vs Threshold Scatter, Gap Decomposition Tree, Heatmap Area Program x Outcome, Indicator Bullet by Outcome, Indicator Matrix, Indikator Terjauh dari Threshold, OC Distribution Donut, OC Summary Cards, Quadrant Analysis Baseline x Evaluation, Trend per Outcome FY26 to FY30, Waterfall Baseline to Evaluation |
| `Outcome` | OC Distribution Donut |
| `Outlier Count` | Data Quality Cards |
| `Province` | Drill Hierarchy Status, Filled Map Indonesia, Zone Shape Map |
| `ProvinceBPS` | Filled Map Indonesia |
| `Quadrant` | Quadrant Analysis Baseline x Evaluation, Tindak Lanjut per Kuadran |
| `Rank AP` | Bottom Area Program Ranking, Top Area Program Ranking |
| `Severity` | Issue Register |
| `Source Range` | Workbook Formula dan Source Coverage |
| `Source Sheet` | Workbook Formula dan Source Coverage |
| `Source Sheet Count` | Workbook Formula dan Source Coverage |
| `Sum Denominator` | Evaluation vs Threshold Scatter |
| `Threshold %` | Evaluation vs Threshold Scatter, Indicator Bullet by Outcome, Indicator Matrix, Indikator Terjauh dari Threshold, Quadrant Analysis Baseline x Evaluation |
| `Weighted Achievement %` | National Achievement Gauge |
| `Weighted Contribution` | Waterfall Baseline to Evaluation |
| `Weighted Threshold %` | National Achievement Gauge, Zone vs National Threshold |
| `Zone` | Achievement by Zone, Bottom Area Program Ranking, Distribusi Kuadran per Zone, Drill Hierarchy Status, Gap Decomposition Tree, Heatmap Area Program x Outcome, National Achievement Gauge, Quadrant Analysis Baseline x Evaluation, Top Area Program Ranking, Total Area Programs, Zone Shape Map, Zone vs National Threshold |