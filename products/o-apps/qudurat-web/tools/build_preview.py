"""Bundle the app into one self-contained HTML file for the private preview artifact.
Usage: python3 -I tools/build_preview.py OUT.html"""
import os, sys
here = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "app")
rd = lambda f: open(os.path.join(here, f), encoding="utf-8").read()
html = f'''<!DOCTYPE html>
<html lang="ar" dir="rtl">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>دُربة | تدريب القدرات اليومي</title>
<meta name="claude:search" content="Durba (دُربة), an Arabic practice app for the Saudi Qudurat aptitude test. Students take a daily set of 10 adaptive questions with explanations, or a timed mini mock exam in the digital-test format. Clean green-and-cream mobile layout, right-to-left Arabic. Like a daily exam-prep trainer.">
<link rel="preconnect" href="https://fonts.googleapis.com">
<link href="https://fonts.googleapis.com/css2?family=IBM+Plex+Sans+Arabic:wght@400;500;700&display=swap" rel="stylesheet">
<style>
/* VOICE: calm study companion. IDEA: a daily exam-prep notebook. PICTURE: the question card itself.
   COLOUR and TYPE: deep green, cream, IBM Plex Sans Arabic. LAYOUT: one mobile column. */
{rd("style.css")}
.preview {{ background:#fff7e6; border:1px solid #ead7ae; color:#6b5320; border-radius:12px; padding:8px 12px; font-size:13px; margin:12px auto 0; max-width:528px; }}
</style>
</head>
<body>
<div class="preview">معاينة خاصة: جميع ميزات بريميوم مفتوحة للتجربة، والدفع غير مفعّل بعد.</div>
<main id="app" aria-live="polite"></main>
<script>{rd("bank.js")}</script>
<script>{rd("app.js")}</script>
</body>
</html>'''
open(sys.argv[1], "w", encoding="utf-8").write(html)
print("wrote", sys.argv[1], len(html))
