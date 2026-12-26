# The terminal surface of the Dotos Terminal: a shell on a pseudo-terminal, understood by pyte and painted with QPainter.
import fcntl
import os
import pty
import signal
import struct
import termios

import pyte
from PyQt6.QtCore import QPointF, QRectF, QSocketNotifier, Qt, QTimer, pyqtProperty, pyqtSignal, pyqtSlot
from PyQt6.QtGui import QColor, QFont, QFontMetricsF, QGuiApplication, QPainter
from PyQt6.QtQuick import QQuickPaintedItem

# ANSI colours in the DotBase palette (dark, then light theme)
DARK = ["#1d212b", "#ed5451", "#1fbf8f", "#f2b01e", "#2f93d6", "#8b4af0", "#19c0e6", "#c9ccd6",
        "#5a5f70", "#ff6b5e", "#3ddc84", "#f5c84a", "#5aaef0", "#a875ff", "#55d4f0", "#ecedf2"]
LIGHT = ["#1f1b13", "#c8322f", "#0f8a63", "#a8740a", "#1f6fa8", "#6a2ae0", "#0f8aa8", "#5a5444",
         "#6a644f", "#e5242f", "#1fbf8f", "#c48a10", "#2f93d6", "#8b4af0", "#19a8bc", "#2b2519"]
NAMES = ["black", "red", "green", "brown", "blue", "magenta", "cyan", "white"]

KEYS = {
    Qt.Key.Key_Return: b"\r", Qt.Key.Key_Enter: b"\r", Qt.Key.Key_Backspace: b"\x7f", Qt.Key.Key_Tab: b"\t",
    Qt.Key.Key_Escape: b"\x1b", Qt.Key.Key_Up: b"\x1b[A", Qt.Key.Key_Down: b"\x1b[B", Qt.Key.Key_Right: b"\x1b[C",
    Qt.Key.Key_Left: b"\x1b[D", Qt.Key.Key_Home: b"\x1b[H", Qt.Key.Key_End: b"\x1b[F", Qt.Key.Key_Insert: b"\x1b[2~",
    Qt.Key.Key_Delete: b"\x1b[3~", Qt.Key.Key_PageUp: b"\x1b[5~", Qt.Key.Key_PageDown: b"\x1b[6~",
    Qt.Key.Key_F1: b"\x1bOP", Qt.Key.Key_F2: b"\x1bOQ", Qt.Key.Key_F3: b"\x1bOR", Qt.Key.Key_F4: b"\x1bOS",
    Qt.Key.Key_F5: b"\x1b[15~", Qt.Key.Key_F6: b"\x1b[17~", Qt.Key.Key_F7: b"\x1b[18~", Qt.Key.Key_F8: b"\x1b[19~",
    Qt.Key.Key_F9: b"\x1b[20~", Qt.Key.Key_F10: b"\x1b[21~", Qt.Key.Key_F11: b"\x1b[23~", Qt.Key.Key_F12: b"\x1b[24~",
}
APP_CURSOR = {Qt.Key.Key_Up: b"\x1bOA", Qt.Key.Key_Down: b"\x1bOB", Qt.Key.Key_Right: b"\x1bOC", Qt.Key.Key_Left: b"\x1bOD",
              Qt.Key.Key_Home: b"\x1bOH", Qt.Key.Key_End: b"\x1bOF"}


class Screen(pyte.HistoryScreen):
    def __init__(self, cols, rows):
        super().__init__(cols, rows, history=5000, ratio=0.5)
        self.title_text = ""

    def set_title(self, param):
        self.title_text = param

    def write_process_input(self, data):   # answers to queries such as "where is the cursor"
        if self.answer:
            self.answer(data)

    answer = None


