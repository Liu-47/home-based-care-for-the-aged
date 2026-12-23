<script setup>
defineProps({
  title: { type: String, default: '' },
})
</script>

<template>
  <section class="hc-card">
    <header v-if="title || $slots.extra" class="hc-card__header">
      <h3 class="hc-card__title">{{ title }}</h3>
      <div v-if="$slots.extra" class="hc-card__extra"><slot name="extra" /></div>
    </header>
    <div class="hc-card__body"><slot /></div>
  </section>
</template>

<style scoped>
.hc-card {
  padding: var(--hc-space-4);
  border-radius: var(--hc-radius-lg);
  background: var(--hc-color-bg-card);
  box-shadow: var(--hc-shadow-card);
}

.hc-card + .hc-card {
  margin-top: var(--hc-space-4);
}

.hc-card__header {
  display: flex;
  align-items: center;
  justify-content: space-between;
  margin-bottom: var(--hc-space-3);
}

.hc-card__title {
  margin: 0;
  font-size: var(--hc-font-size-lg);
  font-weight: 600;
  color: var(--hc-color-text-primary);
}

.hc-card__body {
  font-size: var(--hc-font-size-base);
  color: var(--hc-color-text-primary);
}
</style>
