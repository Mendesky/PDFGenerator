import Testing
@testable import ReviewMemoHTML

// 審核單公費表一排或兩排（規格第 10 節）：一排放不下時實際報價換到下一排，字級維持 14pt。

private func row(_ services: [Cell], total: String, ratio: String? = nil) -> FeeSection.Row {
    .init(services: services, total: .text(total), ratio: ratio.map { .text($0) })
}

private func previousRow(_ count: Int) -> FeeSection.Row {
    .init(services: Array(repeating: .blank, count: count), total: .blank, ratio: .blank)
}

/// 立案公費表：標準｜前手／目前｜實際，一個規劃一列。
private func openingTable(columns: [ServiceColumn], standard: [[Cell]], standardTotals: [String], actual: [[Cell]], actualTotals: [String]) -> FeeTable {
    let names = standard.indices.map { "規劃\($0 + 1)" }
    return FeeTable(kind: .opening, serviceColumns: columns, planNames: names, sections: [
        .init(title: "標準公費", rows: zip(standard, standardTotals).map { row($0, total: $1) }, totals: nil, months: .text("14 個月")),
        .init(title: "前手／目前公費", rows: standard.map { _ in previousRow(columns.count) }, totals: nil, months: .blank),
        .init(title: "實際報價", rows: zip(actual, actualTotals).map { row($0, total: $1, ratio: "70%") }, totals: nil, months: .text("14 個月")),
    ])
}

@Test func asciiIsHalfWidthAndCjkIsFullWidth() {
    // 標楷體-繁、特粗楷體 14pt 實測（量法見 FeeTableLayout.swift）
    #expect(FeeTableLayout.textWidthInEm("1,234,567") == 4.5)
    #expect(FeeTableLayout.textWidthInEm("70%") == 1.5)
    #expect(FeeTableLayout.textWidthInEm("併入記帳") == 4)
}

@Test func sideBySideWhenAllAmountsFit() {
    // 樣張情境 1：新設立、只有記帳
    let table = openingTable(
        columns: [.accounting, .taxAudit, .financialAudit],
        standard: [[.text("3,000"), .notApplicable, .notApplicable]], standardTotals: ["42,000"],
        actual: [[.text("2,100"), .notApplicable, .notApplicable]], actualTotals: ["29,400"])

    #expect(FeeTableLayout.arrangement(for: table) == .sideBySide)
}

@Test func stackedWhenReformFeeAndSixDigitServiceAmount() {
    // 樣張情境 6：有整理費（四個服務欄，每欄約 14mm）＋ 6 位數 → 放不下
    let table = openingTable(
        columns: [.accounting, .taxAudit, .financialAudit, .reformFee],
        standard: [[.text("8,000"), .text("30,000"), .text("120,000"), .text("12,000")]], standardTotals: ["274,000"],
        actual: [[.text("5,600"), .text("21,000"), .text("84,000"), .text("6,000")]], actualTotals: ["189,400"])

    #expect(FeeTableLayout.arrangement(for: table) == .stacked)
}

@Test func stackedWhenSevenDigitServiceAmountWithThreeServices() {
    let table = openingTable(
        columns: [.accounting, .taxAudit, .financialAudit],
        standard: [[.notApplicable, .notApplicable, .text("1,200,000")]], standardTotals: ["1,200,000"],
        actual: [[.notApplicable, .notApplicable, .text("840,000")]], actualTotals: ["840,000"])

    #expect(FeeTableLayout.arrangement(for: table) == .stacked)
}

@Test func stackedWhenTotalDoesNotFitTotalColumn() {
    // 合計欄 23mm：9 個半形字（4.5em ≈ 22.2mm）加內距就超過
    let table = openingTable(
        columns: [.accounting, .taxAudit, .financialAudit],
        standard: [[.text("80,000"), .text("90,000"), .text("99,000")]], standardTotals: ["1,309,000"],
        actual: [[.text("56,000"), .text("63,000"), .text("69,000")]], actualTotals: ["916,000"])

    #expect(FeeTableLayout.arrangement(for: table) == .stacked)
}

@Test func mergedCellMeasuresAmountLineOnly() {
    // 不相鄰的合報：記帳欄印組合價，下一行註「（含財簽）」（5em，比一欄寬）。註記會換行，不算進寬度。
    let table = openingTable(
        columns: [.accounting, .taxAudit, .financialAudit],
        standard: [[.text("8,000"), .text("30,000"), .text("80,000")]], standardTotals: ["222,000"],
        actual: [[.merged(amount: "6,000", note: "（含財簽）", span: 1), .text("21,000"), .absorbed(intoServiceName: "記帳")]], actualTotals: ["105,000"])

    #expect(FeeTableLayout.arrangement(for: table) == .sideBySide)
}

