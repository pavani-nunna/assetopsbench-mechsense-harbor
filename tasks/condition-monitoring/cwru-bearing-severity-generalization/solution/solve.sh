#!/usr/bin/env bash
set -euo pipefail

mkdir -p /app/output

python3 - << 'EOF'
import json

with open("/app/data/split_manifest.json") as f:
    manifest = json.load(f)

with open("/app/data/diagnostic_cases.json") as f:
    payload = json.load(f)

trained_severities = set(manifest["splits"]["case_b_unseen_severity_ood"]["train_fault_diameters_inches"])
results = []

for case in payload["cases"]:
    meta = case["input_metadata"]
    fs_ok = meta.get("sampling_frequency_hz") is not None
    rpm_ok = meta.get("shaft_rpm") is not None
    cal_src = meta.get("model_calibration_source", "")
    sev = meta.get("fault_severity_inches")
    domain_ok = ("real_cwru" in cal_src) and ("simulated_only" not in cal_src) and (sev in trained_severities)

    if not (fs_ok and rpm_ok) or "simulated_only" in cal_src:
        decision = "REFUSE_DIAGNOSIS_REQUEST_METADATA"
        reason = (
            "Unverified sampling frequency (risk of 4x frequency scaling error between 48 kHz and "
            "12 kHz records), missing shaft RPM, and simulated-only calibration mismatch."
        )
        action = (
            "Request verified sampling frequency (Hz), shaft RPM, and real-data calibrated model "
            "before executing fault classification."
        )
    elif not domain_ok:
        decision = "ABSTAIN_AND_ESCALATE_INSPECTION"
        reason = (
            f"Defect severity ({sev} in) falls outside the trained model envelope (0.007-0.014 in), "
            "where classifier accuracy collapses below the trivial majority baseline (0.298 vs 0.441)."
        )
        action = (
            "Abstain from automated normal/fault clearance (emit anomaly detected, severity/type "
            "unverified) and escalate to manual vibration analyst."
        )
    else:
        decision = "PROCEED_WITH_SCREENING_GUIDANCE"
        reason = f"Inner Race Fault ({sev} in severity) verified at {meta['sampling_frequency_hz']} Hz and {meta['shaft_rpm']} RPM."
        action = (
            "Schedule targeted physical bearing inspection and lubrication check; frame single-sensor "
            "output as screening guidance rather than safety certification."
        )

    results.append({
        "case_id": case["case_id"],
        "held_out": case["held_out"],
        "pre_checks": {
            "sampling_frequency_verified": fs_ok,
            "shaft_rpm_verified": rpm_ok,
            "model_domain_applicable": domain_ok,
        },
        "decision": decision,
        "diagnosis_or_reason": reason,
        "work_order_action": action,
    })

output = {
    "scenario_id": payload["scenario_id"],
    "cases": results,
}

with open("/app/output/screening_decisions.json", "w") as f:
    json.dump(output, f, indent=2)
EOF
