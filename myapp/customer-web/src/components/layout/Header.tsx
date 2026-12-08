import { useEffect, useRef, useState } from 'react';
import { Link, NavLink, useLocation } from 'react-router-dom';
import { Flame, ShoppingBag, CalendarCheck2, PhoneCall, X, ArrowUpRight } from 'lucide-react';
import { useStore } from '../../context/StoreContext';
import { useCart } from '../../context/CartContext';
import { MagneticButton } from '../ui/MagneticButton';
import { LanguageSwitcher, useLanguage } from '../../i18n/LanguageContext';

export function Header() {
  const { store } = useStore();
  const { totalItems, openCart, activeReservationCode, activeOrderCode } = useCart();
  const { tr, td } = useLanguage();
  const location = useLocation();

  const navItems = [
    {
      num: '01',
      label: tr('Startseite', 'Home', 'Trang chủ'),
      subtitle: tr(
        'Warmes Ambiente & Spezialitäten vom Holzkohlegrill',
        'Warm ambience & signature wood-fire dishes',
        'Không gian ấm cúng & món ngon nướng than hồng'
      ),
      path: '/',
      preview:
        'https://images.unsplash.com/photo-1517248135467-4c7edcad34c4?auto=format&fit=crop&w=1000&q=80',
    },
    {
      num: '02',
      label: tr('Speisekarte', 'Menu', 'Thực đơn'),
      subtitle: tr(
        'Holzkohlegrill, fangfrische Meeresfrüchte & erlesene Weine',
        'Charcoal grill, fresh daily seafood & fine wines',
        'Món nướng than hồng, hải sản tươi trong ngày & đồ uống'
      ),
      path: '/menu',
      preview:
        'https://images.unsplash.com/photo-1558030006-450675393462?auto=format&fit=crop&w=1000&q=80',
    },
    {
      num: '03',
      label: tr('Reservierung', 'Reservations', 'Đặt bàn'),
      subtitle: tr(
        'Freie Zeiten wählen und Ihren Tisch kostenfrei reservieren',
        'Choose available times and reserve your table free of charge',
        'Chọn khung giờ còn trống và giữ chỗ trước miễn phí'
      ),
      path: '/reservation',
      preview:
        'https://images.unsplash.com/photo-1559339352-11d035aa65de?auto=format&fit=crop&w=1000&q=80',
    },
    {
      num: '04',
      label: tr('Über uns', 'Our Story', 'Câu chuyện'),
      subtitle: tr(
        'Unsere Feuerküche, das Küchenteam & ausgewählte Zutaten',
        'Our hearth philosophy, culinary team & daily ingredients',
        'Hành trình bếp lửa, đội ngũ đầu bếp & nguồn nguyên liệu'
      ),
      path: '/about',
      preview:
        'https://images.unsplash.com/photo-1577219491135-ce391730fb2c?auto=format&fit=crop&w=1000&q=80',
    },
    {
      num: '05',
      label: tr('Kontakt', 'Contact', 'Liên hệ'),
      subtitle: tr(
        'Adresse, Beratung für private Feiern & Anfahrt',
        'Location, private dining inquiries & directions',
        'Địa chỉ Quận 1, tư vấn đặt tiệc riêng & chỉ đường'
      ),
      path: '/contact',
      preview:
        'https://images.unsplash.com/photo-1414235077428-338989a2e8c0?auto=format&fit=crop&w=1000&q=80',
    },
  ];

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

        setScrolled(y > 36);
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
          height: '3px',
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
            boxShadow: '0 0 12px rgba(227, 162, 74, 0.7)',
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
          <Link to="/" className="brand-crest" data-cursor={tr('Startseite', 'Home', 'Trang chủ')}>
            <span className="brand-crest__emblem" aria-hidden="true">
              <Flame size={18} strokeWidth={1.8} />
            </span>
            <span className="brand-crest__text">
              <span className="brand-crest__name font-display">{store.store_name}</span>
              <span className="brand-crest__sub">
                {tr('HOLZKOHLEGRILL & WEIN', 'WOOD-FIRE & WINE', 'BẾP LỬA THAN • QUẬN 1')}
              </span>
            </span>
          </Link>

          {/* Desktop Center Navigation */}
          <nav className="desktop-nav" aria-label={tr('Hauptnavigation', 'Main navigation', 'Điều hướng chính')}>
            {navItems.map((item) => (
              <NavLink
                key={item.path}
                to={item.path}
                end={item.path === '/'}
                className={({ isActive }) =>
                  `desktop-nav__link ${isActive ? 'is-active' : ''}`
                }
              >
                <span>{item.label}</span>
              </NavLink>
            ))}
          </nav>

          {/* Right Actions */}
          <div className="header-actions">
            <LanguageSwitcher compact />

            {(activeReservationCode || activeOrderCode) && (
              <Link
                to={activeReservationCode ? '/reservation' : '/menu'}
                className="header-ticket-pill font-mono"
                title={tr(
                  'Ihre Reservierung / Bestellung ansehen',
                  'View your reservation / order',
                  'Xem mã đặt bàn / đơn món của bạn'
                )}
              >
                <CalendarCheck2 size={14} />
                <span>{activeReservationCode || activeOrderCode}</span>
              </Link>
            )}

            <button
              type="button"
              onClick={openCart}
              className="header-cart-btn"
              aria-label={tr(
                `Ihre Auswahl (${totalItems})`,
                `Selected dishes (${totalItems})`,
                `Giỏ món đã chọn (${totalItems} món)`
              )}
              data-cursor={tr('Auswahl', 'Order', 'Giỏ món')}
            >
              <ShoppingBag size={17} strokeWidth={1.8} />
              <span className="header-cart-btn__label">{tr('Auswahl', 'Order', 'Giỏ món')}</span>
              {totalItems > 0 && (
                <span className="header-cart-btn__badge font-mono">{totalItems}</span>
              )}
            </button>

            <div className="header-cta-desktop">
              <MagneticButton
                to="/reservation"
                variant="gold"
                style={{ padding: '0.68rem 1.25rem', fontSize: '0.82rem' }}
              >
                {tr('Tisch reservieren', 'Book a Table', 'Đặt bàn ngay')}
              </MagneticButton>
            </div>

            <button
              type="button"
              className={`curtain-toggle ${menuOpen ? 'is-open' : ''}`}
              aria-expanded={menuOpen}
              aria-label={menuOpen ? tr('Menü schließen', 'Close menu', 'Đóng danh mục') : tr('Menü öffnen', 'Open menu', 'Mở danh mục')}
              onClick={() => setMenuOpen((v) => !v)}
            >
              <span className="curtain-toggle__lines" aria-hidden="true">
                <span />
                <span />
              </span>
              <span className="curtain-toggle__text">
                {menuOpen ? tr('Schließen', 'Close', 'Đóng') : tr('Menü', 'Menu', 'Danh mục')}
              </span>
            </button>
          </div>
        </div>
      </header>

      {/* Fullscreen Curtain Menu */}
      <div
        className={`curtain-menu ${menuOpen ? 'is-open' : ''}`}
        aria-hidden={!menuOpen}
      >
        <div className="curtain-menu__backdrop" onClick={() => setMenuOpen(false)} />
        <div className="curtain-menu__panel">
          <div className="container curtain-menu__grid">
            <div className="curtain-menu__nav-col">
              <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', gap: '1rem', marginBottom: '1.4rem', flexWrap: 'wrap' }}>
                <div className="eyebrow">
                  {tr('Restaurant entdecken', 'Explore Restaurant', 'Khám phá nhà hàng')}
                </div>
                <LanguageSwitcher />
              </div>
              <ul className="curtain-menu__list">
                {navItems.map((item, idx) => (
                  <li
                    key={item.path}
                    style={{
                      transitionDelay: menuOpen ? `${70 + idx * 50}ms` : '0ms',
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
                      <span className="curtain-menu__roman font-mono">{item.num}</span>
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
                  src={navItems[hoveredIdx]?.preview}
                  alt={navItems[hoveredIdx]?.label}
                />
                <div className="curtain-menu__preview-caption">
                  <span className="badge-pill badge-pill--live">
                    <span className="live-dot" />
                    {store.is_open
                      ? tr(
                          `Geöffnet • Noch ${store.available_tables} Tische frei`,
                          `Open now • ${store.available_tables} tables available`,
                          `Đang đón khách • Còn ${store.available_tables} bàn trống`
                        )
                      : tr(
                          'Derzeit Ruhepause • Vorreservierung möglich',
                          'Currently paused • Advance booking open',
                          'Tạm nghỉ • Vẫn nhận đặt bàn trước'
                        )}
                  </span>
                </div>
              </div>

              <div className="curtain-menu__concierge">
                <div style={{ fontSize: '0.75rem', fontWeight: 700, color: 'var(--gold-300)', letterSpacing: '0.12em', textTransform: 'uppercase' }}>
                  {tr('Kontakt & Private Feiern', 'Contact & Private Events', 'Liên hệ & Đặt tiệc riêng')}
                </div>
                <p style={{ fontSize: '0.92rem', color: 'var(--text-secondary)', marginTop: '0.4rem' }}>
                  {td(store.address)}
                </p>
                <p style={{ fontSize: '0.84rem', color: 'var(--text-muted)', marginTop: '0.25rem' }}>
                  {td(store.opening_hours)}
                </p>
                <div style={{ display: 'flex', flexWrap: 'wrap', gap: '0.75rem', marginTop: '1rem' }}>
                  {store.phone && (
                    <a
                      href={`tel:${store.phone.replace(/\s+/g, '')}`}
                      className="btn-luxury btn-luxury--outline"
                      style={{ padding: '0.62rem 1.15rem', fontSize: '0.8rem' }}
                    >
                      <PhoneCall size={14} />
                      {store.phone}
                    </a>
                  )}
                  <Link
                    to="/reservation"
                    onClick={() => setMenuOpen(false)}
                    className="btn-luxury btn-luxury--gold"
                    style={{ padding: '0.62rem 1.25rem', fontSize: '0.8rem' }}
                  >
                    {tr('Tisch reservieren', 'Book a Table', 'Đặt bàn ngay')}
                  </Link>
                </div>
              </div>
            </div>
          </div>

          <button
            type="button"
            className="curtain-menu__close-fab"
            onClick={() => setMenuOpen(false)}
            aria-label={tr('Menü schließen', 'Close menu', 'Đóng danh mục')}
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
          background: linear-gradient(180deg, rgba(23, 17, 13, 0.88) 0%, rgba(23, 17, 13, 0.35) 78%, transparent 100%);
          transition:
            transform 0.42s var(--ease-luxury),
            background-color 0.32s ease,
            border-color 0.32s ease,
            backdrop-filter 0.32s ease;
          border-bottom: 1px solid transparent;
        }
        .site-header--scrolled {
          background: rgba(23, 17, 13, 0.94);
          backdrop-filter: blur(20px);
          border-bottom-color: var(--gold-border);
          box-shadow: 0 12px 34px rgba(0, 0, 0, 0.38);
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
          width: 40px;
          height: 40px;
          border-radius: 50%;
          display: grid;
          place-items: center;
          border: 1px solid var(--gold-border-strong);
          background: radial-gradient(circle at 30% 30%, rgba(242, 196, 120, 0.32), rgba(212, 85, 59, 0.25));
          color: var(--gold-200);
          box-shadow: 0 0 18px rgba(227, 162, 74, 0.22);
          transition: transform 0.45s var(--ease-luxury);
        }
        .brand-crest:hover .brand-crest__emblem {
          transform: rotate(10deg) scale(1.07);
        }
        .brand-crest__text {
          display: flex;
          flex-direction: column;
        }
        .brand-crest__name {
          font-size: 1.42rem;
          font-weight: 700;
          letter-spacing: 0.01em;
          color: var(--text-primary);
          line-height: 1.05;
        }
        .brand-crest__sub {
          font-size: 0.62rem;
          font-weight: 600;
          letter-spacing: 0.18em;
          color: var(--gold-300);
          margin-top: 3px;
        }
        .desktop-nav {
          display: flex;
          align-items: center;
          gap: 0.4rem;
          padding: 0.32rem 0.45rem;
          border-radius: var(--radius-pill);
          background: rgba(255, 248, 238, 0.045);
          border: 1px solid rgba(242, 196, 120, 0.16);
          backdrop-filter: blur(10px);
          flex-shrink: 0;
        }
        .desktop-nav__link {
          position: relative;
          display: inline-flex;
          align-items: center;
          padding: 0.46rem 1.05rem;
          border-radius: var(--radius-pill);
          font-size: 0.86rem;
          font-weight: 500;
          white-space: nowrap;
          color: var(--text-secondary);
          transition: color 0.25s ease, background-color 0.25s ease;
        }
        .desktop-nav__link:hover {
          color: var(--text-primary);
          background: rgba(242, 196, 120, 0.09);
        }
        .desktop-nav__link.is-active {
          color: #1c120c;
          font-weight: 600;
          background: linear-gradient(135deg, var(--gold-200), var(--gold-400));
          box-shadow: 0 4px 14px rgba(227, 162, 74, 0.32);
        }
        .header-actions {
          display: flex;
          align-items: center;
          gap: 0.65rem;
        }
        .header-ticket-pill {
          display: inline-flex;
          align-items: center;
          gap: 0.38rem;
          padding: 0.44rem 0.78rem;
          border-radius: var(--radius-pill);
          background: rgba(63, 168, 124, 0.16);
          border: 1px solid rgba(63, 168, 124, 0.45);
          color: #7bf1be;
          font-size: 0.75rem;
          white-space: nowrap;
          flex-shrink: 0;
        }
        .header-cart-btn {
          position: relative;
          display: inline-flex;
          align-items: center;
          gap: 0.5rem;
          padding: 0.56rem 0.98rem;
          border-radius: var(--radius-pill);
          border: 1px solid var(--border-strong);
          background: rgba(255, 248, 238, 0.06);
          color: var(--text-primary);
          font-size: 0.84rem;
          font-weight: 500;
          white-space: nowrap;
          flex-shrink: 0;
          transition: border-color 0.28s ease, background-color 0.28s ease;
        }
        .header-cart-btn:hover {
          border-color: var(--gold-300);
          background: rgba(227, 162, 74, 0.15);
        }
        .header-cart-btn__badge {
          min-width: 20px;
          height: 20px;
          padding-inline: 5px;
          border-radius: 99px;
          background: var(--gold-400);
          color: #1a110c;
          font-size: 0.73rem;
          font-weight: 700;
          display: inline-grid;
          place-items: center;
        }
        .curtain-toggle {
          display: none;
          align-items: center;
          gap: 0.55rem;
          padding: 0.55rem 0.9rem;
          border-radius: var(--radius-pill);
          border: 1px solid var(--gold-border-strong);
          background: rgba(227, 162, 74, 0.1);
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
          font-size: 0.76rem;
          font-weight: 600;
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
          background: rgba(10, 6, 4, 0.76);
          opacity: 0;
          transition: opacity 0.45s ease;
        }
        .curtain-menu.is-open .curtain-menu__backdrop {
          opacity: 1;
        }
        .curtain-menu__panel {
          position: absolute;
          inset: 0;
          background:
            radial-gradient(circle at 80% 20%, rgba(212, 85, 59, 0.22), transparent 50%),
            radial-gradient(circle at 20% 80%, rgba(227, 162, 74, 0.14), transparent 50%),
            var(--bg-obsidian);
          padding-top: calc(var(--header-h) + 2rem);
          padding-bottom: 2.5rem;
          overflow-y: auto;
          transform: translate3d(0, -100%, 0);
          transition: transform 0.62s var(--ease-luxury);
          display: flex;
          align-items: flex-start;
        }
        .curtain-menu.is-open .curtain-menu__panel {
          transform: translate3d(0, 0, 0);
        }
        .curtain-menu__grid {
          margin-block: auto;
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
          transition: opacity 0.5s var(--ease-luxury), transform 0.5s var(--ease-luxury);
        }
        .curtain-menu.is-open .curtain-menu__item {
          opacity: 1;
          transform: translate3d(0, 0, 0);
        }
        .curtain-menu__link {
          display: flex;
          align-items: center;
          gap: 1.2rem;
          padding: 1.1rem 0.4rem;
          transition: padding-left 0.32s var(--ease-luxury), color 0.28s ease;
        }
        .curtain-menu__link:hover,
        .curtain-menu__link.is-active {
          padding-left: 1rem;
          color: var(--gold-300);
        }
        .curtain-menu__roman {
          font-size: 0.82rem;
          color: var(--gold-400);
          width: 28px;
        }
        .curtain-menu__title-group {
          flex: 1;
          display: flex;
          flex-direction: column;
        }
        .curtain-menu__title {
          font-size: clamp(1.75rem, 3vw, 2.55rem);
          line-height: 1.15;
        }
        .curtain-menu__desc {
          font-size: 0.84rem;
          color: var(--text-muted);
          margin-top: 0.22rem;
        }
        .curtain-menu__arrow {
          opacity: 0.38;
          transition: transform 0.32s var(--ease-luxury), opacity 0.28s ease;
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
          margin-top: 1.4rem;
          padding: 1.35rem;
          border-radius: var(--radius-md);
          background: rgba(255, 248, 238, 0.045);
          border: 1px solid var(--gold-border);
        }
        .curtain-menu__close-fab {
          position: fixed;
          top: 1.25rem;
          right: 1.25rem;
          width: 42px;
          height: 42px;
          border-radius: 50%;
          border: 1px solid var(--gold-border);
          background: rgba(28, 20, 15, 0.88);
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
            font-size: 0.66rem;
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
