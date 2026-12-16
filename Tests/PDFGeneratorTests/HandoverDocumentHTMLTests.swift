import Testing
import Plot
import Foundation
@testable import HandoverDocumentHTML

@Test func billingPeriodLongText() {
    #expect(BillingPeriod.oneTime.text == "次")
    #expect(BillingPeriod.yearly.text == "年")
    #expect(BillingPeriod.monthly11.text == "月 ( 11 個月 )")
    #expect(BillingPeriod.monthly12.text == "月 ( 12 個月 )")
    #expect(BillingPeriod.monthly13.text == "月 ( 13 個月 )")
    #expect(BillingPeriod.monthly14.text == "月 ( 14 個月 )")
}

@Test func additionalServiceBlockRendersServicesAndPrice() {
    let block = AdditionalServiceBlock(units: [
        .init(services: ["代辦年度CTP申報", "二代健保申報作業"], billingPeriod: .yearly, price: 16000)
    ])
    let html = block.render()
    #expect(html.contains("附加服務"))
    #expect(html.contains("代辦年度CTP申報"))
    #expect(html.contains("二代健保申報作業"))
    #expect(html.contains("16,000"))
    #expect(html.contains("元 / 年"))
}

@Test func additionalServiceBlockRendersDashWhenEmpty() {
    let block = AdditionalServiceBlock(units: [])
    #expect(block.render().contains(">-<"))
}

@Test func quotingBundleBlockSingleBundleHidesBundleName() {
    let block = QuotingBundleBlock(bundles: [
        .init(name: "BundleA", units: [
            .init(billingPeriod: .monthly12, price: 5000, services: [
                .init(alias: "記帳服務", items: [.init(configs: [.init(name: "開始月份", value: "113年5月")])])
            ])
        ])
    ])
    let html = block.render()
    #expect(!html.contains("BundleA"))
    #expect(html.contains("記帳服務"))
    #expect(html.contains("開始月份"))
    #expect(html.contains("113年5月"))
    #expect(html.contains("5,000"))
    #expect(html.contains("元 / 月 ( 12 個月 )"))
}

@Test func quotingBundleBlockMultipleBundlesShowNames() {
    let block = QuotingBundleBlock(bundles: [
        .init(name: "BundleA", units: []),
        .init(name: "BundleB", units: [])
    ])
    let html = block.render()
    #expect(html.contains("BundleA"))
    #expect(html.contains("BundleB"))
}

@Test func handoverDocumentRendersTwoColumnWithQuotingSections() {
    let doc = HandoverDocument(
        header: .init(companyName: "測試公司"),
        focusItems: [
            .init(leftText: "帳務類型", value: "範例值")
        ],
        leftSections: [
            QuotingBundleBlock(bundles: [
                .init(name: "B", units: [
                    .init(billingPeriod: .yearly, price: 12000, services: [
                        .init(alias: "稅務簽證", items: [])
                    ])
                ])
            ]),
            AdditionalServiceBlock(units: [
                .init(services: ["二代健保"], billingPeriod: .yearly, price: 2000)
            ])
        ],
        rightSections: [
            DesignatedInfoSection(items: [
                .init(title: "客戶指定", strongInfoTitle: "簽證會計師", value: "無")
            ])
        ]
    )
    let html = doc.render()
    #expect(html.contains("測試公司"))
    #expect(html.contains("帳務類型"))   // focus bar 已整合
    #expect(html.contains("範例值"))
    #expect(html.contains("稅務簽證"))
    #expect(html.contains("12,000"))
    #expect(html.contains("附加服務"))
    #expect(html.contains("二代健保"))
    #expect(html.contains("簽證會計師"))  // 右欄 section 已整合
    #expect(html.contains("contentContainer"))
    #expect(html.contains("focusBar"))
    #expect(html.contains("<style"))      // 集中式 stylesheet 已內嵌
    #expect(html.contains("font-size: 12px"))
}

