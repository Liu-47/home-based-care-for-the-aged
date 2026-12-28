package com.homecare.common.controller;

import com.homecare.common.mapper.DictMapper;
import com.homecare.common.model.DictItem;
import com.homecare.common.result.Result;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * 公共字典：角色、特殊标签、失能等级、服务类目、排班时段、订单状态（编码均为字符串，保留前导零）。
 */
@Tag(name = "公共-字典", description = "公共字典查询")
@RestController
@RequestMapping("/api/common/dicts")
public class DictController {

    private final DictMapper dictMapper;

    public DictController(DictMapper dictMapper) {
        this.dictMapper = dictMapper;
    }

    @Operation(summary = "全部字典（按类型分组）")
    @GetMapping
    public Result<Map<String, List<DictItem>>> all() {
        List<DictItem> items = dictMapper.selectAll();
        Map<String, List<DictItem>> grouped = new LinkedHashMap<>();
        for (DictItem item : items) {
            grouped.computeIfAbsent(item.getDictType(), k -> new ArrayList<>()).add(item);
        }
        return Result.ok(grouped);
    }

    @Operation(summary = "按类型查询字典项")
    @GetMapping("/{type}")
    public Result<List<DictItem>> byType(@PathVariable String type) {
        return Result.ok(dictMapper.selectByType(type));
    }
}
