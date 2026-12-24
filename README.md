# Newbie DeTAXtive

เกมจำลองบทบาทนักสืบภาษีฝึกงาน ช่วยลูกความตัดสินคดีว่า **"ต้องเสียภาษีหรือไม่"** พร้อมระบบจอแสดงผล (Display Board TV) และระบบจัดการหลังบ้าน (Back Office)

## วัตถุประสงค์การเรียนรู้ (Learning Objectives)
1. **แยกออกระหว่าง “ยื่นภาษี” กับ “เสียภาษี”** — ทุกคนต้องยื่นแบบตามแนวคิด Negative Income Tax ปี 2570 แต่จะเสียภาษีจริงก็ต่อเมื่อเงินได้สุทธิเกิน 150,000 บาท/ปี
2. **เข้าใจวิธีคิดเงินได้สุทธิก่อนตัดสินว่าต้องเสียภาษีหรือไม่** — หักค่าใช้จ่าย (รวมกรณีรายได้หลายทาง) และค่าลดหย่อนผ่านการ์ดหลักฐาน 3 ใบ ก่อนเทียบธงแดง 150,000 บาท
3. **รู้แนวทางการจัดการภาษีเบื้องต้นตามสายอาชีพ** — ประเภทเงินได้ เอกสาร/สิทธิหักลดหย่อน แบบฟอร์ม และกำหนดเวลายื่นแบบผ่านหน้าเฉลยและเช็คลิสต์

> **ประโยคจำกลับบ้าน:** “รายได้เกินแสนห้า อย่าเพิ่งตกใจ — หักครบแล้วค่อยดูว่าเลยธงแดงไหม!”

## Tech Stack
- **Frontend:** Vue 3 + Vite + TypeScript + Tailwind CSS + Pinia + Vue Router
- **Gameplay Engine:** Phaser.io
- **Charts / Export:** Chart.js (`vue-chartjs`), `html-to-image`
- **Backend:** Supabase (PostgreSQL 8 tables, RPC, RLS, Auth, Storage, Realtime)
- **Testing:** Vitest

## Quick Start
```bash
npm install
cp .env.example .env   # กรอก Supabase URL และ Anon Key ของโปรเจกต์
npm run dev            # รันโหมดพัฒนา
npm test               # รัน Unit Tests
npm run build          # ตรวจสอบ TypeScript + Build
```

## โครงสร้าง Branch ของทีม
- `main` — โค้ดพร้อม Deploy / ขึ้นหน้างานเท่านั้น (ห้ามแก้ตรง)
- `Newbie-detaxtive-Develop` — โครงตั้งต้นและ branch รวมงานหลัก
- `Newbie-detaxtive-Gameplay` — `src/views/` (Onboarding, Tutorial, Game, Summary), `src/game/`, `src/components/`
- `Newbie-detaxtive-Back-office` — `src/views/admin/`
- `Newbie-detaxtive-Display` — `src/views/DisplayBoardView.vue`, `src/lib/displayQueue.ts`

## เอกสารโครงการ
- [สเปกฉบับปรับปรุง (Full Spec)](docs/spec-updated.md)
- [แผนการพัฒนา (Implementation Plan)](docs/implementation-plan.md)
- `supabase/migrations/0001_schema.sql` — ตารางทั้ง 8 ตาราง + RLS
- `supabase/migrations/0002_rpc.sql` — RPC คำนวณภาษี/สุ่ม 5 เคส/ตรวจคำตอบ/รายงานตัว/Display
- `supabase/seed.sql` — ตั้งค่าโพยนักสืบกลาง + เช็คลิสต์ตัวอย่าง + Pilot 5 เคส