class TermView(QQuickPaintedItem):
    titleChanged = pyqtSignal()
    finished = pyqtSignal()
    themeChanged = pyqtSignal()
    fontSizeChanged = pyqtSignal()
    selectionChanged = pyqtSignal()
    scrolledChanged = pyqtSignal()

    def __init__(self, parent=None):
        super().__init__(parent)
        self.setFlag(QQuickPaintedItem.Flag.ItemAcceptsInputMethod, True)
        self.setAcceptedMouseButtons(Qt.MouseButton.LeftButton | Qt.MouseButton.MiddleButton)
        self.setAcceptHoverEvents(True)
        self.setCursor(Qt.CursorShape.IBeamCursor)
        self.setFillColor(QColor(0, 0, 0, 0))
        self._light = False
        self._size = 14.0
        self._dir = os.path.expanduser("~")
        self._cmd = ""
        self._title = "Terminal"
        self._blink = True
        self._sel = None          # ((row, col), (row, col)) in screen rows, history rows negative
        self._scroll = 0          # rows scrolled back into history
        self.cols, self.rows = 80, 24
        self.screen = Screen(self.cols, self.rows)
        self.screen.answer = self._write_str
        self.stream = pyte.ByteStream(self.screen)
        self.pid = None
        self.fd = None
        self._font()
        self.blink = QTimer(self)
        self.blink.setInterval(530)
        self.blink.timeout.connect(self._toggle_blink)
        self.blink.start()
        self.paintLater = QTimer(self)
        self.paintLater.setSingleShot(True)
        self.paintLater.setInterval(8)
        self.paintLater.timeout.connect(self.update)
        self.widthChanged.connect(self._resize)
        self.heightChanged.connect(self._resize)

    # ---- properties ----
    @pyqtProperty(bool, notify=themeChanged)
    def light(self):
        return self._light

    @light.setter
    def light(self, v):
        self._light = v
        self.themeChanged.emit()
        self.update()

    @pyqtProperty(float, notify=fontSizeChanged)
    def fontSize(self):
        return self._size

    @fontSize.setter
    def fontSize(self, v):
        self._size = max(8.0, min(32.0, v))
        self._font()
        self._resize()
        self.fontSizeChanged.emit()

    @pyqtProperty(str)
    def dir(self):
        return self._dir

    @dir.setter
    def dir(self, v):
        if v and os.path.isdir(os.path.expanduser(v)):
            self._dir = os.path.expanduser(v)

    @pyqtProperty(str)
    def command(self):
        return self._cmd

    @command.setter
    def command(self, v):
        self._cmd = v

    @pyqtProperty(str, notify=titleChanged)
    def title(self):
        return self._title

    @pyqtProperty(bool, notify=selectionChanged)
    def hasSelection(self):
        return self._sel is not None and self._sel[0] != self._sel[1]

    @pyqtProperty(bool, notify=scrolledChanged)
    def scrolledBack(self):
        return self._scroll > 0

    @pyqtProperty(str)
    def cwd(self):
        try:
            return os.readlink(f"/proc/{self.pid}/cwd")
        except (OSError, TypeError):
            return self._dir

    # ---- the shell ----
    @pyqtSlot(str)
    def start(self, banner=""):
        if self.pid:
            return
        if banner:
            self.stream.feed(banner.replace("\n", "\r\n").encode())
        pid, fd = pty.fork()
        if pid == 0:
            os.chdir(self._dir)
            env = dict(os.environ, TERM="xterm-256color", COLORTERM="truecolor", TERM_PROGRAM="Dotos Terminal")
            shell = os.environ.get("SHELL") or "/bin/bash"
            if self._cmd:
                os.execvpe("/bin/sh", ["/bin/sh", "-c", self._cmd], env)
            os.execvpe(shell, [shell, "-l"] if os.path.basename(shell) in ("bash", "zsh") else [shell], env)
        self.pid, self.fd = pid, fd
        fl = fcntl.fcntl(fd, fcntl.F_GETFL)
        fcntl.fcntl(fd, fcntl.F_SETFL, fl | os.O_NONBLOCK)
        self._set_winsize()
        self.notifier = QSocketNotifier(fd, QSocketNotifier.Type.Read, self)
        self.notifier.activated.connect(self._read)

    def _read(self, *_):
        try:
            data = os.read(self.fd, 65536)
        except BlockingIOError:
            return
        except OSError:
            data = b""
        if not data:
            self.notifier.setEnabled(False)
            try:
                os.waitpid(self.pid, os.WNOHANG)
            except ChildProcessError:
                pass
            self.finished.emit()
            return
        self.stream.feed(data)
        if self._scroll:
            self._scroll = 0
            self.scrolledChanged.emit()
        d = self.cwd
        t = self.screen.title_text or ("~" if d == os.path.expanduser("~") else os.path.basename(d) or "/")
        if t != self._title:
            self._title = t
            self.titleChanged.emit()
        self._blink = True
        if not self.paintLater.isActive():
            self.paintLater.start()

    def _write(self, data: bytes):
        if self.fd is None:
            return
        if self._scroll:
            self._scroll = 0
            self.scrolledChanged.emit()
            self.update()
        try:
            os.write(self.fd, data)
        except OSError:
            pass

    def _write_str(self, s):
        self._write(s.encode())

    @pyqtSlot(str)
    def send(self, text):
        self._write(text.encode())

    @pyqtSlot()
    def kill(self):
        if self.pid:
            try:
                os.kill(self.pid, signal.SIGHUP)
            except ProcessLookupError:
                pass

    @pyqtSlot(result=bool)
    def busy(self):
        """true when something other than the shell runs in it"""
        try:
            return os.tcgetpgrp(self.fd) != self.pid
        except (OSError, TypeError):
            return False

    # ---- size ----
    def _font(self):
        self.font = QFont("DejaVu Sans Mono")
        self.font.setStyleHint(QFont.StyleHint.Monospace)
        self.font.setPixelSize(round(self._size))
        self.bold = QFont(self.font)
        self.bold.setBold(True)
        m = QFontMetricsF(self.font)
        self.cw = m.horizontalAdvance("M")
        self.ch = round(m.height() * 1.15)
        self.ascent = m.ascent() + (self.ch - m.height()) / 2

    def _resize(self):
        if self.width() <= 0 or self.height() <= 0:
            return
        cols = max(10, int(self.width() // self.cw))
        rows = max(3, int(self.height() // self.ch))
        if (cols, rows) != (self.cols, self.rows):
            self.cols, self.rows = cols, rows
            self.screen.resize(rows, cols)
            self._set_winsize()
            self.update()

    def _set_winsize(self):
        if self.fd is not None:
            fcntl.ioctl(self.fd, termios.TIOCSWINSZ, struct.pack("HHHH", self.rows, self.cols, 0, 0))

    # ---- painting ----
    def _color(self, name, fg, bold=False):
        pal = LIGHT if self._light else DARK
        if name == "default":
            return None
        if name in NAMES:
            i = NAMES.index(name) + (8 if bold and fg else 0)
            return QColor(pal[i])
        if name.startswith("bright"):
            base = name[6:]
            if base in NAMES:
                return QColor(pal[NAMES.index(base) + 8])
        if len(name) == 6:
            return QColor("#" + name)
        return None

    def _line(self, y):
        """row y of what is shown, counting scrollback"""
        hist = self.screen.history.top
        if self._scroll and y < self._scroll:
            idx = len(hist) - self._scroll + y
            return hist[idx] if 0 <= idx < len(hist) else {}
        return self.screen.buffer[y - self._scroll]

    def _selected(self, row, col):
        if not self.hasSelection:
            return False
        (r1, c1), (r2, c2) = sorted(self._sel)
        return (r1, c1) <= (row, col) < (r2, c2) or (r1 == r2 == row and c1 <= col < c2)

    def paint(self, p: QPainter):
        ink = QColor("#1f1b13" if self._light else "#ecedf2")
        accent = QColor("#1fbf8f")
        sel_bg = QColor(accent)
        sel_bg.setAlpha(90)
        p.setRenderHint(QPainter.RenderHint.TextAntialiasing, True)
        cols = self.cols
        for y in range(self.rows):
            line = self._line(y)
            ty = y * self.ch
            x = 0
            # draw runs of characters with the same look together
            while x < cols:
                ch = line[x] if x in line else self.screen.default_char
                fg, bg, bold, rev = ch.fg, ch.bg, ch.bold, ch.reverse
                run = [ch.data or " "]
                sel = self._selected(y - self._scroll, x)
                x2 = x + 1
                while x2 < cols:
                    c2 = line[x2] if x2 in line else self.screen.default_char
                    if (c2.fg, c2.bg, c2.bold, c2.reverse, c2.underscore) != (fg, bg, bold, rev, ch.underscore) or self._selected(y - self._scroll, x2) != sel:
                        break
                    run.append(c2.data or " ")
                    x2 += 1
                fgc = self._color(fg, True, bold) or ink
                bgc = self._color(bg, False)
                if rev:
                    fgc, bgc = (bgc or QColor("#0a0b0f" if not self._light else "#f4eee0")), fgc
                if bgc is not None:
                    p.fillRect(QRectF(x * self.cw, ty, (x2 - x) * self.cw, self.ch), bgc)
                if sel:
                    p.fillRect(QRectF(x * self.cw, ty, (x2 - x) * self.cw, self.ch), sel_bg)
                text = "".join(run)
                if text.strip():
                    p.setFont(self.bold if bold else self.font)
                    p.setPen(fgc)
                    # place each character in its cell so wide fonts never drift
                    for i, c in enumerate(text):
                        if c != " ":
                            p.drawText(QPointF((x + i) * self.cw, ty + self.ascent), c)
                if ch.underscore:
                    p.fillRect(QRectF(x * self.cw, ty + self.ch - 2, (x2 - x) * self.cw, 1), fgc)
                x = x2
        # cursor
        if not self._scroll and not self.screen.cursor.hidden:
            cx, cy = self.screen.cursor.x, self.screen.cursor.y
            r = QRectF(min(cx, cols - 1) * self.cw, cy * self.ch, self.cw, self.ch)
            if self.hasActiveFocus():
                if self._blink:
                    p.fillRect(r, accent)
                    ch = self.screen.buffer[cy][cx]
                    if ch.data.strip():
                        p.setPen(QColor("#04211a"))
                        p.setFont(self.font)
                        p.drawText(QPointF(r.x(), r.y() + self.ascent), ch.data)
            else:
                p.setPen(accent)
                p.drawRect(r.adjusted(0.5, 0.5, -0.5, -0.5))

    def _toggle_blink(self):
        if self.hasActiveFocus():
            self._blink = not self._blink
            r = QRectF(self.screen.cursor.x * self.cw, self.screen.cursor.y * self.ch, self.cw, self.ch)
            self.update(r.toAlignedRect())

    # ---- keyboard ----
    def keyPressEvent(self, e):
        mods = e.modifiers()
        ctrl = bool(mods & Qt.KeyboardModifier.ControlModifier)
        shift = bool(mods & Qt.KeyboardModifier.ShiftModifier)
        alt = bool(mods & Qt.KeyboardModifier.AltModifier)
        key = e.key()
        if ctrl and shift and key in (Qt.Key.Key_C, Qt.Key.Key_V, Qt.Key.Key_T, Qt.Key.Key_W, Qt.Key.Key_N, Qt.Key.Key_F):
            e.ignore()   # the window handles these (copy, paste, tabs)
            return
        if shift and key in (Qt.Key.Key_PageUp, Qt.Key.Key_PageDown):
            self.scrollBy(self.rows // 2 if key == Qt.Key.Key_PageUp else -self.rows // 2)
            return
        if ctrl and key in (Qt.Key.Key_Plus, Qt.Key.Key_Equal, Qt.Key.Key_Minus, Qt.Key.Key_0):
            e.ignore()
            return
        data = None
        if (1 << 5) in self.screen.mode and key in APP_CURSOR:   # DECCKM: application cursor keys
            data = APP_CURSOR[key]
        elif key in KEYS:
            data = KEYS[key]
            if key == Qt.Key.Key_Tab and shift:
                data = b"\x1b[Z"
            if ctrl and key in (Qt.Key.Key_Left, Qt.Key.Key_Right, Qt.Key.Key_Up, Qt.Key.Key_Down):
                data = b"\x1b[1;5" + data[-1:]
        elif ctrl and Qt.Key.Key_A <= key <= Qt.Key.Key_Z:
            data = bytes([key - Qt.Key.Key_A + 1])
        elif ctrl and key == Qt.Key.Key_Space:
            data = b"\x00"
        elif ctrl and key in (Qt.Key.Key_BracketLeft, Qt.Key.Key_Backslash, Qt.Key.Key_BracketRight):
            data = bytes([key - Qt.Key.Key_BracketLeft + 27])
        elif e.text():
            data = e.text().encode()
        if data is None:
            return super().keyPressEvent(e)
        if alt and len(data) == 1:
            data = b"\x1b" + data
        self._sel = None
        self.selectionChanged.emit()
        self._write(data)

    def inputMethodEvent(self, e):
        if e.commitString():
            self._write(e.commitString().encode())

    # ---- mouse: select, paste with the middle button, wheel scrolls back ----
    def _cell(self, pos):
        return (int(pos.y() // self.ch) - self._scroll, max(0, min(self.cols, int(round(pos.x() / self.cw)))))

    def mousePressEvent(self, e):
        self.forceActiveFocus()
        if e.button() == Qt.MouseButton.MiddleButton:
            t = QGuiApplication.clipboard().text(QGuiApplication.clipboard().Mode.Selection) or QGuiApplication.clipboard().text()
            self.paste(t)
            return
        c = self._cell(e.position())
        self._sel = (c, c)
        self.selectionChanged.emit()
        self.update()

    def mouseMoveEvent(self, e):
        if self._sel:
            self._sel = (self._sel[0], self._cell(e.position()))
            self.selectionChanged.emit()
            self.update()

    def mouseReleaseEvent(self, e):
        if self.hasSelection:
            QGuiApplication.clipboard().setText(self.selectedText(), QGuiApplication.clipboard().Mode.Selection)

    def mouseDoubleClickEvent(self, e):
        r, c = self._cell(e.position())
        text = self._row_text(r)
        a = b = min(c, len(text) - 1) if text else 0
        while a > 0 and not text[a - 1].isspace():
            a -= 1
        while b < len(text) and not text[b].isspace():
            b += 1
        self._sel = ((r, a), (r, b))
        self.selectionChanged.emit()
        self.update()

    def wheelEvent(self, e):
        n = e.angleDelta().y() // 40
        if (1049 << 5) in self.screen.mode or (47 << 5) in self.screen.mode or (1047 << 5) in self.screen.mode:  # full-screen programs get arrows
            self._write((b"\x1b[A" if n > 0 else b"\x1b[B") * min(abs(n), 5))
            return
        self.scrollBy(n)

    @pyqtSlot(int)
    def scrollBy(self, n):
        old = self._scroll
        self._scroll = max(0, min(len(self.screen.history.top), self._scroll + n))
        if old != self._scroll:
            self.scrolledChanged.emit()
            self.update()

    def _row_text(self, r):
        if r < 0:
            hist = self.screen.history.top
            idx = len(hist) + r
            line = hist[idx] if 0 <= idx < len(hist) else {}
        else:
            line = self.screen.buffer[r]
        return "".join((line[x].data if x in line else " ") for x in range(self.cols))

    @pyqtSlot(result=str)
    def selectedText(self):
        if not self.hasSelection:
            return ""
        (r1, c1), (r2, c2) = sorted(self._sel)
        out = []
        for r in range(r1, r2 + 1):
            t = self._row_text(r)
            a = c1 if r == r1 else 0
            b = c2 if r == r2 else self.cols
            out.append(t[a:b].rstrip())
        return "\n".join(out)

    @pyqtSlot()
    def copy(self):
        t = self.selectedText()
        if t:
            QGuiApplication.clipboard().setText(t)

    @pyqtSlot(str)
    def paste(self, text):
        if not text:
            return
        if (2004 << 5) in self.screen.mode:   # bracketed paste
            text = "\x1b[200~" + text + "\x1b[201~"
        self._write(text.replace("\r\n", "\r").replace("\n", "\r").encode())

    @pyqtSlot()
    def selectAll(self):
        self._sel = ((-len(self.screen.history.top), 0), (self.rows, 0))
        self.selectionChanged.emit()
        self.update()

    @pyqtSlot()
    def clear(self):
        self.screen.history.top.clear()
        self._scroll = 0
        self._write(b"\x0c")
