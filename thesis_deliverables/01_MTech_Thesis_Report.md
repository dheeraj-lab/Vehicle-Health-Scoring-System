# VEHICLE HEALTH SCORE (VHS): AN ON-DEVICE MACHINE LEARNING, HANDS-FREE OBD-II TELEMATICS, AND ANTI-GAMING VALUATION FRAMEWORK FOR THE INDIAN PRE-OWNED AUTOMOTIVE MARKET

**A Thesis Submitted in Partial Fulfillment of the Requirements for the Degree of**  
**Master of Technology (M.Tech.)**  
**in Computer Science and Engineering**

---

**Submitted by:** *[Candidate Name]*  
**Roll Number:** *[University Roll Number]*  
**Under the Supervision of:** *[Supervisor Name, Designation]*  
**Department of Computer Science and Engineering**  
*[University / Institute Name, India]*  
**December 2026**

---

## ABSTRACT

The Indian pre-owned automotive market suffers from severe information asymmetry: resale pricing and insurance valuation rely overwhelmingly on statutory age-based depreciation schedules—such as the Insurance Regulatory and Development Authority of India (IRDAI) GR-8 Insured Declared Value (IDV) table—and subjective visual checklists. These static proxies fail to capture latent mechanical degradation, driving-induced drivetrain fatigue, odometer manipulation, or pre-inspection fault-code clearing.

This thesis presents the **Vehicle Health Score (VHS)** system, an end-to-end, offline-first mobile telematics and vehicle valuation platform engineered in Flutter/Dart for Android smartphones paired with standard ELM327 Bluetooth Low Energy (BLE) OBD-II adapters. The system introduces five key technical contributions:
1. **An Age-Adaptive 8-Factor Vehicle Health Score (0–100)** combining live OBD-II engine diagnostics (28%), driving behaviour & wear (18% base, dynamically scaled between 25% for new cars and 15% for mature vehicles), real-world vs. ARAI mileage efficiency (10%), structural/chassis integrity (14%), exterior body/paint zones (10%), interior/AC condition (8%), tyres/battery/service discipline (7%), and chassis/engine-mount vibration (5%).
2. **Hands-Free In-Car Telematics** featuring a 4-state automatic trip lifecycle Finite State Machine (`idle` $\rightarrow$ `armed` $\rightarrow$ `running` $\rightarrow$ `pausedStop`) with bounded auto-segmentation (15 min / 10 km) and **Tilt-Compensated Gravity-Vector Orientation Auto-Calibration**, allowing arbitrary phone placement (dashboard, seat, or console) without a rigid mount.
3. **Zero-Dependency On-Device Machine Learning** deploying compact flat-array decision tree ensembles directly in Dart: a 31-tree ExtraTrees Driving Behaviour Classifier (14 IMU features, **75.21%** held-out accuracy, **0.754** weighted F1; benchmarked against a leak-free 506-window Python pipeline achieving **86.84%** Decision Tree / **86.18%** Random Forest accuracy) and a Dual-Head Vehicle Condition Random Forest Classifier (8 live ELM327 OBD-II features, **96.05%** accuracy, **0.960** F1; secondary bench-sensor head **66.36%**).
4. **A 7-Layer Anti-Gaming & Fraud-Resistance Framework** neutralizing short-term smooth test-driving manipulation, recent OBD-II DTC wiping (`PID 01 31`), wear-to-odometer anomalies, odometer rollback suspicion, GPS-vs-OBD speed spoofing, in-hand sensor tampering, and micro-trip inflation via 2-Tier validity gating (Tier 1 Preliminary: 45–72% confidence; Tier 2 Verified Final VHS: 80–96% confidence).
5. **A Hybrid IRDAI IDV vs. VHS Fair Market Valuation Engine with a Grounded Neuro-Symbolic AI Advisor**, integrating Indian regulatory realities (BS4 vs. BS6 emission norms, Delhi-NCR 10-year diesel / 15-year petrol End-of-Life Vehicle rules, 12,000 km/yr usage norm, NCB/claim impact) with a strictly read-only JSON-grounded Gemini 2.5 Flash advisor and deterministic offline fallback that guarantees zero price or fault hallucination.

Experimental evaluation across real accelerometer datasets, simulated and live OBD-II telemetry profiles, and Indian used-car valuation case studies demonstrates sub-millisecond on-device inference, robust fault/tamper detection, and transparent, explainable INR resale estimates.

**Keywords:** *Vehicle Health Score (VHS), OBD-II Telematics, On-Device Machine Learning, Hands-Free Trip Segmentation, Tilt-Compensated IMU, Anti-Gaming, IRDAI IDV, Indian Used-Car Valuation, Neuro-Symbolic Grounded AI.*

---

## TABLE OF CONTENTS

1. **Chapter 1: Introduction & Problem Statement**
2. **Chapter 2: Literature Review**
3. **Chapter 3: System Architecture & Methodology**
4. **Chapter 4: Implementation & On-Device Machine Learning Models**
5. **Chapter 5: Evaluation, Validation Scenarios & Metrics**
6. **Chapter 6: Limitations & Future Work**
7. **References**

---

## CHAPTER 1: INTRODUCTION & PROBLEM STATEMENT

### 1.1 Background and Motivation
India is one of the world's fastest-growing pre-owned automobile markets, with used-car transactions outnumbering new-car sales by more than 1.3:1. Despite the emergence of organized marketplaces (Cars24, Spinny, Droom's Orange Book Value), price discovery remains heavily constrained by **asymmetric information**—the classic *"Market for Lemons"* problem. Two identical 4-year-old vehicles of the same make, model, and ex-showroom price carry the exact same statutory **Insured Declared Value (IDV)** under **GR-8 of the IRDAI Indian Motor Tariff** (40% age depreciation), yet one may have been highway-driven with authorized OEM servicing while the other endured harsh urban stop-and-go abuse, overheating episodes, clutch slip, or covertly cleared Diagnostic Trouble Codes (DTCs).

