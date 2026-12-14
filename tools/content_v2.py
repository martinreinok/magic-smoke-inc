"""Magic Smoke Inc. v2 content: specializations, items, bills of materials, research.

Everything here is game content written to be true to practice. Prices are approximate
2026 euro prices: `sell` = ex-factory/wholesale price a producer gets, `buy` = what a small
company pays a distributor for the same part (the outsourcing price). Volumes are game-scaled.
"""

# ----------------------------------------------------------------------------- materials
# Always outsourced in this version (future expansions: metals, plastics, chemicals, ...).
MATERIALS = [
    # id, name, buy €, family (future expansion), note
    ("m_fr4", "Copper-clad FR-4 laminate (per board)", 1.20, "Composites", "Glass-fibre epoxy sheet with 35 µm copper foil."),
    ("m_pcb_chem", "Etchant & plating chemistry (per board)", 0.30, "Chemicals", "Ferric chloride or cupric chloride etchant, plating baths."),
    ("m_solder", "Solder & flux (per board)", 0.25, "Metals", "SAC305 lead-free alloy: 96.5% tin, 3% silver, 0.5% copper."),
    ("m_alu_case", "Aluminium enclosure", 9.00, "Metals", "Die-cast enclosure, drilled and powder-coated."),
    ("m_plastic_case", "Injection-moulded case", 3.00, "Plastics", "ABS or PC/ABS shell."),
    ("m_hw_audio", "Footswitch, jacks, pots & knobs", 12.00, "Electromechanical", "The parts you touch; often the most expensive part of a pedal."),
    ("m_wafer", "Silicon wafer area (per die)", 0.10, "Silicon", "Share of a prime 100 mm wafer, single-side polished."),
    ("m_fab_chem", "Fab chemicals & gases (per die)", 0.04, "Chemicals", "Photoresist, developer, buffered HF, DMSO, spin-on dopant, argon."),
    ("m_leadframe", "Lead frame & mould compound (per chip)", 0.03, "Metals", "Package that turns a bare die into a part you can solder."),
    ("m_ceramic", "Ceramic powders & pastes (per kit)", 0.18, "Ceramics", "Barium titanate for capacitors, ruthenium oxide paste for resistors."),
    ("m_wire", "Magnet wire, leads & cores (per kit)", 0.12, "Metals", "Enamelled copper wire, ferrite cores, tinned leads."),
    ("m_lipo", "LiPo battery pack", 16.00, "Chemistry", "4S lithium-polymer pack."),
    ("m_motor", "Brushless motor", 7.00, "Electromechanical", "2207-size outrunner for 5-inch drones."),
    ("m_frame", "Carbon-fibre frame", 9.00, "Composites", "3K carbon plates, CNC-cut."),
    ("m_camera", "FPV camera module", 12.00, "Optoelectronics", "CMOS sensor and lens."),
    ("m_display", "Display panel", 20.00, "Optoelectronics", "IPS LCD with touch."),
    ("m_psu_hw", "Heatsink & PSU hardware", 7.50, "Metals", "Extruded aluminium heatsink, transformer, mains inlet."),
    ("m_radio", "2.4 GHz radio module", 4.50, "RF", "Transceiver module with antenna."),
    ("m_imu", "MEMS IMU sensor", 2.60, "MEMS", "6-axis accelerometer and gyroscope."),
    ("m_lidar", "LiDAR sensor", 180.00, "Optoelectronics", "2D scanning laser rangefinder."),
    ("m_gearbox", "Servo gearbox", 35.00, "Mechanical", "Harmonic or planetary reducer."),
    ("m_chassis", "Robot chassis & wheels", 220.00, "Metals", "Welded steel frame with drive wheels."),
    ("m_battery_pack", "Li-ion battery pack (robot)", 140.00, "Chemistry", "48 V LiFePO4 pack."),
    ("m_cooling", "Cooling assembly", 40.00, "Metals", "Heat pipes, vapour chamber, fans."),
]

# ----------------------------------------------------------------------------- specializations
SPECS = [
    ("audio", "Audio Electronics", "End products", "Pedals, synths, amps and mixing consoles.",
     "Low-cost start; parts are cheap but you buy many kinds."),
    ("drones", "Drones & Robotics", "End products", "Flight controllers, ESCs, racing drones and warehouse robots.",
     "Builds its own controllers and uses them in bigger machines."),
    ("compute", "Computers", "End products", "Dev boards, retro kits, single-board computers and servers.",
     "Hungry for memory and processors; vertical integration pays off most here."),
    ("pcb", "PCB Fabrication", "Components", "Bare circuit boards: from toner-transfer prototypes to HDI.",
     "Everything electronic needs a board; every other company is your customer."),
    ("passives", "Passive Components", "Components", "Resistors, capacitors and inductors, from hand-wound to 01005 MLCCs.",
     "Tiny parts, enormous volumes."),
    ("memory", "Memory (DRAM)", "Components", "From a 5×4-cell test array in a shed cleanroom to DDR4 chips.",
     "Starts like Dr. Semiconductor's shed fab; memory is in short supply in 2026."),
    ("semis", "Semiconductors & Processors", "Components", "Transistors, op-amps, microcontrollers: a garage fab grows up.",
     "Follows Sam Zeloof's garage chips; ARM64 SoCs stay out of reach in this version."),
]

