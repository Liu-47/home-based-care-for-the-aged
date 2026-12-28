<script setup>
import { onBeforeUnmount, reactive, ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { ElMessage } from 'element-plus'
import { login, sendCode } from '@/api/common/auth'
import { setAuth } from '@/utils/auth'

const route = useRoute()
const router = useRouter()

const form = reactive({ phone: '', code: '' })
const sending = ref(false)
const submitting = ref(false)
const countdown = ref(0)
const mockCode = ref('')
let timer = null

const demoAccounts = [
  { phone: '13900009001', label: '长者（S1）' },
  { phone: '13900009002', label: '家属（S1）' },
  { phone: '13900009003', label: '护工（S2）' },
  { phone: '13900009004', label: '调度员（S3）' },
  { phone: '13900009005', label: '机构管理员·晴川（S3）' },
  { phone: '13900009006', label: '社区专员（S3）' },
  { phone: '13900009007', label: '财务（S3）' },
  { phone: '13900009008', label: '监管（S3）' },
  { phone: '13900009009', label: '运维（S3）' },
  { phone: '13900009010', label: '机构管理员·青禾（S3）' },
]

function validatePhone() {
  if (!/^1\d{10}$/.test(form.phone)) {
    ElMessage.warning('请输入 11 位手机号')
    return false
  }
  return true
}

function startCountdown() {
  countdown.value = 60
  timer = setInterval(() => {
    countdown.value -= 1
    if (countdown.value <= 0) {
      clearInterval(timer)
      timer = null
      countdown.value = 0
    }
  }, 1000)
}

onBeforeUnmount(() => {
  if (timer) {
    clearInterval(timer)
  }
})

function pickDemo(item) {
  form.phone = item.phone
  form.code = ''
  mockCode.value = ''
}

async function handleSendCode() {
  if (sending.value || countdown.value > 0 || !validatePhone()) {
    return
  }
  sending.value = true
  try {
    const data = await sendCode(form.phone)
    startCountdown()
    if (data && data.mockCode) {
      mockCode.value = data.mockCode
      form.code = data.mockCode
      ElMessage.success('演示环境验证码已自动填入')
    } else {
      ElMessage.success('验证码已发送，请注意查收')
    }
  } catch (e) {
    // 错误提示已由 request 拦截器统一弹出
  } finally {
    sending.value = false
  }
}

async function handleLogin() {
  if (submitting.value || !validatePhone()) {
    return
  }
  if (!form.code) {
    ElMessage.warning('请输入验证码')
    return
  }
  submitting.value = true
  try {
    const data = await login({ phone: form.phone, code: form.code })
    setAuth({ token: data.token, user: data.user, permissions: data.permissions })
    ElMessage.success(`欢迎，${data.user.name}`)
    const redirect = route.query.redirect
    const target = typeof redirect === 'string' && redirect.startsWith('/') && redirect !== '/login'
      ? redirect
      : `/${data.user.end}`
    router.replace(target)
  } catch (e) {
    // 错误提示已由 request 拦截器统一弹出
  } finally {
    submitting.value = false
  }
}
</script>

<template>
  <div class="hc-login">
    <div class="hc-login__panel">
      <div class="hc-login__brand">居家养老管理系统</div>
      <p class="hc-login__desc">
        手机号 + 验证码登录，按账号角色自动进入对应端：长者 / 家属进入 S1，护工进入 S2，社区 / 机构 / 财务 / 监管 / 运维进入 S3。
      </p>

      <form class="hc-login__form" @submit.prevent="handleLogin">
        <HcFormItem label="手机号" required>
          <el-input
            v-model.trim="form.phone"
            class="hc-login__input"
            maxlength="11"
            inputmode="numeric"
            autocomplete="tel"
            placeholder="请输入 11 位手机号"
          />
        </HcFormItem>
        <HcFormItem label="验证码" required>
          <div class="hc-login__code-row">
            <el-input
              v-model.trim="form.code"
              class="hc-login__input hc-login__code-input"
              maxlength="6"
              inputmode="numeric"
              autocomplete="one-time-code"
              placeholder="6 位验证码"
            />
            <HcButton
              class="hc-login__code-btn"
              type="default"
              plain
              :disabled="sending || countdown > 0"
              @click="handleSendCode"
            >
              {{ countdown > 0 ? `${countdown}s 后重发` : '获取验证码' }}
            </HcButton>
          </div>
        </HcFormItem>

        <p v-if="mockCode" class="hc-login__mock">演示环境验证码：{{ mockCode }}（已自动填入，5 分钟内有效）</p>

        <div class="hc-login__actions">
          <HcButton type="primary" block :disabled="submitting" @click="handleLogin">
            {{ submitting ? '登录中…' : '登录' }}
          </HcButton>
        </div>
      </form>

      <details class="hc-login__demo">
        <summary>演示账号（点击填入手机号，详见 sql/README.md）</summary>
        <div class="hc-login__demo-list">
          <button
            v-for="item in demoAccounts"
            :key="item.phone"
            type="button"
            class="hc-login__demo-item"
            :class="{ 'is-active': form.phone === item.phone }"
            @click="pickDemo(item)"
          >
            <span class="hc-login__demo-role">{{ item.label }}</span>
            <span class="hc-login__demo-phone">{{ item.phone }}</span>
          </button>
        </div>
      </details>
    </div>
  </div>
</template>

<style scoped>
.hc-login {
  display: flex;
  align-items: center;
  justify-content: center;
  min-height: 100vh;
  padding: var(--hc-space-5) var(--hc-space-4);
  background: var(--hc-color-bg-page);
  color: var(--hc-color-text-primary);
  font-size: var(--hc-font-size-lg);
}

.hc-login__panel {
  width: 100%;
  max-width: 480px;
  padding: var(--hc-space-6) var(--hc-space-5);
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
  font-size: var(--hc-font-size-base);
  line-height: 1.7;
}

.hc-login__form {
  margin-top: var(--hc-space-5);
}

.hc-login__input :deep(.el-input__wrapper) {
  min-height: var(--hc-touch-min);
  padding: 0 var(--hc-space-4);
  border-radius: var(--hc-radius-md);
}

.hc-login__input :deep(.el-input__inner) {
  height: var(--hc-touch-min);
  font-size: var(--hc-font-size-lg);
}

.hc-login__code-row {
  display: flex;
  gap: var(--hc-space-3);
}

.hc-login__code-input {
  flex: 1;
  min-width: 0;
}

.hc-login__code-btn {
  flex: none;
  min-width: 136px;
  min-height: var(--hc-touch-min);
  font-size: var(--hc-font-size-base);
}

.hc-login__mock {
  margin: calc(var(--hc-space-2) * -1) 0 var(--hc-space-3);
  padding: var(--hc-space-2) var(--hc-space-3);
  border-radius: var(--hc-radius-md);
  background: var(--hc-color-success-soft);
  color: var(--hc-color-success);
  font-size: var(--hc-font-size-base);
}

.hc-login__actions :deep(.hc-btn) {
  min-height: var(--hc-touch-min);
  font-size: var(--hc-font-size-lg);
}

.hc-login__demo {
  margin-top: var(--hc-space-5);
  padding-top: var(--hc-space-4);
  border-top: 1px solid var(--hc-color-border);
  font-size: var(--hc-font-size-base);
  color: var(--hc-color-text-secondary);
}

.hc-login__demo summary {
  min-height: var(--hc-touch-min);
  padding: var(--hc-space-2) 0;
  line-height: 1.6;
  cursor: pointer;
}

.hc-login__demo-list {
  display: grid;
  grid-template-columns: repeat(auto-fit, minmax(200px, 1fr));
  gap: var(--hc-space-2);
  margin-top: var(--hc-space-2);
}

.hc-login__demo-item {
  display: flex;
  flex-direction: column;
  align-items: flex-start;
  gap: 2px;
  min-height: var(--hc-touch-min);
  padding: var(--hc-space-2) var(--hc-space-3);
  border: 1px solid var(--hc-color-border);
  border-radius: var(--hc-radius-md);
  background: var(--hc-color-bg-card);
  font-family: inherit;
  text-align: left;
  cursor: pointer;
}

.hc-login__demo-item.is-active,
.hc-login__demo-item:hover {
  border-color: var(--hc-color-primary);
  background: var(--hc-color-primary-soft);
}

.hc-login__demo-role {
  font-size: var(--hc-font-size-base);
  color: var(--hc-color-text-primary);
}

.hc-login__demo-phone {
  font-size: var(--hc-font-size-sm);
  color: var(--hc-color-text-secondary);
}
</style>
