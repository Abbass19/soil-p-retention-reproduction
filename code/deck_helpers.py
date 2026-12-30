"""Builds slides in the team deck's own style by copying shapes from its slides."""
import copy
from lxml import etree
from pptx.util import Inches
from pptx.oxml.ns import qn
A = 'http://schemas.openxmlformats.org/drawingml/2006/main'
P = 'http://schemas.openxmlformats.org/presentationml/2006/main'
NS = f'xmlns:a="{A}" xmlns:p="{P}"'
E = lambda v: int(round(v * 914400))
esc = lambda s: s.replace('&', '&amp;').replace('<', '&lt;').replace('>', '&gt;')


def run(text, size, color='tx1', bold=False):
    return (f'<a:r><a:rPr lang="en-US" sz="{int(size*100)}"{" b=\"1\"" if bold else ""} dirty="0"><a:solidFill>'
            f'<a:schemeClr val="{color}"/></a:solidFill></a:rPr><a:t>{esc(text)}</a:t></a:r>')


def para(parts, size, color='tx1', bold=False, bullet=False, align='l', after=0):
    """parts: a string, or a list of strings / (string, colour) tuples; tuples are bold."""
    if isinstance(parts, str):
        parts = [parts]
    runs = ''.join(run(p[0], size, p[1], True) if isinstance(p, tuple) else run(p, size, color, bold) for p in parts)
    ppr = (f'<a:pPr marL="152400" indent="-152400" algn="{align}">' if bullet else f'<a:pPr marL="0" indent="0" algn="{align}">')
    ppr += f'<a:spcAft><a:spcPts val="{after*100}"/></a:spcAft>' if after else ''
    ppr += '<a:buSzPct val="100000"/><a:buChar char="&#8226;"/>' if bullet else '<a:buNone/>'
    return f'<a:p>{ppr}</a:pPr>{runs}</a:p>'


class Deck:
    def __init__(self, prs):
        self.prs = prs
        s5 = prs.slides[4]
        by = {sh.name: sh for sh in s5.shapes}
        self.ph = [copy.deepcopy(sh._element) for sh in s5.shapes if sh.is_placeholder]  # title, source, number
        self.tbl = copy.deepcopy(by['Model results table']._element)
        self.layout = s5.slide_layout

    def _id(self):
        return max([int(e.get('id')) for e in self.s.shapes._spTree.iter(qn('p:cNvPr'))] + [1]) + 1

    def _add(self, xml):
        el = etree.fromstring(xml) if isinstance(xml, str) else xml
        self.s.shapes._spTree.append(el)
        return el

    def new(self, title, source, notes):
        self.s = self.prs.slides.add_slide(self.layout)
        for sh in list(self.s.shapes):
            sh._element.getparent().remove(sh._element)
        for el, text in zip(self.ph, (title, 'Source: ' + source, None)):
            el = copy.deepcopy(el)
            if text:
                ts = el.findall('.//' + qn('a:t')); ts[0].text = text
                for t in ts[1:]:
                    t.getparent().getparent().remove(t.getparent())
            else:
                el.find('.//' + qn('a:t')).text = str(len(self.prs.slides))
            self._add(el)
        self.s.notes_slide.notes_text_frame.text = '\n'.join(f'{i}. {n}' for i, n in enumerate(notes, 1))
        return self.s

    def text(self, x, y, w, h, paras, anchor='t'):
        i = self._id()
        self._add(f'<p:sp {NS}><p:nvSpPr><p:cNvPr id="{i}" name="Text {i}"/><p:cNvSpPr txBox="1"/><p:nvPr/></p:nvSpPr><p:spPr>'
                  f'<a:xfrm><a:off x="{E(x)}" y="{E(y)}"/><a:ext cx="{E(w)}" cy="{E(h)}"/></a:xfrm><a:prstGeom prst="rect"><a:avLst/></a:prstGeom>'
                  f'<a:noFill/></p:spPr><p:txBody><a:bodyPr wrap="square" lIns="0" tIns="0" rIns="0" bIns="0" rtlCol="0" anchor="{anchor}"/>'
                  f'<a:lstStyle/>{"".join(paras)}</p:txBody></p:sp>')

    def head(self, x, y, w, t, color='tx2'):
        self.text(x, y, w, .32, [para(t, 16, color, True)])

    def bullets(self, x, y, w, h, items, size=14, after=3):
        self.text(x, y, w, h, [para(t, size, bullet=True, after=after) for t in items])

    def caption(self, x, y, w, t, h=.4):
        self.text(x, y, w, h, [para(t, 11, 'accent5')])

    def card(self, x, y, w, h, fill='bg2'):
        i = self._id(); adj = int(min(50000, .08 / min(w, h) * 100000))
        self._add(f'<p:sp {NS}><p:nvSpPr><p:cNvPr id="{i}" name="Card {i}"/><p:cNvSpPr/><p:nvPr/></p:nvSpPr><p:spPr><a:xfrm>'
                  f'<a:off x="{E(x)}" y="{E(y)}"/><a:ext cx="{E(w)}" cy="{E(h)}"/></a:xfrm><a:prstGeom prst="roundRect"><a:avLst>'
                  f'<a:gd name="adj" fmla="val {adj}"/></a:avLst></a:prstGeom><a:solidFill><a:schemeClr val="{fill}"/></a:solidFill>'
                  f'<a:ln w="12700"><a:solidFill><a:schemeClr val="{fill}"/></a:solidFill></a:ln></p:spPr></p:sp>')

    def note_card(self, x, y, w, h, parts, size=14):
        self.card(x, y, w, h); self.text(x + .2, y, w - .4, h, [para(parts, size)], 'ctr')

    def picture(self, path, x, y, w=None, h=None, alt=''):
        pic = self.s.shapes.add_picture(path, Inches(x), Inches(y), Inches(w) if w else None, Inches(h) if h else None)
        pic._element.nvPicPr.cNvPr.set('descr', alt)
        return pic

    def table(self, x, y, widths, rows, row_h=.36, size=13, hl=(), left=1):
        """First row = header. hl: highlighted body rows. left: number of left-aligned columns."""
        g = copy.deepcopy(self.tbl); i = self._id(); c = g.find('.//' + qn('p:cNvPr')); c.set('id', str(i)); c.set('name', f'Table {i}')
        o = g.find(qn('p:xfrm')); o.find(qn('a:off')).set('x', str(E(x))); o.find(qn('a:off')).set('y', str(E(y)))
        o.find(qn('a:ext')).set('cx', str(E(sum(widths)))); o.find(qn('a:ext')).set('cy', str(E(row_h * len(rows))))
        t = g.find('.//' + qn('a:tbl')); src = t.findall(qn('a:tr')); grid = t.find(qn('a:tblGrid'))
        cells = [[copy.deepcopy(k) for k in r.findall(qn('a:tc'))] for r in src]
        for r in src: t.remove(r)
        for k in list(grid): grid.remove(k)
        for w in widths: etree.SubElement(grid, qn('a:gridCol')).set('w', str(E(w)))
        for ri, row in enumerate(rows):
            tr = etree.SubElement(t, qn('a:tr')); tr.set('h', str(E(row_h)))
            proto = cells[0 if ri == 0 else len(cells) - 1 if ri in hl else 1]
            for ci, v in enumerate(row):
                tc = copy.deepcopy(proto[0 if ci < left else 1])
                tc.find('.//' + qn('a:t')).text = v
                for e in tc.iter(qn('a:rPr'), qn('a:endParaRPr')): e.set('sz', str(int(size * 100)))
                tr.append(tc)
        self._add(g)