FACILITY_NAMES = {
    "audio": ["Garage", "Workshop", "Factory"],
    "drones": ["Garage", "Workshop", "Factory"],
    "compute": ["Spare bedroom", "Workshop", "Factory"],
    "pcb": ["Homelab", "Prototype shop", "PCB plant"],
    "passives": ["Workbench", "Thick-film line", "MLCC plant"],
    "memory": ["Shed cleanroom", "Pilot line", "DRAM fab"],
    "semis": ["Garage fab", "Pilot line (5 µm)", "Fab (180 nm)"],
}

FACILITY_STORY = {
    "audio": ["A borrowed iron and a school full of kids who want pedals.",
              "Rudi judges your joints. Amps start humming on the bench.",
              "Pick-and-place lines, an anechoic room and a lot of faders."],
    "drones": ["A soldering mat covered in props and tiny screws.",
               "A netted flight cage and a shelf of LiPo bags.",
               "Fleets of delivery drones and robots in a test warehouse."],
    "compute": ["Kits on the bed, a logic analyser on the desk.",
                "Impedance-controlled boards and a Linux build server.",
                "Thermal chambers, server racks and signal-integrity labs."],
    "pcb": ["A laser printer, a clothes iron and a tray of ferric chloride.",
            "UV exposure, a drill and a plating bath that smells like money.",
            "Lamination presses and laser drills running around the clock."],
    "passives": ["Winding jigs and a drawer full of colour-coded resistors.",
                 "A screen printer and a belt furnace at 850 °C.",
                 "Tape casters and kilns turning ceramic into billions of MLCCs."],
    "memory": ["A Class-100 cleanroom in a backyard shed. Tube furnace, homemade sputterer, microscope stepper.",
               "A second-hand pilot line making memory for retro computers.",
               "A real DRAM fab with trench capacitors and steppers."],
    "semis": ["A tube furnace, a hotplate, a DLP projector and a vacuum chamber in a garage.",
              "A 5 µm pilot line with polysilicon gates and a wire bonder.",
              "A 180 nm fab: ion implanters, CMP and standard-cell libraries."],
}

# ----------------------------------------------------------------------------- items
# Components that companies can make AND buy. producer=(spec, tier) or None (not makeable yet).
#   id, name, sell €, buy €, producer, unit note
COMPONENTS = [
    ("c_pcb2", "2-layer PCB", 1.10, 2.60, ("pcb", 0), "Double-sided FR-4 board with plated vias."),
    ("c_pcb6", "6-layer PCB", 4.00, 9.50, ("pcb", 1), "Laminated multilayer board, impedance controlled."),
    ("c_pcbhdi", "HDI PCB (10-layer, microvias)", 14.00, 34.00, ("pcb", 2), "Laser-drilled microvias, sequential build-up."),
    ("c_pas_th", "Through-hole passive kit (40 parts)", 0.40, 1.10, ("passives", 0), "Resistors, film capacitors, inductors."),
    ("c_pas_smd", "SMD passive kit, 0402 (120 parts)", 0.95, 2.50, ("passives", 1), "Thick-film resistors and MLCCs on tape."),
    ("c_pas_hd", "High-density passive kit, 01005 (400 parts)", 2.60, 6.80, ("passives", 2), "Tiny MLCCs for phones, laptops and consoles."),
    ("c_transistor", "Discrete MOSFET", 0.09, 0.28, ("semis", 0), "One transistor in a small package."),
    ("c_opamp", "Dual op-amp IC", 0.22, 0.65, ("semis", 0), "Two differential amplifiers on one die."),
    ("c_powerfet", "Power MOSFET", 0.35, 0.95, ("semis", 1), "Vertical power transistor for motor drives and amps."),
    ("c_mcu8", "8-bit microcontroller", 0.55, 1.50, ("semis", 1), "CPU, flash and RAM on one 5 µm-era chip."),
    ("c_codec", "Audio codec (24-bit ADC/DAC)", 1.30, 3.40, ("semis", 1), "Delta-sigma converters plus filters."),
    ("c_mcu32", "32-bit Cortex-M microcontroller", 1.60, 4.20, ("semis", 2), "180 nm microcontroller with USB and DSP."),
    ("c_arm64", "ARM64 application processor (SoC)", 12.00, 32.00, None, "Needs a leading-edge fab: outsourced in this version."),
    ("c_dram_retro", "4164 64-kbit DRAM (retro)", 1.40, 3.60, ("memory", 1), "Drop-in replacement for 1980s home computers."),
    ("c_dram", "4 Gb DDR4 DRAM chip", 3.40, 8.40, ("memory", 2), "Priced high in the 2026 memory shortage."),
]

