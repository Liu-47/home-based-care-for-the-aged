package com.homecare.common.statemachine;

/** 订单状态码（与 t_work_order.status_code、t_order_status_log 及 v_demo_dict 的 order_status 一致）。 */
public enum OrderStatus {

    PENDING_SUBMIT("000", "待提交"),
    PENDING_ACCEPT("100", "待受理"),
    ACCEPTED("110", "已受理待派单"),
    DISPATCHED("120", "已派单待接单"),
    REASSIGN("125", "待改派"),
    TAKEN("130", "已接单待上门"),
    IN_SERVICE("140", "服务中"),
    PENDING_CONFIRM("150", "待确认核验"),
    SUSPENDED("160", "异常挂起"),
    DONE("170", "已完成"),
    SETTLED("180", "已结算"),
    CANCELLED("900", "已取消");

    private final String code;
    private final String label;

    OrderStatus(String code, String label) {
        this.code = code;
        this.label = label;
    }

    public String getCode() {
        return code;
    }

    public String getLabel() {
        return label;
    }

    public static String labelOf(String code) {
        for (OrderStatus status : values()) {
            if (status.code.equals(code)) {
                return status.label;
            }
        }
        return "未知状态";
    }
}