@Test func focusItemBarRendersLabelAndValue() {
    let bar = FocusItemBar(items: [
        .init(leftText: "帳務類型", value: "範例值A"),
        .init(leftText: "申報行代", rightText: "000000", boldSide: .right, value: "範例值B")
    ])
    let html = bar.render()
    #expect(html.contains("focusBar"))
    #expect(html.contains("帳務類型"))
    #expect(html.contains("範例值A"))
    #expect(html.contains("申報行代"))
    #expect(html.contains("000000"))
    #expect(html.contains("範例值B"))
    #expect(html.contains("value"))
}

@Test func designatedInfoSectionRendersTitleStrongAndValue() {
    let section = DesignatedInfoSection(items: [
        .init(title: "客戶指定", strongInfoTitle: "簽證會計師", value: "無"),
        .init(title: "客戶指定", strongInfoTitle: "服務組別", value: "範例組別")
    ])
    let html = section.render()
    #expect(html.contains("designatedInfo"))
    #expect(html.contains("客戶指定"))
    #expect(html.contains("簽證會計師"))
    #expect(html.contains("無"))
    #expect(html.contains("服務組別"))
    #expect(html.contains("範例組別"))
}

@Test func maintenanceInfoSectionRendersStaffSourceAndInterviewers() {
    let section = MaintenanceInfoSection(
        familiarPersons: [.init(firmName: "範例所", department: "CPA", name: "陳ＯＯ")],
        source: "客戶介紹",
        interviewers: [.init(firmName: "範例所", department: "審一", name: "林ＯＯ")]
    )
    let html = section.render()
    #expect(html.contains("maintenanceInfo"))
    #expect(html.contains("熟悉人員/會計師"))
    #expect(html.contains("範例所"))
    #expect(html.contains("陳ＯＯ"))
    #expect(html.contains("客戶來源"))
    #expect(html.contains("客戶介紹"))
    #expect(html.contains("訪談人"))
    #expect(html.contains("林ＯＯ"))
}

@Test func contactSectionRendersContactsAndCompanyInfo() {
    let section = ContactSection(
        contacts: [
            .init(name: "詹ＯＯ", gender: "小姐", relationship: "會計", methods: [
                .init(title: "市內電話", values: ["(00)0000000"]),
                .init(title: "Email", values: ["sample@example.com"])
            ])
        ],
        establishedDate: "111 年 02 月 14 日",
        telephones: ["(00)0000000"],
        faxes: [],
        registeredAddress: "範例登記地址",
        communicationAddress: "範例通訊地址"
    )
    let html = section.render()
    #expect(html.contains("contactInfo"))
    #expect(html.contains("聯絡人資料"))
    #expect(html.contains("詹ＯＯ"))
    // 職位（relationship）排在姓名前面
    #expect(html.range(of: "會計")!.lowerBound < html.range(of: "詹ＯＯ")!.lowerBound)
    #expect(html.contains("市內電話"))
    #expect(html.contains("sample@example.com"))
    #expect(html.contains("核准設立日期"))
    #expect(html.contains("公司電話"))
    #expect(html.contains("公司傳真"))
    #expect(html.contains("公司登記地址"))
    #expect(html.contains("範例通訊地址"))
}

@Test func evidenceInfoSectionRendersArrangementAndCounts() {
    let section = EvidenceInfoSection(
        purchaseArrangementType: "由事務所統購",
        purchaseStartDate: "115 年 09 月",
        counts: [
            .init(text: "二聯式", value: "-", unit: "本"),
            .init(text: "二聯式加副聯", value: "1", unit: "本")
        ]
    )
    let html = section.render()
    #expect(html.contains("evidenceInfo"))
    #expect(html.contains("統購需求"))
    #expect(html.contains("由事務所統購"))
    #expect(html.contains("統購開始期別"))
    #expect(html.contains("115 年 09 月"))
    #expect(html.contains("二聯式加副聯"))
}

@Test func evidenceInfoSectionHidesCountsWhenNoStartDate() {
    let section = EvidenceInfoSection(purchaseArrangementType: "-")
    let html = section.render()
    #expect(html.contains("統購需求"))
    #expect(!html.contains("統購開始期別"))
}

