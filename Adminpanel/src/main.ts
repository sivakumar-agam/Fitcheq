import { createApp } from 'vue'
import './style.css'
import './glass.css'
import App from './App.vue'
import { restoreSession } from './lib/api'
import router from './router'

const saved = localStorage.getItem('fitcheq.admin.theme')
document.documentElement.dataset.theme = saved ?? (matchMedia('(prefers-color-scheme: dark)').matches ? 'dark' : 'light')

// The session is restored before the first route is resolved, so a reload never flashes the sign-in page.
void restoreSession().then(() => createApp(App).use(router).mount('#app'))