### 1.2 Problem Statement
Existing vehicle inspection and telematics solutions exhibit four critical gaps in the Indian context:
1. **Static Age-Only Valuation:** Statutory IRDAI IDV schedules ignore real-time mechanical telemetry, driving wear, and regional regulatory cliffs (e.g., the Delhi-NCR 10-year diesel and 15-year petrol NGT/Supreme Court bans, and BS4 vs. BS6 GRAP restrictions).
2. **Vulnerability to Seller Gaming:** Short pre-purchase test drives can be easily gamed by driving gently for 5 minutes or wiping ECU fault codes (`Mode 04`) minutes before an inspection.
3. **High-Friction Telematics UX:** Academic and legacy smartphone telematics apps require rigid windshield mounts, manual start/stop button presses, and continuous cloud connectivity, while suffering from alert fatigue when drivers pick up phones at traffic lights.
4. **Unreliable / Hallucinating AI Advisors:** Plugging raw Large Language Models (LLMs) directly into automotive valuation produces hallucinated rupee figures, invented fault codes, and inconsistent advice when offline.

### 1.3 Research Objectives
This thesis addresses these gaps through the following concrete objectives:
- **O1:** Design a unified, multi-modal **8-Factor Vehicle Health Score (VHS)** that fuses live OBD-II engine diagnostics, smartphone IMU driving behaviour, fuel efficiency, and physical/structural inspection across any stage of a vehicle's lifecycle.
- **O2:** Develop a **hands-free in-car telematics pipeline** with automatic trip lifecycle segmentation and arbitrary-orientation gravity-vector auto-calibration.
- **O3:** Train, benchmark, and deploy **lightweight on-device ML classifiers** (Driving Behaviour and Vehicle Mechanical Condition) with zero native/cloud runtime dependencies.
- **O4:** Engineer a **7-Layer Anti-Gaming Framework** to detect DTC clearing, odometer/wear anomalies, speed spoofing, and short-drive masking.
- **O5:** Build a **deterministic Indian Valuation Engine** (IRDAI GR-8 IDV vs. VHS Fair Market Value) paired with a **grounded Neuro-Symbolic Gemini 2.5 Flash AI Advisor** with seamless offline fallback.

### 1.4 Scope and Thesis Organization
The system is implemented as a production-grade Flutter/Dart Android application (`vhs_mobile_app`) with two compile-time flavors (`VHS-Production.apk` requiring live ELM327 BLE OBD-II hardware, and `VHS-Testing-Demo.apk` enabling deterministic simulated OBD-II profiles for controlled evaluation and examiner demonstration). Chapter 2 reviews relevant literature; Chapter 3 details the system architecture; Chapter 4 covers implementation and on-device ML models; Chapter 5 presents experimental results and validation scenarios; Chapter 6 discusses limitations and future work.

---

## CHAPTER 2: LITERATURE REVIEW

### 2.1 OBD-II Diagnostics and Thermal Validity Standards
Standardized on-board diagnostics under **SAE J1979 / ISO 15031-5** [1] (mandated in India for BS6 vehicles under **AIS-137** [2]) divide ECU self-checks into *Continuous Monitors* (Misfire, Fuel System, Comprehensive Components) and *Non-Continuous Monitors* (Catalyst, O2 Sensor, EVAP, EGR). Non-continuous monitors require a complete OBD-II drive cycle (10–20 minutes covering cold start, idle warm-up, steady cruise, and deceleration) before readiness flags flip to *Ready* [3]. Crucially, Mode 01 `PID 01 03` (Fuel System Status) must transition to value `2` (*Closed Loop*) and `PID 01 05` (Engine Coolant Temperature, ECT) must reach **$\ge 80^\circ\text{C}$** before Short-Term and Long-Term Fuel Trim (`PID 01 06 / 07`) accurately reflect injector or air-fuel health. Furthermore, `PID 01 31` (*Distance Since DTCs Cleared*) provides an objective hardware-level anti-tampering counter to detect recent fault-code resets.

### 2.2 Smartphone-Based Vehicle Telematics and Orientation Invariance
A foundational challenge in smartphone telematics is arbitrary device orientation (dashboard, seat, cup holder, pocket) and human handling noise:
- **Mohan, Padmanabhan & Ramjee (Nericell, ACM SenSys 2008)** [4] introduced *virtual reorientation* via Euler angles ($\phi_{\text{pre}}, \theta_{\text{tilt}}, \psi_{\text{post}}$), isolating the static gravity vector $\mathbf{g} \approx 9.81\text{ m/s}^2$ during stationary or steady-cruise windows to resolve roll and pitch without rigid mounts.
- **Johnson & Trivedi (MIROAD, IEEE ITSC 2011)** [5] demonstrated that fusing smartphone accelerometer, gyroscope, and gravity-removed linear acceleration enables accurate detection of harsh braking and aggressive cornering on consumer handsets.
- **Wahlström, Skog & Händel (IEEE T-ITS 2017)** [6] synthesized a decade of smartphone telematics, establishing that robust pipelines must (a) perform gravity-vector tilt compensation, (b) separate vertical road-bump dynamics from horizontal driving-maneuver forces, and (c) filter out in-hand handling using gyroscope angular velocity and orientation drift.
- **Cambridge Mobile Telematics (DriveWell)** [7] and commercial UBI SDKs (DriveQuant, Damoov) [8] further demonstrated that gating phone-handling alerts on vehicle motion ($\ge 5\text{ km/h}$) eliminates alert fatigue at red lights and toll booths.

### 2.3 Usage-Based Insurance (UBI) and Driving-Behaviour ML Stability
Actuarial telematics literature identifies the *"Law of Small Numbers"* in short trips: a single harsh brake during a 1 km trip creates an extreme outlier in events-per-100 km.
- **Paefgen, Staake & Thiesse (DSS 2013)** [9] evaluated pay-as-you-drive classification features and showed that micro-trips ($< 1\text{–}2\text{ km}$ or $< 3\text{–}5\text{ min}$) are dominated by parking and cold-start noise.
- **Baecke & Bocca (DSS 2017)** [10] demonstrated that approximately **3 months** of telematics exposure is required for stable long-term driver risk selection.
- **Verbelen, Antonio & Claeskens (JRSS-C 2018)** [11] and **Ayuso, Guillen & Nielsen (Transportation 2019)** [12] established that cumulative distance (**150–500 km** or **30–50 trips**) is the practical stabilization horizon for Pay-How-You-Drive (PHYD) behavioural scoring, motivating multi-trip weighted aggregation over single-trip snapshots.
- **Wawage & Deshpande (Mendeley Data, 2022)** [13] published an Indian-road smartphone accelerometer/gyroscope dataset across multi-day trips, providing a realistic benchmark for Indian road-surface vibration and driving-event classification.

