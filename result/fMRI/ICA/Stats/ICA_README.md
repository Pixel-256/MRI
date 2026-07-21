# Pipeline 4：Group ICA + FNC 分析 — 静息态 fMRI（MDD vs BD 青少年）

> 本分析使用 **GIFT v4.0.6.0** 工具箱对 4 名青少年被试（2 MDD + 2 BD）的静息态 fMRI 数据进行
> 组独立成分分析（Group ICA）与功能网络连接（FNC）分析。输入数据为 DARTEL-MNI 空间
> `resampled_3mm.nii`（59×94×93 体素，590 时间点，3mm 各向同性）。

---

## 一、ICA 原理简介

### 1.1 数据驱动方法

独立成分分析（Independent Component Analysis, ICA）是一种**数据驱动**的多变量分析方法，
与传统的**假设驱动**方法（如种子点功能连接）不同，ICA 不需要先验定义感兴趣区域（ROI），
而是直接从 fMRI 数据中分离出统计独立的时空模式。

### 1.2 空间 ICA 基本假设

fMRI 的 ICA 通常采用**空间 ICA**（Spatial ICA），其核心假设为：

- 观测到的 BOLD 信号是多个**空间上独立**的脑网络的线性混合
- 每个成分对应一个**空间图**（Z-map）和一个**时间序列**
- 数学上，ICA 寻找解混矩阵 **W**，使得 `U = W · X` 中各分量的空间分布尽可能独立

### 1.3 与其它方法的对比

| 方法                   | 类型   | 特点               | 局限               |
| -------------------- | ---- | ---------------- | ---------------- |
| **种子点 FC**           | 假设驱动 | 简单直观，结果易解释       | 依赖种子点选择，可能遗漏未知网络 |
| **ICA**              | 数据驱动 | 无需先验，可分离噪声/伪影    | 成分数需主观选择，成分识别需经验 |
| **图论（Graph Theory）** | 网络拓扑 | 量化全局/局部效率、模块化等指标 | 需要先定义节点/边，对阈值敏感  |

ICA 特别适用于**静息态 fMRI**，因为静息态下大脑自发的功能连接模式正是由多个独立网络
（如默认模式网络 DMN、突显网络 SN、中央执行网络 CEN）组成的。

---

## 二、GIFT 分析方法

### 2.1 数据预处理

在进入 GIFT 之前，数据已完成 SPM12 标准预处理（时间层校正、头动校正、DARTEL 分割与
归一化、平滑），并重采样至 3mm 各向同性 MNI 空间。

GIFT 工具箱对输入数据进行了**强度归一化**（intensity normalization, `preproc_type=3`），
使各被试/体素的均值与方差一致，减少个体间全局强度差异对 ICA 的影响。

### 2.2 降维（两步 PCA）

为避免对全脑 59×94×93 ≈ 515,778 体素直接进行 ICA（计算不可行），采用两步 PCA 降维：

| 步骤              | 降维范围   | 输入维度       | 输出维度   | 目的             |
| --------------- | ------ | ---------- | ------ | -------------- |
| **第一步**（个体 PCA） | 每个被试单独 | 590 时间点    | 45 主成分 | 去除噪声，保留个体内主要变异 |
| **第二步**（组 PCA）  | 所有被试拼接 | 45×4 = 180 | 30 主成分 | 提取群体共享的低维子空间   |

降维后数据从 **590 × 515,778** 压缩至 **30 × 57191**（脑掩膜内体素数），
在保留 >50% 方差的同时大幅降低计算负担。

### 2.3 ICA 算法

- **算法**：Infomax（Logistic ICA）
- **扩展模式**：`extended=0`（假设源信号为**亚高斯** sub-Gaussian 分布，适合 fMRI）
- **收敛标准**：权重变化 `wchange < 1e-6`
- **实际迭代**：73 次迭代后收敛

Infomax 通过最大化输出熵（等价于最小化互信息）来分离独立成分，是 fMRI 领域
**最广泛验证**的 ICA 算法。

