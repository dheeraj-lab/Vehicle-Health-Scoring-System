# An Anti-Gaming, Hands-Free On-Device ML and OBD-II Telematics Framework for Vehicle Health Scoring and Used-Car Valuation in India

*[Author Name]*, *[Supervisor Name]*  
*Department of Computer Science and Engineering, [University / Institute Name], India*  
*Email: [author@university.edu]*

---

## Abstract

Used-car valuation and motor insurance pricing in India rely predominantly on age-based statutory depreciation schedules—notably the Insurance Regulatory and Development Authority of India (IRDAI) GR-8 Insured Declared Value (IDV)—and subjective visual inspections. Consequently, hidden mechanical wear, aggressive driving history, odometer manipulation, and pre-sale Diagnostic Trouble Code (DTC) clearing remain unpriced. This paper proposes the **Vehicle Health Score (VHS)** framework, an offline-first mobile telematics and valuation architecture running on Android smartphones paired with low-cost ELM327 Bluetooth Low Energy (BLE) OBD-II adapters. VHS integrates: (1) an **Age-Adaptive 8-Factor Health Index** (0–100) dynamically shifting weight from live driving (25% new $\rightarrow$ 15% mature) to unforgeable mechanical and physical factors (85%); (2) **Hands-Free Telematics** combining a 4-state trip lifecycle Finite State Machine (`idle` $\rightarrow$ `armed` $\rightarrow$ `running` $\leftrightarrow$ `pausedStop`) with **Tilt-Compensated Gravity-Vector Orientation Auto-Calibration** for mount-free placement; (3) **Zero-Dependency On-Device ML Ensembles** compiled as flat-array Dart trees—a 31-tree ExtraTrees Driving Behaviour Classifier (14 IMU features, **75.21%** test accuracy, **0.754** F1; benchmarked against a leak-free 506-window Indian driving dataset achieving **86.84%** Decision Tree / **86.18%** Random Forest accuracy) and a Dual-Head OBD-II Vehicle Condition Random Forest (**96.05%** accuracy, **0.960** F1); (4) a **7-Layer Anti-Gaming Framework** neutralizing DTC wiping (`PID 01 31`), wear-to-odometer anomalies, speed spoofing, and short-drive masking; and (5) a **Hybrid IRDAI IDV vs. VHS Valuation Engine** coupled with a read-only JSON-grounded Gemini 2.5 Flash advisor and deterministic offline fallback. Case-study evaluation demonstrates that two 4-year-old vehicles sharing an identical ₹6.00 Lakh IRDAI IDV are transparently separated by ₹4.36 Lakh based on verified mechanical health, usage intensity, and Delhi-NCR/BS4-BS6 regulatory compliance.

## Index Terms

*Anti-Gaming Telematics, Grounded Neuro-Symbolic AI, Hands-Free Trip Segmentation, Indian Used-Car Valuation, IRDAI IDV, OBD-II Diagnostics, On-Device Machine Learning, Tilt-Compensated IMU, Vehicle Health Score.*

---

## I. Introduction

India's pre-owned passenger vehicle market exhibits acute information asymmetry. Under **GR-8 of the IRDAI Indian Motor Tariff** [1], statutory Insured Declared Value (IDV) applies uniform age-only depreciation (5% at $\le 6$ months up to 50% at 5 years). While transparent for insurance underwriting, age-only depreciation cannot distinguish a highway-cruised, OEM-serviced vehicle from an abused, overheated, or accident-repaired car of the same vintage.

Prior smartphone telematics and Usage-Based Insurance (UBI) systems have addressed isolated facets of this problem—such as harsh-braking detection [2], [3] or basic OBD-II fault reading [4]—yet four practical barriers impede real-world adoption for pre-owned vehicle valuation in India:
1. **Gaming Vulnerability:** Sellers can wipe Check Engine Light (MIL) fault codes (`Mode 04`) or drive gently for 5 minutes prior to inspection to artificially inflate a short-trip score.
2. **Mount & UX Friction:** Requiring fixed windshield mounts and manual trip start/stop triggers leads to high user drop-off, while continuous phone-handling vibrations at Indian traffic lights cause alert fatigue.
3. **Cloud & Native Runtime Overhead:** Streaming high-frequency IMU/OBD telemetry to cloud servers or bundling heavy TensorFlow Lite/ONNX runtimes increases latency, data cost, and APK footprint on budget smartphones.
4. **LLM Hallucination Risk:** Direct use of Large Language Models (LLMs) for automotive valuation risks fabricated rupee prices and invented ECU fault codes.

