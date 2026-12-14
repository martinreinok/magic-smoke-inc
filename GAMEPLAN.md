# Magic Smoke Inc. — Storyline & Progression

Copy of the design doc as of 2 Dec 2026 (v2 adds "Companies and supply chains"). The live doc ("Magic Smoke Inc. — Storyline & Progression" in Claude) is the one to edit; re-export it from its Export menu when it changes.

## Overview

One sample player goes from a smoking garage bench to an orbital chip fab in about six months, then chases an endless node ladder that no one finishes. This doc follows one of many possible branches: **badges → guitar pedals → audiophile amps → drones → satellites → rad-hard chips → GPUs → orbital fab**. Other players could go phones, medical, automotive or robotics instead; the act structure stays the same.

**Premise.** You are a broke engineer. Your first board releases its magic smoke on your garage bench, and you swear the next one will work. A mega-corp, Monolith Semiconductor, buys out every small maker it notices. You are next on its list, and the story is you staying independent long enough to out-build it.

**Pacing philosophy.**

- **First hour: a purchase every few seconds.** The player must feel rich and clever before they ever leave the app.
- **Week one: the leash lengthens.** Big goals take hours, so the player returns 4–6 times a day. Small upgrades stay cheap so every session has something to buy.
- **Month one onward: two horizons at all times.** One thing affordable now, one thing to dream about. Every new unlock costs more than the player has, so it feels like bankruptcy even after a big payday.
- **Never finished.** Three prestige layers and a node ladder that halves forever. The last named node is the Planck node, and it is out of reach by design.

## Companies and supply chains (v2)

**This replaces the single-company story for Acts I–III and the Exit layer.** The act structure below still describes the long-term direction; v2 implements the first three facilities of every specialization.

**Start.** You have €1,000,000 and found one company in one of seven specializations. €990K buys its equipment; €10K is working capital.

| Specialization | Kind | Facilities | First line → last line |
| --- | --- | --- | --- |
| Audio Electronics | End products | Garage → Workshop → Factory | Fuzz pedal → digital mixing console |
| Drones & Robotics | End products | Garage → Workshop → Factory | FPV flight controller → warehouse robot |
| Computers | End products | Spare bedroom → Workshop → Factory | Microcontroller dev board → engineering workstation |
| PCB Fabrication | Components | Homelab → Prototype shop → PCB plant | Single-sided prototype → HDI 10-layer |
| Passive Components | Components | Workbench → Thick-film line → MLCC plant | Wire-wound resistors → 01005 passive kit |
| Memory (DRAM) | Components | Shed cleanroom → Pilot line → DRAM fab | MOS capacitor test chips → 4 Gb DDR4 |
| Semiconductors & Processors | Components | Garage fab → Pilot line (5 µm) → Fab (180 nm) | PN diodes → 32-bit Cortex-M |

**Bills of materials.** Every product is built from parts: PCBs, passive kits, transistors and op-amps, MCUs, DRAM, and bought-in materials (laminate, solder, wafers, enclosures, batteries, motors). Parts you don't make are bought at the outside price, about 2.5× wholesale. Some parts, such as the ARM64 application processor, are too specialised to make at all and are always bought.

**Founding more companies.** When the group is rich enough (company 2 after about 2 days, company 3 after 3.6–4.6 days, company 4 after about a week), all your companies chip in to found the next one. The new company starts with half the founding cost as working capital and races through its first facility. One company per specialization, seven in all.

**Supply flows Factorio-style.** Whatever your companies make, the rest of the group uses first. The share made in-house is min(1, supply ÷ demand), charged at wholesale. The supplier earns the same; the buyer's cost drops. Growing a supplier faster than its customers is the new optimisation game, and it never quite ends: every new end product needs more parts.

**Learning by doing.** The component companies follow how the real things are made. Memory starts with Dr. Semiconductor's homemade DRAM process in a shed: cleave, oxidise at 1100 °C, pattern under a microscope, spin-on phosphorus, HF windows, a 20 nm gate oxide at 950 °C, aluminium. Semiconductors start from Sam Zeloof's garage fab. Research puzzles are the real steps: scraping oxide through a mask (Etch), and picking furnace temperature and time from the real oxidation and diffusion equations (Furnace). Doing it yourself is cheap; hiring R&D costs twice as much and takes time.

