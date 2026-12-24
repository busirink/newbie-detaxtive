-- Newbie DeTAXtive — Pilot Seed Data
-- Includes:
--   - Global game_settings (singleton id = 1)
--   - 1 sample checklist group ('ฟรีแลนซ์', 7 items)
--   - 5 Pilot cases (including Case 1 ก้อง 105,000 THB & 1 multi-income case)
-- NOTE: Fill in the remaining cases C06–C15 and 5 checklist groups after law lecturer review.

insert into public.game_settings (
  id,
  cheat_sheet_text,
  tax_bracket_image_url,
  nit_policy_text,
  reference_text,
  tax_threshold
)
values (
  1,
  E'สูตรคำนวณ: เงินได้สุทธิ = รายได้ทั้งปี − ค่าใช้จ่าย − ค่าลดหย่อน\nธงแดง = 150,000 บาท\n• เงินได้สุทธิไม่เกิน 150,000 บาท = ไม่ต้องเสียภาษี\n• เงินได้สุทธิเกิน 150,000 บาท = เสียภาษีตามอัตราขั้นบันได',
  null,
  'ตามนโยบาย Negative Income Tax ปี 2570 ประชาชนทุกคนต้องยื่นแบบแสดงรายได้',
  '*อ้างอิงเนื้อหาจากข้อมูลของกรมสรรพากร (www.rd.go.th) จัดทำขึ้นเพื่อประโยชน์ในการศึกษาเท่านั้น*',
  150000
)
on conflict (id) do update set
  cheat_sheet_text = excluded.cheat_sheet_text,
  nit_policy_text = excluded.nit_policy_text,
  reference_text = excluded.reference_text,
  tax_threshold = excluded.tax_threshold;

do $$
declare
  v_grp_freelance uuid;
  v_c01 uuid;
  v_c02 uuid;
  v_c03 uuid;
  v_c04 uuid;
  v_c05 uuid;
