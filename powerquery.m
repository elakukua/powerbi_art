// ═══════════════════════════════════════════════════════════════════════════
//  AIM+ FY30 — Power Query (M)
//  Sumber : dataset.json  (hasil normalisasi Final_Data_Long_Data.xlsx)
//  Tujuan : casting tipe, pembersihan null, kolom turunan, pemecahan Star Schema
//
//  CATATAN PENTING
//  Workbook sumber memakai pola =IFERROR(B/C,0) sehingga sel yang TIDAK DIUKUR
//  tersimpan sebagai angka 0. Query di bawah mengubahnya menjadi null dan
//  menandainya sebagai "Not Measured". Tanpa langkah ini seluruh rata-rata,
//  ranking, dan % pencapaian akan salah.
//
//  Cara pakai: Power BI Desktop → Transform data → Advanced Editor →
//  tempel satu query per section (masing-masing let ... in adalah satu query).
// ═══════════════════════════════════════════════════════════════════════════


// ─────────────────────────────────────────────────────────────────────────────
// QUERY 0 — Parameter
// ─────────────────────────────────────────────────────────────────────────────
// p_SourcePath  (Text)  : folder berisi dataset.json
// p_MinAssessCells (Whole Number, default 3) : minimum sel agar AP masuk ranking
// p_OutlierCap (Decimal, default 1.0) : batas atas rasio yang dianggap valid


