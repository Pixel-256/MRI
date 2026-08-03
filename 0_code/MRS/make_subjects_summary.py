#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
make_subjects_summary.py - 可复现地生成 MRS 全被试汇总表 (xlsx)

数据源（Osprey 输出，位于 results 根目录）:
  <results_root>/<subj>/<series>/results/
    QuantifyResults/diff1_tCr_Voxel_1_Basis_1.tsv        -> GABA/Glu/Gln/Glx/GSH (差异谱)
    QuantifyResults/A_tCr_Voxel_1_Basis_1.tsv            -> NAA / tCr (和谱)
    QuantifyResults/diff1_rawWaterScaled_Voxel_1_Basis_1.tsv -> GABA/Glu/Glx/NAA (水参考标定)
    QM_processed_spectra.tsv                             -> Cr_SNR/Cr_FWHM/WaterFWHM/relResA/relResDiff1

脑区映射: 从旧汇总表 (legacy_summary) 提取 (Subject, Series) -> BrainRegion，
人工确认过；新序列自动标记"待映射"并输出 mapping_review.csv。

Quality 五级分级规则（可配置；从旧表 v2 反推校准，97% 一致）:
  X   : GABA==0(精确) 或 CrSNR<5
  AAA : CrSNR>=20 且 CrFWHM<=8
  AA  : CrSNR>=10 且 CrFWHM<=10
  A   : 5<=CrSNR<10 且 CrFWHM<13
  B   : 其余达标
（已知例外 3 条，旧表含手工因素无法从指标复现:
  31518/8 指标全优但旧表 B；31579/14 relResA=2.04 旧表 X；35218/12 定量缺失旧表 X）

E:I 定义: 主列 E:I(Glx/GABA) 与旧表一致；另附 Glu/GABA。

