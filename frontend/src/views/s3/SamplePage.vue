<script setup>
import { ref } from 'vue'

const dialogVisible = ref(false)

const rows = [
  { orderNo: 'WO20260001（示例）', item: '助浴服务', status: '待受理', type: 'warning', createdAt: '2026-01-01 09:00:00' },
  { orderNo: 'WO20260002（示例）', item: '居家保洁', status: '已完成', type: 'success', createdAt: '2026-01-01 10:30:00' },
]
</script>

<template>
  <div class="hc-page">
    <div class="hc-page__head">
      <div>
        <h2 class="hc-page__title">样板页 · 运营与监管后台</h2>
        <p class="hc-muted">
          这是组长提供的 S3 样板页（PC 后台布局：顶栏 + 侧边栏 + 面包屑 + 内容区）。
          成员C 可参照本页写法，在 views/s3/ 新增真实业务页面并替换样板。
        </p>
      </div>
      <HcButton type="primary" @click="dialogVisible = true">新建示例</HcButton>
    </div>

    <HcCard title="列表样式参考">
      <div class="hc-filter">
        <HcFormItem label="关键字">
          <el-input placeholder="输入关键字筛选（示例）" style="width: 220px" />
        </HcFormItem>
        <HcFormItem label="状态">
          <el-select placeholder="全部" style="width: 160px">
            <el-option label="待受理" value="100" />
            <el-option label="已完成" value="170" />
          </el-select>
        </HcFormItem>
        <HcButton type="primary">查询</HcButton>
      </div>

      <el-table :data="rows" style="width: 100%">
        <el-table-column prop="orderNo" label="工单编号" width="220" />
        <el-table-column prop="item" label="服务项目" />
        <el-table-column prop="status" label="状态" width="140">
          <template #default="{ row }">
            <HcStatusTag :type="row.type" :text="row.status" />
          </template>
        </el-table-column>
        <el-table-column prop="createdAt" label="创建时间" width="200" />
      </el-table>
    </HcCard>

    <HcCard title="填写约定">
      <ul class="hc-list">
        <li>只在 <code>views/s3/</code> 与 <code>api/s3/</code> 内新增业务文件，不改公共层与其他端目录。</li>
        <li>颜色、圆角、间距、字号只用主题变量（<code>--hc-*</code>）；按钮、卡片、状态标签、弹窗统一用 <code>Hc*</code> 公共组件。</li>
        <li>PC 后台面向 1280px 以上屏幕：筛选区 + 表格 + 分页是常用版式，可直接参考本页结构。</li>
        <li>侧边栏菜单在 <code>src/layouts/PcLayout.vue</code>、路由在 <code>src/router/modules/s3.js</code>，由组长统一维护。</li>
      </ul>
    </HcCard>

    <HcDialog v-model="dialogVisible" title="示例弹窗">
      <p>弹窗内容由业务页面自行组织，外观由公共组件统一控制。</p>
      <template #footer>
        <HcButton type="primary" @click="dialogVisible = false">知道了</HcButton>
      </template>
    </HcDialog>
  </div>
</template>
