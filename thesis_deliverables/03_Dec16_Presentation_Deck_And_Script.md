# M.Tech. Thesis Defense Presentation Deck, Live Demo Choreography & Viva Q&A
**Date:** December 16  
**Target Duration:** 15–18 Minutes (11–12 min Slides + 4 min Live Demo + Q&A)  
**Demo Build:** `VHS-Testing-Demo.apk` (Compile-time `testing` flavor; Production build: `VHS-Production.apk`)

---

## PART 1: 15-SLIDE PRESENTATION PLAN

### Slide 1: Title Slide
- **Title:** Vehicle Health Score (VHS): On-Device ML, Hands-Free OBD-II Telematics & Anti-Gaming Valuation for India
- **Bullets:**
  - M.Tech. Thesis Defense — Department of Computer Science & Engineering
  - Candidate: *[Your Name]* | Roll No.: *[Roll No.]* | Supervisor: *[Supervisor Name]*
  - Dual-Flavor Android App: `VHS-Production.apk` (Live ELM327 BLE) & `VHS-Testing-Demo.apk`
- **Visual Spec:** Clean dark-slate hero slide with VHS Gauge logo (0–100) and 3 pill icons (OBD-II BLE • On-Device ML • IRDAI + Grounded AI).
- **Speaking Cue (Hinglish + English):** *"Good morning respected panel. Aaj main apna M.Tech. thesis present kar raha hoon — Vehicle Health Score (VHS) — jo Indian used-car market mein static age-based pricing ko objective OBD-II telemetry, on-device ML, aur anti-gaming valuation se replace karta hai."*

---

### Slide 2: Motivation & The Indian Used-Car "Market for Lemons"
- **Title:** Why Static IRDAI IDV Fails Indian Used-Car Buyers
- **Bullets:**
  - Two 4-year-old cars (₹10 L ex-showroom) have the **exact same IRDAI GR-8 IDV (₹6.00 L, 40% dep.)**.
  - Statutory IDV ignores: engine overheating, cleared Check Engine Codes, harsh driving wear, and Delhi-NCR 10-yr diesel / BS4 bans.
  - **4 Gaps Solved:** Age-only valuation, seller gaming (DTC wiping / smooth test-drive), mount-dependent telematics UX, and hallucinating LLM advisors.
- **Visual Spec:** Split-card comparison: "Car A (Highway, OEM Serviced)" vs. "Car B (Abused, DTCs Cleared, Delhi-NCR BS4 Diesel)" both labeled *"IRDAI IDV: ₹6.00 L — Same on Paper!"*
- **Speaking Cue:** *"Sir, India mein 4 saal purani do same cars ka IRDAI IDV bilkul same ₹6 Lakh hota hai — chahe ek car highway-driven OEM-serviced ho aur doosri overheated, rash-driven ya DTC-cleared ho. Yehi information asymmetry VHS solve karta hai."*

---

### Slide 3: Research Objectives & Contributions
- **Title:** Five Core Technical Contributions
- **Bullets:**
  1. **Age-Adaptive 8-Factor VHS (0–100)** + 6-Subsystem Mechanical Wear Report.
  2. **Hands-Free Telematics:** 4-state Trip FSM + Mount-Free Tilt-Compensated IMU Auto-Calibration.
  3. **Zero-Dependency On-Device ML:** Pure-Dart flat-array trees (96.05% OBD-II / 75.21% IMU accuracy).
  4. **7-Layer Anti-Gaming Framework:** Neutralizes DTC clearing (`PID 01 31`), rollback, spoofing & short-drive masking.
  5. **Hybrid IRDAI IDV vs. VHS Valuation + Grounded Gemini 2.5 Flash Advisor** (0% price hallucination, offline fallback).
- **Visual Spec:** 5-pillar horizontal infographic matching the 5 layers of the app.
- **Speaking Cue:** *"Hamne 5 concrete contributions deliver kiye hain — aur sabse important baat, yeh sirf theoretical model nahi hai, poora offline-first Android app real ELM327 BLE hardware aur testing flavor dono ke saath ready hai."*

---

