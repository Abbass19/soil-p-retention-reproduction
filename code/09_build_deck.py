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
L = {(r['model'], r['continent']): r for r in loco}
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
        else: sh.top = 1920240
    elif sh.shape_id in (6, 7, 8):
        sh._element.getparent().remove(sh._element)
D.notes(s, ['So far we presented what the paper reports.',
            'Now we show what happened when we ran the authors\u2019 code ourselves, where our numbers agree, and where they do not.'])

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

# ---- 8 issues
g = lambda m, k: gap[m]['change_' + k]
chg = lambda m: f"RMSE {S(g(m, 'RMSE'), 2)}, MAE {S(g(m, 'MAE'), 2)}"
N10, X26, VEG, MEAN, CODE, NEWLOC = ('nodesize 10', '26 predictors (no LandUse), mtry 9', 'Rows with NDVI/EVI, with them',
                                     'Mean instead of median', 'Consistent category codes', 'Test rows at new locations only')
t4 = {r['model']: r for r in rd('table4_consistency')}
D.new('Most gaps between the paper and its code matter little',
      'our reproduction, results/gap_effects.csv, results/importance_agreement.csv, results/qrf_seed_summary.csv; PRet_For_Paper.R.',
      ['This table lists what we found when we compared the script with the paper.',
       'The largest avoidable loss of accuracy is one the paper does not mention: text categories such as biome or parent rock are turned into numbers separately in the training and test data, so the same biome can get two different numbers.',
       'Dropping land use, or adding NDVI and EVI, changes almost nothing.',
       'The random split matters more than most of these choices, and the script sets no seed.'])
D.table(.5, 1.2, [2.55, 6.2, 3.58], [['Issue', 'What we found', 'Measured effect on QRF'],
    ['Missing input files', '2 of 2 input files not published; 1 rebuilt', 'Maps could not be redone'],
    ['No random seed', 'Every run gives a different split and forest', f"RMSE from {F(seed['RMSE']['min'],1)} to {F(seed['RMSE']['max'],1)} over 10 seeds"],
    ['Text categories', 'Coded separately in training and test data', f'If fixed: {chg(CODE)}'],
    ['27 vs 26 predictors', 'Script adds land use, which Fig. 3 does not list', f'If dropped: {chg(X26)}'],
    ['NDVI and EVI', 'In the paper, switched off in the script', f'If added: {chg(VEG)}'],
    ['Node size', 'Script uses the default, 5; paper gives no value', f'If 10: {chg(N10)}'],
    ['Median prediction', 'Script predicts the median, not the mean', f'If mean: {chg(MEAN)}'],
    [f'{R2} definition', 'Script uses squared correlation, not 1 \u2212 SSE/SST', f"{F(q['R2_cor_mean'],3)} vs {F(q['R2_sse_mean'],3)}"],
    ['Fig. 3 importance', 'Matches node purity, not permutation as stated', f"Rank agreement {F(agree['node purity']['spearman_with_fig3'],2)} vs {F(agree['permutation (%IncMSE)']['spearman_with_fig3'],2)}"],
    ], .47, 13, hl=(3,), left=3)
D.caption(.5, 6.1, 12.3, 'Effects are average changes over the same 10 splits, in percentage points of P retention; negative = lower error. Rank agreement: Spearman correlation with Fig. 3 (1 = same order).', .45)

# ---- 9 paper vs ours
ORDER = ['CART', 'MARS', 'Gradient boosted trees', QRF]
NAME = {'CART': 'Regression trees (CART)', 'MARS': 'Adaptive splines (MARS)', 'Gradient boosted trees': 'Gradient boosted trees', QRF: 'Quantile Random Forest'}
D.new('We reproduced the QRF result, but not the other three models',
      'our reproduction, results/comparison_table.csv, results/table4_consistency.csv; McDowell et al. (2026), Table 4.',
      ['For QRF, all three paper values are within one standard deviation of our mean.',
       'For the other three models the R-squared is lower than in the paper. The authors\u2019 script contains only QRF and the paper gives no settings, so we used the package defaults.',
       'There is also a hint in Table 4 itself. R-squared and RMSE together tell you how spread out the test values were, and the first three rows imply a different spread from the QRF row.',
       'So these three models may have been tested on different data, but the paper does not say.'])
