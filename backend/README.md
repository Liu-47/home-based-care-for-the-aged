# backend — Spring Boot 3 后端

一个工程、一套数据库、四组接口：`/api/common`（公共能力，组长）+ `/api/s1`、`/api/s2`、`/api/s3`（三端）。

## 目录约定

```text
src/main/java/com/homecare/
├── HomeCareApplication.java
├── common/                     # 组长：公共底座
│   ├── result/                 # 统一返回 Result、PageResult、ErrorCode
│   ├── exception/              # BusinessException、GlobalExceptionHandler
│   ├── config/                 # WebMvcConfig（CORS）、MybatisPlusConfig（分页插件）
│   ├── controller/             # HealthController：GET /api/common/health
│   └── security/               # 鉴权与权限（JWT、角色数据范围）—— 待组长补充
├── s1/                         # 成员A：S1 服务申请与档案端
├── s2/                         # 成员B：S2 服务履约端
└── s3/                         # 成员C：S3 运营与监管端
```

每个端内部固定四层 `controller / service / entity / mapper`，具体类由对应成员在各自包内新增（当前仅有 `package-info.java` 说明归属）。

## 运行

- 环境：JDK 17+、Maven 3.8+、MySQL 8。
- 启动：`mvn spring-boot:run`
- 健康检查：`GET http://localhost:8080/api/common/health`
- 测试：`mvn test`
- 多环境：`application.yml` 默认激活 `dev`，可用 `--spring.profiles.active=prod` 切换；数据库连接可用环境变量 `DB_HOST / DB_PORT / DB_NAME / DB_USER / DB_PASSWORD` 覆盖（dev 默认 `localhost:3306/homecare`，`root/root`）。

## 编码约定

- 接口前缀固定为 `/api/s1`、`/api/s2`、`/api/s3`（`@RequestMapping` 写在自己端 controller 上）。
- 统一返回 `Result<T>`：`Result.ok(data)` / `Result.fail(ErrorCode.xxx)`；业务拒绝抛 `BusinessException`。
- 分页统一用 MyBatis-Plus `Page` + `PageResult`，字段 `pageNum / pageSize / total / list`。
- 实体使用 MyBatis-Plus 注解（`@TableName("t_xxx")`），主键雪花号 BIGINT；金额字段 BIGINT 以“分”存储；业务单号（`order_no` 等）另设唯一键。
- 跨端共享表不得绕过主责端直接改数据；订单状态只能通过公共状态机流转（组长负责）。
- 详见 `docs/接口规范.md` 与 `docs/协作规范.md`。
