"""Art vocabulary for Magic Smoke Inc. v2.

Every item, line, facility and research step names the drawing the game uses for it. The drawings
are procedural (game/scripts/art.gd): the same key always draws the same picture, with small
deterministic variations (colours, knob counts…) seeded by the item id. Change a key here, or in
the workbook's icon / machine / theme columns, to re-skin something without touching code.
"""

# ------------------------------------------------------------------ items  (icon archetype)
ITEM_ICON = {
    # materials
    "m_fr4": "laminate", "m_pcb_chem": "bottle", "m_solder": "spool", "m_alu_case": "case_alu",
    "m_plastic_case": "case_plastic", "m_hw_audio": "knobs", "m_wafer": "wafer", "m_fab_chem": "gas_bottle",
    "m_leadframe": "leadframe", "m_ceramic": "powder", "m_wire": "wire_coil", "m_lipo": "battery",
    "m_motor": "motor", "m_frame": "cf_frame", "m_camera": "camera", "m_display": "display",
    "m_psu_hw": "heatsink", "m_radio": "radio", "m_imu": "chip_qfn", "m_lidar": "lidar",
    "m_gearbox": "gearbox", "m_chassis": "chassis", "m_battery_pack": "battery_big", "m_cooling": "fan",
    # components
    "c_pcb2": "pcb:2", "c_pcb6": "pcb:6", "c_pcbhdi": "pcb:10",
    "c_pas_th": "kit_th", "c_pas_smd": "reel:smd", "c_pas_hd": "reel:hd",
    "c_transistor": "chip_to92", "c_opamp": "chip_dip:8", "c_powerfet": "chip_to220", "c_mcu8": "chip_dip:28",
    "c_codec": "chip_qfp:48", "c_mcu32": "chip_qfp:64", "c_arm64": "chip_soc", "c_dram_retro": "chip_dip:16",
    "c_dram": "chip_fbga",
    # audio
    "a_fuzz": "pedal:fuzz", "a_od": "pedal:od", "a_synth": "synth:mini", "a_amp": "amp_head",
    "a_poly": "synth:poly", "a_iface": "audio_iface", "a_monitor": "monitors", "a_dsp": "modeller",
    "a_console": "console",
    # drones & robotics
    "d_fc": "board:fc", "d_esc": "board:esc", "d_racer": "drone:racer", "d_gimbal": "gimbal",
    "d_armctl": "controller_box", "d_mapper": "drone:mapper", "d_delivery": "drone:delivery",
    "d_arm": "robot_arm", "d_amr": "amr",
    # computers
    "k_devboard": "board:dev", "k_logic": "logic_analyser", "k_retro": "retro_computer", "k_sbc": "board:sbc",
    "k_ipc": "ipc", "k_router": "router", "k_laptop": "board:laptop", "k_server": "server",
    "k_ws": "workstation",
    # PCB
    "p_proto": "pcb:1", "p_stencil": "stencil", "p_flex": "flex_pcb", "p_mcpcb": "mcpcb",
    "p_rigidflex": "rigidflex", "p_substrate": "substrate",
    # passives
    "v_wirewound": "resistor_ww", "v_inductor": "toroid", "v_thickfilm": "resistor_sip", "v_film": "film_cap",
    "v_ferrite": "ferrite", "v_polycap": "polycap",
    # memory
    "r_moscap": "die:dots", "r_cells": "die:cells", "r_photodiode": "die:photo", "r_1103": "chip_dip:18",
    "r_sram": "chip_dip:28w", "r_dimm": "dimm", "r_lpddr": "chip_fbga:stack",
    # semis
    "s_diode": "diode_solar", "s_fpga": "chip_bga", "s_pmic": "chip_qfn",
}

# ------------------------------------------------------------------ lines  (machine archetype)
LINE_MACHINE = {
    ("audio", 0, 1): "workbench_solder", ("audio", 0, 2): "workbench_solder", ("audio", 0, 3): "workbench_kit",
    ("audio", 1, 1): "workbench_mech", ("audio", 1, 2): "pnp_desktop", ("audio", 1, 3): "reflow_oven",
    ("audio", 2, 1): "assembly_line", ("audio", 2, 2): "smt_line", ("audio", 2, 3): "smt_line",
    ("drones", 0, 1): "reflow_toaster", ("drones", 0, 2): "reflow_toaster", ("drones", 0, 3): "workbench_mech",
    ("drones", 1, 1): "cnc", ("drones", 1, 2): "pnp_desktop", ("drones", 1, 3): "assembly_line",
    ("drones", 2, 1): "assembly_line", ("drones", 2, 2): "robot_cell", ("drones", 2, 3): "robot_cell",
    ("compute", 0, 1): "reflow_toaster", ("compute", 0, 2): "workbench_solder", ("compute", 0, 3): "workbench_kit",
    ("compute", 1, 1): "pnp_desktop", ("compute", 1, 2): "workbench_mech", ("compute", 1, 3): "reflow_oven",
    ("compute", 2, 1): "smt_line", ("compute", 2, 2): "assembly_line", ("compute", 2, 3): "robot_cell",
    ("pcb", 0, 1): "etch_tank", ("pcb", 0, 2): "laser_cutter", ("pcb", 0, 3): "uv_exposure",
    ("pcb", 1, 1): "cnc", ("pcb", 1, 2): "lamination_press", ("pcb", 1, 3): "plating_line",
    ("pcb", 2, 1): "laser_drill", ("pcb", 2, 2): "lamination_press", ("pcb", 2, 3): "laser_drill",
    ("passives", 0, 1): "winding_machine", ("passives", 0, 2): "winding_machine", ("passives", 0, 3): "reel_packer",
    ("passives", 1, 1): "screen_printer", ("passives", 1, 2): "winding_machine", ("passives", 1, 3): "reel_packer",
    ("passives", 2, 1): "press_kiln", ("passives", 2, 2): "wet_bench", ("passives", 2, 3): "reel_packer",
    ("memory", 0, 1): "tube_furnace", ("memory", 0, 2): "microscope_stepper", ("memory", 0, 3): "spin_coater",
    ("memory", 1, 1): "stepper", ("memory", 1, 2): "wet_bench", ("memory", 1, 3): "sputter",
    ("memory", 2, 1): "fab_bay", ("memory", 2, 2): "smt_line", ("memory", 2, 3): "fab_bay",
    ("semis", 0, 1): "tube_furnace", ("semis", 0, 2): "dlp_litho", ("semis", 0, 3): "sputter",
    ("semis", 1, 1): "stepper", ("semis", 1, 2): "probe_station", ("semis", 1, 3): "implanter",
    ("semis", 2, 1): "fab_bay", ("semis", 2, 2): "implanter", ("semis", 2, 3): "fab_bay",
}