# Product lines: (spec, tier, slot, item id, name, sell €, BOM {item: qty}, learning note)
# Sell price for products is the wholesale price; outsourcing price = sell × 1.5.
L = []
def line(spec, tier, slot, iid, name, sell, bom, note):
    L.append(dict(spec=spec, tier=tier, slot=slot, item=iid, name=name, sell=sell, bom=bom, note=note))

# Audio
line("audio", 0, 1, "a_fuzz", "Fuzz pedal", 65, {"c_pcb2": 1, "c_pas_th": 1, "c_transistor": 2, "m_hw_audio": 1, "m_alu_case": 1, "m_solder": 1},
     "A fuzz clips the guitar signal hard with two transistors in a feedback loop.")
line("audio", 0, 2, "a_od", "Overdrive pedal", 75, {"c_pcb2": 1, "c_pas_th": 2, "c_opamp": 1, "m_hw_audio": 1, "m_alu_case": 1, "m_solder": 1},
     "Diodes in an op-amp's feedback path give soft clipping.")
line("audio", 0, 3, "a_synth", "Mini synth kit", 95, {"c_pcb2": 1, "c_pas_th": 3, "c_mcu8": 1, "c_opamp": 2, "m_hw_audio": 2, "m_plastic_case": 1, "m_solder": 1},
     "A microcontroller generates waveforms; op-amps filter them.")
line("audio", 1, 1, "a_amp", "Valve-style amp head", 420, {"c_pcb6": 2, "c_pas_smd": 3, "c_powerfet": 6, "c_opamp": 4, "m_psu_hw": 2, "m_alu_case": 2, "m_hw_audio": 3},
     "MOSFET power stages imitate valve compression without the valves.")
line("audio", 1, 2, "a_poly", "Polyphonic synthesizer", 620, {"c_pcb6": 3, "c_pas_smd": 4, "c_mcu32": 2, "c_codec": 2, "c_opamp": 8, "m_hw_audio": 6, "m_plastic_case": 2},
     "Each voice is a DSP oscillator; codecs turn numbers back into sound.")
line("audio", 1, 3, "a_iface", "USB audio interface", 160, {"c_pcb6": 1, "c_pas_smd": 2, "c_codec": 2, "c_mcu32": 1, "c_opamp": 4, "m_hw_audio": 2, "m_alu_case": 1},
     "Low-noise preamps feed 24-bit converters; USB Audio Class needs no driver.")
line("audio", 2, 1, "a_monitor", "Active studio monitors (pair)", 380, {"c_pcb6": 2, "c_pas_smd": 4, "c_mcu32": 2, "c_codec": 2, "c_powerfet": 8, "m_psu_hw": 2, "m_plastic_case": 2},
     "Class-D amplifiers switch at hundreds of kHz; DSP corrects the speaker's response.")
line("audio", 2, 2, "a_dsp", "Guitar modeller (DSP)", 820, {"c_pcbhdi": 1, "c_pas_hd": 2, "c_arm64": 1, "c_dram": 2, "c_codec": 2, "m_display": 1, "m_hw_audio": 6, "m_alu_case": 1},
     "Neural models of real amps run on an ARM64 processor.")
line("audio", 2, 3, "a_console", "Digital mixing console", 2400, {"c_pcbhdi": 4, "c_pas_hd": 6, "c_arm64": 1, "c_dram": 4, "c_codec": 16, "c_mcu32": 4, "m_display": 1, "m_hw_audio": 20, "m_alu_case": 4},
     "Sixteen channels of converters, motorised faders and a real-time mix engine.")
# Drones
line("drones", 0, 1, "d_fc", "FPV flight controller", 30, {"c_pcb2": 1, "c_pas_smd": 1, "c_mcu32": 1, "m_imu": 1, "m_solder": 1},
     "A PID loop reads the gyro thousands of times a second and corrects the motors.")
line("drones", 0, 2, "d_esc", "4-in-1 ESC", 38, {"c_pcb2": 1, "c_pas_smd": 1, "c_powerfet": 12, "c_mcu8": 1, "m_solder": 1},
     "Three half-bridges per motor switch current in sequence to spin a brushless motor.")
line("drones", 0, 3, "d_racer", "5-inch racing drone", 320, {"d_fc": 1, "d_esc": 1, "m_motor": 4, "m_frame": 1, "m_lipo": 1, "m_camera": 1, "m_radio": 1},
     "Your own flight controller and ESC fly it: the first internal supply chain.")
line("drones", 1, 1, "d_gimbal", "3-axis camera gimbal", 210, {"c_pcb6": 1, "c_pas_smd": 2, "c_mcu32": 1, "c_powerfet": 6, "m_imu": 2, "m_motor": 3, "m_plastic_case": 1},
     "Brushless motors hold the camera still using the IMU's angle estimate.")
