"""Builds the shareable web version of docs/HOW_IT_WORKS.md.

    python3 tool/guide/build_guide.py docs/HOW_IT_WORKS.md docs/site/index.html tool/guide/template.html

The output is one self-contained page (fonts and the diagram library load
from public CDNs), deployed as a static site from docs/site/.
"""
import html
import re
import sys

SRC, OUT = sys.argv[1], sys.argv[2]
md = open(SRC, encoding="utf-8").read()


def slug(text):
    t = re.sub(r"[`*_]", "", text).strip().lower()
    t = re.sub(r"[^\w\s-]", "", t)
    return re.sub(r"\s", "-", t)


def inline(text):
    # Code spans first, swapped for placeholders, so bold/italic markers
    # around them still pair up ("**`notify-order` function**").
    codes = []

    def stash(m):
        codes.append("<code>" + html.escape(m.group(1)) + "</code>")
        return f"\x00{len(codes) - 1}\x00"

    p = re.sub(r"`([^`]+)`", stash, text)
    p = html.escape(p, quote=False)
    p = re.sub(r"\[([^\]]+)\]\(([^)]+)\)",
               lambda m: f'<a href="{m.group(2)}"'
               + ("" if m.group(2).startswith("#") else ' target="_blank" rel="noopener"')
               + f">{m.group(1)}</a>", p)
    p = re.sub(r"\*\*(.+?)\*\*", r"<strong>\1</strong>", p)
    p = re.sub(r"(?<![\w*])\*([^*\s][^*]*?)\*(?![\w*])", r"<em>\1</em>", p)
    p = p.replace(" \u2014 ", " \u2013 ")
    return re.sub(r"\x00(\d+)\x00", lambda m: codes[int(m.group(1))], p)


def table(rows):
    cells = [[c.strip() for c in r.strip().strip("|").split("|")] for r in rows]
    head, body = cells[0], cells[2:]
    h = "".join(f"<th>{inline(c)}</th>" for c in head)
    b = "".join("<tr>" + "".join(f"<td>{inline(c)}</td>" for c in r) + "</tr>" for r in body)
    return f'<div class="table-wrap"><table><thead><tr>{h}</tr></thead><tbody>{b}</tbody></table></div>'


# Drop the title block and the hand-written contents list; the page has its own.
body_md = md[md.index("## 1."):]
lines = body_md.split("\n")

out, toc = [], []
i = 0
section_open = False
in_faq = False


def close_section():
    global section_open
    if section_open:
        out.append("</section>")
        section_open = False


while i < len(lines):
    line = lines[i]
    s = line.strip()
    if not s or s == "---":
        i += 1
        continue
    if line.startswith("## "):
        close_section()
        title = line[3:].strip()
        sid = slug(title)
        m = re.match(r"(\d+)\.\s+(.*)", title)
        num, name = (m.group(1), m.group(2)) if m else ("", title)
        toc.append((sid, num, name))
        in_faq = sid.startswith("13-")
        out.append(f'<section id="{sid}" class="doc-section{" faq" if in_faq else ""}">')
        out.append(f'<h2><span class="sec-no">{num}</span>{inline(name)}</h2>')
        section_open = True
        i += 1
        continue
    if line.startswith("### "):
        t = line[4:].strip()
        out.append(f'<h3 id="{slug(t)}">{inline(t)}</h3>')
        i += 1
        continue
    if s.startswith("```"):
        lang = s[3:].strip()
        j = i + 1
        buf = []
        while not lines[j].strip().startswith("```"):
            buf.append(lines[j])
            j += 1
        code = "\n".join(buf)
        if lang == "mermaid":
            out.append(f'<figure class="diagram"><pre class="mermaid">{html.escape(code)}</pre></figure>')
        else:
            out.append(f'<pre class="code"><code>{html.escape(code)}</code></pre>')
        i = j + 1
        continue
    if s.startswith("|"):
        j = i
        rows = []
        while j < len(lines) and lines[j].strip().startswith("|"):
            rows.append(lines[j])
            j += 1
        out.append(table(rows))
        i = j
        continue
    if re.match(r"^\d+\.\s", s) or s.startswith("- "):
        ordered = bool(re.match(r"^\d+\.\s", s))
        start = int(re.match(r"^(\d+)\.", s).group(1)) if ordered else 1
        items = []
        j = i
        while j < len(lines):
            l = lines[j]
            ls = l.strip()
            is_item = (re.match(r"^\d+\.\s", ls) if ordered else ls.startswith("- ")) and not l.startswith(" ")
            if is_item:
                items.append(re.sub(r"^(\d+\.|-)\s+", "", ls))
            elif l.startswith("   ") and ls and not ls.startswith("|") and items:
                items[-1] += " " + ls
            else:
                break
            j += 1
        tag = "ol" if ordered else "ul"
        st = f' start="{start}"' if ordered and start != 1 else ""
        out.append(f"<{tag}{st}>" + "".join(f"<li>{inline(x)}</li>" for x in items) + f"</{tag}>")
        i = j
        # An indented table belongs to the last item: render it, then keep going.
        if i < len(lines) and lines[i].startswith("   ") and lines[i].strip().startswith("|"):
            rows = []
            while i < len(lines) and lines[i].strip().startswith("|"):
                rows.append(lines[i].strip())
                i += 1
            out.append(f'<div class="nested">{table(rows)}</div>')
        continue
    # paragraph
    j = i
    buf = []
    while j < len(lines) and lines[j].strip() and not re.match(r"^(#|\||```|- |\d+\.\s|---)", lines[j].strip()):
        buf.append(lines[j].strip())
        j += 1
    text = " ".join(buf)
    if in_faq and buf and buf[0].startswith("**") and buf[0].endswith("**"):
        q = buf[0][2:-2]
        a = " ".join(buf[1:])
        out.append(f'<div class="qa"><p class="q">{inline(q)}</p><p class="a">{inline(a)}</p></div>')
    else:
        out.append(f"<p>{inline(text)}</p>")
    i = j

close_section()

toc_html = "".join(
    f'<li><a href="#{sid}"><span class="toc-no">{num}</span><span>{inline(name)}</span></a></li>'
    for sid, num, name in toc
)

template = open(sys.argv[3], encoding="utf-8").read()
page = template.replace("{{TOC}}", toc_html).replace("{{BODY}}", "\n".join(out))
open(OUT, "w", encoding="utf-8").write(page)
print("sections:", len(toc), "bytes:", len(page))
