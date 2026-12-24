<template>
  <main class="flex min-h-screen flex-col items-center justify-center p-6 text-center">
    <h1 class="text-3xl font-bold text-blue-900">Newbie DeTAXtive</h1>
    <p class="mt-2 text-slate-600">หน้าแรก / ใบสมัครงาน / จดหมายมอบภารกิจ (Branch: Newbie-detaxtive-Gameplay)</p>
    <div class="mt-6 flex flex-wrap justify-center gap-3">
      <RouterLink to="/tutorial" class="rounded-lg bg-blue-700 px-4 py-2 text-white">บทฝึกสอน</RouterLink>
      <RouterLink to="/play" class="rounded-lg bg-amber-500 px-4 py-2 text-white">หน้าเกมหลัก</RouterLink>
      <RouterLink to="/summary" class="rounded-lg bg-emerald-600 px-4 py-2 text-white">สรุปผล</RouterLink>
      <RouterLink to="/display" class="rounded-lg bg-slate-700 px-4 py-2 text-white">จอ TV</RouterLink>
      <RouterLink to="/admin/login" class="rounded-lg bg-slate-900 px-4 py-2 text-white">Back Office</RouterLink>
    </div>
  </main>
</template>