@Test func billingNoteNeverWrapsSoItMustFitTheColumn() {
    // 真實案件（2026-12-23）：記帳以次「10,000」下一行「（以次）」4em ≈ 21mm，比一排時的服務欄（約 18.7mm）寬，原本印成「（以／次）」。
    // 計費方式註記整段不換行，所以一排放不下就改兩排。
    let table = openingTable(
        columns: [.accounting, .taxAudit, .financialAudit],
        standard: [[.notApplicable, .notApplicable, .notApplicable]], standardTotals: ["－"],
        actual: [[.merged(amount: "10,000", billingNote: "（以次）", note: nil, span: 1), .notApplicable, .notApplicable]], actualTotals: ["－"])

    #expect(FeeTableLayout.arrangement(for: table) == .stacked)
    #expect(FeeTableLayout.fits(.merged(amount: "10,000", billingNote: "（以次）", note: nil, span: 1),
                                columnSpanWidthMM: FeeTableLayout.serviceColumnWidthMM(for: table, arrangement: .stacked)))
}

@Test func mergedCellWidthSpansItsColumns() {
    // 合報跨兩欄：6 位數放得下兩欄、放不下一欄
    let merged = openingTable(
        columns: [.accounting, .taxAudit, .financialAudit, .reformFee],
        standard: [[.text("8,000"), .text("30,000"), .text("80,000"), .text("12,000")]], standardTotals: ["234,000"],
        actual: [[.merged(amount: "99,000", note: nil, span: 2), .spanned, .text("58,000"), .text("6,000")]], actualTotals: ["163,000"])

    #expect(FeeTableLayout.fits(merged.sections[2].rows[0].services[0], columnSpanWidthMM: FeeTableLayout.serviceColumnWidthMM(for: merged, arrangement: .sideBySide) * 2))
    #expect(!FeeTableLayout.fits(.text("999,000"), columnSpanWidthMM: FeeTableLayout.serviceColumnWidthMM(for: merged, arrangement: .sideBySide)))
}

@Test func dealCloseIsAlwaysStacked() {
    let table = FeeTable(kind: .dealClose, serviceColumns: [.accounting], planNames: ["標準規劃"], sections: [])

    #expect(FeeTableLayout.arrangement(for: table) == .stacked)
}

@Test func stackedTotalColumnWidensToFitTheWidestTotal() {
    // 兩排時合計欄依最寬的合計加寬：「15,804,102」10 個半形字 ≈ 24.7mm＋內距，超過固定的 23mm
    let table = openingTable(
        columns: [.accounting, .taxAudit, .financialAudit, .reformFee],
        standard: [[.text("88,000"), .text("1,234,567"), .text("2,345,678"), .text("456,789")]], standardTotals: ["15,804,102"],
        actual: [[.text("66,000"), .text("1,111,111"), .text("1,999,999"), .text("399,999")]], actualTotals: ["2,600,000"])

    let total = FeeTableLayout.totalColumnWidthMM(for: table, arrangement: .stacked)
    #expect(FeeTableLayout.fits(.text("15,804,102"), columnSpanWidthMM: total))
    #expect(FeeTableLayout.totalColumnWidthMM(for: table, arrangement: .sideBySide) == FeeTableLayout.totalColumnMM)
    // 服務欄從剩下的寬度平分
    let service = FeeTableLayout.serviceColumnWidthMM(for: table, arrangement: .stacked)
    #expect(abs(FeeTableLayout.planNameColumnMM + 2 * (4 * service + total + FeeTableLayout.ratioColumnMM) - FeeTableLayout.contentWidthMM) < 0.01)
}

// MARK: 表頭不在詞中間斷行

/// 表頭的每一行都要放得進欄寬；放不下時 weasyprint 會在詞中間硬斷（2026-12-23 真實案件印出「有無成／本」）。
/// 換行位置一律由表頭字串裡的 `\n` 決定。資本額、變動兩欄的字由 OC 給（如「資產變動」在 14mm 會斷成兩字兩字），不在此檢查。
private func unfitHeaderLines(_ columns: [(header: String, widthMM: Double)]) -> [String] {
    columns.flatMap { column in
        column.header.split(separator: "\n").map(String.init).filter {
            FeeTableLayout.textWidthInEm($0) * FeeTableLayout.emMM + FeeTableLayout.cellChromeMM > column.widthMM
        }
    }
}

@Test func companyTableHeadersFitTheirColumns() {
    let widths = CompanySection.columnWidthsMM
    let leading = Array(zip(CompanySection.leadingHeaders, widths))
    let evidence = Array(zip(CompanySection.evidenceHeaders, widths.suffix(CompanySection.evidenceHeaders.count)))
    #expect(unfitHeaderLines(leading + evidence) == [])
}

@Test(arguments: [false, true])
func groupMainTableHeadersFitTheirColumns(isDealClose: Bool) {
    #expect(unfitHeaderLines(GroupSection.mainColumns(isDealClose: isDealClose)) == [])
}

@Test(arguments: [false, true])
func groupMainTableSpansTheContentWidth(isDealClose: Bool) {
    #expect(GroupSection.mainColumns(isDealClose: isDealClose).map(\.widthMM).reduce(0, +) == FeeTableLayout.contentWidthMM)
}

@Test func companyTableSpansTheContentWidth() {
    #expect(CompanySection.columnWidthsMM.reduce(0, +) == FeeTableLayout.contentWidthMM)
}
