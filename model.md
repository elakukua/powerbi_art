# Model Power BI — AIM+ FY30

**Sumber:** `Log_data_AIM__vs_Setting_Target.xlsx` → `dataset.json` (468 baris × 48 kolom)
**Pola:** Star schema, dua tabel fakta terpisah karena grain berbeda
**Storage mode:** Import (volume kecil, kadens tahunan)

---

## 1. Ringkasan Model

| Kategori | Tabel | Baris | Catatan |
|---|---|---|---|
| Fakta | `Fact_Indicator_Result` | 442 | Grain: Indicator × Area Program × Fiscal Year |
| Fakta | `Fact_National` | 26 | Grain: Indicator × Fiscal Year — **dipisahkan** |
| Dimensi | `Dim_Indicator` | 26 | |
| Dimensi | `Dim_AP` | 17 | |
| Dimensi | `Dim_Zone` | 4 | |
| Dimensi | `Dim_Province` | 7 | ⚠ diturunkan dari AP Name |
| Dimensi | `Dim_Outcome` | 4 | |
| Dimensi | `Dim_Date` | 1.826 | FY26–FY30, hanya FY30 berdata |
| Dimensi | `Dim_MeasurementStatus` | 4 | |
| Dimensi | `Dim_ReviewStatus` | 2 | |
| Dimensi | `Dim_Unit` | 2 | |
| Dimensi | `Dim_Lineage` | 26 | 8 kolom lineage dikeluarkan dari fakta |
| Metadata | `Meta_ColumnProfile` | 48 | Halaman Data Quality |
| Metadata | `Meta_IssueRegister` | 8 | Halaman Data Quality |
| Parameter | `Param_TopN` | 1 kolom | What-if parameter untuk Top/Bottom N |

---

## 2. Star Schema

```
                       ┌──────────────────┐      ┌──────────────────┐
                       │    Dim_Date      │      │   Dim_Outcome    │
                       │  DateKey    PK   │      │  OutcomeKey  PK  │
                       │  Date            │      │  OC             │
                       │  FY              │      │  OutcomeColour  │
                       │  MeasurementPoint│      └────────┬─────────┘
                       │  HasData         │               │ 1
                       └────────┬─────────┘               │ *
                                │ 1              ┌────────▼──────────┐
                                │ *              │   Dim_Indicator   │
┌──────────────────┐   ┌────────▼────────────────┤  IndicatorKey PK  │
│    Dim_Zone      │ 1 │                         │  OutcomeKey    FK │
│  ZoneKey    PK   ├──►│  Fact_Indicator_Result  │  UnitKey       FK │
│  Zone            │ * │                         │  IndicatorCode    │
│  ZoneColour      │   │  ── keys ──             │  Polarity ★       │
└──────────────────┘   │  IndicatorKey  FK       │  ThresholdStd     │
         ▲ 1           │  APKey         FK       └────────┬──────────┘
         │ *           │  DateKey       FK                │ *
┌────────┴─────────┐   │  LineageKey    FK                │ 1
│     Dim_AP       │ 1 │                         ┌────────▼──────────┐
│  APKey      PK   ├──►│  ── measures ──         │    Dim_Unit       │
│  ZoneKey    FK   │ * │  NumeratorLOP           │  UnitKey     PK   │
│  ProvinceKey FK  │   │  DenominatorLOP ★       │  Unit             │
│  AP             │   │  NumeratorBaseline      │  IsProportion     │
│  APCode ⚠       │   │  DenominatorBaseline    │  FormatString     │
│  FullCycle      │   │  Threshold ★            └───────────────────┘
└────────┬─────────┘   │  GapPP ★                
         │ *           │  Meet ★                 ┌───────────────────┐
         │ 1           │  Quadrant               │ Dim_Measurement   │
┌────────▼─────────┐   │                         │      Status       │
│  Dim_Province ⚠  │   │  ── flags ──            │ MeasurementStatus │
│  ProvinceKey PK  │   │  IsMeasured             │      PK           │
│  Province        │   │  HasThreshold           │ Colour · SortOrder│
│  ProvinceBPS     │   │  IsAssessable ★         └────────┬──────────┘
│  ProvinceSource  │   │  IsOutlier                       │ 1
└──────────────────┘   │  IsDuplicateValue                │ *
                       └───────┬──────────┬───────────────┘
                               │ *        │ *
                       ┌───────▼──────┐  ┌▼──────────────────┐
                       │ Dim_Lineage  │  │ Dim_ReviewStatus  │
                       │ LineageKey PK│  │ PEARLReview   PK  │
                       │ SourceSheet  │  │ Colour            │
                       │ SourceRange  │  └───────────────────┘
                       │ EvalFormula  │
                       │ UsesIfError  │
                       └──────────────┘

  ┌────────────────────────┐        ┌──────────────────────┐
  │    Fact_National       │        │  Meta_ColumnProfile  │  tabel
  │  grain: Indicator × FY │        │  Meta_IssueRegister  │  metadata
  │  DIPISAHKAN dari fakta │        │  (tanpa relasi)      │  terisolasi
  │  utama                 │        └──────────────────────┘
  │  IndicatorKey  FK ─────┼──► Dim_Indicator
  │  DateKey       FK ─────┼──► Dim_Date
  └────────────────────────┘

  ★ = kolom yang memerlukan perlakuan khusus (lihat §6)
  ⚠ = kolom atau tabel dengan masalah integritas (lihat §7)
```

