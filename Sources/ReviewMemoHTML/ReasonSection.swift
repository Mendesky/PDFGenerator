//
//  ReasonSection.swift
//  PDFGenerator
//
//  送審原因（規格 4.4）：系統帶入、一行一條；文字由呼叫端排好。
//

enum ReasonSection {
    static func block(_ reasons: [String]) -> Markup.N {
        Markup.el("div", class: "rm-reasons", [
            Markup.el("div", class: "rm-label", [.text("送審原因")]),
            Markup.el("div", class: "rm-box", reasons.map { Markup.el("div", [.text($0)]) }),
        ])
    }

    /// 表格下方的註記；沒有註記不輸出。
    static func notes(_ notes: [String]) -> Markup.N {
        guard !notes.isEmpty else { return .group([]) }
        return Markup.el("div", class: "rm-note", notes.map { Markup.el("div", [.text($0)]) })
    }
}
