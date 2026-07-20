# MRS 分析极简流程卡

> 每次分析照着做就行，做完一项打勾 ☐

---

## 一、数据准备

```
☐ 1. 找到被试的 .7 文件位置
     D:\MRI\data\MRS\<SubjID>\<SeriesNum>\P#####.7

☐ 2. 确认有配套 T1 结构像（做组织校正用）
     data/fMRI/<SubjName>/3D_Sag_T1_BRAVO/ 或 3D_oAx_T1_BRAVO/

☐ 3. 确认目录不含中文/特殊字符（MATLAB 可能报错）
```

---

## 二、运行 Osprey 批处理

```
☐ 1. 打开 MATLAB，cd 到 Osprey 目录
     >> cd D:\MRI\Osprey

☐ 2. 编辑被试列表（如没有自动读取）
     修改 pywu_OspreyProcessing.m 中的被试 ID 列表

☐ 3. 运行
     >> pywu_OspreyProcessing
     或直接在脚本中选中代码段 Run


     ┌──── Osprey 内部自动完成 ────┐
     │  OspreyLoad                  │
     │  OspreyProcess               │
     │  OspreyFit                   │
     │  OspreyCoreg (如有 T1)       │
     │  OspreySeg  (如有 T1)        │
     │  OspreyQuantify              │
     │  OspreyOverview → PDF        │
     └──────────────────────────────┘

☐ 4. 检查输出
     data/MRS/<SubjID>/<SeriesNum>/results/
     ├── OspreyOverview_*.pdf   ← 图谱+定量结果
     └── *.json / *.tsv         ← 数值数据
```

---

## 三、质量控制（每份 PDF 必查）

```
☐ CRMVB_GABA  < 20%         → ❌超标的标红，排除
☐ CRMVB_Glx   < 20%
☐ 水峰 FWHM   < 13 Hz
☐ 差谱 3.0 ppm 有明确的 GABA 峰
☐ 残差在零线附近随机分布

全部 ✅ → 数据可用
任一 ❌ → 标记为低质量，不纳入最终分析
```

---

## 四、提取定量值

```
从 PDF 或 .tsv 文件中提取每个被试：

  ┌──────────────────┬──────────────┬──────────────┐
  │ 指标             │ 符号          │ 正常范围     │
  ├──────────────────┼──────────────┼──────────────┤
  │ GABA+/tCr        │ 抑制性标志    │ 0.35 - 0.55  │
  │ Glx/tCr          │ 兴奋性标志    │ 1.0  - 1.4   │
  │ NAA/tCr          │ 神经元健康    │ > 1.5        │
  │ Cho/tCr          │ 细胞膜代谢    │ 0.6  - 0.9   │
  │ E:I = Glx/GABA+  │ 兴奋/抑制比   │ 2.0  - 3.5   │
  └──────────────────┴──────────────┴──────────────┘
```

---

## 五、与 EEG E/I 指标做联合分析

```
  ┌──────────────────────────────────────────────┐
  │ 从同一次实验的 EEG 数据提取                     │
  │  aperiodic exponent（非周期指数）               │
  │  或功率谱斜率                                  │
  └──────────────────────┬───────────────────────┘
                         ↓
  ┌──────────────────────────────────────────────┐
  │ 做相关性分析                                  │
  │                                              │
  │  MRS-E/I (Glx/GABA+) ↔ EEG aperiodic exponent│
  │                                              │
  │  预期结果：负相关（r ≈ -0.3 ~ -0.5）          │
  │  （Cohen Kadosh 2025）                        │
  └──────────────────────────────────────────────┘
```

---

## 六、论文报告三段式

**方法段（一句话）**：
> 使用 MEGA-PRESS 序列（TE 68 ms, TR 2000 ms, 3×3×3 cm³），Osprey 2.4.0 处理，输出 GABA+/tCr 和 Glx/tCr。

**结果段（一句话）**：
> GABA+/tCr 均值为 0.45 ± 0.06，Glx/tCr 为 1.19 ± 0.11，MRS-E/I 为 2.68 ± 0.49。

**讨论段（一句话）**：
> MRS-E/I 与 EEG aperiodic exponent 呈负相关（r = -0.4, p < 0.05），与 Cohen Kadosh (2025) 的发现一致。

---

## 附录：常用 MATLAB 命令

```matlab
% 快速查看一个被试的处理结果
cd D:\MRI\Osprey
OspreyJob('D:\MRI\data\MRS\Subj001\7\OspreyJob_Subj001.m')

% 列出 Osprey 工具箱中的所有模块
help Osprey
```

---

**打印版**：把 1-3 页打印出来放桌上，分析时逐项打勾。
