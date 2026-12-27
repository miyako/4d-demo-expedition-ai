#!/usr/bin/env python3
"""Authors the print forms that render the documents: A4, 523 points wide, one form per block type.
PdfRenderer places them in order and writes the PDF with native 4D printing. Run after editing this file."""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent / "Project/Sources/Forms"
FONT = "Avenir Next"
INK = "#1C2737"
MUTED = "#5B6573"
RULE = "#D5D0C5"
SOFT = "#EFEBE3"
ACCENT = "#1F6F78"
W = 523
COLS6 = [150, 84, 84, 70, 70, 65]   # sum 523
COLS3 = [140, 80, 303]              # sum 523


def text(name, x, y, w, h, src, size=9, bold=False, color=INK, align="left", multi=False):
    o = dict(type="input", left=x, top=y, width=w, height=h, dataSource=f"Form.{src}", dataSourceTypeHint="text",
             enterable=False, focusable=False, borderStyle="none", fill="transparent", hideFocusRing=True,
             fontFamily=FONT, fontSize=size, stroke=color, textAlign=align, multiline="yes" if multi else "no")
    if multi:
        o.update(wordwrap="normal", scrollbarVertical="hidden")
    if bold:
        o["fontWeight"] = "bold"
    o["name"] = name
    return name, o


def rule(name, y, fill=RULE, h=1):
    return name, dict(type="rectangle", left=0, top=y, width=W, height=h, fill=fill, stroke="transparent")


def page(objects):
    return {"objects": dict(objects)}


def form(name, height, objects):
    doc = {"$4d": {"version": "1", "kind": "form"}, "windowSizingX": "fixed", "windowSizingY": "fixed",
           "rightMargin": 0, "bottomMargin": 0, "destination": "detailPrinter", "width": W, "height": height,
           "markerHeader": 0, "markerBody": height, "pages": [{"objects": {}}, page(objects)]}
    folder = ROOT / name
    folder.mkdir(parents=True, exist_ok=True)
    (folder / "form.4DForm").write_text(json.dumps(doc, indent="\t", ensure_ascii=False) + "\n")


def table_row(prefix, widths, height, bold=False, color=INK, size=8, rule_fill=SOFT, top_rule=False):
    objects = {}
    x = 0
    for i, w in enumerate(widths):
        n, o = text(f"c{i}", x + 4, 2, w - 8, height - 4, f"c{i}", size=size, bold=bold, color=color)
        objects[n] = o
        x += w
    if top_rule:
        n, o = rule("top", 0, fill=ACCENT, h=1)
        objects[n] = o
    n, o = rule("rule", height - 1, fill=rule_fill)
    objects[n] = o
    return objects


