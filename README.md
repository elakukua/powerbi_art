# AIM+ FY30 — Interactive Dashboard Specification

Prototipe HTML interaktif hasil **reverse engineering** dari tujuh wireframe SVG
(`WF_1` … `WF_7`), dipakai sebagai referensi implementasi Power BI.

Setiap visual memiliki **14 blok metadata** yang dapat dibuka langsung dari
antarmuka: klik ikon **ⓘ** pada judul visual mana pun.

---

## Cara menjalankan

Buka `index.html` di browser. **Tidak perlu server, tidak perlu build step,
tidak ada dependensi internet.**

```
aimplus-dashboard/
├── index.html            ← buka file ini
├── style.css
├── script.js             ← termasuk data tersemat
├── dataset.json          ← untuk Power Query
├── dashboard.json        ← konfigurasi + metadata 32 visual
├── powerbi_mapping.md
├── data_dictionary.md
├── powerquery.m
├── measures.dax
├── model.md
└── README.md
```

Stack: **HTML5 + CSS + SVG native + vanilla JavaScript.** Tanpa framework, tanpa
Bootstrap, Tailwind, React, Vue, Angular, Chart.js, atau D3. Semua chart dibangun
dengan elemen SVG yang dibuat lewat `document.createElementNS`.

> **Catatan teknis.** `script.js` memuat salinan data tersemat (`COLS` + `ROWS`)
> agar dashboard berjalan dari `file://` tanpa terhalang CORS. `dataset.json`
> disertakan terpisah dengan isi yang sama untuk konsumsi Power Query. Keduanya
> dihasilkan dari satu sumber sehingga tidak dapat berbeda.

---

## Yang ada di dalam

| Halaman | Visual | Catatan |
|---|---|---|
| 1 Executive Summary | 6 KPI Card, Gauge, Donut, Stacked Bar, Zone Shape Map, Exception Table | — |
| 2 Indicator Analysis | Matrix 26 indikator, Decomposition Tree, Scatter | — |
| 3 Area Program Performance | Top 8, Bottom 8, Heatmap AP × OC | — |
| 4 Province Dashboard | Blocked banner, Filled Map (derived), Drill hierarchy, Bullet per zona | ⚠ Province diblokir di sumber |
| 5 OC Dashboard | 4 KPI OC, 4 panel Bullet Chart small multiples, Trend | ⚠ Trend diblokir |
| 6 Gap Analysis | 4 KPI, Scatter Quadrant, Waterfall, Action Table, Small Multiples per zona | — |
| 7 Data Quality | 4 KPI, Column fill heatmap, Duplicate clusters, Coverage grid, Issue register | — |

**32 visual terdaftar** di `dashboard.json`, masing-masing dengan 14 blok metadata.

### Interaksi yang berfungsi

- **6 slicer global** dengan cascading: pilihan pada satu slicer mempersempit opsi slicer lain
- **Cross-filter dengan klik**: klik irisan donut, bentuk peta, baris tabel, atau chip filter
- **Tooltip pada hover** untuk setiap mark, memuat numerator, denominator, threshold, gap, status, dan source cell
- **Drillthrough**: klik baris tabel indikator → halaman 2; klik baris AP → halaman 5
- **Metadata inspector**: ikon ⓘ pada setiap visual membuka drawer 14 blok
- **Chip filter aktif** dapat diklik untuk dihapus
- Tekan **Esc** untuk menutup drawer dan tooltip

---

## Angka acuan (tanpa filter)

Gunakan angka ini untuk memverifikasi implementasi DAX. Semuanya dihitung ulang
di JavaScript dengan logika yang identik dengan `measures.dax`.

| Measure | Nilai |
|---|---|
| Cells Total (AP) | 442 |
| Cells Measured | 250 |
| Cells Not Measured | 192 |
| Cells Outlier | 7 |
| **Cells Assessable** | **243** |
| Cells Meeting | 57 |
| Cells Below | 186 |
| **% Meet Threshold** | **23,5%** |
| Average Achievement | 44,4% |
| Average Baseline | 46,0% |
| Weighted Achievement | 27,5% |
| Weighted Threshold | 80,3% |
| Gap to Threshold | −52,8 pp |

`Cells Assessable = Cells Meeting + Cells Below` — 243 = 57 + 186 ✓

---

## Tiga hal yang perlu Anda ketahui

### 1. Angka di sini berbeda dari wireframe SVG — dan itu disengaja

Wireframe SVG menghitung `% Meet Threshold` sebagai **28,4%**. Prototipe ini
menghasilkan **23,5%**. Dua perubahan yang menyebabkannya, keduanya perbaikan:

| Perubahan | Dampak |
|---|---|
| **Polaritas diterapkan.** OIOS 160 (underweight), OIOS 22 (mengalami kekerasan), dan OIOS 27 (perkawinan anak) adalah *lower-is-better*. Di wireframe, semua indikator dibandingkan dengan `eval ≥ threshold`, yang membalik arti ketiga indikator ini | 65 → 57 sel memenuhi |
| **Outlier dikeluarkan dari sel assessable.** 7 sel bernilai > 100% (terparah: indikator 63 di Timor Perbatasan-Belu = 1.230,8%) tidak dapat dinilai secara wajar | 250 → 243 sel assessable |