This paper makes the following contributions:
- We formulate an **Age-Adaptive 8-Factor VHS** model and a **7-Layer Anti-Gaming Framework** grounded in SAE J1979 OBD-II standards [5] and actuarial UBI stability literature [6]–[8].
- We engineer a **Hands-Free 4-State Trip FSM** with **Tilt-Compensated Gravity-Vector Auto-Calibration** and motion-gated anti-nagging UX.
- We deploy **zero-dependency flat-array on-device ML ensembles** in pure Dart achieving **96.05%** OBD-II condition accuracy and **75.21%** 14-feature IMU driving accuracy (validated against a leak-free **86.84%** Indian-road benchmark).
- We present a **Deterministic Indian Valuation Engine** (IRDAI GR-8 IDV vs. VHS Fair Market Value, BS4/BS6, Delhi-NCR ELV) paired with a **Neuro-Symbolic Grounded Gemini 2.5 Flash Advisor** guaranteeing zero arithmetic hallucination.

---

## II. Related Work

### A. Smartphone Telematics & Orientation Invariance
Mohan et al. (*Nericell*, SenSys 2008) [2] introduced virtual reorientation via Euler angles using stationary gravity-vector estimation to overcome arbitrary phone placement. Johnson and Trivedi (*MIROAD*, ITSC 2011) [3] fused smartphone accelerometers and gyroscopes for aggressive-maneuver detection. Wahlström et al. (IEEE T-ITS 2017) [9] formalized the smartphone mobility problem, advocating gravity-vector tilt compensation, vertical-vs-horizontal plane separation, and gyroscope-based handling suppression. Commercial UBI platforms (Cambridge Mobile Telematics, DriveQuant) [10] further established motion-gated distraction nudges and 2–5 minute stationary dwell timeouts for automatic trip termination.

### B. OBD-II Standards & Actuarial Telematics Stability
SAE J1979 / ISO 15031-5 [5] (enforced in India under AIS-137 for BS6 vehicles [11]) specifies that fuel-trim diagnostics (`PID 01 06/07`) are valid only in Closed Loop (`PID 01 03 = 2`) once Engine Coolant Temperature (`PID 01 05`) reaches $\ge 80^\circ\text{C}$, while `PID 01 31` (*Distance Since DTCs Cleared*) exposes recent ECU resets. In actuarial UBI research, Paefgen et al. [12], Baecke and Bocca [6], Verbelen et al. [7], and Ayuso et al. [8] demonstrated that micro-trips ($< 1\text{–}2\text{ km}$) suffer from the *Law of Small Numbers*, whereas multi-trip aggregation (30–50 trips / 150–500 km / ~3 months) stabilizes behavioural risk scores. Wawage and Deshpande [13] provided an Indian-road smartphone IMU dataset capturing local road-surface and traffic dynamics.

### C. Gap Analysis
No prior work unifies hands-free tilt-compensated IMU telematics, live ELM327 OBD-II ML diagnostics, multi-layer anti-gaming fraud checks, Indian statutory IRDAI/NCR/BS6 resale valuation, and a hallucination-proof Neuro-Symbolic LLM advisor in a single offline-first mobile architecture.

---

## III. Proposed VHS Architecture & Anti-Gaming Methodology

### A. Hands-Free 4-State Trip FSM & Tilt-Compensated IMU
The mobile client (`TripProvider`) executes a deterministic 4-state Finite State Machine:
- `idle` $\rightarrow$ `armed`: Triggered upon ELM327 BLE connection (`RPM >= 300`); active duration remains `00:00`.
- `armed` $\rightarrow$ `running`: Triggered when vehicle speed $\ge 5\text{ km/h}$ is sustained for $3\text{ s}$ (filtering GPS jitter).
- `running` $\rightarrow$ `pausedStop`: Triggered when speed $< 2\text{ km/h}$ for $\ge 5\text{ s}$, pausing active duration during Indian traffic lights. Resumes (`pausedStop` $\rightarrow$ `running`) after $\ge 5\text{ km/h}$ for $2\text{ s}$.
- **Auto-End & Auto-Save:** Triggered deterministically on Engine-OFF (`RPM == 0` for $10\text{ s}$, cleanly disconnecting BLE to prevent overnight Pin-16 CAN-bus battery drain) or stationary dwell $\ge 180\text{ s}$ ($3\text{ min}$). Micro-trips ($< 30\text{ s}$ or $< 50\text{ m}$) are discarded. Continuous drives auto-save bounded segments every $15\text{ min}$ or $10\text{ km}$ ($90\text{ s}$ in Testing Mode).