---

## 3. Primary Key dan Foreign Key

| Tabel | Primary Key | Tipe | Foreign Key keluar |
|---|---|---|---|
| `Fact_Indicator_Result` | tidak ada PK tunggal — kunci komposit `IndicatorKey` + `APKey` + `DateKey` | — | `IndicatorKey`, `APKey`, `DateKey`, `LineageKey`, `MeasurementStatus`, `PEARLReview` |
| `Fact_National` | komposit `IndicatorKey` + `DateKey` | — | `IndicatorKey`, `DateKey` |
| `Dim_Indicator` | `IndicatorKey` | text | `OutcomeKey`, `UnitKey` |
| `Dim_AP` | `APKey` | text | `ZoneKey`, `ProvinceKey` |
| `Dim_Zone` | `ZoneKey` | int (surrogate) | — |
| `Dim_Province` | `ProvinceKey` | int (surrogate) | — |
| `Dim_Outcome` | `OutcomeKey` | int (surrogate) | — |
| `Dim_Date` | `DateKey` | int (yyyymmdd) | — |
| `Dim_MeasurementStatus` | `MeasurementStatus` | text | — |
| `Dim_ReviewStatus` | `PEARLReview` | text | — |
| `Dim_Unit` | `UnitKey` | int | — |
| `Dim_Lineage` | `LineageKey` | text (`SourceSheet#SourceRow`) | — |

**Catatan surrogate key.** `APKey` dipakai apa adanya sebagai kunci karena sudah unik (`PAPUA|BIAK-03413`). Alternatif yang lebih hemat memori adalah menggantinya dengan integer di dataflow — direkomendasikan bila volume tumbuh melewati ±50.000 baris. `APCode` **tidak boleh** dipakai sebagai kunci: kode 3413 dipakai dua AP dan dua AP tanpa kode.

---

## 4. Relasi, Kardinalitas, dan Arah Filter

| # | Dari | Ke | Kardinalitas | Arah filter | Aktif |
|---|---|---|---|---|---|
| R1 | `Dim_Indicator[IndicatorKey]` | `Fact_Indicator_Result[IndicatorKey]` | 1 : * | Single | Ya |
| R2 | `Dim_AP[APKey]` | `Fact_Indicator_Result[APKey]` | 1 : * | Single | Ya |
| R3 | `Dim_Date[DateKey]` | `Fact_Indicator_Result[DateKey]` | 1 : * | Single | Ya |
| R4 | `Dim_Lineage[LineageKey]` | `Fact_Indicator_Result[LineageKey]` | 1 : * | Single | Ya |
| R5 | `Dim_MeasurementStatus[MeasurementStatus]` | `Fact_Indicator_Result[MeasurementStatus]` | 1 : * | Single | Ya |
| R6 | `Dim_ReviewStatus[PEARLReview]` | `Fact_Indicator_Result[PEARLReview]` | 1 : * | Single | Ya |
| R7 | `Dim_Outcome[OutcomeKey]` | `Dim_Indicator[OutcomeKey]` | 1 : * | Single | Ya |
| R8 | `Dim_Unit[UnitKey]` | `Dim_Indicator[UnitKey]` | 1 : * | Single | Ya |
| R9 | `Dim_Zone[ZoneKey]` | `Dim_AP[ZoneKey]` | 1 : * | Single | Ya |
| R10 | `Dim_Province[ProvinceKey]` | `Dim_AP[ProvinceKey]` | 1 : * | Single | Ya |
| R11 | `Dim_Indicator[IndicatorKey]` | `Fact_National[IndicatorKey]` | 1 : * | Single | Ya |
| R12 | `Dim_Date[DateKey]` | `Fact_National[DateKey]` | 1 : * | Single | Ya |