### Slide 4: Literature Review & Domain Standards
- **Title:** Grounded in Telematics, OBD-II & Indian Regulatory Literature
- **Bullets:**
  - **OBD-II Validity:** SAE J1979 / ISO 15031-5 & India AIS-137 (`PID 01 03` Closed Loop, `ECT >= 80°C`, `PID 01 31` DTC-clear tamper).
  - **Mount-Free IMU:** Nericell (Mohan et al., SenSys 2008), MIROAD (Johnson & Trivedi, 2011), Wahlström et al. (IEEE T-ITS 2017).
  - **UBI Stability:** Law of Small Numbers — Baecke & Bocca (2017), Verbelen et al. (2018), Ayuso et al. (2019) $\rightarrow$ multi-trip aggregation.
  - **Indian Market Rules:** IRDAI GR-8 IDV slabs, GR-27 NCB (20–50%), Delhi-NCR ELV (10-yr Diesel / 15-yr Petrol), BS4 vs. BS6.
- **Visual Spec:** 2x2 literature matrix table mapping *Domain $\rightarrow$ Key Papers/Standards $\rightarrow$ How Applied in VHS*.
- **Speaking Cue:** *"Har threshold — chahe 80°C coolant warm-up ho, 3-second gravity lock ho, ya 12,000 km/yr norm — arbitrary guess nahi hai, SAE J1979, IEEE T-ITS, aur IRDAI Motor Tariff se grounded hai."*

---

### Slide 5: End-to-End System Architecture
- **Title:** Offline-First Edge Intelligence Architecture
- **Bullets:**
  - **Acquisition:** ELM327 BLE OBD-II + 10 Hz Smartphone IMU + GPS + Vehicle Profile.
  - **Edge Telematics:** Gravity-Vector Auto-Calibration + 4-State Hands-Free FSM + Bounded Auto-Segmentation.
  - **Intelligence:** Dual On-Device ML Ensembles + 8-Factor VHS + 7-Layer Anti-Gaming.
  - **Valuation & Explainability:** Deterministic Indian Valuation Engine $\rightarrow$ Read-Only JSON $\rightarrow$ Gemini 2.5 Flash / Offline Fallback.
- **Visual Spec:** Full-width Mermaid architecture diagram (from Thesis Ch. 3.1).
- **Speaking Cue:** *"Poora ML inference aur valuation calculation 100% phone ke andar offline hota hai — latency 1 millisecond se kam hai, aur Gemini sirf read-only JSON ko explain karne ke liye use hota hai."*

---

### Slide 6: Age-Adaptive 8-Factor VHS Model
- **Title:** 8-Factor VHS & Age-Adaptive Weighting
- **Bullets:**
  - **8 Factors:** Engine & OBD ML (28%), Driving Behaviour (18% base), Mileage vs. ARAI (10%), Structural (14%), Exterior Paint/Dents (10%), Interior/AC (8%), Tyres/Battery/Service (7%), Vibration (5%).
  - **Age-Adaptive Decay:** Live driving weight shrinks smoothly from **25%** (new car $\le 1$ yr, $< 10\text{k}$ km) down to **15%** (used car) $\rightarrow$ **85% unforgeable factors**.
  - **6-Subsystem Cause-and-Effect:** Maps harsh launches/slip to clutch life (3k–5k km), harsh braking to pads/tyres (+28% wear).
- **Visual Spec:** Donut chart of 8-Factor weights + small curve showing $w_{\text{drv}}$ decaying from 25% to 15% with age/odometer.
- **Speaking Cue:** *"Nayi car mein driver behaviour 25% weight rakhta hai, par 3–4 saal purani used car mein yeh automatically 15% par shrink ho jata hai — taaki 85% score unforgeable OBD aur physical condition par based rahe."*

---

### Slide 7: Hands-Free 4-State Trip FSM & Bounded Segmentation
- **Title:** Zero-Touch "OBD Dongle as a Car Key" Lifecycle
- **Bullets:**
  - **`idle` $\rightarrow$ `armed`:** OBD BLE connected (`RPM >= 300`); timer stays `00:00`.
  - **`armed` $\rightarrow$ `running`:** Speed $\ge 5\text{ km/h}$ for $3\text{ s}$ (filters GPS jitter).
  - **`running` $\leftrightarrow$ `pausedStop`:** Speed $< 2\text{ km/h}$ for $\ge 5\text{ s}$ (traffic light pause); resumes at $\ge 5\text{ km/h}$ for $2\text{ s}$.
  - **Auto-End & Battery Safety:** `RPM == 0` for $10\text{ s}$ (cleanly disconnects BLE so CAN bus sleeps!) OR $180\text{ s}$ stationary dwell.
  - **Bounded Segments:** Auto-saves every 15 min / 10 km (90 s in Testing Mode); discards micro-trips $< 30\text{ s}$ / $< 50\text{ m}$.
