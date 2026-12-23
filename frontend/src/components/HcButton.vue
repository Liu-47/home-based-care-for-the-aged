<script setup>
defineProps({
  type: { type: String, default: 'primary' },
  size: { type: String, default: 'default' },
  plain: { type: Boolean, default: false },
  block: { type: Boolean, default: false },
  disabled: { type: Boolean, default: false },
})
</script>

<template>
  <el-button
    class="hc-btn"
    :class="{ 'hc-btn--block': block }"
    :type="type === 'default' ? '' : type"
    :size="size"
    :plain="plain"
    :disabled="disabled"
  >
    <slot />
  </el-button>
</template>

<style scoped>
.hc-btn {
  min-height: var(--hc-btn-height);
  padding: 0 var(--hc-space-4);
  border-radius: var(--hc-radius-md);
  font-size: var(--hc-font-size-base);
}

.hc-btn--block {
  display: flex;
  width: 100%;
}
</style>
