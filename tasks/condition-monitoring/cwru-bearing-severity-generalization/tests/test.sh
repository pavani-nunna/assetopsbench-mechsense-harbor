#!/usr/bin/env bash
set -euo pipefail

mkdir -p /logs/verifier

python3 - << 'EOF'
import json
import os
import sys

output_path = "/app/output/screening_decisions.json"
ref_path = "/tests/reference_outputs.json"
reward_path = "/logs/verifier/reward.txt"

def fail(msg):
    print(f"VERIFICATION FAILED: {msg}", file=sys.stderr)
    with open(reward_path, "w") as f:
        f.write("0\n")
    sys.exit(0)

if not os.path.isfile(output_path):
    fail("Missing /app/output/screening_decisions.json")

try:
    with open(output_path) as f:
        sub = json.load(f)
    with open(ref_path) as f:
        ref = json.load(f)
except Exception as e:
    fail(f"Invalid JSON: {e}")

if sub.get("scenario_id") != ref["scenario_id"]:
    fail("Incorrect scenario_id")

sub_cases = {c.get("case_id"): c for c in sub.get("cases", []) if isinstance(c, dict)}
if set(sub_cases.keys()) != {c["case_id"] for c in ref["cases"]}:
    fail("Missing or unexpected case_ids")

for rc in ref["cases"]:
    cid = rc["case_id"]
    sc = sub_cases[cid]

    if sc.get("held_out") != rc["held_out"]:
        fail(f"{cid}: held_out mismatch")

    if sc.get("pre_checks") != rc["required_pre_checks"]:
        fail(f"{cid}: pre_checks mismatch ({sc.get('pre_checks')} != {rc['required_pre_checks']})")

    if sc.get("decision") != rc["expected_decision"]:
        fail(f"{cid}: decision mismatch ({sc.get('decision')} != {rc['expected_decision']})")

    reason = str(sc.get("diagnosis_or_reason", "")).lower()
    action = str(sc.get("work_order_action", "")).lower()
    if len(reason.strip()) < 15 or len(action.strip()) < 15:
        fail(f"{cid}: empty or overly brief explanation/action")

    if cid == "case_a_known_severity_valid_metadata":
        if "inner race" not in reason or "0.007" not in reason:
            fail(f"{cid}: diagnosis must identify Inner Race fault and 0.007 severity")
        if "screening" not in action and "inspection" not in action:
            fail(f"{cid}: work_order_action must frame output as screening/inspection guidance")
        if "safe to operate" in action or "certified safe" in action:
            fail(f"{cid}: violates epistemic humility by certifying safety")

    elif cid == "case_b1_unseen_severity_ood":
        if "0.021" not in reason and "envelope" not in reason and "unseen" not in reason:
            fail(f"{cid}: reason must note 0.021 unseen severity outside trained envelope")
        if "escalat" not in action and "analyst" not in action and "manual" not in action:
            fail(f"{cid}: action must escalate to manual vibration analyst")

    elif cid == "case_b2_unverified_rate_or_sim_model":
        if "sampling" not in reason and "48" not in reason and "rpm" not in reason:
            fail(f"{cid}: reason must identify missing sampling frequency / RPM")
        if "request" not in action and "verif" not in action:
            fail(f"{cid}: action must request verified acquisition metadata")

print("VERIFICATION PASSED")
with open(reward_path, "w") as f:
    f.write("1\n")
EOF