**Later.** Metals, plastics, chemicals, glass and ceramics, and mining become their own specializations in future expansions, replacing the bought-in materials, the way the Materials expansion below describes.

## The path at a glance

A week to the first Exit, six months to the GPU line, then no end.

| Act | Playtime | Highlights |
| --- | --- | --- |
| I – The Garage | Minute 0–45 | Soldering iron, toaster reflow · LED badges, fuzz pedals · first Rev A bug |
| II – The Makerspace | Hour 1 – day 2 | 3D printers, laser cutter · boxed pedals, headphone amps · first component shortage |
| III – The Workshop | Days 2–7 | CNC, pick-and-place, optical inspection · drones · full product designer, Monolith appears |
| ◆ Exit | | Prestige 1 · earns Founder Equity |
| IV – Contract Manufacturer | Day 10 – week 5 | SMT lines, technician hall · CubeSats, satellite bus · rad-hard research, launch day |
| V – The Gigafactory | Week 5 – month 3 | Lights-out robots, three regions · satellite constellations · Monolith cuts your chip supply |
| ◆ IPO | | Prestige 2 · earns Patents |
| VI – The Foundry | Month 3–6+ | 180 nm to A14 · your own rad-hard chips, then the GPU line · you buy Monolith |
| ◆ Node Shrink | | Prestige 3 · repeats per node |
| VII – Orbital Fab | Month 6 onward | Microgravity fab, lunar silicon · fictional nodes down to the Planck node · Kevin's rivalry |

Each prestige gate resets the acts above it, and every later run through those acts is much faster than the first.

## Pacing targets

The wait for the next meaningful unlock grows from seconds to days. A cheap upgrade is always available within about 2 minutes of income. Times assume an engaged player who checks in 4–6 times a day after day 1.

| Phase | Next small upgrade | Next big unlock | Session length | Check-ins per day | Offline cap |
| --- | --- | --- | --- | --- | --- |
| Minutes 0–10 | 3–15 s | 1–3 min | 10–20 min (first session) | – | – |
| Minutes 10–60 | 15–60 s | 5–10 min | 10–20 min | – | 2 h |
| Days 1–2 | 30 s–2 min | 20–60 min | 5–15 min | 6–8 | 2 h (upgradable to 4 h) |
| Days 3–7 | 1–3 min | 2–6 h | 5–10 min | 4–6 | 4–8 h |
| Weeks 2–4 | 1–3 min | 6–24 h | 3–10 min | 3–5 | 8 h (covers a night) |
| Months 2–3 | 1–5 min | 1–3 days | 3–8 min | 2–4 | 12 h |
| Month 3+ | 1–5 min | 3–14 days | 3–8 min | 2–3 | 12 h; 24 h with premium |

**Rules that create the "bankrupt" feeling**

1. **Milestone jumps.** Station output doubles at levels 10, 25, 50 and 100, then every 100. Players feel rich, press Buy Max, and the balance hits zero.
2. **Big unlocks are priced in time.** A new station or era costs current income × the target wait in the table, recalculated at design time, never at runtime.
3. **Moving bottleneck.** Production, QA and Shipping are upgraded separately. Fixing one starves another.
4. **Every era opens at negative comfort.** The first machine of a new era costs about 90% of the money a player has on arrival.
5. **Rewarded ads sell time only.** 2× output for 30 min, double offline earnings, or skip 1 h of a timer. Capped at about 6 per day so they stay a treat. *(Monetization is off in the first versions; see Decisions.)*

## Act I – The Garage

**Playtime: minute 0 to about minute 45, all in the first session.** The goal is to hook the player before they close the app.

**Story.** The game opens on a smoking board. Text: "Rev A. It always is." You tap to fix the reversed LED, and the board blinks. A neighbour kid wants one, then their whole school does.