For mount-free placement (`PlacementDetector`, 10 Hz), stillness for $T_{\text{lock}} = 3.0\text{ s}$ ($|\boldsymbol{\omega}| < 0.25\text{ rad/s}$, $\sigma^2(|\mathbf{a}|) < 0.15\text{ (m/s}^2)^2$, $|\mathbf{a}| \in [8.8, 10.8]\text{ m/s}^2$) locks the static gravity vector $\mathbf{g}_{\text{ref}}$ and unit direction $\hat{\mathbf{u}}_g = \mathbf{g}_{\text{ref}} / \|\mathbf{g}_{\text{ref}}\|$. Dynamic acceleration is decomposed into vertical (road-bump) and orientation-invariant horizontal (driving-maneuver) planes:
$$\mathbf{a}_{\text{dyn}}(t) = \mathbf{a}(t) - \mathbf{g}_{\text{ref}}, \quad a_{\text{vert}} = \mathbf{a}_{\text{dyn}} \cdot \hat{\mathbf{u}}_g, \quad \mathbf{a}_{\text{horiz}} = \mathbf{a}_{\text{dyn}} - a_{\text{vert}}\hat{\mathbf{u}}_g$$
Pickup instability ($|\boldsymbol{\omega}| > 1.0\text{ rad/s}$ for $0.5\text{ s}$ or gravity drift $> 15^\circ$ for $1.0\text{ s}$) pauses IMU harsh-event scoring; haptic nudges are suppressed below $5\text{ km/h}$ and capped at $\le 2$ per episode ($10\text{ s}$ cooldown).

### B. Age-Adaptive 8-Factor Vehicle Health Score (VHS)
VHS fuses 8 scored factors ($S_i \in [0, 100]$) with base weights: Engine & OBD ML ($0.28$), Driving Behaviour & Wear ($0.18$), Mileage vs. OEM ARAI ($0.10$, target $= 0.82 \times \text{ARAI}$), Structural & Chassis ($0.14$), Exterior Dent/Paint ($0.10$), Interior Cabin & AC ($0.08$), Tyres/Battery/Service ($0.07$), and Chassis Vibration ($0.05$).

For vehicle age $A$ (years) and odometer $O$ (km), live driving weight $w_{\text{drv}}$ decays smoothly from $0.25$ (new car) to $0.15$ (mature car):
$$m = \max\left(\text{clip}\left(\frac{A-1}{2}, 0, 1\right),\, \text{clip}\left(\frac{O-10000}{15000}, 0, 1\right)\right), \quad w_{\text{drv}} = 0.25 - 0.10\,m$$
Scaling the remaining 7 unforgeable weights by $s = (1 - w_{\text{drv}})/0.82$:
$$\text{VHS} = \text{clip}\left(w_{\text{drv}} S_{\text{drv}} + \sum_{i \neq \text{drv}} s w_i S_i - 0.08(100 - S_{\text{age}}) - 0.06(100 - S_{\text{odo}}),\, 5,\, 100\right)$$

### C. 7-Layer Anti-Gaming Framework
1. **L1 — Age-Adaptive Weight Cap:** Caps live driving influence at 15% for used vehicles (85% unforgeable factors).
2. **L2 — Bayesian Prior & Historical Wear Proxy:** Blends $< 5$ trips with a service/accident prior; for $A \ge 2\text{ yrs}$, $S_{\text{drv}} = 0.65\,S_{\text{raw}} + 0.35\,P_{\text{hist}}$.
3. **L3 — OBD DTC-Clear Tamper Check (`PID 01 31`):** Penalizes `distanceSinceCodesClearedKm < 35–50 km` (-8 OBD, -22 proxy + alert).
4. **L4 — Wear-to-KM & Odometer Rollback Guard:** Flags $< 35\text{k km}$ with severe tyre/seat/service wear (-24 proxy), $A \ge 4\text{ yrs}$ with $< 8\text{k km}$ + wear (-12 proxy), and real mileage $< 78\%$ OEM (-18 proxy).
5. **L5 — GPS vs. OBD Speed Spoofing Check:** Sustained speed mismatch invalidates the trip (`isValidTrip = false`).
6. **L6 — Motion-Gated Placement Guard:** Pauses IMU scoring during in-hand manipulation.
7. **L7 — Micro-Trip Filter & 2-Tier Validity Gating:** Discards trips $< 30\text{ s}$ / $< 50\text{ m}$; classifies confidence as **Tier 1 Preliminary (45–72%)** vs. **Tier 2 Verified Final VHS (80–96%)** requiring `ECT >= 80°C && km >= 5.0` or `>= 3 trips`.

