# EchoIndication iOS 1.1.0 — native research preview

SwiftUI native presentation replaces the previous WebView. JavaScriptCore runs the isolated v0.9 clinical rules locally; no HTML or website is loaded by the iOS application. The web demo remains independent. Engine.js is a snapshot of the existing web rules; future rule changes must be synchronized and regression-tested.

Features: first-launch medical disclaimer, five native tabs, four-stage clinical assessment, separate stroke and perioperative fields, Apple Vision English OCR with source review and candidate application, site-of-care recommendation, detailed results, contextual terminology, 58-term searchable glossary and session-only report history, shareable text and JSON, system/light/dark themes, larger text, concise display and capture preferences.

The research report is not a certified medical or legal record. No real patient data. No clinical validation, regulatory clearance or authenticated review. No LLM interpretation of free-text clinical notes: OCR and supported pattern matching only. Report history and favorites are session-only; settings and notice acknowledgment persist. Native A4 PDF export, preview and sharing are implemented using UIKit and PDFKit; device generation and visual verification remain pending. PDF files are temporarily stored for sharing.

Engine adapter tested in JavaScript, including all 28 pathway options and 12 representative checks. Actual SwiftUI compile and device verification remain pending. Run ios-build-check first, then ios-testflight-internal once successful. Existing Apple integration, bundle ID, profile and approved icon retained. The internal build uploads to App Store Connect but does not submit for public review.

## Version 1.1.0
- Clear action summary separates indication, modality, timing and recommended next action. Conflicting urgency and negative indications trigger review; separate stress pathways are retained. Conditional outpatient conversion includes specialty verification for stroke and treatment-related pathways. This is a conservative research policy, not a blanket BSE recommendation to defer inpatient imaging.
- 14 additional triage cases and existing adapter cases passed in JavaScript. Native SwiftUI build and PDF visual/device verification remain pending.
