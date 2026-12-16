import importlib.util
import json
import pathlib
import unittest

SCRIPT_DIR = pathlib.Path(__file__).resolve().parent
SPEC = importlib.util.spec_from_file_location("analyze_capture", SCRIPT_DIR / "analyze-capture.py")
assert SPEC and SPEC.loader
MOD = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(MOD)


class WirelessAuditTests(unittest.TestCase):
    def test_synthetic_telemetry_detects_rogue_open_tkip_wps(self):
        sample = SCRIPT_DIR.parent / "samples" / "wifi-audit-telemetry.json"
        data = json.loads(sample.read_text(encoding="utf-8"))
        findings = MOD.audit_telemetry(data)
        issues = " | ".join(f["issue"] for f in findings)
        self.assertIn("Rogue AP", issues)
        self.assertIn("OPEN", issues)
        self.assertIn("TKIP", issues)
        self.assertIn("WPS", issues)
        # Hardened WPA3-Enterprise authorized AP must produce zero findings
        hardened_bssid = "02:00:00:aa:bb:01"
        self.assertFalse(any(f["bssid"] == hardened_bssid for f in findings))


if __name__ == "__main__":
    unittest.main()