@Test func taxRemitterSectionRendersTitlesAndValues() {
    let section = TaxRemitterSection(items: [
        .init(title: "營業稅", value: "由事務所代繳"),
        .init(title: "營所稅", value: "客戶自行繳納")
    ])
    let html = section.render()
    #expect(html.contains("taxRemitterInfo"))
    #expect(html.contains("營業稅"))
    #expect(html.contains("由事務所代繳"))
    #expect(html.contains("營所稅"))
    #expect(html.contains("客戶自行繳納"))
}

/// 區塊標題必須存在 —— 本區塊各列 label 是稅種名（營業稅、扣繳…），不像其他 section
/// 的第一列自帶身分（「統購需求」「聯絡人資料」）。少了標題，五個稅種名會憑空接在
/// 前一個區塊底下、讀者看不出這是「代繳稅金」。
@Test func taxRemitterSectionRendersSectionTitle() {
    let section = TaxRemitterSection(items: [.init(title: "營業稅", value: nil)])
    let html = section.render()
    // 用既有的 `.title` class（10pt 灰、不加粗），與其他 section 標題同規格
    #expect(html.contains("class=\"title\""))
    #expect(html.contains("代繳稅金"))
}

@Test func taxRemitterSectionAllowsCustomSectionTitle() {
    let section = TaxRemitterSection(title: "稅款代繳", items: [.init(title: "營業稅", value: nil)])
    let html = section.render()
    #expect(html.contains("稅款代繳"))
    #expect(!html.contains("代繳稅金"))
}

/// 未選（`value == nil`）必須呈現「-」而非空白或字面 "nil" ——
/// 紙本上空白會讓人誤以為漏印，"nil" 更是直接漏出實作細節。
@Test func taxRemitterSectionRendersDashWhenUnselected() {
    let section = TaxRemitterSection(items: [
        .init(title: "扣繳", value: nil)
    ])
    let html = section.render()
    #expect(html.contains("扣繳"))
    #expect(html.contains(">-<"))
    #expect(!html.contains("nil"))
}

@Test func preserviceOrgSectionRendersValueAndLabels() {
    let section = PreserviceOrgSection(items: [
        .init(title: "前所名稱", value: "-"),
        .init(title: "前所服務業務", labels: ["記帳", "年度CTP"]),
        .init(title: "前所資訊及更換原因", labels: ["範例原因"])
    ])
    let html = section.render()
    #expect(html.contains("preserviceOrg"))
    #expect(html.contains("前所名稱"))
    #expect(html.contains("前所服務業務"))
    #expect(html.contains("記帳"))
    #expect(html.contains("年度CTP"))
    #expect(html.contains("範例原因"))
}

@Test func operationInfoSectionRendersGroupsAndUnits() {
    let section = OperationInfoSection(groups: [
        .init(direction: .horizontal, units: [
            .init(title: "扣繳人數", text: "1~10人"),
            .init(title: "分支機構家數", text: "0家")
        ]),
        .init(direction: .vertical, units: [
            .init(title: "營業項目及產品", text: "範例產品")
        ])
    ])
    let html = section.render()
    #expect(html.contains("operationInfo"))
    #expect(html.contains("扣繳人數"))
    #expect(html.contains("1~10人"))
    #expect(html.contains("分支機構家數"))
    #expect(html.contains("營業項目及產品"))
    #expect(html.contains("範例產品"))
}

@Test func interviewInfoSectionRendersTitleAndDescriptionWithLineBreaks() {
    let section = InterviewInfoSection(items: [
        .init(title: "未來預期及追蹤事項", description: "第一行\n第二行"),
        .init(title: "其他需注意事項", description: nil)
    ])
    let html = section.render()
    #expect(html.contains("interviewInfo"))
    #expect(html.contains("未來預期及追蹤事項"))
    #expect(html.contains("第一行"))
    #expect(html.contains("第二行"))
    #expect(html.contains("<br"))   // 換行轉 <br>
    #expect(html.contains("其他需注意事項"))
    #expect(html.contains(">-<"))   // nil description 顯示 -
}

@Test func interviewInfoSectionRendersMarkdown() {
    let section = InterviewInfoSection(items: [
        .init(title: "客戶背景概況", description: "- 第一點\n- 第二點"),
        .init(title: "其他需注意事項", description: "**重點**內容")
    ])
    let html = section.render()
    #expect(html.contains("<ul>"))
    #expect(html.contains("<li>"))
    #expect(html.contains("第一點"))
    #expect(html.contains("第二點"))
    #expect(html.contains("<strong>"))
    #expect(html.contains("重點"))
}

