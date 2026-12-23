# frontend — Vue 3 前端

一个前端工程承载三种视图：

- **S3 运营与监管端**：PC 后台（`PcLayout`：顶栏 + 侧边栏 + 面包屑 + 内容区）
- **S1 服务申请与档案端 / S2 服务履约端**：移动端 H5（`MobileLayout`：顶部栏 + 底部导航 + 内容区；S1 默认适老大字并可切超大字体）

## 目录约定

```text
src/
├── main.js / App.vue
├── router/
│   ├── index.js                    # 路由核心与角色分流守卫（组长维护）
│   └── modules/s1.js|s2.js|s3.js   # 三端路由子模块（成员提需求，组长合并）
├── layouts/
│   ├── PcLayout.vue                # S3 PC 后台布局
│   └── MobileLayout.vue            # S1 / S2 移动端 H5 布局
├── components/                     # Hc* 公共组件（组长维护）
├── styles/                         # 主题变量、Element Plus 映射、全局样式（组长维护）
├── api/
│   ├── request.js                  # axios 实例与拦截器（组长维护）
│   └── s1|s2|s3/                   # 各端接口模块（各自新增）
├── views/
│   ├── Login.vue                   # 框架演示用角色入口页（占位）
│   └── s1|s2|s3/                   # 三端页面目录（各自新增，SamplePage.vue 为样板页）
├── utils/                          # 工具函数（组长维护）
└── assets/                         # 静态资源
```

## 命令

```bash
npm install
npm run dev       # http://localhost:5173，/api 代理到 http://localhost:8080
npm run build
npm run preview
```

## 硬规则（与 docs/协作规范.md 一致）

1. 只在 `views/<自己的端>/` 与 `api/<自己的端>/` 内新增业务文件，不改其他目录；不改公共层与其他端目录。
2. 样式只用 `src/styles/tokens.css` 中的 `--hc-*` 变量，禁止在页面里写死颜色值。
3. 按钮、卡片、表单项、状态标签、弹窗统一用 `HcButton / HcCard / HcFormItem / HcStatusTag / HcDialog`（已全局注册，也可从 `@/components` 引入）。
4. 页面只写内容区，整体框架由 `PcLayout` / `MobileLayout` 提供；S1/S2 页面必须适配移动端与适老大字（字号 18px→24px、按钮 ≥48×48px、主要操作 ≤3 步）。
5. 请求统一用 `@/api/request`，不要直接新建 axios 实例；接口前缀写 `/s1`、`/s2`、`/s3`（baseURL 已是 `/api`）。
6. 新页面路由向组长登记，在 `src/router/modules/<端>.js` 合并；底部导航 / 侧边栏菜单由组长统一维护。

接口模块写法示例（`api/s1/order.js`）：

```js
import request from '@/api/request'

export function getOrderDetail(orderNo) {
  return request.get(`/s1/orders/${orderNo}`)
}
```

## 样板页与入口

- `/login`：框架演示入口，选择端后按角色进入对应布局（占位登录，仅用于预览框架；正式 JWT 登录由组长替换）。
- `views/s1/SamplePage.vue`、`views/s2/SamplePage.vue`、`views/s3/SamplePage.vue`：样板页，展示布局、主题、公共组件的标准用法，成员可直接替换为业务页面。