rows = [['Model', f'{R2} paper', f'{R2} ours', 'RMSE paper', 'RMSE ours', 'MAE paper', 'MAE ours']]
for m in ORDER:
    r = tab[m]; rows.append([NAME[m], F(r['paper_R2'], 2), PM(r, 'R2_cor', 2), F(r['paper_RMSE'], 1), PM(r, 'RMSE', 1), F(r['paper_MAE'], 1), PM(r, 'MAE', 1)])
rf = tab['Random forest']
rows.append(['Random forest', '\u2013', PM(rf, 'R2_cor', 2), '\u2013', PM(rf, 'RMSE', 1), '\u2013', PM(rf, 'MAE', 1)])
D.table(.5, 1.2, [3.03, 1.3, 1.75, 1.4, 1.75, 1.35, 1.75], rows, .36, 13, hl=(4,))
D.picture('results/comparison_figure.png', .5, 3.5, w=7.9, alt='Paper values against our mean and standard deviation for four models; only QRF agrees on all three metrics')
D.caption(.5, 6.62, 7.9, 'Ours: mean \u00b1 SD over 10 splits. RMSE and MAE in percentage points of P retention.', .25)
D.head(8.75, 3.5, 4.08, 'Why the others may differ')
D.bullets(8.75, 3.9, 4.08, 1.6, ['Script contains only QRF; the paper gives no settings, so we used package defaults',
          f"Larger models raise {R2}: CART {F(tab['CART (cp 0.001)']['R2_cor_mean'],2)}, boosted trees {F(tab['Gradient boosted trees (500 trees, depth 6)']['R2_cor_mean'],2)}"])
D.note_card(8.75, 5.45, 4.08, 1.42, [('Table 4 check: ', 'accent2'), f"{R2} and RMSE imply a spread (SD) of about {F(t4['CART']['implied_sd'],0)} for these three, {F(t4[QRF]['implied_sd'],0)} for QRF. They may come from different test data."], 13)

# ---- 10 seeds
D.new(f'The choice of split alone moves {R2} by about ' + F(float(seed['R2_cor']['max']) - float(seed['R2_cor']['min']), 2),
      'our reproduction, results/qrf_by_seed.csv, results/qrf_seed_summary.csv, results/gap_effects.csv; McDowell et al. (2026), Table 4.',
      ['Each dot is the same QRF model on a different random split.', 'The paper reports one split, and its values fall inside our range on all three metrics.',
       'This is why small differences between models should not be read as real unless both were tested on the same splits.'])
D.picture('results/seed_variability.png', .5, 1.2, w=8.2, alt='QRF test R2, RMSE and MAE for each of 10 seeds with the paper value as a dashed line')
D.head(9.05, 1.2, 3.78, 'QRF over 10 splits')
P4 = {'R2_cor': '0.67', 'RMSE': '13.9', 'MAE': '8.8'}
D.table(9.05, 1.6, [.95, .75, 1.04, 1.04], [['', 'Paper', 'Lowest', 'Highest']] + [[n, P4[k], F(seed[k]['min'], d), F(seed[k]['max'], d)] for k, n, d in (('R2_cor', R2, 2), ('RMSE', 'RMSE', 1), ('MAE', 'MAE', 1))], .4, 13)
D.bullets(9.05, 3.4, 3.78, 1.2, ['Paper values lie inside our range on all three metrics', 'The script sets no seed, so the exact published split cannot be recovered'])
D.note_card(.5, 4.75, 12.33, .95, [('Reading the results: ', 'accent2'), f"QRF gives {R2} = {PM(q,'R2_cor',3)}, RMSE = {PM(q,'RMSE',2)} and MAE = {PM(q,'MAE',2)}. Models closer than this spread need a comparison on the same splits."])
D.note_card(.5, 5.85, 12.33, .95, [('Repeated sites: ', 'accent2'), f"some test samples share a location with a training sample. On new locations only, {R2} falls to {F(gap[NEWLOC]['R2_cor_mean'],2)} and RMSE rises to {F(gap[NEWLOC]['RMSE_mean'],1)}."])

# ---- 11 importance
D.new('Our importance ranking matches Fig. 3, and so does the top-5 test', 'our reproduction, results/importance.csv, results/importance_agreement.csv, results/top5_experiment.csv; McDowell et al. (2026), Fig. 3 (values read from the figure).',
      ['On the left is the paper, in the middle our ranking with the measure the script plots, node purity. The five leading predictors are the same.',
       'The paper says it used permutation importance, shown on the right. That gives a different order, so Fig. 3 seems to show node purity instead.',
       'With only the top five predictors R-squared drops by about 0.06, the same drop as in the paper.'])