def build():
    # ---- frame of the document
    objects = {}
    for n, o in [text("title", 0, 14, W, 34, "title", size=22, bold=True),
                 text("subtitle", 0, 50, W, 16, "subtitle", size=10, color=MUTED),
                 text("party", 0, 70, 300, 16, "party", size=10, bold=True),
                 text("number", 300, 70, 223, 16, "number", size=9, color=MUTED, align="right"),
                 text("issued", 0, 88, W, 14, "issued", size=8, color=MUTED),
                 rule("accent", 110, fill=ACCENT, h=2)]:
        objects[n] = o
    form("Doc_First", 150, objects)

    objects = {}
    for n, o in [text("title", 0, 6, 380, 14, "title", size=8, color=MUTED),
                 text("number", 380, 6, 143, 14, "number", size=8, color=MUTED, align="right"),
                 rule("rule", 26)]:
        objects[n] = o
    form("Doc_Next", 36, objects)

    objects = {}
    for n, o in [rule("rule", 2),
                 text("left", 0, 8, 400, 12, "left", size=7, color=MUTED),
                 text("right", 400, 8, W - 400, 12, "right", size=7, color=MUTED, align="right")]:
        objects[n] = o
    form("Doc_Foot", 24, objects)

    form("Doc_Space", 10, {})

    # ---- blocks
    objects = {}
    for n, o in [text("text", 0, 12, W, 18, "text", size=13, bold=True, color=ACCENT), rule("rule", 30)]:
        objects[n] = o
    form("Doc_H", 32, objects)

    objects = {}
    n, o = text("text", 0, 2, W, 26, "text", size=9, multi=True)
    objects[n] = o
    form("Doc_P2", 28, objects)

    objects = {}
    n, o = text("text", 0, 2, W, 50, "text", size=9, multi=True)
    objects[n] = o
    form("Doc_P4", 52, objects)

    objects = {}
    for n, o in [text("label", 0, 2, 190, 13, "label", size=8.5, color=MUTED),
                 text("value", 190, 2, W - 190, 13, "value", size=8.5, bold=True)]:
        objects[n] = o
    form("Doc_KV", 17, objects)

    form("Doc_Head", 21, table_row("h", COLS6, 21, bold=True, color=MUTED, size=7.5, rule_fill=RULE))
    form("Doc_Row", 17, table_row("r", COLS6, 17))
    form("Doc_Total", 20, table_row("t", COLS6, 20, bold=True, size=8.5, rule_fill=SOFT, top_rule=True))
    form("Doc_Head3", 21, table_row("h", COLS3, 21, bold=True, color=MUTED, size=7.5, rule_fill=RULE))
    form("Doc_Row3", 17, table_row("r", COLS3, 17))

    # key figures: four boxes
    objects = {}
    box = 124
    for i in range(4):
        x = i * 133
        n, o = rule(f"box{i}", 0, fill="#FFFFFF")
        o.update(type="rectangle", left=x, top=0, width=box, height=62, stroke=RULE, fill="#FFFFFF")
        objects[n] = o
        n, o = text(f"l{i}", x + 8, 8, box - 16, 14, f"l{i}", size=7.5, color=MUTED)
        objects[n] = o
        n, o = text(f"v{i}", x + 8, 24, box - 16, 30, f"v{i}", size=17, bold=True, color=ACCENT)
        objects[n] = o
    form("Doc_KPI", 62, objects)




# ---------------------------------------------------------------- the main window
# One window with a sidebar and five panels. Each panel is a set of objects whose names start with p_<panel>_;
# the controller shows one panel at a time. Behaviour lives in cs.MainController; the form method only forwards events.
WIN_W, WIN_H = 1120, 740
SIDE = "#1F3B3F"
PAPER = "#F4F1EA"
CARD = "#FFFFFF"
NAV_INK = "#E9F1EF"


def s_text(name, x, y, w, h, value, size=11, bold=False, color=None, align="left"):
    o = dict(type="text", left=x, top=y, width=w, height=h, text=value, fontFamily=FONT, fontSize=size, stroke=color or INK, textAlign=align)
    if bold:
        o["fontWeight"] = "bold"
    return name, o


def s_value(name, x, y, w, h, src, size=11, bold=False, color=None, align="left", multi=False):
    o = dict(type="input", left=x, top=y, width=w, height=h, dataSource=f"Form.{src}", dataSourceTypeHint="text", enterable=False,
             focusable=False, borderStyle="none", fill="transparent", hideFocusRing=True, fontFamily=FONT, fontSize=size,
             stroke=color or INK, textAlign=align, multiline="yes" if multi else "no")
    if multi:
        o["scrollbarVertical"] = "automatic"
    if bold:
        o["fontWeight"] = "bold"
    return name, o


def s_field(name, x, y, w, h, src):
    return name, dict(type="input", left=x, top=y, width=w, height=h, dataSource=f"Form.{src}", dataSourceTypeHint="text",
                      enterable=True, borderStyle="solid", fill=CARD, stroke=INK, fontFamily=FONT, fontSize=12, multiline="no")


def s_button(name, x, y, w, label, h=28):
    return name, dict(type="button", left=x, top=y, width=w, height=h, text=label, events=["onClick"], fontFamily=FONT, fontSize=12)


