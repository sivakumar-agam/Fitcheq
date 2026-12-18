import { createApp } from 'vue'
import './style.css'
import './glass.css'
import App from './App.vue'
import { restoreSession } from './lib/api'
import router from './router'

const saved = localStorage.getItem('fitcheq.console.theme')
document.documentElement.dataset.theme = saved ?? (matchMedia('(prefers-color-scheme: dark)').matches ? 'dark' : 'light')

// Restore the session before the first route resolves, so a reload never flashes the sign-in page.
void restoreSession().then(() => createApp(App).use(router).mount('#app'))