### 2.4 Indian Used-Car Valuation and Regulatory Frameworks
Under **GR-8 of the IRDAI Indian Motor Tariff** [14], statutory IDV applies fixed age depreciation slabs: 5% ($\le 6\text{ months}$), 15% ($\le 1\text{ yr}$), 20% ($\le 2\text{ yrs}$), 30% ($\le 3\text{ yrs}$), 40% ($\le 4\text{ yrs}$), and 50% ($\le 5\text{ yrs}$). Under **GR-27**, No Claim Bonus (NCB) progresses from 20% (1 claim-free year) to 50% (5+ years) and resets to 0% upon any Own Damage (OD) claim—serving as an indirect market proxy for accident-free history. In addition, Indian resale values are strongly shaped by the **10,000–12,000 km/yr** usage norm, ownership serial, **BS4 vs. BS6** emission compliance (post-April 2020), and the **Delhi-NCR End-of-Life Vehicle (ELV)** directive capping diesel vehicles at **10 years** and petrol vehicles at **15 years** [15].

### 2.5 Grounded Neuro-Symbolic AI for Domain-Critical Advisories
Recent LLM engineering guidelines (e.g., Gemini API Structured Outputs and Grounded Calculation Patterns [16]) emphasize separating deterministic computation from natural-language explanation. By executing all arithmetic, regulatory rules, and ML scoring locally and passing a read-only JSON payload to a low-temperature LLM, systems eliminate numerical hallucination while preserving conversational explainability.

---

## CHAPTER 3: SYSTEM ARCHITECTURE & METHODOLOGY

### 3.1 High-Level System Architecture
The VHS platform follows an **offline-first, edge-intelligence architecture** comprising five tightly decoupled layers: (1) Multi-Modal Data Acquisition (ELM327 BLE OBD-II + 10 Hz Smartphone IMU + GPS), (2) Hands-Free Trip FSM & Tilt-Compensated Pre-Processing, (3) On-Device ML & 8-Factor VHS Scoring Engine, (4) Deterministic Indian Market Valuation Engine, and (5) Grounded Neuro-Symbolic AI Advisor.

```mermaid
flowchart TB
  subgraph Sensors["1. Multi-Modal Acquisition Layer"]
    OBD["ELM327 BLE OBD-II\n(RPM, Coolant, Speed, Load,\nThrottle, STFT, DTCs, PID 01 31, ATRV)"]
    IMU["Smartphone IMU (10 Hz)\n(3-Axis Accel + Gyroscope)"]
    GPS["GPS Location Stream\n(Speed & Distance Cross-Check)"]
    PROF["Vehicle Profile & Inspection\n(OEM Specs, Structural, Paint, Cabin, Tyres)"]
  end

  subgraph Edge["2. Hands-Free Telematics & Orientation Layer"]
    ORIENT["Gravity-Vector Auto-Calibration\n(3.0s Lock, Tilt-Compensated a_horiz,\nMotion-Gated Pickup Guard)"]
    FSM["4-State Hands-Free Trip FSM\n(idle -> armed -> running <-> pausedStop)\n+ Bounded Auto-Segmentation"]
  end

  subgraph ML_VHS["3. On-Device ML & 8-Factor Anti-Gaming VHS Engine"]
    ML_D["Driving Behaviour ML\n(31-Tree ExtraTrees, 14 IMU Feats)"]
    ML_V["Vehicle Condition ML\n(Dual-Head RF, 8 OBD + 8 Bench Feats)"]
    VHS["Age-Adaptive 8-Factor VHS (0-100)\n+ 7-Layer Anti-Gaming Engine\n+ 2-Tier Validity Gating"]
  end

  subgraph Val_AI["4. Valuation & Grounded AI Advisor Layer"]
    VAL["Deterministic Indian Valuation Engine\n(IRDAI GR-8 IDV vs VHS FMV,\nNCR ELV, BS4/BS6, Usage, NCB)"]
    JSON["Read-Only Grounded Context JSON"]
    AI["Gemini 2.5 Flash (temp=0.25)\n+ Deterministic Offline Fallback"]
  end

  IMU --> ORIENT --> FSM
  OBD --> FSM
  GPS --> FSM
  FSM --> ML_D --> VHS
  OBD --> ML_V --> VHS
  PROF --> VHS
  VHS --> VAL --> JSON --> AI
```

### 3.2 Age-Adaptive 8-Factor Vehicle Health Score (VHS)
The VHS engine evaluates a vehicle across **8 weighted dimensions** (base weights summing to $1.00$), combining live sensor telemetry with unforgeable physical and historical inspection signals:

