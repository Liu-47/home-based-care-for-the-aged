<script setup>
import { ref } from 'vue'

const clicked = ref(false)
</script>

<template>
  <div class="hc-page">
    <HcCard title="样板页 · 护工工作台">
      <p class="hc-muted">
        这是组长提供的 S2 样板页，成员B 可参照本页写法，在 views/s2/ 新增真实业务页面并替换样板。
        移动端 H5 默认 18px 正文、≥48px 触控按钮，适合大字单手操作。
      </p>
      <div class="hc-row">
        <HcStatusTag type="warning" text="待接单" />
        <HcStatusTag type="primary" text="待上门" />
        <HcStatusTag type="success" text="服务中" />
      </div>
      <HcFormItem class="hc-mt-3" label="示例工单" hint="卡片 + 大按钮 + 状态标签，便于单手快速操作">
        <p>示例长者 · 助浴服务 · 今日 14:00—15:00</p>
      </HcFormItem>
      <HcButton type="primary" block @click="clicked = true">大按钮示例（≥48px）</HcButton>
      <p v-if="clicked" class="hc-muted hc-mt-3">按钮已点击（仅样式演示，无业务逻辑）。</p>
    </HcCard>

    <HcCard title="填写约定">
      <ul class="hc-list">
        <li>只在 <code>views/s2/</code> 与 <code>api/s2/</code> 内新增业务文件，不改公共层与其他端目录。</li>
        <li>颜色、圆角、间距、字号只用主题变量（<code>--hc-*</code>），不写死色值。</li>
        <li>签到、服务记录等页面需考虑弱网离线暂存与补传（见报告 NFR-06）。</li>
        <li>路由在 <code>src/router/modules/s2.js</code> 登记，由组长维护。</li>
      </ul>
    </HcCard>
  </div>
</template>
