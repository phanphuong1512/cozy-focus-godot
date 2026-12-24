"""Cửa sổ .dmg: game bên trái, Applications bên phải. Dùng: dmgbuild -s dmg_settings.py -D app=<đường dẫn .app> <tên ổ> <file .dmg>"""
import os

app = defines["app"]  # noqa: F821 (dmgbuild đưa vào)
name = os.path.basename(app)
files = [app]
symlinks = {"Applications": "/Applications"}
# file ẩn chứa ảnh nền để tít bên dưới, không thì máy bật hiện file ẩn sẽ thấy nó đè lên cửa sổ
icon_locations = {name: (170, 200), "Applications": (470, 200), ".background.tiff": (320, 1200)}
hide_extensions = [name]
background = os.path.abspath("background.png")
window_rect = ((200, 200), (640, 428))  # 28 là thanh tiêu đề
icon_size = 104
text_size = 13
default_view = "icon-view"
show_status_bar = show_tab_view = show_toolbar = show_pathbar = show_sidebar = False
format = "UDZO"
