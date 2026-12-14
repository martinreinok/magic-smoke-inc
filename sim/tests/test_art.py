"""Every item, line, facility and research step names a drawing the game can draw."""
import os, re, sys
import pytest
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, os.path.dirname(HERE))
from gamedata import read_workbook

SCRIPTS = os.path.join(ROOT, "game", "scripts")


def gd_list(fname, const):
    src = open(os.path.join(SCRIPTS, fname), encoding="utf-8").read()
    m = re.search(r"const %s := \[(.*?)\]" % const, src, re.S)
    return set(re.findall(r'"([^"]+)"', m.group(1)))


@pytest.fixture(scope="module")
def g():
    return read_workbook(os.path.join(ROOT, "MagicSmoke_GameData.xlsx"))


def test_item_icons(g):
    known = gd_list("art.gd", "ITEM_ARCHETYPES")
    assert all(i["icon"].split(":")[0] in known for i in g["items"]), [i["item_id"] for i in g["items"] if i["icon"].split(":")[0] not in known]


def test_line_machines(g):
    known = gd_list("art_world.gd", "MACHINES")
    assert all(l["machine"] in known for l in g["lines"])
    # every machine is used somewhere, and each facility's three lines aren't all the same picture
    assert known == {l["machine"] for l in g["lines"]}
    for sp in {l["spec_id"] for l in g["lines"]}:
        assert len({l["machine"] for l in g["lines"] if l["spec_id"] == sp}) >= 4, sp


def test_facility_art(g):
    themes, stations = gd_list("art_world.gd", "THEMES"), gd_list("art_world.gd", "STATIONS")
    for f in g["facilities"]:
        assert f["theme"] in themes and f["qa_art"] in stations and f["ship_art"] in stations, f
        assert f["qa_art"].startswith("qa_") and f["ship_art"].startswith("ship_")


def test_research_icons(g):
    icons, machines = gd_list("art.gd", "ICONS"), gd_list("art_world.gd", "MACHINES")
    for r in g["research"]:
        kind, key = r["icon"].split(":")
        assert (kind == "i" and key in icons) or (kind == "m" and key in machines), r