- **Visual Spec:** Clean 4-state FSM diagram (`idle`, `armed`, `running`, `pausedStop`) with transition thresholds.
- **Speaking Cue:** *"Driver ko koi Start/Stop button nahi dabana. Car start hote hi app arm hoti hai, 5 km/h par drive start, red light par pause, aur engine band hote hi 10 second mein trip auto-save aur BLE disconnect — car battery drain zero."*

---

### Slide 8: Mount-Free Tilt-Compensated Orientation Calibration
- **Title:** Arbitrary Phone Placement & Motion-Gated Anti-Nagging UX
- **Bullets:**
  - **3.0s Auto-Lock:** When $|\boldsymbol{\omega}| < 0.25\text{ rad/s}$ & $\sigma^2(|\mathbf{a}|) < 0.15$, locks static gravity $\mathbf{g}_{\text{ref}}$ and unit vector $\hat{\mathbf{u}}_g$.
  - **Tilt-Compensated Projection:** $\mathbf{a}_{\text{dyn}} = \mathbf{a} - \mathbf{g}_{\text{ref}}$; $\mathbf{a}_{\text{horiz}} = \mathbf{a}_{\text{dyn}} - (\mathbf{a}_{\text{dyn}} \cdot \hat{\mathbf{u}}_g)\hat{\mathbf{u}}_g$ (orientation-invariant at any seat/console angle).
  - **Motion-Gated Pickup Guard:** Unlocks on $|\boldsymbol{\omega}| > 1.0\text{ rad/s}$ ($0.5\text{ s}$) or $> 15^\circ$ drift ($1.0\text{ s}$).
  - **Zero Alert Fatigue:** Haptic nudges **suppressed below 5 km/h** (red lights) and capped at **$\le 2$ nudges** (10 s cooldown) while moving; pauses IMU harsh-event scoring during handling.
- **Visual Spec:** Vector diagram showing tilted phone on car seat decomposing $\mathbf{a}(t)$ into $\mathbf{g}_{\text{ref}}$, $a_{\text{vert}}$ (road bump), and $\mathbf{a}_{\text{horiz}}$ (braking/cornering).
- **Speaking Cue:** *"Phone dashboard par ho ya seat par 45° tilt par, 3 second stillness mein gravity vector lock ho jata hai. Aur red light par phone uthane par koi annoying vibration nahi — nudges sirf 5 km/h ke upar max 2 baar aate hain."*

---

### Slide 9: 7-Layer Anti-Gaming & Fraud-Resistance Framework
- **Title:** Defending Against Seller & Driver Manipulation
- **Bullets:**
  - **L1 Age-Adaptive Cap:** Live driving capped at 15% on used cars.
  - **L2 Bayesian Prior & Wear Proxy:** $0.65\,S_{\text{raw}} + 0.35\,P_{\text{hist}}$ ($\ge 2$ yrs) so 3 smooth trips can't hide years of abuse.
  - **L3 OBD DTC-Clear Tamper (`PID 01 31`):** Flags codes wiped $< 35\text{–}50\text{ km}$ ago (-8 OBD / -22 proxy + alert).
  - **L4 Wear-to-KM & Rollback:** Flags $< 35\text{k km}$ + bald tyres/torn seats (-24 proxy) & $\ge 4$ yr car with $< 8\text{k km}$ (-12 proxy).
  - **L5 GPS vs. OBD Speed Spoof Guard** + **L6 In-Hand Guard** + **L7 Micro-Trip Reject & 2-Tier Validity** (Tier 1: 45–72% vs. Tier 2 Verified: 80–96% requiring `ECT >= 80°C && >= 5 km` or `>= 3 trips`).
