# 输出结果解读

## 一、预处理结果

`result/fMRI/hippocampus/intermediate/preprocessed_v2/<Subject>--A(B)/FinalOutput/`

- `srvol_*.nii` — 标准化 + 平滑后的 BOLD 数据（DARTEL-MNI 空间，6mm FWHM）
- `wr*.nii` — DARTEL 归一化后的 BOLD 数据（用于 FC 分析）

**质检指标**:
- `HeadMotion_QC.txt` — 头动质量控制报告
- FD > 0.5mm 的时间点超过 10% 的应标记为高头动
- 平移 > 3mm 或旋转 > 3° 的应排除

## 二、ALFF / fALFF / ReHo

`result/fMRI/hippocampus/intermediate/ReHo/` + `fALFF/`

| 指标 | 含义 | 升高意义 | 降低意义 |
|------|------|---------|---------|
| **ALFF** | 低频振幅(0.01-0.08Hz) | 局部神经活动增强 | 局部神经活动减弱 |
| **fALFF** | 标准化低频振幅 | 相对低频活动增强（更稳健） | 相对低频活动减弱 |
| **ReHo** | 局部一致性(KCC) | 局部神经元同步性高 | 局部神经元同步性低 |

**海马关注**:
- 提取海马 ROI 内的均值
- 前测 vs 后测的 Δ 值
- Real 组 vs Sham 组的 Δ 差异

## 三、种子点功能连接

`result/fMRI/hippocampus/FC/Figures/`
`result/fMRI/hippocampus/FC/Stats/`

- **球棍图** — MDD/BD 组平均功能连接网络
- **差异热图** — 组间连接强度差异
- **海马-mPFC 连接** — 核心关注的通路

**种子点**:
- 海马(双侧): Hippocampus_L/R
- 内侧前额叶: mPFC
- 后扣带回: PCC

**解读**:
- 海马-mPFC 连接增强 → 情绪调节回路功能改善
- 海马-PCC 连接 → 默认网络整合

## 四、图论分析

`result/fMRI/hippocampus/GraphTheory/Figures/`
`result/fMRI/hippocampus/GraphTheory/Hippocampal/`

### 稀疏度曲线
- 横轴: 稀疏度 (5%-40%)
- 纵轴: 各指标值
- 蓝=真刺激, 红=假刺激（或反之）
- 阴影 = 均值±标准误

### Hub 重叠图
- 紫色 = 两组共有的 Hub 节点
- 蓝色 = Real-specific Hub
- 红色 = Sham-specific Hub

### 海马节点指标
| 指标 | 含义 | 临床意义 |
|------|------|---------|
| **Ne** (节点效率) | 海马在全网中的通信效率 | 高 → 海马整合信息能力强 |
| **DC** (度中心度) | 海马的连接数量 | 高 → 海马是网络枢纽 |

## 五、ICA 结果

`result/fMRI/hippocampus/ICA/Figures/`
`result/fMRI/hippocampus/ICA/Hippocampal/`

### 成分识别
- **IC15/IC26/IC29** 被识别为 DMN 候选
- 基于: 低频功率比 + 模板空间相关

### 海马 DMN 权重
- 海马在 DMN 成分中的 Z 值
- 正 Z → 海马与 DMN 正同步
- 负 Z → 海马与 DMN 反同步
- Δ = 后测 − 前测 → 正 Δ 表示海马-DMN 耦合增强

## 六、2×2 ANOVA 结果

`result/fMRI/hippocampus/ANOVA2/`

### 输出内容
- `*_interaction.png` — 交互作用图（真/假刺激 × 前/后测）
- `*_stats.csv` — ANOVA 统计表

### 关键效应
| 效应 | 含义 | 关注点 |
|------|------|--------|
| **刺激主效应** | 真 vs 假的整体差异 | 基线是否均衡 |
| **时间主效应** | 前 vs 后的整体变化 | 自然恢复 + 安慰剂效应 |
| **交互作用** ⭐ | 刺激 × 时间 | **核心关注** — 真刺激是否导致更大的变化 |

### 交互作用解读

```
        前测      后测
Real    ────→     ↑↑↑     ← 真刺激导致海马功能增强
Sham    ────→     →→      ← 假刺激(安慰剂)变化小
```

- Real 组变化 > Sham 组变化 → 交互作用显著
- 交互作用显著后需做简单效应分析
- 报告偏η² (partial eta squared) 作为效应量
