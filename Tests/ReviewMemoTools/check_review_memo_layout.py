"""
審核單 PDF 的版面檢查（ReviewMemoPDFTests 呼叫；需要 pymupdf，跟 weasyprint 同一個 PYTHON_PATH）。

只看頁數與字級抓不到「字壓到格線」（2026-12-23 樣張「99,000（合報）」擠進財簽格），所以逐字檢查：
1. 壓線：任何字的 bbox 被垂直格線穿過。格線＝寬度 < 1.6pt 的直線（筆畫線或細長矩形）。
2. 疊字：同一個 baseline 上左右相鄰的兩個字，水平重疊超過 1pt。
（檢查法同 PM-main 檢查樣張用的那一套。）

用法：python check_review_memo_layout.py <pdf>，結果以 JSON 印在 stdout。
"""
import json
import sys

import fitz  # pymupdf

LINE_MAX_WIDTH = 1.6   # pt：比這細的直線才算格線
OVERLAP_LIMIT = 1.0    # pt
EDGE_TOLERANCE = 0.3   # pt：格線剛好貼著字框邊緣不算穿過
CORE_RATIO = 0.25      # 字框上下各扣 1/4：bbox 含字型的上伸／下伸空間，會碰到相鄰列格線的端點（誤判）


def vertical_lines(page):
    lines = []
    for drawing in page.get_drawings():
        stroke_width = drawing.get("width") or 0
        for item in drawing["items"]:
            kind = item[0]
            if kind == "l":
                p1, p2 = item[1], item[2]
                if abs(p1.x - p2.x) < 0.5 and abs(p1.y - p2.y) > 1 and stroke_width < LINE_MAX_WIDTH:
                    lines.append((p1.x, min(p1.y, p2.y), max(p1.y, p2.y)))
            elif kind == "re":
                rect = item[1]
                if rect.width < LINE_MAX_WIDTH and rect.height > rect.width * 2:
                    lines.append(((rect.x0 + rect.x1) / 2, rect.y0, rect.y1))
    return lines


def characters(page):
    chars = []
    for block in page.get_text("rawdict")["blocks"]:
        for line in block.get("lines", []):
            for span in line["spans"]:
                for char in span["chars"]:
                    if char["c"].strip():
                        chars.append({"c": char["c"], "bbox": char["bbox"], "y": round(char["origin"][1], 1), "size": span["size"]})
    return chars


def check(path):
    document = fitz.open(path)
    result = {"pages": [], "crossings": [], "overlaps": [], "minFontSize": None}
    sizes = []
    for number, page in enumerate(document, start=1):
        result["pages"].append({"width": round(page.rect.width, 1), "height": round(page.rect.height, 1), "text": page.get_text()})
        lines = vertical_lines(page)
        chars = characters(page)
        sizes += [char["size"] for char in chars]
        for char in chars:
            x0, y0, x1, y1 = char["bbox"]
            core = (y1 - y0) * CORE_RATIO
            y0, y1 = y0 + core, y1 - core
            for x, top, bottom in lines:
                if x0 + EDGE_TOLERANCE < x < x1 - EDGE_TOLERANCE and min(y1, bottom) - max(y0, top) > 0.5:
                    result["crossings"].append({"page": number, "char": char["c"], "x": round(x, 1), "y": round(y0, 1)})
                    break
        by_baseline = {}
        for char in chars:
            by_baseline.setdefault(char["y"], []).append(char)
        for baseline, row in by_baseline.items():
            row.sort(key=lambda char: char["bbox"][0])
            for left, right in zip(row, row[1:]):
                overlap = left["bbox"][2] - right["bbox"][0]
                if overlap > OVERLAP_LIMIT:
                    result["overlaps"].append({"page": number, "chars": left["c"] + right["c"], "overlap": round(overlap, 2), "y": baseline})
    result["minFontSize"] = round(min(sizes), 2) if sizes else None
    return result


if __name__ == "__main__":
    print(json.dumps(check(sys.argv[1]), ensure_ascii=False))
