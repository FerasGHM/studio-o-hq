import sys, pypdfium2 as pdfium
pdf = pdfium.PdfDocument(sys.argv[1]); out = sys.argv[2]; pages = [int(x) for x in sys.argv[3].split(",")] if len(sys.argv) > 3 else range(len(pdf))
scale = float(sys.argv[4]) if len(sys.argv) > 4 else 1.0
for i in pages:
    pdf[i].render(scale=scale).to_pil().save(f"{out}-{i+1:02d}.png")
print(len(pdf), "pages")