**Aturan yang mengikat:**

- **Tidak ada relasi bidirectional.** Ambiguitas propagasi filter adalah sumber angka salah yang paling sering pada model NGO. Bila cross-filter dua arah dibutuhkan pada satu visual, gunakan `CROSSFILTER` di dalam measure, bukan mengubah relasi.
- **Tidak ada relasi fakta ke fakta.** Perbandingan AP versus Nasional dilakukan melalui `Dim_Indicator` dan `Dim_Date` yang dibagi kedua fakta.
- **Snowflake R7–R10 dipertahankan di dataflow, diratakan di model.** `Zone` dan `Province` juga disalin sebagai atribut di `Dim_AP` agar slicer tidak perlu melintasi dua relasi.
- **`Dim_Date` ditandai sebagai date table** pada kolom `[Date]`.

---

## 5. Rekomendasi Tabel Kalender

Dataset hanya memuat FY30, tetapi `Dim_Date` dibangun penuh FY26–FY30 sekarang, sehingga data FY26 dapat di-append tanpa mengubah satu pun visual.

| Kolom | Tipe | Contoh | Kegunaan |
|---|---|---|---|
| `DateKey` | int | 20300930 | Kunci relasi |
| `Date` | date | 2030-09-30 | Kolom yang ditandai date table |
| `FY` | text | FY30 | Tahun fiskal WVI (1 Okt – 30 Sep) |
| `FiscalQuarter` | text | Q4 | Kuartal fiskal |
| `MeasurementPoint` | text | Endline FY30 | Baseline FY26 · Annual Review · Midline FY28 · Endline FY30 |
| `HasData` | boolean | TRUE | **Penting**: menandai FY mana yang benar-benar berdata |
| `FYSort` | int | 5 | Urutan tampilan |

Kolom `HasData` dipakai measure `Trend Available` untuk menonaktifkan visual trend selama hanya satu FY berdata. Ini mencegah line chart dirender dari satu titik pengukuran.

---

## 6. Kolom yang Memerlukan Perlakuan Khusus

| Kolom | Masalah | Perlakuan |
|---|---|---|
| `DenominatorLOP` | Nilai 0 pada 195 baris berarti **tidak diukur**, bukan nol sebenarnya. Berasal dari `=IFERROR(B/C,0)` di workbook sumber | Diubah menjadi `null` di Power Query. Flag `IsMeasured` dibuat dari kondisi ini |
| `Threshold` | Nilai 0 pada 8 indikator berarti **belum ditetapkan**, bukan nol | Diubah menjadi `null`. Flag `HasThreshold`. Dikeluarkan dari `% Meet Threshold` |
| `EvaluationLOP` / `Baseline` | Rasio yang **tidak boleh disimpan** — rata-rata dari rasio bukan rasio dari total | Dihitung ulang di DAX pada konteks filter |
| `Polarity` | Tidak ada di sumber. OIOS 160, OIOS 22, OIOS 27 adalah **lower-is-better** | Ditambahkan di `Dim_Indicator`. Measure `Gap pp` membalik tanda |
| `IsAssessable` | Dasar seluruh KPI pencapaian | Kolom terhitung: terukur **dan** berthreshold **dan** bukan outlier |
| `Meet` | Hasil perbandingan sadar polaritas | Kolom terhitung, `null` bila tidak dapat dinilai |
| `IsNational` | 26 baris ID-NATIONAL bergrain berbeda | Baris dipisahkan ke `Fact_National` |

---

## 7. Masalah Integritas yang Terbawa dari Sumber

