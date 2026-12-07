import { useEffect, useRef, useState } from 'react';
import { Link, NavLink, useLocation } from 'react-router-dom';
import { Flame, ShoppingBag, CalendarCheck2, PhoneCall, X, ArrowUpRight } from 'lucide-react';
import { useStore } from '../../context/StoreContext';
import { useCart } from '../../context/CartContext';
import { MagneticButton } from '../ui/MagneticButton';

const NAV_ITEMS = [
  {
    roman: 'I',
    label: 'Trang Chủ',
    subtitle: ' Tinh hoa lửa than & không gian nghệ thuật',
    path: '/',
    preview:
      'https://images.unsplash.com/photo-1517248135467-4c7edcad34c4?auto=format&fit=crop&w=1000&q=80',
  },
  {
    roman: 'II',
    label: 'Thực Đơn',
    subtitle: 'Tuyệt tác Wagyu, hải sản bản địa & cocktail khói',
    path: '/menu',
    preview:
      'https://images.unsplash.com/photo-1558030006-450675393462?auto=format&fit=crop&w=1000&q=80',
  },
  {
    roman: 'III',
    label: 'Đặt Bàn',
    subtitle: 'Giữ chỗ trực tuyến theo khung giờ thực tế',
    path: '/reservation',
    preview:
      'https://images.unsplash.com/photo-1559339352-11d035aa65de?auto=format&fit=crop&w=1000&q=80',
  },
  {
    roman: 'IV',
    label: 'Giới Thiệu',
    subtitle: 'Lịch sử thương hiệu, đội ngũ Bếp trưởng & triết lý',
    path: '/about',
    preview:
      'https://images.unsplash.com/photo-1577219491135-ce391730fb2c?auto=format&fit=crop&w=1000&q=80',
  },
  {
    roman: 'V',
    label: 'Liên Hệ',
    subtitle: 'Tọa độ Quận 1, đặt tiệc riêng VIP & hỗ trợ trực tiếp',
    path: '/contact',
    preview:
      'https://images.unsplash.com/photo-1414235077428-338989a2e8c0?auto=format&fit=crop&w=1000&q=80',
  },
];