用法: python make_subjects_summary.py [--out OUT.xlsx] [--results-root DIR] [--legacy FILE]
"""
import argparse, csv, json, os, sys, glob

import openpyxl

CONFIG = {
    'results_root': r'D:\MRI\results_MRS',
    'legacy_summary': r'D:\MRI\result\MRS\MRS_all_subjects_summary_v4.xlsx',
    'out': r'D:\MRI\result\MRS\MRS_all_subjects_summary_v3.xlsx',
    'out_mapping_review': r'D:\MRI\result\MRS\mapping_review.csv',
    'out_qc_diff': r'D:\MRI\result\MRS\quality_diff_v2_v3.csv',
    'mapping_extra': r'D:\MRI\result\MRS\mapping_extra.xlsx',   # 补充映射（MDD/BD 组等）
    # Quality 五级规则（反推自旧表 v2；X 为硬性排除，先判定）
    'quality_rules': {
        'AAA': {'min_snr': 20, 'max_fwhm': 8.0},
        'AA':  {'min_snr': 10, 'max_fwhm': 10.0},
        'A':   {'min_snr': 5, 'max_fwhm': 13.0, 'max_snr_a': 10.0},  # A 档限 SNR<10
    },
    'hard_fail': {'min_snr': 5, 'gaba_zero': True},
}

# 表头（与 v2 一致 + Glu/GABA 附加列）
HEADER = ['Subject', 'Series', 'BrainRegion',
          'GABA (tCr)', 'Glu (tCr)', 'Gln (tCr)', 'Glx (tCr)', 'NAA (tCr)', 'tCr (a.u.)', 'GSH (tCr)',
          'E:I (Glx/GABA)', 'Glu/GABA',
          'GABA_WS', 'Glu_WS', 'Glx_WS', 'NAA_WS',
          'CrSNR', 'CrFWHM (Hz)', 'WaterFWHM (Hz)', 'relResA', 'relResDiff1', 'Quality']


def read_tsv(path):
    """读 Osprey 输出 TSV，返回 (表头列表, 首行值 dict)"""
    with open(path, encoding='utf-8-sig') as f:
        rd = csv.reader(f, delimiter='\t')
        rows = list(rd)
    if not rows:
        return [], {}
    hdr = [h.strip() for h in rows[0]]
    vals = {}
    if len(rows) > 1:
        for h, v in zip(hdr, rows[1]):
            try:
                vals[h] = float(v)
            except (ValueError, TypeError):
                vals[h] = 0.0
    return hdr, vals


def read_qm(path):
    """读 QM_processed_spectra.tsv，返回首行 dict"""
    hdr, vals = read_tsv(path)
    return vals


def quality_grade(snr, fwhm, water_fwhm, relres_a, relres_d, gaba, rules, hard):
    """按规则字典给质量等级（从旧表 v2 反推校准）"""
    gaba_zero = hard.get('gaba_zero', False) and gaba is not None and abs(gaba) < 1e-6
    if gaba_zero or snr < hard['min_snr']:
        return 'X'
    if snr >= rules['AAA']['min_snr'] and fwhm <= rules['AAA']['max_fwhm']:
        return 'AAA'
    if snr >= rules['AA']['min_snr'] and fwhm <= rules['AA']['max_fwhm']:
        return 'AA'
    rA = rules['A']
    if rA['min_snr'] <= snr < rA.get('max_snr_a', 1e9) and fwhm < rA['max_fwhm']:
        return 'A'
    return 'B'


def load_mapping(legacy_path):
    """从旧汇总表提取 (subj, series) -> BrainRegion"""
    wb = openpyxl.load_workbook(legacy_path, data_only=True)
    ws = wb['MRS Results']
    hdr = [c.value for c in ws[1]]
    # 列名宽容匹配（原始表头可能是 'Brain Region' 等带空格形式）
    norm = lambda s: ''.join(str(s or '').split()).lower()
    hdr_n = [norm(h) for h in hdr]
    def find_col(*names):
        for n in names:
            nn = norm(n)
            if nn in hdr_n:
                return hdr_n.index(nn)
        raise KeyError(f'缺少列: {names}')
    ci = {'Subject': find_col('Subject'), 'Series': find_col('Series'),
          'BrainRegion': find_col('BrainRegion', 'Brain Region', 'Brain_Region')}
    mapping = {}
    for row in ws.iter_rows(min_row=2, values_only=True):
        if row[0] is None:
            continue
        subj = str(row[ci['Subject']]).strip()
        ser = str(row[ci['Series']]).strip()
        reg = row[ci['BrainRegion']]
        reg = str(reg).strip() if reg is not None else ''
        mapping[(subj, ser)] = reg
    return mapping


def collect_series(results_root):
    """扫描 results_root/<subj>/<series>/results，收集每个序列的指标"""
    series = []
    if not os.path.isdir(results_root):
        print(f'[错误] results 根目录不存在: {results_root}')
        sys.exit(1)
    for subj in sorted(os.listdir(results_root)):
        sp = os.path.join(results_root, subj)
        if not os.path.isdir(sp):
            continue
        for ser in sorted(os.listdir(sp)):
            rp = os.path.join(sp, ser, 'results')
            if not os.path.isdir(rp):
                continue
            series.append((subj, ser, rp))
    return series


def build_row(subj, ser, rp, region, cfg):
    """单个序列 -> 汇总行 dict"""
    qd = os.path.join(rp, 'QuantifyResults')
    tsv = glob.glob(os.path.join(qd, 'diff1_tCr_*.tsv'))
    tsvA = glob.glob(os.path.join(qd, 'A_tCr_*.tsv'))
    tsvW = glob.glob(os.path.join(qd, 'diff1_rawWaterScaled_*.tsv'))
    qm_path = os.path.join(rp, 'QM_processed_spectra.tsv')
    if not (tsv and tsvA and os.path.exists(qm_path)):
        return None
    _, d1 = read_tsv(tsv[0])
    _, a = read_tsv(tsvA[0])
    _, w = read_tsv(tsvW[0]) if tsvW else (None, {})
    qm = read_qm(qm_path)

    gaba = d1.get('GABA', 0.0)
    glu = d1.get('Glu', 0.0)
    gln = d1.get('Gln', 0.0)
    glx = d1.get('Glx', 0.0)
    gsh = d1.get('GSH', 0.0)
    naa = a.get('NAA', 0.0)
    tcr = a.get('tCr', 0.0)
    snr = qm.get('Cr_SNR', 0.0)
    fwhm = qm.get('Cr_FWHM', 0.0)
    wfwhm = qm.get('water_FWHM', 0.0) or qm.get('WaterFWHM', 0.0) or qm.get('Water_FWHM', 0.0)
    rel_a = qm.get('relResA', 0.0)
    rel_d = qm.get('relResDiff1', 0.0) or qm.get('relResdiff1', 0.0)

    ei_glx = glx / gaba if gaba > 0 else float('nan')
    ei_glu = glu / gaba if gaba > 0 else float('nan')
    q = quality_grade(snr, fwhm, wfwhm, rel_a, rel_d, gaba, cfg['quality_rules'], cfg['hard_fail'])
    return {
        'Subject': subj, 'Series': ser, 'BrainRegion': region,
        'GABA (tCr)': gaba, 'Glu (tCr)': glu, 'Gln (tCr)': gln, 'Glx (tCr)': glx,
        'NAA (tCr)': naa, 'tCr (a.u.)': tcr, 'GSH (tCr)': gsh,
        'E:I (Glx/GABA)': ei_glx, 'Glu/GABA': ei_glu,
        'GABA_WS': w.get('GABA', 0.0), 'Glu_WS': w.get('Glu', 0.0),
        'Glx_WS': w.get('Glx', 0.0), 'NAA_WS': w.get('NAA', 0.0),
        'CrSNR': snr, 'CrFWHM (Hz)': fwhm, 'WaterFWHM (Hz)': wfwhm,
        'relResA': rel_a, 'relResDiff1': rel_d, 'Quality': q,
    }


def fmt(v):
    if v is None or (isinstance(v, float) and v != v):  # NaN
        return ''
    if isinstance(v, float):
        return round(v, 6)
    return v


def main():
    ap = argparse.ArgumentParser(description='MRS 全被试汇总表生成（可复现）')
    ap.add_argument('--results-root', default=CONFIG['results_root'])
    ap.add_argument('--legacy', default=CONFIG['legacy_summary'])
    ap.add_argument('--out', default=CONFIG['out'])
    ap.add_argument('--mapping-review', default=CONFIG['out_mapping_review'])
    ap.add_argument('--qc-diff', default=CONFIG['out_qc_diff'])
    args = ap.parse_args()

    print('=' * 60)
    print(' MRS 汇总表生成')
    print(f' results root : {args.results_root}')
    print(f' 映射源(旧表) : {args.legacy}')
    print(f' 输出         : {args.out}')
    print('=' * 60)

    mapping = load_mapping(args.legacy)
    if os.path.exists(CONFIG['mapping_extra']):
        extra = load_mapping(CONFIG['mapping_extra'])
        mapping.update(extra)
        print(f'[1] 映射表: {len(mapping)} 条 (基础 {len(mapping)-len(extra)} + 补充 {len(extra)})')
    else:
        print(f'[1] 映射表: {len(mapping)} 条 (Subject,Series)->BrainRegion')

    series = collect_series(args.results_root)
    print(f'[2] 扫描 results: {len(series)} 个序列')

    rows = []
    unmapped = []
    missing = []
    for subj, ser, rp in series:
        region = mapping.get((subj, ser), '待映射')
        if region == '待映射':
            unmapped.append((subj, ser))
        row = build_row(subj, ser, rp, region, CONFIG)
        if row is None:
            missing.append(f'{subj}/{ser}')
            continue
        rows.append(row)
    print(f'[3] 有效序列: {len(rows)}  缺文件: {len(missing)}  待映射: {len(unmapped)}')
    for m in missing:
        print(f'    [缺] {m}')

    # 排序: 按 Subject 数字、Series 数字
    rows.sort(key=lambda r: (int(r['Subject']) if r['Subject'].isdigit() else 1e18,
                             int(r['Series']) if r['Series'].isdigit() else 1e18))

    # 写 xlsx（含颜色标注：E:I 与 Quality 列，规则与 v2 表一致）
    from openpyxl.styles import PatternFill
    FILL_RED = PatternFill('solid', fgColor='FFC7CE')   # 异常
    FILL_YEL = PatternFill('solid', fgColor='FFEB9C')   # 偏低/边缘
    FILL_GRN = PatternFill('solid', fgColor='C6EFCE')   # 良好
    ei_idx = HEADER.index('E:I (Glx/GABA)') + 1
    q_idx = HEADER.index('Quality') + 1
    wb = openpyxl.Workbook()
    ws = wb.active
    ws.title = 'MRS Results'
    ws.append(HEADER)
    for r in rows:
        ws.append([fmt(r[h]) for h in HEADER])
        ri = ws.max_row
        ei = r['E:I (Glx/GABA)']
        if ei is not None and not (isinstance(ei, float) and ei != ei):  # 非 NaN
            if ei >= 6:
                ws.cell(ri, ei_idx).fill = FILL_RED
            elif ei < 2:
                ws.cell(ri, ei_idx).fill = FILL_YEL
        qv = r['Quality']
        if qv in ('AAA', 'AA'):
            ws.cell(ri, q_idx).fill = FILL_GRN
        elif qv in ('A', 'B'):
            ws.cell(ri, q_idx).fill = FILL_YEL
        elif qv == 'X':
            ws.cell(ri, q_idx).fill = FILL_RED
    # 汇总 sheet
    ws2 = wb.create_sheet('Quality Summary')
    from collections import Counter
    cnt = Counter(r['Quality'] for r in rows)
    ws2.append(['Quality', 'N'])
    for g in ('AAA', 'AA', 'A', 'B', 'X'):
        ws2.append([g, cnt.get(g, 0)])
    wb.save(args.out)
    print(f'[4] 已写入: {args.out}  ({len(rows)} 行)')

    # 映射审查表
    with open(args.mapping_review, 'w', newline='', encoding='utf-8-sig') as f:
        w = csv.writer(f)
        w.writerow(['Subject', 'Series', 'BrainRegion'])
        for subj, ser in unmapped:
            w.writerow([subj, ser, '待映射'])
    if unmapped:
        print(f'[5] 待映射序列已输出: {args.mapping_review} ({len(unmapped)} 条)')

    # 与旧表 Quality 对比
    try:
        wb2 = openpyxl.load_workbook(args.legacy, data_only=True)
        ws2 = wb2['MRS Results']
        hdr2 = [c.value for c in ws2[1]]
        qi2 = hdr2.index('Quality')
        old_q = {}
        for row in ws2.iter_rows(min_row=2, values_only=True):
            if row[0] is None:
                continue
            old_q[(str(row[0]).strip(), str(row[1]).strip())] = str(row[qi2]).strip()
        diff = []
        for r in rows:
            key = (r['Subject'], r['Series'])
            oq = old_q.get(key)
            if oq and oq != r['Quality']:
                diff.append((key[0], key[1], oq, r['Quality']))
        with open(args.qc_diff, 'w', newline='', encoding='utf-8-sig') as f:
            w = csv.writer(f)
            w.writerow(['Subject', 'Series', 'OldQuality', 'NewQuality'])
            w.writerows(diff)
        print(f'[6] Quality 与旧表差异: {len(diff)} 条 -> {args.qc_diff}')
        for d in diff[:10]:
            print(f'    {d[0]}/{d[1]}: {d[2]} -> {d[3]}')
    except Exception as e:
        print(f'[6] 旧表对比失败: {e}')

    # 数值一致性抽查（旧表 vs 新表，GABA 列）
    try:
        wb2 = openpyxl.load_workbook(args.legacy, data_only=True)
        ws2 = wb2['MRS Results']
        hdr2 = [c.value for c in ws2[1]]
        gi2 = hdr2.index('GABA (tCr)')
        old_gaba = {}
        for row in ws2.iter_rows(min_row=2, values_only=True):
            if row[0] is None:
                continue
            old_gaba[(str(row[0]).strip(), str(row[1]).strip())] = row[gi2]
        mism = 0
        for r in rows:
            og = old_gaba.get((r['Subject'], r['Series']))
            if og is not None and abs(float(og) - r['GABA (tCr)']) > 1e-9:
                mism += 1
        print(f'[7] GABA 数值与旧表不一致: {mism} 条 (0 即完全复现)')
    except Exception as e:
        print(f'[7] 数值对比失败: {e}')

    print('完成。')


if __name__ == '__main__':
    main()
