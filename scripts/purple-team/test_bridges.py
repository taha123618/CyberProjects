import importlib.util
import json
import pathlib
import tempfile
import unittest

DIR = pathlib.Path(__file__).resolve().parent


def load_mod(name: str, filename: str):
    spec = importlib.util.spec_from_file_location(name, DIR / filename)
    assert spec and spec.loader
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


COWRIE = load_mod("cowrie_to_misp", "cowrie-to-misp.py")
API_ECS = load_mod("api_to_ecs", "api-to-ecs.py")


class PurpleTeamBridgeTests(unittest.TestCase):
    def test_cowrie_to_misp_filters_loopback_and_exports_rfc5737(self):
        bundle, cdb, suri = COWRIE.convert_events(COWRIE.SYNTHETIC_SAMPLE)
        attrs = bundle["Event"]["Attribute"]
        vals = {a["value"] for a in attrs}
        self.assertIn("198.51.100.88", vals)
        self.assertNotIn("127.0.0.1", vals)
        self.assertTrue(any("cowrie_honeypot_src" in line for line in cdb))
        self.assertTrue(any("sid:2000901;" in line for line in suri))

    def test_api_to_ecs_emits_valid_ecs_records(self):
        rows = API_ECS.to_ecs(API_ECS.SYNTHETIC_API_EVENTS)
        self.assertEqual(len(rows), 3)
        self.assertEqual(rows[0]["event"]["outcome"], "failure")
        self.assertEqual(rows[2]["labels"]["target_tenant"], "beta")
        with tempfile.TemporaryDirectory() as tmp:
            out = pathlib.Path(tmp) / "ecs.jsonl"
            out.write_text("\n".join(json.dumps(r) for r in rows) + "\n", encoding="utf-8")
            parsed = [json.loads(l) for l in out.read_text().splitlines()]
            self.assertEqual(len(parsed), 3)


if __name__ == "__main__":
    unittest.main()