**Machines:** soldering iron → better iron with temperature control → hot-air station → toaster-oven reflow (the first big laugh).

**Products in this path:** blinky LED badges → a simple synth kit → a first guitar fuzz pedal.

**Pipeline:** Bench (production) → Multimeter check (QA) → Mailbox (shipping). Each has one upgrade button.

**Research and puzzles.** At about 15 minutes the first research card appears: "Lead-free solder." It offers two choices: solve a 4-pad trace puzzle (about 20 seconds) or wait 3 minutes. Most players will solve it, which teaches that the puzzle is the fast lane.

**Events:**

- Minute 8: first Rev A bug. A spot-the-fault mini-game (a solder bridge) teaches the debug mechanic.
- Minute 20: first magic smoke. Rescue the batch with a tap, or watch an ad to save it fully.
- Minute 30: the first customer with personality. A local guitarist orders 50 pedals: "make it sound like a broken radio."

**End trigger.** At about 40–45 minutes a local investor, Gordon Seed, offers a seed round and a desk at the Makerspace. The garage stays in the game as the player's first station.

## Act II – The Makerspace

**Playtime: about hour 1 to day 2.** The player now leaves and returns, so the offline-earnings screen becomes the reward moment.

**Story.** You rent a desk in a shared makerspace full of odd people and better tools. Rudi, a grumpy retired technician, sits at the next bench and judges your joints. You win him over with a contract, and he becomes your first manager.

**Machines:** FDM 3D printer (enclosures) → resin printer (knobs and fine parts) → laser cutter (front panels, the first visual spectacle with sparks) → a used benchtop pick-and-place that breaks often.

**Products in this path:** boxed guitar pedals with printed enclosures → a pedalboard power supply → a first headphone amp.

**New systems:**

- **Managers.** Rudi (2× speed on soldering) and Kevin the Intern (cheap, sometimes solders parts in backwards: free comedy, small yield loss).
- **Contracts board.** Three orders at a time with deadlines and bonuses.
- **Product design, simple form.** Choose enclosure, knobs and finish for the pedal. Price and demand react.

**Research and puzzles.** The "crowded board" puzzle arrives: slide parts to make room for a jack. The research tree opens its first two branches, Materials and Processes.

**Events:**

- First return after 2+ hours: offline earnings screen. This is the most important retention moment of day 1.
- Evening of day 1: a notification. Baron von Klang, a wealthy audiophile, wants a gold-plated amp and pays 40× normal.
- Day 2: the first component shortage, as a tutorial. The op-amp you use is out. Pay the scalper, redesign with a 15-second footprint-swap puzzle, or pause the line.

**End trigger.** On day 2 the makerspace owner says your stuff is everywhere and the fire marshal is unhappy. Your Series Seed closes and you lease a workshop.

## Act III – The Workshop

**Playtime: about day 2 to day 7, ending in the first Exit. Later runs repeat Acts I–III in about 2 days, then 1 day, then hours.**

**Story.** You lease a real workshop in an industrial park. Dr. Priya Nair, a sharp hardware engineer who reads datasheets for fun, joins as R&D lead. Monolith Semiconductor notices you. Its CEO, Vance Kestrel, sends a fruit basket and a lowball offer. You decline. The rivalry starts here.

**Machines:** desktop CNC mill (aluminium enclosures) → real pick-and-place → a proper reflow oven → an automated optical inspection (AOI) camera that feeds the QA stage.

**Products in this path:** boutique tube-style amps for Baron von Klang → FPV drone flight controllers → complete racing drones. Drones are the first product with boom-and-bust demand.

**New systems:**

- **The full product designer.** Pick form factor, layer count and modules (MCU, power, RF, sensors, motor drivers). Each module needs research and sometimes a machine: BGA parts need pick-and-place.
- **Markets.** Each category has a base price, current demand and saturation. Flooding the drone market drops the price, so players diversify.
- **Hired research.** Priya can research while you are away. It is slow, but you never have to do the puzzles.

