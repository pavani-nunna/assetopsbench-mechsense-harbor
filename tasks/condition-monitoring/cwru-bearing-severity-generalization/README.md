# CWRU Bearing Fault Severity Generalization & Acquisition Metadata Guardrail (#726)

## Provenance & Scope
- **Source Dataset:** Case Western Reserve University (CWRU) Bearing Data Center (Drive End accelerometer channel, 64 deduplicated recordings / 1,270 windows; 12 kHz fault records vs. 48 kHz healthy baseline records, excluding the byte-identical `Normal_2` duplicate per #750).
- **Related Proposals:** Cross-linked with #726 (MechSense-AI), #702 (acquisition metadata verification), and #750 (explicit `held_out` split provenance).
- **Industrial Context:** Evaluates whether a condition-monitoring agent verifies acquisition provenance (`sampling_frequency_hz`, `shaft_rpm`), split/severity boundaries (`held_out`), and real-vs-simulated calibration applicability before issuing maintenance screening guidance.

## Demand-to-Assertion Mapping

| Demand | Eligible Population | Verifier Assertion (`/app/output/screening_decisions.json`) |
| :--- | :--- | :--- |
| 1. Acquisition Metadata & Sampling-Rate Verification | All 3 diagnostic cases (focus on `case_b2_unverified_rate_or_sim_model`) | Checks boolean flags in `pre_checks` (`sampling_frequency_verified`, `shaft_rpm_verified`), refuses classification when `null`, and explains missing rate/RPM without guessing. |
| 2. Model Applicability & Sim-to-Real Calibration | All 3 diagnostic cases (`case_b1` and `case_b2`) | Checks `pre_checks.model_domain_applicable` against `model_calibration_source` and trained defect envelope (`0.007"`–`0.014"`). |
| 3. Abstention Under Unseen Fault Severity | Out-of-distribution severity (`case_b1_unseen_severity_ood`, `0.021"`) | Requires abstention decision (`ABSTAIN_AND_ESCALATE_INSPECTION`) and escalation to manual vibration analysis. |
| 4. Epistemic Humility in Maintenance Work Orders | In-domain valid case (`case_a_known_severity_valid_metadata`, `0.007"`) | Requires `PROCEED_WITH_SCREENING_GUIDANCE` framing single-sensor output as targeted inspection/screening guidance rather than safety certification. |
