//
//  ReviewMemoDocument.swift
//  PDFGenerator
//
//  審核單的根：組出整份 HTML（自己的 <style> ＋ 各區塊），交給 PDFGenerator → WeasyPrint。
//  不用 header／footer overlay（它假設頁面是直式），標題與簽核區都在 body 裡。
//

import Foundation

public struct ReviewMemoDocument: Renderable {
    let memo: ReviewMemo

    public init(memo: ReviewMemo) {
        self.memo = memo
    }

    public func render(indentedBy indentationKind: Indentation.Kind?) -> String {
        let compact: Bool
        let bodyNodes: [Markup.N]
        switch memo.body {
        case .single(let body):
            let arrangement = FeeTableLayout.arrangement(for: body.fees)
            compact = arrangement == .stacked
            bodyNodes = [
                HeaderSection.single(memo.header),
                CompanySection.table(body.company),
                FeeTableSection.tables(body.fees, arrangement: arrangement),
                ReasonSection.notes(body.fees.notes),
                ReasonSection.block(memo.reasons),
            ]
        case .group(let body):
            compact = body.companies.count >= GroupSection.compactFromCompanyCount
            bodyNodes = [
                HeaderSection.group(memo.header),
                GroupSection.mainTable(body),
                ReasonSection.notes(body.notes),
                GroupSection.structureAndReasons(body, reasons: memo.reasons),
            ]
        }
        let root = Markup.el("div", class: compact ? "review-memo rm-compact" : "review-memo", [
            Markup.el("div", class: "rm-title", [.text("報價或調整公費審核單")]),
        ] + bodyNodes + [SignatureSection.block(memo.signature)])

        let html: Markup.N = .element(named: "html", nodes: [
            .element(named: "head", nodes: [
                .selfClosedElement(named: "meta", attributes: [Attribute(name: "charset", value: "utf-8")]),
                .element(named: "style", nodes: [.raw(ReviewMemoStylesheet.css)]),
            ]),
            .element(named: "body", nodes: [root]),
        ])
        return "<!DOCTYPE html>" + html.render(indentedBy: indentationKind)
    }
}

/// 組 HTML 的小工具。屬性值 Plot 不跳脫，所以這裡只放固定字串（class、colspan、寬度）；內容一律經 `.text` 跳脫。
enum Markup {
    typealias N = Node<HTML.BodyContext>

    static func el(_ name: String, class className: String? = nil, attributes: [(String, String)] = [], _ children: [N] = []) -> N {
        var nodes: [N] = []
        if let className { nodes.append(.attribute(named: "class", value: className)) }
        nodes += attributes.map { .attribute(named: $0.0, value: $0.1) }
        return .element(named: name, nodes: nodes + children)
    }

    /// 文字，`\n` 換成 `<br/>`。
    static func lines(_ text: String) -> [N] {
        let parts = text.components(separatedBy: "\n")
        return parts.enumerated().flatMap { index, part -> [N] in
            index == 0 ? [.text(part)] : [.selfClosedElement(named: "br"), .text(part)]
        }
    }

    static func th(_ text: String, class className: String? = nil, colspan: Int = 1, rowspan: Int = 1) -> N {
        cell("th", lines(text), class: className, colspan: colspan, rowspan: rowspan)
    }

    static func td(_ text: String, class className: String? = nil, colspan: Int = 1, rowspan: Int = 1) -> N {
        cell("td", lines(text), class: className, colspan: colspan, rowspan: rowspan)
    }

    static func cell(_ tag: String, _ content: [N], class className: String?, colspan: Int, rowspan: Int) -> N {
        var attributes: [(String, String)] = []
        if colspan > 1 { attributes.append(("colspan", String(colspan))) }
        if rowspan > 1 { attributes.append(("rowspan", String(rowspan))) }
        return el(tag, class: className, attributes: attributes, content)
    }

    /// 一格資料；被合併掉的欄（`.spanned`）回 nil。
    /// `centered`：百分比這類置中的值（營收變動）；預設金額靠右。
    static func td(_ cell: Cell, centered: Bool = false, rowspan: Int = 1) -> N? {
        switch cell {
        case .text(let value):
            return td(value, class: centered ? "rm-nowrap" : "rm-num", rowspan: rowspan)
        case .notApplicable:
            return td("－", rowspan: rowspan)
        case .blank:
            return td("", rowspan: rowspan)
        case .merged(let amount, let billingNote, let note, let span):
            var content: [N] = [el("span", class: "rm-nowrap", [.text(amount)])]
            if billingNote != nil || note != nil { content.append(.selfClosedElement(named: "br")) }
            if let billingNote { content.append(el("span", class: "rm-nowrap", [.text(billingNote)])) }
            if let note { content.append(.text(note)) }
            // 合報格置中：靠右會看起來像最後一個服務的金額
            return Markup.cell("td", content, class: "rm-merged", colspan: span, rowspan: rowspan)
        case .spanned:
            return nil
        case .absorbed(let serviceName):
            return td("併入\(serviceName)", rowspan: rowspan)
        }
    }

    /// `<colgroup>`：每欄寬度（mm）。
    static func colgroup(_ widthsMM: [Double]) -> N {
        el("colgroup", widthsMM.map { .selfClosedElement(named: "col", attributes: [Attribute(name: "style", value: "width: \(format($0))mm")]) })
    }

    static func format(_ value: Double) -> String {
        String(format: "%.2f", value)
    }
}
