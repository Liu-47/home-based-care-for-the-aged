# 居家养老管理系统（Home-Based Care for the Aged）

《系统分析与设计》课程期末项目。面向“居家为基础、社区为依托”的养老服务场景，把 **申请 → 派单 → 履约 → 确认 → 结算** 的线下流程（纸质登记、微信群派单、月底 Excel 汇总）做成一条可追溯、可核验、可结算的在线闭环。

> 当前仓库是 **项目框架（骨架）**：只包含目录结构、后端公共底座、前端公共层（主题变量 / 布局骨架 / 公共组件 / 路由 / 请求封装）、建表与演示数据脚本与团队约定文档。具体业务功能由组长与成员 A / B / C 按分工在各自目录内完成，不要在框架层写业务代码。

## 一、系统做什么

系统按使用者拆成三个端，三端共用 **同一个 Spring Boot 工程、同一个 MySQL 数据库**，缺一即断链：

| 端 | 面向谁 | 运行载体 | 负责的业务 |
| --- | --- | --- | --- |
| **S1 服务申请与档案端** | 长者、家属（社区帮办员 / 电话坐席可代录） | 移动端 H5（长者大字版、家属亲情版） | 注册登录与绑定长者、实名与常住地核验、长者档案、能力评估、服务项目浏览、下单预约、订单跟踪、补贴与费用查询、完成确认、评价与投诉 |
| **S2 服务履约端** | 护工 / 服务人员（机构调度参与） | 移动端 H5（大字、单手操作、离线暂存） | 机构与人员资质、排班与可服务能力、接单 / 拒单、上门签到签退、服务过程记录、健康数据采集、异常与紧急事件上报、个人工时 |
| **S3 运营与监管端** | 社区 / 街道管理员、机构管理员、监管、财务 | PC 浏览器网站（1280px 以上） | 受理与派单调度、机构 / 服务项目 / 价格政策、资质审核、质量抽查与回访、投诉处置、结算对账、补贴申领与核销、紧急呼叫与告警、统计报表与导出、角色权限与操作审计 |

明确不做：小程序、独立 App；机构床位与入住管理、在线诊疗处方、自建支付通道、智能硬件、全市统一身份认证、AI 语音助手（详见项目报告《第一版》第 1 章）。

### 核心业务链与关键口径（编码前必须统一）

- 主链路：**建档评估 → 下单 → 受理 → 派单 → 接单 → 签到 → 服务记录 → 完成确认 → 结算**。
- 订单状态机：`000 待提交 → 100 待受理 → 110 已受理待派单 → 120 已派单待接单 → 130 已接单待上门 → 140 服务中 → 150 待确认核验 → 170 已完成 → 180 已结算`；拒单 / 超时未接转 `125 待改派`，异常转 `160 异常挂起`，取消转 `900 已取消`。每次变更写订单状态流水，任何角色不得直接修改状态字段。
- 金额一律以 **分** 存储（BIGINT）；应付 = 补贴 + 自付 + 其他减免；价格政策按版本生效，工单按创建时版本取值。
- 工时 = 签到至签退区间，路途不计工时、单独统计；签到支持定位 / 门牌（二维码胸牌）双通道，弱网可离线暂存并补传。
- 适老：S1 / S2 为移动端 H5，字号不小于 18px 且可调至 24px，按钮不小于 48×48px，主要操作不超过 3 步。
- 安全底线：机构间行级数据隔离、敏感字段脱敏、审计日志只增不改（保存不少于 3 年）；资质过期自动限制接单。

更完整的业务说明见 [docs/系统概览.md](docs/系统概览.md)。

## 二、技术栈

| 层 | 选型 |
| --- | --- |
| 后端 | Spring Boot 3（Java 17+）+ MyBatis-Plus + MySQL 8 |
| 前端 | Vue 3 + Vite + Vue Router + Element Plus + Axios |
| 接口 | 三端分组前缀 `/api/s1`、`/api/s2`、`/api/s3`，公共能力 `/api/common`，统一返回 `{ code, message, data }` |
| 数据库 | MySQL 8，库名 `homecare`，表 `t_` 前缀、字段 snake_case |

## 三、人员分工与目录边界

| 角色 | 负责范围 | 后端目录 | 前端目录 |
| --- | --- | --- | --- |
| 组长 | 公共底座 + 跨三端能力 + 集成联调 + 部署打包 | `backend/.../common/` | `src/styles/`、`src/layouts/`、`src/components/`、`src/router/`、`src/api/request.js`、`src/utils/` |
| 成员 A | S1 服务申请与档案端 | `backend/.../s1/` | `src/views/s1/`、`src/api/s1/` |
| 成员 B | S2 服务履约端 | `backend/.../s2/` | `src/views/s2/`、`src/api/s2/` |
| 成员 C | S3 运营与监管端（同时主导 SQL 脚本） | `backend/.../s3/` | `src/views/s3/`、`src/api/s3/` |

