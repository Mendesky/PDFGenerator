import Foundation
@testable import ReviewMemoHTML

// 審核單測試資料：照 PM 樣張（`審核單版型-14pt-橫排/`）的情境。公司、金額、姓名都是假的。
enum ReviewMemoFixtures {

    static func header(subject: Header.Subject = .company(establishmentStatus: "已設立"), level: String = "第二級審核",
                       verdict: String = "低於底價", approver: String = "分所CPA／協理", kind: String = "立案審核") -> Header {
        Header(subject: subject, firm: "台北所", applicant: "王小明", appliedOn: "115/12/10", reviewLevel: level,
               verdict: verdict, approver: approver, reviewKind: kind, submissionCode: "7B41D09A")
    }

    static let establishedCompany = CompanyTable(
        name: "宏遠精密股份有限公司", businessId: "53812476", industry: "製造業", filing: "查帳/有成本",
        years: [
            .init(year: "114", revenue: .text("18,000,000"), capital: .text("42,000,000"), purchaseEvidence: .text("300 – 500")),
            .init(year: "115預估", revenue: .text("20,000,000"), capital: .blank, purchaseEvidence: .blank),
        ],
        revenueChange: .text("11%"), capitalLabel: "資產總額", capitalChangeLabel: "資產變動")

    static func previous(_ services: [Cell]) -> FeeSection.Row {
        .init(services: services, total: .blank, ratio: .blank)
    }

    /// 情境 1：嘉威新設立、只有記帳。
    static let scenario1 = ReviewMemo(
        header: header(subject: .company(establishmentStatus: "嘉威新設立")),
        body: .single(.init(
            company: CompanyTable(
                name: "晨光創意有限公司", businessId: "91234567", industry: "設計業", filing: "書審/無成本",
                years: [.init(year: "115預估", revenue: .text("3,600,000"), capital: .text("1,000,000"), purchaseEvidence: .blank)],
                revenueChange: .blank, capitalLabel: "登記資本額", capitalChangeLabel: "變動"),
            fees: FeeTable(kind: .opening, serviceColumns: [.accounting, .taxAudit, .financialAudit], planNames: ["標準規劃"], sections: [
                .init(title: "標準公費", rows: [.init(services: [.text("3,000"), .notApplicable, .notApplicable], total: .text("42,000"), ratio: nil)],
                      totals: nil, months: .text("14 個月")),
                .init(title: "前手／目前公費", rows: [previous([.blank, .notApplicable, .notApplicable])], totals: nil, months: .blank),
                .init(title: "實際報價", rows: [.init(services: [.text("2,100"), .notApplicable, .notApplicable], total: .text("29,400"), ratio: .text("70%"))],
                      totals: nil, months: .text("14 個月")),
            ]))),
        reasons: ["規劃報價低於最低標準"],
        signature: .init(secondLevel: .handwritten, includesFirstLevel: false))

    /// 情境 2：已設立、記帳稅簽財簽整理費、記帳＋稅簽合報。
    static let scenario2 = ReviewMemo(
        header: header(verdict: "低於底價等"),
        body: .single(.init(
            company: establishedCompany,
            fees: FeeTable(kind: .opening, serviceColumns: [.accounting, .taxAudit, .financialAudit, .reformFee], planNames: ["標準規劃"], sections: [
                .init(title: "標準公費", rows: [.init(services: [.text("8,000"), .text("30,000"), .text("80,000"), .text("12,000")], total: .text("234,000"), ratio: nil)],
                      totals: nil, months: .text("14 個月")),
                .init(title: "前手／目前公費", rows: [previous([.blank, .blank, .blank, .blank])], totals: nil, months: .blank),
                .init(title: "實際報價", rows: [.init(services: [.merged(amount: "99,000", note: nil, span: 2), .spanned, .text("58,000"), .text("6,000")],
                                                    total: .text("163,000"), ratio: .text("70%"))],
                      totals: nil, months: .text("14 個月")),
            ]))),
        reasons: ["規劃報價低於最低標準；整理費低於標準"],
        signature: .init(secondLevel: .handwritten, includesFirstLevel: false))