| # | Factor | Base Weight | Key Inputs & Diagnostic Rules |
|---|---|---|---|
| 1 | **Engine & OBD ML Health** | **28%** | Dual-head RF ML score minus penalties for active Mode 03 DTCs (-14 first, -9 each additional, max -45), recent DTC clear (`PID 01 31 < 35 km`, -8), coolant overheating ($\ge 106^\circ\text{C}$: -22; $\ge 101^\circ\text{C}$: -10; cold high-RPM revving: -8), OEM redline RPM ratio ($> 0.90$: -10), STFT drift ($> 18\%$: -12), alternator voltage out of 13.4–14.6V (-8), clutch slip signature (-12). |
| 2 | **Driving Behaviour & Wear ML** | **18%** *(adaptive: 15–25%)* | 55% physics harsh-event analyzer + 45% 14-feature ExtraTrees ML ensemble; blended with mid-life Bayesian prior ($< 5$ trips) and 35% `historicalWearProxy` ($\ge 2$ yrs old). |
| 3 | **Mileage vs. OEM ARAI Efficiency** | **10%** | Compares observed/OBD-estimated km/L against a realistic Indian mixed-traffic target ($0.82 \times \text{OEM ARAI claim}$). |
| 4 | **Structural & Chassis Integrity** | **14%** | Minor repair (-28), major chassis damage (-60), flood/rust damage (-40), minor/major accident history (-8 / -25). |
| 5 | **Exterior Dent & Paint Zones** | **10%** | Zone-averaged condition (`original`: 100, `scratch`: 84, `dent`: 68, `repainted`: 62, `replaced`: 42) minus glass damage (-5 chipped, -14 cracked). |
| 6 | **Interior Cabin, Seats & AC** | **8%** | Seat wear/stains/tears (-7/-16/-28), dashboard trim (-6/-15), AC cooling (-14/-28), electricals (-10/-24). |
| 7 | **Tyres, Battery & Service** | **7%** | Tyre tread depth (0 to -35), DOT manufacturing age $> 5$ yrs (-5/tyre), battery age $> 30/42$ months (-5/-12), local/irregular service (-5/-18), expired insurance (-8). |
| 8 | **Chassis & Engine Mount Vibration** | **5%** | Tilt-compensated vertical vibration RMS analysis (engine mounts, strut bushes, wheel balancing). |

#### Mathematical Formulation
For a vehicle of exact fractional age $A$ (years) and odometer $O$ (km), the adaptive live-driving weight $w_{\text{drv}}(A, O)$ smoothly decays from $0.25$ (new car) to $0.15$ (mature/used car):
$$m = \max\left(\text{clip}\left(\frac{A - 1.0}{2.0}, 0, 1\right),\; \text{clip}\left(\frac{O - 10000}{15000}, 0, 1\right)\right), \qquad w_{\text{drv}} = 0.25 - 0.10\,m$$
The remaining 7 unforgeable factor weights are proportionally re-normalized by $s = \frac{1 - w_{\text{drv}}}{0.82}$, and a subtle natural aging drag is applied:
$$\text{VHS} = \text{clip}\left(w_{\text{drv}} S_{\text{drv}} + \sum_{i \neq \text{drv}} (s \cdot w_i)\, S_i - \left[0.08(100 - S_{\text{age}}) + 0.06(100 - S_{\text{odo}})\right],\; 5,\; 100\right)$$
Furthermore, the calculator outputs a **6-Subsystem Cause-and-Effect Report** (Engine & Cooling, Clutch & Gearbox, Brakes & Tyres, Suspension & Mounts, Body & Structure, Cabin & Electricals) linking driving events directly to predicted component wear (e.g., clutch slip ratio flagging clutch-plate replacement within 3,000–5,000 km).

### 3.3 Hands-Free 4-State Automatic Trip Lifecycle FSM
To eliminate manual button presses and handle Indian stop-and-go traffic cleanly, `TripProvider` implements a 4-state deterministic Finite State Machine:

```mermaid
stateDiagram-v2
    [*] --> idle
    idle --> armed : OBD BLE Connected\n(RPM >= 300 / Ignition ON)
    armed --> running : Speed >= 5 km/h\nsustained for 3s
    running --> pausedStop : Speed < 2 km/h\nsustained for >= 5s\n(Active timer pauses)
    pausedStop --> running : Speed >= 5 km/h\nsustained for 2s
    running --> running : Bounded Auto-Segment Roll\n(15 min or 10 km real;\n90s testing)
    running --> idle : Engine OFF (RPM == 0 for 10s)\n-> Auto-Save Trip
    pausedStop --> idle : Engine OFF (10s) OR\nStationary Dwell >= 180s (3 min)\n-> Auto-Save (if >= 30s & >= 50m)
```

Key design properties:
- **Zero-Inflation Traffic Pauses:** Waiting at red lights or railway crossings transitions to `pausedStop` after 5 s below 2 km/h, pausing the active driving timer without fragmenting the trip.
- **Deterministic Engine-Off Save:** Sustaining `RPM == 0` for 10 s (tolerating brief auto start-stop stalls $< 10\text{ s}$) triggers immediate trip finalization, SQLite persistence, and clean BLE disconnection to prevent overnight CAN-bus battery drain.
- **Bounded Auto-Segmentation:** Long highway drives automatically save and roll into consecutive segments every **15 minutes** or **10 km** (90 seconds in Testing Mode), bounding memory usage and ensuring crash-safe persistence.

### 3.4 Tilt-Compensated Gravity-Vector Orientation Auto-Calibration
Inspired by Nericell [4] and Wahlström et al. [6], `PlacementDetector` eliminates the need for a rigid windshield mount by calibrating arbitrary phone resting angles (dashboard, passenger seat, center console) at 10 Hz:
1. **Stillness Lock ($T_{\text{lock}} = 3.0\text{ s}$, 30 samples):** When $|\boldsymbol{\omega}| < 0.25\text{ rad/s}$, rolling 1-second accelerometer magnitude variance $\sigma^2(|\mathbf{a}|) < 0.15\text{ (m/s}^2)^2$, and $|\mathbf{a}| \in [8.8, 10.8]\text{ m/s}^2$ continuously for 3.0 s, the system locks the static gravity reference vector:
   $$\mathbf{g}_{\text{ref}} = (\bar{a}_x, \bar{a}_y, \bar{a}_z), \qquad \hat{\mathbf{u}}_g = \frac{\mathbf{g}_{\text{ref}}}{\|\mathbf{g}_{\text{ref}}\|}$$