line("drones", 1, 2, "d_armctl", "Robot arm controller", 260, {"c_pcb6": 2, "c_pas_smd": 3, "c_mcu32": 2, "c_powerfet": 18, "m_psu_hw": 1, "m_alu_case": 1},
     "Field-oriented control drives six joint motors smoothly.")
line("drones", 1, 3, "d_mapper", "Mapping drone", 1150, {"d_fc": 1, "d_esc": 1, "c_pcb6": 1, "c_arm64": 1, "c_dram": 2, "m_motor": 4, "m_frame": 1, "m_lipo": 2, "m_camera": 2, "m_radio": 1},
     "Overlapping photos become a 3D map (photogrammetry) on an ARM64 companion computer.")
line("drones", 2, 1, "d_delivery", "Delivery drone", 2400, {"d_fc": 2, "d_esc": 2, "c_pcbhdi": 1, "c_arm64": 1, "c_dram": 4, "c_pas_hd": 2, "m_motor": 8, "m_frame": 2, "m_lipo": 4, "m_camera": 4, "m_radio": 2},
     "Redundant flight controllers and computer-vision landing.")
line("drones", 2, 2, "d_arm", "Collaborative robot arm", 4800, {"d_armctl": 1, "c_pcb6": 2, "c_mcu32": 6, "c_pas_smd": 6, "m_gearbox": 6, "m_motor": 6, "m_psu_hw": 2, "m_alu_case": 4},
     "Torque sensing lets the arm stop when it touches a person.")
line("drones", 2, 3, "d_amr", "Warehouse robot (AMR)", 6200, {"d_armctl": 1, "c_pcbhdi": 2, "c_arm64": 2, "c_dram": 8, "c_pas_hd": 4, "m_lidar": 2, "m_chassis": 1, "m_battery_pack": 1, "m_camera": 4},
     "LiDAR and SLAM let it map the warehouse and plan routes.")
# Computers
line("compute", 0, 1, "k_devboard", "Microcontroller dev board", 18, {"c_pcb2": 1, "c_pas_smd": 1, "c_mcu32": 1, "m_solder": 1},
     "A bootloader lets you flash new firmware over USB.")
line("compute", 0, 2, "k_logic", "USB logic analyser", 26, {"c_pcb2": 1, "c_pas_smd": 1, "c_mcu32": 1, "c_opamp": 2, "m_plastic_case": 1, "m_solder": 1},
     "Samples digital signals millions of times a second to decode buses.")
line("compute", 0, 3, "k_retro", "Retro computer kit (64 KB)", 110, {"c_pcb2": 1, "c_pas_th": 3, "c_mcu8": 1, "c_dram_retro": 8, "m_plastic_case": 1, "m_hw_audio": 1, "m_solder": 1},
     "Eight 4164 chips make 64 KB, just like a 1982 home computer.")
line("compute", 1, 1, "k_sbc", "Single-board computer", 140, {"c_pcb6": 1, "c_pas_smd": 3, "c_arm64": 1, "c_dram": 2, "c_mcu32": 1, "m_solder": 1},
     "An ARM64 SoC with two DRAM chips runs a full Linux system.")
line("compute", 1, 2, "k_ipc", "Industrial PC", 520, {"c_pcb6": 2, "c_pas_smd": 4, "c_arm64": 1, "c_dram": 4, "c_mcu32": 2, "m_psu_hw": 1, "m_alu_case": 2, "m_cooling": 1},
     "Fanless, wide-temperature computers for factories.")
line("compute", 1, 3, "k_router", "Network router", 140, {"c_pcb6": 1, "c_pas_smd": 3, "c_arm64": 1, "c_dram": 2, "m_radio": 2, "m_plastic_case": 1},
     "Routing tables and Wi-Fi radios on one board.")
line("compute", 2, 1, "k_laptop", "Laptop mainboard", 520, {"c_pcbhdi": 1, "c_pas_hd": 4, "c_arm64": 1, "c_dram": 8, "c_mcu32": 2, "m_cooling": 1},
     "Ten-layer HDI board with soldered-down memory.")
line("compute", 2, 2, "k_server", "Edge AI server node", 2600, {"c_pcbhdi": 3, "c_pas_hd": 10, "c_arm64": 4, "c_dram": 32, "c_mcu32": 4, "m_cooling": 2, "m_psu_hw": 2, "m_alu_case": 2},
     "Four processors and 128 GB of memory in one rack unit.")
line("compute", 2, 3, "k_ws", "Engineering workstation", 1700, {"c_pcbhdi": 2, "c_pas_hd": 6, "c_arm64": 2, "c_dram": 16, "c_mcu32": 2, "m_cooling": 2, "m_display": 2, "m_alu_case": 2},
     "The kind of machine your engineers lay out boards on.")
