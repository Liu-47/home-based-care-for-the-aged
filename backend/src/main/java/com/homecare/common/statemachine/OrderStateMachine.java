package com.homecare.common.statemachine;

import com.homecare.common.exception.BusinessException;
import com.homecare.common.result.ErrorCode;

import java.util.Collections;
import java.util.EnumMap;
import java.util.LinkedHashSet;
import java.util.Map;
import java.util.Set;

/**
 * 订单状态机（纯规则，无副作用）。主链路：
 * 000 →SUBMIT 100 →ACCEPT 110 →DISPATCH 120 →TAKE 130 →CHECKIN 140 →CHECKOUT 150 →CONFIRM 170 →SETTLE 180；
 * 120 拒单/超时未接 →REFUSE|RECYCLE 125 待改派 →DISPATCH 120；140/150 异常 →SUSPEND 160；
 * 160 可 CONFIRM 170 或 CANCEL 900；未完结前可由授权角色 CANCEL 900；140 服务中可 RECORD 追加记录（状态不变）。
 * 规则不合法抛 409（提示原状态与允许的动作），操作角色不在该流转允许范围内抛 403。
 */
public final class OrderStateMachine {

    private record Edge(String to, Set<String> roles) {
    }

    private static final Map<String, Map<OrderAction, Edge>> TRANSITIONS = build();

    private OrderStateMachine() {
    }

    public static String next(String fromStatus, OrderAction action, String actorRole) {
        String from = fromStatus == null ? OrderStatus.PENDING_SUBMIT.getCode() : fromStatus;
        Map<OrderAction, Edge> edges = TRANSITIONS.get(from);
        if (edges == null) {
            throw conflict(from, action, Set.of());
        }
        Edge edge = edges.get(action);
        if (edge == null) {
            throw conflict(from, action, edges.keySet());
        }
        if (actorRole == null || !edge.roles().contains(actorRole)) {
            throw new BusinessException(ErrorCode.FORBIDDEN.getCode(),
                    "角色 " + actorRole + " 无权执行动作 " + action.name() + "（" + action.getLabel()
                            + "），允许角色：" + edge.roles());
        }
        return edge.to();
    }

    public static Set<OrderAction> allowedActions(String fromStatus) {
        Map<OrderAction, Edge> edges = TRANSITIONS.get(fromStatus);
        return edges == null ? Set.of() : Collections.unmodifiableSet(edges.keySet());
    }

    private static BusinessException conflict(String from, OrderAction action, Set<OrderAction> allowed) {
        StringBuilder message = new StringBuilder()
                .append("订单状态不允许流转：原状态 ").append(from).append("（").append(OrderStatus.labelOf(from))
                .append("）不能执行 ").append(action.name()).append("（").append(action.getLabel()).append("）");
        if (!allowed.isEmpty()) {
            message.append("；该状态允许的动作：").append(allowed);
        } else {
            message.append("；该状态为终态或未知状态");
        }
        return new BusinessException(ErrorCode.CONFLICT.getCode(), message.toString());
    }

    private static Map<String, Map<OrderAction, Edge>> build() {
        Map<String, Map<OrderAction, Edge>> map = new java.util.HashMap<>();
        add(map, "000", OrderAction.SUBMIT, "100", "ELDER", "FAMILY", "COMMUNITY", "DISPATCH");
        add(map, "000", OrderAction.CANCEL, "900", "ELDER", "FAMILY", "COMMUNITY");
        add(map, "100", OrderAction.ACCEPT, "110", "COMMUNITY", "DISPATCH", "ADMIN");
        add(map, "100", OrderAction.CANCEL, "900", "ELDER", "FAMILY", "COMMUNITY");
        add(map, "110", OrderAction.DISPATCH, "120", "DISPATCH", "ORG_ADMIN", "ADMIN");
        add(map, "110", OrderAction.CANCEL, "900", "COMMUNITY", "ADMIN");
        add(map, "120", OrderAction.TAKE, "130", "STAFF");
        add(map, "120", OrderAction.REFUSE, "125", "STAFF");
        add(map, "120", OrderAction.RECYCLE, "125", "SYSTEM", "DISPATCH", "ADMIN");
        add(map, "120", OrderAction.CANCEL, "900", "COMMUNITY", "ADMIN");
        add(map, "125", OrderAction.DISPATCH, "120", "DISPATCH", "ORG_ADMIN", "ADMIN");
        add(map, "125", OrderAction.CANCEL, "900", "COMMUNITY", "ADMIN");
        add(map, "130", OrderAction.CHECKIN, "140", "STAFF");
        add(map, "130", OrderAction.CANCEL, "900", "COMMUNITY", "ADMIN");
        add(map, "140", OrderAction.RECORD, "140", "STAFF");
        add(map, "140", OrderAction.CHECKOUT, "150", "STAFF");
        add(map, "140", OrderAction.SUSPEND, "160", "STAFF", "COMMUNITY", "SYSTEM", "ADMIN");
        add(map, "150", OrderAction.CONFIRM, "170", "ELDER", "FAMILY", "COMMUNITY", "ADMIN");
        add(map, "150", OrderAction.SUSPEND, "160", "COMMUNITY", "ADMIN");
        add(map, "160", OrderAction.CONFIRM, "170", "COMMUNITY", "ADMIN");
        add(map, "160", OrderAction.CANCEL, "900", "COMMUNITY", "ADMIN");
        add(map, "170", OrderAction.SETTLE, "180", "FINANCE", "ADMIN");
        return map;
    }

    private static void add(Map<String, Map<OrderAction, Edge>> map, String from, OrderAction action, String to, String... roles) {
        map.computeIfAbsent(from, k -> new EnumMap<>(OrderAction.class))
                .put(action, new Edge(to, new LinkedHashSet<>(Set.of(roles))));
    }
}
