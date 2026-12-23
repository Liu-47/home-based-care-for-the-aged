<script setup>
defineProps({
  label: { type: String, default: '' },
  required: { type: Boolean, default: false },
  hint: { type: String, default: '' },
})
</script>

<template>
  <div class="hc-form-item">
    <label v-if="label" class="hc-form-item__label">
      <span v-if="required" class="hc-form-item__required">*</span>{{ label }}
    </label>
    <div class="hc-form-item__control"><slot /></div>
    <p v-if="hint" class="hc-form-item__hint">{{ hint }}</p>
  </div>
</template>

<style scoped>
.hc-form-item {
  margin-bottom: var(--hc-space-4);
}

.hc-form-item__label {
  display: block;
  margin-bottom: var(--hc-space-2);
  font-size: var(--hc-font-size-base);
  font-weight: 600;
  color: var(--hc-color-text-primary);
}

.hc-form-item__required {
  margin-right: 4px;
  color: var(--hc-color-danger);
}

.hc-form-item__hint {
  margin-top: var(--hc-space-1);
  font-size: var(--hc-font-size-sm);
  color: var(--hc-color-text-secondary);
}
</style>