## 四、目录结构

```text
home-based-care-for-the-aged/
├── backend/                        # Spring Boot 3 后端（公共 + 三端一个工程）
│   ├── pom.xml
│   └── src/
│       ├── main/java/com/homecare/
│       │   ├── HomeCareApplication.java
│       │   ├── common/             # 公共底座（组长）：统一响应、异常、配置、健康检查、鉴权
│       │   ├── s1/                 # S1 端（成员A）：controller / service / entity / mapper
│       │   ├── s2/                 # S2 端（成员B）：controller / service / entity / mapper
│       │   └── s3/                 # S3 端（成员C）：controller / service / entity / mapper
│       ├── main/resources/         # application.yml 多环境配置、mapper/*.xml
│       └── test/                   # 测试
├── frontend/                       # Vue 3 前端（PC 后台 + H5 一个工程）
│   └── src/
│       ├── views/s1|s2|s3/         # 三端页面（每人只写自己的目录，SamplePage.vue 为样板页）
│       ├── layouts/                # PcLayout（S3 后台布局）、MobileLayout（S1/S2 H5 布局）
│       ├── components/             # Hc* 公共组件
│       ├── styles/                 # 主题变量、Element Plus 主题映射、全局样式
│       ├── router/                 # 路由与角色分流
│       ├── api/                    # request.js 请求封装 + s1/s2/s3 接口模块
│       ├── utils/  assets/
├── sql/                            # 建库建表脚本、初始化 / 演示数据脚本
└── docs/                           # 系统概览、接口规范、协作规范、表清单
```

## 五、快速开始

环境要求：JDK 17+、Maven 3.8+、Node.js 18+、MySQL 8。

### 1. 数据库

```bash
mysql -u root -p < sql/01_schema.sql
mysql -u root -p < sql/02_seed.sql
```

> `sql/01_schema.sql` 已按报告第 5 章表 5-3—表 5-27 完成 25 张表建表（326 列，含注释、索引、唯一约束与物理外键；2 处字段长度勘误见脚本头部说明），可重复执行；`sql/02_seed.sql` 已提供字典视图、9 种角色和三端演示数据，详见 [测试账号与使用说明](sql/README.md)。

### 2. 后端

```bash
cd backend
mvn spring-boot:run
# 健康检查：GET http://localhost:8080/api/common/health
```

数据库连接在 `src/main/resources/application-dev.yml` 中配置，可用环境变量 `DB_HOST / DB_PORT / DB_NAME / DB_USER / DB_PASSWORD` 覆盖（默认 `localhost:3306/homecare`，`root/root`）。

### 3. 前端

```bash
cd frontend
npm install
npm run dev
# 浏览器打开 http://localhost:5173
```

开发服务器已配置将 `/api` 代理到 `http://localhost:8080`，并开启 `host: true`：同一局域网的手机可用 `http://<本机IP>:5173` 预览 H5。

入口页 `/login` 是框架演示用的角色选择页（占位登录，用 localStorage 记录角色）：选择端后进入对应布局的样板页，用于确认三种视图的布局、主题与公共组件。

## 六、新人上手

1. 读 [docs/系统概览.md](docs/系统概览.md)：系统做什么、三端边界、核心业务口径、需求范围；
2. 读 [docs/协作规范.md](docs/协作规范.md)：分工边界与硬规则（样式只用主题变量与公共组件、不改公共层等）；
3. 读 [backend/README.md](backend/README.md) 或 [frontend/README.md](frontend/README.md)：各自工程的目录与编码约定；
4. 参考自己端的样板页（`frontend/src/views/s1|s2|s3/SamplePage.vue`）照参照写页面；后端在自己端的 `controller / service / entity / mapper` 四层里加类；
5. 接口按 [docs/接口规范.md](docs/接口规范.md)，表名按 [docs/表清单.md](docs/表清单.md)。

## 七、文档索引

- [docs/系统概览.md](docs/系统概览.md) — 建设目标、三端职责、业务链、核心口径、功能范围
- [docs/接口规范.md](docs/接口规范.md) — 接口前缀、统一返回体、分页、错误码、鉴权、跨端交接
- [docs/协作规范.md](docs/协作规范.md) — 分工、目录所有权、样式与代码硬规则、Git 分支与提交约定
- [docs/表清单.md](docs/表清单.md) — 25 张表的编号、表名、职责与建议主责