def s_rect(name, x, y, w, h, fill=None, stroke=None):
    return name, dict(type="rectangle", left=x, top=y, width=w, height=h, fill=fill or CARD, stroke=stroke or RULE, borderRadius=6)


def s_list(name, x, y, w, h, cols):
    """cols: (title, key, width). Rows are collections in Form.<name>Rows; the selection is Form.<name>Item."""
    assert sum(c[2] for c in cols) <= w - 14, (name, sum(c[2] for c in cols), w)
    columns = []
    for i, (title, key, width) in enumerate(cols):
        columns.append(dict(name=f"{name}_c{i}", dataSource=f"This.{key}", width=width, minWidth=24, truncateMode="withEllipsis",
                            enterable=False, verticalAlign="middle", horizontalPadding=5,
                            header=dict(name=f"{name}_h{i}", text=title, horizontalPadding=5, textAlign="left")))
    return name, dict(type="listbox", left=x, top=y, width=w, height=h, listboxType="collection", dataSource=f"Form.{name}Rows",
                      currentItemSource=f"Form.{name}Item", columns=columns, selectionMode="single", rowHeight="24px", headerHeight="24px",
                      resizingMode="legacy", scrollbarHorizontal="hidden", scrollbarVertical="automatic", borderStyle="none",
                      fontFamily=FONT, fontSize=12, horizontalLineStroke=RULE, verticalLineStroke="transparent", fill=CARD, stroke=INK,
                      events=["onSelectionChange", "onDoubleClick", "onClick"])


PALETTES = {
    "Main": dict(PAPER="#F4F1EA", CARD="#FFFFFF", INK="#1C2737", MUTED="#5B6573", RULE="#D5D0C5", SIDE="#1F3B3F", ACCENT="#1F6F78"),
    "MainDark": dict(PAPER="#151A19", CARD="#1E2524", INK="#E8EFED", MUTED="#98A9A5", RULE="#34403E", SIDE="#0D1110", ACCENT="#59C39B"),
}