// ─────────────────────────────────────────────────────────────────────────────
// QUERY 1 — Staging: baca JSON dan casting tipe
// ─────────────────────────────────────────────────────────────────────────────
let
    Source        = Json.Document( File.Contents( p_SourcePath & "dataset.json" ) ),
    ToTable       = Table.FromList( Source, Splitter.SplitByNothing(), null, null,
                        ExtraValues.Error ),
    Expanded      = Table.ExpandRecordColumn( ToTable, "Column1",
                        {
                          "FactKey","FY","GeographyLevel",
                          "IndicatorKey","IndicatorCode","IndicatorName","OC",
                          "Unit","UnitSource","Polarity",
                          "APKey","AP","APCode","APDisplayName","Zone",
                          "Province","ProvinceBPS","ProvinceSource",
                          "FullCycle",
                          "NumeratorLOP","DenominatorLOP",
                          "DeltaPP","TargetDeltaPP","TargetDeltaRaw","TargetDeltaStatus",
                          "NumeratorBaseline","DenominatorBaseline",
                          "Threshold",
                          "SourceSheet","SourceRow","SourceRange",
                          "EvaluationSourceCell","EvaluationFormula","MappingStatus"
                        } ),

    // ── casting tipe eksplisit ───────────────────────────────────────────
    Typed = Table.TransformColumnTypes( Expanded, {
                { "FactKey",              type text     },
                { "FY",                   type text     },
                { "GeographyLevel",       type text     },
                { "IndicatorKey",         type text     },
                { "IndicatorCode",        type text     },
                { "IndicatorName",        type text     },
                { "OC",                   type text     },
                { "Unit",                 type text     },
                { "UnitSource",           type text     },
                { "Polarity",             type text     },
                { "APKey",                type text     },
                { "AP",                   type text     },
                { "APCode",               type text     },
                { "APDisplayName",        type text     },
                { "Zone",                 type text     },
                { "Province",             type text     },
                { "ProvinceBPS",          type text     },
                { "ProvinceSource",       type text     },
                { "FullCycle",            type text     },
                { "NumeratorLOP",         type number   },
                { "DenominatorLOP",       type number   },
                { "NumeratorBaseline",    type number   },
                { "DenominatorBaseline",  type number   },
                { "Threshold",            type number   },
                { "DeltaPP",              type number   },
                { "TargetDeltaPP",        type nullable number },
                { "TargetDeltaRaw",       type nullable number },
                { "TargetDeltaStatus",    type text     },
                { "SourceSheet",          type text     },
                { "SourceRow",            Int64.Type    },
                { "SourceRange",          type text     },
                { "EvaluationSourceCell", type text     },
                { "EvaluationFormula",    type text     },
                { "MappingStatus",        type text     }
            } ),

    // ── pembersihan: whitespace dan string kosong menjadi null ───────────
    Trimmed = Table.TransformColumns( Typed,
                List.Transform(
                    { "AP","Zone","Province","APCode","IndicatorCode","TargetDeltaStatus" },
                    each { _, (v) => if v = null then null
                                     else if Text.Trim( Text.From(v) ) = "" then null
                                     else Text.Trim( Text.From(v) ), type nullable text } ) ),

    // ── KRITIS: nol palsu dari IFERROR(...,0) menjadi null ──────────────
    NullifyZeros = Table.TransformColumns( Trimmed, {
                { "DenominatorLOP",      each if _ = 0 then null else _, type nullable number },
                { "DenominatorBaseline", each if _ = 0 then null else _, type nullable number },
                { "Threshold",           each if _ = 0 then null else _, type nullable number }
            } ),

    // ── flag grain: baris nasional dipisahkan dari baris AP ─────────────
    AddGrain = Table.AddColumn( NullifyZeros, "GrainLevel",
                each if [APKey] = "ID-NATIONAL" then "National" else "AreaProgram", type text ),

    // ── rasio dihitung ulang, bukan mengambil kolom Excel ──────────────
    AddEval = Table.AddColumn( AddGrain, "EvaluationLOP",
                each if [DenominatorLOP] = null then null
                     else [NumeratorLOP] / [DenominatorLOP], type nullable number ),
    AddBase = Table.AddColumn( AddEval, "BaselineRatio",
                each if [DenominatorBaseline] = null then null
                     else [NumeratorBaseline] / [DenominatorBaseline], type nullable number ),

    // ── flag kualitas ──────────────────────────────────────────────────
    AddOutlier = Table.AddColumn( AddBase, "IsOutlier",
                each ( [EvaluationLOP] <> null and [EvaluationLOP] > p_OutlierCap )
                  or ( [BaselineRatio] <> null and [BaselineRatio] > p_OutlierCap ), type logical ),
    AddMeasured = Table.AddColumn( AddOutlier, "IsMeasured",
                each [DenominatorLOP] <> null, type logical ),
    AddHasThr = Table.AddColumn( AddMeasured, "HasThreshold",
                each [Threshold] <> null, type logical ),
    AddAssess = Table.AddColumn( AddHasThr, "IsAssessable",
                each [IsMeasured] and [HasThreshold] and not [IsOutlier], type logical ),

    // ── Status pengukuran ──────────────────────────────────────────────
    AddStatus = Table.AddColumn( AddAssess, "MeasurementStatus",
                each if not [IsMeasured]  then "Not Measured"
                     else if [IsOutlier]  then "Outlier"
                     else if not [HasThreshold] then "No Threshold"
                     else "Measured", type text ),

    // ── Gap sadar polaritas ────────────────────────────────────────────
    AddGap = Table.AddColumn( AddStatus, "GapPP",
                each if not [IsAssessable] then null
                     else let raw = ( [EvaluationLOP] - [Threshold] ) * 100
                          in  if [Polarity] = "LowerIsBetter" then -raw else raw,
                type nullable number ),
    AddMeet = Table.AddColumn( AddGap, "Meet",
                each if [GapPP] = null then null else [GapPP] >= 0, type nullable logical ),

    // ── DELTA vs TARGET DELTA ──────────────────────────────────────────
    // DeltaPP  = perubahan yang TERCAPAI  = (Evaluation - Baseline) x 100
    // TargetDeltaPP = perubahan yang DITARGETKAN, dari dokumen AP Decision.
    // Arah target (bukan polaritas indikator) menentukan arti "tercapai".
    AddDeltaDir = Table.AddColumn( AddMeet, "DeltaDirection",
                each if [TargetDeltaPP] = null or [TargetDeltaPP] = 0 then null
                     else if [TargetDeltaPP] > 0 then 1 else -1, Int64.Type ),
    AddDeltaAssess = Table.AddColumn( AddDeltaDir, "IsDeltaAssessable",
                each [DeltaDirection] <> null and [DeltaPP] <> null
                 and [IsMeasured] and not [IsOutlier], type logical ),
    AddDeltaGap = Table.AddColumn( AddDeltaAssess, "DeltaGapPP",
                each if not [IsDeltaAssessable] then null
                     else ( [DeltaPP] - [TargetDeltaPP] ) * [DeltaDirection],
                type nullable number ),
    AddDeltaMet = Table.AddColumn( AddDeltaGap, "DeltaMet",
                each if [DeltaGapPP] = null then null else [DeltaGapPP] >= 0,
                type nullable logical ),
    AddDeltaAtt = Table.AddColumn( AddDeltaMet, "DeltaAttainmentPct",
                each if not [IsDeltaAssessable] then null
                     else [DeltaPP] / [TargetDeltaPP] * 100, type nullable number ),
    AddDeltaBand = Table.AddColumn( AddDeltaAtt, "DeltaBand",
                each if [DeltaGapPP] = null   then "No Target Delta"
                     else if [DeltaGapPP] >= 10  then "Exceed > 10 pp"
                     else if [DeltaGapPP] >= 0   then "Meet 0–10 pp"
                     else if [DeltaGapPP] >= -10 then "Short 0–10 pp"
                     else if [DeltaGapPP] >= -25 then "Short 10–25 pp"
                     else "Short > 25 pp", type text ),

    // ── Achievement Band ───────────────────────────────────────────────
    AddBand = Table.AddColumn( AddDeltaBand, "AchievementBand",
                each if [EvaluationLOP] = null then "Not Measured"
                     else if [EvaluationLOP] >= 0.8 then "80–100%"
                     else if [EvaluationLOP] >= 0.6 then "60–79%"
                     else if [EvaluationLOP] >= 0.4 then "40–59%"
                     else if [EvaluationLOP] >= 0.2 then "20–39%"
                     else "0–19%", type text ),

    // ── Gap Category ───────────────────────────────────────────────────
    AddGapCat = Table.AddColumn( AddBand, "GapCategory",
                each if [GapPP] = null      then "Not Assessable"
                     else if [GapPP] >= 0   then "Meet or Above"
                     else if [GapPP] >= -10 then "Gap 0–10 pp"
                     else if [GapPP] >= -30 then "Gap 10–30 pp"
                     else "Gap > 30 pp", type text ),

    // ── Quadrant (baseline x evaluation, potong di 50%) ────────────────
    AddQuadrant = Table.AddColumn( AddGapCat, "Quadrant",
                each if [BaselineRatio] = null or [EvaluationLOP] = null then null
                     else if [BaselineRatio] >= 0.5 and [EvaluationLOP] >= 0.5 then "Q1 Sustain"
                     else if [BaselineRatio] <  0.5 and [EvaluationLOP] >= 0.5 then "Q2 Improved"
                     else if [BaselineRatio] <  0.5 and [EvaluationLOP] <  0.5 then "Q3 Priority"
                     else "Q4 Regression", type nullable text ),

    // ── deteksi klaster nilai duplikat antar indikator ─────────────────
    AddDupKey = Table.AddColumn( AddQuadrant, "DupKey",
                each Text.Combine( { [APKey],
                                     Number.ToText( [NumeratorLOP] ),
                                     Number.ToText( Number.From( [DenominatorLOP] ) ) }, "|" ),
                type text ),
    DupCounts = Table.Group( Table.SelectRows( AddDupKey, each [IsMeasured] ),
                    { "DupKey" }, { { "DupRows", each Table.RowCount( _ ), Int64.Type } } ),
    JoinDup   = Table.NestedJoin( AddDupKey, { "DupKey" }, DupCounts, { "DupKey" },
                    "d", JoinKind.LeftOuter ),
    ExpandDup = Table.ExpandTableColumn( JoinDup, "d", { "DupRows" }, { "DupRows" } ),
    AddDupFlag = Table.AddColumn( ExpandDup, "IsDuplicateValue",
                each [DupRows] <> null and [DupRows] > 1, type logical ),

    Staging = Table.RemoveColumns( AddDupFlag, { "DupKey", "DupRows" } )