# ------------------------------------------------------------------ facilities  (theme, QA station, shipping)
FACILITY_ART = {
    ("audio", 0): ("garage", "qa_bench", "ship_cart"), ("audio", 1): ("workshop", "qa_aoi", "ship_van"),
    ("audio", 2): ("factory", "qa_tester", "ship_truck"),
    ("drones", 0): ("garage", "qa_bench", "ship_cart"), ("drones", 1): ("workshop", "qa_aoi", "ship_van"),
    ("drones", 2): ("factory", "qa_xray", "ship_truck"),
    ("compute", 0): ("bedroom", "qa_bench", "ship_cart"), ("compute", 1): ("workshop", "qa_aoi", "ship_van"),
    ("compute", 2): ("factory", "qa_tester", "ship_truck"),
    ("pcb", 0): ("homelab", "qa_bench", "ship_cart"), ("pcb", 1): ("proto_shop", "qa_aoi", "ship_van"),
    ("pcb", 2): ("pcb_plant", "qa_xray", "ship_truck"),
    ("passives", 0): ("workbench", "qa_bench", "ship_cart"), ("passives", 1): ("industrial", "qa_tester", "ship_van"),
    ("passives", 2): ("ceramic_plant", "qa_tester", "ship_truck"),
    ("memory", 0): ("shed", "qa_probe", "ship_cart"), ("memory", 1): ("cleanroom", "qa_probe", "ship_van"),
    ("memory", 2): ("fab", "qa_tester", "ship_truck"),
    ("semis", 0): ("garage_fab", "qa_probe", "ship_cart"), ("semis", 1): ("cleanroom", "qa_probe", "ship_van"),
    ("semis", 2): ("fab", "qa_tester", "ship_truck"),
}

# ------------------------------------------------------------------ research  ("m:<machine>" or "i:<icon>")
RESEARCH_ICON = {
    "audio": ["i:solder", "i:scope", "i:box", "i:rack", "i:code", "m:reflow_oven", "i:meter", "i:moon",
              "i:chip", "i:wave", "m:smt_line", "i:robot"],
    "drones": ["i:pid", "i:code", "i:box", "i:battery", "i:camera", "i:frame", "i:flag", "i:moon",
               "i:eye", "i:shield", "i:fleet", "i:robot"],
    "compute": ["i:code", "i:scope", "i:book", "i:rack", "i:wave", "i:terminal", "i:jig", "i:moon",
                "i:wave", "i:fan", "i:chip", "i:robot"],
    "pcb": ["i:iron", "m:etch_tank", "i:rivet", "m:etch_tank", "m:uv_exposure", "m:plating_line", "i:probe", "i:moon",
            "m:laser_drill", "i:laser", "m:lamination_press", "i:robot"],
    "passives": ["i:jig", "i:sort", "i:toroid", "i:clock", "m:screen_printer", "i:furnace", "i:laser", "i:moon",
                 "i:layers", "m:press_kiln", "m:reel_packer", "i:robot"],
    "memory": ["i:diamond", "m:tube_furnace", "m:microscope_stepper", "m:spin_coater", "i:flask", "m:tube_furnace",
               "m:sputter", "i:clock", "i:trench", "m:stepper", "m:implanter", "i:robot"],
    "semis": ["i:flask", "m:tube_furnace", "m:dlp_litho", "m:sputter", "i:layers", "i:chip", "m:probe_station", "i:moon",
              "i:code", "m:implanter", "i:polish", "i:robot"],
}


def check(g):
    """Every item, line, facility and research step must have art keys."""
    missing = [i["item_id"] for i in g["items"] if i["item_id"] not in ITEM_ICON]
    missing += [l["line_id"] for l in g["lines"] if (l["spec_id"], l["tier"], l["slot"]) not in LINE_MACHINE]
    missing += [f"{f['spec_id']}:{f['tier']}" for f in g["facilities"] if (f["spec_id"], f["tier"]) not in FACILITY_ART]
    assert not missing, missing


def apply(g):
    check(g)
    for it in g["items"]:
        it["icon"] = ITEM_ICON[it["item_id"]]
    for l in g["lines"]:
        l["machine"] = LINE_MACHINE[(l["spec_id"], l["tier"], l["slot"])]
    for f in g["facilities"]:
        f["theme"], f["qa_art"], f["ship_art"] = FACILITY_ART[(f["spec_id"], f["tier"])]
    for r in g["research"]:
        r["icon"] = RESEARCH_ICON[r["spec_id"]][int(r["rid"][1:]) - 1]
    return g
