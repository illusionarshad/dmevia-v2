"""Regression tests for the Rule Radar official-source URL boundary."""
import importlib.util
import os
import unittest
from pathlib import Path
from unittest.mock import Mock, patch

os.environ.setdefault("SUPABASE_URL", "https://example.supabase.co")
os.environ.setdefault("SUPABASE_SERVICE_ROLE_KEY", "test-only-not-a-real-key")

MODULE_PATH = Path(__file__).resolve().parents[1] / "scripts" / "rule_radar_monitor.py"
SPEC = importlib.util.spec_from_file_location("rule_radar_monitor", MODULE_PATH)
monitor = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(monitor)


class TrustedSourceUrlTests(unittest.TestCase):
    def test_accepts_exact_official_hosts(self):
        for url in (
            "https://www.federalregister.gov/documents/2027/01/01/example",
            "https://federalregister.gov/documents/example",
            "https://www.fda.gov/safety/recalls/example",
            "https://fda.gov/example",
        ):
            with self.subTest(url=url):
                self.assertTrue(monitor.trusted_source_url(url))

    def test_rejects_lookalike_and_untrusted_hosts(self):
        for url in (
            "https://www.federalregister.gov.attacker.example/doc",
            "https://www.fda.gov.attacker.example/doc",
            "https://attacker.example/www.fda.gov",
            "http://www.fda.gov/example",
            "https://127.0.0.1/example",
            "https://localhost/example",
            "https://www.fda.gov:8443/example",
            "https://user@www.fda.gov/example",
        ):
            with self.subTest(url=url):
                self.assertFalse(monitor.trusted_source_url(url))

    def test_source_fetch_does_not_follow_redirects(self):
        response = Mock(status_code=302)
        with patch.object(monitor.SESSION, "get", return_value=response) as get:
            with self.assertRaises(ValueError):
                monitor.fetch_text("https://www.fda.gov/example")
            get.assert_called_once()
            self.assertIs(get.call_args.kwargs["allow_redirects"], False)

    def test_untrusted_host_is_rejected_before_network_request(self):
        with patch.object(monitor.SESSION, "get") as get:
            with self.assertRaises(ValueError):
                monitor.fetch_text("https://www.fda.gov.attacker.example/doc")
            get.assert_not_called()


if __name__ == "__main__":
    unittest.main()