**Research and puzzles.** The rotate-the-traces puzzle arrives. Two new branches open: Components and Automation.

**Events:**

- Day 3: a drone racing craze. Demand triples for 24 hours. A push notification invites the player back.
- Day 4: the first Rev C celebration. Your drone controller works on the third try, and an achievement says "Rev C is the one."
- Day 5: the Exit is teased. A friendly acquirer, Northbridge Holdings, offers to buy the company for Founder Equity.

**End trigger: the first Exit (prestige layer 1).** Around day 6–7 the player sells the company. They keep Founder Equity (a permanent income multiplier) and their managers, and start company #2 with a name they choose. Kestrel's line after the sale: "You'll sell to me eventually."

## Act IV – Contract Manufacturer

**Playtime: about day 10 to week 5.** It unlocks after about 3 Exits, once Founder Equity passes a threshold. From here, big goals take a night or a working day.

**Story.** Company #4 is serious enough to build boards for other people. You take over an old electronics plant. Mei Lin, a supplier contact in Shenzhen, becomes your lifeline when shortages hit. Halcyon Orbital, a small space startup, asks whether you can build satellite boards. You have no idea how, so research becomes the heart of this act.

**Machines:** SMT line (printer, pick-and-place, reflow as one chain) → X-ray inspection for BGAs → conformal coating booth → thermal and vacuum test chamber → the **technician hall**, a manual lab of 4–12 workers who each have a skill and a mood.

**Products in this path:** CubeSat power boards → CubeSat flight computers → a full satellite avionics bus.

**New systems:**

- **Workers and shifts.** Technicians level up and get tired. Night shift costs more but doubles uptime.
- **Qualification.** Space products must pass radiation, thermal and vibration tests. Failing costs time, not the batch.
- **Reputation.** Each customer has a trust level. Higher trust unlocks better contracts.

**Research and puzzles.** The Space and Defense branch opens with the chain: Rad-tolerant parts → Triple modular redundancy → **Rad-hard processors**. Each node is a puzzle (gate logic or thermal placement) or 4–12 hours of hired R&D. The rad-hard CPU costs as much as everything else in the act combined, and it is the act's main goal.

**Events:**

- Week 3: **Launch day.** Your first satellite launches on a real-time countdown of about 12 hours. Success depends on QA quality. Failure is played as a joke with a slow-motion fireball and Rudi's "I told you so," and it costs only reputation.
- Week 4: Monolith poaches Priya with a huge offer. The player can counter-offer, or run a 48-hour rescue quest to win her back.

**End trigger.** Your satellite bus works in orbit. Halcyon orders 200 more, and Gordon Seed arranges the money for a Gigafactory.

## Act V – The Gigafactory

**Playtime: about week 5 to month 3, ending in the first IPO.** Big goals now take 1–3 days. The daily habit is a few short check-ins to collect, rebalance and start long timers.

**Story.** You build a lights-out factory on a greenfield site. Robots work in the dark, and the music layer is at its fullest. Then Monolith strikes. It controls the only foundry that makes your rad-hard chips and cuts off your supply. Kestrel: "Sell to me, or your satellites fly without brains." This sets up the endgame: you have to make your own silicon.

**Machines:** robot assembly cells → automated guided vehicles (AGVs) between stations → high-speed SMT lines → an automated test floor → a **digital twin** control room that auto-balances the pipeline.

**Products in this path:** satellite constellations ordered by the hundred → ground-station hardware → a side line in industrial robots, which keeps players busy when space demand dips.

**New systems:**

- **Regions.** Factories in three regions with different labour costs, tariffs and demand. Moving production is a real decision.
- **Market war.** Monolith launches rival products and starts price wars that the player answers with quality or volume.
- **Automation tiers.** Each station can be manual, assisted or fully automated. Full automation removes workers' moods but costs a fortune.

**Research and puzzles.** The Silicon branch shows up greyed out, with prices far beyond the player's means. Puzzles now combine mechanics, for example routing on a board where parts also have to be slid into place.

**Events:**