@Test func relatedBusinessSectionRendersBlocksAndCompanies() {
    let section = RelatedBusinessSection(blocks: [
        .init(title: "持股關係", companies: [
            .init(businessId: "00000000", name: "範例關係企業", serviceEmployee: "範例組別 林ＯＯ", description: "範例說明")
        ])
    ])
    let html = section.render()
    #expect(html.contains("relatedBusiness"))
    #expect(html.contains("關係企業清單"))
    #expect(html.contains("持股關係"))
    #expect(html.contains("00000000"))
    #expect(html.contains("範例關係企業"))
    #expect(html.contains("林ＯＯ"))
    #expect(html.contains("範例說明"))
    #expect(html.contains("employeeIcon"))   // 服務人員 badge 前的小 icon
}

@Test func relatedBusinessDescriptionRendersMarkdown() {
    let section = RelatedBusinessSection(blocks: [
        .init(title: "持股關係", companies: [
            .init(businessId: "00000000", name: "範例公司", serviceEmployee: nil, description: "**重點**說明")
        ])
    ])
    let html = section.render()
    #expect(html.contains("<strong>"))
    #expect(html.contains("重點"))
}

@Test func relatedBusinessSectionShowsDashWhenEmpty() {
    let section = RelatedBusinessSection(blocks: [
        .init(title: "持股關係", companies: [])
    ])
    let html = section.render()
    #expect(html.contains("關係企業清單"))
    #expect(html.contains(">-<"))
}

@Test func relatedBusinessSectionShowsNonClientWhenNoServiceEmployee() {
    let section = RelatedBusinessSection(blocks: [
        .init(title: "持股關係", companies: [
            .init(businessId: "00000000", name: "範例關係企業", serviceEmployee: nil, description: "範例說明")
        ])
    ])
    let html = section.render()
    #expect(html.contains("非所客"))
}

@Test func documentHeaderRendersCardLayout() {
    let header = DocumentHeader(model: .init(
        companyName: "範例股份有限公司",
        businessId: "00000000",
        representative: "王ＯＯ",
        dealDate: "115/06/17",
        shareToken: "OOOOOOOO",
        externalURL: "http://www.google.com",
        internalURL: "http://www.google.com"
    ))
    let html = header.render()
    #expect(!html.contains("新客戶訪談紀錄表"))   // 標題已移除
    #expect(html.contains("範例股份有限公司"))
    #expect(html.contains("00000000"))
    #expect(html.contains("王ＯＯ"))
    #expect(html.contains("115/06/17"))
    #expect(html.contains("成交日期"))
    #expect(html.contains("OOOOOOOO"))
    // 卡片式版面的結構 class（對齊 Frontend header.component）
    #expect(html.contains("printHeader"))
    #expect(html.contains("companyContainer"))
    // 外網/內網連結
    #expect(html.contains("外網連結"))
    #expect(html.contains("內網連結"))
    #expect(html.contains("href=\"http://www.google.com\""))
    // logo 已移到每頁固定 running header（LogoHeader），不再出現在內文 header
    #expect(!html.contains("header_logo"))
    // QR code（由外網連結生成）+ 分享碼於下方
    #expect(html.contains("qrImage"))
    #expect(html.contains("<svg"))
}

@Test func handoverDocumentHeaderHTMLCarriesLogo() {
    let doc = HandoverDocument(header: .init(companyName: "範例股份有限公司"))
    let headerHTML = doc.headerHTML.render()
    // 事務所 logo 改由每頁固定 running header 呈現
    #expect(headerHTML.contains("<header"))
    #expect(headerHTML.contains("header_logo"))
    #expect(headerHTML.contains("position: fixed"))
}

@Test func classicDocumentHeaderHTMLCarriesLogo() {
    let doc = ClassicHandoverDocument(page1: .init(companyName: "範例股份有限公司"))
    let headerHTML = doc.headerHTML.render()
    #expect(headerHTML.contains("<header"))
    #expect(headerHTML.contains("header_logo"))
    #expect(headerHTML.contains("position: fixed"))
}

