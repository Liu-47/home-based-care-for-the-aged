package com.homecare.common;

import com.baomidou.mybatisplus.core.toolkit.Wrappers;
import com.homecare.common.entity.Notification;
import com.homecare.common.entity.OrderStatusLog;
import com.homecare.common.entity.WorkOrder;
import com.homecare.common.exception.BusinessException;
import com.homecare.common.mapper.NotificationMapper;
import com.homecare.common.mapper.WorkOrderMapper;
import com.homecare.common.service.NotificationService;
import com.homecare.common.statemachine.OrderAction;
import com.homecare.common.statemachine.OrderStateMachineService;
import com.homecare.common.statemachine.OrderStatus;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.condition.EnabledIfEnvironmentVariable;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.web.client.TestRestTemplate;
import org.springframework.core.io.ByteArrayResource;
import org.springframework.http.HttpEntity;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpMethod;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.util.LinkedMultiValueMap;
import org.springframework.util.MultiValueMap;

import java.util.ArrayList;
import java.util.List;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;

/**
 * 公共能力集成测试（真实 MySQL + 完整 Spring 上下文）。
 * 默认跳过；需先导入 sql/01_schema.sql 与 sql/02_seed.sql，再以环境变量 HOMECARE_IT=1 运行，
 * 例：HOMECARE_IT=1 DB_PORT=33306 mvn test（DB_HOST/DB_PORT/DB_USER/DB_PASSWORD 可指向测试库）。
 */
@EnabledIfEnvironmentVariable(named = "HOMECARE_IT", matches = "1")
@ActiveProfiles("dev")
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT)
@SuppressWarnings({"unchecked", "rawtypes"})
class CommonIntegrationTest {

    @Autowired
    private TestRestTemplate restTemplate;

    @Autowired
    private WorkOrderMapper workOrderMapper;

    @Autowired
    private OrderStateMachineService stateMachineService;

    @Autowired
    private NotificationService notificationService;

    @Autowired
    private NotificationMapper notificationMapper;

    @Test
    void healthAndOpenApiGroupsAreAvailable() {
        Map health = restTemplate.getForObject("/api/common/health", Map.class);
        assertEquals(200, health.get("code"));
        assertEquals("UP", ((Map) health.get("data")).get("status"));

        Map config = restTemplate.getForObject("/v3/api-docs/swagger-config", Map.class);
        List<String> groups = (List<String>) config.get("urls");
        assertNotNull(groups);
        String urls = groups.toString();
        assertTrue(urls.contains("/v3/api-docs/common"));
        assertTrue(urls.contains("/v3/api-docs/s1"));
        assertTrue(urls.contains("/v3/api-docs/s2"));
        assertTrue(urls.contains("/v3/api-docs/s3"));

        Map commonDoc = restTemplate.getForObject("/v3/api-docs/common", Map.class);
        assertTrue(((Map) commonDoc.get("paths")).containsKey("/api/common/auth/login"));
    }

    @Test
    void protectedApiRejectsMissingToken() {
        Map body = restTemplate.getForObject("/api/common/dicts", Map.class);
        assertEquals(401, body.get("code"));

        Map notFound = restTemplate.getForObject("/api/common/not-exists", Map.class);
        assertEquals(401, notFound.get("code"));
    }