- **Visual Spec:** 7-layer shield/stack diagram mapping each layer to the fraud attack it blocks.
- **Speaking Cue:** *"Examiners aksar poochte hain: agar seller ne sale se 10 minute pehle fault codes clear kar diye ya 5 minute smoothly car chala di toh? Hamare 7 anti-gaming layers — especially PID 01 31 aur 35% historical wear proxy — usse turant catch kar lete hain."*

---

### Slide 10: Stage-1 Leak-Free Python ML Benchmark
- **Title:** Indian Driving Dataset Benchmark (Wawage & Deshpande, 2022)
- **Bullets:**
  - **Dataset:** 14 raw accelerometer trips (7 days) $\rightarrow$ **506** 5-second windows ($> 50$ samples/window).
  - **Strict Leakage Prevention:** Labels (`Normal`/`Aggressive`/`Risky`) derived from jerk percentiles; **all `jerk_*` features excluded from training**. Trained strictly on 4 magnitude features (`mag_mean`, `mag_std`, `mag_max`, `mag_min`), 70/30 stratified split.
  - **Results:** Decision Tree **86.84%** (F1 0.867, 0.0068 s) | Random Forest **86.18%** (F1 0.862) | HistGradientBoosting **83.55%** (F1 0.835).
  - **Top Feature Importance:** `mag_std` (**50.84%**), `mag_max` (**21.41%**), `mag_min` (**20.75%**), `mag_mean` (**7.00%**).
