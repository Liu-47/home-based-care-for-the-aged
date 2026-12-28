package com.homecare.common.model;

import lombok.Data;

/** 字典项：来自视图 v_demo_dict（sql/02_seed.sql），编码统一为字符串。 */
@Data
public class DictItem {

    private String dictType;
    private String code;
    private String label;
}