    @Test
    void codeLoginMeAndRoleEndGuard() {
        Map codeResp = postJson("/api/common/auth/code", Map.of("phone", "13900009003"), null);
        assertEquals(200, codeResp.get("code"));
        String mockCode = (String) ((Map) codeResp.get("data")).get("mockCode");
        assertNotNull(mockCode);
        assertTrue(mockCode.matches("\\d{6}"));

        Map wrong = postJson("/api/common/auth/login", Map.of("phone", "13900009003", "code", "000000"), null);
        assertEquals(400, wrong.get("code"));

        Map unknown = postJson("/api/common/auth/code", Map.of("phone", "13900009999"), null);
        assertEquals(200, unknown.get("code"));
        String unknownCode = (String) ((Map) unknown.get("data")).get("mockCode");
        Map noAccount = postJson("/api/common/auth/login", Map.of("phone", "13900009999", "code", unknownCode), null);
        assertEquals(404, noAccount.get("code"));

        Map login = postJson("/api/common/auth/login", Map.of("phone", "13900009003", "code", mockCode), null);
        assertEquals(200, login.get("code"));
        Map loginData = (Map) login.get("data");
        String token = (String) loginData.get("token");
        assertNotNull(token);
        Map user = (Map) loginData.get("user");
        assertEquals("STAFF", user.get("roleCode"));
        assertEquals("护工", user.get("roleName"));
        assertEquals("s2", user.get("end"));
        assertEquals("91001", user.get("orgId"));
        assertTrue(((List) loginData.get("permissions")).contains("order:take"));
        assertFalse(((List) loginData.get("menus")).isEmpty());

        Map reuse = postJson("/api/common/auth/login", Map.of("phone", "13900009003", "code", mockCode), null);
        assertEquals(400, reuse.get("code"));

        Map me = getJson("/api/common/auth/me", token);
        assertEquals(200, me.get("code"));
        Map meUser = (Map) ((Map) me.get("data")).get("user");
        assertEquals("演示护工", meUser.get("name"));
        assertEquals("139****9003", meUser.get("phone"));

        Map refresh = postJson("/api/common/auth/refresh", Map.of(), token);
        assertEquals(200, refresh.get("code"));
        assertNotNull(((Map) refresh.get("data")).get("token"));

        Map logout = postJson("/api/common/auth/logout", Map.of(), token);
        assertEquals(200, logout.get("code"));

        assertEquals(403, getJson("/api/s3/workbench", token).get("code"));
        assertEquals(404, getJson("/api/s2/workbench", token).get("code"));
        assertEquals(403, getJson("/api/s1/workbench", token).get("code"));

        String adminToken = login("13900009009");
        assertEquals(404, getJson("/api/s3/workbench", adminToken).get("code"));
        assertEquals(404, getJson("/api/s1/workbench", adminToken).get("code"));
        assertEquals(401, getJson("/api/common/auth/me", "not-a-jwt").get("code"));
    }

    @Test
    void dictsNotificationsAndFileUpload() {
        String communityToken = login("13900009006");
        Map dicts = getJson("/api/common/dicts", communityToken);
        assertEquals(200, dicts.get("code"));
        Map grouped = (Map) dicts.get("data");
        assertEquals(6, grouped.size());
        Map statusDict = getJson("/api/common/dicts/order_status", communityToken);
        List statusItems = (List) statusDict.get("data");
        assertEquals(12, statusItems.size());
        assertEquals("000", ((Map) statusItems.get(0)).get("code"));
        assertEquals("待提交", ((Map) statusItems.get(0)).get("label"));

        long unreadBefore = ((Number) getJson("/api/common/notifications/unread-count", communityToken).get("data")).longValue();
        String refNo = "IT-NOTICE-" + System.currentTimeMillis();
        Notification mine = notificationService.push(92006L, null, 4, "ORDER", refNo, 1, null);
        notificationService.push(null, "COMMUNITY", 8, "INSPECTION", refNo, 1, null);
        long unreadAfter = ((Number) getJson("/api/common/notifications/unread-count", communityToken).get("data")).longValue();
        assertEquals(unreadBefore + 2, unreadAfter);

        Map page = getJson("/api/common/notifications?pageNum=1&pageSize=10&status=0", communityToken);
        assertEquals(200, page.get("code"));
        List<Map> list = (List<Map>) ((Map) page.get("data")).get("list");
        assertTrue(list.stream().anyMatch(n -> refNo.equals(n.get("refNo"))));
        assertEquals("92006", String.valueOf(mine.getReceiverId()));

        String staffToken = login("13900009003");
        Map forbidden = exchangeJson(HttpMethod.PUT, "/api/common/notifications/" + mine.getId() + "/read", staffToken);
        assertEquals(403, forbidden.get("code"));

        assertEquals(200, exchangeJson(HttpMethod.PUT, "/api/common/notifications/" + mine.getId() + "/read", communityToken).get("code"));
        assertEquals(200, exchangeJson(HttpMethod.PUT, "/api/common/notifications/" + mine.getId() + "/done", communityToken).get("code"));
        Notification reloaded = notificationMapper.selectById(mine.getId());
        assertEquals(2, reloaded.getStatus());

        // 文件上传：非法类型被拒，合法图片可上传并可免鉴权访问
        Map rejected = upload(communityToken, "virus.exe", "application/octet-stream", new byte[]{1, 2, 3});
        assertEquals(400, rejected.get("code"));
        byte[] png = new byte[]{(byte) 0x89, 'P', 'N', 'G', 13, 10, 26, 10};
        Map uploaded = upload(communityToken, "photo.png", "image/png", png);
        assertEquals(200, uploaded.get("code"));
        Map fileInfo = (Map) uploaded.get("data");
        String url = (String) fileInfo.get("url");
        assertTrue(url.startsWith("/api/common/files/"));
        ResponseEntity<byte[]> fileResp = restTemplate.getForEntity(url, byte[].class);
        assertEquals(200, fileResp.getStatusCode().value());
        assertEquals(png.length, fileResp.getBody().length);
        Map missingFile = restTemplate.getForObject("/api/common/files/no-such-file.png", Map.class);
        assertEquals(404, missingFile.get("code"));
    }

