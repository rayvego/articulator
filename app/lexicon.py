"""Bundle the Rayvel headwords only. Keep definitions and examples local."""
from pathlib import Path
import re

source = Path("../../2026-rayvel/craft/lexicon/words.md")
output = Path(".build/Rayvel.txt")
output.parent.mkdir(exist_ok=True)
contents = source.read_text() if source.exists() else ""
words = sorted({w.lower() for w in re.findall(r"^\*\*([^*]+)\*\* - ", contents, re.M) if w.isalpha()})
if not words:
    print("Rayvel vocabulary unavailable. Word suggestions will require explicit general-only mode.")
bank = ", ".join(words)
if not output.exists() or output.read_text() != bank:
    output.write_text(bank)

phrases = source.with_name("idioms-and-phrases.md")
contents = phrases.read_text() if phrases.exists() else ""
headings = sorted(set(re.findall(r"^\*\*([^*\n]+)\*\* - ", contents, re.M)))
output = output.with_name("Phrases.txt")
bank = "\n".join(headings)
if not output.exists() or output.read_text() != bank:
    output.write_text(bank)
