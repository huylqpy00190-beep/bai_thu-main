import { Link } from 'react-router-dom';
import { Flame, MapPin, Phone, Mail, Clock, ArrowUpRight } from 'lucide-react';
import { useStore } from '../../context/StoreContext';
import { MagneticButton } from '../ui/MagneticButton';

export function Footer() {
  const { store } = useStore();

  const scrollToTop = () => {
    window.scrollTo({ top: 0, behavior: 'smooth' });
  };

  return (
    <footer className="site-footer">
      {/* Top Reservation Invitation Band */}
      <div className="container">
        <div className="footer-cta-band">
          <div>
            <span className="eyebrow">Đặt chỗ trước cho buổi tối hoàn mỹ</span>
            <h2
              className="font-display"
              style={{ fontSize: 'clamp(1.85rem, 3.2vw, 2.9rem)', marginTop: '0.6rem' }}
            >
              Hãy để ánh lửa than dẫn lối vị giác của Quý khách.
            </h2>
          </div>
          <div style={{ display: 'flex', flexWrap: 'wrap', gap: '0.9rem' }}>
            <MagneticButton to="/reservation" variant="gold">
              <span>Đặt Bàn Ngay</span>
              <ArrowUpRight size={16} />
            </MagneticButton>
            <MagneticButton to="/menu" variant="outline">
              <span>Xem Thực Đơn</span>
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
              <span className="brand-crest__sub font-mono">CONTEMPORARY GASTRONOMY</span>
            </span>
          </Link>
          <p
            style={{
              marginTop: '1.15rem',
              fontSize: '0.9rem',
              color: 'var(--text-secondary)',
              maxWidth: '340px',
              lineHeight: 1.75,
            }}
          >
            {store.tagline ||
              'Trải nghiệm ẩm thực Fine Dining đương đại tôn vinh nghệ thuật lửa than, hương khói tự nhiên và di sản nguyên liệu bản địa Việt Nam.'}
          </p>
          <div style={{ marginTop: '1.2rem' }}>
            <span className="badge-pill badge-pill--live">
              <span className="live-dot" />
              {store.is_open
                ? `Đang mở cửa • ${store.available_tables} bàn trống`
                : 'Tạm nghỉ • Mở đặt bàn trực tuyến'}
            </span>
          </div>
        </div>

        {/* Col 2: Explore */}
        <div>
          <h3 className="site-footer__heading font-mono">KHÁM PHÁ</h3>
          <ul className="site-footer__links">
            <li>
              <Link to="/">Trang Chủ</Link>
            </li>
            <li>
              <Link to="/menu">Thực Đơn &amp; Đặt Món</Link>
            </li>
            <li>
              <Link to="/reservation">Đặt Bàn Trực Tuyến</Link>
            </li>
            <li>
              <Link to="/about">Câu Chuyện &amp; Đầu Bếp</Link>
            </li>
            <li>
              <Link to="/contact">Liên Hệ &amp; Đặt Tiệc VIP</Link>
            </li>
          </ul>
        </div>

        {/* Col 3: Hours & Etiquette */}
        <div>
          <h3 className="site-footer__heading font-mono">KHUNG GIỜ &amp; QUY CHUẨN</h3>
          <ul className="site-footer__info">
            <li>
              <Clock size={15} className="site-footer__icon" />
              <span>{store.opening_hours}</span>
            </li>
            <li>
              <span className="font-mono" style={{ color: 'var(--gold-400)', fontSize: '0.75rem' }}>
                DRESS CODE:
              </span>
              <span>Smart Casual / Evening Elegance</span>
            </li>
            <li>
              <span className="font-mono" style={{ color: 'var(--gold-400)', fontSize: '0.75rem' }}>
                PRIVATE VIP:
              </span>
              <span>Phòng riêng 6–12 khách (Đặt trước 24h)</span>
            </li>
          </ul>
        </div>

        {/* Col 4: Direct Contact */}
        <div>
          <h3 className="site-footer__heading font-mono">LIÊN HỆ TRỰC TIẾP</h3>
          <ul className="site-footer__info">
            {store.address && (
              <li>
                <MapPin size={15} className="site-footer__icon" />
                <span>{store.address}</span>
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

      {/* Monumental Editorial Watermark */}
      <div className="container">
        <div className="site-footer__watermark font-display" aria-hidden="true">
          {store.store_name}
        </div>
        <div className="site-footer__bottom">
          <span>
            © {new Date().getFullYear()} {store.store_name}. Bảo lưu mọi quyền.
          </span>
          <button
            type="button"
            onClick={scrollToTop}
            className="site-footer__top-btn font-mono"
          >
            LÊN ĐẦU TRANG ↑
          </button>
        </div>
      </div>

      <style>{`
        .site-footer {
          background: #080706;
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
          padding-bottom: 3.5rem;
        }
        .site-footer__grid {
          padding-block: 3.75rem;
          display: grid;
          grid-template-columns: 1.4fr 0.85fr 1fr 1.1fr;
          gap: 2.5rem;
        }
        .site-footer__heading {
          font-size: 0.72rem;
          letter-spacing: 0.2em;
          color: var(--gold-400);
          margin-bottom: 1.2rem;
        }
        .site-footer__links,
        .site-footer__info {
          list-style: none;
          display: flex;
          flex-direction: column;
          gap: 0.78rem;
          font-size: 0.9rem;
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
          line-height: 1.55;
        }
        .site-footer__info a:hover {
          color: var(--gold-300);
        }
        .site-footer__icon {
          color: var(--gold-400);
          flex-shrink: 0;
          margin-top: 3px;
        }
        .site-footer__watermark {
          font-size: clamp(3.4rem, 11.5vw, 10.5rem);
          line-height: 0.9;
          text-align: center;
          text-transform: uppercase;
          letter-spacing: 0.06em;
          color: rgba(200, 164, 107, 0.06);
          user-select: none;
          padding-block: 1rem;
        }
        .site-footer__bottom {
          padding-top: 1.5rem;
          border-top: 1px solid var(--border-subtle);
          display: flex;
          flex-wrap: wrap;
          align-items: center;
          justify-content: space-between;
          gap: 1rem;
          font-size: 0.8rem;
          color: var(--text-muted);
        }
        .site-footer__top-btn {
          font-size: 0.73rem;
          letter-spacing: 0.16em;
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