| Objek | Masalah | Status |
|---|---|---|
| `Dim_AP[APCode]` | Kode 3413 dipakai dua AP (Biak dan Sentani & Sarmi); dua AP tanpa kode | **Jangan dipakai sebagai kunci.** Gunakan `APKey` |
| `Dim_Province` | Kolom asli terisi 0%. Diturunkan dari `AP Name` menjadi 7 provinsi | ⚠ **Perlu konfirmasi PEARL** sebelum dipakai untuk pelaporan |
| `Fact_Indicator_Result` | 25 baris bernilai identik untuk indikator berbeda dalam AP yang sama, di 10 klaster pada 6 AP | Flag `IsDuplicateValue`. Sel ditandai tidak dapat dipakai |
| `Dim_Indicator[Unit]` | OIOS 2 dan OIOS 3 adalah indikator jumlah tetapi tercatat `%` | Dikoreksi saat ETL, `UnitSource = CORRECTED` |
| `Dim_Date` | Hanya FY30 berdata | Measure `Trend Available` menonaktifkan visual trend |
| `MappingStatus` | Konstan (`Mapped` untuk 468 baris) | Tidak di-load ke model — tanpa daya pembeda |

---

## 8. Kolom yang Tidak Di-load ke Model

| Kolom | Alasan |
|---|---|
| `FactKey` | Kardinalitas 100% (468 nilai unik dari 468 baris). Kolom paling mahal di model dan tidak dipakai measure mana pun |
| `Indicator Type` | Terisi 0% |
| `Workbook Version` | Terisi 0% |
| `Province` (kolom asli) | Terisi 0% — diganti versi turunan di `Dim_Province` |
| `Indicator Dashboard` | Duplikat `Source Sheet` (26 nilai identik) |
| `Source AP Key` | Duplikat `AP Name` |
| `MappingStatus` | Konstan, satu nilai |
| `Geography Level` | Menjadi konsekuensi pemisahan tabel fakta |
| 5 kolom formula | Hanya 18–20 nilai unik untuk 468 baris. Dipindahkan ke `Dim_Lineage` |

Dari 37 kolom sumber: **11 tetap di fakta · 18 pindah ke dimensi · 8 tidak di-load.**

---

## 9. Performa

| Aspek | Kondisi sekarang | Bila volume tumbuh |
|---|---|---|
| Ukuran model | < 1 MB (468 baris) | 5 titik pengukuran × 26 indikator × 17 AP ≈ 2.210 baris — tetap kecil |
| Storage mode | Import | Tetap Import; DirectQuery tidak diperlukan untuk kadens tahunan |
| Kolom termahal | `FactKey` (tidak di-load), `APKey` (string) | Ganti `APKey` dengan surrogate integer |
| Kolom formula | Dipindahkan ke `Dim_Lineage` (26 baris) | Tetap di dimensi — jangan pernah di fakta |
| Query folding | Tidak aktif (sumber JSON) | Pindahkan Staging ke SQL view atau Dataflow |
| Incremental refresh | Tidak diperlukan | Partisi per `FY` bila melewati 1 juta baris |

---

## 10. Urutan Implementasi

| # | Langkah | Prasyarat |
|---|---|---|
| 1 | Jalankan Query 1 Staging, set **Enable load = false** | `dataset.json` tersedia |
| 2 | Muat Query 2–15 sebagai tabel model | Langkah 1 |
| 3 | Tandai `Dim_Date` sebagai date table pada `[Date]` | Langkah 2 |
| 4 | Buat 12 relasi sesuai §4, semua single-direction | Langkah 2 |
| 5 | Sembunyikan seluruh kolom kunci dari report view | Langkah 4 |
| 6 | Muat measure dari `measures.dax`, kelompokkan ke display folder per kategori | Langkah 4 |
| 7 | Set `Dim_Province[Province]` → Data Category = **State or Province** | Langkah 2 |
| 8 | Verifikasi angka acuan di akhir `measures.dax` | Langkah 6 |
| 9 | Bangun halaman sesuai `powerbi_mapping.md` | Langkah 8 |
| 10 | Aktifkan Sync Slicer untuk 6 slicer global lintas 7 halaman | Langkah 9 |

**Gate langkah 8.** Bila `% Meet Threshold` tidak menghasilkan 23,5%, periksa dua hal lebih dulu: apakah baris `IsNational` sudah dikecualikan, dan apakah `DenominatorLOP = 0` sudah diubah menjadi `BLANK`. Kedua kesalahan itu menghasilkan angka yang tampak wajar tetapi salah secara konsisten.
