import { Link } from 'react-router-dom';
import { Flame, MapPin, Phone, Mail, Clock, ArrowUpRight } from 'lucide-react';
import { useStore } from '../../context/StoreContext';
import { MagneticButton } from '../ui/MagneticButton';
import { useLanguage } from '../../i18n/LanguageContext';

export function Footer() {
  const { store } = useStore();
  const { tr, td } = useLanguage();

  const scrollToTop = () => {
    window.scrollTo({ top: 0, behavior: 'smooth' });
  };

  return (
    <footer className="site-footer">
      {/* Top Reservation Invitation Band */}
      <div className="container">
        <div className="footer-cta-band">
          <div>
            <span className="eyebrow">
              {tr('Wir freuen uns auf Sie', 'See You Tonight', 'Hẹn gặp bạn tối nay')}
            </span>
            <h2
              className="font-display"
              style={{ fontSize: 'clamp(1.75rem, 3vw, 2.65rem)', marginTop: '0.75rem', maxWidth: '640px' }}
            >
              {tr(
                'Reservieren Sie Ihren gemütlichen Tisch für einen genussvollen Abend.',
                'Reserve a warm, inviting table for an unforgettable evening.',
                'Giữ trước một góc bàn ấm cúng cho bữa tối trọn vẹn bên người thân.'
              )}
            </h2>
          </div>
          <div style={{ display: 'flex', flexWrap: 'wrap', gap: '0.9rem' }}>
            <MagneticButton to="/reservation" variant="gold">
              <span>{tr('Online reservieren', 'Reserve Online', 'Đặt bàn trực tuyến')}</span>
              <ArrowUpRight size={16} />
            </MagneticButton>
            <MagneticButton to="/menu" variant="outline">
              <span>{tr('Speisekarte ansehen', 'View Menu', 'Xem thực đơn')}</span>
            </MagneticButton>
          </div>
        </div>
      </div>

      <div className="hairline-brass" />

      <div className="container site-footer__grid">
        {/* Col 1: Brand Identity */}
        <div className="site-footer__brand">
          <Link to="/" className="brand-crest">
            <span className="brand-crest__emblem">
              <Flame size={18} />
            </span>
            <span className="brand-crest__text">
              <span className="brand-crest__name font-display">{store.store_name}</span>
              <span className="brand-crest__sub">
                {tr(
                  'HOLZKOHLEGRILL & WEINRESTAURANT',
                  'WOOD-FIRE GRILL & WINE BISTRO',
                  'NHÀ HÀNG NƯỚNG THAN & RƯỢU VANG'
                )}
              </span>
            </span>
          </Link>
          <p
            style={{
              marginTop: '1.15rem',
              fontSize: '0.92rem',
              color: 'var(--text-secondary)',
              maxWidth: '350px',
              lineHeight: 1.75,
            }}
          >
            {store.tagline
              ? td(store.tagline)
              : tr(
                  'Wo saftige Spezialitäten vom Holzkohlegrill auf frische Meeresfrüchte und erlesene Weine in warmer Atmosphäre treffen.',
                  'Where juicy charcoal-grilled dishes meet fresh seafood and fine wines in a warm, welcoming setting.',
                  'Nơi những món nướng than hồng thơm mọng hòa quyện cùng hải sản và rau củ tươi theo mùa trong không gian gần gũi, ấm áp.'
                )}
          </p>
          <div style={{ marginTop: '1.2rem' }}>
            <span className="badge-pill badge-pill--live">
              <span className="live-dot" />
              {store.is_open
                ? tr(
                    `Geöffnet • Noch ${store.available_tables} Tische frei`,
                    `Open now • ${store.available_tables} tables free`,
                    `Đang mở cửa • Còn ${store.available_tables} bàn trống`
                  )
                : tr(
                    'Ruhepause • Online-Reservierung aktiv',
                    'Paused • Online reservation open',
                    'Tạm nghỉ • Nhận đặt bàn trực tuyến'
                  )}
            </span>
          </div>
        </div>

        {/* Col 2: Explore */}
        <div>
          <h3 className="site-footer__heading">
            {tr('NAVIGATION', 'EXPLORE', 'DANH MỤC')}
          </h3>
          <ul className="site-footer__links">
            <li>
              <Link to="/">{tr('Startseite', 'Home', 'Trang chủ')}</Link>
            </li>
            <li>
              <Link to="/menu">{tr('Speisekarte & Bestellung', 'Menu & Ordering', 'Thực đơn & Gọi món')}</Link>
            </li>
            <li>
              <Link to="/reservation">{tr('Online-Reservierung', 'Online Reservation', 'Đặt bàn trực tuyến')}</Link>
            </li>
            <li>
              <Link to="/about">{tr('Über uns & Küchenteam', 'Story & Chefs', 'Câu chuyện & Đầu bếp')}</Link>
            </li>
            <li>
              <Link to="/contact">{tr('Kontakt & Private Feiern', 'Contact & Private Dining', 'Liên hệ & Đặt tiệc riêng')}</Link>
            </li>
          </ul>
        </div>

        {/* Col 3: Hours & Etiquette */}
        <div>
          <h3 className="site-footer__heading">
            {tr('ÖFFNUNGSZEITEN & HINWEISE', 'HOURS & NOTES', 'GIỜ MỞ CỬA & LƯU Ý')}
          </h3>
          <ul className="site-footer__info">
            <li>
              <Clock size={15} className="site-footer__icon" />
              <span>{td(store.opening_hours)}</span>
            </li>
            <li>
              <span style={{ color: 'var(--gold-300)', fontWeight: 600, fontSize: '0.82rem', whiteSpace: 'nowrap' }}>
                {tr('Dresscode:', 'Dress code:', 'Trang phục:')}
              </span>
              <span>{tr('Smart Casual, gepflegt', 'Smart casual', 'Lịch sự, trang nhã')}</span>
            </li>
            <li>
              <span style={{ color: 'var(--gold-300)', fontWeight: 600, fontSize: '0.82rem', whiteSpace: 'nowrap' }}>
                {tr('Privatsalon:', 'Private room:', 'Phòng riêng:')}
              </span>
              <span>
                {tr(
                  '6–12 Gäste (bitte 24 Std. vorab buchen)',
                  '6–12 guests (24h advance booking advised)',
                  'Nhóm 6–12 khách (nên đặt trước 24 giờ)'
                )}
              </span>
            </li>
          </ul>
        </div>

        {/* Col 4: Direct Contact */}
        <div>
          <h3 className="site-footer__heading">
            {tr('KONTAKT', 'CONTACT INFO', 'THÔNG TIN LIÊN HỆ')}
          </h3>
          <ul className="site-footer__info">
            {store.address && (
              <li>
                <MapPin size={15} className="site-footer__icon" />
                <span>{td(store.address)}</span>
              </li>
            )}
            {store.phone && (
              <li>
                <Phone size={15} className="site-footer__icon" />
                <a href={`tel:${store.phone.replace(/\s+/g, '')}`}>{store.phone}</a>
              </li>
            )}
            {store.email && (
              <li>
                <Mail size={15} className="site-footer__icon" />
                <a href={`mailto:${store.email}`}>{store.email}</a>
              </li>
            )}
          </ul>
        </div>
      </div>

      {/* Warm Editorial Watermark */}
      <div className="container">
        <div className="site-footer__watermark font-display" aria-hidden="true">
          {store.store_name}
        </div>
        <div className="site-footer__bottom">
          <span>
            © {new Date().getFullYear()} {store.store_name}.{' '}
            {tr(
              'Wir heißen Sie täglich herzlich willkommen.',
              'Welcoming you warmly every day.',
              'Hân hạnh đón tiếp quý khách mỗi ngày.'
            )}
          </span>
          <button
            type="button"
            onClick={scrollToTop}
            className="site-footer__top-btn"
          >
            {tr('Nach oben ↑', 'Back to top ↑', 'Về đầu trang ↑')}
          </button>
        </div>
      </div>

      <style>{`
        .site-footer {
          background:
            radial-gradient(circle at 20% 0%, rgba(212, 85, 59, 0.14), transparent 50%),
            radial-gradient(circle at 85% 15%, rgba(227, 162, 74, 0.12), transparent 50%),
            #120d0a;
          border-top: 1px solid var(--gold-border);
          padding-top: 4rem;
          padding-bottom: calc(2.5rem + env(safe-area-inset-bottom, 0px));
          overflow: hidden;
        }
        .footer-cta-band {
          display: flex;
          flex-wrap: wrap;
          align-items: center;
          justify-content: space-between;
          gap: 2rem;
          padding: 2.25rem 2.5rem;
          margin-bottom: 3.25rem;
          border-radius: var(--radius-lg);
          background: linear-gradient(135deg, rgba(227, 162, 74, 0.12) 0%, rgba(212, 85, 59, 0.14) 100%);
          border: 1px solid var(--gold-border);
        }
        .site-footer__grid {
          padding-block: 3.5rem;
          display: grid;
          grid-template-columns: 1.4fr 0.85fr 1.05fr 1.1fr;
          gap: 2.5rem;
        }
        .site-footer__heading {
          font-size: 0.76rem;
          font-weight: 700;
          letter-spacing: 0.14em;
          color: var(--gold-300);
          margin-bottom: 1.15rem;
        }
        .site-footer__links,
        .site-footer__info {
          list-style: none;
          display: flex;
          flex-direction: column;
          gap: 0.8rem;
          font-size: 0.92rem;
          color: var(--text-secondary);
        }
        .site-footer__links a {
          transition: color 0.25s ease, padding-left 0.25s ease;
        }
        .site-footer__links a:hover {
          color: var(--gold-300);
          padding-left: 5px;
        }
        .site-footer__info li {
          display: flex;
          align-items: flex-start;
          gap: 0.6rem;
          line-height: 1.58;
        }
        .site-footer__info a:hover {
          color: var(--gold-300);
        }
        .site-footer__icon {
          color: var(--gold-400);
          flex-shrink: 0;
          margin-top: 4px;
        }
        .site-footer__watermark {
          font-size: clamp(3.2rem, 10.5vw, 9.5rem);
          line-height: 0.95;
          text-align: center;
          letter-spacing: 0.04em;
          color: rgba(242, 196, 120, 0.07);
          user-select: none;
          padding-block: 0.85rem;
        }
        .site-footer__bottom {
          padding-top: 1.4rem;
          border-top: 1px solid var(--border-subtle);
          display: flex;
          flex-wrap: wrap;
          align-items: center;
          justify-content: space-between;
          gap: 1rem;
          font-size: 0.82rem;
          color: var(--text-muted);
        }
        .site-footer__top-btn {
          font-size: 0.8rem;
          font-weight: 600;
          color: var(--gold-300);
          transition: opacity 0.25s ease;
        }
        .site-footer__top-btn:hover {
          opacity: 0.8;
        }

        @media (max-width: 960px) {
          .site-footer__grid {
            grid-template-columns: 1fr 1fr;
          }
          .footer-cta-band {
            padding: 1.75rem;
          }
        }
        @media (max-width: 600px) {
          .site-footer__grid {
            grid-template-columns: 1fr;
          }
          .site-footer {
            padding-bottom: calc(5.5rem + env(safe-area-inset-bottom, 0px));
          }
        }
      `}</style>
    </footer>
  );
}