### 2.4 反重构

使用 **GICA（Group ICA）** 反重构方法（`backReconType=4`）：

1. 组空间成分 → 各被试的个体空间图（通过组混合矩阵的伪逆）
2. 个体时间序列恢复到原始 590 个时间点
3. 空间图转换为 **Z-score**（均值 0，标准差 1），便于跨成分比较

### 2.5 参数汇总

| 参数     | 值                          | 说明                   |
| ------ | -------------------------- | -------------------- |
| 成分数    | 30                         | 标准 fMRI ICA 设置       |
| 降维方法   | 两步 PCA                     | 个体 590→45，组 45×4→30  |
| ICA 算法 | Infomax                    | `extended=0`         |
| 反重构    | GICA (type 4)              | 输出 Z-map             |
| 迭代次数   | 73                         | 收敛时 `wchange < 1e-6` |
| 归一化    | intensity (preproc_type=3) | 全局强度归一化              |

---

## 三、FNC 功能网络连接

### 3.1 时间序列提取

各成分的时间序列来自 GIFT 反重构后的个体时间过程（time courses），每个被试每个成分
包含 590 个时间点的 BOLD 信号。

### 3.2 连接矩阵计算

1. 对每对成分的时间序列计算 **Pearson 相关系数**
2. 应用 **Fisher Z 变换**（反正切双曲函数，`atanh(r)`），使相关系数近似正态分布
3. 得到 **30×30 的 FNC 矩阵**（对角线为 1，对称）

### 3.3 组间比较

| 步骤         | 方法                     | 说明                                     |
| ---------- | ---------------------- | -------------------------------------- |
| **组均值**    | 组内 Z 值平均               | MDD 组（n=2）和 BD 组（n=2）分别计算              |
| **差异**     | MDD − BD               | 正值 = MDD > BD，负值 = MDD < BD            |
| **效应量**    | Cohen's d              | `d = (mean_MDD − mean_BD) / pooled_SD` |
| **统计检验**   | 双样本 t 检验               | 非配对，方差不齐                               |
| **多重比较校正** | max-stat FWE（5000 次置换） | 取每次置换的最大                               |

### 3.4 置换检验流程

```
5000 次迭代:
  1. 随机打乱组标签（2 MDD + 2 BD）
  2. 对所有 435 个唯一成分对 {i,j} 计算 |t|
  3. 记录最大 |t| 作为零分布的一个样本
  4. 观察 t 值超过 95% 零分布分位数 → p_FWE < 0.05
```

### 3.5 注意事项

- 仅 4 名被试（每组 2 人），最大可能置换数仅为 C(4,2) = 6 种
- **p_FWE 校正后无显著连接**是预期的正常结果
- Cohen's d 效应量在此样本量下比 p 值更具参考价值

---

## 四、成分识别

本研究的成分识别采用**自动化初步分类**，结合两个定量指标：

### 4.1 低频功率比

| 指标        | 公式                            | 含义             |
| --------- | ----------------------------- | -------------- |
| 低频功率      | 0.01–0.08 Hz 频带功率             | BOLD 信号的低频振荡   |
| 总功率       | 0.01–0.25 Hz 频带功率             | BOLD 信号的完整可用频带 |
| **低频功率比** | `P(0.01–0.08) / P(0.01–0.25)` | 低频占整体信号的比例     |

- **DMN / 神经网络成分**通常具有较高的低频功率比（>0.40）
- **噪声 / 生理伪影成分**的低频功率比明显偏低
- 本数据中 IC15（0.4708）、IC26（0.4731）、IC29（0.4717）具有最高的低频功率比，
  被自动识别为 DMN 候选

### 4.2 DMN 模板空间相关