### D. Zero-Dependency On-Device ML & Neuro-Symbolic Advisor
Trained tree ensembles are transpiled into constant-memory flat-array Dart structs (`feat[]`, `left[]`, `right[]`, `thresh[]`, `probs[]`) requiring zero native libraries and $< 1\text{ ms}$ inference:
- **Driving Behaviour Classifier:** 31-tree ExtraTrees over 14 IMU features (10 accelerometer magnitude stats + 4 gyroscope stats), fused 45% ML + 55% physics analyzer.
- **Dual-Head Vehicle Condition Classifier:** Primary 8-feature Live ELM327 OBD-II Random Forest (`rpm`, `coolant`, `load`, `throttle`, `speed`, `stft`, `rpm/(speed+5)`, `load-throttle`) + optional 8-feature Bench-Sensor head (activated only if `lubOilPressure > 0.05` and `coolantPressure > 0.05` bar, preventing zero-substitution penalties on Indian ECUs) + deterministic safety override (`coolant >= 106°C` or `|stft| >= 22%`).

For valuation, `IndianValuationEngine` computes IRDAI GR-8 IDV and applies deterministic adjustments for annual usage (vs. 12,000 km/yr), VHS delta (vs. 75 baseline), accident/NCB/flood history, ownership/service, BS4/BS6 norms, and Delhi-NCR ELV caps (10-yr diesel / 15-yr petrol for `DL`, `HR`, `UP14`, `UP16`). The resulting read-only JSON is passed to **Gemini 2.5 Flash** (`temperature = 0.25`) strictly as a multilingual (English/Hindi/Hinglish) explainer—never a calculator—with automatic deterministic offline fallback.

---

## IV. Experimental Results & Valuation Case Study

### A. Leak-Free Stage-1 Python ML Benchmark (Indian Driving Data)
Using 14 raw accelerometer recordings across 7 days from Wawage & Deshpande [13], we segmented 5-second windows ($> 50$ samples/window $\rightarrow$ **506 windows**) and derived `Normal`/`Aggressive`/`Risky` labels from pooled jerk percentiles (`jerk_mean` p33/p66; `jerk_max` p66/p90). To eliminate data leakage, all `jerk_*` columns were excluded from model inputs; models were trained solely on 4 orientation-invariant magnitude features (`mag_mean`, `mag_std`, `mag_max`, `mag_min`) under a 70/30 stratified split (354 train / 152 test):

| Model | Test Accuracy (%) | Weighted F1 | Train Time (s) |
|---|---:|---:|---:|
| **Decision Tree** (`max_depth=6`) | **86.84** | **0.867** | **0.0068** |
| **Random Forest** (`200 trees, depth=8`) | **86.18** | **0.862** | 0.2632 |
| **HistGradientBoosting** (`200 iter`) | 83.55 | 0.835 | 0.2387 |

Random Forest feature importances confirm physical validity: `mag_std` (**50.84%**), `mag_max` (**21.41%**), `mag_min` (**20.75%**), and `mag_mean` (**7.00%**).

### B. Production On-Device Dart Ensemble Metrics
| On-Device Model | Architecture | Features | Held-Out Acc. | F1 |
|---|---|---:|---:|---:|
| **Driving Behaviour** | 31-Tree ExtraTrees | 14 IMU | **75.21%** | **0.754** |
| **Vehicle Condition (OBD)** | Random Forest | 8 OBD-II | **96.05%** | **0.960** |
| **Vehicle Condition (Bench)** | Random Forest | 8 Bench | **66.36%** | — |

### C. Indian Used-Car Valuation Case Study (IRDAI IDV vs. VHS FMV)
We evaluate two 4-year-old cars with identical ₹10.00 Lakh ex-showroom price and identical **₹6.00 Lakh IRDAI GR-8 IDV** (40% statutory depreciation):

| Valuation Component | Case A: Clean BS6 Petrol (Non-NCR) | Case B: Abused BS4 Diesel (`DL` NCR) |
|---|---|---|
| **IRDAI GR-8 IDV (40% dep.)** | **₹6.00 L** | **₹6.00 L** |
| Odometer vs. 12k km/yr norm | 7.5k km/yr (**+₹20.3k**) | 22k km/yr (**-₹66.0k**) |
| VHS Score (vs. 75 baseline) | **91.0/100** (**+₹43.2k**) | **52.0/100** (**-₹89.7k**) |
| Accident / NCB / Structural | Clean + Comp (**+₹12.0k**) | Minor accident (**-₹36.0k**) |
| Ownership & Service | 1st + OEM (**+₹24.0k**) | 2nd + Irregular (**-₹72.0k**) |
| BS4/BS6 & Delhi-NCR ELV | BS6 (**+₹12.0k**) | BS4 Diesel NCR (**-₹60.0k**) |
| **VHS Fair Market Value** | **₹7.12 L** *(+18.6%)* | **₹2.76 L** *(-54.0%)* |
| **Resale Range ($\pm 4\%$)** | **₹6.83 L – ₹7.40 L** | **₹2.65 L – ₹2.87 L** |
| **Verdict** | **Strong Buy / Hold** | **High Risk / Avoid** |

