#!/usr/bin/env python3
"""Audit GuideLime's authored pickup and turn-in routes. Run from the repository root."""
import argparse
import hashlib
import json
import re
import sys
from collections import defaultdict
from pathlib import Path


QUEST = re.compile(r"\[Q([ACT])(\d+)\b")
LINK = re.compile(r"\[LI\s*([^\]]+)\]")
DUN_MOROGH_STARTER_ITEMS = {96391: 274268, 95213: 268548}
DUN_MOROGH_LOOT_QUESTS = {*DUN_MOROGH_STARTER_ITEMS, 96393}
HISTORICAL_GREEN_RANGES = (4, 4, 5, 5, 6, 6, 7, 7, 8, 9, 10, 11, 12)
WIZBANG_WAYPOINT = "[G37.0,44.1,12 Darkshore]"
BUZZBOX_411_WAYPOINT = "[G42.0,28.6,12 Darkshore]"
BUZZBOX_323_WAYPOINT = "[G51.3,24.6,12 Darkshore]"


def load_chapters(addon):
    chapters = {}
    for file in sorted((addon / "Parcours").glob("*.lua")):
        text = file.read_text(encoding="utf-8")
        title = re.search(r"\[N\s+(\d+)-(\d+)\s+([^\]]+)\]", text)
        if not title:
            continue  # Profession notebooks do not belong to the leveling route.
        name = title.group(0)[3:-1].strip()
        next_title = re.search(r"\[NX\s+([^\]]+)\]", text)
        if name in chapters:
            raise ValueError(f"Duplicate chapter name: {name}")
        chapters[name] = (file.name, int(title[1]), int(title[2]),
                          next_title[1].strip() if next_title else None, text.splitlines())
    if not chapters:
        raise ValueError(f"No leveling chapters found under {addon}")
    return chapters


def main_chapters(chapters):
    starts = [name for name, chapter in chapters.items() if chapter[1] == 1]
    if len(starts) != 1:
        raise ValueError("Expected one level-1 entry chapter")
    name = starts[0]
    ordered = {}
    while name:
        if name not in chapters or name in ordered:
            raise ValueError(f"Broken main-route transition to {name}")
        ordered[name] = chapters[name]
        name = chapters[name][3]
    if next(reversed(ordered.values()))[2] != 60:
        raise ValueError("The main route must reach level 60 without a detour")
    return ordered


def chapter_interval(ordered, first, last):
    """Keep file and line numbers when a quest circuit spans several chapters."""
    inside = False
    records = []
    for file, _, _, _, lines in ordered.values():
        for number, line in enumerate(lines, 1):
            if first in line:
                inside = True
            if inside:
                records.append((file, number, line))
                if last in line:
                    return records
    raise ValueError(f"Missing main-route interval from {first} through {last}")


def routes(chapters, name, visited=()):
    if name in visited:
        raise ValueError(f"Cyclic route at {name}")
    visited = (*visited, name)
    file, _, _, successor, lines = chapters[name]
    events = []
    for number, line in enumerate(lines, 1):
        for action, quest_id in QUEST.findall(line):
            optional = "[O]" in line or "[OC]" in line
            events.append((action, int(quest_id), optional, f"{file}:{number}"))
        for target in LINK.findall(line):
            target = target.strip()
            if target not in chapters:
                raise ValueError(f"Unknown route link at {file}:{number}: {target}")
            for path, rest in routes(chapters, target, visited):
                yield path, events + rest
    if successor:
        if successor not in chapters:
            raise ValueError(f"Unknown next chapter in {file}: {successor}")
        for path, rest in routes(chapters, successor, visited):
            yield path, events + rest
    else:
        yield visited, events


def load_prerequisites(quest_ids):
    # Snapshot of QuestieDB's Forever data and correction layers on 2026-12-06:
    # https://github.com/Questie/QuestieDB/tree/master/src/corrections/Forever
    # Positive preQuestGroup IDs must ALL be rewarded, preQuestSingle needs ANY.
    # Keep alternatives outside the guide: the audited route must still satisfy
    # at least one. Faction/class access, items, reputation and level are separate.
    data = json.loads(Path(__file__).with_name("prerequis_forever.json").read_text(encoding="utf-8"))
    coverage = ",".join(str(quest) for quest in sorted(quest_ids)).encode("ascii")
    if hashlib.sha256(coverage).hexdigest() != data["questIdsSha256"]:
        raise ValueError("Quest ID coverage changed. Refresh the Forever prerequisite snapshot.")
    return {int(quest): groups for quest, groups in data["prerequisites"].items()}


