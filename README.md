# EchoIndication
**Right echo. Right time. Right indication.**

Open-source, English-only clinical decision support research prototype for adult echocardiography referral assessment. MIT licensed. **Synthetic cases only. Not validated for patient care.**

## Version 0.3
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
- Expand and independently review clinical pathways, including stress echo, stroke/PFO and surveillance intervals; handle competing clinical questions.
- Validate image OCR and local medical-language models; assess negation, temporality, extraction errors and missing information. Add PDF parsing and accessibility improvements.
- Conduct independent clinician review, retrospective and prospective validation with appropriate approvals, privacy/security and regulatory assessment before real-patient use.
- Invite clinicians and developers to contribute tests, translations of clinical concepts into reviewed rules, and documentation.

## Contributing & license
See CONTRIBUTING.md, SECURITY.md and BRAND.md. Use synthetic cases only. Code is MIT licensed (LICENSE); references and third-party software/models have separate terms. No full guideline text is redistributed. This license is not clinical certification or regulatory approval.