- 使用 GIFT 自带的 `rDMN_ICA_REST_3x3x3.nii` 模板
- 将模板重采样至成分空间（59×94×93），计算每个成分 Z-map 与模板的空间 Pearson 相关
- 本数据中 DMN 模板相关值普遍较低（|r| < 0.01），可能与以下因素有关：
  - 模板来自 REST 数据集（成人），与青少年数据存在差异
  - 仅 4 名被试，组 ICA 估计的稳定性有限
  - 分辨率和预处理流程不同

### 4.3 综合评分

```
DMN_score = |DMN_corr| + 0.3 × LF_ratio
```

将两个指标加权合并。Top 5 DMN 候选：

| 排名  | 成分   | DMN 相关  | 低频功率比  | 综合得分   | 标记       |
| --- | ---- | ------- | ------ | ------ | -------- |
| 1   | IC26 | −0.0009 | 0.4731 | 0.1428 | IC26_DMN |
| 2   | IC29 | −0.0052 | 0.4717 | 0.1467 | IC29_DMN |
| 3   | IC15 | 0.0040  | 0.4708 | 0.1453 | IC15_DMN |
| 4   | IC28 | −0.0001 | 0.4487 | 0.1346 | —        |
| 5   | IC25 | −0.0031 | 0.4366 | 0.1341 | —        |

### 4.4 未来改进

| 方法               | 描述                  | 预期效果                                         |
| ---------------- | ------------------- | -------------------------------------------- |
| **目视判读**         | 基于空间模式人工识别          | DMN（PCC/mPFC）、SN（insula/dACC）、CEN（DLPFC/PPC） |
| **Neuromark 模板** | 使用 NeuroMark 自动成分标签 | 可自动标注 53 个 ICA 成分对应网络                        |
| **多模板投票**        | 结合 DMN/SN/CEN 多个模板  | 提高成分识别准确率                                    |

---

## 五、各图表解读

### 5.1 FNC 热图

**文件**：`FNC_heatmap_MDD.png`、`FNC_heatmap_BD.png`、`FNC_heatmap_Diff.png`

- **格式**：30×30 矩阵热图，红蓝双色（红色 = 正连接，蓝色 = 负连接）
- **色轴**：[-1, 1] 对称（Fisher Z 值）
- **MDD / BD 面板**：组内平均 FNC 矩阵
- **Diff 面板**：MDD − BD 差异矩阵
- **对角白色点**：表示对角线成分自身连接（未参与比较）

**解读要点**：

- MDD 和 BD 组的热图整体模式相似（静息态固有的功能连接架构）
- Diff 热图中蓝色区域 = BD 连接更强，红色区域 = MDD 连接更强
- 差异的绝对值通常较小（<0.3 Fisher Z）

### 5.2 FNC 差异柱状图

**文件**：`FNC_diff_bar.png`

- **内容**：Top 20 成分对连接差异（按 |MDD−BD| 降序排列）
- **蓝色柱**：MDD > BD（正值）
- **红色柱**：MDD < BD（负值）
- **星号**：标注 `p_FWE < 0.05` 的显著连接

**解读要点**：

- 在 4 被试条件下，星号几乎不可能出现（最大 6 种置换组合）
- 柱状图显示的是**效应量排序而非统计显著性排序**
- 柱高反映组间差异大小，可用于生成后续研究的假设

### 5.3 成分空间图

**文件**：`ICA_comp_<ICxx>_axial.png`

- **内容**：每个成分的 Z-map 在轴位（axial）切片上的投影
- **红蓝双色**：暖色（红/黄）= 正 Z 值（该成分特有激活），冷色（蓝）= 负 Z 值
- **切片范围**：8 个轴位切片，覆盖全脑（从底部到顶部）
- **标题**：成分名 + 低频功率比

**当前生成的成分图**：

| 文件                            | 成分   | 低频功率比  | 自动标记 |
| ----------------------------- | ---- | ------ | ---- |
| `ICA_comp_IC26_DMN_axial.png` | IC26 | 0.4731 | DMN  |
| `ICA_comp_IC29_DMN_axial.png` | IC29 | 0.4717 | DMN  |
| `ICA_comp_IC15_DMN_axial.png` | IC15 | 0.4708 | DMN  |
| `ICA_comp_IC28_axial.png`     | IC28 | 0.4487 | —    |
| `ICA_comp_IC25_axial.png`     | IC25 | 0.4366 | —    |
| `ICA_comp_IC01_axial.png`     | IC01 | 0.4336 | —    |

