# EchoIndication iOS — native research preview

## Version 2.0.0
- **New identity:** redesigned app icon (ultrasound sector, heart with ECG trace, check badge) delivered as an asset catalog with light, dark and tinted (iOS 18) variants and a brand accent colour. No baked-in rounded corners.
- **Design system:** shared palette, hero cards, status banners, chips, action tiles and haptics (`DesignSystem.swift`).
- **Home:** greeting with clinician name, live stats, quick actions, pathway library by category with pathway detail and one-tap start.
- **Assessment:** step indicator, searchable categorised pathway picker, findings counter, emergency banner, deep links to tools.
- **Tools tab:** valve surveillance planner (ACC/AHA 2020 intervals with due-date window, native and prosthetic valves), 11 severity reference cards (ASE/EACVI, ESC/ERS) and a CTRCD classifier (ESC 2022).
- **Library tab:** glossary (87 terms, persistent favourites) and searchable evidence library.
- **Settings:** clinician profile (pre-fills the PDF reviewer block), institution, default care setting, haptics, Face ID / passcode lock, optional on-device report storage with complete file protection, regulatory status page.
- **PDF:** institution header, status colour marker, dynamic versions and reviewer pre-fill.
- **Engine 2.0:** six new pathways (post-MI, amyloidosis, ICD/CRT LVEF reassessment, cardio-oncology surveillance, valve surveillance, pregnancy) for 34 in total, pathway categories and three tool APIs. 127 new synthetic assertions in `tests/v2.test.cjs`; all earlier suites pass.
- Privacy manifest declares the UserDefaults required-reason API. Face ID usage string added.
- SwiftUI compile and device verification run on Codemagic (`ios-build-check`).


SwiftUI native presentation replaces the previous WebView. JavaScriptCore runs the isolated v0.9 clinical rules locally; no HTML or website is loaded by the iOS application. The web demo remains independent. Engine.js is a snapshot of the existing web rules; future rule changes must be synchronized and regression-tested.

Features: first-launch medical disclaimer, five native tabs, four-stage clinical assessment, separate stroke and perioperative fields, Apple Vision English OCR with source review and candidate application, site-of-care recommendation, detailed results, contextual terminology, 74-term searchable glossary and session-only report history, shareable text and JSON, system/light/dark themes, larger text, concise display and capture preferences.

The research report is not a certified medical or legal record. No real patient data. No clinical validation, regulatory clearance or authenticated review. No LLM interpretation of free-text clinical notes: OCR and supported pattern matching only. Report history and favorites are session-only; settings and notice acknowledgment persist. Native A4 PDF export, preview and sharing are implemented using UIKit and PDFKit; device generation and visual verification remain pending. PDF files are temporarily stored for sharing.

Engine adapter tested in JavaScript, including all 28 pathway options and 12 representative checks. Actual SwiftUI compile and device verification remain pending. Run ios-build-check first, then ios-testflight-internal once successful. Existing Apple integration, bundle ID, profile and approved icon retained. The internal build uploads to App Store Connect but does not submit for public review.

## Version 1.1.0
- Clear action summary separates indication, modality, timing and recommended next action. Conflicting urgency and negative indications trigger review; separate stress pathways are retained. Conditional outpatient conversion includes specialty verification for stroke and treatment-related pathways. This is a conservative research policy, not a blanket BSE recommendation to defer inpatient imaging.
- 14 additional triage cases and existing adapter cases passed in JavaScript. Native SwiftUI build and PDF visual/device verification remain pending.

## Version 1.2.0
- Adds distinct research classifications Not Applicable (confirmed pathway mismatch), Outside Scope (e.g. pediatric age), Not Detailed, No Routine Repeat Required and May Be Appropriate, separate from site-of-care and independent modality results. Acute clinical review retains precedence. Classification rationale, scope and next action appear in the native result and PDF.
- Adds 16 decision terminology definitions, including formal AUC terminology, modality suitability, scheduling and prerequisite concepts. No automatic formal AUC ratings are claimed. Not all glossary concepts are new automatic decision rules.
- Eight new classification regression scenarios and previous adapter/triage tests pass in JavaScript. SwiftUI compilation, PDF/device verification, clinical validation and regulatory approval are still pending.
