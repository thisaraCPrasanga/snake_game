"""Checks privacy-site/: valid structure, one h1, working in-page links, no scripts/forms/external resources, text contrast.

    python tools/check_privacy_site.py        (exit code 0 = all good)
"""
import re, sys, os
from html.parser import HTMLParser

SITE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "privacy-site")
html = open(os.path.join(SITE, "index.html"), encoding="utf-8").read()
css = open(os.path.join(SITE, "style.css"), encoding="utf-8").read()
VOID = {"meta", "link", "br", "img", "hr", "input"}
problems = []


class P(HTMLParser):
    def __init__(self):
        super().__init__(convert_charrefs=True)
        self.stack, self.ids, self.hrefs, self.headings, self.tags = [], [], [], [], {}
        self._in_h = None

    def handle_starttag(self, tag, attrs):
        a = dict(attrs)
        self.tags[tag] = self.tags.get(tag, 0) + 1
        if "id" in a:
            self.ids.append(a["id"])
        if tag == "a" and "href" in a:
            self.hrefs.append(a["href"])
        for k in ("src", "href"):
            if tag in ("link", "script", "img", "iframe") and k in a:
                self.hrefs.append("RES:" + a[k])
        if re.fullmatch(r"h[1-6]", tag):
            self._in_h = [int(tag[1]), ""]
        if tag not in VOID:
            self.stack.append(tag)

    def handle_endtag(self, tag):
        if tag in VOID:
            return
        if not self.stack or self.stack[-1] != tag:
            problems.append("tag mismatch: </%s> while open is %s" % (tag, self.stack[-3:]))
            if tag in self.stack:
                while self.stack and self.stack.pop() != tag:
                    pass
            return
        self.stack.pop()
        if self._in_h and re.fullmatch(r"h[1-6]", tag):
            self.headings.append(tuple(self._in_h))
            self._in_h = None

    def handle_data(self, data):
        if self._in_h is not None:
            self._in_h[1] += data


p = P()
p.feed(html)
if p.stack:
    problems.append("unclosed tags: %s" % p.stack)
dupes = {i for i in p.ids if p.ids.count(i) > 1}
if dupes:
    problems.append("duplicate ids: %s" % dupes)
for h in p.hrefs:
    if h.startswith("#") and h[1:] not in p.ids:
        problems.append("broken anchor: " + h)
    if h.startswith("RES:"):
        target = h[4:]
        if not re.match(r"https?://", target) and not os.path.exists(os.path.join(SITE, target)):
            problems.append("missing local file: " + target)
        if re.match(r"https?://", target):
            problems.append("external resource: " + target)
if re.search(r"<script|onclick=|onload=|<iframe|<form|<img[^>]+src=\"http|@import|url\(\s*[\"']?https?:|document\.cookie|fonts\.googleapis", html + css, re.I):
    problems.append("script / form / external resource / font import found")
for needed in ('<html lang="en">', 'name="viewport"', "<title>Snake Shift Privacy Policy</title>", 'name="description"'):
    if needed not in html:
        problems.append("missing " + needed)
levels = [lv for lv, _ in p.headings]
if levels[0] != 1 or levels.count(1) != 1:
    problems.append("there must be exactly one h1, first")
for a, b in zip(levels, levels[1:]):
    if b - a > 1:
        problems.append("heading level jumps %d -> %d" % (a, b))
secs = [t.strip() for lv, t in p.headings if lv == 2]
print("headings:", len(p.headings), "| h2 sections:", len(secs))
numbered = [t for t in secs if re.match(r"^\d+\.", t)]
print("numbered sections:", [t.split(".")[0] for t in numbered])
ext = sorted({h for h in p.hrefs if h.startswith("https://")})
print("external links (user must click them; none loaded automatically):")
for e in ext:
    print("  ", e)
print("mailto:", [h for h in p.hrefs if h.startswith("mailto:")])
print("old name or placeholders:", re.findall(r"SNAKE//SHIFT|\[SUPPORT EMAIL\]|REPLACE|TODO|lorem", html, re.I))
print("tags used:", sorted(p.tags))


# contrast ratios from the CSS custom properties
def lum(hexcolor):
    h = hexcolor.lstrip("#")
    r, g, b = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    f = lambda c: c / 12.92 if c <= 0.03928 else ((c + 0.055) / 1.055) ** 2.4
    return 0.2126 * f(r) + 0.7152 * f(g) + 0.0722 * f(b)


def ratio(a, b):
    la, lb = lum(a), lum(b)
    hi, lo = max(la, lb), min(la, lb)
    return (hi + 0.05) / (lo + 0.05)


v = dict(re.findall(r"--([a-z-]+):\s*(#[0-9a-fA-F]{6})", css))
pairs = [("ink", "card"), ("ink", "page"), ("ink", "soft"), ("muted", "card"), ("muted", "page"), ("link", "card"), ("link", "soft"),
         ("orange", "sky-top"), ("orange", "sky-bottom"), ("pink", "sky-top"), ("pink", "sky-bottom"), ("muted", "sky-bottom")]
print("contrast (WCAG AA needs 4.5 for normal text, 3 for large):")
for fg, bg in pairs:
    r = ratio(v[fg], v[bg])
    print("  %-7s on %-10s %.1f:1 %s" % (fg, bg, r, "OK" if r >= 4.5 else "LOW"))
    if r < 4.5:
        problems.append("low contrast %s on %s %.1f" % (fg, bg, r))
print("PROBLEMS:", problems if problems else "none")
sys.exit(1 if problems else 0)
