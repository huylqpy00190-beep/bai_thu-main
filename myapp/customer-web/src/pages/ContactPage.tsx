import React, { useState } from 'react';
import { useSearchParams } from 'react-router-dom';
import { MapPin, Phone, Mail, Clock, Send, CheckCircle2, ExternalLink } from 'lucide-react';
import { useStore } from '../context/StoreContext';
import { useToast } from '../context/ToastContext';
import { SectionHeading } from '../components/ui/SectionHeading';
import { Reveal } from '../components/ui/Reveal';
import { ApiService } from '../services/api';

export function ContactPage() {
  const [searchParams] = useSearchParams();
  const { store } = useStore();
  const { notify } = useToast();

  const [fullName, setFullName] = useState('');
  const [phone, setPhone] = useState('');
  const [email, setEmail] = useState('');
  const [subject, setSubject] = useState(
    () => searchParams.get('subject')?.replace(/\+/g, ' ') || 'Tư vấn Đặt tiệc riêng / Sự kiện VIP'
  );
  const [message, setMessage] = useState('');
  const [errors, setErrors] = useState<Record<string, string>>({});
  const [submitting, setSubmitting] = useState(false);
  const [sentMessage, setSentMessage] = useState<string | null>(null);

  const validate = () => {
    const err: Record<string, string> = {};
    if (fullName.trim().length < 2) {
      err.fullName = 'Vui lòng nhập họ và tên (tối thiểu 2 ký tự).';
    }
    if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email.trim())) {
      err.email = 'Vui lòng nhập địa chỉ Email hợp lệ.';
    }
    if (phone.trim() && !/^\+?[0-9() .-]{8,20}$/.test(phone.trim())) {
      err.phone = 'Số điện thoại chưa đúng định dạng.';
    }
    if (message.trim().length < 10) {
      err.message = 'Vui lòng nhập nội dung chi tiết (tối thiểu 10 ký tự).';
    }
    setErrors(err);
    return Object.keys(err).length === 0;
  };

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!validate()) {
      notify('Vui lòng kiểm tra lại các trường thông tin', { kind: 'error' });
      return;
    }

    setSubmitting(true);
    try {
      const res = await ApiService.sendContact({
        full_name: fullName.trim(),
        phone: phone.trim() || undefined,
        email: email.trim(),
        subject: subject.trim() || 'Liên hệ từ Website',
        message: message.trim(),
      });
      setSentMessage(res.message);
      setFullName('');
      setPhone('');
      setEmail('');
      setMessage('');
      notify('Đã gửi liên hệ thành công!', { kind: 'success' });
    } catch (err) {
      notify('Không gửi được tin nhắn', {
        kind: 'error',
        description: err instanceof Error ? err.message : 'Vui lòng thử lại.',
      });
    } finally {
      setSubmitting(false);
    }
  };

  const mapSearchUrl = `https://www.google.com/maps/search/?api=1&query=${encodeURIComponent(
    store.address || '88 Đồng Khởi, Quận 1, TP. Hồ Chí Minh'
  )}`;

  return (
    <div style={{ paddingTop: 'calc(var(--header-h) + 2.5rem)', paddingBottom: '5rem' }}>
      <div className="container">
        <SectionHeading
          as="h1"
          eyebrow="Concierge & Private Events"
          titleLines={['Kết Nối Cùng Đội Ngũ', `Quản Gia ${store.store_name}`]}
          subtitle="Liên hệ đặt phòng tiệc riêng VIP, sự kiện doanh nghiệp, hợp tác truyền thông hoặc đóng góp ý kiến trải nghiệm."
        />

        <div className="contact-grid">
          {/* Left: Direct Coordinates & Dark Map */}
          <div style={{ display: 'flex', flexDirection: 'column', gap: '1.5rem' }}>
            <Reveal>
              <div className="contact-info-card">
                <div className="contact-info-row">
                  <span className="contact-info-icon">
                    <MapPin size={18} />
                  </span>
                  <div>
                    <span className="font-mono">ĐỊA CHỈ NHÀ HÀNG</span>
                    <strong>{store.address}</strong>
                    <a
                      href={mapSearchUrl}
                      target="_blank"
                      rel="noreferrer"
                      className="contact-ext-link font-mono"
                    >
                      MỞ CHỈ ĐƯỜNG GOOGLE MAPS <ExternalLink size={12} />
                    </a>
                  </div>
                </div>

                <div className="contact-info-row">
                  <span className="contact-info-icon">
                    <Phone size={18} />
                  </span>
                  <div>
                    <span className="font-mono">HOTLINE LỄ TÂN &amp; VIP</span>
                    <strong>
                      <a href={`tel:${store.phone.replace(/\s+/g, '')}`}>{store.phone}</a>
                    </strong>
                    <small>Hỗ trợ trực tiếp 09:30 – 23:00 mỗi ngày</small>
                  </div>
                </div>

                <div className="contact-info-row">
                  <span className="contact-info-icon">
                    <Mail size={18} />
                  </span>
                  <div>
                    <span className="font-mono">EMAIL QUẢN GIA</span>
                    <strong>
                      <a href={`mailto:${store.email}`}>{store.email}</a>
                    </strong>
                    <small>Phản hồi yêu cầu đặt tiệc trong vòng 2 giờ làm việc</small>
                  </div>
                </div>

                <div className="contact-info-row">
                  <span className="contact-info-icon">
                    <Clock size={18} />
                  </span>
                  <div>
                    <span className="font-mono">GIỜ PHỤC VỤ</span>
                    <strong>{store.opening_hours}</strong>
                  </div>
                </div>
              </div>
            </Reveal>

            <Reveal delayMs={120}>
              <a
                href={mapSearchUrl}
                target="_blank"
                rel="noreferrer"
                className="contact-map-frame"
                data-cursor="Chỉ đường"
                aria-label={`Mở bản đồ Google Maps tới ${store.address}`}
              >
                <svg
                  viewBox="0 0 620 290"
                  fill="none"
                  xmlns="http://www.w3.org/2000/svg"
                  className="contact-map-svg"
                >
                  <rect width="620" height="290" fill="#120F0D" />
                  {/* Saigon River Curve */}
                  <path
                    d="M510 0 C535 90, 565 180, 620 265 L620 0 Z"
                    fill="rgba(200, 164, 107, 0.06)"
                  />
                  <path
                    d="M506 0 C531 90, 561 180, 620 268"
                    stroke="rgba(200, 164, 107, 0.28)"
                    strokeWidth="1.5"
                    strokeDasharray="4 4"
                  />
                  {/* Architectural Street Grid - District 1 */}
                  <g stroke="rgba(246, 241, 233, 0.09)" strokeWidth="1">
                    <line x1="0" y1="58" x2="530" y2="58" />
                    <line x1="0" y1="118" x2="548" y2="118" />
                    <line x1="0" y1="184" x2="572" y2="184" />
                    <line x1="0" y1="242" x2="600" y2="242" />
                    <line x1="95" y1="0" x2="75" y2="290" />
                    <line x1="195" y1="0" x2="175" y2="290" />
                    <line x1="395" y1="0" x2="430" y2="290" />
                  </g>
                  {/* Highlighted Boulevards: Đồng Khởi & Nguyễn Huệ */}
                  <path
                    d="M275 0 L318 290"
                    stroke="rgba(200, 164, 107, 0.48)"
                    strokeWidth="3.5"
                  />
                  <path
                    d="M195 0 L245 290"
                    stroke="rgba(246, 241, 233, 0.18)"
                    strokeWidth="5"
                  />
                  <path
                    d="M40 152 L555 132"
                    stroke="rgba(200, 164, 107, 0.25)"
                    strokeWidth="2.5"
                  />

                  {/* Street & Landmark Labels */}
                  <text
                    x="312"
                    y="96"
                    fill="rgba(223, 194, 145, 0.8)"
                    fontSize="10"
                    fontFamily="JetBrains Mono, monospace"
                    letterSpacing="2"
                  >
                    ĐỒNG KHỞI BLVD
                  </text>
                  <text
                    x="118"
                    y="214"
                    fill="rgba(246, 241, 233, 0.38)"
                    fontSize="9.5"
                    fontFamily="JetBrains Mono, monospace"
                    letterSpacing="1.5"
                  >
                    PHỐ ĐI BỘ NGUYỄN HUỆ
                  </text>
                  <text
                    x="62"
                    y="142"
                    fill="rgba(246, 241, 233, 0.38)"
                    fontSize="9.5"
                    fontFamily="JetBrains Mono, monospace"
                    letterSpacing="1.5"
                  >
                    ĐẠI LỘ LÊ LỢI
                  </text>
                  <text
                    x="528"
                    y="64"
                    fill="rgba(200, 164, 107, 0.45)"
                    fontSize="9"
                    fontFamily="JetBrains Mono, monospace"
                    letterSpacing="1.5"
                  >
                    SÔNG SÀI GÒN
                  </text>

                  {/* Opera House Landmark Dot */}
                  <circle cx="290" cy="108" r="3.5" fill="rgba(246, 241, 233, 0.45)" />
                  <text
                    x="166"
                    y="111"
                    fill="rgba(246, 241, 233, 0.5)"
                    fontSize="9"
                    fontFamily="Plus Jakarta Sans, sans-serif"
                  >
                    Nhà Hát Thành Phố
                  </text>

                  {/* Restaurant Pulsing Beacon at 88 Đồng Khởi */}
                  <circle
                    cx="299"
                    cy="158"
                    r="24"
                    fill="rgba(200, 164, 107, 0.14)"
                    className="map-pin-pulse"
                  />
                  <circle
                    cx="299"
                    cy="158"
                    r="12"
                    fill="rgba(122, 26, 40, 0.85)"
                    stroke="#DFC291"
                    strokeWidth="1.5"
                  />
                  <circle cx="299" cy="158" r="4" fill="#F6F1E9" />

                  {/* Pin Callout */}
                  <g transform="translate(318, 136)">
                    <rect
                      width="176"
                      height="44"
                      rx="8"
                      fill="rgba(20, 16, 14, 0.94)"
                      stroke="rgba(200, 164, 107, 0.65)"
                    />
                    <text
                      x="12"
                      y="18"
                      fill="#F6F1E9"
                      fontSize="12"
                      fontWeight="600"
                      fontFamily="Cormorant Garamond, Georgia, serif"
                    >
                      {store.store_name}
                    </text>
                    <text
                      x="12"
                      y="33"
                      fill="#C8A46B"
                      fontSize="9.5"
                      fontFamily="JetBrains Mono, monospace"
                    >
                      88 ĐỒNG KHỞI • QUẬN 1
                    </text>
                  </g>
                </svg>

                <div className="contact-map-bar font-mono">
                  <span>10°46&apos;35&quot;N • 106°42&apos;11&quot;E</span>
                  <span>CHẠM MỞ GOOGLE MAPS ↗</span>
                </div>
              </a>
            </Reveal>
          </div>

          {/* Right: Validated Contact Form Connected to MySQL */}
          <Reveal delayMs={140}>
            <div className="contact-form-card">
              <span className="font-mono" style={{ fontSize: '0.72rem', letterSpacing: '0.18em', color: 'var(--gold-400)' }}>
                GỬI THÔNG ĐIỆP TRỰC TUYẾN
              </span>
              <h2 className="font-display" style={{ fontSize: '1.95rem', marginTop: '0.35rem' }}>
                Yêu Cầu Tư Vấn &amp; Đặt Tiệc Riêng
              </h2>

              {sentMessage ? (
                <div
                  style={{
                    marginTop: '1.75rem',
                    padding: '1.75rem',
                    borderRadius: '14px',
                    background: 'rgba(56, 161, 121, 0.12)',
                    border: '1px solid rgba(56, 161, 121, 0.4)',
                  }}
                >
                  <CheckCircle2 size={32} color="#6ee7b7" />
                  <h3 className="font-display" style={{ fontSize: '1.55rem', marginTop: '0.75rem' }}>
                    Đã Ghi Nhận Thông Điệp
                  </h3>
                  <p style={{ color: 'var(--text-secondary)', marginTop: '0.45rem', lineHeight: 1.65 }}>
                    {sentMessage}
                  </p>
                  <button
                    type="button"
                    onClick={() => setSentMessage(null)}
                    className="btn-luxury btn-luxury--outline"
                    style={{ marginTop: '1.25rem', fontSize: '0.76rem' }}
                  >
                    Gửi Thêm Yêu Cầu Khác
                  </button>
                </div>
              ) : (
                <form onSubmit={handleSubmit} style={{ marginTop: '1.5rem', display: 'grid', gap: '1.1rem' }} noValidate>
                  <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(200px, 1fr))', gap: '1rem' }}>
                    <div className="field-group">
                      <label className="field-label" htmlFor="ct-name">
                        Họ và tên *
                      </label>
                      <input
                        id="ct-name"
                        type="text"
                        value={fullName}
                        onChange={(e) => setFullName(e.target.value)}
                        placeholder="Nguyễn Minh Quân"
                        className={`field-input ${errors.fullName ? 'field-input--error' : ''}`}
                      />
                      {errors.fullName && <span className="field-error">{errors.fullName}</span>}
                    </div>

                    <div className="field-group">
                      <label className="field-label" htmlFor="ct-phone">
                        Số điện thoại
                      </label>
                      <input
                        id="ct-phone"
                        type="tel"
                        value={phone}
                        onChange={(e) => setPhone(e.target.value)}
                        placeholder="090x xxx xxx"
                        className={`field-input ${errors.phone ? 'field-input--error' : ''}`}
                      />
                      {errors.phone && <span className="field-error">{errors.phone}</span>}
                    </div>
                  </div>

                  <div className="field-group">
                    <label className="field-label" htmlFor="ct-email">
                      Địa chỉ Email *
                    </label>
                    <input
                      id="ct-email"
                      type="email"
                      value={email}
                      onChange={(e) => setEmail(e.target.value)}
                      placeholder="quankhach@company.vn"
                      className={`field-input ${errors.email ? 'field-input--error' : ''}`}
                    />
                    {errors.email && <span className="field-error">{errors.email}</span>}
                  </div>

                  <div className="field-group">
                    <label className="field-label" htmlFor="ct-subject">
                      Chủ đề liên hệ
                    </label>
                    <input
                      id="ct-subject"
                      type="text"
                      value={subject}
                      onChange={(e) => setSubject(e.target.value)}
                      className="field-input"
                    />
                  </div>

                  <div className="field-group">
                    <label className="field-label" htmlFor="ct-msg">
                      Nội dung chi tiết *
                    </label>
                    <textarea
                      id="ct-msg"
                      rows={5}
                      value={message}
                      onChange={(e) => setMessage(e.target.value)}
                      placeholder="Chia sẻ quy mô buổi tiệc, ngày dự kiến hoặc yêu cầu thực đơn thiết kế riêng..."
                      className={`field-input ${errors.message ? 'field-input--error' : ''}`}
                    />
                    {errors.message && <span className="field-error">{errors.message}</span>}
                  </div>

                  <button
                    type="submit"
                    disabled={submitting}
                    className="btn-luxury btn-luxury--gold"
                    style={{ justifySelf: 'start', marginTop: '0.35rem' }}
                  >
                    {submitting ? <span className="spinner" /> : <Send size={15} />}
                    <span>Gửi Yêu Cầu Tới Nhà Hàng</span>
                  </button>
                </form>
              )}
            </div>
          </Reveal>
        </div>
      </div>

      <style>{`
        .contact-grid {
          margin-top: 2.75rem;
          display: grid;
          grid-template-columns: 0.95fr 1.05fr;
          gap: 2.25rem;
          align-items: start;
        }
        .contact-info-card,
        .contact-form-card {
          padding: clamp(1.5rem, 3.2vw, 2.25rem);
          border-radius: var(--radius-lg);
          background: var(--bg-obsidian-card);
          border: 1px solid var(--border-subtle);
        }
        .contact-info-card {
          display: grid;
          gap: 1.35rem;
        }
        .contact-info-row {
          display: flex;
          align-items: flex-start;
          gap: 1rem;
        }
        .contact-info-icon {
          width: 40px;
          height: 40px;
          border-radius: 50%;
          border: 1px solid var(--gold-border);
          background: rgba(200, 164, 107, 0.1);
          color: var(--gold-300);
          display: grid;
          place-items: center;
          flex-shrink: 0;
        }
        .contact-info-row span.font-mono {
          display: block;
          font-size: 0.68rem;
          letter-spacing: 0.18em;
          color: var(--gold-400);
        }
        .contact-info-row strong {
          display: block;
          font-size: 0.96rem;
          margin-top: 0.18rem;
          line-height: 1.5;
        }
        .contact-info-row small {
          display: block;
          font-size: 0.8rem;
          color: var(--text-muted);
          margin-top: 0.15rem;
        }
        .contact-ext-link {
          margin-top: 0.35rem;
          display: inline-flex;
          align-items: center;
          gap: 0.35rem;
          font-size: 0.72rem;
          letter-spacing: 0.12em;
          color: var(--gold-300);
        }
        .contact-map-frame {
          position: relative;
          display: block;
          height: 280px;
          border-radius: var(--radius-lg);
          overflow: hidden;
          border: 1px solid var(--gold-border-strong);
          background: #120f0d;
          box-shadow: var(--shadow-card);
        }
        .contact-map-svg {
          width: 100%;
          height: 100%;
          object-fit: cover;
          transition: transform 0.65s var(--ease-luxury);
        }
        .contact-map-frame:hover .contact-map-svg {
          transform: scale(1.03);
        }
        .map-pin-pulse {
          transform-origin: 299px 158px;
          animation: mapPulse 2.4s infinite ease-out;
        }
        @keyframes mapPulse {
          0% { transform: scale(0.7); opacity: 0.9; }
          100% { transform: scale(1.55); opacity: 0; }
        }
        .contact-map-bar {
          position: absolute;
          left: 0.85rem;
          right: 0.85rem;
          bottom: 0.75rem;
          padding: 0.45rem 0.75rem;
          border-radius: 8px;
          background: rgba(12, 10, 9, 0.86);
          backdrop-filter: blur(8px);
          border: 1px solid var(--gold-border);
          display: flex;
          justify-content: space-between;
          font-size: 0.68rem;
          letter-spacing: 0.12em;
          color: var(--gold-300);
        }

        @media (max-width: 920px) {
          .contact-grid {
            grid-template-columns: 1fr;
          }
        }
      `}</style>
    </div>
  );
}