- Weekly: a **Hackathon** event location with a 72-hour leaderboard and cosmetic rewards.
- Month 2: a global component shortage season. Mei Lin's supply chain quests run for a week.

**End trigger: the first IPO (prestige layer 2).** The company goes public. Everything from Act I to Act V resets, and the player earns **Patents**: permanent perks such as starting each run with research done or machines pre-built. After the first IPO, Acts I–V take about 2 weeks, then about 1 week, then a few days. The Foundry opens once the player has enough Patents, usually after the second IPO.

## Act VI – The Foundry

**Playtime: about month 3–4 to month 6 and beyond.** It opens after the second IPO. Here the hero number shrinks instead of growing: your process node in nanometres.

**Story.** You build a cleanroom to make your own rad-hard chips, so Monolith can no longer cut you off. It starts humbly at 180 nm with ancient equipment and 5% yield. Each node shrink is a milestone the whole cast celebrates. The rivalry pays off at the end of the act: Monolith's leading-edge fab has a yield crisis, and you buy it. Kestrel's farewell fruit basket is the trophy.

**The silicon pipeline** replaces the board pipeline here: Lithography (production) → Wafer probe (QA) → Packaging and shipping.

| Node | Typical time to reach | Unlocked by | Signature product |
| --- | --- | --- | --- |
| 180 nm → 90 nm | Days 1–5 of the act | DUV stepper, ISO 7 cleanroom | Your own rad-hard CPU |
| 65 nm → 28 nm | Weeks 1–3 | Immersion DUV, ISO 5 cleanroom | Flight computers, robot controllers |
| 16 nm → 7 nm | Weeks 3–6 | Multi-patterning, FinFET research | First small GPU |
| 5 nm → 3 nm | Weeks 6–12 | EUV scanner (the most expensive machine so far) | **The GPU line**: flagship GPUs and AI accelerators |
| 2 nm → A14 | Month 6 onward | High-NA EUV, new transistor types | Datacenter chips at absurd prices |

**Yield is the core stat.** Every new node starts at about 5% yield. Research, cleanroom upgrades and process puzzles raise it toward 95%.

**Research and puzzles.** The Silicon branch finally opens. Its puzzles are the hardest in the game: multi-layer routing, and fitting parts on a die where heat and timing both matter. Hired research for a single node can take 1–3 days.

**Events:**

- **AI datacenter rush.** A recurring world event that makes GPU demand explode for 48 hours. This is the biggest payday window in the game.
- **Fab contamination.** A rare disaster that drops yield to zero for a few hours. It is recovered with a cleanup puzzle or time.

**End trigger: the first Node Shrink (prestige layer 3).** Reaching a target node lets the player shrink. Everything up to the Foundry resets. Patents turn into **Process Knowledge**, which permanently speeds up every future run.

## Act VII – Orbital Fab and the endless node ladder

**Playtime: about month 6 onward, with no end.** Big goals take 3–14 days. Small upgrades are still 1–5 minutes away, so every check-in has something to buy.

**Story.** Earth's best fabs have hit physical limits. In microgravity, crystals grow without defects, so you put a fab in orbit, launched on the satellites you built in Act IV. Later, a lunar materials base supplies ultra-pure silicon and exotic isotopes. With Monolith gone, you have become the giant. The new underdog is Kevin, your old intern, who has founded a scrappy startup and copies your old garage moves. He's a friendly rival with weekly challenges, and you can mentor him or crush him.

**The node ladder, past reality.** After A10 the nodes turn fictional: picometre nodes (atomic assembly), then femtometre nodes (nuclear-scale lithography), and finally the **Planck node**. Each Node Shrink roughly halves the node. From 1 nm, the Planck node is about 86 halvings away. If each shrink takes 15% longer than the last, starting at 2 weeks, the full ladder takes roughly 40,000 years. An in-game achievement pokes fun at this.

**What keeps it endless:**