def alternate_item_pickups(chapters):
    """Adjacent offers for the same quest can cover complementary inventory states."""
    guard = re.compile(r"\[A IT(\d+)([<>])(\d+)\]")
    pairs = set()
    for file, _, _, _, lines in chapters.values():
        for number, (first, second) in enumerate(zip(lines, lines[1:]), 1):
            quest = QUEST.findall(first)
            if len(quest) != 1 or quest[0][0] != "A" or QUEST.findall(second) != quest:
                continue
            a, b = guard.search(first), guard.search(second)
            if not a or not b or a[1] != b[1] or a[2] == b[2]:
                continue
            greater, less = (a, b) if a[2] == ">" else (b, a)
            if int(greater[3]) + 1 == int(less[3]):
                pairs.add((f"{file}:{number}", f"{file}:{number + 1}"))
    return pairs


def validate(events, required_only, requirements, pickup_windows=(), alternate_pickups=()):
    open_quests = {}
    finished = set()
    issues = set()
    for action, quest, optional, here in events:
        if required_only and optional:
            continue
        if quest in finished:
            continue  # GuideLime recognizes previously rewarded one-time quests on a rejoin.
        if action == "A":
            groups = requirements.get(quest, {})
            missing = sorted(set(groups.get("all", ())) - finished)
            if missing:
                issues.add(f"#{quest} taken at {here} before required turn-ins {missing}")
            alternatives = groups.get("any", ())
            if alternatives and finished.isdisjoint(alternatives):
                issues.add(f"#{quest} taken at {here} before any alternative turn-in {alternatives}")
            # A required pickup can repeat a time-limited offer a player passed.
            # If already in the log, GuideLime completes that pickup immediately.
            previous = open_quests.get(quest)
            if previous and (previous, here) not in alternate_pickups:
                if optional or previous not in pickup_windows:
                    issues.add(f"#{quest} taken again at {here}; already taken at {previous}")
            open_quests[quest] = here
        elif quest not in open_quests:
            issues.add(f"#{quest} Q{action} at {here} has no earlier pickup")
        elif action == "T":
            del open_quests[quest]
            finished.add(quest)
    for quest, here in open_quests.items():
        issues.add(f"#{quest} taken at {here} has no reachable turn-in")
    return issues


def load_levels(addon):
    text = (addon / "NiveauxQuetes.lua").read_text(encoding="utf-8")
    table = re.search(r"addon\.niveauxQuetes\s*=\s*\{([^}]*)\}", text, re.S)
    if not table:
        raise ValueError("Missing addon.niveauxQuetes table")
    return {int(quest): int(level) for quest, level in
            re.findall(r"^\s*\[(\d+)\]\s*=\s*(-?\d+)", table[1], re.M)}


