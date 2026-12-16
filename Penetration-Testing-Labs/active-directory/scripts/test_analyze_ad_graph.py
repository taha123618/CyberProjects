import json
import pathlib
import sys
import unittest

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import analyze_ad_graph  # noqa: E402


class AdGraphAnalyzerTests(unittest.TestCase):
    def test_detects_asrep_kerberoast_delegation_and_acl_path(self):
        sample = pathlib.Path(__file__).resolve().parent.parent / "samples" / "lab-ad-snapshot.json"
        data = json.loads(sample.read_text(encoding="utf-8"))
        findings = analyze_ad_graph.audit_ad_snapshot(data)
        joined = " | ".join(f["issue"] for f in findings)
        self.assertIn("AS-REP Roastable", joined)
        self.assertIn("Kerberoastable", joined)
        self.assertIn("Unconstrained Kerberos Delegation", joined)
        self.assertIn("Domain Admins", joined)
        # Hardened gMSA account and Tier-0 protected admin must have no findings
        objects = {f["object"] for f in findings}
        self.assertNotIn("svc_backup_hardened", objects)
        self.assertNotIn("tier0_admin", objects)
        self.assertNotIn("DC01.lab.invalid", objects)


if __name__ == "__main__":
    unittest.main()
