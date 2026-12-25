#!/usr/bin/env python3
"""根据 restore_log.json 安全还原桌面文件位置（只移动、绝不删除任何用户文件）。"""
import argparse
import json
import os
import shutil
import sys


def main() -> None:
    parser = argparse.ArgumentParser(description="安全还原桌面归档文件")
    parser.add_argument(
        "--log",
        default=os.path.expanduser("~/.local/share/huixin-desk-studio/restore_log.json"),
        help="还原日志 JSON 路径",
    )
    args = parser.parse_args()

    if not os.path.isfile(args.log):
        print(f"未找到还原日志: {args.log}", file=sys.stderr)
        sys.exit(1)

    with open(args.log, "r", encoding="utf-8") as f:
        data = json.load(f)

    for entry in data.get("moves", []):
        src, dst = entry["src"], entry["dst"]
        if os.path.exists(dst) and not os.path.exists(src):
            shutil.move(dst, src)
            print(f"RESTORED: {dst} -> {src}")
        elif os.path.exists(src):
            print(f"SKIP (原路径已存在): {src}")
        else:
            print(f"SKIP (目标不存在): {dst}")

    print("还原完成。如需恢复系统原壁纸，请在「系统设置 → 墙纸」中切回即可。")


if __name__ == "__main__":
    main()