in
    Staging


// ─────────────────────────────────────────────────────────────────────────────
// QUERY 2 — Fact_Indicator_Result   (grain: Indicator x Area Program x FY)
// ─────────────────────────────────────────────────────────────────────────────
let
    Src  = Staging,
    OnlyAP = Table.SelectRows( Src, each [GrainLevel] = "AreaProgram" ),
    Keep = Table.SelectColumns( OnlyAP, {
                "IndicatorKey","APKey","FY",
                "NumeratorLOP","DenominatorLOP",
                "NumeratorBaseline","DenominatorBaseline",
                "Threshold","EvaluationLOP","BaselineRatio",
                "GapPP","Meet","Quadrant",
                "DeltaPP","TargetDeltaPP","TargetDeltaRaw","TargetDeltaStatus",
                "DeltaDirection","DeltaGapPP","DeltaMet","DeltaAttainmentPct",
                "IsDeltaAssessable","DeltaBand",
                "MeasurementStatus","AchievementBand","GapCategory",
                "FullCycle",
                "IsMeasured","HasThreshold","IsAssessable","IsOutlier","IsDuplicateValue",
                "SourceSheet","SourceRow" } ),
    // kunci lineage komposit untuk relasi ke Dim_Lineage
    AddLineage = Table.AddColumn( Keep, "LineageKey",
                each [SourceSheet] & "#" & Number.ToText( [SourceRow] ), type text ),
    Final = Table.RemoveColumns( AddLineage, { "SourceSheet", "SourceRow" } )
