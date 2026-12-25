#!/usr/bin/env python3
"""将指定壁纸（dawn / dusk）应用到所有 macOS 桌面 Space，并可选为 3–5 个桌面文件夹设置统一高对比图标。"""
import argparse
import os
import subprocess
import sys

REPO_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ICONS = [
    os.path.join(REPO_DIR, "assets/icons_bright/icon_01_video.png"),
    os.path.join(REPO_DIR, "assets/icons_bright/icon_02_course.png"),
    os.path.join(REPO_DIR, "assets/icons_bright/icon_03_skills.png"),
    os.path.join(REPO_DIR, "assets/icons_bright/icon_04_archive.png"),
]


def set_wallpaper(wp_path: str) -> None:
    cmd = [
        "osascript",
        "-e",
        f'tell application "System Events" to set picture of every desktop to POSIX file "{wp_path}"',
    ]
    subprocess.run(cmd, check=True)
    print(f"WALLPAPER_SET: {wp_path}")


def set_folder_icons(folders: list[str]) -> None:
    pairs = []
    for idx, folder in enumerate(folders[:4]):
        full = os.path.abspath(os.path.expanduser(folder))
        if not os.path.isdir(full):
            print(f"SKIP (not a dir): {full}")
            continue
        pairs.append((full, ICONS[idx]))

    if not pairs:
        return

    swift_lines = ["import AppKit", "let ws = NSWorkspace.shared"]
    for fpath, ipath in pairs:
        swift_lines.append(
            f'if let img = NSImage(contentsOfFile: "{ipath}") {{ '
            f'print("{os.path.basename(fpath)}:", ws.setIcon(img, forFile: "{fpath}", options: [])) }}'
        )
    subprocess.run(["swift", "-e", "\n".join(swift_lines)], check=True)
    subprocess.run(["osascript", "-e", 'tell application "Finder" to update desktop'], check=True)


def main() -> None:
    parser = argparse.ArgumentParser(description="应用 huixin-desk-studio 壁纸与高对比文件夹图标")
    parser.add_argument("--theme", choices=["dawn", "dusk"], default="dawn", help="选择壁纸主题")
    parser.add_argument("--folders", nargs="*", default=[], help="要设置定制图标的桌面文件夹路径（最多 4 个）")
    args = parser.parse_args()

    wp_name = "wallpaper_coastal_dawn.jpg" if args.theme == "dawn" else "wallpaper_eastern_dusk.jpg"
    wp_path = os.path.join(REPO_DIR, "assets", wp_name)
    if not os.path.isfile(wp_path):
        print(f"壁纸不存在: {wp_path}", file=sys.stderr)
        sys.exit(1)

    set_wallpaper(wp_path)
    if args.folders:
        set_folder_icons(args.folders)


if __name__ == "__main__":
    main()
