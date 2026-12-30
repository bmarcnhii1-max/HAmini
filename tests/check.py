from pathlib import Path
from zipfile import ZipFile
import json, plistlib, struct, re
with ZipFile("build/HAmini.ipa") as archive:
    assert archive.testzip() is None
    root="Payload/HAmini.app/"
    info=plistlib.loads(archive.read(root+"Info.plist"))
    assert sorted(info["UIDeviceFamily"])==[1,2]
    assert info["UISupportedInterfaceOrientations"]==["UIInterfaceOrientationPortrait"]
    assert set(info["UISupportedInterfaceOrientations~ipad"])=={"UIInterfaceOrientationLandscapeLeft","UIInterfaceOrientationLandscapeRight"}
    assert b"standbySchedule" in archive.read(root+"HAmini")
    assert info["MinimumOSVersion"]=="5.0"
    b=archive.read(root+"HAmini")
    for bad in (b"demoStates",b"demoMode",b"light.lamp",b"5.8 ",b"DEMO"):
        assert bad not in b,bad
    for icon in info["CFBundleIconFiles"]:
        assert archive.read(root+icon).startswith(b"\x89PNG")
    for marker in (b"config/device_registry/list",b"config/entity_registry/list",b"config/area_registry/list",b"state_changed",b"lovelace/dashboards/list",b"lovelace/config"):
        assert marker in b,marker
    for marker in (b"/api/template", b"area_name(", b"device_id(", b"viewForHeaderInSection:"):
        assert marker in b,marker
    for marker in (b"temperature_unit", b"sbStats", b"humidity"):
        assert marker in b, marker
    for marker in (b"SecItemAdd", b"SecItemUpdate", b"SecItemCopyMatching", b"SecItemDelete",
                   b"kSecAttrAccessibleWhenUnlockedThisDeviceOnly", b"grant_type=refresh_token"):
        assert marker in b, marker
    strings=json.loads(archive.read(root+"local.json"))
    primary=strings["_meta"]["primary"]
    assert set(strings)=={"_meta",primary,"en"}
    assert strings[primary].keys()==strings["en"].keys()
    for locale in (primary,"en"):
        for key in ("reconnect","expiredSession","connecting","importDashboard","noDashCards","dashboard"):
            assert strings[locale].get(key),key
    assert b"setImage:" in b, "no tab images"
    for item in ("Frameworks/libyoko.dylib","icudtl.dat","content_shell.pak","NOTICE","LICENSE-Chromium","Chromium-credits.html","LICENSE-HAmini","THIRD-PARTY-NOTICES.txt"):
        assert archive.getinfo(root+item).file_size>0,item
    license_text=archive.read(root+"LICENSE-HAmini")
    assert b"GNU GENERAL PUBLIC LICENSE" in license_text and b"Version 3, 29 June 2007" in license_text
    notices=archive.read(root+"THIRD-PARTY-NOTICES.txt")
    for marker in (b"GPL-3.0-only",b"https://github.com/sqmrak/meow/tree/b45e821a9e807abef6941fddb94f40f351390caa",b"https://github.com/sqmrak/yoko/tree/v1.4.0-stable"):
        assert marker in notices,marker
    legal_url=strings[primary]["sourceCode"].encode()
    assert legal_url in archive.read(root+"local.json") and b"openLegal" in b
    assert b"THIRD-PARTY-NOTICES.txt" in b and b"LICENSE-HAmini" in b
    for marker in (b"/auth/authorize",b"/auth/token",b"/api/states",b"YKWebView"):
        assert marker in b,marker
    assert struct.unpack_from("<III",b)==(0xfeedface,12,9)
    cursor=28
    cmds={}
    for _ in range(struct.unpack_from("<I",b,16)[0]):
        cmd,size,x,y=struct.unpack_from("<4I",b,cursor)
        cmds[cmd]=(x,y)
        cursor+=size
    assert cmds[0x25][0]==0x50000
    assert b[cmds[0x1d][0]:][:4]==bytes.fromhex("fade0cc0")
    for name in archive.namelist():
        assert not name.endswith("Login.txt")
        assert not re.search(rb"eyJ[\w-]{15,}\.|192\.168\.\d+\.\d+|gh[pousr]_\w{20}",archive.read(name)),name
    for bad in (b"NSURLSession",b"UIAlertController",b"objectForKeyedSubscript:",b"monospacedDigitSystemFont"):
        assert bad not in b,bad
    print(info["CFBundleIdentifier"],info["CFBundleVersion"],"signed ARMv7 iOS 5.0")
