# Security and clinical safety

This is an early research prototype. Do not submit patient identifiers, real patient images, medical records, or protected information in issues, tests, or the application.

The optional Python development server binds only to 127.0.0.1:8765. It accepts local same-origin requests, limits input size, avoids request logging, and uses temporary image files for OCR. The model gateway connects only to the local Ollama service at 127.0.0.1:11434. Do not expose these services to public networks. No cloud API is used; local model software may have its own settings and logs.

The model extracts candidate findings only. Exact quotation checks are not medical validation. Output must be independently reviewed. Never use the software to delay emergency assessment, cancel an examination, or make treatment decisions.

Report suspected vulnerabilities privately to the maintainer without including sensitive information. Production hardening, threat modeling, clinical validation and regulatory assessment are required before any patient-facing deployment.