in
    Final


// ─────────────────────────────────────────────────────────────────────────────
// QUERY 3 — Fact_National   (grain: Indicator x FY) — DIPISAHKAN
// ─────────────────────────────────────────────────────────────────────────────
// Dipisahkan karena grain berbeda. Bila digabung, agregasi level AP akan
// menghitung ganda 26 baris nasional.
let
    Src  = Staging,
    OnlyNat = Table.SelectRows( Src, each [GrainLevel] = "National" ),
    Final = Table.SelectColumns( OnlyNat, {
                "IndicatorKey","FY",
                "NumeratorLOP","DenominatorLOP","Threshold","EvaluationLOP",
                "MeasurementStatus","IsMeasured","HasThreshold","IsAssessable" } )
in
    Final


// ─────────────────────────────────────────────────────────────────────────────
// QUERY 4 — Dim_Indicator
// ─────────────────────────────────────────────────────────────────────────────
let
    Src = Table.Distinct( Table.SelectColumns( Staging, {
              "IndicatorKey","IndicatorCode","IndicatorName","OC","Unit","UnitSource","Polarity" } ) ),
    // threshold standar = maksimum threshold yang ditetapkan pada indikator
    ThrStd = Table.Group( Table.SelectRows( Staging, each [Threshold] <> null ),
                { "IndicatorKey" },
                { { "ThresholdStd", each List.Max( [Threshold] ), type nullable number } } ),
    Joined = Table.NestedJoin( Src, {"IndicatorKey"}, ThrStd, {"IndicatorKey"}, "t", JoinKind.LeftOuter ),
    Expand = Table.ExpandTableColumn( Joined, "t", {"ThresholdStd"}, {"ThresholdStd"} ),
    AddHas = Table.AddColumn( Expand, "HasThresholdDefined",
                each [ThresholdStd] <> null, type logical ),
    AddDisp = Table.AddColumn( AddHas, "IndicatorDisplay",
                each [IndicatorCode] & " — " & Text.Start( [IndicatorName], 60 ), type text ),
    Typed = Table.TransformColumnTypes( AddDisp, { { "ThresholdStd", type nullable number } } )
in
    Typed


