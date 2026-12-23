<script setup>
import { ref } from 'vue'

const dialogVisible = ref(false)
</script>

<template>
  <div class="hc-page">
    <HcCard title="样板页 · 长者 / 家属视图">
      <p class="hc-muted">
        这是组长提供的 S1 样板页，成员A 可参照本页写法，在 views/s1/ 新增真实业务页面并替换样板。
        布局默认启用适老大字（正文 20px，可切超大字体 24px），按钮不小于 48×48px。
      </p>
      <div class="hc-row">
        <HcStatusTag type="primary" text="待受理" />
        <HcStatusTag type="warning" text="待派单" />
        <HcStatusTag type="success" text="已完成" />
      </div>
      <HcFormItem class="hc-mt-3" label="服务项目" required hint="仅作样式参考，不代表真实业务功能">
        <el-input model-value="助浴服务（示例）" readonly />
      </HcFormItem>
      <div class="hc-row">
        <HcButton type="primary" @click="dialogVisible = true">打开弹窗</HcButton>
        <HcButton type="primary" plain>次要按钮</HcButton>
      </div>
    </HcCard>

    <HcCard title="填写约定">
      <ul class="hc-list">
        <li>只在 <code>views/s1/</code> 与 <code>api/s1/</code> 内新增业务文件，不改公共层与其他端目录。</li>
        <li>颜色、圆角、间距、字号只用主题变量（<code>--hc-*</code>），不写死色值。</li>
        <li>按钮、卡片、表单项、状态标签、弹窗统一使用 <code>Hc*</code> 公共组件。</li>
        <li>路由在 <code>src/router/modules/s1.js</code> 登记，由组长维护。</li>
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