# PCB fabrication
line("pcb", 0, 1, "p_proto", "Single-sided prototype board", 0.9, {"m_fr4": 0.2, "m_pcb_chem": 0.4},
     "Toner from a laser printer is ironed onto copper, then the bare copper is etched away.")
line("pcb", 0, 3, "c_pcb2", "2-layer PCB", 1.10, {"m_fr4": 0.3, "m_pcb_chem": 0.6},
     "Holes are drilled and plated so both copper sides connect.")
line("pcb", 0, 2, "p_stencil", "Laser-cut solder stencil", 6.0, {"m_fr4": 0.2, "m_pcb_chem": 1},
     "A thin stainless sheet with an opening for every pad.")
line("pcb", 1, 3, "c_pcb6", "6-layer PCB", 4.00, {"m_fr4": 1.0, "m_pcb_chem": 2},
     "Inner layers are etched first, then pressed together with prepreg under heat.")
line("pcb", 1, 2, "p_flex", "Flex PCB", 3.20, {"m_fr4": 0.6, "m_pcb_chem": 2},
     "Copper on polyimide film bends without breaking.")
line("pcb", 1, 1, "p_mcpcb", "Aluminium-core LED board", 1.80, {"m_fr4": 0.5, "m_pcb_chem": 1},
     "A metal core pulls heat away from high-power LEDs.")
line("pcb", 2, 3, "c_pcbhdi", "HDI PCB (10-layer, microvias)", 14.00, {"m_fr4": 3, "m_pcb_chem": 6},
     "Lasers drill 100 µm microvias between thin build-up layers.")
line("pcb", 2, 2, "p_rigidflex", "Rigid-flex PCB", 11.00, {"m_fr4": 2, "m_pcb_chem": 5},
     "Rigid sections joined by flexible layers: no connectors needed.")
line("pcb", 2, 1, "p_substrate", "IC package substrate", 5.50, {"m_fr4": 0.8, "m_pcb_chem": 4},
     "The tiny board inside a chip package that fans out the die's pads.")
# Passive components
line("passives", 0, 1, "v_wirewound", "Wire-wound power resistors", 0.30, {"m_wire": 0.5},
     "Resistance wire wound on a ceramic core handles watts of heat.")
line("passives", 0, 3, "c_pas_th", "Through-hole passive kit (40 parts)", 0.40, {"m_wire": 1, "m_ceramic": 0.3},
     "Colour bands encode the value: brown-black-red = 1 kΩ.")
line("passives", 0, 2, "v_inductor", "Hand-wound toroid inductors", 0.55, {"m_wire": 1.5},
     "Inductance grows with the square of the number of turns.")
line("passives", 1, 1, "v_thickfilm", "Thick-film resistor arrays", 0.20, {"m_ceramic": 0.4},
     "Ruthenium-oxide paste is screen-printed on alumina and fired at 850 °C.")
line("passives", 1, 3, "c_pas_smd", "SMD passive kit, 0402 (120 parts)", 0.95, {"m_ceramic": 1, "m_wire": 0.2},
     "An 0402 part is 1.0 × 0.5 mm.")
line("passives", 1, 2, "v_film", "Film capacitors", 0.35, {"m_wire": 0.6, "m_ceramic": 0.1},
     "Metallised polypropylene film heals itself after small breakdowns.")
line("passives", 2, 3, "c_pas_hd", "High-density passive kit, 01005 (400 parts)", 2.60, {"m_ceramic": 2.5},
     "An 01005 MLCC is 0.4 × 0.2 mm: a phone holds about a thousand.")
line("passives", 2, 1, "v_ferrite", "Ferrite chip beads", 0.25, {"m_ceramic": 0.5, "m_wire": 0.2},
     "Lossy at high frequency: they turn noise into heat.")
line("passives", 2, 2, "v_polycap", "Polymer capacitors", 0.60, {"m_ceramic": 0.4, "m_wire": 0.6},
     "A conductive polymer gives very low ESR for CPU power rails.")
# Memory (DRAM) — the early process follows Dr. Semiconductor's "Making RAM at Home" (2026)
line("memory", 0, 1, "r_moscap", "MOS capacitor test chips", 18, {"m_wafer": 4, "m_fab_chem": 6},
     "Aluminium on thin oxide on silicon: measure its capacitance against voltage (C-V).")
line("memory", 0, 2, "r_cells", "DRAM test array (5×4 cells)", 120, {"m_wafer": 6, "m_fab_chem": 12, "m_leadframe": 1},
     "20 one-transistor-one-capacitor cells; ~12 pF each, holding charge for ~2 ms before refresh.")
line("memory", 0, 3, "r_photodiode", "Photodiode sensor chips", 6, {"m_wafer": 2, "m_fab_chem": 3, "m_leadframe": 1},
     "A PN junction turns light into current, the first device most home fabs make.")
