<script setup>
import { useRouter } from 'vue-router'

const router = useRouter()

const entries = [
  { role: 's1', title: 'S1 服务申请与档案端', desc: '长者 / 家属 · 移动端 H5（适老大字版）', tag: '成员A 负责' },
  { role: 's2', title: 'S2 服务履约端', desc: '护工 / 服务人员 · 移动端 H5（大字单手）', tag: '成员B 负责' },
  { role: 's3', title: 'S3 运营与监管端', desc: '社区 / 街道 / 机构 / 财务 · PC 后台', tag: '成员C 负责' },
]

function enter(role) {
  localStorage.setItem('hc_role', role)
  router.push(`/${role}`)
}
</script>

<template>
  <div class="hc-login">
    <div class="hc-login__panel">
      <div class="hc-login__brand">居家养老管理系统</div>
      <p class="hc-login__desc">
        项目框架演示入口：选择一个端进入对应布局的样板页，用于确认三端视图、主题样式与公共组件。
        本页为占位登录（localStorage 记录角色），正式 JWT 登录鉴权由组长接入后替换。
      </p>

      <div class="hc-login__cards">
        <button v-for="item in entries" :key="item.role" type="button" class="hc-login__card" @click="enter(item.role)">
          <span class="hc-login__role">{{ item.title }}</span>
          <span class="hc-login__sub">{{ item.desc }}</span>
          <span class="hc-login__tag">{{ item.tag }}</span>
        </button>
      </div>
    </div>
  </div>
</template>

<style scoped>
.hc-login {
  display: flex;
  align-items: center;
  justify-content: center;
  min-height: 100vh;
  padding: var(--hc-space-5);
  background: var(--hc-color-bg-page);
}

.hc-login__panel {
  width: 100%;
  max-width: 960px;
  padding: var(--hc-space-6);
  border-radius: var(--hc-radius-lg);
  background: var(--hc-color-bg-card);
  box-shadow: var(--hc-shadow-card);
}

.hc-login__brand {
  font-size: 28px;
  font-weight: 700;
  color: var(--hc-color-text-primary);
}

.hc-login__desc {
  margin-top: var(--hc-space-2);
  color: var(--hc-color-text-secondary);
  line-height: 1.7;
}

.hc-login__cards {
  display: grid;
  grid-template-columns: repeat(auto-fit, minmax(240px, 1fr));
  gap: var(--hc-space-4);
  margin-top: var(--hc-space-5);
}

.hc-login__card {
  display: flex;
  flex-direction: column;
  align-items: flex-start;
  gap: var(--hc-space-2);
  padding: var(--hc-space-4);
  border: 1px solid var(--hc-color-border);
  border-radius: var(--hc-radius-lg);
  background: var(--hc-color-bg-card);
  font-family: inherit;
  text-align: left;
  cursor: pointer;
  transition: border-color 0.2s, box-shadow 0.2s, transform 0.2s;
}

.hc-login__card:hover {
  border-color: var(--hc-color-primary);
  box-shadow: var(--hc-shadow-card);
  transform: translateY(-2px);
}

.hc-login__role {
  font-size: var(--hc-font-size-lg);
  font-weight: 600;
  color: var(--hc-color-text-primary);
}

.hc-login__sub {
  font-size: var(--hc-font-size-sm);
  color: var(--hc-color-text-secondary);
  line-height: 1.6;
}

.hc-login__tag {
  margin-top: var(--hc-space-1);
  padding: 2px 10px;
  border-radius: var(--hc-radius-pill);
  background: var(--hc-color-primary-soft);
  color: var(--hc-color-primary);
  font-size: var(--hc-font-size-xs);
}
</style>