// ─────────────────────────────────────────────────────────────────────────────
// QUERY 5 — Dim_AP
// ─────────────────────────────────────────────────────────────────────────────
let
    Src = Table.SelectRows( Staging, each [GrainLevel] = "AreaProgram" ),
    Cols = Table.Distinct( Table.SelectColumns( Src, {
               "APKey","AP","APCode","APDisplayName","Zone","Province","ProvinceBPS",
               "ProvinceSource","FullCycle" } ) ),
    // APCode TIDAK valid sebagai kunci: 3413 dipakai dua AP, dua AP tanpa kode
    AddKeyWarn = Table.AddColumn( Cols, "APCodeIsUnique",
                each let n = Table.RowCount( Table.SelectRows( Cols,
                              (x) => x[APCode] = [APCode] and [APCode] <> null ) )
                     in  [APCode] <> null and n = 1, type logical ),
    AddSort = Table.AddColumn( AddKeyWarn, "ZoneSort",
                each if [Zone] = "NTT" then 1 else if [Zone] = "Sambawa" then 2
                     else if [Zone] = "Kalbar" then 3 else if [Zone] = "Papua" then 4
                     else 9, Int64.Type )
in
    AddSort


// ─────────────────────────────────────────────────────────────────────────────
// QUERY 6 — Dim_Zone
// ─────────────────────────────────────────────────────────────────────────────
let
    Src  = Table.Distinct( Table.SelectColumns(
               Table.SelectRows( Staging, each [Zone] <> null ), { "Zone" } ) ),
    AddC = Table.AddColumn( Src, "ZoneColour",
               each if [Zone] = "NTT" then "#EA7317" else if [Zone] = "Sambawa" then "#2563EB"
                    else if [Zone] = "Kalbar" then "#7C3AED" else "#0F766E", type text ),
    AddK = Table.AddIndexColumn( AddC, "ZoneKey", 1, 1, Int64.Type )
in
    AddK


// ─────────────────────────────────────────────────────────────────────────────
// QUERY 7 — Dim_Province   ⚠ DITURUNKAN, kolom asli terisi 0%
// ─────────────────────────────────────────────────────────────────────────────
let
    Src  = Table.Distinct( Table.SelectColumns(
               Table.SelectRows( Staging, each [Province] <> null ),
               { "Province","ProvinceBPS","ProvinceSource" } ) ),
    AddCat = Table.AddColumn( Src, "DataCategoryNote",
               each "Set Data Category = State or Province di Power BI", type text ),
    AddK = Table.AddIndexColumn( AddCat, "ProvinceKey", 1, 1, Int64.Type )
in
    AddK


// ─────────────────────────────────────────────────────────────────────────────
// QUERY 8 — Dim_Outcome
// ─────────────────────────────────────────────────────────────────────────────
let
    Src  = Table.Distinct( Table.SelectColumns( Staging, { "OC" } ) ),
    Sorted = Table.Sort( Src, { { "OC", Order.Ascending } } ),
    AddC = Table.AddColumn( Sorted, "OutcomeColour",
               each if [OC] = "OC 1" then "#EA7317" else if [OC] = "OC 2" then "#2563EB"
                    else if [OC] = "OC 3" then "#7C3AED" else "#0F766E", type text ),
    AddK = Table.AddIndexColumn( AddC, "OutcomeKey", 1, 1, Int64.Type )
in
    AddK


