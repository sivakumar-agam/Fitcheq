import { createRouter, createWebHistory } from 'vue-router'
import HomeView from './views/HomeView.vue'

const router = createRouter({
  history: createWebHistory(),
  routes: [
    { path: '/', name: 'home', component: HomeView },
    { path: '/signup', name: 'signup', component: () => import('./views/SignupView.vue') },
    { path: '/thanks', name: 'thanks', component: () => import('./views/ThanksView.vue') },
    { path: '/terms', name: 'terms', component: () => import('./views/LegalView.vue'), props: { slug: 'terms' } },
    { path: '/privacy', name: 'privacy', component: () => import('./views/LegalView.vue'), props: { slug: 'privacy' } },
    { path: '/data-policy', name: 'data-policy', component: () => import('./views/LegalView.vue'), props: { slug: 'data-policy' } },
    { path: '/:pathMatch(.*)*', redirect: '/' },
  ],
  scrollBehavior(to, _from, savedPosition) {
    if (savedPosition) return savedPosition
    if (to.hash) {
      const reduceMotion =
        typeof window !== 'undefined' && window.matchMedia('(prefers-reduced-motion: reduce)').matches
      return { el: to.hash, top: 88, behavior: reduceMotion ? 'auto' : 'smooth' }
    }
    return { top: 0 }
  },
})

export default router
