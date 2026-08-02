# 0_code/MRS — MRS 批处理与汇总脚本

| 文件 | 说明 |
|------|------|
| `b1_batch_process_MRS.m` | **Osprey 批处理**：扫描 `data\MRS\<subj>\<series>\P*.7`，输出到 `results_MRS\<subj>\<series>\results\`（与原始数据分离，原始数据可挪走）；已处理序列自动跳过 |
| `b2_pywu_OspreyProcessing.m` | 原始 pywu 批处理备份（旧路径 `D:\EEG\0_MRI\...` 已失效，仅备份参考） |
| `make_subjects_summary.py` | **汇总表生成**（可复现）：从 `results_MRS` 汇总全部序列的定量/质控指标 → xlsx |
| `move_results_to_outputRoot.ps1` | 一次性迁移脚本（旧 results 从 data/MRS 移到 results_MRS），已执行完毕 |

## make_subjects_summary.py

```bash
python make_subjects_summary.py
# 可选: --results-root DIR --legacy OLD.xlsx --out OUT.xlsx
```

- **数据源**：`results_MRS\<subj>\<series>\results\`（Osprey 输出：QuantifyResults TSV + QM_processed_spectra.tsv）
- **脑区映射**：从旧表 `MRS_all_subjects_summary_v2.xlsx` 提取 (Subject,Series)→BrainRegion（人工确认过）；新序列标"待映射"并输出 `mapping_review.csv`
- **Quality 五级**（从 v2 反推校准，97% 一致）：
  - X：GABA==0（精确）或 CrSNR<5
  - AAA：CrSNR≥20 且 CrFWHM≤8；AA：CrSNR≥10 且 CrFWHM≤10
  - A：5≤CrSNR<10 且 CrFWHM<13；B：其余达标
  - 例外 3 条（旧表手工因素）：31518/8、31579/14、35218/12
- **E:I**：主列 `E:I (Glx/GABA)`（与 v2 一致），附 `Glu/GABA`
- 输出（默认到 `result\MRS\`，分析结果目录）：`MRS_all_subjects_summary_v3.xlsx`（'MRS Results' + 'Quality Summary' 两个 sheet）、`quality_diff_v2_v3.csv`（与旧表 Quality 差异报告）、`mapping_review.csv`
- 质控指标阈值依据：专家共识（水 FWHM<13Hz、单次 SNR≥3、频率漂移<15Hz）+ 项目质量报告阈值
