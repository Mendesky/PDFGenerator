//
//  GroupSection.swift
//  PDFGenerator
//
//  集團主表、收入結構比較與送審原因（規格第 6、7.3 節）。T3 實作。
//

enum GroupSection {
    static func mainTable(_ body: GroupBody) -> Markup.N { .group([]) }

    static func structureAndReasons(_ body: GroupBody, reasons: [String]) -> Markup.N { ReasonSection.block(reasons) }
}
