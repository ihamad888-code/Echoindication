# EchoIndication
**Right echo. Right time. Right indication.**

Open-source, English-only clinical decision support research prototype for adult echocardiography referral assessment. MIT licensed. **Synthetic cases only. Not validated for patient care.**

## Version 2.0 — Consultant edition (iOS)
- New app identity and design system; Home, Assess, Tools, Library and Reports tabs; Face ID lock; clinician profile; optional encrypted on-device reports.
- Engine 2.0: 34 pathways in 8 categories, including acute MI, suspected amyloidosis, ICD/CRT LVEF reassessment, cardio-oncology surveillance, known valve disease surveillance and pregnancy.
- Clinical tools: valve surveillance planner (ACC/AHA 2020), echo severity reference cards (ASE/EACVI 2015–2017, ESC/ERS 2022) and CTRCD classifier (ESC 2022).
- Run all tests with `for t in tests/*.cjs; do node "$t"; done` (v2 adds 127 assertions). The web demo (`index.html`) still runs the 0.9 ruleset.

## Version 0.9 — Clinical glossary
- 58 English terminology entries covering imaging, ventricular function, stroke, rhythm, perioperative assessment, clinical disease, tests, decision language and evidence governance.
- Searchable alphabetical glossary, category filter, contextual expandable definitions matched to referral text and selected scenario, and terminology explanations in the assessment screen.
- Definitions and clinical relevance are educational, not additional decision rules. Related references provide context; not every definition has independent source-level verification.
- 11 software assertions passed; browser/device verification and clinical validation remain pending.

## Version 0.8 — Document-assisted capture and care setting
- Separate conditional inpatient/outpatient timing assessment; no automatic discharge or postponement. Verify stability, current-admission management impact, treating-team agreement and reliable follow-up. Urgent, stroke, procedure-dependent and acute-care pathways require team review.
- Browser camera and multi-image OCR (up to five JPEG/PNG/WEBP images, English printed text); uses a pinned Tesseract.js CDN script and external engine assets. Synthetic data only. No server-side image processing is intentionally invoked by this browser feature.
- Conservative text-pattern candidate matching prefills supported structured fields and displays exact source text; no inference from missing text. ECG normal does not exclude AF. Conflict detection and reviewer confirmation required. Not comprehensive natural-language understanding.
- Site-of-care rationale included in printable research output and JSON. 24 synthetic rule/field assertions passed; browser OCR and iPhone operation not yet independently tested.

## Version 0.7 — Traceable decision reports
- Separates decision-critical missing information from supplementary context and unresolved independent imaging questions. A positive narrow rule is not blocked solely by missing care setting; scheduling remains unassigned.
- Each generated research report includes a local ID, UTC device timestamp, rule/version, verified structured inputs, rationale, follow-up and independent clinician-review fields.
- Evidence mapping identifies verified recommendation locators where available (Canadian stroke 2.4B; perioperative diagnostic testing and ESC Table 5). Unverified exact locators are explicitly marked as pending review. No invented evidence grades.
- Printable report and structured JSON export omit original referral text and images. Report is unsigned, not an electronic signature, certified timestamp or tamper-proof clinical record.
- 15 synthetic report assertions passed. Not clinical validation, legal approval or authorization to accept/reject referrals.
- Before clinical deployment in Saudi Arabia: seek SFDA classification and applicable authorization, institutional clinical governance approval, independent clinical validation and privacy/security assessment under the PDPL. See SFDA SaMD guidance and SDAIA PDPL knowledge center.

## Version 0.6 — Stroke / TIA imaging decisions
- Dedicated neurocardiac assessment with 12 fields: event type, clinical phase, mechanism, brain/vascular imaging, rhythm assessment, residual cardiac question and management impact, independent shunt question and impact, prior TTE, prior shunt testing and actionable TEE target.
- Independent standard TTE, agitated saline and TEE appropriateness, with explicit reasons and missing information. Acute neurological symptoms override elective imaging. Age over 60 is not an automatic exclusion for shunt assessment; TIA is not a proven PFO closure indication.
- References: Canadian Stroke Best Practices section 2.4B, AHA/ASA 2021 secondary prevention and 2026 acute ischemic stroke guidance, ESO 2024 PFO guideline, ASE 2016 cardiac source of embolism.
- 21 synthetic software regression scenarios passed; run `node tests/stroke.test.cjs`. No clinical validation or live browser/device verification implied.

## Version 0.5 — Perioperative assessment
- Dedicated English-only noncardiac surgery form with procedure examples, clinician-confirmed procedural risk, urgency, cardiac findings, prior echo, independent imaging indication, functional capacity and validated overall risk.
- Separate resting TTE and ischemia/stress assessment; surgical risk alone does not establish a resting TTE indication. Emergency and urgent surgery require team-directed care, not routine imaging delays.
- Based on ACC/AHA 2024 perioperative guidance and ESC 2022 procedure-risk examples. Examples are not automatic classifications. 14 additional synthetic rule assertions passed; no clinical validation or browser/device verification implied.

