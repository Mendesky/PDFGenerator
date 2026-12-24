import Foundation
import Testing
import PDFGenerator
@testable import ReviewMemoHTML

// 審核單實際排版（weasyprint）後的檢查（規格 14.2）：A4 橫式、頁數、簽核區不跨頁、最小 14pt、不壓線、不疊字。
// 只在本機有 PYTHON_PATH（weasyprint＋pymupdf）時跑；CI 是 Linux、沒設 PYTHON_PATH，跳過。
// 正式機 Docker 的 weasyprint 版本不同（既有 FitSinglePageTests 註解：61 與 66），最後以 55 上實測為準。

private let pythonPath = ProcessInfo.processInfo.environment["PYTHON_PATH"]

private struct LayoutReport: Decodable {
    struct Page: Decodable { let width: Double; let height: Double; let text: String }
    struct Crossing: Decodable { let page: Int; let char: String; let x: Double; let y: Double }
    struct Overlap: Decodable { let page: Int; let chars: String; let overlap: Double }

    let pages: [Page]
    let crossings: [Crossing]
    let overlaps: [Overlap]
    let minFontSize: Double?
}

private enum LayoutCheckError: Error { case pdfNotGenerated, checkFailed(String) }

private func layoutReport(html: String) throws -> LayoutReport {
    guard let pythonPath, let data = try PDFGenerator(mainHtml: html).generate() else { throw LayoutCheckError.pdfNotGenerated }
    let pdf = FileManager.default.temporaryDirectory.appendingPathComponent("review-memo-\(UUID().uuidString).pdf")
    try data.write(to: pdf)
    defer { try? FileManager.default.removeItem(at: pdf) }

    let script = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("ReviewMemoTools/check_review_memo_layout.py")
    let process = Process()
    let output = Pipe()
    process.executableURL = URL(fileURLWithPath: pythonPath)
    process.arguments = ["-I", script.path, pdf.path]
    process.standardOutput = output
    try process.run()
    let json = output.fileHandleForReading.readDataToEndOfFile()
    process.waitUntilExit()
    guard process.terminationStatus == 0 else { throw LayoutCheckError.checkFailed(String(decoding: json, as: UTF8.self)) }
    return try JSONDecoder().decode(LayoutReport.self, from: json)
}

private func layoutReport(_ memo: ReviewMemo) throws -> LayoutReport {
    try layoutReport(html: ReviewMemoDocument(memo: memo).render())
}

private let scenarios: [(String, ReviewMemo)] = [
    ("情境1", ReviewMemoFixtures.scenario1), ("情境2", ReviewMemoFixtures.scenario2), ("情境3", ReviewMemoFixtures.scenario3),
    ("情境4", ReviewMemoFixtures.scenario4), ("情境5", ReviewMemoFixtures.scenario5), ("情境6", ReviewMemoFixtures.scenario6),
    ("集團情境1", ReviewMemoFixtures.group1), ("集團情境2", ReviewMemoFixtures.group2), ("集團情境3", ReviewMemoFixtures.group3), ("集團情境4", ReviewMemoFixtures.group4),
    ("集團情境5", ReviewMemoFixtures.group5), ("集團二選一", ReviewMemoFixtures.withoutTotals(ReviewMemoFixtures.group2)),
]

private let worstCases: [(String, ReviewMemo)] = [
    ("單家最壞", ReviewMemoFixtures.singleWorst),
    ("集團 4 家×2 規劃成交", ReviewMemoFixtures.groupAtScale(companyCount: 4, plansPerCompany: 2, kind: .dealClose)),
    ("集團 10 家×3 規劃", ReviewMemoFixtures.groupAtScale(companyCount: 10, plansPerCompany: 3, kind: .opening)),
]

private func isA4Landscape(_ page: LayoutReport.Page) -> Bool {
    abs(page.width - 841.9) < 1 && abs(page.height - 595.3) < 1
}

