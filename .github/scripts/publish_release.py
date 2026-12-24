"""Phát hành với những bản đã dựng xong. Windows và macOS chạy riêng, bản nào xong trước lên trước.

Bản sau xong thì chạy lại: thêm liên kết tải của nó vào latest.json và ghi chú.
Biến môi trường: TAG, VERSION, GITHUB_REPOSITORY, GH_TOKEN.
"""
import datetime
import json
import os
import re
import subprocess

TAG, VERSION, REPO = os.environ["TAG"], os.environ["VERSION"], os.environ["GITHUB_REPOSITORY"]
BASE = f"https://github.com/{REPO}/releases/download/{TAG}"


def run(*cmd: str) -> str:
    return subprocess.run(cmd, check=True, stdout=subprocess.PIPE, text=True).stdout


def assets() -> set[str]:
    data = json.loads(run("gh", "release", "view", TAG, "--repo", REPO, "--json", "assets"))
    return {a["name"] for a in data["assets"]} - {"latest.json"}


def pick(names: set[str], suffix: str) -> str:
    return next((f"{BASE}/{n}" for n in names if n.endswith(suffix)), "")


def is_newest() -> bool:
    """Bản Mac xong muộn không được kéo người dùng về phiên bản cũ hơn bản đang phát hành."""
    r = subprocess.run(["gh", "api", f"repos/{REPO}/releases/latest", "--jq", ".tag_name"], stdout=subprocess.PIPE, text=True)
    current = [int(x) for x in re.findall(r"\d+", r.stdout)] if r.returncode == 0 else []
    return [int(x) for x in re.findall(r"\d+", VERSION)] >= current


def commit_notes() -> str:
    lines = run("git", "log", "-1", "--pretty=%B").splitlines()
    return "\n".join(l for l in lines if not re.match(r"(Co-Authored-By|Claude-Session):", l)).strip()


def publish(names: set[str], notes: str) -> None:
    win, mac_zip, dmg = pick(names, "_windows_x64.exe"), pick(names, "_macos.app.zip"), pick(names, "_universal.dmg")
    setup = pick(names, "_windows_setup.exe")
    platforms = {}
    if win:
        platforms["windows-x86_64"] = {"url": win}
    if mac_zip:
        for key in ("macos-universal", "darwin-aarch64", "darwin-x86_64"):
            platforms[key] = {"url": mac_zip}
    if not platforms:
        raise SystemExit("Chưa có bản nào để phát hành")
    now = datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
    with open("latest.json", "w", encoding="utf-8") as f:
        json.dump({"version": VERSION, "notes": notes, "pub_date": now, "platforms": platforms}, f, ensure_ascii=False, indent=2)
    wait = f"Bản này đang được dựng. Trong lúc chờ, xem [các bản trước](https://github.com/{REPO}/releases)."
    body = f"""{notes}

### Tải về

| Hệ điều hành | File |
| :--- | :--- |
| Windows 10/11, 64-bit | {f"[Tải bộ cài]({setup})" if setup else wait} |
| macOS, chip Apple và Intel | {f"[Tải file .dmg]({dmg})" if dmg else wait} |

`_windows_x64.exe` là bản chạy thẳng, không cần cài. `_macos.app.zip` và `latest.json` dành cho chức năng tự cập nhật trong game.
"""
    with open("release_notes.md", "w", encoding="utf-8") as f:
        f.write(body)
    run("gh", "release", "upload", TAG, "latest.json", "--repo", REPO, "--clobber")
    run("gh", "release", "edit", TAG, "--repo", REPO, "--notes-file", "release_notes.md", "--draft=false", f"--latest={str(is_newest()).lower()}")


if __name__ == "__main__":
    text = commit_notes()
    names = assets()
    while True:
        publish(names, text)
        # bản kia có thể vừa tải lên trong lúc này; làm lại để latest.json không thiếu nó
        after = assets()
        if after == names:
            break
        names = after
    print(open("latest.json", encoding="utf-8").read())