Bila Anda ingin angka yang sama dengan wireframe, ubah definisi `Meet` di
`powerquery.m` menjadi tanpa polaritas dan masukkan outlier ke `IsAssessable`.
Rekomendasi kami: jangan — versi ini yang benar.

### 2. Province diturunkan, bukan diambil dari sumber

Kolom `Province` di file asli terisi **0% dari 468 baris**. Untuk membuat halaman 4
dan Filled Map dapat didemonstrasikan, `Province` diturunkan dari `AP Name`
menjadi 7 provinsi:

| Zone | Province | BPS | Area Program |
|---|---|---|---|
| Papua | Papua | 94 | Biak, Sentani & Sarmi |
| NTT | Nusa Tenggara Timur | 53 | Ende, Manggarai, Manggarai Timur, Nagekeo Ngada, Sumba Barat Daya, Timor Perbatasan-Belu, Timor Perbatasan-Malaka, Timor Tengah Selatan |
| Kalbar | Kalimantan Barat | 61 | Bengkayang, Kubu Raya, Landak |
| Sambawa | DKI Jakarta | 31 | Jakarta Utara |
| Sambawa | Nusa Tenggara Barat | 52 | Lombok (East and North) |
| Sambawa | Sumatera Utara | 12 | Nias Selatan |
| Sambawa | Jawa Timur | 35 | Simokerto |

Setiap baris ditandai `ProvinceSource = DERIVED_FROM_AP_NAME`. **Turunan ini harus
dikonfirmasi PEARL sebelum dipakai untuk pelaporan.** Kode BPS pun asumsi.

### 3. Nol bukan nol

Workbook sumber memakai `=IFERROR(B/C,0)` pada 466 dari 468 baris. Akibatnya
**192 sel yang tidak diukur tersimpan sebagai angka 0**. Bila ini tidak diperbaiki
saat ETL, seluruh rata-rata dan ranking akan salah — dan salahnya konsisten satu
arah, sehingga tidak akan terlihat sebagai anomali.

`powerquery.m` menangani ini di langkah `NullifyZeros`. Prototipe HTML menandainya
sebagai `Not Measured` dan **tidak pernah** merendernya sebagai 0%. Perhatikan sel
bertekstur diagonal pada matriks dan heatmap.

---

## Urutan implementasi Power BI

| # | Langkah | Berkas acuan |
|---|---|---|
| 1 | Impor `dataset.json` lewat Power Query | `powerquery.m` Query 1 |
| 2 | Pecah menjadi 2 fakta + 10 dimensi + 2 metadata | `powerquery.m` Query 2–15 |
| 3 | Bangun 12 relasi, semua single-direction | `model.md` §4 |
| 4 | Tandai `Dim_Date` sebagai date table | `model.md` §5 |
| 5 | Muat measure, kelompokkan per display folder | `measures.dax` |
| 6 | Verifikasi terhadap angka acuan di atas | `measures.dax` §akhir |
| 7 | Bangun 7 halaman sesuai pemetaan visual | `powerbi_mapping.md` |
| 8 | Aktifkan Sync Slicer untuk 6 slicer global | `dashboard.json` |

---

## Delapan prasyarat sebelum rilis

Diambil dari issue register di halaman 7. Tiga pertama bersifat memblokir.

| Sev | Temuan | Tindakan |
|---|---|---|
| 🔴 | Grain campur: 26 baris `ID-NATIONAL` di tabel yang sama dengan 442 baris AP | Pisahkan ke `Fact_National` |
| 🔴 | `IFERROR(...,0)` membuat 192 sel tidak terukur tampil sebagai 0% | Ganti ke `BLANK()`, tandai `NotMeasured` |
| 🔴 | Kolom `Province` terisi 0% | Isi Province dan kode BPS, atau sahkan turunan |
| 🟠 | 25 baris bernilai identik untuk indikator berbeda di 6 AP | Rekonsiliasi kriteria `SUMIFS` di workbook sumber |
| 🟠 | `APCode` 3413 dipakai dua AP; dua AP tanpa kode | Gunakan `APKey` sebagai surrogate key |
| 🟠 | OIOS 2 dan OIOS 3 indikator jumlah tetapi `Unit` tercatat `%` | Sudah dikoreksi saat ETL — konfirmasi ke Technical Specialist |
| ⚪ | 8 dari 26 indikator berthreshold 0 sehingga lolos otomatis | Tetapkan threshold atau kecualikan dari KPI |
| ⚪ | Kolom `Year` hanya FY30 | Append data FY26 agar trend dapat dibangun |

---

## Batas interpretasi

Prototipe ini adalah **referensi implementasi**, bukan laporan hasil.

- Nilai berasal dari log data AIM+ yang diunggah dan **bukan hasil resmi Wahana Visi Indonesia**
- **FY30 adalah satu titik pengukuran.** Tidak ada trend, tidak ada bukti dampak, tidak ada atribusi
- Peringkat Area Program adalah **urutan visual**, bukan penilaian kinerja program
- Angka rendah pada suatu AP dapat berarti **kebutuhan awal yang tinggi**, bukan kegagalan program
- Sel bertanda "tidak diukur" **bukan nol persen** dan tidak boleh diperlakukan sebagai nol
- Ambang conditional formatting (60% / 30%) adalah **contoh** dan belum disahkan PEARL
