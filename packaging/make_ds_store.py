# /// script
# dependencies = ["ds_store==1.3.1"]
# ///
"""Writes packaging/DS_Store: how the disk image's window looks. Usage: uv run packaging/make_ds_store.py"""
from pathlib import Path
from ds_store import DSStore

with DSStore.open(str(Path(__file__).parent / "DS_Store"), "w+") as d:
    d["."]["bwsp"] = {
        "ShowSidebar": False, "ShowToolbar": False, "ShowStatusBar": False, "ShowPathbar": False, "ShowTabView": False,
        "ContainerShowSidebar": False, "PreviewPaneVisibility": False, "SidebarWidth": 0, "WindowBounds": "{{200, 200}, {560, 360}}",
    }
    d["."]["icvp"] = {
        "viewOptionsVersion": 1, "backgroundType": 0, "backgroundColorRed": 1.0, "backgroundColorGreen": 1.0, "backgroundColorBlue": 1.0,
        "gridOffsetX": 0.0, "gridOffsetY": 0.0, "gridSpacing": 100.0, "arrangeBy": "none", "showIconPreview": True, "showItemInfo": False,
        "labelOnBottom": True, "textSize": 13.0, "iconSize": 128.0, "scrollPositionX": 0.0, "scrollPositionY": 0.0,
    }
    d["."]["vSrn"] = ("long", 1)
    d["Dark Roast.app"]["Iloc"] = (150, 160)
    d["Applications"]["Iloc"] = (410, 160)