line("memory", 1, 1, "r_1103", "1 kbit DRAM (1103-class)", 2.20, {"m_wafer": 1.5, "m_fab_chem": 2, "m_leadframe": 1},
     "Intel's 1103 (1970) was the first commercial DRAM; collectors still want them.")
line("memory", 1, 3, "c_dram_retro", "4164 64-kbit DRAM (retro)", 1.40, {"m_wafer": 0.8, "m_fab_chem": 1, "m_leadframe": 1},
     "One transistor and one capacitor per bit, refreshed every few milliseconds.")
line("memory", 1, 2, "r_sram", "62256 32 KB SRAM (retro)", 1.80, {"m_wafer": 1, "m_fab_chem": 1.5, "m_leadframe": 1},
     "Six transistors per bit: no refresh, but four times the area of DRAM.")
line("memory", 2, 3, "c_dram", "4 Gb DDR4 DRAM chip", 3.40, {"m_wafer": 1.2, "m_fab_chem": 2, "m_leadframe": 1},
     "Billions of trench capacitors, refreshed every 64 ms.")
line("memory", 2, 2, "r_dimm", "16 GB DDR4 module", 80, {"c_dram": 4, "c_pcb6": 1, "c_pas_smd": 1, "m_solder": 1},
     "Four of your own chips on a module (double-sided parts in real life).")
line("memory", 2, 1, "r_lpddr", "LPDDR4X mobile DRAM", 4.20, {"m_wafer": 1.2, "m_fab_chem": 2.5, "m_leadframe": 1},
     "Low-voltage DRAM stacked on phone processors.")
# Semiconductors — the early process follows Sam Zeloof's garage fab (2016–2021)
line("semis", 0, 1, "s_diode", "PN diodes & solar cells", 0.16, {"m_wafer": 0.3, "m_fab_chem": 0.5, "m_leadframe": 1},
     "Diffuse phosphorus into p-type silicon and you have a junction.")
line("semis", 0, 2, "c_transistor", "Discrete MOSFET", 0.09, {"m_wafer": 0.1, "m_fab_chem": 0.2, "m_leadframe": 1},
     "A gate over thin oxide switches the channel between source and drain.")
line("semis", 0, 3, "c_opamp", "Dual op-amp IC", 0.22, {"m_wafer": 0.2, "m_fab_chem": 0.4, "m_leadframe": 1},
     "Like Zeloof's Z1 (2018): a PMOS dual differential amplifier.")
line("semis", 1, 3, "c_powerfet", "Power MOSFET", 0.35, {"m_wafer": 0.6, "m_fab_chem": 0.6, "m_leadframe": 1},
     "Thousands of cells in parallel carry tens of amps.")
line("semis", 1, 2, "c_mcu8", "8-bit microcontroller", 0.55, {"m_wafer": 0.8, "m_fab_chem": 1, "m_leadframe": 1},
     "A 5 µm CPU core with ROM and RAM, a few thousand transistors.")
line("semis", 1, 1, "c_codec", "Audio codec (24-bit ADC/DAC)", 1.30, {"m_wafer": 1, "m_fab_chem": 1.5, "m_leadframe": 1},
     "Mixed-signal: precise analogue next to noisy digital logic.")
line("semis", 2, 3, "c_mcu32", "32-bit Cortex-M microcontroller", 1.60, {"m_wafer": 1, "m_fab_chem": 2, "m_leadframe": 1},
     "Synthesised from Verilog into standard cells, then into masks.")
line("semis", 2, 1, "s_fpga", "Small FPGA", 6.50, {"m_wafer": 2, "m_fab_chem": 4, "m_leadframe": 1},
     "Lookup tables and switches you can rewire after manufacturing.")
line("semis", 2, 2, "s_pmic", "Power-management IC", 0.75, {"m_wafer": 0.6, "m_fab_chem": 1, "m_leadframe": 1},
     "Buck converters and LDOs that feed processors their rails.")
LINES = L

# ----------------------------------------------------------------------------- research
# 12 per specialization, mapped to the template slots R1..R12 (effects come from the template).
# puzzle: routing | etch | thermal_diffusion | thermal_oxidation
R = {}
def research(spec, nodes):
    R[spec] = nodes

