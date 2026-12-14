---
name: sci-excel-table-generator
description: 生成SCI规范的Excel三线表。
---

# SCI Excel Table Generator

当用户要求准备SCI表格、附表(Excel)时使用。

## Output

1. 优先输出 `.xlsx`，默认仅生成 **1 个 Excel 文件**。
2. 一个文件可包含多个 sheet，sheet 数量尽可能少。
3. 同一分析的不同部分放在不同工作表，重命名为Table S1a、S1b、S1c……

## Data Integrity

1. **禁止擅自删除、筛选、截断或汇总替代原始结果**。
2. 数字保留所有精度，仅在展示时默认展示4位小数或科学计数法。

## Formatting

默认生成 SCI 三线表：
- 顶线：medium
- 表头下线：thin
- 底线：medium
- 无竖线、无内部网格线
- 标题合并居中
- 表头加粗、居中、自动换行
- 自动调整列宽
- 默认使用Times New Roman字体
- 上标、下标需要使用Excel的字体格式功能，不能使用Unicode字符。
- 统计显著性的*p*默认使用小写斜体

## Software

生成前自动检查 R 和 Python 环境。

优先使用：
1. R `openxlsx2`
2. Python `openpyxl` 或 `xlsxwriter`

缺少所需包时自动安装后继续执行，无需用户干预。