VHS exposes a **₹4.36 Lakh** real-world value divergence that age-only IDV completely conceals, while `VhsAiAdvisor` narrates the exact itemized breakdown without hallucination even offline.

---

## V. Conclusion & Future Work

This paper presented the Vehicle Health Score (VHS) system, bridging the gap between statutory age depreciation (IRDAI IDV) and objective mechanical/behavioural health in the Indian used-car market. By combining hands-free tilt-compensated telematics, zero-dependency on-device ML ensembles (96.05% OBD-II condition accuracy; 75.21% 14-feature IMU driving accuracy), a 7-layer anti-gaming architecture, and a read-only JSON-grounded Gemini 2.5 Flash advisor with offline fallback, VHS delivers transparent, fraud-resistant, and immediately actionable vehicle valuations.

Future work will incorporate proprietary UDS/Mode 22 PID decoding for Indian OEM instrument-cluster odometers and EV battery State-of-Health (SoH), computer-vision exterior dent/paint scoring, and VIN-bound cryptographically signed Tier 2 VHS inspection certificates.

---

## References

[1] IRDAI and General Insurance Council, "Indian Motor Tariff: GR-8 (Insured's Declared Value) and GR-27 (No Claim Bonus)." [Online]. Available: https://www.gicouncil.in/  
[2] P. Mohan, V. N. Padmanabhan, and R. Ramjee, "Nericell: Rich monitoring of road and traffic conditions using mobile smartphones," in *Proc. 6th ACM Conf. Embedded Network Sensor Systems (SenSys)*, 2008, pp. 323–336.  
[3] D. A. Johnson and M. M. Trivedi, "Driving style recognition using a smartphone as a sensor platform," in *Proc. 14th IEEE Int. Conf. Intelligent Transportation Systems (ITSC)*, 2011, pp. 1609–1615.  
[4] OBD Auto Doctor, "OBD-II Readiness Monitors and Drive Cycles Explained." [Online]. Available: https://www.obdautodoctor.com/tutorials/obd-readiness-monitors-explained/  
[5] SAE International, *E/E Diagnostic Test Modes*, Standard SAE J1979 / ISO 15031-5, 2017.  
[6] P. Baecke and L. Bocca, "The value of vehicle telematics data in insurance risk selection processes," *Decision Support Systems*, vol. 98, pp. 69–79, 2017.  
[7] R. Verbelen, K. Antonio, and G. Claeskens, "Unravelling the predictive power of telematics data in car insurance pricing," *J. Royal Statistical Society: Series C*, vol. 67, no. 5, pp. 1275–1304, 2018.  
[8] M. Ayuso, M. Guillen, and J. P. Nielsen, "Improving automobile insurance ratemaking using telematics: Incorporating mileage and driver behaviour data," *Transportation*, vol. 46, pp. 735–752, 2019.  
[9] J. Wahlström, I. Skog, and P. Händel, "Smartphone-based vehicle telematics: A ten-year anniversary," *IEEE Trans. Intell. Transp. Syst.*, vol. 18, no. 10, pp. 2802–2825, Oct. 2017.  
[10] Cambridge Mobile Telematics, "DriveWell Motion-Gated Distraction Platform." [Online]. Available: https://www.cmtelematics.com/  
[11] ARAI, *AIS-137: BS-VI OBD-II Type Approval and Conformity of Production*, Govt. of India, 2019.  
[12] J. Paefgen, T. Staake, and F. Thiesse, "Evaluation and aggregation of pay-as-you-drive insurance rate factors," *Decision Support Systems*, vol. 56, pp. 192–201, 2013.  
[13] P. Wawage and Y. Deshpande, "Smartphone Sensor Dataset for Driver Behavior Analysis," Mendeley Data, 2022.  
[14] Transport Dept., Govt. of NCT of Delhi, "Guidelines for End-of-Life Vehicles (ELV) in Delhi-NCR." [Online]. Available: https://transport.delhi.gov.in/  
[15] Google AI for Developers, "Gemini API Structured Outputs & Grounded Calculation Patterns." [Online]. Available: https://ai.google.dev/gemini-api/docs/structured-output  
