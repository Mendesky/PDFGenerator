import Foundation
@testable import ReviewMemoHTML

// 審核單測試資料：照 PM 樣張（`審核單版型-14pt-橫排/`）的情境。公司、金額、姓名都是假的。
enum ReviewMemoFixtures {

    static func header(subject: Header.Subject = .company(establishmentStatus: "已設立"), level: String = "第二級審核",
                       approver: String = "分所CPA／協理") -> Header {
        Header(subject: subject, firm: "台北所", applicant: "王小明", appliedOn: "115/12/10", reviewLevel: level, approver: approver)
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

    /// 真實案件（2026-12-23 本機）：記帳以次計費沒填結束時間，系統算不出標準價與合計，合計、折數印「－」。
    /// 「（含 CTP）」是為了測計費方式註記之後還能接其他註記。
    static let oneTimeWithoutPeriod = ReviewMemo(
        header: header(),
        body: .single(.init(company: establishedCompany, fees: FeeTable(
            kind: .opening, serviceColumns: [.accounting, .taxAudit, .financialAudit], planNames: ["規劃1"], sections: [
                .init(title: "標準公費", rows: [.init(services: [.notApplicable, .notApplicable, .notApplicable], total: .notApplicable, ratio: nil)],
                      totals: nil, months: .blank),
                .init(title: "前手／目前公費", rows: [previous([.blank, .notApplicable, .notApplicable])], totals: nil, months: .text("　　個月")),
                .init(title: "實際報價", rows: [.init(services: [.merged(amount: "10,000", billingNote: "（以次）", note: "（含 CTP）", span: 1), .notApplicable, .notApplicable],
                                                    total: .notApplicable, ratio: .notApplicable)], totals: nil, months: .notApplicable),
            ]))),
        reasons: ["管理帳以次計費未填寫結束時間，無法計算標準報價"], signature: .init(secondLevel: .handwritten, includesFirstLevel: false))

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
        header: header(),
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
        header: header(),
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

    /// 情境 5：單家成交、成交價低於立案。
    static let scenario5 = ReviewMemo(
        header: header(),
        body: .single(.init(
            company: establishedCompany,
            fees: FeeTable(kind: .dealClose, serviceColumns: [.accounting, .taxAudit, .financialAudit], planNames: ["標準規劃"], sections: [
                .init(title: "標準公費", rows: [.init(services: [.text("8,000"), .text("30,000"), .text("80,000")], total: .text("222,000"), ratio: nil)],
                      totals: nil, months: .text("14 個月")),
                .init(title: "前手／目前公費", rows: [previous([.blank, .blank, .blank])], totals: nil, months: .text("　　個月")),
                .init(title: "立案報價", rows: [.init(services: [.text("5,500"), .text("22,000"), .text("58,000")], total: .text("157,000"), ratio: .text("71%"))],
                      totals: nil, months: .text("14 個月")),
                .init(title: "成交報價", rows: [.init(services: [.text("5,000"), .text("20,000"), .text("52,000")], total: .text("142,000"), ratio: .text("64%"))],
                      totals: nil, months: .text("14 個月")),
            ]))),
        reasons: ["成交酬金低於立案金額"],
        signature: .init(secondLevel: .handwritten, includesFirstLevel: false))

    /// 集團主表一列。`verdict` 照 OC：第一個原因的簡稱，有兩個以上原因加「等」；成交版（兩組報價）不印判定欄、層級一律第二級。
    static func groupCompany(_ sequence: String, _ name: String, years: [GroupCompanyRow.YearRow], change: Cell,
                             standard: String, quotes: [(String, String)], level: String = "第二級", verdict: String = "低於底價") -> GroupCompanyRow {
        GroupCompanyRow(sequence: sequence, name: name, industry: "製造業", filing: "查帳/有成本", years: years, revenueChange: change,
                        standardTotal: .text(standard), quotes: quotes.map { .init(total: .text($0.0), ratio: .text($0.1)) },
                        verdict: quotes.count > 1 ? nil : verdict, reviewLevel: level)
    }

    static let twoYears: [GroupCompanyRow.YearRow] = [.init(year: "114", revenue: .text("18,000,000")), .init(year: "115預估", revenue: .text("20,000,000"))]

    /// 集團情境 1：兩家已設立、記帳稅簽財簽整理費。
    static let group1 = ReviewMemo(
        header: header(subject: .group(name: "宏遠精密股份有限公司等（2 家公司）")),
        body: .group(GroupBody(
            kind: .opening,
            companies: [
                groupCompany("1", "宏遠精密股份有限公司", years: twoYears, change: .text("11%"), standard: "234,000", quotes: [("163,800", "70%")], verdict: "低於底價等"),
                groupCompany("2", "宏遠投資股份有限公司", years: [.init(year: "114", revenue: .text("9,000,000")), .init(year: "115預估", revenue: .text("9,500,000"))],
                             change: .text("6%"), standard: "155,000", quotes: [("108,500", "70%")]),
            ],
            total: groupCompany("", "合計", years: [.init(year: "114", revenue: .text("27,000,000")), .init(year: "115預估", revenue: .text("29,500,000"))],
                                change: .text("9%"), standard: "389,000", quotes: [("272,300", "70%")], verdict: "低於底價等"),
            revenueStructure: RevenueStructure(
                rows: [
                    .init(label: "記帳＋扣繳＋結算(×14)", standard: .text("182,000"), quotes: [.text("127,400")]),
                    .init(label: "稅簽", standard: .text("55,000"), quotes: [.text("38,500")]),
                    .init(label: "財簽", standard: .text("140,000"), quotes: [.text("98,000")]),
                    .init(label: "整理費", standard: .text("12,000"), quotes: [.text("8,400")]),
                ],
                total: .init(label: "合計", standard: .text("389,000"), quotes: [.text("272,300")])))),
        reasons: ["序1：規劃報價低於最低標準；整理費低於標準", "序2：規劃報價低於最低標準"],
        signature: .init(secondLevel: .handwritten, includesFirstLevel: false))

    /// 集團情境 2：一家已設立、一家嘉威新設立。
    static let group2 = ReviewMemo(
        header: header(subject: .group(name: "晨光貿易股份有限公司等（2 家公司）")),
        body: .group(GroupBody(
            kind: .opening,
            companies: [
                groupCompany("1", "晨光貿易股份有限公司", years: twoYears, change: .text("11%"), standard: "84,000", quotes: [("58,800", "70%")]),
                groupCompany("2", "晨光創意有限公司（嘉威新設立）", years: [.init(year: "115預估", revenue: .text("3,600,000"))], change: .blank,
                             standard: "42,000", quotes: [("29,400", "70%")]),
            ],
            total: groupCompany("", "合計", years: [.init(year: "114", revenue: .text("18,000,000")), .init(year: "115預估", revenue: .text("23,600,000"))],
                                change: .notApplicable, standard: "126,000", quotes: [("88,200", "70%")]),
            revenueStructure: RevenueStructure(
                rows: [
                    .init(label: "記帳＋扣繳＋結算(×14)", standard: .text("126,000"), quotes: [.text("88,200")]),
                    .init(label: "稅簽", standard: .notApplicable, quotes: [.notApplicable]),
                    .init(label: "財簽", standard: .notApplicable, quotes: [.notApplicable]),
                ],
                total: .init(label: "合計", standard: .text("126,000"), quotes: [.text("88,200")])))),
        reasons: ["序1：規劃報價低於最低標準", "序2：規劃報價低於最低標準"],
        signature: .init(secondLevel: .handwritten, includesFirstLevel: false))

    /// 集團情境 5：成交。
    static let group5 = ReviewMemo(
        header: header(subject: .group(name: "宏遠精密股份有限公司等（2 家公司）")),
        body: .group(GroupBody(
            kind: .dealClose,
            companies: [
                groupCompany("1", "宏遠精密股份有限公司", years: twoYears, change: .text("11%"), standard: "222,000", quotes: [("157,000", "71%"), ("142,000", "64%")]),
                groupCompany("2", "宏遠投資股份有限公司", years: twoYears, change: .text("11%"), standard: "155,000", quotes: [("110,000", "71%"), ("100,000", "65%")]),
            ],
            total: groupCompany("", "合計", years: twoYears, change: .text("11%"), standard: "377,000", quotes: [("267,000", "71%"), ("242,000", "64%")]),
            revenueStructure: RevenueStructure(
                rows: [.init(label: "記帳＋扣繳＋結算(×14)", standard: .text("182,000"), quotes: [.text("127,400"), .text("115,000")])],
                total: .init(label: "合計", standard: .text("377,000"), quotes: [.text("267,000"), .text("242,000")])))),
        reasons: ["序1：成交酬金低於立案金額"],
        signature: .init(secondLevel: .handwritten, includesFirstLevel: false))

    /// 集團情境 3：4 家已設立、只有記帳。
    static let group3: ReviewMemo = {
        let names = ["宏遠精密股份有限公司", "宏遠投資股份有限公司", "宏遠國際貿易股份有限公司", "宏遠科技股份有限公司"]
        let companies = names.enumerated().map { index, name in
            groupCompany(String(index + 1), name, years: twoYears, change: .text("11%"), standard: "84,000", quotes: [("58,800", "70%")])
        }
        return ReviewMemo(
            header: header(subject: .group(name: "宏遠精密股份有限公司等（4 家公司）")),
            body: .group(GroupBody(kind: .opening, companies: companies,
                                   total: groupCompany("", "合計", years: [.init(year: "114", revenue: .text("72,000,000")), .init(year: "115預估", revenue: .text("80,000,000"))],
                                                       change: .text("11%"), standard: "336,000", quotes: [("235,200", "70%")]),
                                   revenueStructure: RevenueStructure(
                                    rows: [.init(label: "記帳＋扣繳＋結算(×14)", standard: .text("336,000"), quotes: [.text("235,200")]),
                                           .init(label: "稅簽", standard: .notApplicable, quotes: [.notApplicable]),
                                           .init(label: "財簽", standard: .notApplicable, quotes: [.notApplicable])],
                                    total: .init(label: "合計", standard: .text("336,000"), quotes: [.text("235,200")])))),
            reasons: (1...4).map { "序\($0)：規劃報價低於最低標準" },
            signature: .init(secondLevel: .handwritten, includesFirstLevel: false))
    }()

    /// 集團情境 4：需一級審核、二級已簽。
    static let group4 = ReviewMemo(
        header: header(subject: .group(name: "宏遠精密股份有限公司等（2 家公司）"), level: "第一級審核", approver: "所長／副所長"),
        body: group4Body(kind: .opening),
        reasons: ["序1：規劃報價低於最低標準", "序2：規劃報價低於最低標準"],
        signature: .init(secondLevel: .systemApproved(name: "林小華", note: "長期配合客戶", date: "115 年 12 月 11 日"), includesFirstLevel: true))

    private static func group4Body(kind: FeeTable.Kind) -> ReviewMemo.Body {
        let companies = [
            groupCompany("1", "宏遠精密股份有限公司", years: twoYears, change: .text("11%"), standard: "222,000", quotes: [("99,000", "45%")], level: "第一級"),
            groupCompany("2", "宏遠投資股份有限公司", years: twoYears, change: .text("6%"), standard: "155,000", quotes: [("69,800", "45%")], level: "第一級"),
        ]
        return .group(GroupBody(kind: kind, companies: companies,
                                total: groupCompany("", "合計", years: twoYears, change: .text("9%"), standard: "377,000", quotes: [("168,800", "45%")], level: "第一級"),
                                revenueStructure: RevenueStructure(
                                    rows: [.init(label: "記帳＋扣繳＋結算(×14)", standard: .text("182,000"), quotes: [.text("79,800")]),
                                           .init(label: "稅簽", standard: .text("55,000"), quotes: [.text("25,000")]),
                                           .init(label: "財簽", standard: .text("140,000"), quotes: [.text("64,000")]),
                                           .init(label: "整理費", standard: .text("24,000"), quotes: [.text("12,000")])],
                                    total: .init(label: "合計", standard: .text("377,000"), quotes: [.text("168,800")]))))
    }

    /// 單家最壞情況：四個服務、三個規劃、7 位數、合報加註記、不相鄰合報、合計列、需一級審核 → 兩排。
    static let singleWorst: ReviewMemo = {
        let columns: [ServiceColumn] = [.accounting, .taxAudit, .financialAudit, .reformFee]
        let standardRow = FeeSection.Row(services: [.text("88,000"), .text("1,234,567"), .text("2,345,678"), .text("456,789")], total: .text("5,268,034"), ratio: nil)
        let actualRows: [FeeSection.Row] = [
            .init(services: [.merged(amount: "1,111,111", note: "（含 CTP）", span: 2), .spanned, .text("1,999,999"), .text("399,999")], total: .text("4,743,109"), ratio: .text("90%")),
            .init(services: [.merged(amount: "77,777", note: "（含財簽）", span: 1), .text("1,111,111"), .absorbed(intoServiceName: "記帳"), .text("399,999")], total: .text("2,600,000"), ratio: .text("49%")),
            .init(services: [.text("66,000"), .notApplicable, .notApplicable, .text("299,999")], total: .text("1,223,999"), ratio: .text("23%")),
        ]
        return ReviewMemo(
            header: header(level: "第一級審核", approver: "所長／副所長"),
            body: .single(.init(company: establishedCompany, fees: FeeTable(kind: .opening, serviceColumns: columns,
                planNames: ["115 年度標準規劃（含分支機構）", "116 年度規劃", "117 年度規劃"], sections: [
                    .init(title: "標準公費", rows: [standardRow, standardRow, standardRow], totals: .init(total: .text("15,804,102"), ratio: nil),
                          months: .text("115 年度 14 個月；116 年度 12 個月；117 年度 12 個月")),
                    .init(title: "前手／目前公費", rows: Array(repeating: previous([.blank, .blank, .blank, .blank]), count: 3),
                          totals: .init(total: .blank, ratio: .blank), months: .text("　　個月")),
                    .init(title: "實際報價", rows: actualRows, totals: .init(total: .text("8,567,108"), ratio: .text("54%")),
                          months: .text("115 年度 14 個月；116 年度 12 個月；117 年度 12 個月")),
                ]))),
            reasons: ["1. 115 年度標準規劃（含分支機構）：規劃報價低於最低標準；整理費低於標準；分支機構收費低於標準價格",
                      "2. 116 年度規劃：規劃報價低於最低標準", "3. 117 年度規劃：規劃報價低於最低標準；管理帳計費未滿 12 個月"],
            signature: .init(secondLevel: .systemApproved(name: "林小華", note: "長期配合客戶，且明年將增加服務項目", date: "115 年 12 月 11 日"), includesFirstLevel: true))
    }()

    /// 集團規模化：`companyCount` 家、每家 `plansPerCompany` 個規劃，二選一方案（一個規劃一列，列數最多）。
    /// 最壞情況：集團多家、每家多個規劃、二選一（不印合計與收入結構比較）。公司名稱用最長的已設立公司名（兩個年度列，最高）。
    /// 照 OC 的規則（2026-12-24 使用者發現成交版印成第一級）：
    /// - 立案：需一級審核（第二級已同意）→ 抬頭第一級、核決所長／副所長、簽核四欄；原因逐規劃「序N {規劃}：…」，判定三個原因 →「低於底價等」。
    /// - 成交：一律第二級（`PricingReviewMemoComposition` 只在立案看 first）、核決分所CPA／協理、簽核三欄、第二級手寫；
    ///   原因以公司為單位「序N：…」；不印判定欄。
    static func groupAtScale(companyCount: Int, plansPerCompany: Int, kind: FeeTable.Kind) -> ReviewMemo {
        let isDealClose = kind == .dealClose
        let longName = "宏遠精密機械工業股份有限公司台中分公司"
        let quotes: [(String, String)] = isDealClose ? [("1,234,567", "70%"), ("1,111,111", "63%")] : [("1,234,567", "70%")]
        let companies = (1...companyCount).flatMap { company in
            (1...plansPerCompany).map { plan in
                groupCompany("\(company)", "\(longName)\(company)／\(plan) 年度規劃", years: twoYears, change: .text("11%"),
                             standard: "1,765,432", quotes: quotes, level: isDealClose ? "第二級" : "第一級", verdict: "低於底價等")
            }
        }
        let reasons = isDealClose
            ? (1...companyCount).map { company in "序\(company)：成交酬金低於立案金額；成交服務項目與立案不同" }
            : (1...companyCount).flatMap { company in
                (1...plansPerCompany).map { plan in "序\(company) \(plan) 年度規劃：規劃報價低於最低標準；整理費低於標準；分支機構收費低於標準價格" }
            }
        return ReviewMemo(
            header: isDealClose
                ? header(subject: .group(name: "\(longName)1等（\(companyCount) 家公司）"))
                : header(subject: .group(name: "\(longName)1等（\(companyCount) 家公司）"), level: "第一級審核", approver: "所長／副所長"),
            body: .group(GroupBody(kind: kind, companies: companies, total: nil, revenueStructure: nil)),
            reasons: reasons,
            signature: isDealClose
                ? .init(secondLevel: .handwritten, includesFirstLevel: false)
                : .init(secondLevel: .systemApproved(name: "林小華", note: "長期配合客戶", date: "115 年 12 月 11 日"), includesFirstLevel: true))
    }

    static func withoutTotals(_ memo: ReviewMemo) -> ReviewMemo {
        guard case .group(let body) = memo.body else { return memo }
        return ReviewMemo(header: memo.header, body: .group(GroupBody(kind: body.kind, companies: body.companies, total: nil, revenueStructure: nil)),
                          reasons: memo.reasons, signature: memo.signature)
    }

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