D.picture('results/importance.png', .5, 1.12, h=5.75, alt='Predictor importance: paper Fig. 3, our node purity ranking and our permutation ranking')
D.head(8.3, 1.2, 4.53, 'Agreement with Fig. 3')
np_, pe = agree['node purity'], agree['permutation (%IncMSE)']
D.table(8.3, 1.6, [2.13, 1.3, 1.1], [['Our measure', 'Rank corr.', 'Top 5'], ['Node purity', F(np_['spearman_with_fig3'], 2), np_['shared_top5'] + ' of 5'],
        ['Permutation', F(pe['spearman_with_fig3'], 2), pe['shared_top5'] + ' of 5']], .38, 13, hl=(1,))
D.note_card(8.3, 2.95, 4.53, .95, ['The paper says permutation, but ', ('Fig. 3 looks like node purity', 'accent2'), ', the default of the script\u2019s plot.'])
D.head(8.3, 4.15, 4.53, f'Top 5 predictors only ({R2})')
a, b = top5['All 27 predictors'], top5["Paper's top 5"]
drop = F(float(a['R2_cor_mean']) - float(b['R2_cor_mean']), 2)
D.table(8.3, 4.55, [2.13, 1.0, 1.4], [['Predictors', 'Paper', 'Ours'], ['All', F(a['paper_R2'], 2), PM(a, 'R2_cor', 2)], ['Top 5', F(b['paper_R2'], 2), PM(b, 'R2_cor', 2)],
        ['Drop', F(float(a['paper_R2']) - float(b['paper_R2']), 2), drop]], .38, 13, hl=(3,))
D.caption(8.3, 6.2, 4.53, 'Top 5: runoff, water holding capacity, bulk density, precipitation, organic carbon. "All" is 26 predictors in the paper, 27 in the script.', .6)

# ---- 12 gaps
D.new('Consistent category codes help more than any predictor change', 'our reproduction, results/gap_effects.csv.',
      ['Each row changes one thing in the script and keeps the same ten splits.', 'Land use, NDVI and EVI make almost no difference, so the 26 or 27 question does not affect the conclusions.',
       f"Using the same number for the same category in training and test lowers the RMSE on {gap[CODE]['seeds_lower_RMSE']} of 10 splits.", 'Predicting the mean improves RMSE slightly but makes the MAE worse, which is expected because the median minimises absolute error.'])
D.picture('results/gap_effects.png', .5, 1.2, w=7.6, alt='Change in RMSE and MAE for each gap, mean and standard deviation over 10 seeds')
D.head(.5, 4.72, 7.6, 'What it means')
D.bullets(.5, 5.1, 7.6, 1.7, [f"Category codes: lower RMSE on {gap[CODE]['seeds_lower_RMSE']} of 10 splits; the script\u2019s coding costs accuracy",
          'Land use, NDVI and EVI: changes are far smaller than the split-to-split SD', 'New locations: harder than the random split suggests, so Table 4 is somewhat optimistic'])
MET = (('R2_cor', 3), ('RMSE', 2), ('MAE', 2)); vals = lambda r: [F(r[k + '_mean'], d) for k, d in MET]
rows = [['QRF version', R2, 'RMSE', 'MAE']]
for m, n in ((gap[CODE]['reference'], 'As in the script'), (CODE, 'Same category codes'), (X26, '26 predictors'), (N10, 'Node size 10'), (MEAN, 'Mean, not median'),
             ('Rows with NDVI/EVI, without them', 'NDVI/EVI rows, without'), (VEG, 'NDVI/EVI rows, with'), (NEWLOC, 'New locations only')):
    rows.append([n] + vals(gap[m]))
D.table(8.4, 1.2, [2.18, .75, .75, .75], rows, .42, 13, hl=(2,))
D.caption(8.4, 5.1, 4.43, 'Mean over 10 splits. NDVI/EVI are compared on the rows where both exist, so they have their own reference row.', .6)

