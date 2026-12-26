# Colours for code in the Dotos code editor: a small QSyntaxHighlighter that knows the common languages.
import re

from PyQt6.QtCore import QObject, pyqtProperty, pyqtSignal
from PyQt6.QtGui import QColor, QFont, QSyntaxHighlighter, QTextCharFormat
from PyQt6.QtQuick import QQuickTextDocument

KW = {
    "py": "and as assert async await break class continue def del elif else except False finally for from global if import in is lambda None nonlocal not or pass raise return self True try while with yield match case",
    "js": "async await break case catch class const continue debugger default delete do else export extends false finally for function if import in instanceof let new null of return static super switch this throw true try typeof undefined var void while with yield property readonly signal required alias import pragma",
    "sh": "if then else elif fi for while until do done case esac function in return local export readonly echo exit set unset source alias cd shift true false",
    "c": "auto break case char const continue default do double else enum extern float for goto if inline int long register return short signed sizeof static struct switch typedef union unsigned void volatile while bool true false nullptr class public private protected namespace using template typename virtual override new delete this include define ifdef ifndef endif fn let mut pub impl trait use mod match loop self Self struct enum crate where as dyn",
    "css": "important inherit initial unset none auto",
    "rb": "def end if elsif else unless while until for in do return class module self nil true false and or not begin rescue ensure yield require",
}
LANG = {"py": "py", "pyw": "py", "js": "js", "mjs": "js", "ts": "js", "tsx": "js", "jsx": "js", "qml": "js", "json": "js", "java": "c", "kt": "c",
        "sh": "sh", "bash": "sh", "zsh": "sh", "c": "c", "h": "c", "cpp": "c", "hpp": "c", "cc": "c", "rs": "c", "go": "c", "cs": "c",
        "css": "css", "scss": "css", "html": "html", "htm": "html", "xml": "html", "svg": "html", "md": "md", "rb": "rb", "toml": "conf",
        "ini": "conf", "conf": "conf", "cfg": "conf", "yaml": "conf", "yml": "conf", "desktop": "conf", "service": "conf", "lua": "js", "php": "js"}

DARK = {"kw": "#8b4af0", "str": "#1fbf8f", "num": "#f2b01e", "com": "#686d7e", "fn": "#2f93d6", "tag": "#ff5b37", "attr": "#19c0e6", "head": "#ecedf2"}
LIGHT = {"kw": "#6a2ae0", "str": "#0f8a63", "num": "#a8740a", "com": "#8a836d", "fn": "#1f6fa8", "tag": "#c8322f", "attr": "#0f8aa8", "head": "#1f1b13"}


class Highlighter(QObject):
    documentChanged = pyqtSignal()
    languageChanged = pyqtSignal()
    lightChanged = pyqtSignal()

    def __init__(self, parent=None):
        super().__init__(parent)
        self._doc = None
        self._lang = ""
        self._light = False
        self._h = None

    @pyqtProperty(QQuickTextDocument, notify=documentChanged)
    def document(self):
        return self._doc

    @document.setter
    def document(self, d):
        self._doc = d
        self._h = _Rules(d.textDocument())
        self._apply()

    @pyqtProperty(str, notify=languageChanged)
    def language(self):
        return self._lang

    @language.setter
    def language(self, ext):
        self._lang = LANG.get(ext.lower(), "")
        self._apply()

    @pyqtProperty(bool, notify=lightChanged)
    def light(self):
        return self._light

    @light.setter
    def light(self, v):
        self._light = v
        self._apply()

    def _apply(self):
        if self._h:
            self._h.setup(self._lang, LIGHT if self._light else DARK)