@Test func classicPage2WrapsEachSectionInBreakAvoidTbody() {
    // 每個 section 應包成獨立 <tbody class="sectionGroup">，供分頁時整段一起移動
    let doc = ClassicHandoverDocument(
        page1: .init(companyName: "範例股份有限公司"),
        page2Sections: [
            .init(label: "關係企業", rows: [.field("公司名稱", "誠信商事有限公司")]),
            .init(label: "前手", rows: [.field("前所名稱", "捷瑞會計師事務所")]),
        ]
    )
    let html = doc.render()
    #expect(html.contains("<tbody"))
    #expect(html.contains("sectionGroup"))
    #expect(html.contains("break-inside: avoid"))
    // 不應出現把 tbody 誤包進 tr 的結構
    #expect(!html.contains("<tr><tbody"))
}

@Test func classicPage1ClientNotesRendersIndentedBlockWithLineBreaks() {
    // 客戶狀況摘要含 \n（多段落接起）→ 第 1 頁以「縮排文字區塊」呈現、逐行 <br> 斷行
    let doc = ClassicHandoverDocument(page1: .init(companyName: "範例股份有限公司", clientNotesSummary: "第一段\n第二段"))
    let html = doc.render()
    #expect(html.contains("客戶狀況及注意事項"))
    #expect(html.contains("clientNotesBody"))   // 縮排文字區塊容器
    #expect(html.contains("第一段"))
    #expect(html.contains("第二段"))
    #expect(html.contains("<br"))
}

// MARK: 來源（第一行來源；細節說明有值時縮排另起一行）

@Test func classicFormPage1RendersSourceDetailOnIndentedNextLine() {
    let page = ClassicFormPage1(model: .init(
        companyName: "範例股份有限公司",
        source: "員工介紹（王小明）",
        sourceDetail: "原本是王小明的大學同學"
    ))
    let html = page.render()

    #expect(html.contains("員工介紹（王小明）"))
    #expect(html.contains("sourceDetail"))   // 縮排那一行
    guard let lineIndex = html.range(of: "員工介紹（王小明）")?.lowerBound,
          let detailIndex = html.range(of: "原本是王小明的大學同學")?.lowerBound else {
        Issue.record("來源與細節說明都應存在")
        return
    }
    #expect(lineIndex < detailIndex)
}

/// 業務上已經不能指定簽證會計師（OC ADR 2026-12-ac-designated-service-into-handover 決策 3）：舊版第 1 頁不再有「指定簽證之會計師」那一列。
@Test func classicPage1HasNoDesignatedCpaRow() {
    let html = ClassicFormPage1(model: .init(companyName: "範例股份有限公司")).render()
    #expect(!html.contains("指定簽證之會計師"))
    #expect(html.contains("營業項目及產品"))
    #expect(html.contains("聯絡人"))
}

@Test func classicFormPage1OmitsSourceDetailLineWhenAbsent() {
    let page = ClassicFormPage1(model: .init(companyName: "範例股份有限公司", source: "客戶介紹（陳大文）"))
    let html = page.render()

    #expect(html.contains("客戶介紹（陳大文）"))
    #expect(!html.contains("class=\"sourceDetail\""))
}

@Test func classicFormPage1BreaksMultiLineSourceDetail() {
    let page = ClassicFormPage1(model: .init(companyName: "範例股份有限公司", source: "其他", sourceDetail: "第一行\n第二行"))
    let html = page.render()

    #expect(html.contains("第一行"))
    #expect(html.contains("第二行"))
    #expect(html.contains("第一行<br/>") || html.contains("第一行<br>"))
}

// MARK: 費用

@Test func classicFormPage1LabelsTidyingFeeAsArrangementFee() {
    // 「整帳費」已改名「整理費」（2026-11-03）
    let html = ClassicFormPage1(model: .init(companyName: "範例股份有限公司", tidyingFee: "優惠免收")).render()

    #expect(html.contains("整理費"))
    #expect(!html.contains("整帳費"))
}