def check_elwynn_waypoints(ordered):
    """An unfinished optional GOTO wins the arrow over later required steps in GuideLime 6.026."""
    records = chapter_interval(ordered, "[QT96627]", "[QT6285]")
    lines = [line for _, _, line in records]
    text = "\n".join(lines)
    # Both travel options join at the camp. Taking the mine quest after
    # visiting Jasperlode passes the general quest audit but costs a return trip.
    camp_tags = ("[QA5545]", "[QA91732]", "[QA91733]")
    for tag in camp_tags:
        if text.count(tag) != 1:
            raise ValueError(f"Early route: expected one camp or bridge approach pickup for {tag}")
    pickups = [i for i, line in enumerate(lines) if any(tag in line for tag in camp_tags)]
    bridge = next((i for i, line in enumerate(lines) if "[QT35]" in line), -1)
    mine = next((i for i, line in enumerate(lines) if "[QC76]" in line), -1)
    if len(pickups) != len(camp_tags) or not (0 < min(pickups) <= max(pickups) < bridge < mine):
        raise ValueError("Early route: take the Eastvale and Ormin quests before Thomas and the mine")
    fire = lines[min(pickups) - 1]
    if not all(tag in fire for tag in ("[A Softcore]", "[OC]", "[L64.5,56.6 Elwynn Forest]")):
        raise ValueError("Early route: the optional Softcore shortcut must expire at the first Eastvale pickup")
    # The eastern loop ends at the flight master. The report anchors the
    # hearth step even if the player already gave William his candles.
    eastern_loop = ("[QC91733,3]", "[QC88]", "[QT91724]", "[QT52]", "[QA39]",
                    "[QT91733]", "[QT91740]", "[P Lakeshire]", "[H][C]", "[QT39]")
    offset = 0
    for tag in eastern_loop:
        at = text.find(tag, offset)
        if at < 0:
            raise ValueError(f"Early route: eastern loop missing or out of order at {tag}")
        offset = at + len(tag)
    for sequence in (
        ("[CI6256,1 -]", "[CI6325,1 -]", "[SK Fishing 1 -]", "[QC97920]", "[CI6291,19 -]",
         "[SK Cooking 1 -]", "[QT96626]", "[SK Cooking 20 -]"),
        ("[QA91775]", "[QC91775]", "[QT91775]", "[QA91777]", "[QC91777,1]",
         "[QC91777]", "[QA1638]", "[QT91777]"),
        ("[QC88]", "[QT39]", "[QA59]", "[QT88]", "[XP10]", "[QA1638]",
         "[QT91777]", "[QT61]"),
        ("[QT95998]", "[QA97923]", "[QT97923]", "[QT1667]", "[QA97923]", "[QT97923]"),
        ("[QT95998]", "[QA97918]", "[SK Engineering 1 -]", "[QT97918]", "[QT1667]",
         "[QA97918]", "[QC97918]", "[QT97918]"),
        ("[QT61]", "[S]", "[QT1665]", "[QA1666]", "[QT1666]"),
        ("[QT1097]", "[QA353]", "[QT6661]", "[P Ironforge]", "[QA314]", "[QC314]", "[QT314]",
         "[QT96408]", "[QT96392]", "[QA96390]", "[QA433]", "[QA432]", "[QC96390]", "[QA96391]",
         "[QC432]", "[QC433]", "[QA95213]", "[QT95213]",
         "[QT432]", "[QT433]", "[QT96390]", "[QT96391]", "[QA96393]", "[QA419]", "[QT417]",
         "[QA224]", "[QA267]", "[QC224,1]", "[XP11]", "[QC224,2]", "[QC267]", "[QT267]",
         "[QT224]", "[QA237]", "[P Thelsamar]", "[QA1339]", "[QT1339]", "[QT353]", "[QT307]",
         "[QA1338]", "[XP12]", "[H][C]", "[CI6529,1 -]", "[CI6530,3 -]", "[T]", "[QT1338]",
         "[QA95065]", "[QT95065]", "[P Auberdine]", "[F Lakeshire]", "[QT1666]",
         "[QA1667]", "[QC1667]", "[QT1667]", "[QT59]", "[QA36]"),
    ):
        offset = 0
        for tag in sequence:
            at = text.find(tag, offset)
            if at < 0:
                raise ValueError(f"Early route: route action missing or out of order at {tag}")
            offset = at + len(tag)
    # Two hand-ins in one visit: go straight to Rugelfuss when the teeth
    # are ready, then turn in the first defense before accepting the next.
    tower = chapter_interval(ordered, "[QC267]", "[QA237]")
    if [QUEST.findall(line) for _, _, line in tower] != [
            [("C", "267")], [("T", "267")], [("T", "224")], [("A", "237")]]:
        raise ValueError("At the Valley of Kings tower, turn in eight teeth and the first defense before leaving")
    coordinate = re.compile(r"([GL])(\d+(?:\.\d+)?),(\d+(?:\.\d+)?)(?:,(\d+))? "
                            r"(Elwynn Forest|Stormwind City|Westfall|Redridge Mountains|Ironforge|Dun Morogh|Loch Modan|Darkshore)")
    total = 0
    for file, number, line in records:
        optional = "[O]" in line or "[OC]" in line
        if optional and any(q in {"91775", "91777"} for _, q in QUEST.findall(line)):
            raise ValueError(f"{file}:{number}: Paxton's book chain must stay on the main route")
        gotos = 0
        for raw in re.findall(r"\[([GL](?=[\d,])[^\]]*)\]", line):
            m = coordinate.fullmatch(raw)
            if not m or not (0 < float(m[2]) < 100 and 0 < float(m[3]) < 100):
                raise ValueError(f"{file}:{number}: invalid map coordinate [{raw}]")
            if m[1] == "G":
                gotos += 1
            elif m[4] is not None:
                raise ValueError(f"{file}:{number}: a location marker cannot have an arrival radius")
            total += 1
        if optional and gotos:
            # Wizbang is on the arrival circuit. The northern box gets the
            # arrow only with all three eyes and its quest still in the log.
            quests = QUEST.findall(line)
            wizbang = quests == [("A", "983")] and WIZBANG_WAYPOINT in line
            northern_box = (quests == [("T", "1001")] and BUZZBOX_411_WAYPOINT in line
                           and "[A IT5412>2]" in line and ">>VerifierBigobox,rendu" in line)
            if not (file == "Etape02f.lua" and gotos == 1 and "[OC]" in line and "[O]" not in line
                    and (wizbang or northern_box or (quests == [("T", "1002")] and BUZZBOX_323_WAYPOINT in line
                      and "[A IT5413>5]" in line and ">>VerifierBigobox323,rendu" in line))):
                raise ValueError(f"{file}:{number}: unfinished optional step would take the arrow")
        # The unmapped tram interior uses Monty and the rats on the Ironforge platform.
        if any(int(q) == 6661 for _, q in QUEST.findall(line)) and gotos:
            raise ValueError(f"{file}:{number}: do not send the player outside the tram for Monty")
        if not optional and any(int(q) != 6661 for _, q in QUEST.findall(line)) and gotos != 1:
            raise ValueError(f"{file}:{number}: expected one arrow target for this quest step")
    return total


