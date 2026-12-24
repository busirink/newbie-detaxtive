import { createRouter, createWebHistory, type RouteRecordRaw } from 'vue-router'

const routes: RouteRecordRaw[] = [
  // Front-End: หน้าเกม (Branch: Newbie-detaxtive-Gameplay)
  {
    path: '/',
    name: 'onboarding',
    component: () => import('@/views/OnboardingView.vue'),
  },
  {
    path: '/tutorial',
    name: 'tutorial',
    component: () => import('@/views/TutorialView.vue'),
  },
  {
    path: '/play',
    name: 'play',
    component: () => import('@/views/GameView.vue'),
  },
  {
    path: '/summary',
    name: 'summary',
    component: () => import('@/views/SummaryView.vue'),
  },

  // Front-End: หน้าจอ TV (Branch: Newbie-detaxtive-Display)
  {
    path: '/display',
    name: 'display',
    component: () => import('@/views/DisplayBoardView.vue'),
  },

  // Front-End: Back Office (Branch: Newbie-detaxtive-Back-office)
  {
    path: '/admin/login',
    name: 'admin-login',
    component: () => import('@/views/admin/AdminLoginView.vue'),
  },
  {
    path: '/admin',
    component: () => import('@/views/admin/AdminLayout.vue'),
    redirect: '/admin/dashboard',
    meta: { requiresAuth: true },
    children: [
      {
        path: 'dashboard',
        name: 'admin-dashboard',
        component: () => import('@/views/admin/DashboardView.vue'),
      },
      {
        path: 'users',
        name: 'admin-users',
        component: () => import('@/views/admin/UsersView.vue'),
      },
      {
        path: 'display',
        name: 'admin-display',
        component: () => import('@/views/admin/DisplayControlView.vue'),
      },
      {
        path: 'cases',
        name: 'admin-cases',
        component: () => import('@/views/admin/CasesView.vue'),
      },
      {
        path: 'cases/new',
        name: 'admin-cases-new',
        component: () => import('@/views/admin/CaseFormView.vue'),
      },
      {
        path: 'cases/:id',
        name: 'admin-cases-detail',
        component: () => import('@/views/admin/CaseDetailView.vue'),
      },
      {
        path: 'cases/:id/edit',
        name: 'admin-cases-edit',
        component: () => import('@/views/admin/CaseFormView.vue'),
      },
      {
        path: 'checklists',
        name: 'admin-checklists',
        component: () => import('@/views/admin/ChecklistsView.vue'),
      },
      {
        path: 'settings',
        name: 'admin-settings',
        component: () => import('@/views/admin/SettingsView.vue'),
      },
    ],
  },
]

const router = createRouter({
  history: createWebHistory(),
  routes,
})

// NOTE: Auth guard will be connected to Supabase Auth in Back-Office branch.

export default router