    @Test
    void orderStateMachineChainWritesStatusAndLogs() {
        String orderNo = "IT" + System.currentTimeMillis();
        WorkOrder order = new WorkOrder();
        order.setOrderNo(orderNo);
        order.setElderId(93001L);
        order.setItemId(99001L);
        order.setAddrDetail("集成测试地址");
        order.setExpectSlot("2026-12-31 AM");
        order.setDurationMin(60);
        order.setEntrustSource("01");
        order.setOperatorId(92001L);
        order.setStatusCode(OrderStatus.PENDING_SUBMIT.getCode());
        workOrderMapper.insert(order);
        assertNotNull(order.getId());

        BusinessException illegal = assertThrows(BusinessException.class,
                () -> stateMachineService.transit(orderNo, OrderAction.ACCEPT, 92006L, "COMMUNITY", "非法跳转"));
        assertEquals(409, illegal.getCode());
        assertTrue(illegal.getMessage().contains("000"));

        BusinessException wrongRole = assertThrows(BusinessException.class,
                () -> stateMachineService.transit(orderNo, OrderAction.SUBMIT, 92001L, "STAFF", "角色不符"));
        assertEquals(403, wrongRole.getCode());

        BusinessException missing = assertThrows(BusinessException.class,
                () -> stateMachineService.transit("NO-SUCH-ORDER", OrderAction.SUBMIT, 92001L, "ELDER", null));
        assertEquals(404, missing.getCode());

        List<OrderStatusLog> logs = new ArrayList<>();
        logs.add(stateMachineService.transit(orderNo, OrderAction.SUBMIT, 92001L, "ELDER", null));
        logs.add(stateMachineService.transit(orderNo, OrderAction.ACCEPT, 92006L, "COMMUNITY", null));
        logs.add(stateMachineService.transit(orderNo, OrderAction.DISPATCH, 92004L, "DISPATCH", null));
        logs.add(stateMachineService.transit(orderNo, OrderAction.TAKE, 92003L, "STAFF", null));
        logs.add(stateMachineService.transit(orderNo, OrderAction.CHECKIN, 92003L, "STAFF", null));
        logs.add(stateMachineService.transit(orderNo, OrderAction.RECORD, 92003L, "STAFF", "服务记录"));
        logs.add(stateMachineService.transit(orderNo, OrderAction.CHECKOUT, 92003L, "STAFF", null));
        logs.add(stateMachineService.transit(orderNo, OrderAction.CONFIRM, 92001L, "ELDER", null));
        logs.add(stateMachineService.transit(orderNo, OrderAction.SETTLE, 92007L, "FINANCE", null));

        assertNull(logs.get(0).getFromStatus());
        assertEquals("100", logs.get(0).getToStatus());
        assertEquals("SUBMIT", logs.get(0).getAction());
        assertEquals("140", logs.get(5).getFromStatus());
        assertEquals("140", logs.get(5).getToStatus());
        assertEquals("180", logs.get(8).getToStatus());
        assertEquals("SETTLE", logs.get(8).getAction());
        assertEquals(0, logs.get(8).getOfflineFlag());

        WorkOrder reloaded = workOrderMapper.selectOne(Wrappers.<WorkOrder>lambdaQuery()
                .eq(WorkOrder::getOrderNo, orderNo));
        assertEquals("180", reloaded.getStatusCode());

        BusinessException afterSettled = assertThrows(BusinessException.class,
                () -> stateMachineService.transit(orderNo, OrderAction.CANCEL, 92006L, "COMMUNITY", "已结算不可取消"));
        assertEquals(409, afterSettled.getCode());

        String staffToken = login("13900009003");
        Map timelineResp = getJson("/api/common/orders/" + orderNo + "/status-logs", staffToken);
        assertEquals(200, timelineResp.get("code"));
        List timeline = (List) timelineResp.get("data");
        assertEquals(9, timeline.size());
        assertEquals("SUBMIT", ((Map) timeline.get(0)).get("action"));
        assertEquals("SETTLE", ((Map) timeline.get(8)).get("action"));
        assertEquals("FINANCE", ((Map) timeline.get(8)).get("actorRole"));
        assertNotNull(((Map) timeline.get(8)).get("id"));
        assertTrue(((Map) timeline.get(8)).get("id") instanceof String);
    }