def check_tram_transition(ordered):
    # Follow the playable route across chapter boundaries. The tram has no
    # mapped interior: keep boarding in Stormwind and all of Monty's quest on
    # the Ironforge side, then enter Loch Modan after the pilot's hand-in.
    legs = defaultdict(list)
    for file, _, line in chapter_interval(ordered, "[QC88]", "[QA224]"):
        if QUEST.search(line) or re.search(r"\[G\d", line):
            legs[file].append(line)
    if len(legs) != 3:
        raise ValueError("Expected three consecutive chapters for Elwynn, Dun Morogh and Loch Modan")
    elwynn, dun_morogh, loch = legs.values()
    books_returned = any("[QT91777]" in line for line in elwynn)
    board_tram = re.search(r"\[G[^\]]+ Stormwind City\]\[C\]", elwynn[-1])
    if not (books_returned and board_tram):
        raise ValueError("Keep the abbey hand-in and the Stormwind tram entrance in the Elwynn chapter")
    if "[QA6661]" not in dun_morogh[0] or "[QT417]" not in dun_morogh[-1]:
        raise ValueError("Start the Dun Morogh chapter at Monty and finish it with Hammerfoot")
    if not re.search(r"\[G[^\]]+ Loch Modan\]\[C\]", loch[0]):
        raise ValueError("Start the Loch Modan chapter at the passage into the Valley of Kings")


