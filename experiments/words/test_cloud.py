import unittest
from unittest.mock import MagicMock

from cloud import choices, generate
from report import blend


class BlendTests(unittest.TestCase):
    def test_preserve_lead_and_fill_real_matches_only(self):
        a = ["gently", "quietly", "slowly", "firmly", "calmly"]
        b = ["quietly", "gently", "glibly", "airily", "oddly"]
        catalog = {"airily", "glibly", "quietly"}
        self.assertEqual(blend(a, b, catalog, 0), a)
        self.assertEqual(blend(a, b, catalog, 1), ["gently", "glibly", "quietly", "slowly", "firmly"])
        self.assertEqual(blend(a, b, catalog, 3), ["gently", "glibly", "airily", "quietly", "slowly"])
        self.assertEqual(blend(a, b, set(), 3), a)


class StreamTests(unittest.TestCase):
    def test_split_word_and_duplicates(self):
        self.assertEqual(choices("wry\nwry\nwist", False), ["wry"])
        self.assertEqual(choices("wry\nWry\nwistful", True), ["wry", "wistful"])
        self.assertEqual(choices("1. blithely\nwhy not\n", True), [])

    def test_final_word_without_newline(self):
        client = MagicMock()
        response = client.post.return_value.__enter__.return_value
        response.status_code = 200
        response.iter_lines.return_value = [
            b'data: {"candidates":[{"content":{"parts":[{"text":"wry\\nwist"}]}}]}',
            b'data: {"candidates":[{"content":{"parts":[{"text":"ful\\nsad\\nblue\\nglum"}]},"finishReason":"STOP"}]}',
        ]
        result = generate(client, "gemini-3.5-flash-lite", "test", "test")
        self.assertEqual(result["words"], ["wry", "wistful", "sad", "blue", "glum"])
        self.assertLessEqual(result["ms1"], result["ms5"])
        self.assertNotIn("error", result)

    def test_truncation_is_reported(self):
        client = MagicMock()
        response = client.post.return_value.__enter__.return_value
        response.status_code = 200
        response.iter_lines.return_value = [
            b'data: {"candidates":[{"content":{"parts":[{"text":"wry\\nwist"}]},"finishReason":"MAX_TOKENS"}]}'
        ]
        result = generate(client, "gemini-3.5-flash-lite", "test", "test")
        self.assertEqual(result["words"], ["wry"])
        self.assertIn("error", result)
        self.assertNotIn("ms5", result)