    private String login(String phone) {
        Map codeResp = postJson("/api/common/auth/code", Map.of("phone", phone), null);
        String mockCode = (String) ((Map) codeResp.get("data")).get("mockCode");
        Map login = postJson("/api/common/auth/login", Map.of("phone", phone, "code", mockCode), null);
        assertEquals(200, login.get("code"));
        return (String) ((Map) login.get("data")).get("token");
    }

    private Map postJson(String path, Map body, String token) {
        HttpHeaders headers = new HttpHeaders();
        headers.setContentType(MediaType.APPLICATION_JSON);
        if (token != null) {
            headers.setBearerAuth(token);
        }
        ResponseEntity<Map> resp = restTemplate.exchange(path, HttpMethod.POST, new HttpEntity<>(body, headers), Map.class);
        return resp.getBody();
    }

    private Map getJson(String path, String token) {
        return exchangeJson(HttpMethod.GET, path, token);
    }

    private Map exchangeJson(HttpMethod method, String path, String token) {
        HttpHeaders headers = new HttpHeaders();
        headers.setBearerAuth(token);
        ResponseEntity<Map> resp = restTemplate.exchange(path, method, new HttpEntity<>(headers), Map.class);
        return resp.getBody();
    }

    private Map upload(String token, String filename, String contentType, byte[] content) {
        HttpHeaders headers = new HttpHeaders();
        headers.setContentType(MediaType.MULTIPART_FORM_DATA);
        headers.setBearerAuth(token);
        ByteArrayResource resource = new ByteArrayResource(content) {
            @Override
            public String getFilename() {
                return filename;
            }
        };
        MultiValueMap<String, Object> form = new LinkedMultiValueMap<>();
        HttpHeaders partHeaders = new HttpHeaders();
        partHeaders.setContentType(MediaType.parseMediaType(contentType));
        form.add("file", new HttpEntity<>(resource, partHeaders));
        ResponseEntity<Map> resp = restTemplate.exchange("/api/common/files/upload", HttpMethod.POST,
                new HttpEntity<>(form, headers), Map.class);
        return resp.getBody();
    }
}
