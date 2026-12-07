import { useEffect, useRef } from 'react';
import { Sparkles, ArrowRight, Flame, Clock, Utensils } from 'lucide-react';
import { useStore } from '../../context/StoreContext';
import { formatCurrency, resolveMediaUrl } from '../../services/api';
import { MagneticButton } from '../ui/MagneticButton';
import { SplitTextHeading, Reveal } from '../ui/Reveal';

export function HeroSection() {
  const { store, featuredProducts, activeHappyHour, openDishDetail } = useStore();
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
        const shift = y * 0.24;
        img.style.transform = `translate3d(0, ${shift.toFixed(1)}px, 0) scale(1.08)`;
      });
    };

    window.addEventListener('scroll', onScroll, { passive: true });
    return () => {
      if (rafId != null) window.cancelAnimationFrame(rafId);
      window.removeEventListener('scroll', onScroll);
    };
  }, []);

  return (
    <section className="hero-stage" aria-label="Giới thiệu mở đầu">
      {/* Full-screen Cinematic Backdrop with Scroll Parallax */}
      <div className="hero-stage__media" aria-hidden="true">
        <img
          ref={bgRef}
          src="https://images.unsplash.com/photo-1544025162-d76694265947?auto=format&fit=crop&w=2000&q=85"
          alt=""
          fetchPriority="high"
          className="hero-stage__bg-img"
        />
        <div className="hero-stage__overlay" />
        <div className="hero-stage__ember-glow" />
      </div>

      <div className="container hero-stage__content">
        <div className="hero-stage__main">
          {/* Live Status & Happy Hour Bar */}
          <Reveal delayMs={80}>
            <div className="hero-status-row">
              <span className="badge-pill badge-pill--live">
                <span className="live-dot" />
                {store.is_open
                  ? `Đang mở cửa • ${store.available_tables}/${store.total_tables} bàn sẵn sàng`
                  : 'Đang tạm nghỉ • Nhận đặt bàn trước'}
              </span>
              {activeHappyHour && (
                <span className="badge-pill badge-pill--wine">
                  <Sparkles size={12} />
                  {activeHappyHour.name} (-{activeHappyHour.discount_percent}%)
                </span>
              )}
            </div>
          </Reveal>

          {/* Split-Text Editorial Headline */}
          <div style={{ marginTop: '1.5rem' }}>
            <SplitTextHeading
              as="h1"
              baseDelayMs={160}
              lines={['Bản Giao Hưởng', 'Của Lửa Than & Di Sản']}
              style={{
                fontSize: 'var(--fs-hero)',
                fontWeight: 400,
                letterSpacing: '-0.015em',
                color: 'var(--text-primary)',
              }}
            />
          </div>

          <Reveal delayMs={420}>
            <p className="hero-stage__lead">
              {store.tagline ||
                'Nơi kỹ thuật nướng lửa than Binchotan chuẩn mực giao hòa cùng nguồn nguyên liệu bản địa Việt Nam tuyển chọn theo mùa — kiến tạo trải nghiệm ẩm thực đa giác quan giữa lòng Sài Gòn.'}
            </p>
          </Reveal>

          {/* Magnetic CTA Actions */}
          <Reveal delayMs={540}>
            <div className="hero-stage__ctas">
              <MagneticButton to="/reservation" variant="gold" cursorLabel="Giữ chỗ">
                <span>Đặt Bàn Trực Tuyến</span>
                <ArrowRight size={16} />
              </MagneticButton>
              <MagneticButton to="/menu" variant="outline" cursorLabel="Thực đơn">
                <Utensils size={15} />
                <span>Khám Phá Thực Đơn</span>
              </MagneticButton>
            </div>
          </Reveal>

          {/* Architectural Metadata Strip */}
          <Reveal delayMs={660}>
            <div className="hero-meta-strip">
              <div>
                <span className="hero-meta-strip__label font-mono">KHUNG GIỜ ĐÓN KHÁCH</span>
                <span className="hero-meta-strip__val">{store.opening_hours}</span>
              </div>
              <div className="hero-meta-strip__divider" />
              <div>
                <span className="hero-meta-strip__label font-mono">TỌA ĐỘ</span>
                <span className="hero-meta-strip__val">{store.address}</span>
              </div>
            </div>
          </Reveal>
        </div>

        {/* Floating Live Chef's Signature Dish Card (Connected to Real DB Product) */}
        {spotlightDish && (
          <Reveal delayMs={600} className="hero-spotlight-col">
            <button
              type="button"
              onClick={() => openDishDetail(spotlightDish.product_id)}
              className="hero-spotlight-card"
              data-cursor="Chi tiết"
            >
              <div className="hero-spotlight-card__img-wrap luxury-img-wrap">
                <img
                  src={resolveMediaUrl(spotlightDish.image_url)}
                  alt={spotlightDish.product_name}
                />
                <span className="hero-spotlight-card__tag font-mono">
                  <Flame size={12} /> TUYỆT TÁC BẾP TRƯỞNG
                </span>
              </div>
              <div className="hero-spotlight-card__body">
                <div className="hero-spotlight-card__cat font-mono">
                  {spotlightDish.category_name}
                </div>
                <h2 className="hero-spotlight-card__title font-display">
                  {spotlightDish.product_name}
                </h2>
                <div className="hero-spotlight-card__footer">
                  <span className="hero-spotlight-card__price font-mono">
                    {formatCurrency(spotlightDish.price)}
                  </span>
                  <span className="hero-spotlight-card__meta font-mono">
                    <Clock size={12} /> {spotlightDish.prep_time_minutes || 18} phút
                  </span>
                </div>
              </div>
            </button>
          </Reveal>
        )}
      </div>

      {/* Scroll Down Architectural Indicator */}
      <div className="hero-scroll-cue font-mono" aria-hidden="true">
        <span className="hero-scroll-cue__line" />
        <span>CUỘN KHÁM PHÁ</span>
      </div>

      <style>{`
        .hero-stage {
          position: relative;
          min-height: 100svh;
          display: flex;
          align-items: center;
          padding-top: calc(var(--header-h) + 2.5rem);
          padding-bottom: 4.5rem;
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
          transform: scale(1.08);
          filter: brightness(0.55) contrast(1.06) saturate(1.08);
          animation: heroAmbientZoom 22s ease-in-out infinite alternate;
          will-change: transform;
        }
        @keyframes heroAmbientZoom {
          from { filter: brightness(0.52) contrast(1.06); }
          to { filter: brightness(0.6) contrast(1.08); }
        }
        .hero-stage__overlay {
          position: absolute;
          inset: 0;
          background:
            linear-gradient(180deg, rgba(12, 10, 9, 0.78) 0%, rgba(12, 10, 9, 0.35) 42%, rgba(12, 10, 9, 0.96) 100%),
            linear-gradient(90deg, rgba(12, 10, 9, 0.88) 0%, rgba(12, 10, 9, 0.42) 58%, rgba(12, 10, 9, 0.68) 100%);
        }
        .hero-stage__ember-glow {
          position: absolute;
          width: 55vw;
          height: 55vw;
          left: -10vw;
          bottom: -20vw;
          border-radius: 50%;
          background: radial-gradient(circle, rgba(122, 26, 40, 0.32) 0%, rgba(200, 164, 107, 0.1) 42%, transparent 70%);
          pointer-events: none;
        }
        .hero-stage__content {
          position: relative;
          z-index: 2;
          display: grid;
          grid-template-columns: minmax(0, 1.35fr) minmax(290px, 360px);
          gap: clamp(2rem, 4.5vw, 4.5rem);
          align-items: end;
        }
        .hero-status-row {
          display: flex;
          flex-wrap: wrap;
          align-items: center;
          gap: 0.65rem;
        }
        .hero-stage__lead {
          margin-top: 1.4rem;
          max-width: 610px;
          font-size: var(--fs-lead);
          color: var(--text-secondary);
          line-height: 1.75;
        }
        .hero-stage__ctas {
          margin-top: 2.15rem;
          display: flex;
          flex-wrap: wrap;
          gap: 1rem;
        }
        .hero-meta-strip {
          margin-top: 3rem;
          padding-top: 1.5rem;
          border-top: 1px solid rgba(200, 164, 107, 0.2);
          display: flex;
          flex-wrap: wrap;
          align-items: center;
          gap: 1.5rem;
        }
        .hero-meta-strip__label {
          display: block;
          font-size: 0.68rem;
          letter-spacing: 0.18em;
          color: var(--gold-400);
        }
        .hero-meta-strip__val {
          display: block;
          font-size: 0.86rem;
          color: var(--text-secondary);
          margin-top: 0.2rem;
        }
        .hero-meta-strip__divider {
          width: 1px;
          height: 32px;
          background: rgba(200, 164, 107, 0.22);
        }

        /* Floating Chef Spotlight Card */
        .hero-spotlight-card {
          width: 100%;
          text-align: left;
          border-radius: var(--radius-md);
          background: rgba(20, 17, 15, 0.78);
          backdrop-filter: blur(18px);
          border: 1px solid var(--gold-border-strong);
          box-shadow: var(--shadow-luxury);
          overflow: hidden;
          transition: transform 0.45s var(--ease-luxury), border-color 0.35s ease;
          animation: floatGentle 6s ease-in-out infinite;
        }
        .hero-spotlight-card:hover {
          transform: translate3d(0, -6px, 0);
          border-color: var(--gold-300);
        }
        @keyframes floatGentle {
          0%, 100% { translate: 0 0; }
          50% { translate: 0 -7px; }
        }
        .hero-spotlight-card__img-wrap {
          aspect-ratio: 16 / 10;
          position: relative;
        }
        .hero-spotlight-card__tag {
          position: absolute;
          top: 0.75rem;
          left: 0.75rem;
          display: inline-flex;
          align-items: center;
          gap: 0.35rem;
          padding: 0.28rem 0.65rem;
          border-radius: 99px;
          background: rgba(12, 10, 9, 0.82);
          border: 1px solid var(--gold-border);
          color: var(--gold-300);
          font-size: 0.66rem;
          letter-spacing: 0.12em;
        }
        .hero-spotlight-card__body {
          padding: 1.15rem 1.25rem 1.25rem;
        }
        .hero-spotlight-card__cat {
          font-size: 0.68rem;
          text-transform: uppercase;
          letter-spacing: 0.16em;
          color: var(--gold-400);
        }
        .hero-spotlight-card__title {
          font-size: 1.32rem;
          color: var(--text-primary);
          margin-top: 0.3rem;
          line-height: 1.22;
        }
        .hero-spotlight-card__footer {
          margin-top: 0.9rem;
          padding-top: 0.75rem;
          border-top: 1px solid var(--border-subtle);
          display: flex;
          align-items: center;
          justify-content: space-between;
        }
        .hero-spotlight-card__price {
          font-size: 0.96rem;
          font-weight: 600;
          color: var(--gold-300);
        }
        .hero-spotlight-card__meta {
          display: inline-flex;
          align-items: center;
          gap: 0.3rem;
          font-size: 0.75rem;
          color: var(--text-muted);
        }

        .hero-scroll-cue {
          position: absolute;
          right: var(--container-pad);
          bottom: 1.4rem;
          z-index: 2;
          display: inline-flex;
          align-items: center;
          gap: 0.65rem;
          font-size: 0.66rem;
          letter-spacing: 0.22em;
          color: var(--text-muted);
        }
        .hero-scroll-cue__line {
          width: 42px;
          height: 1px;
          background: linear-gradient(90deg, transparent, var(--gold-400));
        }

        @media (max-width: 980px) {
          .hero-stage__content {
            grid-template-columns: 1fr;
          }
          .hero-spotlight-col {
            max-width: 420px;
          }
          .hero-meta-strip__divider {
            display: none;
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
          .hero-scroll-cue {
            display: none;
          }
        }
      `}</style>
    </section>
  );
}