# ---- 13 new models
new = [r for r in tab.values() if r['section'].startswith('B')]
best = [r for r in new if r['model'] != 'QRF tuned'][0]; bn = best['model']          # table is sorted by RMSE
v1, v2 = vs[('QRF script settings', bn)], vs[('QRF consistent codes', bn)]
fl = lambda r, k: float(r[k])
allq, allb = L[('QRF', 'All (pooled)')], L[(bn, 'All (pooled)')]
conts = [c for (m, c) in L if m == 'QRF' and c != 'All (pooled)']
qwin = sum(fl(L[('QRF', c)], 'RMSE') < fl(L[(bn, c)], 'RMSE') for c in conts)
# the wording below is only true if these hold
assert bn == 'XGBoost' and int(v1['seeds_better_RMSE']) == int(v2['seeds_better_RMSE']) == 10
assert fl(best, 'MAE_mean') > fl(q, 'MAE_mean') > fl(gap[CODE], 'MAE_mean')
assert fl(allq, 'RMSE') < fl(allb, 'RMSE') and fl(allq, 'R2_cor') < .5 * fl(gap[CODE], 'R2_cor_mean') and fl(allb, 'R2_cor') < .5 * fl(best, 'R2_cor_mean')
T_NEW = 'XGBoost lowers the RMSE, but QRF keeps the lower MAE'
N_NEW = ['We trained six more models on exactly the same ten splits, and tuned them only inside the training data.',
         'XGBoost has the lowest RMSE and beats QRF on all ten splits, even after we fix the category codes in QRF.',
         'On MAE it is the other way round: QRF is better, because it predicts the median, which suits MAE.',
         'So no new model beats QRF on everything. QRF also gives P20 and P80, which these models do not give as trained here.']
T_LOCO = 'Both models lose more than half their ' + R2 + ' on an unseen continent'
N_LOCO = ['Here we hide one whole continent, train on the other six, and predict the hidden one.',
          f"R-squared for QRF falls from {F(gap[CODE]['R2_cor_mean'],2)} on random splits to {F(allq['R2_cor'],2)}, and the advantage of XGBoost disappears.",
          'Oceania is the hardest, and it also has the fewest samples.',
          'For the maps this means that regions with few or no samples are much less certain than the test scores suggest.']
LOCO_CARD = [('Meaning: ', 'accent2'), f"QRF RMSE is {F(allq['RMSE'],1)} here, against {F(gap[CODE]['RMSE_mean'],1)} on random splits. QRF has the lower RMSE on {qwin} of {len(conts)} continents. Maps are less certain where samples are few."]
D.new(T_NEW, 'our reproduction, results/comparison_table.csv, results/new_models_vs_qrf.csv, results/gap_effects.csv.', N_NEW)
D.picture('results/all_models_figure.png', .5, 1.15, w=7.5, alt='R2, RMSE and MAE of all models, mean and standard deviation over 10 seeds')
rows = [['Model', R2, 'RMSE', 'MAE'], ['QRF, as in the script'] + vals(q), ['QRF, same codes'] + vals(gap[CODE])] + [[r['model']] + vals(r) for r in new]
D.table(8.3, 1.2, [2.28, .75, .75, .75], rows, .38, 13, hl=(3 + new.index(best),))
D.caption(8.3, 4.72, 4.53, 'Mean over the same 10 splits. New models were tuned by 5-fold cross-validation inside the training data only.', .4)
for x, name, v in ((.5, 'QRF as in the script', v1), (6.83, 'QRF with same codes', v2)):
    D.note_card(x, 5.55, 6.0, 1.1, [(f'{bn} vs {name}: ', 'accent2'), f"RMSE {S(v['d_RMSE'],2)} (lower on {v['seeds_better_RMSE']} of 10 splits), MAE {S(v['d_MAE'],2)} (lower on {v['seeds_better_MAE']} of 10)"])

# ---- 14 leave one continent out
D.new(T_LOCO, 'our reproduction, results/leave_one_continent_out.csv, results/gap_effects.csv.', N_LOCO)
D.picture('results/leave_one_continent_out.png', .5, 1.2, w=6.2, alt='RMSE on each left-out continent for QRF and the best new model')
cont = sorted({r['continent'] for r in loco if r['continent'] != 'All (pooled)'}, key=lambda c: -int(L[('QRF', c)]['n']))
sn = {'Random forest (ranger)': 'RF'}.get(bn, bn)
rows = [['Left-out continent', 'Samples', f'QRF {R2}', 'QRF RMSE', f'{sn} {R2}', f'{sn} RMSE']]
for c in cont + ['All (pooled)']:
    rows.append([c, f"{int(L[('QRF', c)]['n']):,}"] + [F(L[(m, c)][k], d) for m in ('QRF', bn) for k, d in (('R2_cor', 2), ('RMSE', 1))])
