-- คิวเพลงเพื่อน: สคริปต์ตั้งค่าฐานข้อมูล Supabase
-- วิธีใช้: เปิด Supabase > SQL Editor > วางทั้งไฟล์นี้ > กด Run

create extension if not exists pgcrypto;

create table if not exists public.songs (
  id          uuid primary key default gen_random_uuid(),
  video_id    text not null,
  title       text not null,
  channel     text not null default '',
  thumb       text,
  duration    int  not null check (duration > 0),
  added_by    text not null,                       -- รหัสเครื่องของเพื่อน (สุ่มสร้างในเบราว์เซอร์)
  added_name  text not null default 'เพื่อน',
  status      text not null default 'queued' check (status in ('queued', 'playing', 'done')),
  created_at  timestamptz not null default now(),
  started_at  timestamptz
);

create index if not exists songs_status_created_idx on public.songs (status, created_at);

-- จำกัดจำนวนเพลงต่อคนที่อยู่ในคิวหรือกำลังเล่น (ค่าเริ่มต้น 3 เพลง)
-- ถ้าอยากเปลี่ยนจำนวน ให้แก้เลข 3 ตรงนี้ และ MAX_PER_PERSON ใน config.js ให้ตรงกัน
create or replace function public.enforce_song_quota() returns trigger
language plpgsql as $$
begin
  if (select count(*) from public.songs
        where added_by = new.added_by and status in ('queued', 'playing')) >= 3 then
    raise exception 'quota_exceeded';
  end if;
  return new;
end $$;

drop trigger if exists songs_quota on public.songs;
create trigger songs_quota before insert on public.songs
  for each row execute function public.enforce_song_quota();

-- สิทธิ์: ทุกคนอ่านคิวและเพิ่มเพลงได้ ส่วนการเปลี่ยนเพลงและลบทำผ่านฟังก์ชันด้านล่างเท่านั้น
alter table public.songs enable row level security;

drop policy if exists "read queue" on public.songs;
create policy "read queue" on public.songs for select using (true);

drop policy if exists "add song" on public.songs;
create policy "add song" on public.songs for insert
  with check (status = 'queued' and started_at is null);

-- เลื่อนไปเพลงถัดไป
--   expected = รหัสเพลงที่กำลังเล่น: ปิดเพลงนั้นแล้วเริ่มเพลงถัดไป (ถ้าเพลงนั้นไม่ได้เล่นอยู่แล้วจะไม่ทำอะไร กันข้ามซ้ำ)
--   expected = null: เริ่มเพลงแรกในคิว เฉพาะตอนที่ยังไม่มีเพลงเล่นอยู่
create or replace function public.advance_queue(expected uuid default null) returns void
language plpgsql security definer set search_path = public as $$
declare nxt uuid;
begin
  perform pg_advisory_xact_lock(42);

  if expected is null then
    if exists (select 1 from songs where status = 'playing') then return; end if;
  else
    if not exists (select 1 from songs where id = expected and status = 'playing') then return; end if;
    update songs set status = 'done' where id = expected;
  end if;

  select id into nxt from songs where status = 'queued' order by created_at limit 1;
  if nxt is not null then
    update songs set status = 'playing', started_at = now() where id = nxt;
  end if;
end $$;

-- ลบเพลงของตัวเองออกจากคิว (เฉพาะเพลงที่ยังไม่เล่น)
create or replace function public.remove_song(song uuid, owner text) returns void
language sql security definer set search_path = public as $$
  delete from songs where id = song and added_by = owner and status = 'queued';
$$;

grant execute on function public.advance_queue(uuid) to anon;
grant execute on function public.remove_song(uuid, text) to anon;

-- เปิด Realtime ให้ตาราง songs เพื่อให้คิวอัปเดตทันทีทุกเครื่อง
do $$
begin
  alter publication supabase_realtime add table public.songs;
exception when duplicate_object then null;
end $$;
