//
//  SignatureSection.swift
//  PDFGenerator
//
//  簽核區（規格 3.3、3.4；單家與集團共用）：申請人｜部門主管｜第二級審核｜（需要時）第一級審核，
//  每欄四列：勾選、簽名、日期，最下面整列「審核意見：」，再下面一行頁尾說明。
//  整塊（含頁尾）不可跨頁：放不下就整塊移到下一頁。
//

enum SignatureSection {
    /// 方框與字之間不空格：四欄時每欄約 71.75mm，「□ 核准 □ 退回 □ 修正後再送」（14.5em ≈ 71.6mm＋內距）會折行，
    /// 拿掉三個空格後 13em ≈ 64.2mm 一行放得下（2026-12-23）。
    static let checkboxes = "□核准 □退回 □修正後再送"
    static let approvedCheckboxes = "■核准 □退回 □修正後再送"
    static let blankDate = "日期：　　年　　月　　日"
    static let footer = "單位：元。空白格由客服手寫。合計、折數為系統的規劃合計。未經權限簽核通過者不得報價。"

    private struct Column {
        let title: String
        let checkbox: String
        let signature: String
        let date: String
    }

    static func block(_ signature: Signature) -> Markup.N {
        var columns = [
            Column(title: "申請人", checkbox: "", signature: "", date: blankDate),
            Column(title: "部門主管", checkbox: checkboxes, signature: "", date: blankDate),
            secondLevel(signature.secondLevel),
        ]
        if signature.includesFirstLevel {
            columns.append(Column(title: "第一級審核(所長/副所長)", checkbox: checkboxes, signature: "", date: blankDate))
        }
        let width = FeeTableLayout.contentWidthMM / Double(columns.count)
        let table = Markup.el("table", class: "rm-signature", [
            Markup.colgroup(Array(repeating: width, count: columns.count)),
            Markup.el("thead", [Markup.el("tr", columns.map { Markup.th($0.title) })]),
            Markup.el("tbody", [
                Markup.el("tr", columns.map { Markup.td($0.checkbox) }),
                Markup.el("tr", columns.map { Markup.td($0.signature, class: "rm-sign-space") }),
                Markup.el("tr", columns.map { Markup.td($0.date) }),
                Markup.el("tr", [Markup.td("審核意見：", class: "rm-opinion", colspan: columns.count)]),
            ]),
        ])
        return Markup.el("div", class: "rm-signoff", [
            table,
            Markup.el("div", class: "rm-footer", [.text(footer)]),
        ])
    }

    private static func secondLevel(_ level: Signature.SecondLevel) -> Column {
        let title = "第二級審核(分所CPA/協理)"
        switch level {
        case .handwritten:
            return Column(title: title, checkbox: checkboxes, signature: "", date: blankDate)
        case let .systemApproved(name, note, date):
            let signature = ["\(name)（系統簽核）", note.flatMap { $0.isEmpty ? nil : "同意原因：\($0)" }].compactMap { $0 }.joined(separator: "\n")
            return Column(title: title, checkbox: approvedCheckboxes, signature: signature, date: "日期：\(date)")
        case .waivedForApplicant:
            return Column(title: title, checkbox: "", signature: "（申請人具二級權限，免二級審核）", date: "")
        }
    }
}