@Test(.enabled(if: pythonPath != nil), arguments: scenarios + worstCases)
func printsLandscapeWithoutCrossingsOrOverlaps(name: String, memo: ReviewMemo) throws {
    let report = try layoutReport(memo)

    #expect(report.pages.allSatisfy(isA4Landscape), "\(name)")
    #expect(report.crossings.isEmpty, "\(name) 壓線：\(report.crossings.prefix(5))")
    #expect(report.overlaps.isEmpty, "\(name) 疊字：\(report.overlaps.prefix(5))")
    #expect((report.minFontSize ?? 0) >= 13.9, "\(name) 最小字級 \(report.minFontSize ?? 0)")
}

/// 驗收（規格 14.4）：一般單家、單家兩個規劃、集團 4 家以內、成交都是一頁。
@Test(.enabled(if: pythonPath != nil), arguments: scenarios)
func everySampleScenarioFitsOnOnePage(name: String, memo: ReviewMemo) throws {
    #expect(try layoutReport(memo).pages.count == 1, "\(name)")
}

/// 簽核區、審核意見與頁尾說明在同一頁，放不下就整塊到下一頁（規格 3.3）。
@Test(.enabled(if: pythonPath != nil), arguments: scenarios + worstCases)
func signoffBlockIsNeverSplit(name: String, memo: ReviewMemo) throws {
    let pages = try layoutReport(memo).pages.map { $0.text.filter { !$0.isWhitespace } }
    let footer = SignatureSection.footer.filter { !$0.isWhitespace }
    let signoffPages = pages.indices.filter { pages[$0].contains("部門主管") || pages[$0].contains("審核意見") || pages[$0].contains(footer) }

    #expect(signoffPages.count == 1, "\(name) 簽核區分在第 \(signoffPages.map { $0 + 1 }) 頁")
    if let page = signoffPages.first {
        #expect(pages[page].contains("部門主管") && pages[page].contains("審核意見") && pages[page].contains(footer), "\(name)")
    }
}

/// 檢查本身會抓：把實際報價的合計欄縮到放不下，必須回報壓線或疊字（避免檢查壞掉卻一直回報 0）。
@Test(.enabled(if: pythonPath != nil))
func layoutCheckCatchesTextOverflowingItsCell() throws {
    let html = ReviewMemoDocument(memo: ReviewMemoFixtures.scenario6).render()
        .replacingOccurrences(of: "width: \(Markup.format(FeeTableLayout.totalColumnMM))mm", with: "width: 6.00mm")
    let report = try layoutReport(html: html)

    #expect(!(report.crossings.isEmpty && report.overlaps.isEmpty))
}

/// 表格的一列不可拆到兩頁（規劃名稱與金額要在同一頁）；第 2 頁的表格重印欄名。
/// 規劃名稱在上排標準區也會出現，所以看「實際報價」表頭之後那一段。
@Test(.enabled(if: pythonPath != nil))
func tableRowsAreNeverSplitAcrossPages() throws {
    let pages = try layoutReport(ReviewMemoFixtures.singleWorst).pages.map { $0.text.filter { !$0.isWhitespace } }
    let rowPage = pages.first { $0.contains("1,223,999") }
    let actualTable = rowPage.flatMap { page in page.range(of: "實際報價", options: .backwards).map { String(page[$0.upperBound...]) } }

    #expect(actualTable?.contains("117年度規劃") == true)
}

/// 計費方式註記「（以次）」整段在金額下一行，不被拆成「（以／次）」（2026-12-23 真實案件）。
@Test(.enabled(if: pythonPath != nil))
func billingNoteIsNotSplitInThePdf() throws {
    let report = try layoutReport(ReviewMemoFixtures.oneTimeWithoutPeriod)

    #expect(report.pages.map(\.text).joined().contains("（以次）"))
    #expect(report.crossings.isEmpty && report.overlaps.isEmpty)
}

/// 四欄簽核區的勾選列一行放得下（不折行）。
@Test(.enabled(if: pythonPath != nil))
func checkboxRowFitsOnOneLineInFourColumns() throws {
    let text = try layoutReport(ReviewMemoFixtures.scenario4).pages.map(\.text).joined()

    #expect(text.components(separatedBy: SignatureSection.checkboxes).count - 1 == 2)
    #expect(text.contains(SignatureSection.approvedCheckboxes))
}