D.table(7.0, 1.2, [1.63, .87, .75, .83, .9, .85], rows, .36, 13, hl=(8,))
D.note_card(.5, 5.6, 6.2, 1.2, LOCO_CARD)
D.head(7.0, 5.2, 5.83, 'How the test works')
D.bullets(7.0, 5.6, 5.83, 1.2, ['Train on six continents, predict the seventh, repeat for all', 'Harder than the paper\u2019s random split, which tests near known sites', 'One run per continent, so there is no SD'])

# ---- 15 verdict
D.new('The main result holds, but part of the paper cannot be checked', 'our reproduction, results/comparison_table.csv, results/gap_effects.csv, results/importance_agreement.csv, results/top5_experiment.csv.',
      ['The central claims hold: the QRF scores, the leading predictors and the top-5 experiment.', 'The scores of CART, MARS and boosted trees do not match, and without the settings we cannot say why.',
       'We could not check the maps, because the prediction grid is not published.'])
def col(x, title, color, items):
    D.card(x, 1.25, 3.9, 4.9); D.text(x + .2, 1.42, 3.5, .35, [para(title, 18, color, True)])
    D.text(x + .2, 1.98, 3.5, 4.1, [para(t, 16, bullet=True, after=10) for t in items])
col(.5, 'Matched', 'accent1', [f"QRF {R2}, RMSE and MAE: paper within one SD of our mean", 'Same five leading predictors, almost the same full ranking',
    f"Top-5 test: {R2} drops by {drop}, paper 0.06", 'Rebuilt input: same 5,730 samples as the published data', 'QRF has the lowest MAE of the paper\u2019s models'])
col(4.71, 'Did not match', 'accent2', ['CART, MARS and boosted trees: lower ' + R2 + ' than Table 4 at default settings', '27 predictors in the script, 26 in the paper',
    'Fig. 3 looks like node purity, not permutation importance', f"Random forest has no score in the paper; in our runs it beats QRF on RMSE ({F(rf['RMSE_mean'],1)} vs {F(q['RMSE_mean'],1)}), not on MAE"])
col(8.93, 'Could not check', 'accent4', ['Global maps and P20/P80: grid not published', 'The exact published split: no seed', 'Settings of the other models: not given',
    'Effect of the category coding on the maps: the script predicts one continent at a time'])


def finish(prs, last):
    """Old slide 6: conclusion, source and notes now mention our rerun. Slide 5: only the spoken note changes."""
    sh = {x.name: x for x in last.shapes}
    sh['Conclusion'].text_frame.paragraphs[0].runs[1].text = ('soil data + environmental layers + QRF give a regional guide to P retention; '
                                                              'our rerun confirms the QRF scores; maps not checked')
    src = next(x for x in last.placeholders if x.has_text_frame and x.text_frame.text.startswith('Source'))
    r = src.text_frame.paragraphs[0].runs; r[-1].text = r[-1].text.rstrip('.') + '; our reproduction, results/comparison_table.csv.'
    def note(slide, start, text):
        for p in slide.notes_slide.notes_text_frame.paragraphs:
            if p.text.startswith(start):
                p.runs[0].text = text
                for x in p.runs[1:]: x.text = ''
    note(last, '4.', '4. To conclude, soil data plus environmental and satellite layers through QRF give a useful regional guide to phosphorus retention. '
         'Our rerun confirms the QRF scores, but we could not check the maps. Thank you.')
    note(prs.slides[4], '5.', '5. These are the paper\u2019s published results. Next, we show what we found when we reran the authors\u2019 code.')


# ---- old slide 6 becomes the last slide
ids = prs.slides._sldIdLst; six = list(ids)[5]; ids.remove(six); ids.append(six)
last = prs.slides[len(prs.slides) - 1]
for i, sl in enumerate(prs.slides, 1):
    for fld in sl._element.iter(qn('a:fld')):
        if fld.get('type') == 'slidenum': fld.find(qn('a:t')).text = str(i)
    for fld in sl.notes_slide._element.iter(qn('a:fld')):
        if fld.get('type') == 'slidenum': fld.find(qn('a:t')).text = str(i)
finish(prs, last)
prs.save(OUT)
subprocess.run(['soffice', '--headless', '--convert-to', 'pdf', '--outdir', 'presentation', OUT], check=True, stdout=subprocess.DEVNULL)
print(OUT, len(prs.slides), 'slides')