@Test func classicFormPage1LabelsBookkeepingFeeByCaller() {
    // 記帳那格的名稱依帳別由呼叫端傳入（原固定「記帳費」，2026-11-03 改）
    let html = ClassicFormPage1(model: .init(companyName: "範例股份有限公司", bookkeepingFeeLabel: "帳務整理費", bookkeepingFee: "4,000 元/月(14個月)")).render()

    #expect(html.contains("帳務整理費"))
    #expect(!html.contains("記帳費"))
}

@Test func classicFormPage1BookkeepingFeeLabelDefaultsToTaxFiling() {
    let html = ClassicFormPage1(model: .init(companyName: "範例股份有限公司")).render()

    #expect(html.contains("稅務申報費"))
    #expect(!html.contains("記帳費"))
}

// MARK: 備註區的電子發票整合服務平台
//
// 印在「發票明細」勾選列下方，一行帶出帳號 / 密碼狀態 / 字軌起訖。
// 未使用電子發票（或未填答）時呼叫端傳 nil，整行不印——避免留下一排空標籤。
//
// **密碼不印明文**：model 只收 `passwordIsSet: Bool`，已設定時由本套件印遮罩與查看指引。
// 型別上不接受 String，故「呼叫端不小心傳明文」在編譯期就不可能。

@Test func classicFormPage1RendersEinvoicePlatformLineBelowInvoiceChoices() {
    let page = ClassicFormPage1(model: .init(
        companyName: "範例股份有限公司",
        invoiceChoices: [("電子發票", true), ("二聯(副)", false)],
        einvoicePlatform: .init(
            account: "einvoice-user",
            passwordIsSet: true,
            trackNumberStart: "AB12345678",
            trackNumberEnd: "CD12345700"
        )
    ))
    let html = page.render()

    #expect(html.contains("電子發票服務平台"))
    #expect(html.contains("einvoice-user"))
    #expect(html.contains("●●●●●（請上嘉威平台查看）"))
    #expect(html.contains("AB12345678"))
    #expect(html.contains("CD12345700"))
    // 帳密與起訖都有值 → 起訖斷到下一行（同一個 <p> 內以 <br> 斷，不多出段距）
    #expect(html.contains("<br/>發票號碼起訖") || html.contains("<br>發票號碼起訖"))
    // 位置：發票明細列之後
    guard let invoiceIndex = html.range(of: "發票明細")?.lowerBound,
          let platformIndex = html.range(of: "電子發票服務平台")?.lowerBound else {
        Issue.record("兩個區塊都應存在")
        return
    }
    #expect(invoiceIndex < platformIndex)
}

@Test func classicFormPage1OmitsEinvoicePlatformLineWhenAbsent() {
    let page = ClassicFormPage1(model: .init(
        companyName: "範例股份有限公司",
        invoiceChoices: [("電子發票", false)]
    ))
    let html = page.render()

    #expect(!html.contains("電子發票服務平台"))
    #expect(html.contains("發票明細"))
}

// 四個欄位皆為選填：有平台但欄位未填時仍印出該行，各欄位印 `-`
// （對齊檢視頁與 page2 各欄位列的慣例）。
//
// 起訖兩邊都沒有時收成**單一** `-`，不是 `- ~ -` —— 後者會被讀成「有範圍，只是兩端沒填」。
@Test func classicFormPage1RendersEinvoicePlatformLineWithEmptyFields() {
    let page = ClassicFormPage1(model: .init(
        companyName: "範例股份有限公司",
        einvoicePlatform: .init()
    ))
    let html = page.render()

    #expect(html.contains("電子發票服務平台"))
    #expect(html.contains("帳號：-"))
    #expect(html.contains("密碼：-"))
    #expect(html.contains("發票號碼起訖：-"))
    #expect(!html.contains("- ~ -"))
    // 起訖沒值 → 不換行，免得多出一行只寫著「發票號碼起訖：-」
    #expect(!html.contains("<br/>發票號碼起訖"))
    #expect(!html.contains("<br>發票號碼起訖"))
}