## Version 0.4 — Explainable decision support
- 27 narrow adult clinical pathways plus emergency override. New pathways include ischemic stroke/TIA, PFO, selected low-yield stroke referrals, perioperative assessment, syncope, palpitations, cardio-oncology, pulmonary hypertension, pericardial disease, stress imaging, hypertension, HCM, prosthetic valves, aortopathy, confirmed PE and suspected myocarditis.
- Decision trace identifies the specific verified findings, missing prerequisites, decision rationale, urgency rationale, prior or parallel investigations, modality sequencing and reassessment triggers. Unconfirmed findings are never interpreted as absent.
- Evidence references are selected and versioned; clinical timing, alternative tests and procedural suitability require clinician review.
- 65 synthetic software assertions passed, including missing-data and emergency override scenarios; run `node tests/explainability.test.cjs`. Not a clinical validation study.
- The web version remains manual/rule-based unless the optional local AI service is running. Use synthetic cases only.

## Version 0.3 foundation
- Responsive landing page and clinical workspace, persistent light/dark theme, visual identity and GitHub navigation.
- Manual referral entry, sample image preview, local English OCR and optional local LLM extraction with exact source excerpts, explicit negation, uncertainty and timing categories.
- Human verification of clinical stability, referral question and relevant facts is mandatory. Model output never sets decision fields or confirms findings.
- Separate preliminary appropriateness, priority, imaging modality, adjuncts, evidence and missing information.
- Eight narrow adult research pathways plus emergency override: critical valve symptoms, infective endocarditis, stable repeat imaging, suspected shunt, AF/cardioversion, suspected new heart failure, noncritical symptomatic murmur, and ultrasound enhancement. Stress echo remains a specialist-review fallback.
- Searchable evidence library, JSON summary and browser print/PDF output. No persistent clinical case storage.

## Quick start
Open `index.html` in a modern browser for offline manual assessment and synthetic examples. Static hosting does not provide OCR/AI server functionality.

### Local OCR + AI
1. Install Python 3.10+, Tesseract OCR (English language data), and [Ollama](https://ollama.com).
2. Run `ollama pull qwen2.5:7b` and make sure the local Ollama service is running. The model is configurable through the ECHO_MODEL environment variable; its own license applies.
3. Run `python server.py` in this repository.
4. Open http://127.0.0.1:8765, load a synthetic sample, choose **Check local model**, acknowledge the synthetic-data restriction, and choose **AI extract findings**. Review every finding against the original text before selecting and confirming facts.
5. For synthetic documents, upload PNG/JPG/WEBP and choose **Extract document text** first; inspect the OCR output before AI extraction.

No external API key or cloud service is required. Model installation may require internet access and suitable local hardware. Never expose the local server to the internet. Model output may be wrong even when it contains exact quotations. No automated de-identification is provided.

## Tests
With Node.js 18+: `node tests/rules.test.cjs`.
Fourteen synthetic software regression cases passed against the v0.3 rule functions. These check expected software outputs, not diagnostic accuracy or clinical safety. The complete OCR/LLM live integration and visual browser QA of v0.3 have not yet been independently verified.

## Evidence
Curated sources include BSE/BHVS 2022 and correction; BHVS 2025 valve disease; ESC 2023 infective endocarditis; ACC/AHA/ACCP/HRS 2023 atrial fibrillation; AHA/ACC/HFSA 2022 heart failure; ASE 2018 and EACVI 2017 ultrasound enhancement recommendations. See the searchable Evidence library. These are selected sources, not a comprehensive or continuously updated guideline corpus. Verify current guidance and local protocols before clinical use.

## Roadmap
- Independently review and expand the new stress echo, stroke/PFO and other pathways; add disease-specific surveillance intervals, adult congenital disease, device and postoperative protocols, and competing clinical questions.
- Validate image OCR and local medical-language models; assess negation, temporality, extraction errors and missing information. Add PDF parsing and accessibility improvements.
- Conduct independent clinician review, retrospective and prospective validation with appropriate approvals, privacy/security and regulatory assessment before real-patient use.
- Invite clinicians and developers to contribute tests, translations of clinical concepts into reviewed rules, and documentation.

## Contributing & license
See CONTRIBUTING.md, SECURITY.md and BRAND.md. Use synthetic cases only. Code is MIT licensed (LICENSE); references and third-party software/models have separate terms. No full guideline text is redistributed. This license is not clinical certification or regulatory approval.
