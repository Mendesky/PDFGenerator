import Foundation
import Testing
@testable import ReviewMemoHTML

// 審核單單家立案的 HTML（規格第 3、4、5 節）。版面細節（有沒有放進格子）由 ReviewMemoPDFTests 實際排版檢查。

private func render(_ memo: ReviewMemo) -> String { ReviewMemoDocument(memo: memo).render() }

private func occurrences(of needle: String, in text: String) -> Int {
    text.components(separatedBy: needle).count - 1
}

// MARK: - 紙張、字型、顏色

@Test func pageIsA4LandscapeWithOwnMargins() {
    #expect(render(ReviewMemoFixtures.scenario1).contains("@page { size: A4 landscape; margin: 4mm 5mm; }"))
}

@Test func everyFontSizeIsAtLeast14pt() throws {
    let css = ReviewMemoStylesheet.css
    let sizes = css.matches(of: #/font-size:\s*([0-9.]+)(pt|px|em|%)/#).map { (Double($0.output.1) ?? 0, String($0.output.2)) }

    #expect(!sizes.isEmpty)
    #expect(sizes.allSatisfy { $0.1 == "pt" && $0.0 >= 14 })
    #expect(css.contains("font-size: 20pt"))   // 大標題
}

@Test func onlyLightGreyBackgroundAndBlackText() {
    let css = ReviewMemoStylesheet.css
    let backgrounds = Set(css.matches(of: #/background(?:-color)?:\s*([^;]+);/#).map { String($0.output.1) })
    let colors = Set(css.matches(of: #/[;{\s]color:\s*([^;]+);/#).map { String($0.output.1) })

    #expect(backgrounds == ["#e6e6e6"])
    #expect(colors == ["#000"])
}

@Test func titleIsPrinted() {
    #expect(cellTexts(render(ReviewMemoFixtures.scenario1)).isEmpty == false)
    #expect(render(ReviewMemoFixtures.scenario1).contains("報價或調整公費審核單"))
}

// MARK: - 抬頭（規格 4.1）

@Test func singleHeaderHasFourPairsThenThreeWithoutVerdictKindOrCode() {
    let header = html(render(ReviewMemoFixtures.scenario1), from: "rm-header", until: "rm-company")

    // 2026-12-23 使用者：不印送審編號、審核類型，單家不印判定；第二列適用年度的內容格補齊寬度
    #expect(cellTexts(header) == [
        "設立狀態", "嘉威新設立", "所別", "台北所", "申請人", "王小明", "申請日期", "115/12/10",
        "審核層級", "第二級審核", "核決人員", "分所CPA／協理", "適用年度", "　年",
    ])
    #expect(header.contains("colspan=\"3\""))
    #expect(!render(ReviewMemoFixtures.scenario1).contains("送審編號"))
    #expect(!render(ReviewMemoFixtures.scenario1).contains("審核類型"))
}

// MARK: - 公司資料表（規格 5.1）

@Test func establishedCompanyHasTwoYearRowsWithCapitalAndEvidenceOnFirst() {
    let texts = cellTexts(html(render(ReviewMemoFixtures.scenario2), from: "rm-company", until: "rm-fees"))

    #expect(appearsInOrder(["公司名稱", "行業別\n申報/\n有無成本", "年度", "營收", "營收\n變動", "資產總額", "資產變動"], in: texts))
    #expect(appearsInOrder(["銷項", "零稅率", "進項", "小計", "變動", "長投／\n投資抵減"], in: texts))
    #expect(appearsInOrder(["宏遠精密股份有限公司\n53812476", "製造業\n查帳/有成本", "114", "18,000,000", "11%", "42,000,000"], in: texts))
    #expect(appearsInOrder(["300 – 500", "115預估", "20,000,000"], in: texts))
}

@Test func newCompanyHasOneYearRowAndCapitalLabel() {
    let texts = cellTexts(html(render(ReviewMemoFixtures.scenario1), from: "rm-company", until: "rm-fees"))

    #expect(texts.contains("登記資本額"))
    #expect(!texts.contains("資產總額"))
    #expect(texts.filter { $0.hasSuffix("預估") || $0 == "114" } == ["115預估"])
}

// MARK: - 公費表（規格 5.2、4.3）

@Test func sideBySideFeeTableHasThreeSectionsInOneTable() {
    let fees = html(render(ReviewMemoFixtures.scenario1), from: "rm-fees", until: "rm-reasons")
    let texts = cellTexts(fees)

    #expect(occurrences(of: "class=\"rm-fees", in: fees) == 1)
    #expect(appearsInOrder(["規劃名稱", "標準公費", "前手／目前公費", "實際報價"], in: texts))
    #expect(appearsInOrder(["標準規劃", "3,000", "－", "－", "42,000"], in: texts))
    #expect(appearsInOrder(["2,100", "－", "－", "29,400", "70%"], in: texts))
    #expect(appearsInOrder(["收費月份", "14 個月", "", "14 個月"], in: texts))
}

@Test func blankCellIsEmptyAndNotApplicableIsDash() {
    let texts = cellTexts(html(render(ReviewMemoFixtures.scenario1), from: "rm-fees", until: "rm-reasons"))
    // 前手區：記帳留白、稅簽財簽「－」、合計與折數留白
    #expect(appearsInOrder(["42,000", "", "－", "－", "", "", "2,100"], in: texts))
}

@Test func mergedCellSpansColumnsAndNeverSaysJointQuote() {
    let fees = html(render(ReviewMemoFixtures.scenario2), from: "rm-fees", until: "rm-reasons")

    #expect(fees.contains("colspan=\"2\""))
    #expect(cellTexts(fees).contains("99,000"))
    #expect(!render(ReviewMemoFixtures.scenario2).contains("合報"))
    #expect(cellTexts(fees).contains("整理費"))
}

@Test func mergedNoteGoesOnNextLineAndAbsorbedCellSaysMergedInto() {
    let memo = ReviewMemo(
        header: ReviewMemoFixtures.scenario1.header,
        body: .single(.init(company: ReviewMemoFixtures.establishedCompany, fees: FeeTable(
            kind: .opening, serviceColumns: [.accounting, .taxAudit, .financialAudit], planNames: ["標準規劃"], sections: [
                .init(title: "標準公費", rows: [.init(services: [.text("8,000"), .text("30,000"), .text("80,000")], total: .text("222,000"), ratio: nil)], totals: nil, months: .text("14 個月")),
                .init(title: "前手／目前公費", rows: [ReviewMemoFixtures.previous([.blank, .blank, .blank])], totals: nil, months: .blank),
                .init(title: "實際報價", rows: [.init(services: [.merged(amount: "6,000", note: "（含財簽）", span: 1), .text("21,000"), .absorbed(intoServiceName: "記帳")],
                                                    total: .text("105,000"), ratio: .text("47%"))], totals: nil, months: .text("14 個月")),
            ]))),
        reasons: ["規劃報價低於最低標準"], signature: ReviewMemoFixtures.scenario1.signature)
    let texts = cellTexts(html(render(memo), from: "rm-fees", until: "rm-reasons"))

    #expect(texts.contains("6,000\n（含財簽）"))
    #expect(texts.contains("併入記帳"))
}

@Test func billingNoteIsKeptWholeOnTheLineBelowTheAmount() {
    let fees = html(render(ReviewMemoFixtures.oneTimeWithoutPeriod), from: "rm-fees", until: "rm-reasons")

    #expect(fees.contains("<span class=\"rm-nowrap\">（以次）</span>"))
    #expect(cellTexts(fees).contains("10,000\n（以次）（含 CTP）"))
}

@Test func multiplePlansWithTotalsHaveTotalRowAndNoMonthsRowWithoutAccounting() {
    let texts = cellTexts(html(render(ReviewMemoFixtures.scenario3), from: "rm-fees", until: "rm-reasons"))

    #expect(appearsInOrder(["115 年度財簽", "116 年度財簽", "合計", "250,000", "177,000", "71%"], in: texts))
    #expect(!texts.contains("收費月份"))
}

@Test func withoutTotalsThereIsNoTotalRow() {
    guard case .single(let body) = ReviewMemoFixtures.scenario3.body else { Issue.record("not single"); return }
    let sections = body.fees.sections.map { FeeSection(title: $0.title, rows: $0.rows, totals: nil, months: $0.months) }
    let memo = ReviewMemo(header: ReviewMemoFixtures.scenario3.header,
                          body: .single(.init(company: body.company, fees: FeeTable(kind: .opening, serviceColumns: body.fees.serviceColumns, planNames: body.fees.planNames, sections: sections))),
                          reasons: ReviewMemoFixtures.scenario3.reasons, signature: ReviewMemoFixtures.scenario3.signature)

    let fees = html(render(memo), from: "rm-fees", until: "rm-reasons")
    #expect(!fees.contains("rm-total"))
    #expect(!cellTexts(fees).contains("250,000"))
}

@Test func stackedFeeTablePutsActualQuoteOnSecondTableWithDashRatioForStandard() {
    let fees = html(render(ReviewMemoFixtures.scenario6), from: "rm-fees", until: "rm-reasons")
    let texts = cellTexts(fees)

    #expect(occurrences(of: "class=\"rm-fees", in: fees) == 2)
    // 上排：標準｜前手，標準區有折數欄印「－」
    #expect(appearsInOrder(["標準公費", "前手／目前公費", "實際報價"], in: texts))
    #expect(appearsInOrder(["274,000", "－", ""], in: texts))
    // 每排都有收費月份
    #expect(texts.filter { $0 == "收費月份" }.count == 2)
}

// MARK: - 送審原因（規格 4.4）

@Test func reasonsArePrintedOneLineEach() {
    let reasons = html(render(ReviewMemoFixtures.scenario3), from: "rm-reasons", until: "rm-signoff")

    #expect(reasons.contains("送審原因"))
    #expect(reasons.contains("1. 115 年度財簽：規劃報價低於最低標準"))
    #expect(reasons.contains("2. 116 年度財簽：規劃報價低於最低標準"))
}

// MARK: - 簽核區（規格 3.3、3.4）

@Test func secondLevelOnlyHasThreeColumns() {
    let texts = cellTexts(html(render(ReviewMemoFixtures.scenario1), from: "rm-signoff"))

    #expect(appearsInOrder(["申請人", "部門主管", "第二級審核(分所CPA/協理)"], in: texts))
    #expect(!texts.contains("第一級審核(所長/副所長)"))
    #expect(texts.filter { $0 == SignatureSection.checkboxes }.count == 2)
    #expect(texts.filter { $0 == "日期：　　年　　月　　日" }.count == 3)
    #expect(texts.contains("審核意見："))
}

@Test func firstLevelAddsFourthColumnAndSecondLevelShowsSystemRecord() {
    let texts = cellTexts(html(render(ReviewMemoFixtures.scenario4), from: "rm-signoff"))

    #expect(appearsInOrder(["申請人", "部門主管", "第二級審核(分所CPA/協理)", "第一級審核(所長/副所長)"], in: texts))
    #expect(appearsInOrder([SignatureSection.checkboxes, SignatureSection.approvedCheckboxes, SignatureSection.checkboxes], in: texts))
    #expect(texts.contains("林小華（系統簽核）\n同意原因：長期配合客戶"))
    #expect(texts.contains("日期：115 年 12 月 11 日"))
}

@Test func systemApprovedWithoutNoteOmitsReasonLine() {
    let memo = ReviewMemoFixtures.replacingSignature(ReviewMemoFixtures.scenario4,
        .init(secondLevel: .systemApproved(name: "林小華", note: nil, date: "115 年 12 月 11 日"), includesFirstLevel: true))
    let texts = cellTexts(html(render(memo), from: "rm-signoff"))

    #expect(texts.contains("林小華（系統簽核）"))
    #expect(!render(memo).contains("同意原因"))
}

@Test func waivedSecondLevelHasNoCheckboxesOrDate() {
    let memo = ReviewMemoFixtures.replacingSignature(ReviewMemoFixtures.scenario4,
        .init(secondLevel: .waivedForApplicant, includesFirstLevel: true))
    let texts = cellTexts(html(render(memo), from: "rm-signoff"))

    #expect(texts.contains("（申請人具二級權限，免二級審核）"))
    // 勾選列：部門主管、第一級各一；日期列：申請人、部門主管、第一級各一
    #expect(texts.filter { $0 == SignatureSection.checkboxes }.count == 2)
    #expect(texts.filter { $0 == "日期：　　年　　月　　日" }.count == 3)
}

@Test func signoffBlockIsNeverSplitAndCarriesFooter() {
    let page = render(ReviewMemoFixtures.scenario1)
    let signoff = html(page, from: "rm-signoff")

    #expect(ReviewMemoStylesheet.css.contains(".review-memo .rm-signoff { break-inside: avoid;"))
    #expect(signoff.contains("單位：元。空白格由客服手寫。合計、折數為系統的規劃合計。未經權限簽核通過者不得報價。"))
}

@Test func textIsHtmlEscaped() {
    let memo = ReviewMemo(header: ReviewMemoFixtures.scenario1.header, body: ReviewMemoFixtures.scenario1.body,
                          reasons: ["A<B & C"], signature: ReviewMemoFixtures.scenario1.signature)

    #expect(render(memo).contains("A&lt;B &amp; C"))
}

// MARK: - 字重（2026-12-23 使用者：全份一般字重）

/// 全份用一般字重的標楷體-繁：不用特粗楷體、不用 <b>（會套到共用的 `b {}` 規則）、font-weight 不大於 400。
/// 欄名、表頭、合計列靠 #e6e6e6 底色與框線區分。
@Test(arguments: [ReviewMemoFixtures.scenario2, ReviewMemoFixtures.scenario5, ReviewMemoFixtures.group2, ReviewMemoFixtures.group5])
func everythingUsesRegularWeight(memo: ReviewMemo) {
    let page = render(memo)
    let weights = page.matches(of: #/font-weight:\s*([a-z0-9]+)/#).map { String($0.output.1) }

    #expect(!page.contains("特粗楷體"))
    #expect(!page.contains("<b>") && !page.contains("<b "))
    #expect(weights.allSatisfy { $0 == "normal" || (Int($0) ?? 999) <= 400 })
}