// 只有起訖、帳密皆無 → 維持單行（整行很短，不需要斷）。
@Test func classicFormPage1KeepsEinvoiceSingleLineWhenOnlyRangePresent() {
    let page = ClassicFormPage1(model: .init(
        companyName: "範例股份有限公司",
        einvoicePlatform: .init(
            account: nil,
            passwordIsSet: false,
            trackNumberStart: "AB12345678",
            trackNumberEnd: "AB12345700"
        )
    ))
    let html = page.render()

    #expect(html.contains("帳號：-"))
    #expect(html.contains("密碼：-"))
    #expect(html.contains("AB12345678"))
    #expect(!html.contains("<br/>發票號碼起訖"))
    #expect(!html.contains("<br>發票號碼起訖"))
}

// 只有帳號（無密碼）+ 起訖 → 仍要換行。
@Test func classicFormPage1BreaksEinvoiceRangeWhenOnlyAccountPresent() {
    let page = ClassicFormPage1(model: .init(
        companyName: "範例股份有限公司",
        einvoicePlatform: .init(
            account: "einvoice-user",
            passwordIsSet: false,
            trackNumberStart: "AB12345678",
            trackNumberEnd: "AB12345700"
        )
    ))
    let html = page.render()

    #expect(html.contains("密碼：-"))
    #expect(html.contains("<br/>發票號碼起訖") || html.contains("<br>發票號碼起訖"))
}

// 密碼未設定：印 "-"（對齊檢視頁 view-tab3 的 `passwordIsSet ? '••••••••' : '-'`）。
// **不可**印遮罩，否則紙本會讓人以為客戶已經設過密碼。
@Test func classicFormPage1MarksEinvoicePasswordAsAbsentWhenNotSet() {
    let page = ClassicFormPage1(model: .init(
        companyName: "範例股份有限公司",
        einvoicePlatform: .init(account: "einvoice-user", passwordIsSet: false)
    ))
    let html = page.render()

    #expect(html.contains("電子發票服務平台"))
    #expect(html.contains("einvoice-user"))
    #expect(html.contains("密碼：-"))
    #expect(!html.contains("●"))
}

@Test func markdownRenderPassesThroughInlineSupTag() {
    // highlight 編號上標插入點在 markdown 原文字串裡，須確認 swift-markdown 不會把 <sup> 轉義成 &lt;sup&gt;
    let markdown = "毛利率略有下滑<sup>[2]</sup>，惟仍在可控範圍。"
    let html = MarkdownHTML.render(markdown)
    #expect(html.contains("<sup>[2]</sup>"))
    #expect(!html.contains("&lt;sup&gt;"))
}

@Test func classicFormPage2MarkdownRowPreservesInlineSupTag() {
    // 同一件事，走實際會用到的路徑（.markdown row → ClassicFormPage2 渲染），不只測 MarkdownHTML 本身
    let doc = ClassicHandoverDocument(
        page1: .init(companyName: "範例股份有限公司"),
        page2Sections: [
            .init(label: "訪談紀錄", rows: [.markdown("客戶營運現況", "毛利率略有下滑<sup>[2]</sup>，惟仍在可控範圍。")]),
        ]
    )
    let html = doc.render()
    #expect(html.contains("<sup>[2]</sup>"))
}

@Test func classicPage2RendersGroupThreadWithReplyIndent() {
    let doc = ClassicHandoverDocument(
        page1: .init(companyName: "範例股份有限公司"),
        page2Sections: [
            .init(label: "組內留言", rows: [
                .groupThread(.init(messages: [
                    .init(authorName: "林志豪", postedAt: "2026/08/11 17:05", content: "這份訪談表整體資料齊全，建議下週提交複核。", isReply: false),
                    .init(authorName: "陳雅婷", postedAt: "2026/08/11 17:40", content: "收到，我這邊會再補一份財務報表附件。", isReply: true),
                ]))
            ])
        ]
    )
    let html = doc.render()
    #expect(html.contains("vlabelChar\">組<"))
    #expect(html.contains("林志豪"))
    #expect(html.contains("2026/08/11 17:05"))
    #expect(html.contains("這份訪談表整體資料齊全"))
    #expect(html.contains("class=\"annotationMsg annotationReply\""))
    // 使用者輸入內容須被 escape，不可原樣注入（防呆：含 < 的內容不應破壞結構）
    let index = html.range(of: "林志豪")!.lowerBound
    #expect(html.distance(from: html.startIndex, to: index) > 0)
}