// ─────────────────────────────────────────────────────────────────────────────
// QUERY 9 — Dim_Date   (mark as date table)
// ─────────────────────────────────────────────────────────────────────────────
// Dataset hanya memuat FY30. Kalender dibangun FY26–FY30 agar data FY26 dapat
// di-append tanpa mengubah visual.
let
    StartDate = #date( 2025, 10, 1 ),   // WVI fiscal year mulai 1 Oktober
    EndDate   = #date( 2030, 9, 30 ),
    Days      = Duration.Days( EndDate - StartDate ) + 1,
    Dates     = List.Dates( StartDate, Days, #duration( 1, 0, 0, 0 ) ),
    ToTable   = Table.FromList( Dates, Splitter.SplitByNothing(), { "Date" }, null,
                    ExtraValues.Error ),
    Typed     = Table.TransformColumnTypes( ToTable, { { "Date", type date } } ),
    AddFY     = Table.AddColumn( Typed, "FY",
                    each "FY" & Text.End( Number.ToText(
                        if Date.Month( [Date] ) >= 10 then Date.Year( [Date] ) + 1
                        else Date.Year( [Date] ) ), 2 ), type text ),
    AddFQ     = Table.AddColumn( AddFY, "FiscalQuarter",
                    each "Q" & Number.ToText(
                        Number.RoundDown( Number.Mod( Date.Month( [Date] ) + 2, 12 ) / 3 ) + 1 ),
                    type text ),
    AddMP     = Table.AddColumn( AddFQ, "MeasurementPoint",
                    each if [FY] = "FY26" then "Baseline FY26"
                         else if [FY] = "FY28" then "Midline FY28"
                         else if [FY] = "FY30" then "Endline FY30"
                         else "Annual Review", type text ),
    AddHas    = Table.AddColumn( AddMP, "HasData",
                    each [FY] = "FY30", type logical ),
    AddKey    = Table.AddColumn( AddHas, "DateKey",
                    each Date.Year( [Date] ) * 10000 + Date.Month( [Date] ) * 100
                         + Date.Day( [Date] ), Int64.Type )
in
    AddKey


// ─────────────────────────────────────────────────────────────────────────────
// QUERY 10 — Dim_MeasurementStatus
// ─────────────────────────────────────────────────────────────────────────────
let
    Src = Table.FromRecords( {
        [ MeasurementStatus = "Measured",     SortOrder = 1, Colour = "#15803D",
          Note = "Denominator > 0, threshold ditetapkan, bukan outlier" ],
        [ MeasurementStatus = "No Threshold", SortOrder = 2, Colour = "#B45309",
          Note = "Terukur tetapi threshold belum ditetapkan — dikeluarkan dari KPI meet" ],
        [ MeasurementStatus = "Outlier",      SortOrder = 3, Colour = "#B91C1C",
          Note = "Rasio melebihi 100% — periksa denominator" ],
        [ MeasurementStatus = "Not Measured", SortOrder = 4, Colour = "#6B7280",
          Note = "Denominator kosong — BUKAN nol persen" ]
    } ),
    Typed = Table.TransformColumnTypes( Src, {
        { "MeasurementStatus", type text }, { "SortOrder", Int64.Type },
        { "Colour", type text }, { "Note", type text } } )
in
    Typed


// ─────────────────────────────────────────────────────────────────────────────
// QUERY 11 — Dim_TargetDeltaStatus   (menggantikan Dim_ReviewStatus)
// ─────────────────────────────────────────────────────────────────────────────
let
    Src = Table.FromRecords( {
        [ TargetDeltaStatus = "Target Set", SortOrder = 1, Colour = "#15803D",
          Note = "Target perubahan ditetapkan dan dalam rentang wajar (|pp| <= 100)" ],
        [ TargetDeltaStatus = "No Target Delta", SortOrder = 2, Colour = "#6B7280",
          Note = "Target perubahan 0 — tidak dihitung sebagai gagal" ],
        [ TargetDeltaStatus = "Target Out of Range", SortOrder = 3, Colour = "#B45309",
          Note = "Target di luar rentang pp — OIOS 2 dan 3 bersatuan jumlah anak" ],
        [ TargetDeltaStatus = "Target Not Mapped", SortOrder = 4, Colour = "#B91C1C",
          Note = "Multiple matching AP Decision records; perlu review manual" ]
    } ),
    Typed = Table.TransformColumnTypes( Src, {
        { "TargetDeltaStatus", type text }, { "SortOrder", Int64.Type },
        { "Colour", type text }, { "Note", type text } } )
in
    Typed


// ─────────────────────────────────────────────────────────────────────────────
// QUERY 12 — Dim_Unit
// ─────────────────────────────────────────────────────────────────────────────
let
    Src = Table.FromRecords( {
        [ Unit = "%",      IsProportion = true,  FormatString = "0.0%",
          Note = "Rasio numerator dibagi denominator" ],
        [ Unit = "Number", IsProportion = false, FormatString = "#,0",
          Note = "OIOS 2 dan OIOS 3 — dikoreksi dari % di sumber" ]
    } ),
    Typed = Table.TransformColumnTypes( Src, {
        { "Unit", type text }, { "IsProportion", type logical },
        { "FormatString", type text }, { "Note", type text } } )
in
    Typed


// ─────────────────────────────────────────────────────────────────────────────
// QUERY 13 — Dim_Lineage   (8 kolom lineage dikeluarkan dari fakta)
// ─────────────────────────────────────────────────────────────────────────────
let
    Src  = Table.Distinct( Table.SelectColumns( Staging, {
               "SourceSheet","SourceRow","SourceRange","EvaluationSourceCell",
               "EvaluationFormula","MappingStatus" } ) ),
    AddK = Table.AddColumn( Src, "LineageKey",
               each [SourceSheet] & "#" & Number.ToText( [SourceRow] ), type text ),
    AddIfErr = Table.AddColumn( AddK, "UsesIfErrorZero",
               each Text.Contains( [EvaluationFormula], "IFERROR" )
                and Text.Contains( [EvaluationFormula], ",0)" ), type logical ),
    Final = Table.Distinct( AddIfErr, { "LineageKey" } )
in
    Final


// ─────────────────────────────────────────────────────────────────────────────
// QUERY 14 — Meta_ColumnProfile   (untuk halaman Data Quality)
// ─────────────────────────────────────────────────────────────────────────────
let
    Src   = Staging,
    Total = Table.RowCount( Src ),
    Cols  = Table.ColumnNames( Src ),
    Prof  = List.Transform( Cols, ( c ) =>
                let vals    = Table.Column( Src, c ),
                    nonNull = List.Count( List.RemoveNulls( vals ) ),
                    distinct= List.Count( List.Distinct( List.RemoveNulls( vals ) ) )
                in  [ ColumnName    = c,
                      TotalRows     = Total,
                      NonNullRows   = nonNull,
                      FillRate      = nonNull / Total,
                      DistinctCount = distinct,
                      IsEmpty       = nonNull = 0,
                      IsConstant    = distinct = 1,
                      LoadToModel   = not ( nonNull = 0 ) and not ( distinct = 1 ) ] ),
    ToTable = Table.FromRecords( Prof ),
    Typed = Table.TransformColumnTypes( ToTable, {
                { "ColumnName", type text }, { "TotalRows", Int64.Type },
                { "NonNullRows", Int64.Type }, { "FillRate", type number },
                { "DistinctCount", Int64.Type }, { "IsEmpty", type logical },
                { "IsConstant", type logical }, { "LoadToModel", type logical } } )
in
    Typed


// ═══════════════════════════════════════════════════════════════════════════
//  CATATAN IMPLEMENTASI
//
//  1. Query 1 (Staging) di-set "Enable load = false". Hanya query 2–15 yang
//     dimuat ke model.
//  2. Setelah dimuat, tandai Dim_Date sebagai date table pada kolom [Date].
//  3. Kolom EvaluationLOP dan BaselineRatio di Staging hanya untuk pembuatan
//     flag. Di visual, gunakan measure DAX — bukan kolom ini — karena rata-rata
//     dari rasio bukan rasio dari total.
//  4. Kolom yang TIDAK dimuat ke model: FactKey, GeographyLevel,
//     Indicator Dashboard, Source AP Key, Indicator Type, Workbook Version,
//     PEARL Review (dihapus atas permintaan), dan lima kolom formula
//     (pindah ke Dim_Lineage).
//  5. TargetDeltaPP di-null-kan bila |nilai| > 100 pp. Empat baris OIOS 2 dan
//     OIOS 3 memuat target berupa jumlah anak (sampai 22.299.100), bukan pp.
//  6. Query folding tidak berlaku untuk sumber JSON. Bila volume tumbuh,
//     pindahkan Staging ke SQL view atau Dataflow agar folding aktif.
// ═══════════════════════════════════════════════════════════════════════════
