# Shared start-up and system access for the built-in Dotos apps (Files, Settings, Terminal, Code, Photos ...).
# Each app is a QML window drawn with org.dotos.ui and org.dotos.kit; this module gives it files, commands and the theme.
import configparser
import os
import shutil
import subprocess
import sys
import time
import urllib.parse

from PyQt6.QtCore import (QCoreApplication, QFileSystemWatcher, QMimeDatabase, QObject, QStandardPaths, Qt, QTimer,
                          QUrl, pyqtProperty, pyqtSignal, pyqtSlot)
from PyQt6.QtDBus import QDBusConnection, QDBusInterface, QDBusMessage
from PyQt6.QtGui import QGuiApplication, QIcon
from PyQt6.QtQml import QQmlApplicationEngine

HOME = os.path.expanduser("~")
DOTOSRC = os.path.join(HOME, ".config", "dotosrc")
TRASH = os.path.join(HOME, ".local", "share", "Trash")
KINDS = {
    "folder": ("Folder", "folder"),
    "doc": ("Document", "fileText"), "txt": ("Text", "fileText"), "sheet": ("Spreadsheet", "sheet"),
    "pdf": ("PDF", "fileText"), "song": ("Song", "music"), "pic": ("Picture", "photos"), "video": ("Video", "film"),
    "code": ("Code", "code"), "zip": ("Archive", "archive"), "app": ("App", "layers"), "file": ("File", "file"),
}
EXT = {
    **dict.fromkeys("docx doc odt rtf".split(), "doc"), **dict.fromkeys("txt md log conf ini cfg".split(), "txt"),
    **dict.fromkeys("xlsx xls ods csv".split(), "sheet"), "pdf": "pdf",
    **dict.fromkeys("mp3 flac ogg wav m4a opus aac".split(), "song"),
    **dict.fromkeys("png jpg jpeg gif webp bmp svg avif heic tif tiff".split(), "pic"),
    **dict.fromkeys("mp4 mkv webm mov avi m4v".split(), "video"),
    **dict.fromkeys("py js ts qml json html css sh c h cpp rs go java kt rb php lua toml yaml yml xml".split(), "code"),
    **dict.fromkeys("zip tar gz tgz xz bz2 7z rar zst".split(), "zip"),
    **dict.fromkeys("deb appimage flatpakref desktop".split(), "app"),
}


def kind_of(path, is_dir=False):
    if is_dir:
        return "folder"
    name = os.path.basename(path).lower()
    if name.endswith((".tar.gz", ".tar.xz", ".tar.bz2", ".tar.zst")):
        return "zip"
    return EXT.get(name.rsplit(".", 1)[-1] if "." in name else "", "file")


def free_name(folder, name):
    """name, or 'name 2', 'name 3' ... so nothing is overwritten"""
    if not os.path.lexists(os.path.join(folder, name)):
        return name
    stem, ext = os.path.splitext(name)
    if stem.endswith(".tar"):
        stem, ext = stem[:-4], ".tar" + ext
    i = 2
    while os.path.lexists(os.path.join(folder, f"{stem} {i}{ext}")):
        i += 1
    return f"{stem} {i}{ext}"


def nice_size(n):
    for unit in ("B", "KB", "MB", "GB", "TB"):
        if n < 1024 or unit == "TB":
            return f"{n:.0f} {unit}" if unit == "B" or n >= 100 else f"{n:.1f} {unit}"
        n /= 1024


def read_conf(path):
    c = configparser.ConfigParser(interpolation=None, strict=False)
    c.optionxform = str
    try:
        c.read(path, encoding="utf-8")
    except configparser.Error:
        pass
    return c