def build_main(form_name="Main"):
    global PAPER, CARD, INK, MUTED, RULE, SIDE, ACCENT
    PAPER, CARD, INK, MUTED, RULE, SIDE, ACCENT = (PALETTES[form_name][k] for k in ("PAPER", "CARD", "INK", "MUTED", "RULE", "SIDE", "ACCENT"))
    o = {}
    def put(pair):
        o[pair[0]] = pair[1]
    # frame and sidebar
    put(s_rect("bg", 0, 0, WIN_W, WIN_H, fill=PAPER, stroke="transparent"))
    put(s_rect("side", 0, 0, 220, WIN_H, fill=SIDE, stroke="transparent"))
    put(s_text("brand", 22, 26, 190, 28, "Expedition", size=19, bold=True, color="#FFFFFF"))
    put(s_text("brandsub", 22, 54, 190, 18, "Operations desk", size=11, color="#A9C7C7"))
    navs = [("nav_dash", "Dashboard"), ("nav_trips", "Trips"), ("nav_search", "Search"), ("nav_stock", "Equipment"), ("nav_docs", "Documents"), ("nav_tour", "Guided tour"), ("nav_analysis", "Analysis")]
    for i, (n, label) in enumerate(navs):
        put(s_button(n, 16, 100 + i * 36, 188, label))
    put(s_text("foot", 22, 690, 190, 34, "Fictional demonstration data. Demonstration as of 15 December 2026.", size=9, color="#A9C7C7"))
    put(s_value("message", 240, 706, 840, 20, "message", size=11, color=MUTED))

    # dashboard
    put(s_text("p_dash_title", 240, 22, 840, 34, "Dashboard", size=22, bold=True))
    for i in range(4):
        x = 240 + i * 210
        put(s_rect(f"p_dash_box{i}", x, 70, 196, 88))
        put(s_value(f"p_dash_lab{i}", x + 12, 80, 176, 16, f"lab{i}", size=10, color=MUTED))
        put(s_value(f"p_dash_kpi{i}", x + 12, 100, 176, 42, f"kpi{i}", size=24, bold=True, color=ACCENT))
    put(s_list("p_dash_departures", 240, 176, 840, 250, [("Trip", "number", 96), ("Name", "name", 220), ("Dates", "dates", 170), ("Status", "status", 110), ("Sold", "sold", 100), ("Left", "left", 90)]))
    put(s_list("p_dash_alerts", 240, 446, 840, 240, [("Kind", "kind", 150), ("What needs attention", "detail", 650)]))

    # trips
    put(s_text("p_trips_title", 240, 22, 840, 34, "Trips", size=22, bold=True))
    put(s_list("p_trips_list", 240, 64, 840, 200, [("Number", "number", 96), ("Name", "name", 220), ("Destination", "destination", 140), ("Dates", "dates", 180), ("Status", "status", 100), ("Sold", "sold", 80)]))
    actions1 = [("p_trips_open", "Open sales", 240, 110), ("p_trips_confirm", "Confirm", 358, 100), ("p_trips_start", "Start trip", 466, 100),
                ("p_trips_complete", "Complete", 574, 100), ("p_trips_cancel", "Cancel trip", 682, 110)]
    actions2 = [("p_trips_book", "Book traveller", 240, 130), ("p_trips_pay", "Record payment", 378, 140), ("p_trips_risk", "Issue risk briefing", 526, 170),
                ("p_trips_dossier", "Dossier", 704, 90), ("p_trips_statement", "Statement", 802, 96)]
    for n, label, x, w in actions1:
        put(s_button(n, x, 272, w, label))
    for n, label, x, w in actions2:
        put(s_button(n, x, 306, w, label))
    put(s_rect("p_trips_detail_box", 240, 344, 400, 376))
    put(s_value("p_trips_detail", 252, 354, 376, 356, "tripDetail", size=11, multi=True))
    put(s_list("p_trips_bookings", 656, 344, 424, 376, [("Booking", "number", 110), ("Traveller", "traveller", 140), ("Status", "status", 80), ("Balance", "balance", 80)]))

    # search
    put(s_text("p_search_title", 240, 22, 840, 34, "Search", size=22, bold=True))
    fields = [("p_search_text_l", "Text", 240, 66, 200, "p_search_text", "q"), ("p_search_type_l", "Type", 452, 66, 150, "p_search_type", "type"),
              ("p_search_status_l", "Status", 614, 66, 110, "p_search_status", "status"), ("p_search_from_l", "From (2027-01-31)", 736, 66, 150, "p_search_from", "from")]
    for ln, label, x, ly, w, fn, src in fields:
        put(s_text(ln, x, ly, w, 16, label, size=10, color=MUTED))
        put(s_field(fn, x, ly + 18, w - 8, 26, src))
    put(s_text("p_search_to_l", 240, 110, 150, 16, "To (ISO date)", size=10, color=MUTED))
    put(s_field("p_search_to", 240, 128, 192, 26, "to"))
    put(s_text("p_search_min_l", 448, 110, 150, 16, "Amount from", size=10, color=MUTED))
    put(s_field("p_search_min", 448, 128, 150, 26, "min"))
    put(s_text("p_search_max_l", 614, 110, 150, 16, "Amount to", size=10, color=MUTED))
    put(s_field("p_search_max", 614, 128, 150, 26, "max"))
    put(s_button("p_search_go", 780, 128, 100, "Search"))
    put(s_button("p_search_export", 888, 128, 120, "Export CSV"))
    put(s_list("p_search_results", 240, 170, 840, 516, [("Type", "type", 100), ("Label", "label", 240), ("Detail", "detail", 290), ("Status", "status", 100), ("Date", "date", 96)]))

    # equipment
    put(s_text("p_stock_title", 240, 22, 840, 34, "Equipment", size=22, bold=True))
    put(s_list("p_stock_list", 240, 64, 840, 480, [("Code", "code", 100), ("Name", "name", 300), ("Category", "category", 140), ("In stock", "stock", 100), ("Reorder at", "reorder", 100), ("Status", "status", 80)]))
    put(s_button("p_stock_receive", 240, 560, 150, "Receive delivery"))
    put(s_button("p_stock_issue", 402, 560, 150, "Issue to trip"))
    put(s_button("p_stock_return", 564, 560, 150, "Return from trip"))

    # documents
    put(s_text("p_docs_title", 240, 22, 840, 34, "Documents", size=22, bold=True))
    put(s_list("p_docs_list", 240, 64, 840, 480, [("Number", "number", 110), ("Kind", "kind", 100), ("Title", "title", 180), ("Trip", "trip", 110), ("Version", "version", 70), ("Issued", "issued", 120), ("Status", "status", 100)]))
    put(s_button("p_docs_show", 240, 560, 170, "Show PDF on disk"))
    put(s_button("p_docs_reprint", 422, 560, 150, "Reprint"))

    # analysis
    put(s_text("p_analysis_title", 240, 22, 840, 34, "Analysis", size=22, bold=True))
    put(s_text("p_analysis_dest_t", 240, 60, 840, 18, "By destination: sold places, fill of the departures, and revenue of confirmed places", size=11, color=MUTED))
    put(s_list("p_analysis_dest", 240, 82, 840, 200, [("Destination", "destination", 200), ("Departures", "departures", 120), ("Travellers", "travellers", 120), ("Fill", "fill", 120), ("Revenue", "revenue", 240)]))
    put(s_text("p_analysis_month_t", 240, 296, 840, 18, "By month of departure: travellers on the departures that start in the month (one block per two travellers)", size=11, color=MUTED))
    put(s_list("p_analysis_month", 240, 318, 840, 378, [("Month", "month", 160), ("Departures", "departures", 120), ("Travellers", "travellers", 120), ("Bar", "bar", 420)]))

    # guided tour
    put(s_text("p_tour_title", 240, 22, 840, 34, "Guided tour", size=22, bold=True))
    put(s_value("p_tour_pos", 240, 62, 840, 18, "tourPos", size=11, color=MUTED))
    put(s_value("p_tour_step", 240, 90, 840, 40, "tourTitle", size=20, bold=True, color=ACCENT))
    put(s_rect("p_tour_box", 240, 140, 840, 180))
    put(s_value("p_tour_text", 256, 154, 808, 152, "tourText", size=14, multi=True))
    put(s_button("p_tour_prev", 240, 334, 120, "Previous"))
    put(s_button("p_tour_do", 372, 334, 200, "Do this step"))
    put(s_button("p_tour_next", 584, 334, 120, "Next"))
    put(s_rect("p_tour_result_box", 240, 380, 840, 300))
    put(s_value("p_tour_result", 256, 394, 808, 272, "tourResult", size=13, multi=True))

    pages = [{"objects": o}]
    doc = {"$4d": {"version": "1", "kind": "form"}, "windowSizingX": "fixed", "windowSizingY": "fixed", "width": WIN_W, "height": WIN_H,
           "rightMargin": 0, "bottomMargin": 0, "destination": "detailScreen", "windowTitle": "Expedition", "method": "method.4dm",
           "events": ["onLoad", "onUnload", "onClick", "onDoubleClick", "onSelectionChange"], "menuBar": "Menu Bar #1", "pages": pages}
    folder = ROOT / form_name
    folder.mkdir(parents=True, exist_ok=True)
    (folder / "form.4DForm").write_text(json.dumps(doc, indent="\t", ensure_ascii=False) + "\n")
    (folder / "method.4dm").write_text("// Behaviour lives in cs.MainController; this method only forwards events.\n"
                                       "If (FORM Event.code=On Load)\n\tForm.ctl:=cs.MainController.new()\nEnd if\nForm.ctl.handle(FORM Event)\n")
    print(form_name, "window:", len(o), "objects")


if __name__ == "__main__":
    build()
    build_main("Main")
    build_main("MainDark")
    print("print forms:", ", ".join(sorted(p.name for p in ROOT.glob("Doc_*"))))
