"""Build one installable ZIP to share with a group of WoW Forever players."""

import argparse
from pathlib import Path
import secrets
import string
from zipfile import ZipFile, ZIP_DEFLATED


def new_room():
    suffix = "".join(secrets.choice(string.ascii_lowercase) for _ in range(11))
    alphabet = string.ascii_letters + string.digits
    password = "".join(secrets.choice(alphabet) for _ in range(14))
    return (
        "local _, addon = ...\n\n"
        f'addon.room = "Camp{suffix}"\n'
        f'addon.password = "{password}"\n'
    ).encode("utf-8")


def main():
    parser = argparse.ArgumentParser(description="生成一份供小伙伴共同使用的插件包")
    parser.add_argument("output", nargs="?", type=Path, default=Path("ForeverBuddies.zip"))
    output = parser.parse_args().output
    addon = Path(__file__).resolve().parent / "ForeverBuddies"
    config = addon / "Room.lua"
    room = config.read_bytes() if config.exists() else new_room()
    files = ("ForeverBuddies.toc", "Core.lua", "Panel.lua", "使用说明.txt")
    entries = {name: (addon / name).read_bytes() for name in files}
    entries["Room.lua"] = room
    try:
        with ZipFile(output, "x", compression=ZIP_DEFLATED) as archive:
            for name, content in entries.items():
                archive.writestr(f"ForeverBuddies/{name}", content)
    except FileExistsError:
        parser.exit(1, f"{output} 已存在。请沿用原包，或指定新的输出文件名。\n")
    print(f"已生成 {output}，请把同一份 ZIP 发给所有小伙伴。")


if __name__ == "__main__":
    main()