- **Visual Spec:** Embed `model_comparison.png` & `feature_importance.png` (from `F:\VHS_Project_Complete\report\figures\`) + compact metric table.
- **Speaking Cue:** *"Humne data leakage explicitly avoid kiya — jerk se labels banaye aur jerk columns ko training se completely drop kar diya. Sirf 4 magnitude features par Decision Tree ne 86.84% aur Random Forest ne 86.18% accuracy di, jisme mag_std 50.84% sabse important feature nikla."*

---

### Slide 11: Production On-Device Dart ML Ensembles
- **Title:** Zero-Dependency Flat-Array ML Inside Flutter/Dart
- **Bullets:**
  - **No TFLite/ONNX Bloat:** Compiled scikit-learn trees into compact parallel Dart arrays (`feat[]`, `left[]`, `right[]`, `thresh[]`, `probs[]`) $\rightarrow$ **$< 1\text{ ms}$ inference**, 0 native binaries.
  - **Driving Behaviour Model:** 31-Tree ExtraTrees, **14 IMU features** (10 accel + 4 gyro) $\rightarrow$ **75.21% accuracy | 0.754 F1** (fused 45% ML + 55% physics).
  - **Vehicle Condition Model (Dual-Head RF):**
    - Primary Live ELM327 OBD-II Head (8 PIDs): **96.05% accuracy | 0.960 F1**.
    - Secondary Bench Head (8 pressure/temp sensors, **66.36%**): skipped safely when Indian ECUs omit oil-pressure PIDs.
    - Deterministic Safety Override: `coolant >= 106°C` or `|stft| >= 22%`.
- **Visual Spec:** Side-by-side table of the 2 production Dart ensembles + flat-array traversal snippet.
- **Speaking Cue:** *"Production app mein TFLite ke 25 MB native runtime ke bajay humne flat-array Dart trees compile kiye hain. Live ELM327 OBD-II Random Forest 96.05% accuracy deta hai aur unsupported Indian PIDs par zero-penalty skip karta hai."*

---

### Slide 12: Hybrid Indian Valuation Engine & Grounded Gemini AI Advisor
- **Title:** IRDAI GR-8 IDV vs. VHS Fair Market Value + Anti-Hallucination AI
- **Bullets:**
  - **Deterministic Valuation Engine (`IndianValuationEngine`):**
    - Starts at IRDAI GR-8 IDV (5%–50% up to 5 yrs), then applies itemized INR deltas for Usage (12k km/yr norm), VHS score (vs. 75), Accident/NCB/Flood, Ownership/Service, BS4/BS6, and Delhi-NCR 10-yr Diesel / 15-yr Petrol ELV rules (`DL`/`HR`/`UP14`/`UP16`).
  - **Neuro-Symbolic AI Advisor (`VhsAiAdvisor`):**
    - **Rule:** *Orchestrator/Explainer ONLY, never Calculator.*
    - Passes read-only JSON (`valuation_breakdown`, `latest_trip`, `live_obd`) to **Gemini 2.5 Flash** (`temp = 0.25`) supporting English, Hindi & Hinglish.
    - **Guaranteed Offline Fallback:** Zero-crash deterministic explanation if internet/API key is absent.
- **Visual Spec:** Flow diagram: Deterministic Engine $\rightarrow$ Read-Only JSON $\rightarrow$ Gemini 2.5 Flash (or Offline Fallback) $\rightarrow$ Cited INR Answer.
- **Speaking Cue:** *"LLM kabhi price calculate nahi karta. Saara IRDAI aur VHS math Dart mein deterministically hota hai, read-only JSON Gemini 2.5 Flash ko jaata hai — aur agar internet band ho, toh offline engine seamlessly exact rupee breakdown deta hai."*

---

### Slide 13: Valuation Case Study — ₹4.36 Lakh Gap Exposed
- **Title:** Same IRDAI IDV (₹6.00 L), ₹4.36 Lakh Real-World Difference
- **Bullets:**
  - **Both Vehicles:** 4 years old, ₹10.00 Lakh ex-showroom $\rightarrow$ Identical **IRDAI IDV = ₹6.00 Lakh**.
  - **Case A (Clean BS6 Petrol, Non-NCR, VHS 91.0):** +₹20.3k low km, +₹43.2k VHS, +₹12k clean/NCB, +₹24k 1st/OEM, +₹12k BS6 $\rightarrow$ **₹7.12 L** (*Strong Buy / Hold*).
  - **Case B (Abused BS4 Diesel, `DL` NCR, VHS 52.0):** -₹66k high km, -₹89.7k VHS, -₹36k accident, -₹72k 2nd/irregular, -₹60k BS4 NCR $\rightarrow$ **₹2.76 L** (*High Risk / Avoid*).
- **Visual Spec:** Side-by-side waterfall bar chart comparing Case A (₹7.12 L) vs. IRDAI Baseline (₹6.00 L) vs. Case B (₹2.76 L).
- **Speaking Cue:** *"Is case study mein dekhiye: dono gaadiyon ka statutory IDV ₹6 Lakh hai, par VHS telemetry aur regulatory factors ₹4.36 Lakh ka real gap expose karte hain — har rupee itemized hai."*

---

### Slide 14: Live 4-Minute Demo (Using `VHS-Testing-Demo.apk`)
- **Title:** Live System Demonstration
- **Bullets:**
  - **Step 1 (0:00–1:00):** Vehicle Profile & Instant Mid-Life Baseline VHS + 2-Flavor Architecture (`Testing Mode` badge).
  - **Step 2 (1:00–2:30):** Hands-Free Live Trip (`armed` $\rightarrow$ `running` $\rightarrow$ `pausedStop` $\rightarrow$ Auto-Save), live OBD gauges, ML Driving & Vehicle Condition scores.
  - **Step 3 (2:30–3:15):** IRDAI IDV vs. VHS Fair Market Value itemized breakdown & Tier 1 / Tier 2 Confidence badge.
  - **Step 4 (3:15–4:00):** Ask AI Advisor live query in English & Hinglish (*"Car mein koi fault hai kya?"* / *"Why is my resale value different from IDV?"*) showing grounded citations + offline fallback reliability.
- **Visual Spec:** Minimalist slide with 4 numbered demo checkpoints (screen stays mirrored on projector/phone).
- **Speaking Cue:** *"Ab main aapko 4 minute ka live demo dikhaunga `VHS-Testing-Demo.apk` par — jisme real-time FSM, on-device ML, IRDAI vs VHS valuation, aur Grounded AI Advisor live chalega."*

---

### Slide 15: Limitations, Future Work & Conclusion
- **Title:** Honest Limitations, Future Roadmap & Conclusion
- **Bullets:**
  - **Transparent Limitations:** 2-min check is a *Minimum Viable Screening Gate* (full SAE J1979 readiness needs $\ge 80^\circ\text{C}$ / 10–15 min; UBI convergence needs 150–500 km); Indian `PID A6` odometer rarity (solved via hybrid monotonic rule); cheap ELM327 Pin-16 drain (solved via 10 s Engine-OFF BLE disconnect).
  - **Future Work:** Proprietary UDS/Mode 22 PIDs (OEM odometer, BS6 DPF soot, EV Battery SoH), CV-based exterior dent detection, VIN-signed Tier 2 VHS certificates.
  - **Conclusion:** VHS delivers an end-to-end, fraud-resistant, explainable, and India-ready vehicle health & valuation standard.
- **Visual Spec:** 3-column summary (Delivered Today • Known Boundaries • Future Roadmap) + "Thank You — Questions?" footer.
- **Speaking Cue:** *"Summary mein, VHS static IDV ko objective, tamper-resistant telemetry aur grounded AI se bridge karta hai. Thank you panel — ab main aapke sawaalon ke liye ready hoon."*

---

## PART 2: LIVE 4-MINUTE DEMO CHOREOGRAPHY (`VHS-Testing-Demo.apk`)

**Pre-Demo Checklist (2 minutes before defense):**
1. Install `VHS-Testing-Demo.apk` on Android phone and mirror screen via `scrcpy` / HDMI / Vysor.
2. Pre-configure a realistic Indian vehicle profile (e.g., *2022 Maruti Suzuki Baleno / Hyundai Creta*, ₹10 L ex-showroom, `DL` or non-NCR registration) so zero typing time is wasted.
3. Verify Gemini API key is saved in Settings (and keep Airplane Mode toggle ready in case an examiner asks to test Offline Fallback!).

| Time | Screen / Action | What to Point Out to Examiners | Spoken Cue |
|---|---|---|---|
| **0:00 – 0:45** | **Home Dashboard & Vehicle Profile** | Point out the **VHS Hero Gauge (0–100)**, **Testing Mode badge** (explaining compile-time `VHS-Production.apk` vs. `VHS-Testing-Demo.apk`), and the **8-Factor Breakdown**. | *"Yeh Testing flavor hai jo clearly badged hai; Production APK mein simulation code compile-time par locked-out hota hai."* |
| **0:45 – 2:15** | **Live Trip Screen (Hands-Free FSM + ML)** | Tap **Start Testing Trip**. Show FSM transition: `Armed` $\rightarrow$ `Driving` ($\ge 5$ km/h) $\rightarrow$ live RPM, Coolant Temp, STFT, and real-time **Driving ML** (`Normal`/`Aggressive`/`Risky`) + **OBD ML** (`96.05%` model) updating smoothly. Point out the 90s auto-segment timer and stop-pause behaviour. | *"Dekhiye, koi manual pause nahi — OBD telemetry aur IMU data dono live on-device Dart trees se sub-millisecond mein score ho rahe hain."* |
| **2:15 – 3:05** | **Trip Summary & Valuation Breakdown** | End/auto-save trip $\rightarrow$ open **Valuation & IRDAI IDV vs. VHS FMV**. Highlight the **Tier 1 Preliminary vs. Tier 2 Verified** confidence badge, IRDAI GR-8 IDV baseline, and exact itemized INR factors (Usage, VHS, NCB, BS4/BS6, Delhi-NCR ELV). | *"Yahan IRDAI IDV aur VHS Fair Market Value side-by-side hain — har adjustment ka exact rupee impact aur validity confidence transparent hai."* |
| **3:05 – 4:00** | **Ask AI Valuation & Health Advisor** | Open **Ask AI**. Ask: *"Why is my VHS Fair Market Value different from IRDAI IDV?"* and *"Car mein koi fault hai kya?"* Show cited exact numbers from the read-only JSON. *(Bonus: Toggle Airplane Mode and ask again to prove zero-crash Deterministic Offline Fallback!)* | *"Dekhiye, Gemini ne wahi exact rupee numbers aur 0 active faults cite kiye jo JSON mein the — koi hallucination nahi. Aur offline mode mein bhi instant deterministic answer milta hai."* |

---

## PART 3: TOP 15 EXAMINER VIVA Q&A (CRISP, DEFENSIBLE ANSWERS)

### Q1. Why did you use Decision Tree / Random Forest / ExtraTrees instead of Deep Learning (LSTM/CNN)?
**Answer:** On tabular 5-second IMU statistical windows (506 windows in Stage 1; 14 features in production) and 8-feature OBD-II snapshots, tree ensembles outperform deep neural networks in data efficiency, interpretability, and edge deployment. Our pure-Dart flat-array trees execute in **$< 1\text{ ms}$** with **0 MB** native runtime overhead (no TFLite/ONNX), achieving **96.05%** OBD accuracy and **86.84%** Stage-1 driving accuracy.

### Q2. Isn't labeling driving data with jerk thresholds and then training a classifier on it data leakage?
**Answer:** Excellent question — we explicitly prevented that! In `step1_prepare_and_label_data.py`, labels are derived from pooled `jerk_mean` and `jerk_max` percentiles, and in `step2_train_and_compare_models.py`, **all `jerk_*` columns are strictly excluded** from the training features. Models are trained solely on 4 independent magnitude features (`mag_mean`, `mag_std`, `mag_max`, `mag_min`), making 86.84% (DT) / 86.18% (RF) a genuine, leak-free generalization test.

### Q3. Why is Stage-1 Python accuracy (86.84%) higher than the production Dart Driving ML accuracy (75.21%)?
**Answer:** Stage 1 evaluated 4 features on 506 homogeneous windows from a single 7-day dataset (Wawage & Deshpande). The production 31-tree ExtraTrees model is trained across a harder, broader 14-feature (10 accel + 4 gyro) multi-condition distribution to generalize across diverse phones and roads, and is fused **45% ML + 55% physics-based harsh-event analyzer** for stable real-world scoring.

### Q4. Can a 2-minute test drive really measure a car's complete health?
**Answer:** No—and we are completely transparent about that! A 2-minute check is a **Minimum Viable Screening Gate** that reliably catches active Mode 03 DTCs, recent DTC clearing (`PID 01 31`), battery/alternator voltage (`ATRV`), idle RPM stability, and instantaneous harsh events. Full SAE J1979 non-continuous readiness requires warm-up ($\text{ECT} \ge 80^\circ\text{C}$, Closed Loop, 10–15 min) and UBI stability requires multi-trip aggregation. That is why we enforce **Tier 1 Preliminary (45–72%)** vs. **Tier 2 Verified Final VHS (80–96%)** confidence gating.

### Q5. What if a dishonest seller clears Check Engine Light codes right before selling the car?
**Answer:** Our **Layer 3 Anti-Gaming** reads SAE J1979 `Mode 01 PID 31` (*Distance Since DTCs Cleared*). If codes were cleared $< 35\text{–}50\text{ km}$ ago, VHS automatically deducts **-8 pts** in OBD health and **-22 pts** in the historical wear proxy and raises an explicit *"OBD codes cleared X km ago"* anti-gaming alert.

### Q6. What if the seller drives super gently for 3 test trips to inflate the VHS score of an abused car?
**Answer:** Three smooth trips cannot fool VHS due to **Layers 1 and 2**: (a) for used cars, live driving weight shrinks smoothly from **25% down to 15%** (85% rests on unforgeable OBD, structural, exterior, interior, mileage, component, and vibration factors), and (b) for cars $\ge 2\text{ years}$ old, `drivingBehaviorScore = 0.65 * rawDriving + 0.35 * historicalWearProxy` (which checks wear-to-km anomalies, mileage drop $< 78\%$ OEM, service history, and accidents).

### Q7. How do you detect odometer rollback if Indian cars don't support OBD-II `PID A6`?
**Answer:** Since mass-market Indian BS4/BS6 powertrain ECUs rarely populate `Mode 01 PID A6`, we use a two-pronged approach: (1) a **Hybrid Monotonic Rule** (auto-updating from `01 A6` when present, else tracking `manualBaseline + cumulative GPS/OBD distance`), and (2) **Layer 4 Wear-to-KM Anomaly Detection**, flagging $< 35\text{k km}$ paired with bald tyres/torn seats/irregular service (-24 proxy) or $\ge 4$-year-old cars with $< 8\text{k km}$ showing wear (-12 proxy).

### Q8. What happens if the user doesn't have a windshield phone mount and keeps the phone tilted on the passenger seat?
**Answer:** `PlacementDetector` uses **Tilt-Compensated Gravity-Vector Auto-Calibration** (based on Nericell / Wahlström et al.). After 3.0 seconds of stillness, it locks $\mathbf{g}_{\text{ref}}$ and projects dynamic acceleration onto the vehicle's horizontal plane $\mathbf{a}_{\text{horiz}} = \mathbf{a}_{\text{dyn}} - (\mathbf{a}_{\text{dyn}} \cdot \hat{\mathbf{u}}_g)\hat{\mathbf{u}}_g$, which is completely invariant to roll/pitch tilt.

### Q9. Won't phone-pickup alerts annoy the driver at red lights or when a passenger changes music?
**Answer:** We specifically solved alert fatigue using **Motion-Gated Suppression** (following Cambridge Mobile Telematics): when stopped, armed, or paused (`speed < 5 km/h`), **all haptic alerts and penalties are suppressed**. While moving ($\ge 5\text{ km/h}$), haptic nudges are capped at **maximum 2 per pickup episode** (10 s cooldown) and IMU harsh-event scoring is paused so hand movement never causes false harsh-braking penalties.

### Q10. Why didn't your OBD-II ML model fail on Indian cars that don't have oil-pressure or coolant-pressure sensors?
**Answer:** Standard SAE J1979 Mode 01 does not include oil/coolant pressure on most Indian BS4/BS6 cars. Our Dual-Head `VehicleConditionClassifier` runs its **96.05%-accurate Primary Head** strictly on universally supported ELM327 PIDs (RPM, Coolant, Load, Throttle, Speed, STFT), and only activates the Secondary Bench Head when `lubOilPressure > 0.05 && coolantPressure > 0.05` bar—never substituting `0` as a fault.

### Q11. Doesn't leaving an ELM327 dongle plugged in drain the car's 12V battery overnight?
**Answer:** Yes—OBD-II Pin 16 is always-on 12V, and active polling keeps CAN-bus ECUs awake (200 mA–1 A). Our FSM detects Engine-OFF (`RPM == 0` for 10 s), immediately stops polling, and **cleanly disconnects BLE** so the car's CAN bus sleeps. We also recommend auto-sleep BLE dongles (Vgate iCar Pro BLE / OBDLink CX, 1–5 mA standby) over generic 50 mA clones.

### Q12. How do you guarantee the Gemini AI Advisor won't hallucinate wrong rupee prices or fake fault codes?
**Answer:** We use a **Neuro-Symbolic architecture**: Gemini 2.5 Flash is strictly an *Explainer, never a Calculator*. All IRDAI IDV math, INR adjustments, VHS scores, and DTC lists are computed deterministically in Dart and passed as a **read-only JSON payload** (`temperature = 0.25`) with explicit anti-hallucination prompt rules. If the user is offline or has no API key, a deterministic offline engine answers directly from the same report.

### Q13. How does your valuation handle Indian-specific regulations like Delhi-NCR and BS4/BS6?
**Answer:** `IndianValuationEngine` detects Delhi-NCR RTO prefixes (`DL`, `HR`, `UP14`, `UP16`) and pre-2020 `BS4` vs. post-2020 `BS6` norms. It applies the NGT/Supreme Court **10-year Diesel / 15-year Petrol ELV caps** (up to -20% cliff within 3 years of ELV, -35% at ELV) alongside BS4 metro/GRAP discounts (-10% diesel, -5% petrol) and IRDAI GR-8 IDV slabs.

### Q14. Why do you have two APKs (`VHS-Production.apk` and `VHS-Testing-Demo.apk`)?
**Answer:** Academic integrity and deployment safety. `AppConfig` uses a compile-time `--dart-define=APP_FLAVOR` flag: `VHS-Production.apk` strictly enforces live ELM327 BLE hardware and locks out all simulation toggles, while `VHS-Testing-Demo.apk` allows reproducible viva demonstrations and transparently badges all simulated telemetry as *Testing Mode (Simulated Data)*.

### Q15. What is the single most impactful next step to commercialize VHS in India?
**Answer:** Adding **OEM-specific Mode 22 / UDS PID decoding** (for Maruti Suzuki, Hyundai, Tata, Mahindra instrument-cluster odometers, BS6 diesel DPF soot load, and EV battery State-of-Health) combined with **VIN-bound cryptographically signed Tier 2 VHS Certificates** that buyers, Cars24/Spinny, and insurers can verify trustlessly.