### 5.4 成分频谱图

**文件**：`ICA_comp_<ICxx>_spectrum.png`

- **内容**：成分时间序列的归一化功率谱密度（0–0.25 Hz）
- **蓝色虚线**：标记 0.01 Hz 和 0.08 Hz 边界（低频带范围）
- **标题**：低频功率比百分比

**解读要点**：

- DMN 类成分在 0.01–0.08 Hz 频带功率集中（谱峰在此区间）
- 噪声成分可能在更高频段也有明显功率
- 低频功率比 > 40% 通常认为是信号成分

### 5.5 FNC 排序热图

**文件**：`FNC_sorted_heatmap.png`

- **内容**：按低频功率比降序排列成分后的 FNC 差异热图
- **色轴**：[-0.5, 0.5]（较窄范围以突出差异模式）
- **排序**：左上 = 低频最高（最像 DMN），右下 = 低频最低（最像噪声）

**解读要点**：

- 排序后便于观察网络模块结构（DMN 成分往往彼此聚在一起）
- 如果同类网络成分的 FNC 连接模式类似，会在对角附近形成方块结构

---

## 六、参数选择说明

| 参数                   | 选择值                  | 选择依据                                            |
| -------------------- | -------------------- | ----------------------------------------------- |
| **成分数 = 30**         | 30                   | fMRI ICA 的标准设置；足够覆盖 DMN/SN/CEN 等核心网络，同时控制成分重叠风险 |
| **Infomax 算法**       | Infomax (extended=0) | fMRI 领域最广泛验证的 ICA 算法；对亚高斯 fMRI 信号假设合理           |
| **两步 PCA**           | 个体 590→45, 组 180→30  | 节省内存；保留 >50% 方差；45 个个体 PC 确保组 ICA 稳定            |
| **5000 次置换**         | 5000                 | 标准 FWE 校正的建议置换次数；平衡计算时间与精度                      |
| **max-stat FWE**     | 取全局最大                |                                                 |
| **Fisher Z 变换**      | atanh(r)             | 使相关系数接近正态分布，满足 t 检验假设                           |
| **低频带 0.01–0.08 Hz** | 标准静息态频带              | 符合 fMRI 信号频段特征，排除呼吸/心跳等高频噪声                     |

---

## 七、当前限制

### 7.1 样本量

- **仅 4 名被试**（2 MDD + 2 BD），这是本分析最大的限制
- 统计效力极低，无法检测到真实的组间差异
- 最大可能置换数仅 6 种，p_FWE 校正实际上无法达到显著性

### 7.2 统计检验

- p_FWE 校正后**无显著 FNC 连接**（所有 p_FWE ≈ 1.0），原因如上
- Cohen's d 效应量在此更具参考价值（但需注意小样本估计偏差）

### 7.3 成分识别

- 自动化识别基于低频功率比和 DMN 模板相关，两者均存在局限
- DMN 模板相关值偏低，可能因模板与数据不匹配
- 精确的成分识别需要：**目视判读** + Neuromark 或 FIND 模板匹配

### 7.4 总体建议

> **本分析结果应视为方法学演示和探索性分析，不宜用于发表级的组间推论。**
> 增加样本量（建议每组 ≥ 20）后可获得稳定的 ICA 分解和有意义的组间差异。

---

## 八、文件清单

### 8.1 图文件（`result/fMRI/ICA/Figures/`）

