import { createRouter, createWebHistory } from 'vue-router'
import { session } from './lib/api'

/** Where each role lands. Owners, admins and accountants see the business overview; trainers see their day. */
const home = () => {
  const role = session.me?.role
  if (role === 'trainer') return '/today'
  if (role === 'receptionist') return '/members'
  return '/overview'
}

const router = createRouter({
  history: createWebHistory(),
  routes: [
    { path: '/login', component: () => import('./views/LoginView.vue'), meta: { public: true } },
    { path: '/invite/:token', component: () => import('./views/InviteView.vue'), meta: { public: true } },
    {
      path: '/',
      component: () => import('./components/AppShell.vue'),
      children: [
        { path: '', redirect: home },
        { path: 'overview', component: () => import('./views/OverviewView.vue') },
        { path: 'today', component: () => import('./views/TodayView.vue') },
        { path: 'members', component: () => import('./views/MembersView.vue') },
        { path: 'members/:id', component: () => import('./views/MemberDetailView.vue') },
        { path: 'clients', component: () => import('./views/ClientsView.vue') },
        { path: 'trainers', component: () => import('./views/TrainersView.vue') },
        { path: 'staff', component: () => import('./views/StaffView.vue') },
        { path: 'fees', component: () => import('./views/FeePlansView.vue') },
        { path: 'gym', component: () => import('./views/GymView.vue') },
        { path: 'facilities', component: () => import('./views/FacilitiesView.vue') },
        { path: 'posts', component: () => import('./views/PostsView.vue') },
        { path: 'requests', component: () => import('./views/RequestsView.vue') },
        { path: 'library', component: () => import('./views/LibraryView.vue') },
      ],
    },
    { path: '/:rest(.*)*', redirect: '/' },
  ],
})

router.beforeEach((to) => {
  if (!to.meta.public && !session.me) return { path: '/login', query: to.fullPath === '/' ? {} : { next: to.fullPath } }
  if (to.path === '/login' && session.me) return '/'
})

export default router
