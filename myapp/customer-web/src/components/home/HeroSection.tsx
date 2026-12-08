import { useEffect, useRef } from 'react';
import { Sparkles, ArrowRight, Flame, Clock, Utensils, Wine } from 'lucide-react';
import { useStore } from '../../context/StoreContext';
import { formatCurrency, resolveMediaUrl } from '../../services/api';
import { MagneticButton } from '../ui/MagneticButton';
import { Reveal } from '../ui/Reveal';
import {
  BlurText,
  CircularText,
  EmberParticles,
  ShinyText,
  SoftAurora,
  SpotlightCard,
  StarBorder,
  TiltedCard,
} from '../motion/HearthMotion';
import { useLanguage } from '../../i18n/LanguageContext';

export function HeroSection() {
  const { store, featuredProducts, activeHappyHour, openDishDetail } = useStore();
  const { lang, tr, td } = useLanguage();
  const bgRef = useRef<HTMLImageElement | null>(null);
  const spotlightDish = featuredProducts[0] || null;

  useEffect(() => {
    if (window.matchMedia('(prefers-reduced-motion: reduce)').matches) return;
    let rafId: number | null = null;

    const onScroll = () => {
      if (rafId != null) return;
      rafId = window.requestAnimationFrame(() => {
        rafId = null;
        const img = bgRef.current;
        if (!img) return;
        const y = window.scrollY;
        if (y > window.innerHeight * 1.2) return;
        const shift = y * 0.2;
        img.style.transform = `translate3d(0, ${shift.toFixed(1)}px, 0) scale(1.07)`;
      });
    };

    window.addEventListener('scroll', onScroll, { passive: true });
    return () => {
      if (rafId != null) window.cancelAnimationFrame(rafId);
      window.removeEventListener('scroll', onScroll);
    };
  }, []);

  return (
    <section
      className="hero-stage"
      aria-label={tr('Restaurant-Vorstellung', 'Restaurant Introduction', 'Giới thiệu nhà hàng')}
    >
      {/* Warm Hearth Backdrop + React Bits Pro Aurora & Interactive Ember Particles */}
      <div className="hero-stage__media" aria-hidden="true">
        <img
          ref={bgRef}
          src="https://images.unsplash.com/photo-1544025162-d76694265947?auto=format&fit=crop&w=2000&q=85"
          alt=""
          fetchPriority="high"
          className="hero-stage__bg-img"
        />
        <div className="hero-stage__overlay" />
        <SoftAurora intensity={0.74} />
        <EmberParticles count={26} />
      </div>

      <div className="container hero-stage__content">
        <div className="hero-stage__main">
          {/* Live Status & Happy Hour Bar with ShinyText */}
          <Reveal delayMs={70}>
            <div className="hero-status-row">
              <span className="badge-pill badge-pill--live">
                <span className="live-dot" />
                {store.is_open
                  ? tr(
                      `Geöffnet • Noch ${store.available_tables}/${store.total_tables} Tische frei`,
                      `Open now • ${store.available_tables}/${store.total_tables} tables available`,
                      `Đang mở cửa • Còn ${store.available_tables}/${store.total_tables} bàn trống`
                    )
                  : tr(
                      'Derzeit Ruhepause • Vorreservierung geöffnet',
                      'Currently paused • Advance booking open',
                      'Đang tạm nghỉ • Nhận đặt bàn trước'
                    )}
              </span>
              {activeHappyHour ? (
                <span className="badge-pill badge-pill--wine">
                  <Sparkles size={13} />
                  <span>
                    {activeHappyHour.name} (-{activeHappyHour.discount_percent}%)
                  </span>
                </span>
              ) : (
                <span className="badge-pill badge-pill--gold">
                  <Wine size={13} />{' '}
                  <ShinyText>
                    {tr(
                      'Offener Holzkohlegrill & Weinkeller',
                      'Open Charcoal Hearth & Wine Cellar',
                      'Bếp lửa than hồng & Hầm rượu vang'
                    )}
                  </ShinyText>
                </span>
              )}
            </div>
          </Reveal>

          {/* React Bits Pro BlurText + Flowing Gradient Headline */}
          <div style={{ marginTop: '1.35rem' }}>
            <BlurText
              key={lang}
              as="h1"
              baseDelayMs={110}
              stepDelayMs={58}
              highlightLastLine
              lines={
                lang === 'de'
                  ? ['Edle Grillkunst über\u00A0Holzkohle,', 'warm & herzlich\u00A0genießen']
                  : lang === 'en'
                    ? ['Savor Open-Fire Charcoal\u00A0Grill', '& Fine Cellared\u00A0Wines']
                    : ['Hương\u00A0Vị Nướng Than\u00A0Hồng', 'Ấm\u00A0Áp Giữa Lòng Sài\u00A0Gòn']
              }
              style={{
                fontSize: 'var(--fs-hero)',
                fontWeight: 600,
                letterSpacing: '-0.01em',
                color: 'var(--text-primary)',
              }}
            />
          </div>

          <Reveal delayMs={360}>
            <p className="hero-stage__lead">
              {tr(
                'Saftige Cuts über weißer Binchotan-Glut gegrillt, täglich frisch ausgewählte Meeresfrüchte und perfekt temperierte Weine — für genussvolle, entspannte Abende mit Familie und Freunden.',
                'Prime cuts grilled over glowing white Binchotan charcoal, fresh morning-caught seafood, and cellared wines — crafted for relaxed, memorable evenings with loved ones.',
                'Từng phần thịt nướng trên bếp than trắng đỏ hồng, hải sản tươi chọn mới mỗi sáng và những ly rượu vang ủ mình vừa độ — dành trọn cho bữa tối thư thả, ấm cúng bên người thương và bạn bè.'
              )}
            </p>
          </Reveal>

          {/* Primary Actions with Calm StarBorder Accent */}
          <Reveal delayMs={260}>
            <div className="hero-stage__ctas">
              <StarBorder radius="999px" speedSec={6.5} background="transparent">
                <MagneticButton
                  to="/reservation"
                  variant="gold"
                  cursorLabel={tr('Reservieren', 'Reserve', 'Đặt bàn')}
                >
                  <span>{tr('Tisch reservieren', 'Reserve a Table', 'Đặt bàn giữ chỗ')}</span>
                  <ArrowRight size={16} />
                </MagneticButton>
              </StarBorder>
              <MagneticButton
                to="/menu"
                variant="outline"
                cursorLabel={tr('Speisekarte', 'Menu', 'Thực đơn')}
              >
                <Utensils size={15} />
                <span>{tr('Speisekarte entdecken', 'Explore Menu', 'Xem thực đơn món ngon')}</span>
              </MagneticButton>
            </div>
          </Reveal>

          {/* Restaurant Quick Info Strip */}
          <Reveal delayMs={320}>
            <SpotlightCard className="hero-meta-strip">
              <div className="hero-meta-strip__col">
                <span className="hero-meta-strip__label">
                  {tr('TÄGLICHE ÖFFNUNGSZEITEN', 'OPENING HOURS', 'GIỜ MỞ CỬA MỖI NGÀY')}
                </span>
                <span className="hero-meta-strip__val">{td(store.opening_hours)}</span>
              </div>
              <div className="hero-meta-strip__col hero-meta-strip__col--right">
                <span className="hero-meta-strip__label">
                  {tr('ADRESSE', 'RESTAURANT ADDRESS', 'ĐỊA CHỈ NHÀ HÀNG')}
                </span>
                <span className="hero-meta-strip__val">{td(store.address)}</span>
              </div>
            </SpotlightCard>
          </Reveal>
        </div>

        {/* 3D Tilted Chef's Signature Dish Card + Rotating Artisanal Stamp */}
        {spotlightDish && (
          <Reveal delayMs={280} className="hero-spotlight-col">
            <div className="hero-spotlight-stage">
              <CircularText
                text={tr(
                  "✦ L'ÂME & LỬA • HOLZKOHLE & WEIN • ",
                  "✦ L'ÂME & LỬA • HEARTH & WINE • ",
                  "✦ L'ÂME & LỬA • LỬA THAN & VANG • "
                )}
                size={98}
                spinDurationSec={24}
                centerIcon={<Flame size={17} />}
                className="hero-circular-badge"
              />
              <TiltedCard maxTiltDeg={7.5} scaleOnHover={1.02}>
                <button
                  type="button"
                  onClick={() => openDishDetail(spotlightDish.product_id)}
                  className="hero-spotlight-card"
                >
                  <div className="hero-spotlight-card__img-wrap luxury-img-wrap">
                    <img
                      src={resolveMediaUrl(spotlightDish.image_url)}
                      alt={td(spotlightDish.product_name)}
                    />
                    <span className="hero-spotlight-card__tag">
                      <Flame size={13} />{' '}
                      {tr(
                        'Empfehlung des Küchenchefs',
                        "Chef's Signature",
                        'Món ngon bếp trưởng gợi ý'
                      )}
                    </span>
                  </div>
                  <div className="hero-spotlight-card__body">
                    <div className="hero-spotlight-card__cat">
                      <ShinyText>{td(spotlightDish.category_name)}</ShinyText>
                    </div>
                    <h2 className="hero-spotlight-card__title font-display">
                      {td(spotlightDish.product_name)}
                    </h2>
                    <div className="hero-spotlight-card__footer">
                      <span className="hero-spotlight-card__price font-mono">
                        {formatCurrency(spotlightDish.price)}
                      </span>
                      <span className="hero-spotlight-card__meta">
                        <Clock size={13} />{' '}
                        {tr(
                          `ca. ${spotlightDish.prep_time_minutes || 18} Min.`,
                          `~${spotlightDish.prep_time_minutes || 18} min`,
                          `Khoảng ${spotlightDish.prep_time_minutes || 18} phút`
                        )}
                      </span>
                    </div>
                  </div>
                </button>
              </TiltedCard>
            </div>
          </Reveal>
        )}
      </div>

      {/* Scroll Down Indicator */}
      <div className="hero-scroll-cue" aria-hidden="true">
        <span className="hero-scroll-cue__line" />
        <span>{tr('Mehr entdecken', 'Discover below', 'Khám phá bên dưới')}</span>
      </div>

      <style>{`
        .hero-stage {
          position: relative;
          min-height: 92svh;
          display: flex;
          align-items: center;
          padding-top: calc(var(--header-h) + 1.75rem);
          padding-bottom: 3.25rem;
          overflow: hidden;
        }
        .hero-stage__media {
          position: absolute;
          inset: 0;
          z-index: 0;
          overflow: hidden;
        }
        .hero-stage__bg-img {
          width: 100%;
          height: 100%;
          object-fit: cover;
          transform: scale(1.05);
          filter: brightness(0.72) contrast(1.05) saturate(1.14);
        }
        .hero-stage__overlay {
          position: absolute;
          inset: 0;
          background:
            linear-gradient(180deg, rgba(23, 17, 13, 0.74) 0%, rgba(23, 17, 13, 0.30) 45%, rgba(23, 17, 13, 0.96) 100%),
            linear-gradient(90deg, rgba(23, 17, 13, 0.89) 0%, rgba(23, 17, 13, 0.44) 58%, rgba(23, 17, 13, 0.60) 100%);
        }
        .hero-stage__content {
          position: relative;
          z-index: 2;
          display: grid;
          grid-template-columns: minmax(0, 1.35fr) minmax(300px, 375px);
          gap: clamp(2rem, 4vw, 4rem);
          align-items: center;
        }
        .hero-status-row {
          display: flex;
          flex-wrap: wrap;
          align-items: center;
          gap: 0.65rem;
        }
        .hero-stage__lead {
          margin-top: 1.35rem;
          max-width: 615px;
          font-size: var(--fs-lead);
          color: var(--text-secondary);
          line-height: 1.75;
        }
        .hero-stage__ctas {
          margin-top: 2rem;
          display: flex;
          flex-wrap: wrap;
          align-items: center;
          gap: 1rem;
        }
        .hero-meta-strip {
          margin-top: 2.15rem;
          padding: 1.05rem 1.3rem;
          border-radius: var(--radius-md);
          background: rgba(32, 23, 18, 0.72);
          backdrop-filter: blur(14px);
          border: 1px solid rgba(242, 196, 120, 0.26);
          display: grid;
          grid-template-columns: 1.08fr 0.92fr;
          gap: 1.25rem;
          max-width: 720px;
        }
        .hero-meta-strip__col--right {
          padding-left: 1.25rem;
          border-left: 1px solid rgba(242, 196, 120, 0.24);
        }
        .hero-meta-strip__label {
          display: block;
          font-size: 0.7rem;
          font-weight: 700;
          letter-spacing: 0.12em;
          color: var(--gold-300);
        }
        .hero-meta-strip__val {
          display: block;
          font-size: 0.85rem;
          line-height: 1.5;
          color: var(--text-primary);
          margin-top: 0.22rem;
        }

        .hero-spotlight-stage {
          position: relative;
        }
        .hero-circular-badge {
          position: absolute;
          top: -34px;
          right: -20px;
          z-index: 6;
        }
        .hero-spotlight-card {
          width: 100%;
          text-align: left;
          border-radius: 26px 26px 18px 18px;
          background: linear-gradient(165deg, rgba(44, 31, 24, 0.90) 0%, rgba(24, 17, 13, 0.96) 100%);
          backdrop-filter: blur(18px);
          border: 1px solid var(--gold-border-strong);
          box-shadow:
            0 28px 64px -12px rgba(0, 0, 0, 0.72),
            0 0 42px rgba(227, 162, 74, 0.18);
          overflow: hidden;
          display: block;
        }
        .hero-spotlight-card__img-wrap {
          aspect-ratio: 16 / 10.5;
          position: relative;
        }
        .hero-spotlight-card__tag {
          position: absolute;
          top: 0.8rem;
          left: 0.8rem;
          display: inline-flex;
          align-items: center;
          gap: 0.38rem;
          padding: 0.32rem 0.78rem;
          border-radius: 99px;
          background: rgba(23, 17, 13, 0.88);
          backdrop-filter: blur(8px);
          border: 1px solid var(--gold-border-strong);
          color: var(--gold-200);
          font-size: 0.73rem;
          font-weight: 600;
        }
        .hero-spotlight-card__body {
          padding: 1.2rem 1.35rem 1.35rem;
        }
        .hero-spotlight-card__cat {
          font-size: 0.73rem;
          font-weight: 600;
          text-transform: uppercase;
          letter-spacing: 0.1em;
          color: var(--gold-300);
        }
        .hero-spotlight-card__title {
          font-size: 1.35rem;
          color: var(--text-primary);
          margin-top: 0.32rem;
          line-height: 1.26;
        }
        .hero-spotlight-card__footer {
          margin-top: 0.95rem;
          padding-top: 0.8rem;
          border-top: 1px solid var(--border-subtle);
          display: flex;
          align-items: center;
          justify-content: space-between;
        }
        .hero-spotlight-card__price {
          font-size: 1.06rem;
          font-weight: 700;
          color: var(--gold-300);
        }
        .hero-spotlight-card__meta {
          display: inline-flex;
          align-items: center;
          gap: 0.32rem;
          font-size: 0.78rem;
          color: var(--text-secondary);
        }

        .hero-scroll-cue {
          position: absolute;
          right: var(--container-pad);
          bottom: 1.35rem;
          z-index: 2;
          display: inline-flex;
          align-items: center;
          gap: 0.65rem;
          font-size: 0.74rem;
          font-weight: 500;
          letter-spacing: 0.08em;
          color: var(--gold-200);
          opacity: 0.82;
        }
        .hero-scroll-cue__line {
          width: 40px;
          height: 1.5px;
          background: linear-gradient(90deg, transparent, var(--gold-300));
        }

        @media (max-width: 980px) {
          .hero-stage__content {
            grid-template-columns: 1fr;
          }
          .hero-spotlight-col {
            max-width: 440px;
          }
          .hero-circular-badge {
            right: -8px;
            top: -24px;
            transform: scale(0.86);
          }
        }
        @media (max-width: 640px) {
          .hero-stage {
            padding-top: calc(var(--header-h) + 1.5rem);
            padding-bottom: 3.5rem;
          }
          .hero-stage__ctas {
            flex-direction: column;
            align-items: stretch;
          }
          .hero-meta-strip {
            grid-template-columns: 1fr;
            gap: 0.9rem;
          }
          .hero-meta-strip__col--right {
            padding-left: 0;
            border-left: none;
            padding-top: 0.85rem;
            border-top: 1px solid rgba(242, 196, 120, 0.2);
          }
          .hero-circular-badge,
          .hero-scroll-cue {
            display: none;
          }
        }
      `}</style>
    </section>
  );
}
