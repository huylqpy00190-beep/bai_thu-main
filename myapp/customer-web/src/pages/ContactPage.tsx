import React, { useEffect, useState } from 'react';
import { useSearchParams } from 'react-router-dom';
import { MapPin, Phone, Mail, Clock, Send, CheckCircle2, ExternalLink } from 'lucide-react';
import { useStore } from '../context/StoreContext';
import { useToast } from '../context/ToastContext';
import { SectionHeading } from '../components/ui/SectionHeading';
import { Reveal } from '../components/ui/Reveal';
import {
  EmberParticles,
  ShinyText,
  SoftAurora,
  SpotlightCard,
  StarBorder,
} from '../components/motion/HearthMotion';
import { ApiService } from '../services/api';
import { useLanguage } from '../i18n/LanguageContext';

export function ContactPage() {
  const [searchParams] = useSearchParams();
  const { store } = useStore();
  const { notify } = useToast();
  const { lang, tr, td } = useLanguage();

  const defaultSubjects = {
    de: 'Anfrage für private Feier / Firmenveranstaltung',
    en: 'Private Dining / Family & Corporate Event Inquiry',
    vi: 'Tư vấn đặt tiệc riêng / Sự kiện gia đình & công ty',
  };

  const [fullName, setFullName] = useState('');
  const [phone, setPhone] = useState('');
  const [email, setEmail] = useState('');
  const [subject, setSubject] = useState(
    () => searchParams.get('subject')?.replace(/\+/g, ' ') || defaultSubjects[lang]
  );

  useEffect(() => {
    setSubject((prev) => {
      if (
        prev === defaultSubjects.de ||
        prev === defaultSubjects.en ||
        prev === defaultSubjects.vi
      ) {
        return defaultSubjects[lang];
      }
      return prev;
    });
  }, [lang]);
  const [message, setMessage] = useState('');
  const [errors, setErrors] = useState<Record<string, string>>({});
  const [submitting, setSubmitting] = useState(false);
  const [sentMessage, setSentMessage] = useState<string | null>(null);

  const validate = () => {
    const err: Record<string, string> = {};
    if (fullName.trim().length < 2) {
      err.fullName = tr(
        'Bitte geben Sie Ihren Namen ein (mind. 2 Zeichen).',
        'Please enter your full name (at least 2 characters).',
        'Vui lòng nhập họ và tên của bạn (ít nhất 2 ký tự).'
      );
    }
    if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email.trim())) {
      err.email = tr(
        'Bitte geben Sie eine gültige E-Mail-Adresse ein.',
        'Please enter a valid email address.',
        'Vui lòng nhập địa chỉ Email hợp lệ.'
      );
    }
    if (phone.trim() && !/^\+?[0-9() .-]{8,20}$/.test(phone.trim())) {
      err.phone = tr(
        'Ungültige Telefonnummer.',
        'Invalid phone number format.',
        'Số điện thoại chưa đúng định dạng.'
      );
    }
    if (message.trim().length < 10) {
      err.message = tr(
        'Bitte geben Sie eine Nachricht ein (mind. 10 Zeichen).',
        'Please enter a detailed message (at least 10 characters).',
        'Vui lòng nhập nội dung chi tiết (ít nhất 10 ký tự).'
      );
    }
    setErrors(err);
    return Object.keys(err).length === 0;
  };

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!validate()) {
      notify(
        tr('Bitte überprüfen Sie Ihre Angaben', 'Please check required fields', 'Vui lòng kiểm tra lại các thông tin cần thiết'),
        { kind: 'error' }
      );
      return;
    }

    setSubmitting(true);
    try {
      const res = await ApiService.sendContact({
        full_name: fullName.trim(),
        phone: phone.trim() || undefined,
        email: email.trim(),
        subject: subject.trim() || tr('Website-Anfrage', 'Website Inquiry', 'Liên hệ từ Website'),
        message: message.trim(),
      });
      setSentMessage(res.message);
      setFullName('');
      setPhone('');
      setEmail('');
      setMessage('');
      notify(
        tr('Nachricht erfolgreich gesendet!', 'Message sent to restaurant!', 'Đã gửi lời nhắn tới nhà hàng!'),
        { kind: 'success' }
      );
    } catch (err) {
      notify(
        tr('Nachricht konnte nicht gesendet werden', 'Could not send message', 'Chưa gửi được lời nhắn'),
        {
          kind: 'error',
          description:
            err instanceof Error
              ? err.message
              : tr('Bitte versuchen Sie es gleich erneut.', 'Please try again shortly.', 'Vui lòng thử lại sau ít giây.'),
        }
      );
    } finally {
      setSubmitting(false);
    }
  };

  const mapSearchUrl = `https://www.google.com/maps/search/?api=1&query=${encodeURIComponent(
    store.address || '88 Đồng Khởi, Quận 1, TP. Hồ Chí Minh'
  )}`;

  return (
    <div style={{ paddingBottom: '5rem' }}>
      {/* Warm Ambient Banner with Soft Hearth Aurora & Gentle Embers */}
      <section className="page-ambient-banner">
        <SoftAurora intensity={0.56} />
        <EmberParticles count={14} />
        <div className="container" style={{ position: 'relative', zIndex: 2 }}>
          <SectionHeading
            as="h1"
            eyebrow={tr('Kontakt & Private Veranstaltungen', 'Contact & Private Dining', 'Liên hệ & Đặt tiệc riêng')}
            titleLines={(() => {
              const brandNbsp = (store.store_name || "L'Âme & Lửa").replace(/ /g, '\u00A0');
              return lang === 'de'
                ? ['Persönlicher\u00A0Kontakt', `mit unserem Team bei\u00A0${brandNbsp}`]
                : lang === 'en'
                  ? ['Connect with Our Host\u00A0Team', `at ${brandNbsp}`]
                  : ['Trò\u00A0Chuyện Cùng Đội\u00A0Ngũ', `Lễ\u00A0Tân ${brandNbsp}`];
            })()}
            subtitle={tr(
              'Planen Sie eine private Familien- oder Firmenfeier, wünschen Sie ein individuelles Menü oder möchten Sie uns Feedback senden — wir sind gerne für Sie da.',
              'Inquire about private dining salons for family or corporate gatherings, request a tailored menu, or share feedback with our team.',
              'Liên hệ đặt phòng tiệc riêng cho gia đình hoặc công ty, yêu cầu thực đơn thiết kế theo nhu cầu hay gửi góp ý để nhà hàng phục vụ bạn ngày một tốt hơn.'
            )}
          />
        </div>
      </section>

      <div className="container">
        <div className="contact-grid">
          {/* Left: Direct Coordinates & Warm Map */}
          <div style={{ display: 'flex', flexDirection: 'column', gap: '1.5rem' }}>
            <Reveal>
              <SpotlightCard className="contact-info-card">
                <div className="contact-info-row">
                  <span className="contact-info-icon">
                    <MapPin size={18} />
                  </span>
                  <div>
                    <span className="contact-info-label">
                      {tr('ADRESSE DES RESTAURANTS', 'RESTAURANT ADDRESS', 'ĐỊA CHỈ NHÀ HÀNG')}
                    </span>
                    <strong>{td(store.address)}</strong>
                    <a
                      href={mapSearchUrl}
                      target="_blank"
                      rel="noreferrer"
                      className="contact-ext-link"
                    >
                      {tr('Route in Google Maps öffnen', 'Open directions in Google Maps', 'Mở chỉ đường trên Google Maps')}{' '}
                      <ExternalLink size={12} />
                    </a>
                  </div>
                </div>

                <div className="contact-info-row">
                  <span className="contact-info-icon">
                    <Phone size={18} />
                  </span>
                  <div>
                    <span className="contact-info-label">
                      {tr('TELEFON & RESERVIERUNG', 'RECEPTION & RESERVATIONS', 'ĐIỆN THOẠI LỄ TÂN & ĐẶT BÀN')}
                    </span>
                    <strong>
                      <a href={`tel:${store.phone.replace(/\s+/g, '')}`}>{store.phone}</a>
                    </strong>
                    <small>
                      {tr('Täglich erreichbar von 09:30 – 23:00 Uhr', 'Available daily 09:30 – 23:00', 'Đón nghe điện thoại từ 09:30 – 23:00 mỗi ngày')}
                    </small>
                  </div>
                </div>

                <div className="contact-info-row">
                  <span className="contact-info-icon">
                    <Mail size={18} />
                  </span>
                  <div>
                    <span className="contact-info-label">
                      {tr('E-MAIL & PRIVATE EVENTS', 'EVENTS & SUPPORT EMAIL', 'EMAIL ĐẶT TIỆC & HỖ TRỢ')}
                    </span>
                    <strong>
                      <a href={`mailto:${store.email}`}>{store.email}</a>
                    </strong>
                    <small>
                      {tr('Antwort innerhalb von 2 Geschäftsstunden', 'Replies within 2 business hours', 'Phản hồi yêu cầu đặt tiệc trong vòng 2 giờ làm việc')}
                    </small>
                  </div>
                </div>

                <div className="contact-info-row">
                  <span className="contact-info-icon">
                    <Clock size={18} />
                  </span>
                  <div>
                    <span className="contact-info-label">
                      {tr('ÖFFNUNGSZEITEN', 'OPENING HOURS', 'KHUNG GIỜ MỞ CỬA')}
                    </span>
                    <strong>{td(store.opening_hours)}</strong>
                  </div>
                </div>
              </SpotlightCard>
            </Reveal>

            <Reveal delayMs={120}>
              <SpotlightCard className="contact-map-spotlight" style={{ borderRadius: 'var(--radius-lg)' }}>
                <a
                  href={mapSearchUrl}
                  target="_blank"
                  rel="noreferrer"
                  className="contact-map-frame"
                  data-cursor={tr('Route öffnen', 'Directions', 'Chỉ đường')}
                  aria-label={tr(
                    `Google-Maps-Route zu ${td(store.address)} öffnen`,
                    `Open Google Maps directions to ${td(store.address)}`,
                    `Mở bản đồ Google Maps tới ${store.address}`
                  )}
                >
                <svg
                  viewBox="0 0 620 290"
                  fill="none"
                  xmlns="http://www.w3.org/2000/svg"
                  className="contact-map-svg"
                >
                  <rect width="620" height="290" fill="#1C140F" />
                  {/* Saigon River Curve */}
                  <path
                    d="M510 0 C535 90, 565 180, 620 265 L620 0 Z"
                    fill="rgba(227, 162, 74, 0.08)"
                  />
                  <path
                    d="M506 0 C531 90, 561 180, 620 268"
                    stroke="rgba(242, 196, 120, 0.34)"
                    strokeWidth="1.5"
                    strokeDasharray="4 4"
                  />
                  {/* Street Grid - District 1 */}
                  <g stroke="rgba(252, 247, 240, 0.1)" strokeWidth="1">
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
                    stroke="rgba(242, 196, 120, 0.42)"
                    strokeWidth="3.5"
                  />
                  <path
                    d="M275 0 L318 290"
                    stroke="#FFE2A8"
                    strokeWidth="2.2"
                    strokeDasharray="10 18"
                    strokeLinecap="round"
                    className="map-boulevard-flow"
                  />
                  <path
                    d="M195 0 L245 290"
                    stroke="rgba(252, 247, 240, 0.2)"
                    strokeWidth="5"
                  />
                  <path
                    d="M40 152 L555 132"
                    stroke="rgba(227, 162, 74, 0.28)"
                    strokeWidth="2.5"
                  />

                  {/* Street & Landmark Labels */}
                  <text
                    x="312"
                    y="96"
                    fill="rgba(251, 226, 180, 0.88)"
                    fontSize="10"
                    fontWeight="600"
                    fontFamily="Be Vietnam Pro, sans-serif"
                    letterSpacing="1.5"
                  >
                    {tr('ĐỒNG-KHỞI-STRASSE', 'DONG KHOI STREET', 'ĐƯỜNG ĐỒNG KHỞI')}
                  </text>
                  <text
                    x="108"
                    y="214"
                    fill="rgba(252, 247, 240, 0.44)"
                    fontSize="9.5"
                    fontFamily="Be Vietnam Pro, sans-serif"
                    letterSpacing="1.2"
                  >
                    {tr('FUSSGÄNGERZONE NGUYỄN HUỆ', 'NGUYEN HUE WALKING ST.', 'PHỐ ĐI BỘ NGUYỄN HUỆ')}
                  </text>
                  <text
                    x="58"
                    y="142"
                    fill="rgba(252, 247, 240, 0.44)"
                    fontSize="9.5"
                    fontFamily="Be Vietnam Pro, sans-serif"
                    letterSpacing="1.2"
                  >
                    {tr('LÊ-LỢI-BOULEVARD', 'LE LOI BOULEVARD', 'ĐẠI LỘ LÊ LỢI')}
                  </text>
                  <text
                    x="522"
                    y="64"
                    fill="rgba(242, 196, 120, 0.55)"
                    fontSize="9"
                    fontFamily="Be Vietnam Pro, sans-serif"
                    letterSpacing="1.2"
                  >
                    {tr('SAIGON-FLUSS', 'SAIGON RIVER', 'SÔNG SÀI GÒN')}
                  </text>

                  {/* Opera House Landmark Dot */}
                  <circle cx="290" cy="108" r="3.5" fill="rgba(252, 247, 240, 0.55)" />
                  <text
                    x="170"
                    y="111"
                    fill="rgba(252, 247, 240, 0.58)"
                    fontSize="9.5"
                    fontFamily="Be Vietnam Pro, sans-serif"
                  >
                    {tr('Opernhaus Saigon', 'City Opera House', 'Nhà hát Thành phố')}
                  </text>

                  {/* Restaurant Pulsing Dual-Ring Beacon at 88 Đồng Khởi */}
                  <circle
                    cx="299"
                    cy="158"
                    r="28"
                    fill="none"
                    stroke="rgba(242, 196, 120, 0.42)"
                    strokeWidth="1.2"
                    className="map-pin-pulse map-pin-pulse--outer"
                  />
                  <circle
                    cx="299"
                    cy="158"
                    r="22"
                    fill="rgba(227, 162, 74, 0.22)"
                    className="map-pin-pulse"
                  />
                  <circle
                    cx="299"
                    cy="158"
                    r="12"
                    fill="rgba(212, 85, 59, 0.92)"
                    stroke="#FBE2B4"
                    strokeWidth="1.6"
                  />
                  <circle cx="299" cy="158" r="4" fill="#FCF7F0" />

                  {/* Pin Callout */}
                  <g transform="translate(318, 136)">
                    <rect
                      width="180"
                      height="46"
                      rx="10"
                      fill="rgba(28, 20, 15, 0.95)"
                      stroke="rgba(242, 196, 120, 0.68)"
                    />
                    <text
                      x="13"
                      y="19"
                      fill="#FCF7F0"
                      fontSize="12"
                      fontWeight="600"
                      fontFamily="Playfair Display, Georgia, serif"
                    >
                      {store.store_name}
                    </text>
                    <text
                      x="13"
                      y="35"
                      fill="#F2C478"
                      fontSize="9.5"
                      fontWeight="600"
                      fontFamily="Be Vietnam Pro, sans-serif"
                    >
                      {tr('88 ĐỒNG KHỞI • BEZIRK 1', '88 DONG KHOI • DISTRICT 1', '88 ĐỒNG KHỞI • QUẬN 1')}
                    </text>
                  </g>
                </svg>

                <div className="contact-map-bar">
                  <span>{tr('Zentrum • Standortkarte', 'City Center • Location Map', 'Trung tâm Bến Nghé, Quận 1')}</span>
                  <span>{tr('Route öffnen ↗', 'Open Directions ↗', 'Chạm mở bản đồ chỉ đường ↗')}</span>
                </div>
                </a>
              </SpotlightCard>
            </Reveal>
          </div>

          {/* Right: Validated Contact Form Connected to MySQL */}
          <Reveal delayMs={140}>
            <SpotlightCard className="contact-form-card">
              <span style={{ fontSize: '0.74rem', fontWeight: 700, letterSpacing: '0.14em', color: 'var(--gold-300)', textTransform: 'uppercase' }}>
                <ShinyText speedSec={5.2}>
                  {tr('Online-Nachricht senden', 'Send Online Inquiry', 'Gửi lời nhắn trực tuyến')}
                </ShinyText>
              </span>
              <h2 className="font-display" style={{ fontSize: '1.82rem', marginTop: '0.35rem' }}>
                {tr('Beratung & private Feier\u00A0anfragen', 'Private Dining & Event\u00A0Inquiry', 'Yêu Cầu Tư Vấn & Đặt Tiệc Riêng')}
              </h2>

              {sentMessage ? (
                <div
                  style={{
                    marginTop: '1.75rem',
                    padding: '1.75rem',
                    borderRadius: '16px',
                    background: 'rgba(63, 168, 124, 0.14)',
                    border: '1px solid rgba(63, 168, 124, 0.45)',
                  }}
                >
                  <CheckCircle2 size={32} color="#7bf1be" />
                  <h3 className="font-display" style={{ fontSize: '1.52rem', marginTop: '0.75rem' }}>
                    {tr('Vielen Dank für Ihre Nachricht', 'We Have Received Your Message', 'Nhà hàng đã nhận được lời nhắn')}
                  </h3>
                  <p style={{ color: 'var(--text-secondary)', marginTop: '0.45rem', lineHeight: 1.65 }}>
                    {tr(
                      'Unser Empfangsteam hat Ihre Anfrage erhalten und meldet sich zeitnah bei Ihnen.',
                      'Our host team has received your inquiry and will respond shortly.',
                      sentMessage
                    )}
                  </p>
                  <button
                    type="button"
                    onClick={() => setSentMessage(null)}
                    className="btn-luxury btn-luxury--outline"
                    style={{ marginTop: '1.25rem', fontSize: '0.8rem' }}
                  >
                    {tr('Weitere Nachricht senden', 'Send Another Message', 'Gửi thêm lời nhắn khác')}
                  </button>
                </div>
              ) : (
                <form onSubmit={handleSubmit} style={{ marginTop: '1.5rem', display: 'grid', gap: '1.1rem' }} noValidate>
                  <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(200px, 1fr))', gap: '1rem' }}>
                    <div className="field-group">
                      <label className="field-label" htmlFor="ct-name">
                        {tr('Vollständiger Name *', 'Full Name *', 'Họ và tên *')}
                      </label>
                      <input
                        id="ct-name"
                        type="text"
                        value={fullName}
                        onChange={(e) => setFullName(e.target.value)}
                        placeholder="Lukas Weber"
                        className={`field-input ${errors.fullName ? 'field-input--error' : ''}`}
                      />
                      {errors.fullName && <span className="field-error">{errors.fullName}</span>}
                    </div>

                    <div className="field-group">
                      <label className="field-label" htmlFor="ct-phone">
                        {tr('Telefonnummer', 'Phone Number', 'Số điện thoại')}
                      </label>
                      <input
                        id="ct-phone"
                        type="tel"
                        value={phone}
                        onChange={(e) => setPhone(e.target.value)}
                        placeholder="+49 170 1234567"
                        className={`field-input ${errors.phone ? 'field-input--error' : ''}`}
                      />
                      {errors.phone && <span className="field-error">{errors.phone}</span>}
                    </div>
                  </div>

                  <div className="field-group">
                    <label className="field-label" htmlFor="ct-email">
                      {tr('E-Mail-Adresse *', 'Email Address *', 'Địa chỉ Email *')}
                    </label>
                    <input
                      id="ct-email"
                      type="email"
                      value={email}
                      onChange={(e) => setEmail(e.target.value)}
                      placeholder="gast@email.de"
                      className={`field-input ${errors.email ? 'field-input--error' : ''}`}
                    />
                    {errors.email && <span className="field-error">{errors.email}</span>}
                  </div>

                  <div className="field-group">
                    <label className="field-label" htmlFor="ct-subject">
                      {tr('Betreff', 'Subject', 'Chủ đề cần hỗ trợ')}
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
                      {tr('Ihre Nachricht *', 'Your Message *', 'Nội dung lời nhắn *')}
                    </label>
                    <textarea
                      id="ct-msg"
                      rows={5}
                      value={message}
                      onChange={(e) => setMessage(e.target.value)}
                      placeholder={tr(
                        'Gästeanzahl, Wunschtermin oder Menüwünsche mitteilen...',
                        'Share expected guest count, preferred date, or menu requests...',
                        'Chia sẻ số lượng khách dự kiến, ngày tổ chức hoặc yêu cầu thực đơn riêng của bạn...'
                      )}
                      className={`field-input ${errors.message ? 'field-input--error' : ''}`}
                    />
                    {errors.message && <span className="field-error">{errors.message}</span>}
                  </div>

                  <StarBorder
                    radius="999px"
                    speedSec={7}
                    background="transparent"
                    style={{ justifySelf: 'start', marginTop: '0.35rem' }}
                  >
                    <button
                      type="submit"
                      disabled={submitting}
                      className="btn-luxury btn-luxury--gold"
                    >
                      {submitting ? <span className="spinner" /> : <Send size={15} />}
                      <span>{tr('Nachricht absenden', 'Send Message', 'Gửi lời nhắn tới nhà hàng')}</span>
                    </button>
                  </StarBorder>
                </form>
              )}
            </SpotlightCard>
          </Reveal>
        </div>
      </div>

      <style>{`
        .contact-grid {
          margin-top: 2.6rem;
          display: grid;
          grid-template-columns: 0.95fr 1.05fr;
          gap: 2.25rem;
          align-items: start;
        }
        .contact-info-card,
        .contact-form-card {
          padding: clamp(1.5rem, 3.2vw, 2.25rem);
          border-radius: var(--radius-lg);
          background: linear-gradient(165deg, var(--bg-obsidian-elevated) 0%, var(--bg-obsidian-card) 100%);
          border: 1px solid var(--gold-border);
          box-shadow: var(--shadow-card);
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
          width: 42px;
          height: 42px;
          border-radius: 50%;
          border: 1px solid var(--gold-border-strong);
          background: rgba(227, 162, 74, 0.14);
          color: var(--gold-200);
          display: grid;
          place-items: center;
          flex-shrink: 0;
        }
        .contact-info-label {
          display: block;
          font-size: 0.72rem;
          font-weight: 700;
          letter-spacing: 0.12em;
          color: var(--gold-300);
        }
        .contact-info-row strong {
          display: block;
          font-size: 0.98rem;
          margin-top: 0.2rem;
          line-height: 1.5;
        }
        .contact-info-row small {
          display: block;
          font-size: 0.82rem;
          color: var(--text-muted);
          margin-top: 0.18rem;
        }
        .contact-ext-link {
          margin-top: 0.38rem;
          display: inline-flex;
          align-items: center;
          gap: 0.35rem;
          font-size: 0.78rem;
          font-weight: 600;
          color: var(--gold-300);
        }
        .contact-map-frame {
          position: relative;
          display: block;
          height: 280px;
          border-radius: var(--radius-lg);
          overflow: hidden;
          border: 1px solid var(--gold-border-strong);
          background: #1c140f;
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
          animation: mapPulse 2.6s infinite ease-out;
        }
        .map-pin-pulse--outer {
          animation-delay: 1.15s;
        }
        .map-boulevard-flow {
          animation: mapBoulevardDash 4.2s linear infinite;
        }
        @keyframes mapPulse {
          0% { transform: scale(0.68); opacity: 0.92; }
          100% { transform: scale(1.65); opacity: 0; }
        }
        @keyframes mapBoulevardDash {
          from { stroke-dashoffset: 56; }
          to { stroke-dashoffset: 0; }
        }
        .contact-map-bar {
          position: absolute;
          left: 0.85rem;
          right: 0.85rem;
          bottom: 0.75rem;
          padding: 0.48rem 0.85rem;
          border-radius: 10px;
          background: rgba(23, 17, 13, 0.88);
          backdrop-filter: blur(8px);
          border: 1px solid var(--gold-border);
          display: flex;
          justify-content: space-between;
          font-size: 0.76rem;
          font-weight: 600;
          color: var(--gold-200);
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
