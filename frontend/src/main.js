import { createApp } from 'vue'
import ElementPlus from 'element-plus'
import zhCn from 'element-plus/es/locale/lang/zh-cn'
import 'element-plus/dist/index.css'
import './styles/index.css'
import App from './App.vue'
import router from './router'
import HcComponents from './components'
import { permission } from './directives/permission'

const app = createApp(App)
app.use(ElementPlus, { locale: zhCn })
app.use(HcComponents)
app.directive('permission', permission)
app.use(router)
app.mount('#app')
