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
        let rows = [
            [("設立狀態", status), ("所別", header.firm), ("申請人", header.applicant), ("申請日期", header.appliedOn), ("適用年度", applicableYearPlaceholder)],
            [("審核層級", header.reviewLevel), ("判定", header.verdict), ("核決人員", header.approver), ("審核類型", header.reviewKind), ("送審編號", header.submissionCode)],
        ]
        let labelMM = 22.0
        let valueMM = (FeeTableLayout.contentWidthMM - 5 * labelMM) / 5
        return Markup.el("table", class: "rm-header", [
            Markup.colgroup(Array(repeating: [labelMM, valueMM], count: 5).flatMap { $0 }),
            Markup.el("tbody", rows.map { pairs in
                Markup.el("tr", pairs.flatMap { [Markup.th($0.0), Markup.td($0.1)] })
            }),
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
            Markup.colgroup([34, 30, 24, 88, 24, 30, 24, 33]),
            Markup.el("tbody", [Markup.el("tr", [
                Markup.th("本案審核層級"), Markup.td(header.reviewLevel, class: "rm-b rm-level"),
                Markup.th("核決人員"), Markup.td(header.approver),
                Markup.th("審核類型"), Markup.td(header.reviewKind),
                Markup.th("送審編號"), Markup.td(header.submissionCode),
            ])]),
        ])
        return .group([first, second])
    }
}
