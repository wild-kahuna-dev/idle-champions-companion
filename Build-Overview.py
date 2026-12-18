"""Build the read-only overview from a local Idle Champions transfer."""
import argparse
import base64
import hashlib
import json
import os
from pathlib import Path
import re
from html import escape
from string import Template
import tempfile
import webbrowser
from zipfile import ZipFile

ROOT = Path(__file__).resolve().parent
EXPORT = "idle_champions_user_details.json"
PROFILE = "Companion-Private-Profile.zip"


def find_transfer(folder):
    if folder:
        return folder.resolve()
    roots = [ROOT / "private-data", Path("E:/MOBILE_SYNC/Idle Champions/Private Game Data")]
    candidates = [p.parent for root in roots for p in root.glob("*/" + EXPORT)
                  if (p.parent / PROFILE).is_file()]
    if candidates:
        return max(candidates, key=lambda p: (p.name, (p / EXPORT).stat().st_mtime))
    raise ValueError("Pass the synced folder containing the account export and private profile ZIP.")


def text(value):
    return escape(str(value), quote=True)


def row(label, value):
    return f'<div class="row"><strong>{text(label)}</strong><span>{text(value)}</span></div>'


def section(title, subtitle, body, expanded=False):
    attr = " open" if expanded else ""
    return (f'<details{attr}><summary>{text(title)} <span class="count">{text(subtitle)}</span>'
            f'</summary><div class="inside">{body}</div></details>')


def card(title, metrics):
    cells = "".join(f'<div><span>{text(label)}</span><b>{text(value)}</b></div>' for label, value in metrics)
    return f'<div class="card"><h3>{text(title)}</h3><div class="metrics">{cells}</div></div>'


def icon(name):
    return "data:image/x-icon;base64," + base64.b64encode((ROOT / name).read_bytes()).decode("ascii")


def render(folder):
    account = json.loads((folder / EXPORT).read_text(encoding="utf-8-sig"))["details"]
    with ZipFile(folder / PROFILE) as archive:
        catalog = json.loads(archive.read("Catalog.json"))
        profiles = {int(p["Id"]): p for p in json.loads(archive.read("Parties.json"))["Parties"]}

    account_hash = hashlib.sha256(str(account["heroes"][0]["user_id"]).encode()).hexdigest()
    if catalog["Account"] != account_hash:
        raise ValueError("The catalog and export belong to different accounts.")

    heroes = {int(h["Id"]): h for h in catalog["Heroes"]}
    saved = {int(h["hero_id"]): h for h in account["heroes"]}
    missions = {int(m["Id"]): m["Name"] for m in catalog["Missions"]}
    parties = {int(p["game_instance_id"]): p for p in account["game_instances"]}
    active = int(account["active_game_instance_id"])
    party = parties[active]
    profile = profiles[active]
    deployed = [int(i) for i in party["formation"] if int(i) > 0]
    core = next((c for c in catalog["Cores"] if int(c["Party"]) == active), None)

    def mission(instance):
        key = int(instance["current_adventure_id"])
        return re.sub(r"\s*\[\d+\]$", "", missions.get(key, f"Adventure {key}"))

    choices = []
    for member in profile["Team"]:
        hero = heroes[int(member["Hero"])]
        options = {int(o["Id"]): o["Name"] for o in hero["Options"]}
        for spec in member["Specs"]:
            choice = int(spec.get("Choice") or 0)
            if choice:
                choices.append(row(f'{hero["Name"]} · level {spec["Level"]}', options.get(choice, f"Upgrade {choice}")))
    preferences = "".join(choices) or "No saved preferences."
    gear = [row(f'{heroes[i]["Name"]} · {item["Name"]}', f'Slot {item["Slot"]} · level {item["Level"]}')
            for i in deployed for item in heroes[i]["Gear"] if item["Level"]]
    roster = "".join(row(heroes[i]["Name"], f'Level {saved[i]["level"]}') for i in deployed)
    activity = "".join(row(profiles[n]["Name"], f'{mission(p)} · area {p["current_area"]}') for n, p in parties.items())
    core_name = core["Name"] if core else "Unknown"
    core_level = f'{core_name} · level {core["Level"]}' if core else core_name
    overview = "".join([
        card("Account at a glance", [("Owned champions", sum(int(h["owned"]) == 1 for h in saved.values())),
                                     ("Gear entries", len(account["loot"])), ("Cores", len(account["modron_saves"]))]),
        section("Party activity", f"{len(parties)} parties", activity, True),
        section("Champion roster", f"{len(deployed)} deployed", roster),
        section("Specializations", "Saved preferences", preferences),
        section("Equipment", f"{len(gear)} equipped items", "".join(gear)),
        section("Core and leveling", core_name, row("Assigned core", core_level)
                + row("Maintenance interval", f'{profile["Interval"]} seconds')),
    ])
    panel = card(mission(party), [("Area", party["current_area"]), ("Highest area", party["highest_area"]),
                                 ("Champions", len(deployed))])
    panel += section("Specializations", "Saved preferences", preferences
                     + '<p class="small">Pending choices require a live game reading.</p>')
    template = Template((ROOT / "Overview.template.html").read_text(encoding="utf-8"))
    return template.substitute(overview=overview, panel=panel, party_name=text(profile["Name"]),
                               party_id=active, transfer=text(folder.name) + " transfer",
                               config_icon=icon("Config.ico"), party_icon=icon("Party.ico"))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("folder", nargs="?", type=Path, help="Dated private transfer folder")
    parser.add_argument("--open", action="store_true", help="Open the overview after generating it")
    args = parser.parse_args()
    try:
        folder = find_transfer(args.folder)
        content = render(folder)
        target = ROOT / "private-data" / folder.name / "Party-Overview.html"
        target.parent.mkdir(parents=True, exist_ok=True)
        with tempfile.NamedTemporaryFile(dir=target.parent, delete=False, mode="w", encoding="utf-8") as out:
            out.write(content)
        try:
            os.replace(out.name, target)
        finally:
            Path(out.name).unlink(missing_ok=True)
    except (OSError, ValueError, KeyError) as error:
        parser.exit(1, f"Cannot build overview: {error}\n")
    print(target)
    if args.open:
        webbrowser.open(target.as_uri())


if __name__ == "__main__":
    main()
