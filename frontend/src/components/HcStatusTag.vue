<script setup>
defineProps({
  type: { type: String, default: 'primary' },
  text: { type: String, default: '' },
})
</script>

<template>
  <span class="hc-tag" :class="`hc-tag--${type}`"><slot>{{ text }}</slot></span>
</template>

<style scoped>
.hc-tag {
  display: inline-flex;
  align-items: center;
  padding: 2px 10px;
  border-radius: var(--hc-radius-pill);
  font-size: var(--hc-font-size-sm);
  line-height: 1.6;
  white-space: nowrap;
}

.hc-tag--primary {
  color: var(--hc-color-primary);
  background: var(--hc-color-primary-soft);
}

.hc-tag--success {
  color: var(--hc-color-success);
  background: var(--hc-color-success-soft);
}

.hc-tag--warning {
  color: var(--hc-color-warning);
  background: var(--hc-color-warning-soft);
}

.hc-tag--danger {
  color: var(--hc-color-danger);
  background: var(--hc-color-danger-soft);
}

.hc-tag--info {
  color: var(--hc-color-info);
  background: var(--hc-color-info-soft);
}
</style>