class Sys(QObject):
    """Everything an app may ask of the system. Methods return plain lists and dicts, which QML sees as JS values."""
    themeChanged = pyqtSignal()
    changed = pyqtSignal(str)      # a watched folder changed
    done = pyqtSignal(str, str)    # tag, output of a background command

    def __init__(self, args):
        super().__init__()
        self._args = args
        self._light = False
        self._procs = {}
        self._undo, self._redo = [], []
        self.watch = QFileSystemWatcher()
        self.watch.directoryChanged.connect(self.changed)
        self.conf_watch = QFileSystemWatcher()
        os.makedirs(os.path.dirname(DOTOSRC), exist_ok=True)
        if not os.path.exists(DOTOSRC):
            open(DOTOSRC, "a").close()
        self.conf_watch.addPath(DOTOSRC)
        self.conf_watch.fileChanged.connect(self._read_theme)
        self._read_theme()

    # ---- theme ----
    def _read_theme(self, *_):
        if DOTOSRC not in self.conf_watch.files():
            self.conf_watch.addPath(DOTOSRC)
        light = self.conf("Look", "theme", "dark") == "light"
        if light != self._light:
            self._light = light
            self.themeChanged.emit()

    @pyqtProperty(bool, notify=themeChanged)
    def light(self):
        return self._light

    @pyqtProperty("QStringList", constant=True)
    def args(self):
        return self._args

    @pyqtProperty(str, constant=True)
    def home(self):
        return HOME

    @pyqtProperty(str, constant=True)
    def user(self):
        return os.environ.get("USER") or os.path.basename(HOME)

    @pyqtSlot(str, str, str, result=str)
    def conf(self, group, key, default=""):
        c = read_conf(DOTOSRC)
        return c.get(group, key, fallback=default)

    @pyqtSlot(str, str, str)
    def setConf(self, group, key, value):
        c = read_conf(DOTOSRC)
        if not c.has_section(group):
            c.add_section(group)
        c.set(group, key, value)
        tmp = DOTOSRC + ".new"
        with open(tmp, "w", encoding="utf-8") as f:
            c.write(f, space_around_delimiters=False)
        os.replace(tmp, DOTOSRC)

    # ---- folders ----
    @pyqtSlot(str, result=str)
    def place(self, name):
        """an XDG folder by its English name: Documents, Downloads, Music, Pictures, Videos, Desktop"""
        kinds = {"Desktop": QStandardPaths.StandardLocation.DesktopLocation,
                 "Documents": QStandardPaths.StandardLocation.DocumentsLocation,
                 "Downloads": QStandardPaths.StandardLocation.DownloadLocation,
                 "Music": QStandardPaths.StandardLocation.MusicLocation,
                 "Pictures": QStandardPaths.StandardLocation.PicturesLocation,
                 "Videos": QStandardPaths.StandardLocation.MoviesLocation}
        if name == "Trash":
            return "trash:"
        if name in kinds:
            return QStandardPaths.writableLocation(kinds[name])
        return os.path.join(HOME, name)

    @pyqtSlot(result="QVariantList")
    def disks(self):
        """mounted disks the user can open (USB sticks, other partitions)"""
        out = []
        try:
            for line in open("/proc/mounts"):
                dev, mnt = line.split()[:2]
                mnt = mnt.replace("\\040", " ")
                if dev.startswith("/dev/") and (mnt.startswith("/media/") or mnt.startswith("/run/media/") or mnt.startswith("/mnt/")):
                    out.append({"name": os.path.basename(mnt), "path": mnt})
        except OSError:
            pass
        return out

    @pyqtSlot(str, bool, result="QVariantList")
    def list(self, path, hidden):
        if path == "trash:":
            return self._trash_list()
        out = []
        try:
            with os.scandir(path) as it:
                for e in it:
                    if not hidden and e.name.startswith("."):
                        continue
                    out.append(self._entry(e.path, e))
        except OSError:
            return []
        return out

    def _entry(self, path, e=None):
        try:
            st = e.stat() if e else os.stat(path)
            is_dir = e.is_dir() if e else os.path.isdir(path)
        except OSError:
            st, is_dir = None, False
        k = kind_of(path, is_dir)
        n = 0
        if is_dir:
            try:
                n = len([x for x in os.listdir(path) if not x.startswith(".")])
            except OSError:
                pass
        return {"name": os.path.basename(path) or path, "path": path, "dir": is_dir, "kind": k, "kindName": KINDS[k][0],
                "icon": KINDS[k][1], "size": st.st_size if st else 0,
                "sizeText": (f"{n} item" + ("" if n == 1 else "s")) if is_dir else nice_size(st.st_size if st else 0),
                "time": int(st.st_mtime) if st else 0,
                "timeText": time.strftime("%d %b %Y %H:%M", time.localtime(st.st_mtime)) if st else "", "hidden": os.path.basename(path).startswith(".")}

    @pyqtSlot(str, result="QVariantMap")
    def info(self, path):
        return self._entry(path)

    @pyqtSlot(str, bool, str, result="QVariantList")
    def search(self, root, hidden, text):
        """files under root whose name has text, at most 500"""
        text, out = text.lower(), []
        for d, dirs, files in os.walk(root):
            if not hidden:
                dirs[:] = [x for x in dirs if not x.startswith(".")]
            for n in dirs + files:
                if text in n.lower() and (hidden or not n.startswith(".")):
                    out.append(self._entry(os.path.join(d, n)))
                    if len(out) >= 500:
                        return out
        return out

    @pyqtSlot(str)
    def watchDir(self, path):
        old = self.watch.directories()
        if old:
            self.watch.removePaths(old)
        if path and os.path.isdir(path):
            self.watch.addPath(path)

    @pyqtSlot(str, result=bool)
    def isDir(self, path):
        return os.path.isdir(path)

    @pyqtSlot(str, result=bool)
    def exists(self, path):
        return os.path.exists(path)

    @pyqtSlot(str, result=str)
    def parent(self, path):
        return os.path.dirname(path.rstrip("/")) or "/"

    @pyqtSlot(str, result="QVariantMap")
    def space(self, path):
        try:
            u = shutil.disk_usage(path)
            return {"free": nice_size(u.free), "total": nice_size(u.total), "used": u.used / u.total}
        except OSError:
            return {"free": "", "total": "", "used": 0}

    # ---- changes (each one can be undone) ----
    def _did(self, step):
        self._undo.append(step)
        self._redo.clear()

    @pyqtProperty(bool)
    def canUndo(self):
        return bool(self._undo)

    @pyqtProperty(bool)
    def canRedo(self):
        return bool(self._redo)

    @pyqtSlot(str, str, bool, result=str)
    def create(self, folder, name, is_dir):
        name = free_name(folder, name.replace("/", "-"))
        p = os.path.join(folder, name)
        try:
            if is_dir:
                os.mkdir(p)
            else:
                open(p, "x").close()
        except OSError:
            return ""
        self._did(("create", p, is_dir))
        return p

    @pyqtSlot(str, str, result=str)
    def rename(self, path, name):
        name = name.strip().replace("/", "-")
        if not name or name == os.path.basename(path):
            return path
        folder = os.path.dirname(path)
        new = os.path.join(folder, free_name(folder, name))
        try:
            os.rename(path, new)
        except OSError:
            return ""
        self._did(("move", [(path, new)]))
        return new

    def _transfer(self, paths, dest, move):
        pairs = []
        for p in paths:
            if not os.path.lexists(p):
                continue
            if os.path.isdir(p) and (dest + "/").startswith(p.rstrip("/") + "/"):
                continue  # a folder can't go inside itself
            if move and os.path.dirname(p) == dest:
                continue
            target = os.path.join(dest, free_name(dest, os.path.basename(p)))
            try:
                if move:
                    shutil.move(p, target)
                elif os.path.isdir(p) and not os.path.islink(p):
                    shutil.copytree(p, target, symlinks=True)
                else:
                    shutil.copy2(p, target, follow_symlinks=False)
                pairs.append((p, target))
            except OSError:
                pass
        return pairs

    @pyqtSlot("QStringList", str, result=int)
    def copy(self, paths, dest):
        pairs = self._transfer(paths, dest, False)
        if pairs:
            self._did(("copy", pairs))
        return len(pairs)

    @pyqtSlot("QStringList", str, result=int)
    def move(self, paths, dest):
        pairs = self._transfer(paths, dest, True)
        if pairs:
            self._did(("move", pairs))
        return len(pairs)

    def _trash_one(self, p):
        """moves p to the trash the freedesktop way, returns the trashed path"""
        files, infos = os.path.join(TRASH, "files"), os.path.join(TRASH, "info")
        os.makedirs(files, exist_ok=True)
        os.makedirs(infos, exist_ok=True)
        name = free_name(files, os.path.basename(p))
        with open(os.path.join(infos, name + ".trashinfo"), "w") as f:
            f.write(f"[Trash Info]\nPath={urllib.parse.quote(os.path.abspath(p))}\nDeletionDate={time.strftime('%Y-%m-%dT%H:%M:%S')}\n")
        shutil.move(p, os.path.join(files, name))
        return os.path.join(files, name)

    @pyqtSlot("QStringList", result=int)
    def trash(self, paths):
        pairs = []
        for p in paths:
            try:
                if p.startswith(os.path.join(TRASH, "files") + "/"):
                    self._delete(p)
                    continue
                pairs.append((p, self._trash_one(p)))
            except OSError:
                pass
        if pairs:
            self._did(("trash", pairs))
        return len(pairs)

    def _delete(self, p):
        if os.path.isdir(p) and not os.path.islink(p):
            shutil.rmtree(p, ignore_errors=True)
        elif os.path.lexists(p):
            os.remove(p)
        if p.startswith(os.path.join(TRASH, "files") + "/"):
            info = os.path.join(TRASH, "info", os.path.basename(p) + ".trashinfo")
            if os.path.exists(info):
                os.remove(info)

    @pyqtSlot("QStringList")
    def remove(self, paths):
        for p in paths:
            self._delete(p)

    def _trash_list(self):
        out, files = [], os.path.join(TRASH, "files")
        if not os.path.isdir(files):
            return out
        for n in os.listdir(files):
            e = self._entry(os.path.join(files, n))
            c = read_conf(os.path.join(TRASH, "info", n + ".trashinfo"))
            e["from"] = urllib.parse.unquote(c.get("Trash Info", "Path", fallback=""))
            out.append(e)
        return out

    @pyqtSlot("QStringList", result=int)
    def restore(self, paths):
        pairs = []
        for p in paths:
            c = read_conf(os.path.join(TRASH, "info", os.path.basename(p) + ".trashinfo"))
            orig = urllib.parse.unquote(c.get("Trash Info", "Path", fallback=""))
            if not orig:
                continue
            folder = os.path.dirname(orig)
            os.makedirs(folder, exist_ok=True)
            target = os.path.join(folder, free_name(folder, os.path.basename(orig)))
            try:
                shutil.move(p, target)
                os.remove(os.path.join(TRASH, "info", os.path.basename(p) + ".trashinfo"))
                pairs.append((target, p))
            except OSError:
                pass
        return len(pairs)

    @pyqtSlot()
    def emptyTrash(self):
        for sub in ("files", "info"):
            d = os.path.join(TRASH, sub)
            if os.path.isdir(d):
                for n in os.listdir(d):
                    self._delete(os.path.join(d, n)) if sub == "files" else os.remove(os.path.join(d, n))

    @pyqtSlot(result=int)
    def trashCount(self):
        d = os.path.join(TRASH, "files")
        return len(os.listdir(d)) if os.path.isdir(d) else 0

    def _apply(self, step, back):
        kind = step[0]
        if kind == "create":
            if back:
                step = ("create", step[1], step[2], self._trash_one(step[1]))
            else:
                shutil.move(step[3], step[1])
            return step
        if kind == "copy":
            if back:
                return ("copy", [(a, b, self._trash_one(b)) for a, b, *_ in step[1]])
            for a, b, t in step[1]:
                shutil.move(t, b)
            return ("copy", [(a, b) for a, b, _ in step[1]])
        # move and trash: swap the two places
        for a, b in (reversed(step[1]) if back else step[1]):
            src, dst = (b, a) if back else (a, b)
            if os.path.lexists(src) and not os.path.lexists(dst):
                os.makedirs(os.path.dirname(dst), exist_ok=True)
                shutil.move(src, dst)
                if kind == "trash" and back:
                    info = os.path.join(TRASH, "info", os.path.basename(b) + ".trashinfo")
                    if os.path.exists(info):
                        os.remove(info)
        return step

    @pyqtSlot(result=bool)
    def undo(self):
        if not self._undo:
            return False
        try:
            self._redo.append(self._apply(self._undo.pop(), True))
        except OSError:
            return False
        return True

    @pyqtSlot(result=bool)
    def redo(self):
        if not self._redo:
            return False
        step = self._redo.pop()
        try:
            if step[0] == "trash":
                step = ("trash", [(a, self._trash_one(a)) for a, _ in step[1]])
            else:
                step = self._apply(step, False)
            self._undo.append(step)
        except OSError:
            return False
        return True

    # ---- archives ----
    @pyqtSlot(str, result=str)
    def extract(self, path):
        folder = os.path.dirname(path)
        base = os.path.basename(path)
        for ext in (".tar.gz", ".tar.xz", ".tar.bz2", ".tar.zst", ".tgz", ".zip", ".tar", ".7z", ".rar", ".gz", ".xz"):
            if base.lower().endswith(ext):
                base = base[: -len(ext)]
                break
        dest = os.path.join(folder, free_name(folder, base))
        os.mkdir(dest)
        try:
            shutil.unpack_archive(path, dest)
        except (shutil.ReadError, ValueError, OSError):
            r = subprocess.run(["7z", "x", "-y", "-o" + dest, path], capture_output=True)
            if r.returncode != 0:
                shutil.rmtree(dest, ignore_errors=True)
                return ""
        # one folder inside: use it directly
        inside = os.listdir(dest)
        if len(inside) == 1 and os.path.isdir(os.path.join(dest, inside[0])):
            tmp = dest + ".dotos-tmp"
            os.rename(dest, tmp)
            final = os.path.join(folder, free_name(folder, inside[0]))
            os.rename(os.path.join(tmp, inside[0]), final)
            os.rmdir(tmp)
            dest = final
        self._did(("copy", [(path, dest)]))
        return dest

    @pyqtSlot("QStringList", result=str)
    def compress(self, paths):
        import zipfile
        if not paths:
            return ""
        folder = os.path.dirname(paths[0])
        name = (os.path.basename(paths[0]) if len(paths) == 1 else "Archive") + ".zip"
        target = os.path.join(folder, free_name(folder, name))
        with zipfile.ZipFile(target, "w", zipfile.ZIP_DEFLATED) as z:
            for p in paths:
                if os.path.isdir(p):
                    for d, _, files in os.walk(p):
                        for f in files:
                            full = os.path.join(d, f)
                            z.write(full, os.path.relpath(full, folder))
                else:
                    z.write(p, os.path.basename(p))
        self._did(("create", target, False))
        return target

    @pyqtSlot(str, result="QVariantList")
    def archiveList(self, path):
        import tarfile
        import zipfile
        try:
            if zipfile.is_zipfile(path):
                with zipfile.ZipFile(path) as z:
                    return [{"name": i.filename, "size": nice_size(i.file_size), "dir": i.is_dir()} for i in z.infolist()]
            if tarfile.is_tarfile(path):
                with tarfile.open(path) as t:
                    return [{"name": m.name, "size": nice_size(m.size), "dir": m.isdir()} for m in t.getmembers()]
        except (OSError, zipfile.BadZipFile, tarfile.TarError):
            pass
        r = subprocess.run(["7z", "l", "-slt", path], capture_output=True, text=True)
        out, cur = [], {}
        for line in r.stdout.splitlines():
            if line.startswith("Path = ") and cur.get("started"):
                cur["name"] = line[7:]
            elif line.startswith("----------"):
                cur = {"started": True}
            elif line.startswith("Size = ") and "name" in cur:
                cur["size"] = nice_size(int(line[7:] or 0))
            elif line.startswith("Folder = ") and "name" in cur:
                cur["dir"] = line.endswith("+")
                out.append({"name": cur["name"], "size": cur.get("size", ""), "dir": cur["dir"]})
                cur = {"started": True}
        return out

    # ---- text files ----
    @pyqtSlot(str, result=str)
    def read(self, path):
        try:
            with open(path, encoding="utf-8", errors="replace") as f:
                return f.read()
        except OSError:
            return ""

    @pyqtSlot(str, str, result=bool)
    def write(self, path, text):
        try:
            os.makedirs(os.path.dirname(path) or ".", exist_ok=True)
            with open(path, "w", encoding="utf-8") as f:
                f.write(text)
            return True
        except OSError:
            return False

    # ---- other apps and commands ----
    @pyqtSlot(str)
    def open(self, path):
        """opens a file with its default app; pictures open in Photos, archives in Archive"""
        k = kind_of(path, os.path.isdir(path))
        if k == "pic":
            return self.start(["dotos-photos", path])
        if k == "zip":
            return self.start(["dotos-archive", path])
        if k in ("txt", "code"):
            return self.start(["dotos-code", path])
        if k == "folder":
            return self.start(["dotos-files", path])
        self.start(["xdg-open", path])

    @pyqtSlot("QStringList")
    def start(self, cmd):
        try:
            subprocess.Popen(cmd, start_new_session=True, stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        except OSError:
            pass

    @pyqtSlot("QStringList", result=str)
    def run(self, cmd):
        """runs a short command and gives back what it printed"""
        try:
            return subprocess.run(cmd, capture_output=True, text=True, timeout=8).stdout
        except (OSError, subprocess.SubprocessError):
            return ""

    @pyqtSlot(str, "QStringList")
    def runLater(self, tag, cmd):
        """runs a slow command in the background; done(tag, output) tells when it ends"""
        try:
            p = subprocess.Popen(cmd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, stdin=subprocess.DEVNULL)
        except OSError:
            self.done.emit(tag, "")
            return
        self._procs[tag] = p
        t = QTimer(self)
        t.setInterval(150)

        def check():
            if p.poll() is not None:
                t.stop()
                self._procs.pop(tag, None)
                self.done.emit(tag, p.stdout.read() if p.stdout else "")
        t.timeout.connect(check)
        t.start()

    @pyqtSlot(str, str, str, str, "QVariantList", result="QVariant")
    def dbus(self, service, path, iface, method, args):
        """calls a method on the session bus"""
        msg = QDBusMessage.createMethodCall(service, path, iface, method)
        msg.setArguments(list(args))
        r = QDBusConnection.sessionBus().call(msg)
        a = r.arguments()
        return a[0] if a else None

    @pyqtSlot(str)
    def plasma(self, script):
        """runs a Plasma desktop script (changes the wallpaper, panels ...)"""
        self.dbus("org.kde.plasmashell", "/PlasmaShell", "org.kde.PlasmaShell", "evaluateScript", [script])

    @pyqtSlot(str)
    def copyText(self, text):
        QGuiApplication.clipboard().setText(text)

    @pyqtSlot(result=str)
    def pasteText(self):
        return QGuiApplication.clipboard().text()

    @pyqtSlot("QStringList")
    def copyFiles(self, paths):
        from PyQt6.QtCore import QMimeData
        m = QMimeData()
        m.setUrls([QUrl.fromLocalFile(p) for p in paths])
        QGuiApplication.clipboard().setMimeData(m)

    @pyqtSlot(result="QStringList")
    def pasteFiles(self):
        m = QGuiApplication.clipboard().mimeData()
        return [u.toLocalFile() for u in m.urls() if u.isLocalFile()] if m and m.hasUrls() else []

    @pyqtSlot(str, result=str)
    def fileUrl(self, path):
        return QUrl.fromLocalFile(path).toString()

    @pyqtSlot(str, result=str)
    def mime(self, path):
        return QMimeDatabase().mimeTypeForFile(path).name()


def run(name, desktop, qml, sys_class=Sys, extra=None):
    """starts a Dotos app: name shown in the top bar, the .desktop id, and the main QML file"""
    os.environ.setdefault("QT_QUICK_CONTROLS_STYLE", "Basic")
    QCoreApplication.setAttribute(Qt.ApplicationAttribute.AA_ShareOpenGLContexts)
    app = QGuiApplication(sys.argv)
    app.setApplicationName(name)
    app.setOrganizationName("Dotos")
    app.setDesktopFileName(desktop)
    app.setWindowIcon(QIcon.fromTheme(desktop))
    engine = QQmlApplicationEngine()
    s = sys_class([a for a in sys.argv[1:] if a != "--"])
    engine.rootContext().setContextProperty("Sys", s)
    for k, v in (extra or {}).items():
        engine.rootContext().setContextProperty(k, v)
    engine.load(QUrl.fromLocalFile(qml))
    if not engine.rootObjects():
        sys.exit(1)
    app._keep = (engine, s)
    return app