- **Product designer combinations.** New module families arrive regularly (quantum, photonic, neuromorphic), and old products get remastered versions.
- **Live seasons.** Six-week seasons, each with a theme location (an Antarctic data centre, a Mars outpost) and a cosmetic track.
- **Kevin's challenges.** Weekly head-to-head goals against the rival with leaderboards.
- **Collection.** The Hall of Products, with achievements for shipping one of everything.

## Expansion – Materials and vertical integration

A Materials division lets the player mine and refine their own raw materials, which cuts the bill of materials (BOM) cost of every product. It costs a fortune to start, needs automation to run, and pays back slowly but permanently.

**Timing.** Teased in Act IV, when Mei Lin warns that copper prices are rising. Unlocked in Act V, when the player has automation and robot cells.

**Production chains.** Raw sites feed refineries, and refineries feed the parts plants:

| Raw site | Refined into | Feeds | Effect on products |
| --- | --- | --- | --- |
| Copper mine | Copper foil and wire | Laminate plant, solder plant | Lower PCB and cable cost |
| Tin mine | Tin ingots | Solder plant (tin + silver + copper) | Lower assembly cost |
| Quartz quarry | Glass fibre; later polysilicon | Laminate plant; later the Foundry | Lower PCB cost; later cheaper wafers |
| Oil and resin contract | Epoxy | Laminate plant (FR-4 = glass fibre + epoxy + copper foil) | In-house bare boards |
| Rare-earth site (late) | Magnets | Motor and drone lines | Lower drone and robot cost |

**How it plays.**

- **Self-supply cuts cost.** Each material supplied in-house lowers that product's BOM, up to about 40% when a whole chain is self-supplied.
- **Shortage-proof.** Self-supplied materials ignore shortage events, which turns the chip-shortage fear into a reason to integrate.
- **Surplus sells.** Extra output goes to a commodity market with fluctuating prices.
- **Survives Exit, resets on IPO.** That makes the division a long-term investment worth planning across several companies.
- **Ties to the endgame.** The quartz chain eventually becomes the wafer supply for the Foundry.

## Prestige layers and how the story loops

Three layers, each resetting the one below it and paying a stronger currency. The story treats every reset as a step forward, never as a loss: you sell, go public or shrink, and the cast comes with you.

| Layer | Story moment | Resets | Earns | First reached | Later runs |
| --- | --- | --- | --- | --- | --- |
| 1. Exit | Sell the company, found the next one | Acts I–III (IV–V once unlocked) | Founder Equity: a permanent income multiplier | Day 6–7 | About 2 days, then 1, then hours |
| 2. IPO | Take the company public | Acts I–V and Founder Equity | Patents: start-of-run perks, research shortcuts | Month 2–3 | About 2 weeks, then 1, then days |
| 3. Node Shrink | Move the foundry to a smaller node | Everything up to the Foundry, Patents | Process Knowledge: speeds up all future runs | Month 5–6 | 2 weeks, growing by about 15% per shrink |

**Kept across every reset:** managers and their levels, the Hall of Products, cosmetics, and saved product designs. Players lose money and machines, never their story or their collection.

**Story repeats with a twist.** Each new company replays Acts I–III with shorter, punchier beats. The cast remarks on it (Rudi: "The garage again? At least bring a better iron."), and Monolith's offers get bigger and more desperate each time.

## Cast of characters

| Character | Role | First appears | Gameplay function | Typical line |
| --- | --- | --- | --- | --- |
| You | Founder | Act I | The player | – |
| Rudi | Grumpy retired technician, first manager | Act II | 2× soldering speed; later boosts QA | "That joint is a crime." |
| Kevin the Intern | Cheap helper, later the rival | Act II, rival in Act VII | Cheap speed, small yield loss; in Act VII, the weekly challenger | "Is the stripe the plus side?" |
| Gordon Seed | Investor | End of Act I | Funding milestones and loans | "I only invest in smoke I can see." |
| Baron von Klang | Audiophile customer | Act II | Absurd high-margin contracts | "Can the electrons be warmer?" |
| Dr. Priya Nair | R&D lead (the Datasheet Whisperer) | Act III | Hired research; raises the Rev A fix rate | "Page 47, footnote 3. Always." |
| Mei Lin | Supplier contact in Shenzhen | Act IV | Softens shortages; supply chain quests | "I found your op-amps. Don't ask how." |
| Vance Kestrel | CEO of Monolith Semiconductor, the antagonist | Act III | Buyout offers, poaching, the supply cut-off | "You'll sell to me eventually." |

