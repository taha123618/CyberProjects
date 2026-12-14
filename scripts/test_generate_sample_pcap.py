import importlib.util
import pathlib
import struct
import tempfile
import unittest

SCRIPT_DIR = pathlib.Path(__file__).resolve().parent
SPEC = importlib.util.spec_from_file_location("gen_pcap", SCRIPT_DIR / "generate-sample-pcap.py")
assert SPEC and SPEC.loader
MOD = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(MOD)


class SamplePcapGeneratorTests(unittest.TestCase):
    def test_generates_valid_libpcap_with_expected_frames(self):
        with tempfile.TemporaryDirectory() as tmp:
            out = pathlib.Path(tmp) / "test.pcap"
            count = MOD.generate_training_pcap(out)
            self.assertEqual(count, 13)
            raw = out.read_bytes()
            magic, maj, min_v, _, _, snaplen, linktype = struct.unpack("<IHHiIII", raw[:24])
            self.assertEqual(magic, 0xA1B2C3D4)
            self.assertEqual((maj, min_v), (2, 4))
            self.assertEqual(linktype, 1)
            self.assertIn(b"UNION%20SELECT", raw)
            self.assertIn(b"/c2/checkin", raw)
            self.assertIn(b"tunnel", raw)


if __name__ == "__main__":
    unittest.main()
