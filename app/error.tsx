'use client';
export default function ErrorPage({reset}:{reset:()=>void}){return <main className="error-page"><h1>Chưa tải được nội dung</h1><p>Thông tin đang được giữ trong hệ thống. Kiểm tra kết nối dữ liệu rồi thử lại.</p><button className="button primary" onClick={reset}>Thử lại</button></main>;}
