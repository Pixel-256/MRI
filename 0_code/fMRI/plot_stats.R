# plot_stats.R
# 读取 a9 导出的统计结果 CSV，生成出版级图表
# 依赖: ggplot2, dplyr (install.packages(c('ggplot2','dplyr')))

library(ggplot2)
library(dplyr)

out_dir <- 'D:/MRI/result/Stats_Export'
fig_dir <- out_dir  # 图片输出到同一目录

# ====== 1. ReHo / fALFF 柱状图 ======
for (m in c('ReHo', 'fALFF')) {
  f <- file.path(out_dir, paste0(m, '_roi_stats.csv'))
  if (!file.exists(f)) next

  d <- read.csv(f, stringsAsFactors = FALSE)

  # 转为长格式 (MDD/BD 两行 per ROI)
  d_long <- data.frame(
    ROI   = rep(d$ROI, 2),
    Group = c(rep('MDD', nrow(d)), rep('BD', nrow(d))),
    Value = c(d$MDD_mean, d$BD_mean),
    Sig   = rep(d$p_FWE.max.stat. < 0.05, 2),
    p_val = rep(d$p_FWE.max.stat., 2)
  )
  d_long$ROI <- factor(d_long$ROI, levels = d$ROI)

  p <- ggplot(d_long, aes(x = ROI, y = Value, fill = Group)) +
    geom_col(position = position_dodge(0.8), width = 0.7) +
    # 标显著
    geom_text(data = subset(d_long, Sig & Group == 'MDD'),
              aes(y = Value + 0.02 * max(abs(Value))), label = '*', size = 5) +
    scale_fill_manual(values = c('MDD' = '#2166AC', 'BD' = '#B2182B')) +
    labs(title = paste0(m, ': MDD vs BD'), y = 'Value', x = '') +
    theme_minimal(base_size = 11) +
    theme(axis.text.x = element_text(angle = 45, hjust = 1, size = 8),
          plot.title = element_text(hjust = 0.5))

  ggsave(file.path(fig_dir, paste0(m, '_MDDvsBD_Rbar.png')), p, width = 10, height = 5, dpi = 300)
  cat(sprintf('  %s_MDDvsBD_Rbar.png\n', m))
}

# ====== 2. FC edge 效应量森林图 (Top 20 最大 |d|) ======
f_edge <- file.path(out_dir, 'FC_edge_permutation_stats.csv')
if (file.exists(f_edge)) {
  d <- read.csv(f_edge, stringsAsFactors = FALSE)
  d <- d[order(abs(d$Cohen_d), decreasing = TRUE), ]
  d_top <- head(d, 20)
  d_top$Edge <- factor(d_top$Edge, levels = rev(d_top$Edge))

  p <- ggplot(d_top, aes(x = Cohen_d, y = Edge)) +
    geom_vline(xintercept = 0, linetype = 'dashed', color = 'gray50') +
    geom_point(size = 3, aes(color = p_FWE.max.stat. < 0.05)) +
    scale_color_manual(values = c('TRUE' = 'red', 'FALSE' = 'gray30')) +
    labs(title = 'FC Edge: Cohen\'s d (Top 20)', x = "Cohen's d", y = '') +
    theme_minimal(base_size = 11) +
    theme(plot.title = element_text(hjust = 0.5), legend.position = 'none')

  ggsave(file.path(fig_dir, 'FC_edge_forest_top20.png'), p, width = 8, height = 5, dpi = 300)
  cat('  FC_edge_forest_top20.png\n')
}

cat('\nDone! Figures saved to:', fig_dir, '\n')