def check_first_darkshore_visit(chapters, ordered):
    # The first visit is part of the human main route. Its quests must close
    # here even when the player skips the old Darkshore supplement at 18–23.
    visit = next((c for c in ordered.values() if any("[P Auberdine]" in row for row in c[4])), None)
    if not visit:
        raise ValueError("The main route must visit Auberdine after the first Loch Modan chapter")
    file, _, _, _, lines = visit
    required = [row for row in lines if "[O]" not in row and "[OC]" not in row]
    before, _, after = "\n".join(required).partition("[P Auberdine]")
    if not re.search(r"\[G21\.8,56\.9,\d+ Stormwind City\]\[C\]", before):
        raise ValueError(f"{file}: give the Stormwind departure pier before Auberdine's flight master")
    if not any("[H][C]" in row and "Stormwind City]" in row and
               "[L30.5,40.9 Darkshore]" in row for row in after.splitlines()):
        raise ValueError(f"{file}: give both the Stormwind hearth and Auberdine's return pier")
    # Characters below 13 can sail without Borgus's delivery. Players who
    # leave the beach without six legs can likewise finish the local circuit.
    optional_steps = (("[QA97894]", "[OC]", "Stormwind City"), ("[QT97894]", "[O]", "Darkshore"),
                      ("[QA983]", "[OC]", "Darkshore"), ("[QC983]", "[OC]", "Darkshore"),
                      ("[QT983]", "[O]", "Darkshore"))
    for tag, marker, zone in optional_steps:
        matching = [row for row in lines if tag in row]
        location = (re.escape(WIZBANG_WAYPOINT) if tag == "[QA983]"
                    else rf"\[L[\d.]+,[\d.]+ {zone}\]")
        if len(matching) != 1 or marker not in matching[0] or not re.search(location, matching[0]):
            raise ValueError(f"{file}: keep {tag} optional and in {zone} on the way to Auberdine")
        if tag == "[QT983]" and "[A IT5385>5]" not in matching[0]:
            raise ValueError(f"{file}: show Buzzbox 827's hand-in only with six crawler legs")
    trip = "\n".join(lines)
    for tag in ("[QT1338]", "[QA97894]", "[QA95065]", "[QA963]", "[QA98025]",
                "[QA984]", "[QT97894]", "[QA954]", "[QC983]", "[QC3524]",
                "[QT983]", "[QT3524]"):
        _, found, trip = trip.partition(tag)
        if not found:
            raise ValueError(f"{file}: optional Auberdine delivery or beach stop misplaced near {tag}")
    if any("[QA982]" in row for row in lines):
        raise ValueError(f"{file}: the level 12–14 delivery ends at Gorbold")
    if any("[QA1003]" in row for row in lines):
        raise ValueError(f"{file}: the optional beach hunt ends at Buzzbox 323")
    chain = [(a, q) for row in lines for a, q in QUEST.findall(row) if q == "1002"]
    if chain != [("A", "1002"), ("C", "1002"), ("T", "1002")]:
        raise ValueError(f"{file}: Buzzbox 323 must be accepted, collected, and handed in")
    ordered_tags = ("[QT1001]", "[QA1002]", "[QC4762]", "[QC1002]", "[QT1002]")
    positions = [next((i for i, row in enumerate(lines) if tag in row), -1) for tag in ordered_tags]
    if -1 in positions or positions != sorted(positions):
        raise ValueError(f"{file}: finish Buzzbox 323 farming after the sample, then turn in before leaving north Darkshore")
    check_buzzbox_411(file, lines)
    if not any("[QA97914]" in row for row in lines):
        raise ValueError(f"{file}: Expanding Horizons must be collected during the first visit")
    # Check the arrival against all visible steps, including the optional
    # stop at Wizbang. The Ameth'Aran quests share the trip for the tablets.
    groups = (("[QA963]", "[QA983]", "[QA3524]", "[P Auberdine]", "[QA98025]"),
              ("[QA954]", "[QA958]"),
              ("[QT954]", "[QA955]", "[QC955]", "[QT955]", "[QA956]", "[QC956]", "[QT956]", "[QC2118]"),
              ("[QC953,2]", "[QC963]", "[QC958]", "[QT953]"),
              ("[QT4722]", "[QT963]", "[QT4813]"), ("[QT985]", "[QT958]"))
    for group in groups:
        previous = None
        for tag in group:
            places = [i for i, row in enumerate(lines) if tag in row]
            if len(places) != 1:
                raise ValueError(f"{file}: expected one {tag} on the first Darkshore visit")
            i = places[0]
            if tag != "[QA983]" and (lines[i] not in required or "[A " in lines[i]):
                raise ValueError(f"{file}: {tag} belongs to the required first Darkshore visit")
            if previous is not None and i != previous + 1:
                raise ValueError(f"{file}: keep these Darkshore steps together: {' '.join(group)}")
            previous = i
    if any(quest == "957" for row in lines for _, quest in QUEST.findall(row)):
        raise ValueError(f"{file}: the first Bashal'Aran visit ends with the satyr seal hand-in")
    before_hearth = after.split("[H][C]", 1)[0]
    if "[QT958]" not in before_hearth or "[QT963]" not in before_hearth:
        raise ValueError(f"{file}: turn in the relics and Anaya's pendant before returning to Stormwind")
    local_rows = [row for row in lines if re.search(r"\[[GL][^\]]+ Darkshore\]", row)]
    pickups = {q for row in local_rows for action, q in QUEST.findall(row) if action == "A"}
    returns = {q for row in local_rows for action, q in QUEST.findall(row) if action == "T"}
    returns.remove("97894")  # This hand-in belongs to the cross-zone delivery above.
    if pickups != returns:
        raise ValueError(f"{file}: first Darkshore visit has unmatched quests {sorted(pickups ^ returns)}")
    if any("[XP14]" in row for row in required):
        raise ValueError(f"{file}: leave for Haggard at 13 if the Darkshore quests are complete")
    for quest in ("3524", "953", "4813", "984"):
        if not any(f"[QT{quest}]" in row for row in required):
            raise ValueError(f"{file}: missed main-route Darkshore hand-in #{quest}")
    for chapter, _, _, _, other_lines in chapters.values():
        if chapter == file:
            continue
        repeats = {q for row in other_lines for action, q in QUEST.findall(row) if action == "A"} & pickups
        if repeats:
            raise ValueError(f"{chapter}: repeats quests from the first Darkshore visit {sorted(repeats)}")
    sequence = chapter_interval(ordered, "[QT307]", "[QT98423]")
    required_text = "\n".join(row for _, _, row in sequence if "[O]" not in row and "[OC]" not in row)
    # Keep Stormwind as the hearth destination for Haggard. Setting it at
    # Auberdine would strand the player when following the return instruction.
    if any("[S]" in row for row in local_rows):
        raise ValueError(f"{file}: keep the hearthstone in Stormwind during the Darkshore visit")
    for tag in ("[QA1338]", "[QT95065]", "[P Auberdine]", "[QT4813]", "[F Lakeshire]",
                "[QT1667]", "[QT59]", "[QT13]", "[QA96394]"):
        _, found, required_text = required_text.partition(tag)
        if not found:
            raise ValueError(f"Missing or misplaced required step on the first Darkshore route: {tag}")


