import json, re, unittest
from pathlib import Path

class TestPostgresExtensionSpec(unittest.TestCase):
    def test_sql_and_pgxn_meta_integrity(self):
        root = Path(__file__).resolve().parents[1]
        meta = json.loads((root / "META.json").read_text(encoding="utf-8"))
        self.assertEqual(meta["name"], "nbrain_mena")
        sql = (root / "sql" / "nbrain_mena--1.0.0.sql").read_text(encoding="utf-8")
        for fn in [
            "nbrain_is_valid_saudi_vat",
            "nbrain_is_valid_uae_trn",
            "nbrain_is_valid_morocco_ice",
            "nbrain_calculate_mena_vat",
            "nbrain_zatca_tlv_qr",
            "nbrain_is_valid_arab_iban",
        ]:
            self.assertIn(fn, sql)
        self.assertIn("CONVERT_TO(fields[i], 'UTF8')", sql)
        self.assertIn("OCTET_LENGTH(val_bytes)", sql)

if __name__ == "__main__":
    unittest.main()
