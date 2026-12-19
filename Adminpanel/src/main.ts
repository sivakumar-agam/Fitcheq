import { createApp } from 'vue'
import './theme.css'
import App from './App.vue'
import { restoreSession } from './lib/api'
import router from './router'

// The session is restored before the first route is resolved, so a reload never flashes the sign-in page.
void restoreSession().then(() => createApp(App).use(router).mount('#app'))