2. **Tilt-Compensated Decomposition:** Every subsequent accelerometer sample $\mathbf{a}(t)$ is decomposed into dynamic linear acceleration, vertical road-bump acceleration, and orientation-invariant horizontal driving-maneuver acceleration:
   $$\mathbf{a}_{\text{dyn}}(t) = \mathbf{a}(t) - \mathbf{g}_{\text{ref}}, \qquad a_{\text{vert}} = \mathbf{a}_{\text{dyn}} \cdot \hat{\mathbf{u}}_g, \qquad \mathbf{a}_{\text{horiz}} = \mathbf{a}_{\text{dyn}} - a_{\text{vert}}\,\hat{\mathbf{u}}_g$$
   Because $\|\mathbf{a}_{\text{horiz}}\|$ lies strictly in the vehicle's horizontal plane, harsh acceleration, braking, and cornering are detected identically whether the phone lies flat, upright, or tilted at $45^\circ$.
3. **Motion-Gated Pickup Guard (Anti-Nagging UX):** Orientation unlocks if $|\boldsymbol{\omega}| > 1.0\text{ rad/s}$ for $0.5\text{ s}$ (5 samples) or low-pass filtered gravity drift exceeds $15^\circ$ ($\cos\Delta\theta < 0.9659$) for $1.0\text{ s}$ (10 samples). Crucially, haptic nudges are **completely suppressed when stopped/paused** (`speed < 5 km/h`), and capped at **maximum 2 nudges per pickup episode** (10 s cooldown) while moving, pausing IMU harsh-event scoring during handling to prevent false penalties.

### 3.5 The 7-Layer Anti-Gaming & Fraud-Resistance Framework
To ensure VHS cannot be gamed by sellers before a used-car sale or by drivers seeking artificial scores, the system enforces seven orthogonal defense layers:

| Layer | Mechanism | Concrete Rule / Threshold | Attack Vector Neutralized |
|---|---|---|---|
| **L1** | **Age-Adaptive Weighting** | Live driving weight shrinks smoothly from **25%** ($\le 1\text{ yr}, < 10\text{k km}$) to **15%** (mature cars); **85%** rests on unforgeable factors. | Seller driving gently for 1 day to inflate an abused car's VHS. |
| **L2** | **Mid-Life Bayesian Prior & Historical Wear Proxy** | For $< 5$ trips, blends observed score with service/accident prior; for cars $\ge 2\text{ yrs}$, $S_{\text{drv}} = 0.65\,S_{\text{raw}} + 0.35\,P_{\text{hist}}$. | 3 smooth test drives masking years of poor maintenance. |
| **L3** | **OBD-II DTC-Clear Tampering (`PID 01 31`)** | Flags `distanceSinceCodesClearedKm < 35–50 km` (-8 OBD pts, -22 historical proxy pts + explicit alert). | Seller wiping Check Engine Light codes right before buyer inspection. |
| **L4** | **Wear-to-KM & Odometer Rollback Cross-Check** | Flags $< 35\text{k km}$ with worn tyres/torn seats/irregular service (-24 proxy), $\ge 4\text{ yr}$ car with $< 8\text{k km}$ + wear (-12 proxy), and mileage $< 78\%$ OEM (-18 proxy). | Odometer tampering / meter reversal. |
| **L5** | **GPS vs. OBD-II Speed Spoofing Guard** | Sustained divergence between OBD speed (`PID 01 0D`) and GPS velocity sets `_speedSpoofFlagged = true` and rejects the trip. | Fake OBD simulator / bench rig or GPS spoofer. |
| **L6** | **Motion-Gated Placement & In-Hand Guard** | Detects pickup/tilt $> 15^\circ$ or $|\boldsymbol{\omega}| > 1.0\text{ rad/s}$; pauses IMU harsh-event scoring during unstable handling. | Hand-holding phone to dampen or fabricate G-forces. |
| **L7** | **Micro-Trip Rejection & 2-Tier Validity Gating** | Discards micro-trips ($< 30\text{ s}$ or $< 50\text{ m}$); gates final valuation into **Tier 1 Preliminary (45–72%)** vs. **Tier 2 Verified (80–96%)** requiring `ECT >= 80°C && km >= 5.0` or `>= 3 trips`. | Parking-lot micro-trips and cold-engine incomplete checks. |

### 3.6 Hybrid IRDAI IDV vs. VHS Fair Market Valuation & Grounded Gemini AI Advisor
`IndianValuationEngine` bridges statutory age-only depreciation with live mechanical health and Indian market rules:
1. **Statutory IRDAI GR-8 IDV Baseline:** Computes `irdaiIdv = basePrice * (1 - depPct / 100)` using exact IRDAI slabs (5%, 15%, 20%, 30%, 40%, 50% for $\le 5$ yrs; 55% + 5%/yr capped at 80% beyond 5 yrs).
2. **Itemized Deterministic Market Adjustments:**
   - *Odometer vs. 12,000 km/yr Norm:* Up to $+6\%$ premium ($< 10\text{k km/yr}$) or up to $-16\%$ deduction ($> 13.5\text{k km/yr}$).
   - *VHS Mechanical & Driving Delta (vs. 75 baseline):* $+0.45\%/\text{pt}$ above 75 (cap $+12\%$); $-0.65\%/\text{pt}$ below 75 (cap $-26\%$).
   - *Accident, NCB Proxy, Structural & Flood:* Clean + Comprehensive ($+2\%$); Minor/Major accident ($-6\% / -18\%$); Minor/Major structural ($-4\% / -12\%$); Flood/Rust ($-15\%$); Expired policy ($-2\%$).
   - *Ownership & Service Record:* 1st/2nd/3rd+ owner ($+2\% / -5\% / -11\%$); Authorized/Local/Irregular service ($+2\% / -2\% / -7\%$).
   - *BS4/BS6 & Delhi-NCR ELV Rule:* Detects `DL`, `HR`, `UP16` (Noida), `UP14` (Ghaziabad) RTO prefixes. Applies BS4 discount ($-10\%$ diesel, $-5\%$ petrol) vs. BS6 ($+2\%$), and Delhi-NCR ELV cliffs (10-yr diesel / 15-yr petrol: up to $-20\%$ with $\le 3$ yrs left, $-35\%$ at ELV limit).
   - *Resale Range & Verdict:* Outputs $\pm 4\%$ Fair Market Range and a deterministic verdict (`Strong Buy / Hold`, `Fair Market Buy`, `Negotiate Discount`, or `High Risk / Avoid`).
