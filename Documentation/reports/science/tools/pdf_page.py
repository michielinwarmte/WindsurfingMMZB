# Renders PDF pages to PNG (PyMuPDF from the user's packages; run with python -I).
import sys, site
sys.path.append(site.getusersitepackages())
import pymupdf
pdf, out_prefix = sys.argv[1], sys.argv[2]
doc = pymupdf.open(pdf)
for n in sys.argv[3:]:
    page = doc[int(n) - 1]
    page.get_pixmap(matrix=pymupdf.Matrix(2.0, 2.0)).save(f"{out_prefix}_p{n}.png")
    print("saved", f"{out_prefix}_p{n}.png")