| 文件                               | 类型  | 说明                         |
| -------------------------------- | --- | -------------------------- |
| `FNC_heatmap_MDD.png`            | 热图  | MDD 组平均 FNC 矩阵（Fisher Z）   |
| `FNC_heatmap_BD.png`             | 热图  | BD 组平均 FNC 矩阵（Fisher Z）    |
| `FNC_heatmap_Diff.png`           | 热图  | MDD − BD 差异 FNC 矩阵         |
| `FNC_diff_bar.png`               | 柱状图 | Top 20 连接差异（按              |
| `FNC_sorted_heatmap.png`         | 热图  | 按低频功率排序的 FNC 差异矩阵          |
| `ICA_comp_IC01_axial.png`        | 空间图 | IC01 轴位切片（LF=43.36%）       |
| `ICA_comp_IC15_DMN_axial.png`    | 空间图 | IC15 DMN 候选轴位切片（LF=47.08%） |
| `ICA_comp_IC25_axial.png`        | 空间图 | IC25 轴位切片（LF=43.66%）       |
| `ICA_comp_IC26_DMN_axial.png`    | 空间图 | IC26 DMN 候选轴位切片（LF=47.31%） |
| `ICA_comp_IC28_axial.png`        | 空间图 | IC28 轴位切片（LF=44.87%）       |
| `ICA_comp_IC29_DMN_axial.png`    | 空间图 | IC29 DMN 候选轴位切片（LF=47.17%） |
| `ICA_comp_IC01_spectrum.png`     | 频谱图 | IC01 功率谱密度                 |
| `ICA_comp_IC15_DMN_spectrum.png` | 频谱图 | IC15 功率谱密度                 |
| `ICA_comp_IC25_spectrum.png`     | 频谱图 | IC25 功率谱密度                 |
| `ICA_comp_IC26_DMN_spectrum.png` | 频谱图 | IC26 功率谱密度                 |
| `ICA_comp_IC28_spectrum.png`     | 频谱图 | IC28 功率谱密度                 |
| `ICA_comp_IC29_DMN_spectrum.png` | 频谱图 | IC29 功率谱密度                 |

### 8.2 统计文件（`result/fMRI/ICA/Stats/`）

| 文件                          | 格式       | 说明                                            |
| --------------------------- | -------- | --------------------------------------------- |
| `ICA_FNC_group_stats.csv`   | CSV      | 435 个成分对的组统计：MDD/BD 均值、差异、t 值、p_FWE、Cohen's d |
| `ICA_FNC_group_mean.csv`    | CSV      | 30×30 矩阵：MDD 组平均 FNC（上三角 Fisher Z）            |
| `ICA_FNC_pfwe_matrix.csv`   | CSV      | 30×30 矩阵：FWE 校正 p 值                           |
| `ICA_component_mapping.csv` | CSV      | 成分编号、自动标签、DMN 模板相关值、低频功率比                     |
| `ICA_README.md`             | Markdown | 本文档                                           |

### 8.3 中间数据（`result/fMRI/intermediate/ICA/`）

| 文件                                          | 格式     | 说明                             |
| ------------------------------------------- | ------ | ------------------------------ |
| `MDD_BD_ICA_ica.mat`                        | MAT    | GIFT 组 ICA 结果（30×57191 空间成分图）  |
| `MDD_BD_ICA_ica_parameter_info.mat`         | MAT    | ICA 参数信息（GIFT 自动生成）            |
| `MDD_BD_ICAMask.nii`                        | NIfTI  | 脑掩膜（59×94×93，二元）               |
| `MDD_BD_ICA_sub001_timecourses_ica_s1_.nii` | NIfTI  | 被试 1（Huang_Ji）时间序列（590×30）     |
| `MDD_BD_ICA_sub002_timecourses_ica_s1_.nii` | NIfTI  | 被试 2（Qian_Jin_Hao）时间序列（590×30） |
| `MDD_BD_ICA_sub003_timecourses_ica_s1_.nii` | NIfTI  | 被试 3（Xiong_Yi_Qi）时间序列（590×30）  |
| `MDD_BD_ICA_sub004_timecourses_ica_s1_.nii` | NIfTI  | 被试 4（Zhang_Yan）时间序列（590×30）    |
| `MDD_BD_ICA_results.mat`                    | MAT    | 完整分析结果（含 FNC 统计、成分标签等）         |
| `MDD_BD_ICA_batch_config.m`                 | MATLAB | GIFT 批处理配置文件                   |
| MDD_BD_ICA_*.nii                            | NIfTI  | GIFT 运行过程中生成的其他文件              |

