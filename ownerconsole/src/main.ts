import { createApp } from 'vue'
import './figma/theme.css'
import App from './App.vue'
import { restoreSession } from './lib/api'
import router from './router'

document.documentElement.dataset.theme = 'dark'

// Restore the session before the first route resolves, so a reload never flashes the sign-in page.
void restoreSession().then(() => createApp(App).use(router).mount('#app'))
