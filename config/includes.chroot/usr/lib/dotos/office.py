# Shared work of the Dotos office apps (Writer, Sheets, Slides, PDF): reading and writing
# Word, Excel and PDF files, so the QML side only deals with text, cells and pictures.
import hashlib
import html
import json
import os
import re
import subprocess

import dotapp
from PyQt6.QtCore import QMarginsF, QSizeF, QUrl, pyqtSlot
from PyQt6.QtGui import QImage, QPageLayout, QPageSize, QPainter, QPdfWriter, QTextDocument


def _q(path):
    return path[7:] if path.startswith("file://") else path


class OfficeSys(dotapp.Sys):
    # ---- Writer: documents as HTML inside, .docx / .odt / .txt / .html outside ----
    @pyqtSlot(str, result=str)
    def openDoc(self, path):
        path = _q(path)
        ext = os.path.splitext(path)[1].lower()
        try:
            if ext == ".docx":
                return self._docx_to_html(path)
            if ext in (".odt", ".doc", ".rtf"):
                return self._convert_to_html(path)
            text = open(path, encoding="utf-8", errors="replace").read()
            if ext in (".html", ".htm"):
                return text
            return "<p>" + "</p><p>".join(html.escape(l) for l in text.split("\n")) + "</p>"
        except Exception as e:
            return "<p>Couldn’t open this file: %s</p>" % html.escape(str(e))

    def _convert_to_html(self, path):
        # LibreOffice is not on Dotos; pandoc reads .odt when it is installed
        r = subprocess.run(["pandoc", "-t", "html", path], capture_output=True, text=True, timeout=30) if self._has("pandoc") else None
        if r and r.returncode == 0:
            return r.stdout
        return "<p>This kind of file can’t be opened yet. Save it as .docx and try again.</p>"

    def _has(self, cmd):
        from shutil import which
        return which(cmd) is not None

    def _docx_to_html(self, path):
        import docx
        d = docx.Document(path)
        out = []
        for p in d.paragraphs:
            style = (p.style.name or "").lower() if p.style is not None else ""
            runs = []
            for r in p.runs:
                t = html.escape(r.text)
                if not t:
                    continue
                if r.bold:
                    t = "<b>" + t + "</b>"
                if r.italic:
                    t = "<i>" + t + "</i>"
                if r.underline:
                    t = "<u>" + t + "</u>"
                runs.append(t)
            body = "".join(runs) or "<br>"
            align = {1: "center", 2: "right", 3: "justify"}.get(int(p.alignment) if p.alignment is not None else 0, "")
            a = ' align="%s"' % align if align else ""
            if style.startswith("heading 1") or style == "title":
                out.append("<h1%s>%s</h1>" % (a, body))
            elif style.startswith("heading 2"):
                out.append("<h2%s>%s</h2>" % (a, body))
            elif style.startswith("heading"):
                out.append("<h3%s>%s</h3>" % (a, body))
            elif "list" in style:
                out.append("<ul><li>%s</li></ul>" % body)
            else:
                out.append("<p%s>%s</p>" % (a, body))
        for t in d.tables:
            rows = "".join("<tr>" + "".join("<td>%s</td>" % html.escape(c.text) for c in r.cells) + "</tr>" for r in t.rows)
            out.append('<table border="1" cellpadding="4">%s</table>' % rows)
        return "\n".join(out)

    @pyqtSlot(str, str, result=bool)
    def saveDoc(self, path, rich):
        """rich is the HTML of the QML text area"""
        path = _q(path)
        ext = os.path.splitext(path)[1].lower()
        try:
            if ext == ".docx":
                self._html_to_docx(rich, path)
            elif ext == ".pdf":
                return self.htmlToPdf(rich, path)
            elif ext in (".html", ".htm"):
                open(path, "w", encoding="utf-8").write(rich)
            else:
                d = QTextDocument()
                d.setHtml(rich)
                open(path, "w", encoding="utf-8").write(d.toPlainText())
            return True
        except Exception:
            return False

    def _html_to_docx(self, rich, path):
        import docx
        from docx.enum.text import WD_ALIGN_PARAGRAPH
        from html.parser import HTMLParser

        d = docx.Document()

        class P(HTMLParser):
            def __init__(self):
                super().__init__()
                self.b = self.i = self.u = 0
                self.para = None
                self.kind = "p"
                self.align = None
                self.in_body = False
                self.skip = 0

            def start_para(self, kind, attrs):
                self.kind = kind
                self.para = None
                a = dict(attrs).get("align") or ""
                st = dict(attrs).get("style") or ""
                m = re.search(r"text-align:\s*(\w+)", st)
                self.align = (m.group(1) if m else a) or None

            def ensure(self):
                if self.para is None:
                    if self.kind in ("h1", "h2", "h3"):
                        self.para = d.add_heading("", level=int(self.kind[1]))
                    elif self.kind == "li":
                        self.para = d.add_paragraph("", style="List Bullet")
                    else:
                        self.para = d.add_paragraph("")
                    al = {"center": WD_ALIGN_PARAGRAPH.CENTER, "right": WD_ALIGN_PARAGRAPH.RIGHT, "justify": WD_ALIGN_PARAGRAPH.JUSTIFY}.get(self.align or "")
                    if al is not None:
                        self.para.alignment = al
                return self.para

            def handle_starttag(self, tag, attrs):
                st = dict(attrs).get("style") or ""
                if tag in ("head", "style", "title"):
                    self.skip += 1
                elif tag in ("p", "h1", "h2", "h3", "li", "div"):
                    self.start_para("p" if tag == "div" else tag, attrs)
                elif tag == "br":
                    self.ensure().add_run().add_break()
                if tag in ("b", "strong") or (tag == "span" and re.search(r"font-weight:\s*(6|7|8|9)00", st)):
                    self.b += 1
                if tag in ("i", "em") or (tag == "span" and "font-style:italic" in st.replace(" ", "")):
                    self.i += 1
                if tag == "u" or (tag == "span" and "underline" in st):
                    self.u += 1

            def handle_endtag(self, tag):
                if tag in ("head", "style", "title"):
                    self.skip = max(0, self.skip - 1)
                elif tag in ("p", "h1", "h2", "h3", "li", "div"):
                    if self.para is None:
                        self.ensure()
                    self.para = None
                if tag in ("b", "strong"):
                    self.b = max(0, self.b - 1)
                if tag in ("i", "em"):
                    self.i = max(0, self.i - 1)
                if tag == "u":
                    self.u = max(0, self.u - 1)
                if tag == "span":  # Qt writes spans for every style; close them in order
                    self.b = self.i = self.u = 0

            def handle_data(self, data):
                if self.skip or not data.strip("\n"):
                    return
                r = self.ensure().add_run(data)
                r.bold, r.italic, r.underline = bool(self.b), bool(self.i), bool(self.u)

        P().feed(rich)
        d.save(path)

    @pyqtSlot(str, str, result=bool)
    def htmlToPdf(self, rich, path):
        path = _q(path)
        w = QPdfWriter(path)
        w.setPageSize(QPageSize(QPageSize.PageSizeId.A4))
        w.setPageMargins(QMarginsF(20, 20, 20, 20), QPageLayout.Unit.Millimeter)
        w.setResolution(96)
        d = QTextDocument()
        d.setDefaultStyleSheet("body{font-family:'DM Sans';font-size:12pt;color:#1f1b13}")
        d.setHtml(rich)
        d.print(w)
        return os.path.exists(path)

    # ---- Sheets: rows of text cells; .xlsx and .csv ----
    @pyqtSlot(str, result="QVariantList")
    def openSheet(self, path):
        path = _q(path)
        ext = os.path.splitext(path)[1].lower()
        try:
            if ext in (".xlsx", ".xlsm"):
                import openpyxl
                wb = openpyxl.load_workbook(path, data_only=False)
                ws = wb.active
                rows = []
                for r in ws.iter_rows(values_only=True):
                    rows.append(["" if v is None else str(v) for v in r])
                return rows
            import csv
            with open(path, newline="", encoding="utf-8", errors="replace") as f:
                return [row for row in csv.reader(f)]
        except Exception:
            return []

    @pyqtSlot(str, "QVariantList", result=bool)
    def saveSheet(self, path, rows):
        path = _q(path)
        ext = os.path.splitext(path)[1].lower()
        try:
            if ext in (".xlsx", ".xlsm"):
                import openpyxl
                wb = openpyxl.Workbook()
                ws = wb.active
                for r in rows:
                    out = []
                    for v in r:
                        v = str(v)
                        try:
                            out.append(float(v) if re.fullmatch(r"-?\d+(\.\d+)?", v) and not v.startswith("0") or v == "0" else v)
                        except ValueError:
                            out.append(v)
                    ws.append([int(x) if isinstance(x, float) and x.is_integer() else x for x in out])
                wb.save(path)
            else:
                import csv
                with open(path, "w", newline="", encoding="utf-8") as f:
                    csv.writer(f).writerows(rows)
            return True
        except Exception:
            return False

    # ---- Slides: saved as .dslides (JSON); pictures of each slide become a PDF ----
    @pyqtSlot(str, result=str)
    def openText(self, path):
        try:
            return open(_q(path), encoding="utf-8").read()
        except OSError:
            return ""

    @pyqtSlot(str, str, result=bool)
    def saveText(self, path, text):
        try:
            open(_q(path), "w", encoding="utf-8").write(text)
            return True
        except OSError:
            return False

    @pyqtSlot(str, "QStringList", result=bool)
    def imagesToPdf(self, path, images):
        """one picture per page, landscape 16:9 (the slides)"""
        path = _q(path)
        w = QPdfWriter(path)
        w.setPageSize(QPageSize(QSizeF(338.7, 190.5), QPageSize.Unit.Millimeter))
        w.setPageMargins(QMarginsF(0, 0, 0, 0))
        w.setResolution(150)
        p = QPainter(w)
        for n, f in enumerate(images):
            if n:
                w.newPage()
            img = QImage(_q(f))
            p.drawImage(p.viewport(), img)
        p.end()
        return os.path.exists(path)

    @pyqtSlot(result=str)
    def tempDir(self):
        d = os.path.join(os.environ.get("XDG_RUNTIME_DIR", "/tmp"), "dotos-office")
        os.makedirs(d, exist_ok=True)
        return d

    # ---- PDF: pages as pictures, drawn by poppler's pdftoppm ----
    @pyqtSlot(str, result="QVariantMap")
    def pdfInfo(self, path):
        path = _q(path)
        out = self.run(["pdfinfo", path])
        info = {"pages": 0, "title": "", "w": 595.0, "h": 842.0}
        for l in out.splitlines():
            k, _, v = l.partition(":")
            v = v.strip()
            if k == "Pages":
                info["pages"] = int(v or 0)
            elif k == "Title":
                info["title"] = v
            elif k == "Page size":
                m = re.match(r"([\d.]+) x ([\d.]+)", v)
                if m:
                    info["w"], info["h"] = float(m.group(1)), float(m.group(2))
        return info

    @pyqtSlot(str, int, int, result=str)
    def pdfPage(self, path, page, dpi):
        """draws one page (1 = first) and gives back the picture's address"""
        path = _q(path)
        key = hashlib.md5(("%s:%s:%d" % (path, os.path.getmtime(path) if os.path.exists(path) else 0, dpi)).encode()).hexdigest()[:12]
        base = os.path.join(self.tempDir(), "%s-%d" % (key, page))
        if not os.path.exists(base + ".png"):
            subprocess.run(["pdftoppm", "-png", "-r", str(dpi), "-f", str(page), "-l", str(page), "-singlefile", path, base],
                           capture_output=True, timeout=60)
        return QUrl.fromLocalFile(base + ".png").toString() if os.path.exists(base + ".png") else ""

    @pyqtSlot(str, result=str)
    def pdfText(self, path):
        """all text, with a form feed between pages (for searching)"""
        return self.run(["pdftotext", "-layout", _q(path), "-"])
