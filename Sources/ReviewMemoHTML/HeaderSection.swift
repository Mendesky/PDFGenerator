//
//  HeaderSection.swift
//  PDFGenerator
//
//  抬頭（規格 4.1）。單家：一張表兩列、每列五組，欄名與內容上下對齊。
//  集團：維持樣張的兩張表（集團｜所別｜申請人｜申請日期｜適用年度；本案審核層級｜核決人員｜審核類型｜送審編號）。
//

enum HeaderSection {
    /// 適用年度留空手寫。
    static let applicableYearPlaceholder = "　年"

    static func single(_ header: Header) -> Markup.N {
        let status: String
        switch header.subject {
        case .company(let establishmentStatus): status = establishmentStatus
        case .group(let name): status = name
        }
        // 兩列對齊（2026-12-23）：第一列四組；第二列三組，適用年度的內容格往右延伸補齊寬度
        let labelMM = 24.0
        let valueMM = (FeeTableLayout.contentWidthMM - 4 * labelMM) / 4
        return Markup.el("table", class: "rm-header", [
            Markup.colgroup(Array(repeating: [labelMM, valueMM], count: 4).flatMap { $0 }),
            Markup.el("tbody", [
                Markup.el("tr", [
                    Markup.th("設立狀態"), Markup.td(status), Markup.th("所別"), Markup.td(header.firm),
                    Markup.th("申請人"), Markup.td(header.applicant), Markup.th("申請日期"), Markup.td(header.appliedOn),
                ]),
                Markup.el("tr", [
                    Markup.th("審核層級"), Markup.td(header.reviewLevel), Markup.th("核決人員"), Markup.td(header.approver),
                    Markup.th("適用年度"), Markup.td(applicableYearPlaceholder, colspan: 3),
                ]),
            ]),
        ])
    }

    static func group(_ header: Header) -> Markup.N {
        let name: String
        switch header.subject {
        case .group(let groupName): name = groupName
        case .company(let establishmentStatus): name = establishmentStatus
        }
        let first = Markup.el("table", class: "rm-header", [
            Markup.colgroup([22, 87, 16, 22, 18, 22, 22, 30, 24, 24]),
            Markup.el("tbody", [Markup.el("tr", [
                Markup.th("集團"), Markup.td(name), Markup.th("所別"), Markup.td(header.firm),
                Markup.th("申請人"), Markup.td(header.applicant), Markup.th("申請日期"), Markup.td(header.appliedOn),
                Markup.th("適用年度"), Markup.td(applicableYearPlaceholder),
            ])]),
        ])
        let second = Markup.el("table", class: "rm-header", [
            Markup.colgroup([34, 40, 24, 189]),
            Markup.el("tbody", [Markup.el("tr", [
                Markup.th("本案審核層級"), Markup.td(header.reviewLevel, class: "rm-level"),
                Markup.th("核決人員"), Markup.td(header.approver),
            ])]),
        ])
        return .group([first, second])
    }
}
