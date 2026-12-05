# EchoIndication
**Right echo. Right time. Right indication.**

English-only research prototype for transparent adult echocardiography referral assessment. Intended for synthetic examples, not clinical deployment.

## Start
Open `index.html` in a desktop browser for the standalone interface, manual entry, sample cases, clinician-confirmed rules, evidence links and JSON export. For actual English image OCR, install Python 3 and Tesseract OCR (English language data), run `python server.py` from this directory, and visit http://127.0.0.1:8765. No cloud API is used. Some browsers may support native text extraction without the server. Photos are never intended to contain real patient data.

## Design & workflow
- Deep petrol / teal identity, restrained alerts, responsive landing page and clinical workspace, persistent light/dark preference. See BRAND.md.
- Capture: text or JPG/PNG/WEBP upload; OCR output is editable.
- Verify: literal keyword hints are not trusted findings; clinician must manually choose and confirm a scenario and facts.
- Assess: deterministic limited rules with separate appropriateness, urgency, modality, adjuncts, evidence and missing context. Instability triggers emergency review rather than routine triage.
- Evidence library and safety page. No persistent case storage.

## Implemented / limitations
Six synthetic sample scenarios; five narrow adult pathways plus emergency override. Stress echo and ultrasound-enhancing contrast have explicit unsupported-pathway fallbacks. No general-purpose LLM, PDF parser, automated de-identification, clinical validation, regulatory approval, full guideline coverage or production security review. No confidence scores are invented. No autonomous denial, clinical scheduling or treatment. The local server is a developer demo, not production infrastructure.

## Next milestones
1. Clinician panel review of guideline-specific rules and source versions, including corrections and updates. Add independent indications and contraindications for TEE, stroke/PFO, stress and enhancement. Add age- and setting-specific urgency protocols; handle multiple competing questions.
2. Add opt-in, locally hosted model for structured medical extraction with explicit negation, uncertainty, temporality, source spans and schema validation; never rely on model alone. Add verified PDF support and privacy review.
3. Build synthetic regression cases, retrospective validation with appropriate approval, prospective safety evaluation, and regulatory assessment before use with real patients.
4. Publish the initial source release and invite independent contributors. Perform a full security/IP review before clinical deployment; do not claim actual usage or validation.

## Evidence
See in-app Evidence library: BSE/BHVS 2022 consensus and 2023 correction; BHVS 2025 valve consensus; ESC 2023 endocarditis; ACC/AHA/ACCP/HRS 2023 AF; BSE 2025 primary-care triage update. References are not an exhaustive guideline corpus and should be checked for updates.

## Release 0.2
Landing page, light and dark themes, editable brand icon, contribution and security guidance. Clinical rules unchanged from 0.1. Source release prepared under the MIT license. See LICENSE. Third-party references remain subject to their respective terms; no clinical guideline full text is redistributed.

## License
MIT — see [LICENSE](LICENSE). This software license does not establish clinical safety or regulatory approval.