3. **Grounded Neuro-Symbolic AI Advisor (`VhsAiAdvisor`):** Serializes the complete `IndianValuationReport`, `latest_trip`, and `live_obd` snapshot into a **read-only JSON payload** passed to **Gemini 2.5 Flash** (`temperature = 0.25`, `maxOutputTokens = 550`) under strict anti-hallucination prompt rules (*"Orchestrator/Explainer ONLY — never recalculate or invent prices or fault codes"*). It supports English, Hindi, and Hinglish queries and automatically falls back to a deterministic offline advisor if no API key or internet connection is available.

---

## CHAPTER 4: IMPLEMENTATION & ON-DEVICE MACHINE LEARNING MODELS

### 4.1 Software Stack and Two-Flavor Build Architecture
The mobile application is developed in **Flutter (Dart SDK $\ge 3.0.0$)** using `provider` state management, `flutter_blue_plus` for ELM327 BLE GATT communication, `sensors_plus` (10 Hz IMU), `geolocator` (GPS), `sqflite` (offline SQLite trip storage), `fl_chart` (telemetry visualizations), and `http` (Gemini REST API).

To support both real-world deployment and controlled academic demonstration without code-level hacks, `AppConfig` implements a **compile-time 2-flavor architecture**:
- **Production Flavor (`--dart-define=APP_FLAVOR=production` $\rightarrow$ `VHS-Production.apk`):** Strictly enforces live ELM327 BLE OBD-II hardware; hides all simulation toggles.
- **Testing Flavor (`--dart-define=APP_FLAVOR=testing` $\rightarrow$ `VHS-Testing-Demo.apk`):** Enables deterministic simulated OBD-II profiles (Healthy, Overheating, Faulty/DTC, Aggressive) and 90-second segment rolls for examiner viva demonstrations, transparently badged as *Testing Mode (Simulated Data)*.

### 4.2 Stage-1 Python ML Pipeline & Leak-Free Benchmarking
Prior to mobile deployment, an offline Python pipeline (`F:\VHS_Project_Complete`) was developed on **14 raw accelerometer trip recordings** across 7 days from the **Wawage & Deshpande (2022)** Indian driving dataset [13]:
- **Windowing:** Each trip is segmented into non-overlapping **5-second windows** (discarding incomplete windows with $\le 50$ samples), yielding **506 labeled windows**.
- **Labeling & Leakage Prevention:** Ground-truth behaviour labels (`Normal`, `Aggressive`, `Risky`) are derived from pooled jerk percentiles (`jerk_mean` at 33rd/66th percentiles; `jerk_max` at 66th/90th percentiles). Crucially, **all `jerk_*` columns are strictly excluded from model input features** to prevent data leakage (which would otherwise allow a tree to trivially reverse-engineer the threshold rule at 100% artificial accuracy). Models are trained strictly on 4 orientation-invariant acceleration magnitude features (`mag_mean`, `mag_std`, `mag_max`, `mag_min`) using a **70/30 stratified train/test split** (354 train / 152 test).

### 4.3 Production On-Device Dart Compact Flat-Array Ensembles
Deploying TFLite or ONNX runtimes adds 15–30 MB of native binary overhead and ABI compatibility issues on budget Android devices. Instead, trained scikit-learn tree ensembles are compiled into **zero-dependency, constant-memory flat-array Dart classes** (`_FlatTree` / `_VehFlatTree`) storing parallel arrays (`feat[]`, `left[]`, `right[]`, `thresh[]`, `probs[]`) traversed in a tight `while` loop with sub-millisecond latency:

1. **Driving Behaviour Classifier (`driving_behaviour_classifier.dart`):**
   - **Architecture:** 31-Tree ExtraTrees Ensemble.
   - **Input Vector (14 features):** 10 accelerometer magnitude statistics (`accel_mean`, `accel_std`, `accel_max`, `accel_min`, `accel_range`, `accel_iqr`, `accel_p90`, `accel_p10`, `accel_crest`, `accel_mad`) + 4 gyroscope statistics (`gyro_mean`, `gyro_std`, `gyro_max`, `gyro_min`).
   - **Output:** Soft probability distribution across `['Aggressive', 'Normal', 'Risky']`, fused 45% ML + 55% physics analyzer.
   - **Performance:** **75.21%** held-out test accuracy, **0.754** weighted F1.

2. **Vehicle Condition Classifier (`vehicle_condition_classifier.dart`):**
   - **Architecture:** Dual-Head Compact Flat-Array Random Forest Ensemble.
   - **Primary Live ELM327 OBD-II Head (8 features):** `engine_rpm`, `coolant_temp`, `engine_load`, `throttle_pos`, `vehicle_speed`, `stft_bank1`, `rpm_speed_ratio` ($\text{RPM} / (\text{Speed} + 5)$), and `load_throttle_delta` ($\text{Load} - \text{Throttle}$). **Accuracy: 96.05% | F1: 0.960**.
   - **Secondary Bench-Sensor Head (8 features, optional when hardware reports oil/coolant pressure $> 0.05$ bar):** `rpm`, `lub_oil_pressure`, `fuel_pressure`, `coolant_pressure`, `lub_oil_temp`, `coolant_temp`, `lub_temp - coolant_temp`, and `lub_press / (rpm/1000 + 0.1)`. **Accuracy: 66.36%**. Fused 75% OBD + 25% Bench when available; safely skipped without penalizing Indian BS4/BS6 ECUs that omit oil-pressure PIDs.
   - **Deterministic Safety Override:** Guarantees critical alerts (`probNeedsAttention += 0.65`, capped at 0.98) if `coolant >= 106°C`, `|stft| >= 22%`, or `rpm > 600 && lubPress < 1.1 bar`.

---

## CHAPTER 5: EVALUATION, VALIDATION SCENARIOS & METRICS

### 5.1 Stage-1 Python Model Comparison & Feature Importance
Table 5.1 reports the leak-free 70/30 stratified test performance on the 506-window Indian driving dataset (`F:\VHS_Project_Complete\data\processed\model_comparison_results.csv`):

