// ใส่ค่าของคุณที่นี่ (ดูวิธีหาค่าใน README.md)
window.APP_CONFIG = {
  // Supabase > Project Settings > API
  SUPABASE_URL: "https://fykxocfqfsnxbxjtjigs.supabase.co",
  SUPABASE_ANON_KEY: "sb_publishable_fF3qbkV-gg9VU6PCAjsMGw_xLWLGYQR",

  // Google Cloud Console > YouTube Data API v3 > Credentials
  YOUTUBE_API_KEY: "AIzaSyBR2VKwqXRP8URwtZoHJk8de9z5vQbg4Yg",

  // จำนวนเพลงต่อคน (ต้องตรงกับเลขใน supabase.sql)
  MAX_PER_PERSON: 3,

  // เพลงที่ยาวเกินนี้ (วินาที) จะเพิ่มไม่ได้ กันคลิปยาวหลายชั่วโมง
  MAX_SONG_SECONDS: 600,

  // ลิงก์หน้าเพื่อนสำหรับทำ QR บนจอใหญ่ เว้นว่างไว้ = ใช้ index.html ที่โฮสต์เดียวกับ screen.html
  PUBLIC_URL: ""
};
