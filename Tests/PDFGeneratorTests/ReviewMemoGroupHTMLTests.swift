import Foundation
import Testing
@testable import ReviewMemoHTML

// 審核單集團版與成交版的 HTML（規格第 6、7 節）。

private func render(_ memo: ReviewMemo) -> String { ReviewMemoDocument(memo: memo).render() }

// MARK: - 集團抬頭

@Test func groupHeaderKeepsTwoTablesWithLevelEmphasised() {
    let texts = cellTexts(html(render(ReviewMemoFixtures.group2), from: "rm-header", until: "rm-group"))

    #expect(texts == [
        "集團", "晨光貿易股份有限公司等（2 家公司）", "所別", "台北所", "申請人", "王小明", "申請日期", "115/12/10", "適用年度", "　年",
        "本案審核層級", "第二級審核", "核決人員", "分所CPA／協理", "審核類型", "立案審核", "送審編號", "7B41D09A",
    ])
    #expect(ReviewMemoStylesheet.css.contains(".review-memo .rm-level { font-size: 16pt; }"))
}

// MARK: - 集團主表（規格 6.1）

@Test func groupMainTableColumnsForOpening() {
    let texts = cellTexts(html(render(ReviewMemoFixtures.group2), from: "rm-group", until: "rm-reasons"))

    #expect(appearsInOrder(["序", "公司名稱", "行業別\n申報/帳務", "年度", "營收", "營收\n變動", "全年標準\n公費", "前手或目前\n全年公費",
                            "前手\n折數", "報價後\n全年公費", "報價\n折數", "調整增減\n金額", "判定", "審核\n層級"], in: texts))
}

@Test func groupCompaniesTakeTwoRowsWhenEstablishedAndOneWhenNew() {
    let group = html(render(ReviewMemoFixtures.group2), from: "rm-group", until: "rm-structure")
    let texts = cellTexts(group)

    #expect(appearsInOrder(["1", "晨光貿易股份有限公司", "製造業\n查帳/有成本", "114", "18,000,000", "11%", "84,000", "", "", "58,800", "70%", "", "低於底價", "第二級",
                            "115預估", "20,000,000"], in: texts))
    #expect(appearsInOrder(["2", "晨光創意有限公司（嘉威新設立）", "製造業\n查帳/有成本", "115預估", "3,600,000"], in: texts))
    #expect(group.contains("rowspan=\"2\""))
}

@Test func groupTotalRowSumsAndShowsDashChangeWhenACompanyLacksLastYear() {
    let texts = cellTexts(html(render(ReviewMemoFixtures.group2), from: "rm-total", until: "rm-structure"))

    #expect(appearsInOrder(["合計", "114", "18,000,000", "－", "126,000", "", "", "88,200", "70%", "", "低於底價", "第二級", "115預估", "23,600,000"], in: texts))
}

// MARK: - 收入結構比較與送審原因（規格 6.2）

@Test func revenueStructureSitsBesideReasons() {
    let page = render(ReviewMemoFixtures.group2)
    let structure = cellTexts(html(page, from: "rm-structure", until: "rm-reasons"))

    #expect(appearsInOrder(["項目", "標準公費", "目前", "報價後", "差額", "變動"], in: structure))
    #expect(appearsInOrder(["記帳＋扣繳＋結算(×14)", "126,000", "", "88,200", "", ""], in: structure))
    #expect(appearsInOrder(["合計", "126,000", "", "88,200"], in: structure))
    #expect(html(page, from: "rm-split").contains("序2：規劃報價低於最低標準"))
}

@Test func alternativePlansDropTotalsAndStructureAndWidenReasons() {
    let page = render(ReviewMemoFixtures.withoutTotals(ReviewMemoFixtures.group2))

    #expect(!page.contains("class=\"rm-total\""))
    #expect(!page.contains("class=\"rm-structure\""))
    #expect(!page.contains("class=\"rm-split\""))
    #expect(html(page, from: "rm-reasons").contains("序1：規劃報價低於最低標準"))
}

// MARK: - 成交（規格 7.2、7.3）

@Test func groupDealCloseHasOpenedAndDealColumnsAndNoAdjustmentColumn() {
    let page = render(ReviewMemoFixtures.group5)
    let texts = cellTexts(html(page, from: "rm-group", until: "rm-structure"))

    #expect(appearsInOrder(["全年標準\n公費", "前手或目前\n公費", "前手\n折數", "立案全年\n公費", "立案\n折數", "成交全年\n公費", "成交\n折數", "判定", "審核\n層級"], in: texts))
    #expect(!texts.contains("調整增減\n金額"))
    #expect(appearsInOrder(["222,000", "", "", "157,000", "71%", "142,000", "64%", "低於底價"], in: texts))
}

@Test func groupDealCloseStructureHasOpenedAndDealColumnsAndAWideFirstColumn() {
    let page = render(ReviewMemoFixtures.group5)
    let structure = html(page, from: "rm-structure", until: "rm-reasons")

    #expect(appearsInOrder(["項目", "標準公費", "目前", "立案", "成交", "差額", "變動"], in: cellTexts(structure)))
    #expect(appearsInOrder(["記帳＋扣繳＋結算(×14)", "182,000", "", "127,400", "115,000", "", ""], in: cellTexts(structure)))
    // 第一欄放得下「記帳＋扣繳＋結算(×14)」一行（11em ≈ 54.3mm，加內距）
    #expect(structure.contains("width: 57.00mm"))
}

@Test func singleDealCloseIsTwoRowsWithStandardRatioDash() {
    let fees = html(render(ReviewMemoFixtures.scenario5), from: "rm-fees", until: "rm-reasons")
    let texts = cellTexts(fees)

    #expect(fees.components(separatedBy: "class=\"rm-fees").count - 1 == 2)
    #expect(appearsInOrder(["標準公費", "前手／目前公費", "立案報價", "成交報價"], in: texts))
    #expect(appearsInOrder(["222,000", "－", "", "", "", "", ""], in: texts))
    #expect(appearsInOrder(["收費月份", "14 個月", "　　個月", "收費月份", "14 個月", "14 個月"], in: texts))
    #expect(appearsInOrder(["157,000", "71%", "5,000", "20,000", "52,000", "142,000", "64%"], in: texts))
}
