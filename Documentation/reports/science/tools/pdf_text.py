# Prints a PDF's text, page by page (pypdf from the user's packages; run with python -I).
import sys, site
sys.stdout.reconfigure(encoding="utf-8", errors="replace")
sys.path.append(site.getusersitepackages())
from pypdf import PdfReader
path = sys.argv[1]
first = int(sys.argv[2]) if len(sys.argv) > 2 else 1
last = int(sys.argv[3]) if len(sys.argv) > 3 else 10 ** 6
reader = PdfReader(path)
print(f"{len(reader.pages)} pages")
for number, page in enumerate(reader.pages, start=1):
    if first <= number <= last:
        print(f"\n===== page {number} =====")
        print(page.extract_text())