| Model | Hyperparameters | Test Accuracy (%) | Weighted F1 | Training Time (s) |
|---|---|---:|---:|---:|
| **Decision Tree** | `max_depth=6` | **86.84%** | **0.867** | **0.0068** |
| **Random Forest** | `n_estimators=200, max_depth=8` | **86.18%** | **0.862** | 0.2632 |
| **HistGradientBoosting** *(XGBoost-equiv.)* | `max_iter=200` | 83.55% | 0.835 | 0.2387 |

**Random Forest Feature Importance (`feature_importance.csv`):**
- `mag_std` (acceleration variance/dispersion): **50.84%**
- `mag_max` (peak positive shock/event): **21.41%**
- `mag_min` (peak negative drop/braking trough): **20.75%**
- `mag_mean` (average magnitude near $9.81\text{ m/s}^2$): **7.00%**

This confirms physically that **acceleration dispersion (`mag_std`) and peak excursions (`mag_max`, `mag_min`)**—not mean gravity—are the dominant discriminators of aggressive and risky driving.

### 5.2 Production On-Device Dart ML Performance Summary
| On-Device Model | Ensemble Type | Feature Count | Classes | Held-Out Accuracy | Weighted F1 | Runtime Footprint |
|---|---|---:|---|---:|---:|---|
| **Driving Behaviour** | 31-Tree ExtraTrees | 14 (10 Accel + 4 Gyro) | Aggressive, Normal, Risky | **75.21%** | **0.754** | Pure Dart, $< 1\text{ ms}$, 0 native libs |
| **Vehicle Condition (OBD-II)** | Random Forest (Primary) | 8 Live ELM327 PIDs | Normal, NeedsAttention | **96.05%** | **0.960** | Pure Dart, $< 1\text{ ms}$, 0 native libs |
| **Vehicle Condition (Bench)** | Random Forest (Secondary) | 8 Bench Sensors | Normal, NeedsAttention | **66.36%** | — | Activated only if oil/coolant press $> 0.05$ bar |

### 5.3 Indian Used-Car Valuation Case Study (IRDAI IDV vs. VHS Fair Market Value)
To demonstrate how VHS resolves the information asymmetry of statutory age-only IDV, consider two **4-year-old vehicles** with identical **₹10.00 Lakh** ex-showroom price (both carry an identical **IRDAI GR-8 IDV of ₹6.00 Lakh** at 40% statutory depreciation):

| Parameter | Case A: Well-Maintained BS6 Petrol (Non-NCR) | Case B: Abused BS4 Diesel (Delhi-NCR, `DL` RTO) |
|---|---|---|
| **Base Ex-Showroom / IRDAI GR-8 IDV** | ₹10.00 L / **₹6.00 L** (40% dep.) | ₹10.00 L / **₹6.00 L** (40% dep.) |
| **Usage (vs. 12,000 km/yr norm)** | 7,500 km/yr (+3.38% $\rightarrow$ **+₹20.3k**) | 22,000 km/yr (-11.0% $\rightarrow$ **-₹66.0k**) |
| **VHS Score (vs. 75 baseline)** | **91.0 / 100** (+7.20% $\rightarrow$ **+₹43.2k**) | **52.0 / 100** (-14.95% $\rightarrow$ **-₹89.7k**) |
| **Accident / NCB / Structural** | None + Comprehensive (+2% $\rightarrow$ **+₹12.0k**) | Minor accident (-6% $\rightarrow$ **-₹36.0k**) |
| **Ownership & Service History** | 1st Owner + Authorized OEM (+4% $\rightarrow$ **+₹24.0k**) | 2nd Owner + Irregular (-12% $\rightarrow$ **-₹72.0k**) |
| **Emission & Delhi-NCR ELV Rule** | BS6 (+2% $\rightarrow$ **+₹12.0k**) | BS4 Diesel (-10%) + NCR 6 yrs left $\rightarrow$ **-₹60.0k** |
| **VHS Fair Market Value (FMV)** | **₹7.12 Lakh** *(+18.6% vs. IDV)* | **₹2.76 Lakh** *(-54.0% vs. IDV)* |
| **Estimated Resale Range ($\pm 4\%$)** | **₹6.83 L – ₹7.40 L** | **₹2.65 L – ₹2.87 L** |
| **Buy / Sell Verdict** | **Strong Buy / Hold** | **High Risk / Avoid** |

Despite identical ₹6.00 L IRDAI IDVs, VHS transparently separates the two vehicles by **₹4.36 Lakh**, with every rupee itemized and explainable by the grounded AI Advisor.

### 5.4 Validation of Hands-Free Telematics & Anti-Gaming Edge Cases
| Validation Scenario | Expected System Behaviour | Verification Result |
|---|---|---|
| **Arbitrary Tilt ($45^\circ$ on seat)** | Locks $\mathbf{g}_{\text{ref}}$ after 3.0 s stillness; computes tilt-compensated $\mathbf{a}_{\text{horiz}}$. | Verified in `PlacementDetector` |
| **Red-Light Phone Pickup ($< 5\text{ km/h}$)** | Suppresses haptic alerts & penalties completely while `pausedStop` or `armed`. | Verified via `setVehicleMoving(false)` |
| **Mid-Drive Pickup ($\ge 5\text{ km/h}$)** | Caps haptic nudges at $\le 2$ (10 s cooldown); pauses IMU harsh-event scoring. | Verified (`_maxNudgesPerEpisode = 2`) |
| **Seller Wipes DTCs 15 km Before Sale** | `PID 01 31 < 50 km` deducts -8 OBD / -22 proxy pts & raises anti-gaming alert. | Verified in `VHSCalculator` |
| **Unsupported Indian PIDs (`oilPress = 0`)** | Secondary bench ML head skipped; no zero-substitution penalty applied. | Verified (`lubPress > 0.05` gate) |
| **Offline / Missing Gemini API Key** | `VhsAiAdvisor` seamlessly returns deterministic itemized offline explanation. | Verified (`Offline Fallback` path) |

---

## CHAPTER 6: LIMITATIONS & FUTURE WORK

