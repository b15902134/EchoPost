"""Create a local signing copy without changing the public checkout."""
from pathlib import Path
import getpass
import re
import shutil
import sys
import tempfile

root = Path(__file__).resolve().parents[1]
default = "com.b15902134.EchoPost"
if __name__ == "__main__":
    check = sys.argv[1:] == ["--check"]
    if not check and len(sys.argv) != 1:
        sys.exit("用法：python3 Release/prepare.py [--check]")
    bundle = "org.example.EchoPost" if check else input(f"App Bundle ID [{default}] ").strip() or default
    group = "group." + bundle
    if not check:
        group = input(f"App Group [{group}] ").strip() or group
    for identifier in (bundle, group):
        if not re.fullmatch(r"[a-zA-Z0-9-]+(?:[.][a-zA-Z0-9-]+)+", identifier):
            sys.exit("識別碼格式錯誤")
    if not group.startswith("group."):
        sys.exit("App Group 必須以 group. 開頭")
    endpoint = "https://script.google.com/macros/s/EXAMPLE/exec" if check else getpass.getpass("郵局 /exec 網址（輸入時隱藏，留空沿用正式郵局） ").strip()
    if endpoint and not re.fullmatch(r"https://script[.]google[.]com/macros/s/[A-Za-z0-9_-]+/exec", endpoint):
        sys.exit("請使用 Google Apps Script 網頁應用程式的 /exec 網址")
    parent = Path(tempfile.gettempdir()) if check else Path.home() / "Desktop"
    out = Path(tempfile.mkdtemp(prefix="EchoPost-Signing-", dir=parent))
    try:
        for name in ("final2", "DailyMemory", "final2.xcodeproj"):
            shutil.copytree(root/name, out/name, ignore=shutil.ignore_patterns("xcuserdata", ".DS_Store"))
        shutil.copy2(root/"DailyMemory.entitlements", out)
        def replace(name, old, new, count):
            path = out/name
            source = path.read_text(encoding="utf8")
            if source.count(old) != count:
                raise ValueError(f"請核對設定位置 {name}")
            path.write_text(source.replace(old,new), encoding="utf8")
        replace("final2.xcodeproj/project.xcproj",default,bundle,2)
        for name, count in [
            ("DailyMemory.entitlements",1), ("DailyMemory/DailyMemory.swift",2),
            ("final2/EchoPost/App/ContentView.swift",1),
            ("final2/EchoPost/Infrastructure/Persistence/EPDailyMemory.swift",1)
        ]:
            replace(name,"group."+default,group,count)
        if endpoint:
            name = "final2/EchoPost/Infrastructure/Cloud/EPGooglePost.swift"
            pattern = r'(?m)^    var endpoint = "(https://script[.]google[.]com/macros/s/[A-Za-z0-9_-]+/exec)"$'
            current, = re.findall(pattern, (out/name).read_text(encoding="utf8"))
            replace(name,current,endpoint,1)
    except BaseException:
        shutil.rmtree(out)
        raise
    if check:
        shutil.rmtree(out)
        print("PASS · 本機設定替換測試。未連線或簽署。")
    else:
        print(out/"final2.xcodeproj")
        print("請在 Xcode 為兩個 target 選擇同一 Team。請勿公開此副本。")
        if not endpoint:
            print("已沿用內建的正式郵局。")