research("audio", [
    ("Lead-free soldering", "routing", "SAC305 melts at about 217 °C, 34 °C hotter than old tin-lead: run the iron near 350 °C and use more flux."),
    ("Signal tracing", "routing", "Follow the audio stage by stage with a probe until the sound disappears: the fault is between the last two points."),
    ("Drop-test packaging", "routing", "Pedals ship in boxes that survive a 1.2 m drop on a corner."),
    ("Burn-in rack", "routing", "Running units for hours catches early failures (the 'bathtub curve') before customers do."),
    ("USB Audio Class firmware", "routing", "Class-compliant devices work on any computer without a driver."),
    ("Reflow profiling", "routing", "Preheat, soak, a short peak about 20–30 °C above the solder's melting point, then cool."),
    ("THD+N test station", "routing", "Total harmonic distortion plus noise below 0.01% is studio grade."),
    ("Night shift", "routing", "A second shift doubles uptime; offline earnings last longer."),
    ("Class-D amplifier design", "routing", "Transistors switch fully on or off, so over 90% of the power reaches the speaker."),
    ("Anechoic measurement", "routing", "A room without echoes lets you measure a speaker's true frequency response."),
    ("SMT line balancing", "routing", "Pick-and-place, reflow and test should all take the same time per board."),
    ("Lights-out testing", "routing", "Automated test cells run overnight with no one there."),
])
research("drones", [
    ("PID loop tuning", "routing", "Proportional reacts to error, integral removes drift, derivative damps overshoot."),
    ("ESC firmware", "routing", "Sensorless motors are commutated by detecting back-EMF on the floating phase."),
    ("Crash-proof packaging", "routing", "Foam cut-outs keep props and arms from snapping in transit."),
    ("Battery storage charging", "routing", "LiPos last longest stored at about 3.8 V per cell."),
    ("Digital FPV video link", "routing", "Digital links trade a little latency for a much clearer picture."),
    ("Carbon frame design", "routing", "Stiff arms move the frame's resonance above the motor noise the gyro filters."),
    ("Flight-test range", "routing", "Every airframe flies a scripted test pattern before shipping."),
    ("Night shift", "routing", "A second shift doubles uptime; offline earnings last longer."),
    ("Computer-vision SLAM", "routing", "Simultaneous localisation and mapping: build a map while locating yourself in it."),
    ("Fail-safe redundancy", "routing", "Two flight controllers vote; if one disagrees, the other takes over."),
    ("Fleet autonomy", "routing", "One operator supervises dozens of robots."),
    ("Lights-out assembly", "routing", "Robots building robots overnight."),
])
research("compute", [
    ("Bootloaders & flashing", "routing", "A small program at reset can rewrite the rest of flash over USB."),
    ("Logic analysis", "routing", "Decoding SPI and I²C frames shows exactly what a chip said."),
    ("Kit documentation", "routing", "Good build guides cut returns in half."),
    ("Burn-in rack", "routing", "Running units for hours catches early failures before customers do."),
    ("DDR length matching", "routing", "DDR data lines must match in length to within a millimetre or bits arrive late."),
    ("Linux board support", "routing", "A device tree tells the kernel what hardware is on the board."),
    ("Production test jigs", "routing", "Spring-loaded pogo pins test every board in seconds."),
    ("Night shift", "routing", "A second shift doubles uptime; offline earnings last longer."),
    ("PCIe Gen4 signal integrity", "routing", "At 16 GT/s, vias and connectors become transmission-line problems."),
    ("Thermal design", "routing", "Every watt has to leave through a heat path; junctions stay below about 105 °C."),
    ("Accelerator integration", "routing", "Matrix engines need memory bandwidth more than raw compute."),
    ("Lights-out testing", "routing", "Automated test cells run overnight with no one there."),
])
research("pcb", [
    ("Toner transfer", "etch", "Laser-printer toner ironed onto copper resists the etchant where the traces should stay."),
    ("Ferric chloride etching", "etch", "Warm, agitated FeCl₃ dissolves bare copper in about 10–20 minutes."),
    ("Riveted vias", "routing", "Hollow rivets join top and bottom copper on a prototype board."),
    ("Batch etching tank", "etch", "A heated, bubbling tank etches many panels at once."),
    ("Dry-film photoresist", "etch", "UV through a film mask hardens the resist; unexposed resist washes off."),
    ("Electroless copper plating", "routing", "Copper deposits chemically on hole walls, then electroplating thickens it."),
    ("Flying-probe test", "routing", "Moving probes check every net for opens and shorts without a fixture."),
    ("Night shift", "routing", "A second shift doubles uptime; offline earnings last longer."),
    ("Laser-drilled microvias", "etch", "A UV laser ablates 100 µm holes through thin dielectric layers."),
    ("Laser direct imaging", "routing", "A laser writes the pattern straight from CAD data: no film masks."),
    ("Sequential build-up", "etch", "HDI boards are built layer by layer, drilling and plating each one."),
    ("Lights-out plant", "routing", "Automated lines run overnight with no one there."),
])
research("passives", [
    ("Winding jig", "routing", "A jig keeps every turn at the same tension, so values stay consistent."),
    ("E-series sorting", "routing", "E12 values (1.0, 1.2, 1.5, 1.8 …) are spaced so ±10% parts cover every value."),
    ("Toroid winding", "routing", "A closed ring core keeps the magnetic field inside, so it radiates little noise."),
    ("Overnight curing", "routing", "Coatings cure while you sleep; offline earnings last longer."),
    ("Thick-film screen printing", "etch", "Paste is pushed through a fine mesh onto alumina substrates."),
    ("Belt-furnace firing", "routing", "Firing at about 850 °C sinters the glass and metal oxides into a resistor."),
    ("Laser trimming", "etch", "A laser cuts a groove into the resistor until it hits ±1% of its value."),
    ("Night shift", "routing", "A second shift doubles uptime; offline earnings last longer."),
    ("MLCC tape casting", "etch", "Barium-titanate slurry is cast into sheets a few µm thick and printed with nickel electrodes."),
    ("Co-firing", "routing", "Hundreds of stacked layers are sintered together at 1100–1300 °C."),
    ("Tape & reel automation", "routing", "Parts are tested, sorted and packed into tape for pick-and-place machines."),
    ("Lights-out plant", "routing", "Automated lines run overnight with no one there."),
])
research("memory", [
    ("Diamond-scribe cleaving & cleaning", "etch", "Scratch the wafer with a diamond scribe, snap it along the crystal plane, then strip oils and metals."),
    ("Thermal oxidation (1100 °C)", "thermal_oxidation", "Silicon plus oxygen in a tube furnace grows SiO₂, the insulator every MOS device needs."),
    ("Microscope-stepper lithography", "etch", "Photoresist + UV through a microscope shrinks a mask onto the chip; DMSO strips the leftover resist."),
    ("Spin-on phosphorus dopant", "thermal_diffusion", "Phosphorus-doped spin-on glass, heated in the furnace, diffuses into the silicon: source and drain. No ion implanter needed."),
    ("HF oxide etch & contact windows", "etch", "Buffered hydrofluoric acid opens holes in the oxide where metal must touch silicon. Respect the HF."),
    ("Gate oxide (950 °C, 20 nm)", "thermal_oxidation", "A thin, clean oxide under the gate decides how well the transistor switches and how long the capacitor holds charge."),
    ("Aluminium sputtering & lift-off", "etch", "Argon ions knock aluminium atoms off a target onto the chip; lift-off removes metal where resist was."),
    ("Refresh timing", "routing", "Home-made cells leak in ~2 ms; commercial DRAM is refreshed every 64 ms."),
    ("Trench capacitors", "etch", "Etch deep, narrow trenches to get more capacitance per square micrometre."),
    ("i-line stepper (365 nm)", "routing", "Projection lithography with a mercury lamp's i-line reaches well below 1 µm."),
    ("Ion implantation & anneal", "thermal_diffusion", "Implanted dopants damage the crystal; a short anneal repairs it and activates them."),
    ("Lights-out fab", "routing", "Wafer-handling robots keep the fab running overnight."),
])
research("semis", [
    ("Junctions from rust remover & roach killer", "thermal_diffusion", "Phosphoric acid (rust remover) and boric acid (roach killer) are dopant sources a garage fab can buy."),
    ("Wet oxidation in a tube furnace", "thermal_oxidation", "Steam oxidises silicon much faster than dry oxygen: good for thick field oxide."),
    ("DLP-projector lithography", "etch", "A projector's micro-mirror chip, shrunk through a microscope lens, exposes the photoresist."),
    ("Vacuum aluminium evaporation", "etch", "Aluminium boiled in a vacuum coats the chip; etching defines the wires."),
    ("Mixed-signal layout", "routing", "Keep noisy digital away from sensitive analogue, with separate grounds that meet at one point."),
    ("Polysilicon self-aligned gates", "etch", "The gate itself masks the source/drain doping, so they line up automatically and leak less."),
    ("Wafer probing & wire bonding", "routing", "Probe each die, then bond gold wires from its pads to the package."),
    ("Night shift", "routing", "A second shift doubles uptime; offline earnings last longer."),
    ("Verilog to masks", "routing", "Synthesis turns code into standard cells; place-and-route turns cells into mask layers."),
    ("Ion implantation & RTA", "thermal_diffusion", "Rapid thermal anneal activates implants in seconds, before they spread too far."),
    ("Chemical-mechanical polishing", "etch", "Polishing each layer flat lets you stack many metal layers."),
    ("Lights-out fab", "routing", "Wafer-handling robots keep the fab running overnight."),
])
RESEARCH = R

# Founding flavour: what the €1M buys for each specialization's first facility.
EQUIPMENT = {
    "audio": "Temperature-controlled irons, a scope, a signal generator, a drill press, parts stock.",
    "drones": "Hot-air station, a 3D printer, a flight cage, LiPo charging bags, spare props.",
    "compute": "Logic analyser, bench supplies, a small reflow oven, a stack of dev boards.",
    "pcb": "Laser printer, laminator, etching tanks, a CNC drill, plating chemistry.",
    "passives": "Winding machines, an LCR meter, a small screen printer, a kiln.",
    "memory": "Class-100 shed cleanroom, tube furnace, homemade sputter system, microscope stepper, probe station, HF wet bench.",
    "semis": "Tube furnace, hotplates, DLP lithography rig, vacuum evaporator, microscope, wire bonder.",
}
