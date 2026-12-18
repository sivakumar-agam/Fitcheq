import { createRouter, createWebHistory } from 'vue-router'
import { session } from './lib/api'

const router = createRouter({
  history: createWebHistory(),
  routes: [
    { path: '/login', component: () => import('./views/LoginView.vue'), meta: { public: true } },
    { path: '/invite/:token', component: () => import('./views/InviteView.vue'), meta: { public: true } },
    {
      path: '/',
      component: () => import('./components/AppShell.vue'),
      children: [
        { path: '', component: () => import('./views/DashboardView.vue') },
        { path: 'gyms', component: () => import('./views/GymsView.vue') },
        { path: 'gyms/new', component: () => import('./views/GymOnboardView.vue') },
        { path: 'gyms/:id', component: () => import('./views/GymDetailView.vue') },
        { path: 'invoices', component: () => import('./views/InvoicesView.vue') },
        { path: 'plans', component: () => import('./views/PlansView.vue') },
        { path: 'settings', component: () => import('./views/SettingsView.vue') },
        { path: 'apps', component: () => import('./views/AppsView.vue') },
        { path: 'admins', component: () => import('./views/AdminsView.vue') },
        { path: 'audit', component: () => import('./views/AuditView.vue') },
      ],
    },
    { path: '/:rest(.*)*', redirect: '/' },
  ],
})

router.beforeEach((to) => {
  if (!to.meta.public && !session.admin) return { path: '/login', query: to.fullPath === '/' ? {} : { next: to.fullPath } }
  if (to.path === '/login' && session.admin) return '/'
})

export default router
