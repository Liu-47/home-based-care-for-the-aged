# components — 公共组件（组长维护）

三端共用一套公共组件，已在 `main.js` 中全局注册，页面里直接写标签即可，也可 `import { HcButton } from '@/components'`。

| 组件 | 用途 | 主要 props / 插槽 |
| --- | --- | --- |
| `HcButton` | 统一按钮 | `type`（primary/success/warning/danger/info/default）、`size`、`plain`、`block`、`disabled`；默认插槽 |
| `HcCard` | 统一卡片容器 | `title`；默认插槽、`extra` 插槽 |
| `HcFormItem` | 表单项（标签 + 必填标记 + 提示） | `label`、`required`、`hint`；默认插槽放输入控件 |
| `HcStatusTag` | 状态标签 | `type`（primary/success/warning/danger/info）、`text`；或默认插槽 |
| `HcDialog` | 统一弹窗 | `v-model`、`title`、`width`；默认插槽、`footer` 插槽 |

规则：

1. 禁止各端再自建一套按钮 / 卡片 / 标签 / 弹窗；公共组件不够用时找组长扩展。
2. 组件内部只引用 `styles/tokens.css` 的 `--hc-*` 变量，不写死颜色。
3. 移动端字号与按钮高度由 `.hc-mobile-shell` / `.hc-elder` 的变量阶梯自动放大，页面无需单独处理。
