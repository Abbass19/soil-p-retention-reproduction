"""Extended deck: the team's six slides plus our reproduction slides, inserted after slide 5.
Every number comes from results/*.csv. The team's file is only read."""
import copy, csv, glob, os, subprocess, sys
sys.path.insert(0, 'code')
from pptx import Presentation
from pptx.oxml.ns import qn
from deck_helpers import Deck, para

SRC = glob.glob('Papers/*.pptx')[0]
OUT = 'presentation/Soil_Phosphorus_Retention_Presentation_Extended.pptx'
os.makedirs('presentation', exist_ok=True)
rd = lambda f: list(csv.DictReader(open(f'results/{f}.csv', encoding='utf-8')))
tab = {r['model']: r for r in rd('comparison_table')}
gap = {r['model']: r for r in rd('gap_effects')}
top5 = {r['model']: r for r in rd('top5_experiment')}
vs = {(r['reference'], r['model']): r for r in rd('new_models_vs_qrf')}
seed = {r['metric']: r for r in rd('qrf_seed_summary')}
agree = {r['measure']: r for r in rd('importance_agreement')}
imp = rd('importance')
loco = rd('leave_one_continent_out')
F = lambda v, n: f'{float(v):.{n}f}'
S = lambda v, n: f'{float(v):+.{n}f}'.replace('-', '\u2212')          # signed change
PM = lambda r, k, n: f"{F(r[k + '_mean'], n)} \u00b1 {F(r[k + '_sd'], n)}"
QRF = 'QRF (script settings)'; q = tab[QRF]
R2 = 'R\u00b2'
prs = Presentation(SRC); D = Deck(prs)

# ---- 6 divider: copy of the title slide
t = prs.slides[0]
s = prs.slides.add_slide(t.slide_layout)
for sh in list(s.shapes): sh._element.getparent().remove(sh._element)
rid = {r.rId: s.part.relate_to(r._target, r.reltype) for r in t.part.rels.values() if r.reltype.endswith('/image')}
for sh in t.shapes:
    el = copy.deepcopy(sh._element)
    for b in el.iter(qn('a:blip')): b.set(qn('r:embed'), rid[b.get(qn('r:embed'))])
    s.shapes._spTree.append(el)
new = {4: ['Part 2: Our reproduction'],
       5: ['We reran the published code and data, checked the settings, and added new models on the same splits']}
for sh in list(s.shapes):
    if sh.shape_id in new:
        ps = sh.text_frame.paragraphs
        ps[0].runs[0].text = new[sh.shape_id][0]
        for p in ps[1:]: p._p.getparent().remove(p._p)
        if sh.shape_id == 4: ps[0].runs[0].font.size = 508000   # 40 pt
    elif sh.shape_id in (6, 7, 8):
        sh._element.getparent().remove(sh._element)
s.notes_slide.notes_text_frame.text = ('1. So far we presented what the paper reports.\n2. Now we show what happened when we ran the authors\u2019 '
                                       'code ourselves, where our numbers agree, and where they do not.')

# ---- 7 setup
D.new('The published data were enough to rebuild the experiment',
      'our reproduction, results/software_versions.csv, results/comparison_table.csv, CHANGES.md; Figshare 28612607.',
      ['We worked in a GitHub Codespace, so anyone on the team gets the same machine and the same package versions.',
       'The script needs two input files that were not published. We rebuilt the first one from a sheet in the authors\u2019 Excel file, and it matches the published results file on every column.',
       'The second is the global grid, so we did not redo the maps.',
       'Every model is trained and tested on the same ten splits, so differences between models are not caused by a lucky split.'])
ver = {r['package']: r['version'] for r in rd('software_versions')}
D.head(.5, 1.2, 6, 'Environment')
D.table(.5, 1.6, [2.3, 3.7], [['Item', 'Used'], ['Machine', 'GitHub Codespace, 2 CPU cores'], ['R', ver['R']],
        ['Paper\u2019s models', f"quantregForest {ver['quantregForest']}, randomForest {ver['randomForest']}"],
        ['', f"rpart {ver['rpart']}, earth {ver['earth']}, gbm {ver['gbm']}"],
        ['Splits', f"rsample {ver['rsample']}"], ['Versions', 'locked with renv']], .36, 13, left=2)
D.head(.5, 4.45, 6, 'Evaluation')
D.bullets(.5, 4.85, 6, 1.9, ['10 random splits (seeds 1\u201310), 70% training, 30% testing', 'Split keeps the share of each continent, as in the script',
          'Same 10 splits for every model', 'Results shown as mean \u00b1 standard deviation (SD)'])
D.head(6.95, 1.2, 5.88, 'Files')
D.table(6.95, 1.6, [3.1, 2.78], [['File', 'Status'], ['PRet_For_Paper.R', 'Published, used'], ['Pretention_data_Residuals.csv', 'Published, used (5,730 rows)'],
        ['Final_Data_Fits.xlsx', 'Published, used'], ['PRet_Original_data.csv', 'Missing, rebuilt'], ['Global10k2Points.csv', 'Missing, maps not redone']], .42, 13, hl=(4, 5), left=2)
D.note_card(6.95, 4.45, 5.88, 1.15, [('Rebuilt input: ', 'accent2'), 'one sheet of Final_Data_Fits.xlsx holds the same data. All 5,730 rows match the published CSV on every column used.'])
D.note_card(6.95, 5.75, 5.88, 1.0, [('Not redone: ', 'accent2'), 'global maps and P20/P80, because the prediction grid is not published.'])

exec(open('code/deck_slides.py', encoding='utf-8').read())

# ---- old slide 6 becomes the last slide
ids = prs.slides._sldIdLst; six = list(ids)[5]; ids.remove(six); ids.append(six)
last = prs.slides[len(prs.slides) - 1]
for i, sl in enumerate(prs.slides, 1):
    for fld in sl._element.iter(qn('a:fld')):
        if fld.get('type') == 'slidenum': fld.find(qn('a:t')).text = str(i)
finish(prs, last)
prs.save(OUT)
subprocess.run(['soffice', '--headless', '--convert-to', 'pdf', '--outdir', 'presentation', OUT], check=True, stdout=subprocess.DEVNULL)
print(OUT, len(prs.slides), 'slides')