def check_buzzbox_411(file, lines):
    actions = [action for row in lines for action, quest in QUEST.findall(row) if quest == "1001"]
    if actions != ["A", "C", "T"]:
        raise ValueError(f"{file}: Buzzbox 411 needs one pickup, one objective and one hand-in")
    # Both dives can be passed. Only a player who rewarded 827 before the
    # northern carcass sees the offer at the southern box.
    windows = (
        ("[QT983]", (("[O][A IT6948<0]", "[L36.6,46.3 Darkshore]", "[QA1001]",
                      ">>VerifierPriseBigobox411"),), "[QT3524]"),
        ("[QC4681]", (("[OC][A IT5412<3]", "[L32.3,43.2 Darkshore]", "[QC1001]",
                       ">>VerifierBigobox,collecte"),), "[QT4681]"),
        ("[QA4723]", (("[OC][A IT5412<3]", "[L39.7,29.8 Darkshore]", ">>VerifierBigobox,collecte"),
                      ("[OC][A IT5412>2]", BUZZBOX_411_WAYPOINT, "[QT1001]",
                       ">>VerifierBigobox,rendu")), "[QC4762]"),
    )
    for anchor, optional_rows, following in windows:
        start = next((i for i, line in enumerate(lines) if anchor in line), None)
        if start is None or start + len(optional_rows) + 1 >= len(lines):
            raise ValueError(f"{file}: missing the optional Buzzbox 411 stop after {anchor}")
        for offset, tags in enumerate(optional_rows, 1):
            if not all(tag in lines[start + offset] for tag in tags):
                raise ValueError(f"{file}: misplaced or unguarded Buzzbox 411 step near {anchor}")
        if following not in lines[start + len(optional_rows) + 1]:
            raise ValueError(f"{file}: return to {following} after the optional Buzzbox 411 stop")


def check_dun_morogh_drops(chapters, ordered):
    # Thesten offers a powder collection after receiving the empty keg. The
    # player requested that the route ends at the keg hand-in, on every path.
    needed = {("A", 96391), ("T", 96391), ("A", 96393), ("C", 96393), ("T", 96393),
              ("A", 95213), ("T", 95213)}
    seen = set()
    for file, _, _, _, chapter in chapters.values():
        for number, line in enumerate(chapter, 1):
            for action, raw_id in QUEST.findall(line):
                quest = int(raw_id)
                if quest == 95214:
                    raise ValueError(f"{file}:{number}: the powder follow-up #95214 is outside the route")
                if quest not in DUN_MOROGH_LOOT_QUESTS:
                    continue
                if "[O]" not in line and "[OC]" not in line:
                    raise ValueError(f"{file}:{number}: #{quest} must remain optional")
                if action == "A" and quest in DUN_MOROGH_STARTER_ITEMS:
                    item = DUN_MOROGH_STARTER_ITEMS[quest]
                    if f"[A IT{item}>0]" not in line or not re.search(rf"\[UI{item}(?:\s|\])", line):
                        raise ValueError(f"#{quest} must start from item {item} in the player's bag")
                seen.add((action, quest))
    if needed - seen:
        raise ValueError(f"Incomplete Dun Morogh quest options: {sorted(needed - seen)}")
    # Killing Durgen and opening the vaults are part of the dungeon even when
    # the character has never found the Dark Iron Map or taken the head quest.
    halls = chapter_interval(ordered, "[QA96395]", "[QA98423]")
    if not any("Durgen" in line and "[O]" not in line and "[OC]" not in line and
               "[A " not in line and not QUEST.search(line) for _, _, line in halls):
        raise ValueError("Include the Durgen fight on the required Halls of Thanes route")