### 6.1 Transparent Limitations
1. **Short-Trip vs. Longitudinal Stability:** While a 2-minute / 50 m screening gate detects active DTCs, recent DTC clearing (`PID 01 31`), battery voltage (`ATRV`), and instantaneous harsh events, full SAE J1979 non-continuous readiness (Catalyst, EVAP, O2 aging) requires a 10–15 minute warm-up (`ECT >= 80°C`, Closed Loop), and actuarial driver-risk convergence requires 150–500 km / 30+ trips [10]–[12]. VHS transparently communicates this via **Tier 1 Preliminary** vs. **Tier 2 Verified** confidence badges.
2. **Odometer PID Availability in India:** Standard `Mode 01 PID A6` (Odometer) is rarely populated on mass-market Indian BS4/BS6 powertrain ECUs, necessitating a hybrid monotonic rule (manual baseline + cumulative GPS/OBD distance) alongside wear-to-km fraud cross-checks.
3. **Android OEM Background Killers & Dongle Drain:** Aggressive Indian-market Android skins (MIUI/HyperOS, ColorOS) can throttle background BLE/GPS without Foreground Service exemption, and cheap ELM327 clones draw 20–100 mA continuously on Pin 16. VHS mitigates CAN-bus wake lock by disconnecting BLE immediately upon Engine-OFF (`RPM == 0` for 10 s) and recommends auto-sleep adapters (Vgate iCar Pro BLE / OBDLink CX, 1–5 mA standby) [17].

### 6.2 Future Work
- **Proprietary Mode 22 / UDS PID Decoding:** Extending BLE interrogation to OEM-specific Indian ECUs (Maruti Suzuki, Hyundai, Tata, Mahindra) for instrument-cluster odometer, DPF soot load (BS6 diesel), and EV State-of-Health (SoH) / cell-voltage telemetry.
- **Federated & Personalized Driver Models:** Updating on-device driving thresholds across multi-month longitudinal trips using federated learning without uploading raw GPS traces.
- **Computer-Vision Exterior Inspection:** Integrating smartphone camera dent/scratch/repaint detection into Factor 5 (Exterior Zones) to automate physical scoring alongside OBD-II telemetry.
- **Cryptographically Signed VHS Certificates:** Anchoring Tier 2 Verified VHS reports with VIN (`Mode 09 PID 02`) and timestamp signatures for direct integration with Indian used-car marketplaces and motor insurers.

---

## REFERENCES

1. SAE International, *"E/E Diagnostic Test Modes (SAE J1979 / ISO 15031-5),"* 2017. Available: https://www.sae.org/standards/content/j1979/
2. Automotive Research Association of India (ARAI), *"AIS-137: Test Method, Testing Equipment and Related Procedures for Type Approval and Conformity of Production (COP) Testing of M and N Category Vehicles having GVW not exceeding 3500 kg (BS-VI OBD-II),"* Ministry of Road Transport and Highways, Govt. of India, 2019.
3. OBD Auto Doctor, *"OBD-II Readiness Monitors and Drive Cycles Explained."* Available: https://www.obdautodoctor.com/tutorials/obd-readiness-monitors-explained/
4. P. Mohan, V. N. Padmanabhan, and R. Ramjee, *"Nericell: Rich monitoring of road and traffic conditions using mobile smartphones,"* in Proc. 6th ACM Conference on Embedded Network Sensor Systems (SenSys), 2008, pp. 323–336.
5. D. A. Johnson and M. M. Trivedi, *"Driving style recognition using a smartphone as a sensor platform,"* in Proc. 14th IEEE International Conference on Intelligent Transportation Systems (ITSC), 2011, pp. 1609–1615.
6. J. Wahlström, I. Skog, and P. Händel, *"Smartphone-based vehicle telematics: A ten-year anniversary,"* IEEE Transactions on Intelligent Transportation Systems, vol. 18, no. 10, pp. 2802–2825, Oct. 2017.
7. Cambridge Mobile Telematics, *"DriveWell Telematics Platform & Motion-Gated Distraction Detection."* Available: https://www.cmtelematics.com/
8. DriveQuant & Damoov, *"Automatic Trip Detection Lifecycle and Stationary Dwell Benchmarks."* Available: https://www.drivequant.com/
9. J. Paefgen, T. Staake, and F. Thiesse, *"Evaluation and aggregation of pay-as-you-drive insurance rate factors: A classification analysis approach,"* Decision Support Systems, vol. 56, pp. 192–201, 2013.
10. P. Baecke and L. Bocca, *"The value of vehicle telematics data in insurance risk selection processes,"* Decision Support Systems, vol. 98, pp. 69–79, 2017.
11. R. Verbelen, K. Antonio, and G. Claeskens, *"Unravelling the predictive power of telematics data in car insurance pricing,"* Journal of the Royal Statistical Society: Series C (Applied Statistics), vol. 67, no. 5, pp. 1275–1304, 2018.
12. M. Ayuso, M. Guillen, and J. P. Nielsen, *"Improving automobile insurance ratemaking using telematics: Incorporating mileage and driver behaviour data,"* Transportation, vol. 46, pp. 735–752, 2019.
13. P. Wawage and Y. Deshpande, *"Smartphone Sensor Dataset for Driver Behavior Analysis,"* Mendeley Data, 2022.
14. Insurance Regulatory and Development Authority of India (IRDAI) & General Insurance Council, *"Indian Motor Tariff: GR-8 (Insured's Declared Value) and GR-27 (No Claim Bonus)."* Available: https://www.gicouncil.in/
15. Transport Department, Government of NCT of Delhi, *"Guidelines for Handling End-of-Life Vehicles (ELV) in Delhi-NCR (10-Year Diesel / 15-Year Petrol)."* Available: https://transport.delhi.gov.in/
16. Google AI for Developers, *"Gemini API: Structured Outputs and Grounded Calculation Patterns."* Available: https://ai.google.dev/gemini-api/docs/structured-output
17. OBDLink & Vgate, *"OBD-II Parasitic Drain and Auto-Sleep Benchmarks (BatterySaver Technology)."* Available: https://www.obdlink.com/