### 8.4 分析脚本（`0_code/fMRI/`）

| 文件                            | 说明                                |
| ----------------------------- | --------------------------------- |
| `a74_ica_analysis.m`          | Pipeline 4 主脚本：组 ICA + FNC + 置换检验 |
| `a74b_visualize_ica.m`        | 可视化脚本：FNC 热图、成分图、频谱图              |
| `a3_batch_fc_analysis.m`      | 前序管道：种子点 FC 分析                    |
| `a2_batch_dartel_normalize.m` | DARTEL 归一化至 MNI 空间                |

---

## 九、引用

### 核心方法

1. **Group ICA**
   
   > Calhoun, V. D., Adali, T., Pearlson, G. D., & Pekar, J. J. (2001).
   > A method for making group inferences from functional MRI data using
   > independent component analysis. *Human Brain Mapping*, 14(3), 140–151.

2. **Infomax ICA**
   
   > Bell, A. J., & Sejnowski, T. J. (1995). An information-maximization
   > approach to blind separation and blind deconvolution. *Neural Computation*,
   > 7(6), 1129–1159.

3. **FNC（Functional Network Connectivity）**
   
   > Allen, E. A., Erhardt, E. B., Damaraju, E., Gruner, W., Segall, J. M.,
   > Silva, R. F., ... & Calhoun, V. D. (2011). A baseline for the multivariate
   > comparison of resting-state networks. *Frontiers in Systems Neuroscience*, 5, 2.

4. **GIFT 工具箱**
   
   > Group ICA of fMRI Toolbox (GIFT). Medical Image Analysis Lab,
   > The Mind Research Network. https://trendscenter.org/software/gift/

### 扩展参考

5. **ICA 应用于 MDD**
   
   > Veer, I. M., Beckmann, C. F., Van Tol, M. J., Ferrarini, L., Milles, J.,
   > Veltman, D. J., ... & Rombouts, S. A. (2010). Whole brain resting-state
   > analysis reveals decreased functional connectivity in major depression.
   > *Frontiers in Systems Neuroscience*, 4, 41.

6. **青少年 BD fMRI**
   
   > Lopez-Larson, M. P., King, J. B., Terry, J., McGlade, E. C., & Yurgelun-Todd,
   > D. (2015). Reduced insular volume in medication naïve pediatric bipolar
   > disorder. *Bipolar Disorders*, 17(2), 213–222.

---

## 附录：分析流程总览

```
输入: resampled_3mm.nii (4 被试, 590 TP, 3mm ISO)
  │
  ├─ [GIFT] 强度归一化 (preproc_type=3)
  ├─ [GIFT] 两步 PCA 降维 (590→45→30)
  ├─ [GIFT] Infomax ICA (73 iter, wchange<1e-6)
  ├─ [GIFT] GICA 反重构 → Z-score
  │
  ├─ [a74] 成分识别 (低频功率比 + DMN 模板相关)
  ├─ [a74] FNC 计算 (Pearson → Fisher Z)
  ├─ [a74] 组间置换检验 (5000 perm, max-stat FWE)
  │
  └─ [a74b] 可视化输出
       ├─ FNC 热图 (MDD / BD / Diff)
       ├─ FNC 差异柱状图 (Top 20)
       ├─ 成分空间图 (axial 切片)
       ├─ 成分频谱图 (功率谱密度)
       └─ FNC 排序热图
```

---

> **生成日期**：2026-07-22
> **工具版本**：GIFT v4.0.6.0, SPM12, MATLAB R2023b
> **分析人员**：陶俊杰 