    /// 情境 3：已設立、兩個規劃只有財簽、印合計。
    static let scenario3 = ReviewMemo(
        header: header(),
        body: .single(.init(
            company: establishedCompany,
            fees: FeeTable(kind: .opening, serviceColumns: [.accounting, .taxAudit, .financialAudit], planNames: ["115 年度財簽", "116 年度財簽"], sections: [
                .init(title: "標準公費", rows: [
                    .init(services: [.notApplicable, .notApplicable, .text("120,000")], total: .text("120,000"), ratio: nil),
                    .init(services: [.notApplicable, .notApplicable, .text("130,000")], total: .text("130,000"), ratio: nil),
                ], totals: .init(total: .text("250,000"), ratio: nil), months: nil),
                .init(title: "前手／目前公費", rows: [previous([.notApplicable, .notApplicable, .blank]), previous([.notApplicable, .notApplicable, .blank])],
                      totals: .init(total: .blank, ratio: .blank), months: nil),
                .init(title: "實際報價", rows: [
                    .init(services: [.notApplicable, .notApplicable, .text("85,000")], total: .text("85,000"), ratio: .text("71%")),
                    .init(services: [.notApplicable, .notApplicable, .text("92,000")], total: .text("92,000"), ratio: .text("71%")),
                ], totals: .init(total: .text("177,000"), ratio: .text("71%")), months: nil),
            ]))),
        reasons: ["1. 115 年度財簽：規劃報價低於最低標準", "2. 116 年度財簽：規劃報價低於最低標準"],
        signature: .init(secondLevel: .handwritten, includesFirstLevel: false))

    /// 情境 4：需一級審核、二級已同意。
    static let scenario4 = ReviewMemo(
        header: header(level: "第一級審核", approver: "所長／副所長"),
        body: scenario1Body(),
        reasons: ["規劃報價低於最低標準"],
        signature: .init(secondLevel: .systemApproved(name: "林小華", note: "長期配合客戶", date: "115 年 12 月 11 日"), includesFirstLevel: true))

    private static func scenario1Body() -> ReviewMemo.Body { scenario1.body }

    /// 情境 6：有整理費加 6 位數 → 實際報價換到下一排。
    static let scenario6 = ReviewMemo(
        header: header(verdict: "低於底價等"),
        body: .single(.init(
            company: establishedCompany,
            fees: FeeTable(kind: .opening, serviceColumns: [.accounting, .taxAudit, .financialAudit, .reformFee], planNames: ["標準規劃"], sections: [
                .init(title: "標準公費", rows: [.init(services: [.text("8,000"), .text("30,000"), .text("120,000"), .text("12,000")], total: .text("274,000"), ratio: nil)],
                      totals: nil, months: .text("14 個月")),
                .init(title: "前手／目前公費", rows: [previous([.blank, .blank, .blank, .blank])], totals: nil, months: .blank),
                .init(title: "實際報價", rows: [.init(services: [.text("5,600"), .text("21,000"), .text("84,000"), .text("6,000")], total: .text("189,400"), ratio: .text("69%"))],
                      totals: nil, months: .text("14 個月")),
            ]))),
        reasons: ["規劃報價低於最低標準；整理費低於標準"],
        signature: .init(secondLevel: .handwritten, includesFirstLevel: false))

    static func replacingSignature(_ memo: ReviewMemo, _ signature: Signature) -> ReviewMemo {
        ReviewMemo(header: memo.header, body: memo.body, reasons: memo.reasons, signature: signature)
    }
}

/// HTML 裡每個 `<th>`／`<td>` 的文字（去掉內層標籤、`<br>` 換成換行），依出現順序。
func cellTexts(_ html: String) -> [String] {
    guard let pattern = try? NSRegularExpression(pattern: "<t[hd][^>]*>(.*?)</t[hd]>", options: [.dotMatchesLineSeparators]) else { return [] }
    let range = NSRange(html.startIndex..., in: html)
    return pattern.matches(in: html, range: range).compactMap { match -> String? in
        guard let innerRange = Range(match.range(at: 1), in: html) else { return nil }
        var inner = String(html[innerRange])
        inner = inner.replacingOccurrences(of: "<br/>", with: "\n").replacingOccurrences(of: "<br>", with: "\n")
        inner = inner.replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression)
        // 只去半形空白：全形空白（「　年」）是要印的字
        return inner.trimmingCharacters(in: CharacterSet(charactersIn: " \t"))
    }
}

/// `needles` 依序出現在 `haystack` 中（中間可以有別的）。
func appearsInOrder(_ needles: [String], in haystack: [String]) -> Bool {
    var index = haystack.startIndex
    for needle in needles {
        guard let found = haystack[index...].firstIndex(of: needle) else { return false }
        index = haystack.index(after: found)
    }
    return true
}

/// 從第一個 `class="<className>"` 開始到結尾的 HTML；找不到回空字串。
func html(_ html: String, from className: String) -> String {
    guard let start = html.range(of: "class=\"\(className)\"") else { return "" }
    return String(html[start.lowerBound...])
}

/// 從 `fromClass` 開始、到 `untilClass` 之前的 HTML。
func html(_ html: String, from fromClass: String, until untilClass: String) -> String {
    let tail = ReviewMemoHTMLTestsSupport.slice(html, from: fromClass)
    guard let end = tail.range(of: "class=\"\(untilClass)\"") else { return tail }
    return String(tail[..<end.lowerBound])
}

enum ReviewMemoHTMLTestsSupport {
    static func slice(_ html: String, from className: String) -> String {
        guard let start = html.range(of: "class=\"\(className)\"") else { return "" }
        return String(html[start.lowerBound...])
    }
}