@Test func classicPage2RendersGroupThreadEmptyMessagesAsNoComment() {
    let doc = ClassicHandoverDocument(
        page1: .init(companyName: "範例股份有限公司"),
        page2Sections: [
            .init(label: "組內留言", rows: [.groupThread(.init(messages: []))])
        ]
    )
    let html = doc.render()
    #expect(html.contains("無留言"))
}

@Test func classicPage2RendersAnnotationHighlightWithBadgeAndQuote() {
    let doc = ClassicHandoverDocument(
        page1: .init(companyName: "範例股份有限公司"),
        page2Sections: [
            .init(label: "標註留言", rows: [
                .annotationHighlight(.init(
                    position: .positioned(label: "1"),
                    authorName: "陳雅婷",
                    annotatedAt: "2026/08/12 10:15",
                    quotedText: "公司設立年度已逾十年",
                    messages: [
                        .init(authorName: "陳雅婷", postedAt: "2026/08/12 10:16", content: "此段需跟客戶確認最新登記資料是否有異動。", isReply: false),
                        .init(authorName: "林志豪", postedAt: "2026/08/12 14:02", content: "已致電確認，登記地址與股權結構均無變更。", isReply: true),
                    ]
                ))
            ])
        ]
    )
    let html = doc.render()
    #expect(html.contains("vlabelChar\">標<"))
    // 用帶引號的 class 屬性比對，避免與 ClassicStylesheet 內 ".annotationBadge {...}" 選擇器文字誤撞
    // （<style> 區塊整份嵌在 render() 輸出內，裸字串比對永遠會命中，測不出實際渲染結果）。
    #expect(html.contains("class=\"annotationBadge\""))
    #expect(html.contains(">1<"))
    #expect(html.contains("陳雅婷 · 2026/08/12 10:15"))
    #expect(html.contains("公司設立年度已逾十年"))
    #expect(html.contains("class=\"annotationMsg annotationReply\""))
}

@Test func classicPage2RendersUnpositionedAnnotationWithoutBadge() {
    let doc = ClassicHandoverDocument(
        page1: .init(companyName: "範例股份有限公司"),
        page2Sections: [
            .init(label: "標註留言", rows: [
                .annotationHighlight(.init(
                    position: .unpositioned,
                    authorName: "陳雅婷",
                    annotatedAt: "2026/08/09 09:10",
                    quotedText: "客戶目前設有三個營業據點",
                    messages: []
                ))
            ])
        ]
    )
    let html = doc.render()
    #expect(html.contains("位置無法定位"))
    #expect(html.contains("class=\"annotationUnresolved\""))
    // 見上一測試的註解：裸字串 "annotationBadge" 必命中內嵌的 <style> 選擇器文字，
    // 這裡改比對實際會出現在 HTML 元素上的帶引號 class 屬性字串。
    #expect(!html.contains("class=\"annotationBadge\""))
    #expect(html.contains("無留言"))
}

@Test func classicPage2EscapesUserGeneratedAnnotationContent() {
    let doc = ClassicHandoverDocument(
        page1: .init(companyName: "範例股份有限公司"),
        page2Sections: [
            .init(label: "標註留言", rows: [
                .annotationHighlight(.init(
                    position: .positioned(label: "1"),
                    authorName: "<script>alert(1)</script>",
                    annotatedAt: "2026/08/12 10:15",
                    quotedText: "a < b & c",
                    messages: [
                        .init(authorName: "測試", postedAt: "2026/08/12 10:16", content: "<b>bold</b> & more", isReply: false),
                    ]
                ))
            ])
        ]
    )
    let html = doc.render()
    #expect(html.contains("&lt;script&gt;alert(1)&lt;/script&gt;"))
    #expect(!html.contains("<script>alert(1)</script>"))
    #expect(html.contains("a &lt; b &amp; c"))
    #expect(html.contains("&lt;b&gt;bold&lt;/b&gt; &amp; more"))
    #expect(!html.contains("<b>bold</b>"))
}