def check_required_dungeons(ordered):
    expected = {
        "Salle des Thanes": (96394, 96403, 96395, 98423),
        "Ruines de Lordaeron": (95250, 95189, 95195, 92415, 95161),
        "Mortemines": (166, 167, 168, 214, 2040, 92753, 92819),
        "Dun Morogh et Loch Modan": (314, 96390, 432, 433, 267, 237, 263, 1339, 307, 436,
                                     297, 298, 301, 257, 258, 385, 86758, 2039, 2038, 250, 199),
    }
    actions = [tag for _, _, _, _, lines in ordered.values() for line in lines
               if "[O]" not in line and "[OC]" not in line
               for tag in re.findall(r"\[(Q[ACT]\d+)\b", line)]
    for name, quests in expected.items():
        for quest in quests:
            if f"QA{quest}" not in actions or f"QT{quest}" not in actions:
                raise ValueError(f"{name}: #{quest} must have a main-route pickup and return")
    sequence = ("QT314", "QT96408", "QC96390", "QC432", "QC433", "QT432", "QT433", "QT96390", "QT98423", "QT237", "QT301",
                "QA166", "QA95250", "QT95250", "QC166", "QT166", "QT95161")
    offset = 0
    for action in sequence:
        if action not in actions[offset:]:
            raise ValueError(f"Missing or out-of-order main-route action: {action}")
        offset = actions.index(action, offset) + 1
    # GuideLime applies GG/GL to the whole chapter. Check every chapter with
    # hand-authored routing in this stretch, including both sides of each split.
    covered = {file for file, _, _ in chapter_interval(ordered, "[QT96627]", "[QT240]")}
    for file, _, _, _, lines in ordered.values():
        if file not in covered:
            continue
        if "[GG OFF][GL OFF]" not in lines or any("[GG ON]" in line or "[GL ON]" in line for line in lines):
            raise ValueError(f"{file}: automatic coordinates can override authored waypoints or point outside an instance")