begin
  -- Checklist Group 1: ฟรีแลนซ์ (7 items max)
  insert into public.checklist_groups (name) values ('ฟรีแลนซ์')
  on conflict (name) do update set name = excluded.name
  returning id into v_grp_freelance;

  delete from public.checklist_items where group_id = v_grp_freelance;
  insert into public.checklist_items (group_id, step_number, content, sort_order) values
    (v_grp_freelance, 1, 'ตามนโยบาย Negative Income Tax (ปี 2570) ทุกคนต้องยื่นแบบภาษี', 1),
    (v_grp_freelance, 1, 'ถ้าเงินได้สุทธิเกิน 150,000 บาท/ปี จึงต้องเสียภาษี', 2),
    (v_grp_freelance, 1, 'รู้ประเภทเงินได้ -> รายได้จากงานฟรีแลนซ์คือ เงินได้ประเภทที่ 2 (40(2))', 3),
    (v_grp_freelance, 2, 'เก็บใบ 50 ทวิ ทุกใบที่โดนหัก ณ ที่จ่าย 3% ใช้เป็นเครดิตภาษีขอเงินคืน', 1),
    (v_grp_freelance, 2, 'หักค่าใช้จ่ายเหมา 50% ได้สูงสุดไม่เกิน 100,000 บาท', 2),
    (v_grp_freelance, 3, 'ยื่นภาษีประจำปีด้วยแบบ ภ.ง.ด.90 ช่วง ม.ค. - มี.ค. ของทุกปี', 1),
    (v_grp_freelance, 3, 'ยื่นผ่านช่องทางออนไลน์ของกรมสรรพากร ได้ถึง 8 เม.ย.', 2);

  -- C01: ก้อง (Case 1 canonical question — non-taxable from start)
  insert into public.cases (
    case_code, client_name, client_age, client_occupation, checklist_group_id,
    question, tax_form, tax_explanation, filing_reason
  ) values (
    'C01', 'ก้อง', 22, 'นักศึกษาปี 4 และรับสอนพิเศษออนไลน์', v_grp_freelance,
    'ปีนี้ทั้งปีสอนได้ 105,000 บาท ต้องเสียภาษีไหมครับ?', 'ภ.ง.ด.90',
    'ไม่ต้องเสียภาษี เพราะรายได้เริ่มต้น 105,000 บาท และหลังหักค่าใช้จ่ายเหมา 50% (52,500 บาท) กับค่าลดหย่อนโสด 60,000 บาท เหลือเงินได้สุทธิ 0 บาท ซึ่งไม่เกิน 150,000 บาท',
    'ในเคสนี้ต้องยื่นแบบ ภ.ง.ด.90 เพราะเป็นฟรีแลนซ์ เงินได้ประเภท 40(2)'
  ) returning id into v_c01;

  insert into public.case_income_sources (case_id, income_type, gross_amount, calc_mode, calc_rate, expense_cap_group, sort_order)
  values (v_c01, '40(2)', 105000, 'percent', 50, '40_1_2', 1);

  insert into public.evidences (case_id, slot_order, category, title, description, deduction_amount) values
    (v_c01, 1, 'expense', 'ค่าใช้จ่ายเหมา 50%', 'เงินได้ 40(2) หักค่าใช้จ่ายเหมาได้ 50% สูงสุดไม่เกิน 100,000 บาท (52,500 บาท)', 0),
    (v_c01, 2, 'personal_allowance', 'ค่าลดหย่อนส่วนตัว', 'สถานะโสด หักค่าลดหย่อนส่วนตัวได้ 60,000 บาท', 60000),
    (v_c01, 3, 'other_deduction', 'เงื่อนไขและค่าลดหย่อนอื่น', 'ไม่มีค่าลดหย่อนเพิ่มเติม (0 บาท)', 0);
  perform public.recompute_case_totals(v_c01);

  -- C02: พิมพ์ (Single-income, taxable)
  insert into public.cases (
    case_code, client_name, client_age, client_occupation, checklist_group_id,
    question, tax_form, tax_explanation, filing_reason
  ) values (
    'C02', 'พิมพ์', 27, 'กราฟิกดีไซเนอร์อิสระ', v_grp_freelance,
    'ปีนี้รับงานออกแบบทั้งปีได้ 420,000 บาท ต้องเสียภาษีไหมคะ?', 'ภ.ง.ด.90',
    'ต้องเสียภาษี เพราะ 420,000 − ค่าใช้จ่ายสูงสุด 100,000 − ลดหย่อนส่วนตัว 60,000 = เงินได้สุทธิ 260,000 บาท ซึ่งเกิน 150,000 บาท',
    'ในเคสนี้ต้องยื่นแบบ ภ.ง.ด.90 เพราะเป็นรายได้ฟรีแลนซ์ 40(2)'
  ) returning id into v_c02;

  insert into public.case_income_sources (case_id, income_type, gross_amount, calc_mode, calc_rate, expense_cap_group, sort_order)
  values (v_c02, '40(2)', 420000, 'percent', 50, '40_1_2', 1);

  insert into public.evidences (case_id, slot_order, category, title, description, deduction_amount) values
    (v_c02, 1, 'expense', 'ค่าใช้จ่ายเหมา 50% (เพดาน)', '50% ของ 420,000 = 210,000 แต่หักได้สูงสุดไม่เกิน 100,000 บาท', 0),
    (v_c02, 2, 'personal_allowance', 'ค่าลดหย่อนส่วนตัว', 'สถานะโสด หักค่าลดหย่อนส่วนตัวได้ 60,000 บาท', 60000),
    (v_c02, 3, 'other_deduction', 'เงื่อนไขและค่าลดหย่อนอื่น', 'ไม่มีค่าลดหย่อนเพิ่มเติม (0 บาท)', 0);
  perform public.recompute_case_totals(v_c02);

  -- C03: นัท (Single-income, drops below flag thanks to other deduction -> non-taxable)
  insert into public.cases (
    case_code, client_name, client_age, client_occupation, checklist_group_id,
    question, tax_form, tax_explanation, filing_reason
  ) values (
    'C03', 'นัท', 29, 'นักแปลเอกสารออนไลน์', v_grp_freelance,
    'ปีนี้มีรายได้ 330,000 บาท ต้องเสียภาษีไหมครับ?', 'ภ.ง.ด.90',
    'ไม่ต้องเสียภาษี เพราะ 330,000 − ค่าใช้จ่ายสูงสุด 100,000 − ลดหย่อนโสด 60,000 − ลดหย่อนอื่น 30,000 = เงินได้สุทธิ 140,000 บาท ไม่เกิน 150,000 บาท',
    'ในเคสนี้ต้องยื่นแบบ ภ.ง.ด.90 เพราะเป็นรายได้ฟรีแลนซ์ 40(2)'
  ) returning id into v_c03;

  insert into public.case_income_sources (case_id, income_type, gross_amount, calc_mode, calc_rate, expense_cap_group, sort_order)
  values (v_c03, '40(2)', 330000, 'percent', 50, '40_1_2', 1);

  insert into public.evidences (case_id, slot_order, category, title, description, deduction_amount) values
    (v_c03, 1, 'expense', 'ค่าใช้จ่ายเหมา 50% (เพดาน)', '50% ของ 330,000 = 165,000 แต่หักได้สูงสุดไม่เกิน 100,000 บาท', 0),
    (v_c03, 2, 'personal_allowance', 'ค่าลดหย่อนส่วนตัว', 'สถานะโสด หักค่าลดหย่อนส่วนตัวได้ 60,000 บาท', 60000),
    (v_c03, 3, 'other_deduction', 'ค่าลดหย่อนอื่นๆ', 'มีเบี้ยประกันชีวิตและลดหย่อนเพิ่มเติมรวม 30,000 บาท', 30000);
  perform public.recompute_case_totals(v_c03);

  -- C04: ต้น (Multi-income 40(1) + 40(2), shared 100,000 cap -> taxable)
  insert into public.cases (
    case_code, client_name, client_age, client_occupation, checklist_group_id,
    question, tax_form, tax_explanation, filing_reason
  ) values (
    'C04', 'ต้น', 26, 'พนักงานออฟฟิศและรับฟรีแลนซ์เขียนโค้ด', v_grp_freelance,
    'ปีนี้เงินเดือน 240,000 และรับงานฟรีแลนซ์อีก 120,000 บาท ต้องเสียภาษีไหมครับ?', 'ภ.ง.ด.90',
    'ต้องเสียภาษี รายได้รวม 360,000 บาท เงินได้ 40(1)+40(2) ใช้เพดานค่าใช้จ่ายร่วมกันไม่เกิน 100,000 บาท หักลดหย่อนโสด 60,000 บาท เหลือเงินได้สุทธิ 200,000 บาท เกิน 150,000 บาท',
    'ในเคสนี้ต้องยื่นแบบ ภ.ง.ด.90 เพราะมีเงินได้ทั้งประเภท 40(1) และ 40(2)'
  ) returning id into v_c04;

  insert into public.case_income_sources (case_id, income_type, gross_amount, calc_mode, calc_rate, expense_cap_group, sort_order) values
    (v_c04, '40(1)', 240000, 'percent', 50, '40_1_2', 1),
    (v_c04, '40(2)', 120000, 'percent', 50, '40_1_2', 2);

  insert into public.evidences (case_id, slot_order, category, title, description, deduction_amount) values
    (v_c04, 1, 'expense', 'ค่าใช้จ่ายรวม (เพดานร่วม)', '40(1) และ 40(2) หักค่าใช้จ่ายเหมา 50% รวมกันได้สูงสุดไม่เกิน 100,000 บาท', 0),
    (v_c04, 2, 'personal_allowance', 'ค่าลดหย่อนส่วนตัว', 'สถานะโสด หักค่าลดหย่อนส่วนตัวได้ 60,000 บาท', 60000),
    (v_c04, 3, 'other_deduction', 'เงื่อนไขและค่าลดหย่อนอื่น', 'ไม่มีค่าลดหย่อนเพิ่มเติม (0 บาท)', 0);
  perform public.recompute_case_totals(v_c04);

  -- C05: มายด์ (Single-income, gross 240,000 -> drops below 150,000 -> non-taxable)
  insert into public.cases (
    case_code, client_name, client_age, client_occupation, checklist_group_id,
    question, tax_form, tax_explanation, filing_reason
  ) values (
    'C05', 'มายด์', 24, 'ครีเอเตอร์สายรีวิว', v_grp_freelance,
    'ปีนี้รับงานรีวิวทั้งปีได้ 240,000 บาท ต้องเสียภาษีไหมคะ?', 'ภ.ง.ด.90',
    'ไม่ต้องเสียภาษี เพราะ 240,000 − ค่าใช้จ่ายสูงสุด 100,000 − ลดหย่อนโสด 60,000 = เงินได้สุทธิ 80,000 บาท ไม่เกิน 150,000 บาท',
    'ในเคสนี้ต้องยื่นแบบ ภ.ง.ด.90 เพราะเป็นรายได้ฟรีแลนซ์ 40(2)'
  ) returning id into v_c05;

  insert into public.case_income_sources (case_id, income_type, gross_amount, calc_mode, calc_rate, expense_cap_group, sort_order)
  values (v_c05, '40(2)', 240000, 'percent', 50, '40_1_2', 1);

  insert into public.evidences (case_id, slot_order, category, title, description, deduction_amount) values
    (v_c05, 1, 'expense', 'ค่าใช้จ่ายเหมา 50% (เพดาน)', '50% ของ 240,000 = 120,000 แต่หักได้สูงสุดไม่เกิน 100,000 บาท', 0),
    (v_c05, 2, 'personal_allowance', 'ค่าลดหย่อนส่วนตัว', 'สถานะโสด หักค่าลดหย่อนส่วนตัวได้ 60,000 บาท', 60000),
    (v_c05, 3, 'other_deduction', 'เงื่อนไขและค่าลดหย่อนอื่น', 'ไม่มีค่าลดหย่อนเพิ่มเติม (0 บาท)', 0);
  perform public.recompute_case_totals(v_c05);
end;
$$;
