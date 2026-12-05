# EchoIndication iOS research preview

This iOS shell bundles the repository's current web workspace at build time and uses Apple Vision for image OCR. It is not the earlier v0.3 native prototype. The core assessment and glossary are shared with the web implementation. The initial workflow is an unsigned simulator compilation check and does not install on an iPhone. The next stage requires App Store Connect signing, an App ID and an app record. Bundle ID proposed: com.ihamad888.echoindication. The approved full-resolution app icon still needs to be added to the repository before distribution. Do not submit for public distribution or use real patient records; clinical validation, privacy assessment and regulatory review are pending.

Run the Codemagic workflow **EchoIndication - iOS build check** on main. After compilation succeeds, configure Apple signing for a separate TestFlight workflow. No Apple credentials belong in this public repo.