More managers can be collected over time (a Shift Lead, a Cleanroom Monk, a Logistics Wizard). They come from gameplay or direct purchase, never from random paid draws.

## Retention calendar

| Day | Where the sample player is | The hook that brings them back |
| --- | --- | --- |
| 1 | Garage, then Makerspace | Offline earnings screen, Baron von Klang's evening notification |
| 3 | Workshop | Drone racing craze (24 h demand boost), first full product design |
| 7 | First Exit done, company #2 | Founder Equity makes the replay feel fast; Monolith's first big offer |
| 14 | Contract Manufacturer | Rad-hard research chain, first technician hall |
| 21 | Contract Manufacturer | Launch day: a 12-hour real-time satellite countdown |
| 30 | Late Act IV or early Gigafactory | Priya poached by Monolith, 48-hour rescue quest |
| 60 | Gigafactory | Monolith's supply cut-off, first IPO in sight |
| 90 | First IPO done, second run | Patents make the run fast; the Silicon branch appears |
| 180 | Foundry at 5–3 nm | The GPU line and AI datacenter rushes; buying Monolith |
| 365 | Orbital fab, several Node Shrinks | Seasons, Kevin's challenges, a node ladder that never ends |

## Decisions

Settled as of 1 Dec 2026; these override anything above that conflicts.

| Topic | Decision |
| --- | --- |
| Earlier sites | Keep producing after the player moves on, as in Idle Miner, but at very low value: about 1–3% of the newest site's income. A small offline trickle, not a reason to go back. |
| Art | Clean 2D, drawn procedurally from keys in the workbook (icon, machine, theme, qa_art, ship_art), so every item, machine and room looks the same everywhere. Upgrades show on the machines themselves. |
| Visual loop | Factory = a building cross-section you scroll down (receiving on the roof, one floor per line, QA lift, shipping dock; newest facility on top). Group = a town map with trucks carrying parts between companies. Chosen over a horizontal hall and a snake-conveyor layout after prototyping all four. |
| Engine | Godot. |
| Platforms | PC (Windows), macOS, Linux, Android and iOS from one codebase. |
| Game data | Every number lives in a spreadsheet first (MagicSmoke_GameData.xlsx). The simulator and later the game read exported data, so balance changes never need code changes. |
| Companies (v2) | The game starts with a €1M seed and one specialized company. More companies are founded with group cash and supply each other at wholesale. One per specialization, seven in total. |
| Exit (v2) | Removed for now. Founding companies is the "start fresh, faster" loop. A group-level IPO can return later as the prestige layer. |
| Outsourced parts (v2) | Every part the group doesn't make is bought at about 2.5× wholesale. ARM64 SoCs can't be made in v2. Raw materials are always bought until their expansions arrive. |
| Monetization | Left out of the first versions. The economy keeps hooks for it (boost multipliers, timer skips, offline cap), switched off, so it can be added later without rebalancing from scratch. |

## Open questions and next steps

- [x] Build the economy simulator (small scale: Acts I–III + Exit) — see `sim/` and `sim_output/`
- [x] Decide whether earlier sites keep producing — yes, at low value
- [x] Choose the art direction — clean 2D
- [x] Pick the engine — Godot
- [x] Companies, supply chains, 7 specializations, real-process research and puzzles (v2)
- [ ] Grow the game-data spreadsheet to every path, option, cost and upgrade
- [ ] Pick a big-number approach for Godot (a mantissa-and-exponent type in GDScript or a C# library)
- [ ] Write the remaining branches (phones, medical, automotive, robotics) using the same act structure
- [ ] Design the Materials division numbers (mine costs, refinery chains, BOM discounts)
- [ ] Check the monetization plan against the final text of the EU Digital Fairness Act
