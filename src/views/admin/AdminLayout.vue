<template>
  <div class="flex min-h-screen">
    <aside class="w-64 bg-slate-900 p-4 text-slate-100">
      <h2 class="mb-4 text-lg font-bold">Newbie DeTAXtive Admin</h2>
      <nav class="space-y-4 text-sm">
        <div>
          <p class="mb-1 text-xs uppercase text-slate-400">แดชบอร์ด</p>
          <RouterLink to="/admin/dashboard" class="block rounded px-2 py-1 hover:bg-slate-800">ภาพรวมแดชบอร์ด</RouterLink>
        </div>
        <div>
          <p class="mb-1 text-xs uppercase text-slate-400">ข้อมูลผู้ใช้</p>
          <RouterLink to="/admin/users" class="block rounded px-2 py-1 hover:bg-slate-800">ภาพรวมข้อมูลผู้ใช้</RouterLink>
          <RouterLink to="/admin/display" class="block rounded px-2 py-1 hover:bg-slate-800">บอร์ดนักสืบหน้าใหม่ (Display)</RouterLink>
        </div>
        <div>
          <p class="mb-1 text-xs uppercase text-slate-400">เนื้อหาเกม</p>
          <RouterLink to="/admin/cases" class="block rounded px-2 py-1 hover:bg-slate-800">จัดการเนื้อหาเคส</RouterLink>
          <RouterLink to="/admin/checklists" class="block rounded px-2 py-1 hover:bg-slate-800">จัดการเนื้อหาเช็คลิสต์</RouterLink>
          <RouterLink to="/admin/settings" class="block rounded px-2 py-1 hover:bg-slate-800">ตั้งค่าโพยนักสืบกลาง</RouterLink>
        </div>
      </nav>
    </aside>
    <main class="flex-1 bg-slate-50 p-6">
      <RouterView />
    </main>
  </div>
</template>