class _Rules(QSyntaxHighlighter):
    def setup(self, lang, colors):
        def fmt(c, bold=False, italic=False):
            f = QTextCharFormat()
            f.setForeground(QColor(colors[c]))
            if bold:
                f.setFontWeight(QFont.Weight.Bold)
            if italic:
                f.setFontItalic(True)
            return f
        self.lang = lang
        self.com_fmt = fmt("com", italic=True)
        rules = []
        if lang in KW:
            rules.append((re.compile(r"\b(" + "|".join(KW[lang].split()) + r")\b"), fmt("kw")))
        if lang in ("py", "js", "c", "sh", "rb"):
            rules.append((re.compile(r"\b([A-Za-z_]\w*)(?=\s*\()"), fmt("fn")))
            rules.append((re.compile(r"\b(0x[0-9a-fA-F]+|\d+\.?\d*)\b"), fmt("num")))
            rules.append((re.compile(r"\b[A-Z][A-Za-z0-9_]*\b"), fmt("attr")))
        if lang == "css":
            rules += [(re.compile(r"[\w-]+(?=\s*:)"), fmt("attr")), (re.compile(r"#[0-9a-fA-F]{3,8}\b|\b\d+(\.\d+)?(px|em|rem|%|s|ms|vh|vw)?\b"), fmt("num")),
                      (re.compile(r"^[^{:]+(?=\{)"), fmt("tag"))]
        if lang == "html":
            rules += [(re.compile(r"</?[\w:-]+|/?>"), fmt("tag")), (re.compile(r"\b[\w:-]+(?==)"), fmt("attr"))]
        if lang == "md":
            rules += [(re.compile(r"^#{1,6} .*"), fmt("head", bold=True)), (re.compile(r"`[^`]+`"), fmt("str")), (re.compile(r"\*\*[^*]+\*\*"), fmt("head", bold=True)),
                      (re.compile(r"^\s*([-*+]|\d+\.) "), fmt("kw")), (re.compile(r"\[[^\]]*\]\([^)]*\)"), fmt("fn"))]
        if lang == "conf":
            rules += [(re.compile(r"^\s*\[.*\]"), fmt("kw", bold=True)), (re.compile(r"^\s*[\w.\-/]+(?=\s*[=:])"), fmt("attr")),
                      (re.compile(r"\b\d+(\.\d+)?\b|\b(true|false|yes|no|on|off)\b"), fmt("num"))]
        if lang and lang != "md":
            rules.append((re.compile(r"\"(\\.|[^\"\\])*\"|'(\\.|[^'\\])*'" + (r"|`(\\.|[^`\\])*`" if lang == "js" else "")), fmt("str")))
        self.line_com = {"py": "#", "sh": "#", "rb": "#", "conf": "#", "js": "//", "c": "//", "css": None, "html": None}.get(lang)
        self.block = {"js": ("/*", "*/"), "c": ("/*", "*/"), "css": ("/*", "*/"), "html": ("<!--", "-->"), "py": ('"""', '"""')}.get(lang)
        self.rules = rules
        self.rehighlight()

    def highlightBlock(self, text):
        if not getattr(self, "lang", ""):
            return
        for rx, f in self.rules:
            for m in rx.finditer(text):
                self.setFormat(m.start(), m.end() - m.start(), f)
        # line comments, unless inside a string
        if self.line_com:
            i, q = 0, None
            while i < len(text):
                ch = text[i]
                if q:
                    if ch == "\\":
                        i += 1
                    elif ch == q:
                        q = None
                elif ch in "\"'`":
                    q = ch
                elif text.startswith(self.line_com, i) and (self.line_com != "#" or i == 0 or text[i - 1] in " \t;(" or self.lang != "sh"):
                    self.setFormat(i, len(text) - i, self.com_fmt)
                    break
                i += 1
        # block comments that span lines
        self.setCurrentBlockState(0)
        if not self.block:
            return
        a, b = self.block
        start = 0 if self.previousBlockState() == 1 else text.find(a)
        while start >= 0:
            end = text.find(b, start + (0 if self.previousBlockState() == 1 and start == 0 else len(a)))
            if end < 0:
                self.setCurrentBlockState(1)
                self.setFormat(start, len(text) - start, self.com_fmt if a != '"""' else self.formats_str())
                break
            self.setFormat(start, end - start + len(b), self.com_fmt if a != '"""' else self.formats_str())
            start = text.find(a, end + len(b))

    def formats_str(self):
        f = QTextCharFormat(self.com_fmt)
        f.setFontItalic(False)
        f.setForeground(QColor(LIGHT["str"] if self.com_fmt.foreground().color().name() == LIGHT["com"] else DARK["str"]))
        return f