export function Header() {
  const { store } = useStore();
  const { totalItems, openCart, activeReservationCode, activeOrderCode } = useCart();
  const location = useLocation();

  const [scrolled, setScrolled] = useState(false);
  const [hidden, setHidden] = useState(false);
  const [menuOpen, setMenuOpen] = useState(false);
  const [hoveredIdx, setHoveredIdx] = useState(0);

  const progressRef = useRef<HTMLDivElement | null>(null);
  const lastScrollY = useRef(0);

  useEffect(() => {
    setMenuOpen(false);
  }, [location.pathname]);

  useEffect(() => {
    document.body.style.overflow = menuOpen ? 'hidden' : '';
    return () => {
      document.body.style.overflow = '';
    };
  }, [menuOpen]);

  useEffect(() => {
    let rafId: number | null = null;

    const handleScroll = () => {
      if (rafId != null) return;
      rafId = window.requestAnimationFrame(() => {
        rafId = null;
        const y = window.scrollY;
        const maxScroll = Math.max(
          1,
          document.documentElement.scrollHeight - window.innerHeight
        );
        const ratio = Math.min(1, Math.max(0, y / maxScroll));
        if (progressRef.current) {
          progressRef.current.style.transform = `scaleX(${ratio.toFixed(4)})`;
        }

        setScrolled(y > 44);
        const delta = y - lastScrollY.current;
        if (y > 280 && delta > 8 && !menuOpen) {
          setHidden(true);
        } else if (delta < -6 || y < 120) {
          setHidden(false);
        }
        lastScrollY.current = y;
      });
    };

    handleScroll();
    window.addEventListener('scroll', handleScroll, { passive: true });
    return () => {
      if (rafId != null) window.cancelAnimationFrame(rafId);
      window.removeEventListener('scroll', handleScroll);
    };
  }, [menuOpen]);

  return (
    <>
      {/* Top Scroll Progress Hairline */}
      <div
        aria-hidden="true"
        style={{
          position: 'fixed',
          top: 0,
          left: 0,
          right: 0,
          height: '2.5px',
          zIndex: 960,
          background: 'rgba(255, 255, 255, 0.04)',
          pointerEvents: 'none',
        }}
      >
        <div
          ref={progressRef}
          style={{
            height: '100%',
            width: '100%',
            transformOrigin: '0% 50%',
            transform: 'scaleX(0)',
            background:
              'linear-gradient(90deg, var(--wine-400) 0%, var(--gold-400) 55%, var(--gold-200) 100%)',
            boxShadow: '0 0 12px rgba(200, 164, 107, 0.65)',
          }}
        />
      </div>

      <header
        className={`site-header ${scrolled ? 'site-header--scrolled' : ''} ${
          hidden && !menuOpen ? 'site-header--hidden' : ''
        }`}
      >
        <div className="container site-header__inner">
          {/* Brand Crest */}
          <Link to="/" className="brand-crest" data-cursor="Trang chủ">
            <span className="brand-crest__emblem" aria-hidden="true">
              <Flame size={18} strokeWidth={1.6} />
            </span>
            <span className="brand-crest__text">
              <span className="brand-crest__name font-display">{store.store_name}</span>
              <span className="brand-crest__sub font-mono">SAIGON • FINE DINING</span>
            </span>
          </Link>

          {/* Desktop Center Navigation */}
          <nav className="desktop-nav" aria-label="Điều hướng chính">
            {NAV_ITEMS.map((item) => (
              <NavLink
                key={item.path}
                to={item.path}
                end={item.path === '/'}
                className={({ isActive }) =>
                  `desktop-nav__link ${isActive ? 'is-active' : ''}`
                }
              >
                <span className="desktop-nav__roman font-mono">{item.roman}</span>
                <span>{item.label}</span>
              </NavLink>
            ))}
          </nav>

          {/* Right Actions: Live Ticket / Tasting Tray / Reserve CTA / Curtain Trigger */}
          <div className="header-actions">
            {(activeReservationCode || activeOrderCode) && (
              <Link
                to={activeReservationCode ? '/reservation' : '/menu'}
                className="header-ticket-pill font-mono"
                title="Xem mã đặt bàn / đơn món của bạn"
              >
                <CalendarCheck2 size={14} />
                <span>{activeReservationCode || activeOrderCode}</span>
              </Link>
            )}

            <button
              type="button"
              onClick={openCart}
              className="header-cart-btn"
              aria-label={`Khay chọn món (${totalItems} món)`}
              data-cursor="Giỏ món"
            >
              <ShoppingBag size={17} strokeWidth={1.75} />
              <span className="header-cart-btn__label">Khay món</span>
              {totalItems > 0 && (
                <span className="header-cart-btn__badge font-mono">{totalItems}</span>
              )}
            </button>

            <div className="header-cta-desktop">
              <MagneticButton
                to="/reservation"
                variant="gold"
                style={{ padding: '0.68rem 1.35rem', fontSize: '0.76rem' }}
              >
                Đặt Bàn
              </MagneticButton>
            </div>

            <button
              type="button"
              className={`curtain-toggle ${menuOpen ? 'is-open' : ''}`}
              aria-expanded={menuOpen}
              aria-label={menuOpen ? 'Đóng menu điều hướng' : 'Mở menu điều hướng'}
              onClick={() => setMenuOpen((v) => !v)}
            >
              <span className="curtain-toggle__lines" aria-hidden="true">
                <span />
                <span />
              </span>
              <span className="curtain-toggle__text font-mono">
                {menuOpen ? 'ĐÓNG' : 'MENU'}
              </span>
            </button>
          </div>
        </div>
      </header>

      {/* Fullscreen Architectural Curtain Menu */}
      <div
        className={`curtain-menu ${menuOpen ? 'is-open' : ''}`}
        aria-hidden={!menuOpen}
      >
        <div className="curtain-menu__backdrop" onClick={() => setMenuOpen(false)} />
        <div className="curtain-menu__panel">
          <div className="container curtain-menu__grid">
            <div className="curtain-menu__nav-col">
              <div className="eyebrow" style={{ marginBottom: '1.5rem' }}>
                Danh mục trải nghiệm
              </div>
              <ul className="curtain-menu__list">
                {NAV_ITEMS.map((item, idx) => (
                  <li
                    key={item.path}
                    style={{
                      transitionDelay: menuOpen ? `${80 + idx * 55}ms` : '0ms',
                    }}
                    className="curtain-menu__item"
                    onMouseEnter={() => setHoveredIdx(idx)}
                  >
                    <NavLink
                      to={item.path}
                      end={item.path === '/'}
                      onClick={() => setMenuOpen(false)}
                      className={({ isActive }) =>
                        `curtain-menu__link ${isActive ? 'is-active' : ''}`
                      }
                    >
                      <span className="curtain-menu__roman font-mono">{item.roman}</span>
                      <span className="curtain-menu__title-group">
                        <span className="curtain-menu__title font-display">
                          {item.label}
                        </span>
                        <span className="curtain-menu__desc">{item.subtitle}</span>
                      </span>
                      <ArrowUpRight className="curtain-menu__arrow" size={22} />
                    </NavLink>
                  </li>
                ))}
              </ul>
            </div>

            <div className="curtain-menu__preview-col">
              <div className="curtain-menu__preview-frame">
                <img
                  src={NAV_ITEMS[hoveredIdx]?.preview}
                  alt={NAV_ITEMS[hoveredIdx]?.label}
                />
                <div className="curtain-menu__preview-caption">
                  <span className="badge-pill badge-pill--live">
                    <span className="live-dot" />
                    {store.is_open
                      ? `Đang đón khách • ${store.available_tables} bàn trống`
                      : 'Tạm nghỉ đón khách trực tuyến'}
                  </span>
                </div>
              </div>

              <div className="curtain-menu__concierge">
                <div className="font-mono" style={{ fontSize: '0.73rem', color: 'var(--gold-400)', letterSpacing: '0.16em' }}>
                  CONCIERGE &amp; PRIVATE DINING
                </div>
                <p style={{ fontSize: '0.9rem', color: 'var(--text-secondary)', marginTop: '0.4rem' }}>
                  {store.address}
                </p>
                <p style={{ fontSize: '0.84rem', color: 'var(--text-muted)', marginTop: '0.25rem' }}>
                  {store.opening_hours}
                </p>
                <div style={{ display: 'flex', flexWrap: 'wrap', gap: '0.75rem', marginTop: '1rem' }}>
                  {store.phone && (
                    <a
                      href={`tel:${store.phone.replace(/\s+/g, '')}`}
                      className="btn-luxury btn-luxury--outline"
                      style={{ padding: '0.62rem 1.15rem', fontSize: '0.76rem' }}
                    >
                      <PhoneCall size={14} />
                      {store.phone}
                    </a>
                  )}
                  <Link
                    to="/reservation"
                    onClick={() => setMenuOpen(false)}
                    className="btn-luxury btn-luxury--gold"
                    style={{ padding: '0.62rem 1.25rem', fontSize: '0.76rem' }}
                  >
                    Đặt Bàn Ngay
                  </Link>
                </div>
              </div>
            </div>
          </div>

          <button
            type="button"
            className="curtain-menu__close-fab"
            onClick={() => setMenuOpen(false)}
            aria-label="Đóng menu"
          >
            <X size={20} />
          </button>
        </div>
      </div>

      <style>{`
        .site-header {
          position: fixed;
          top: 0;
          left: 0;
          right: 0;
          height: var(--header-h);
          z-index: 900;
          background: linear-gradient(180deg, rgba(12, 10, 9, 0.82) 0%, rgba(12, 10, 9, 0.25) 75%, transparent 100%);
          transition:
            transform 0.45s var(--ease-luxury),
            background-color 0.35s ease,
            border-color 0.35s ease,
            backdrop-filter 0.35s ease;
          border-bottom: 1px solid transparent;
        }
        .site-header--scrolled {
          background: rgba(12, 10, 9, 0.95);
          backdrop-filter: blur(20px);
          border-bottom-color: var(--gold-border);
        }
        .site-header--hidden {
          transform: translate3d(0, -105%, 0);
        }
        .site-header__inner {
          height: 100%;
          display: flex;
          align-items: center;
          justify-content: space-between;
          gap: 1.25rem;
        }
        .brand-crest {
          display: inline-flex;
          align-items: center;
          gap: 0.78rem;
          flex-shrink: 0;
        }
        .brand-crest__emblem {
          width: 38px;
          height: 38px;
          border-radius: 50%;
          display: grid;
          place-items: center;
          border: 1px solid var(--gold-border-strong);
          background: radial-gradient(circle at 30% 30%, rgba(200, 164, 107, 0.25), rgba(122, 26, 40, 0.2));
          color: var(--gold-300);
          transition: transform 0.45s var(--ease-luxury);
        }
        .brand-crest:hover .brand-crest__emblem {
          transform: rotate(12deg) scale(1.06);
        }
        .brand-crest__text {
          display: flex;
          flex-direction: column;
        }
        .brand-crest__name {
          font-size: 1.45rem;
          font-weight: 600;
          letter-spacing: 0.02em;
          color: var(--text-primary);
          line-height: 1;
        }
        .brand-crest__sub {
          font-size: 0.62rem;
          letter-spacing: 0.24em;
          color: var(--gold-400);
          margin-top: 3px;
        }
        .desktop-nav {
          display: flex;
          align-items: center;
          gap: 1.45rem;
          flex-shrink: 0;
        }
        .desktop-nav__link {
          position: relative;
          display: inline-flex;
          align-items: baseline;
          gap: 0.32rem;
          padding-block: 0.35rem;
          font-size: 0.81rem;
          font-weight: 500;
          letter-spacing: 0.07em;
          text-transform: uppercase;
          white-space: nowrap;
          color: var(--text-secondary);
          transition: color 0.3s ease;
        }
        .desktop-nav__roman {
          font-size: 0.65rem;
          color: var(--gold-400);
          opacity: 0.75;
        }
        .desktop-nav__link::after {
          content: '';
          position: absolute;
          left: 0;
          right: 0;
          bottom: 0;
          height: 1px;
          background: var(--gold-300);
          transform: scaleX(0);
          transform-origin: right center;
          transition: transform 0.4s var(--ease-luxury);
        }
        .desktop-nav__link:hover,
        .desktop-nav__link.is-active {
          color: var(--text-primary);
        }
        .desktop-nav__link:hover::after,
        .desktop-nav__link.is-active::after {
          transform: scaleX(1);
          transform-origin: left center;
        }
        .header-actions {
          display: flex;
          align-items: center;
          gap: 0.7rem;
        }
        .header-ticket-pill {
          display: inline-flex;
          align-items: center;
          gap: 0.38rem;
          padding: 0.42rem 0.75rem;
          border-radius: var(--radius-pill);
          background: rgba(56, 161, 121, 0.14);
          border: 1px solid rgba(56, 161, 121, 0.4);
          color: #6ee7b7;
          font-size: 0.73rem;
          white-space: nowrap;
          flex-shrink: 0;
        }
        .header-cart-btn {
          position: relative;
          display: inline-flex;
          align-items: center;
          gap: 0.5rem;
          padding: 0.56rem 0.95rem;
          border-radius: var(--radius-pill);
          border: 1px solid var(--border-strong);
          background: rgba(255, 255, 255, 0.04);
          color: var(--text-primary);
          font-size: 0.8rem;
          font-weight: 500;
          white-space: nowrap;
          flex-shrink: 0;
          transition: border-color 0.3s ease, background-color 0.3s ease;
        }
        .header-cart-btn:hover {
          border-color: var(--gold-400);
          background: rgba(200, 164, 107, 0.12);
        }
        .header-cart-btn__badge {
          min-width: 20px;
          height: 20px;
          padding-inline: 5px;
          border-radius: 99px;
          background: var(--gold-400);
          color: #120e0c;
          font-size: 0.72rem;
          font-weight: 700;
          display: inline-grid;
          place-items: center;
        }
        .curtain-toggle {
          display: none;
          align-items: center;
          gap: 0.55rem;
          padding: 0.55rem 0.85rem;
          border-radius: var(--radius-pill);
          border: 1px solid var(--gold-border);
          background: rgba(200, 164, 107, 0.06);
          color: var(--gold-200);
          flex-shrink: 0;
        }
        .curtain-toggle__lines {
          width: 18px;
          height: 10px;
          position: relative;
          display: inline-block;
        }
        .curtain-toggle__lines span {
          position: absolute;
          left: 0;
          width: 100%;
          height: 1.5px;
          background: currentColor;
          transition: transform 0.35s var(--ease-luxury), top 0.35s var(--ease-luxury);
        }
        .curtain-toggle__lines span:first-child { top: 1px; }
        .curtain-toggle__lines span:last-child { top: 8px; width: 72%; right: 0; left: auto; }
        .curtain-toggle.is-open .curtain-toggle__lines span:first-child {
          top: 4.5px;
          transform: rotate(45deg);
        }
        .curtain-toggle.is-open .curtain-toggle__lines span:last-child {
          top: 4.5px;
          width: 100%;
          transform: rotate(-45deg);
        }
        .curtain-toggle__text {
          font-size: 0.68rem;
          letter-spacing: 0.16em;
        }

        /* Fullscreen Curtain Menu */
        .curtain-menu {
          position: fixed;
          inset: 0;
          z-index: 890;
          pointer-events: none;
          visibility: hidden;
          transition: visibility 0.55s;
        }
        .curtain-menu.is-open {
          pointer-events: auto;
          visibility: visible;
        }
        .curtain-menu__backdrop {
          position: absolute;
          inset: 0;
          background: rgba(5, 4, 4, 0.72);
          opacity: 0;
          transition: opacity 0.45s ease;
        }
        .curtain-menu.is-open .curtain-menu__backdrop {
          opacity: 1;
        }
        .curtain-menu__panel {
          position: absolute;
          inset: 0;
          background: radial-gradient(circle at 80% 20%, rgba(122, 26, 40, 0.22), transparent 50%),
            var(--bg-obsidian);
          padding-top: calc(var(--header-h) + 2rem);
          padding-bottom: 2.5rem;
          overflow-y: auto;
          transform: translate3d(0, -100%, 0);
          transition: transform 0.65s var(--ease-luxury);
          display: flex;
          align-items: center;
        }
        .curtain-menu.is-open .curtain-menu__panel {
          transform: translate3d(0, 0, 0);
        }
        .curtain-menu__grid {
          display: grid;
          grid-template-columns: 1.2fr 0.85fr;
          gap: clamp(2rem, 5vw, 5rem);
          align-items: center;
        }
        .curtain-menu__list {
          list-style: none;
          display: flex;
          flex-direction: column;
          border-top: 1px solid var(--border-subtle);
        }
        .curtain-menu__item {
          border-bottom: 1px solid var(--border-subtle);
          opacity: 0;
          transform: translate3d(0, 22px, 0);
          transition: opacity 0.55s var(--ease-luxury), transform 0.55s var(--ease-luxury);
        }
        .curtain-menu.is-open .curtain-menu__item {
          opacity: 1;
          transform: translate3d(0, 0, 0);
        }
        .curtain-menu__link {
          display: flex;
          align-items: center;
          gap: 1.25rem;
          padding: 1.15rem 0.4rem;
          transition: padding-left 0.35s var(--ease-luxury), color 0.3s ease;
        }
        .curtain-menu__link:hover,
        .curtain-menu__link.is-active {
          padding-left: 1rem;
          color: var(--gold-300);
        }
        .curtain-menu__roman {
          font-size: 0.8rem;
          color: var(--gold-400);
          width: 28px;
        }
        .curtain-menu__title-group {
          flex: 1;
          display: flex;
          flex-direction: column;
        }
        .curtain-menu__title {
          font-size: clamp(1.85rem, 3.2vw, 2.85rem);
          line-height: 1.1;
        }
        .curtain-menu__desc {
          font-size: 0.82rem;
          color: var(--text-muted);
          margin-top: 0.2rem;
        }
        .curtain-menu__arrow {
          opacity: 0.35;
          transition: transform 0.35s var(--ease-luxury), opacity 0.3s ease;
        }
        .curtain-menu__link:hover .curtain-menu__arrow {
          opacity: 1;
          transform: translate(4px, -4px);
        }
        .curtain-menu__preview-frame {
          position: relative;
          aspect-ratio: 16 / 10;
          border-radius: var(--radius-md);
          overflow: hidden;
          border: 1px solid var(--gold-border);
          box-shadow: var(--shadow-luxury);
        }
        .curtain-menu__preview-frame img {
          width: 100%;
          height: 100%;
          object-fit: cover;
          transition: transform 0.7s var(--ease-luxury);
        }
        .curtain-menu__preview-caption {
          position: absolute;
          left: 1rem;
          bottom: 1rem;
        }
        .curtain-menu__concierge {
          margin-top: 1.5rem;
          padding: 1.35rem;
          border-radius: var(--radius-md);
          background: rgba(255, 255, 255, 0.03);
          border: 1px solid var(--border-subtle);
        }
        .curtain-menu__close-fab {
          position: fixed;
          top: 1.25rem;
          right: 1.25rem;
          width: 42px;
          height: 42px;
          border-radius: 50%;
          border: 1px solid var(--gold-border);
          background: rgba(20, 16, 14, 0.85);
          color: var(--text-primary);
          display: none;
          place-items: center;
        }

        @media (max-width: 1120px) {
          .desktop-nav,
          .header-cta-desktop {
            display: none;
          }
          .curtain-toggle {
            display: inline-flex;
          }
        }
        @media (max-width: 820px) {
          .curtain-menu__grid {
            grid-template-columns: 1fr;
          }
          .curtain-menu__preview-frame {
            display: none;
          }
          .header-cart-btn {
            width: 38px;
            height: 38px;
            padding: 0;
            justify-content: center;
            flex-shrink: 0;
          }
          .header-cart-btn__label {
            display: none;
          }
          .header-cart-btn__badge {
            position: absolute;
            top: -4px;
            right: -4px;
            min-width: 17px;
            height: 17px;
            font-size: 0.65rem;
          }
          .header-ticket-pill {
            width: 38px;
            height: 38px;
            padding: 0;
            justify-content: center;
            flex-shrink: 0;
          }
          .header-ticket-pill span {
            display: none;
          }
        }
      `}</style>
    </>
  );
}