def grey_estimates(chapters, levels):
    # Historical quest-specific green range from CMaNGOS, src/game/Tools/Formulas.h,
    # GetQuestGreenRange. Questie's QuestieLib.lua uses gap > range to estimate grey.
    # Forever's native per-quest result can disagree. Estimates cover the chapter
    # bounds; they do not predict an exact character level for each turn-in.
    for file, low, high, _, lines in chapters.values():
        for number, line in enumerate(lines, 1):
            for action, raw_id in QUEST.findall(line):
                if action != "T":
                    continue
                quest = int(raw_id)
                level = levels[quest]
                if level <= 0:  # Scaling quests have no fixed forecast.
                    continue
                for player in range(1, high + 1):
                    if player - level > HISTORICAL_GREEN_RANGES[player // 5]:
                        yield (file, number, quest, level, player, low, high)
                        break


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--addon", type=Path, default=Path("Guidelime_FureurSolo"))
    parser.add_argument("--show-forecasts", action="store_true",
                        help="Print possible historical-grey turn-ins at the chapter bounds")
    args = parser.parse_args()
    chapters = load_chapters(args.addon)
    ordered = main_chapters(chapters)
    print(f"{check_elwynn_waypoints(ordered)} authored waypoints checked from Sam's camp in Elwynn "
          "through the first Sentinel Hill deliveries.")
    check_tram_transition(ordered)
    check_first_darkshore_visit(chapters, ordered)
    check_required_dungeons(ordered)
    early_westfall = next((lines for _, _, _, _, lines in ordered.values() if any("[QA1667]" in row for row in lines)), None)
    if not early_westfall: raise ValueError("Missing Haggard and Westfall chapter")
    checks = ("[QA97926]", "[QA399]", "[QT36]", "[QC399]", "[QA6181]", "[QT6281]", "[QT399]", "[QT6261]")
    locations = [next((i for i, row in enumerate(early_westfall) if tag in row), -1) for tag in checks]
    if -1 in locations or locations != sorted(locations):
        raise ValueError("Humble Beginnings must be picked up with Making Do, looted before couriers and handed in on Stormwind return")
    level20 = next((lines for _, _, _, _, lines in ordered.values() if any("[QT3765]" in row for row in lines)), None)
    if not level20: raise ValueError("Missing Auberdine level-20 transit")
    for quest in (4725,4727,4728,4730,4731,4732,4733):
        if not any(f"[QA{quest}]" in row for row in level20) or not any(f"[QT{quest}]" in row for row in level20):
            raise ValueError(f"Missing beached quest #{quest}")
    if not any("[QC1002]" in row for row in level20) or not any("[QT1002]" in row for row in level20):
        raise ValueError("Missing delayed Buzzbox 323 completion")
    courier = chapter_interval(ordered, "[QA97914]", "[QT97926]")
    actions = [f"Q{a}{q}" for _, _, row in courier for a, q in QUEST.findall(row) if q in ("97914", "97926")]
    if actions != ["QA97914", "QT97914", "QA97926", "QT97926"]:
        raise ValueError(f"Courier order incorrect: {actions}")
    check_dun_morogh_drops(chapters, ordered)
    # The old Loch supplement stays available by name exclusively for upgrades.
    legacy = chapters.pop("12-18 Renfort au Loch Modan", None)
    if not legacy or legacy[3] not in ordered or any(QUEST.search(line) for line in legacy[4]):
        raise ValueError("The legacy Loch chapter must return to the main route")
    destination = "\n".join(ordered[legacy[3]][4])
    if "[QT237]" not in destination or "[QT301]" not in destination:
        raise ValueError("The legacy Loch chapter must rejoin the second Loch Modan visit")
    pickup_windows = {f"{file}:{number}" for file, _, _, _, lines in chapters.values()
                      for number, line in enumerate(lines, 1) if "[OC]" in line and "[QA" in line}
    alternate_pickups = alternate_item_pickups(chapters)
    levels = load_levels(args.addon)
    requirements = load_prerequisites(levels.keys())
    issues = defaultdict(set)
    quest_ids = set()
    seen_chapters = set()
    path_count = 0
    for path, events in routes(chapters, next(iter(ordered))):
        path_count += 1
        seen_chapters.update(path)
        quest_ids.update(e[1] for e in events)
        for issue in validate(events, True, requirements, pickup_windows, alternate_pickups):
            issues[issue].add("required steps only")
        # The player can skip Wizbang, turn in only the legs, or use both boxes.
        for skipped_boxes in ((983, 1001, 1002), (1001, 1002), (1002,), ()):
            chosen = (event for event in events if event[1] not in skipped_boxes)
            for issue in validate(chosen, False, requirements, pickup_windows, alternate_pickups):
                issues[issue].add(f"Darkshore Buzzbox quests skipped: {list(skipped_boxes)}")
        # The map can be missed, handed in alone, or followed by Durgen's
        # optional head quest. Independently, the keg is missed or handed in.
        for map_quests in ((), (96391,), (96391, 96393)):
            for keg_quests in ((), (95213,)):
                taken = {*map_quests, *keg_quests}
                skipped = DUN_MOROGH_LOOT_QUESTS - taken
                chosen = (event for event in events if event[1] not in skipped)
                for issue in validate(chosen, False, requirements, pickup_windows, alternate_pickups):
                    issues[issue].add(f"Dun Morogh loot quests taken: {sorted(taken)}")
    if set(chapters) != seen_chapters:
        raise ValueError("Unreachable chapters: " + ", ".join(sorted(set(chapters) - seen_chapters)))
    missing = quest_ids - levels.keys()
    if missing:
        raise ValueError(f"Missing quest levels: {sorted(missing)}")
    extra = levels.keys() - quest_ids
    if extra:
        raise ValueError(f"Level snapshot has IDs without route steps: {sorted(extra)}")
    forecasts = list(grey_estimates(chapters, levels))
    print(f"{len(chapters)} chapters, {path_count} paths, {len(quest_ids)} unique quest IDs. "
          f"Required route checked separately; {path_count * 6} Dun Morogh loot variants and "
          f"{path_count * 3} Darkshore Buzzbox variants checked.")
    print(f"{len(forecasts)} turn-in lines can reach the historical grey threshold "
          "within their chapter bands. The client determines the actual colour.")
    if args.show_forecasts:
        for file, line, quest, level, first, low, high in forecasts:
            print(f"  {file}:{line}  #{quest} (Q{level})  estimated grey at player "
                  f"{first}, chapter {low}-{high}")
    for issue, modes in sorted(issues.items()):
        print(f"  {issue} [{', '.join(sorted(modes))}]")
    print(f"{len(requirements)} positive prerequisite records checked. {len(issues)} distinct route issues.")
    return int(bool(issues))


if __name__ == "__main__":
    try:
        result = main()
    except (OSError, ValueError) as error:
        print(f"Audit could not run: {error}", file=sys.stderr)
        result = 2
    raise SystemExit(result)
