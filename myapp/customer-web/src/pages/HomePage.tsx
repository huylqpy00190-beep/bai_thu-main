import { useState } from 'react';
import { Link } from 'react-router-dom';
import {
  ArrowUpRight,
  Flame,
  Plus,
  Star,
  Sparkles,
  Users,
  Calendar,
  Copy,
  Check,
  Quote,
} from 'lucide-react';
import { HeroSection } from '../components/home/HeroSection';
import { SectionHeading } from '../components/ui/SectionHeading';
import { Reveal, ParallaxImage } from '../components/ui/Reveal';
import { MagneticButton } from '../components/ui/MagneticButton';
import { useStore } from '../context/StoreContext';
import { useCart } from '../context/CartContext';
import { useToast } from '../context/ToastContext';
import { formatCurrency, resolveMediaUrl } from '../services/api';

const BRAND_STORY_ACTS = [
  {
    num: '01',
    tag: 'NGUỒN CỘI BẢN ĐỊA',
    title: 'Hành trình từ nông trại cao nguyên đến vùng biển sớm',
    body: 'Mỗi bình minh, đội ngũ bếp tiếp nhận hải sản đánh bắt trong ngày từ Phú Quốc – Nha Trang, rau củ hữu cơ sương sớm Đà Lạt cùng gia vị hạt tiêu rừng, mắc khén và tỏi đen Lý Sơn.',
    image:
      'https://images.unsplash.com/photo-1504674900247-0877df9cc836?auto=format&fit=crop&w=1100&q=85',
  },
  {
    num: '02',
    tag: 'NGHỆ THUẬT LỬA & KHÓI',
    title: 'Than trắng Binchotan 900°C & gỗ nhãn cổ thụ',
    body: 'Không dùng gas công nghiệp, từng thớ thịt Wagyu ủ khô 28 ngày được khóa trọn độ ngọt mọng trên bức xạ hồng ngoại tinh khiết của than Binchotan và làn khói gỗ nhãn thơm dịu.',
    image:
      'https://images.unsplash.com/photo-1555939594-58d7cb561ad1?auto=format&fit=crop&w=1100&q=85',
  },
  {
    num: '03',
    tag: 'BẢN GIAO HƯỞNG VỊ GIÁC',
    title: 'Hầm rượu hơn 400 nhãn & nghệ thuật phục vụ tại bàn',
    body: 'Chuyên gia Sommelier thiết kế lộ trình kết hợp rượu vang Bordeaux Grand Cru và cocktail ủ khói thùng sồi riêng biệt cho từng thực đơn tối của Quý khách.',
    image:
      'https://images.unsplash.com/photo-1510812431401-41d2bd2722f3?auto=format&fit=crop&w=1100&q=85',
  },
];

export function HomePage() {
  const {
    store,
    featuredProducts,
    products,
    areas,
    reviews,
    events,
    coupons,
    openDishDetail,
  } = useStore();
  const { addItem, setSelectedCouponCode, openCart } = useCart();
  const { notify } = useToast();

  const showcaseDishes = (featuredProducts.length > 0 ? featuredProducts : products).slice(0, 6);
  const [activeDishIdx, setActiveDishIdx] = useState(0);
  const [activeReviewIdx, setActiveReviewIdx] = useState(0);
  const [copiedCode, setCopiedCode] = useState<string | null>(null);

  const currentDish = showcaseDishes[activeDishIdx] || showcaseDishes[0] || null;
  const luxuryAreas = areas.filter((a) => a.image_url || a.description).length > 0
    ? areas.filter((a) => a.image_url || a.description)
    : areas;

  const handleQuickAdd = (dish: (typeof showcaseDishes)[number]) => {
    const ok = addItem(dish, 1);
    if (ok) {
      notify(`Đã thêm "${dish.product_name}" vào Khay món`, { kind: 'success' });
    } else {
      notify('Món này hiện đã hết phần phục vụ trong ca', { kind: 'error' });
    }
  };

  const handleApplyCoupon = (code: string) => {
    setSelectedCouponCode(code);
    setCopiedCode(code);
    navigator.clipboard?.writeText(code).catch(() => {});
    notify(`Đã lưu mã ưu đãi ${code}`, {
      kind: 'success',
      description: 'Mã đã được áp dụng sẵn trong Khay chọn món của Quý khách.',
    });
    window.setTimeout(() => setCopiedCode(null), 2500);
  };

  return (
    <div className="home-page">
      {/* 1. HERO SECTION */}
      <HeroSection />

      {/* 2. GIỚI THIỆU NHÀ HÀNG — Warm Alabaster Cream Editorial Chapter */}
      <section className="section theme-cream">
        <div className="container intro-editorial">
          <div className="intro-editorial__images">
            <ParallaxImage
              src="https://images.unsplash.com/photo-1600891964092-4316c288032e?auto=format&fit=crop&w=1100&q=85"
              alt="Nghệ thuật chế biến trên lửa than tại L'Âme & Lửa"
              aspectRatio="4 / 5"
              speed={0.08}
            />
            <div className="intro-editorial__inset">
              <ParallaxImage
                src="https://images.unsplash.com/photo-1577219491135-ce391730fb2c?auto=format&fit=crop&w=800&q=85"
                alt="Bếp trưởng hoàn thiện món ăn"
                aspectRatio="1 / 1"
                speed={0.12}
              />
            </div>
          </div>

          <div className="intro-editorial__copy">
            <SectionHeading
              eyebrow="Chương I • Triết Lý Khởi Nguồn"
              titleLines={[
                'Khi Ngọn Lửa Nguyên Bản',
                'Kể Câu Chuyện Đương Đại',
              ]}
              subtitle={`Tọa lạc tại trái tim Quận 1, ${store.store_name} là xưởng sáng tạo ẩm thực (Culinary Atelier) nơi kỹ thuật Fine Dining châu Âu đối thoại tinh tế cùng tâm hồn nguyên liệu Việt.`}
            />

            <Reveal delayMs={220}>
              <blockquote className="chef-quote font-display">
                “Chúng tôi không che giấu nguyên liệu dưới những lớp sốt cầu kỳ. Ánh lửa than vừa đủ để đánh thức ký ức nguyên bản nhất của biển cả và núi rừng.”
                <footer className="font-mono">
                  — BẾP TRƯỞNG ĐIỀU HÀNH • TRẦN MINH KHÔI
                </footer>
              </blockquote>
            </Reveal>

            <Reveal delayMs={320}>
              <div className="intro-stats-grid">
                <div>
                  <span className="intro-stats-grid__num font-display">900°C</span>
                  <span className="intro-stats-grid__label">Than trắng Binchotan Nhật Bản</span>
                </div>
                <div>
                  <span className="intro-stats-grid__num font-display">28 Ngày</span>
                  <span className="intro-stats-grid__label">Ủ khô thịt bò &amp; vịt chuẩn nhiệt độ</span>
                </div>
                <div>
                  <span className="intro-stats-grid__num font-display">400+</span>
                  <span className="intro-stats-grid__label">Nhãn rượu vang tuyển chọn</span>
                </div>
              </div>
            </Reveal>

            <Reveal delayMs={400}>
              <div style={{ marginTop: '2rem', display: 'flex', flexWrap: 'wrap', gap: '1rem' }}>
                <MagneticButton to="/about" variant="wine">
                  <span>Khám Phá Câu Chuyện</span>
                  <ArrowUpRight size={16} />
                </MagneticButton>
                <MagneticButton to="/menu" variant="outline">
                  <span>Xem Toàn Bộ Thực Đơn</span>
                </MagneticButton>
              </div>
            </Reveal>
          </div>
        </div>
      </section>

      {/* 3. MÓN ĂN NỔI BẬT — Interactive Editorial Lookbook (Anti-Template Layout) */}
      <section className="section">
        <div className="container">
          <div className="featured-header">
            <SectionHeading
              eyebrow="Chương II • Tuyệt Tác Nổi Bật"
              titleLines={['Thực Đơn Tuyển Chọn', 'Theo Mùa Bởi Bếp Trưởng']}
            />
            <Reveal>
              <MagneticButton to="/menu" variant="outline">
                <span>Mở Thực Đơn Đầy Đủ ({products.length} món)</span>
                <ArrowUpRight size={16} />
              </MagneticButton>
            </Reveal>
          </div>

          {showcaseDishes.length > 0 && currentDish && (
            <div className="lookbook-stage">
              {/* Pinned Visual Portrait */}
              <div className="lookbook-stage__preview">
                <div
                  className="lookbook-stage__frame luxury-img-wrap"
                  onClick={() => openDishDetail(currentDish.product_id)}
                  data-cursor="Xem món"
                  role="button"
                  tabIndex={0}
                  onKeyDown={(e) => {
                    if (e.key === 'Enter') openDishDetail(currentDish.product_id);
                  }}
                >
                  <img
                    key={currentDish.product_id}
                    src={resolveMediaUrl(currentDish.image_url)}
                    alt={currentDish.product_name}
                    style={{ animation: 'fadeScaleIn 0.55s var(--ease-luxury)' }}
                  />
                  <div className="lookbook-stage__overlay">
                    <div style={{ display: 'flex', gap: '0.5rem', flexWrap: 'wrap' }}>
                      <span className="badge-pill badge-pill--gold">
                        <Flame size={12} /> {currentDish.category_name}
                      </span>
                      {currentDish.happy_hour_percent ? (
                        <span className="badge-pill badge-pill--wine">
                          -{currentDish.happy_hour_percent}% Giờ vàng
                        </span>
                      ) : null}
                    </div>
                    <p className="lookbook-stage__desc">{currentDish.description}</p>
                    <div style={{ display: 'flex', gap: '0.75rem', marginTop: '0.9rem' }}>
                      <button
                        type="button"
                        onClick={(e) => {
                          e.stopPropagation();
                          handleQuickAdd(currentDish);
                        }}
                        disabled={currentDish.stock_quantity <= 0}
                        className="btn-luxury btn-luxury--gold"
                        style={{ padding: '0.65rem 1.25rem', fontSize: '0.76rem' }}
                      >
                        <Plus size={14} />
                        {currentDish.stock_quantity > 0 ? 'Thêm vào khay' : 'Hết hàng'}
                      </button>
                      <button
                        type="button"
                        onClick={(e) => {
                          e.stopPropagation();
                          openDishDetail(currentDish.product_id);
                        }}
                        className="btn-luxury btn-luxury--outline"
                        style={{ padding: '0.65rem 1.15rem', fontSize: '0.76rem' }}
                      >
                        Chi tiết khẩu vị
                      </button>
                    </div>
                  </div>
                </div>
              </div>

              {/* Interactive Numbered Ledger */}
              <div className="lookbook-ledger">
                {showcaseDishes.map((dish, idx) => {
                  const isActive = idx === activeDishIdx;
                  return (
                    <Reveal key={dish.product_id} delayMs={idx * 65}>
                      <div
                        className={`lookbook-row ${isActive ? 'is-active' : ''}`}
                        onMouseEnter={() => setActiveDishIdx(idx)}
                        onFocus={() => setActiveDishIdx(idx)}
                        onClick={() => openDishDetail(dish.product_id)}
                        role="button"
                        tabIndex={0}
                        onKeyDown={(e) => {
                          if (e.key === 'Enter') openDishDetail(dish.product_id);
                        }}
                        data-cursor="Chi tiết"
                      >
                        <span className="lookbook-row__num font-mono">
                          0{idx + 1}
                        </span>
                        <div className="lookbook-row__main">
                          <div className="lookbook-row__title-line">
                            <h3 className="font-display">{dish.product_name}</h3>
                            <span className="lookbook-row__price font-mono">
                              {formatCurrency(dish.price)}
                            </span>
                          </div>
                          <div className="lookbook-row__sub">
                            <span>{dish.dietary_tags || dish.category_name}</span>
                            <button
                              type="button"
                              className="lookbook-row__quick-add font-mono"
                              onClick={(e) => {
                                e.stopPropagation();
                                handleQuickAdd(dish);
                              }}
                            >
                              + CHỌN MÓN
                            </button>
                          </div>
                        </div>
                      </div>
                    </Reveal>
                  );
                })}
              </div>
            </div>
          )}
        </div>
      </section>

      {/* 4. CÂU CHUYỆN THƯƠNG HIỆU — Sticky 3-Act Storytelling */}
      <section className="section theme-dark-elevated" style={{ borderBlock: '1px solid var(--border-subtle)' }}>
        <div className="container story-scroll-grid">
          <div className="story-scroll-grid__sticky">
            <SectionHeading
              eyebrow="Chương III • Di Sản Chế Tác"
              titleLines={['Ba Tầng Chiều Sâu', 'Làm Nên L’Âme & Lửa']}
              subtitle="Mỗi bữa tối là một nghi thức được chuẩn bị suốt 48 giờ trước khi ngọn lửa đầu tiên bừng sáng."
            />
            <div style={{ marginTop: '2rem' }}>
              <MagneticButton to="/reservation" variant="gold">
                <span>Trải Nghiệm Tối Nay</span>
                <ArrowUpRight size={16} />
              </MagneticButton>
            </div>
          </div>

          <div className="story-scroll-grid__acts">
            {BRAND_STORY_ACTS.map((act, idx) => (
              <Reveal key={act.num} delayMs={idx * 90}>
                <article className="story-act-card">
                  <div className="story-act-card__media">
                    <ParallaxImage
                      src={act.image}
                      alt={act.title}
                      aspectRatio="16 / 10"
                      speed={0.07}
                    />
                    <span className="story-act-card__num font-display">{act.num}</span>
                  </div>
                  <div className="story-act-card__body">
                    <span className="font-mono" style={{ fontSize: '0.72rem', letterSpacing: '0.2em', color: 'var(--gold-400)' }}>
                      {act.tag}
                    </span>
                    <h3 className="font-display" style={{ fontSize: '1.85rem', marginTop: '0.45rem' }}>
                      {act.title}
                    </h3>
                    <p style={{ marginTop: '0.7rem', color: 'var(--text-secondary)', lineHeight: 1.75 }}>
                      {act.body}
                    </p>
                  </div>
                </article>
              </Reveal>
            ))}
          </div>
        </div>
      </section>

      {/* 5. KHÔNG GIAN NHÀ HÀNG — Cream Architectural Gallery Synced with DB Areas */}
      <section className="section theme-cream">
        <div className="container">
          <SectionHeading
            eyebrow="Chương IV • Không Gian Kiến Trúc"
            titleLines={['Ba Sắc Thái Không Gian', 'Cho Mọi Khoảnh Khắc Đáng Nhớ']}
            subtitle="Chọn không gian phù hợp nhất cho buổi hẹn hò lãng mạn, buổi tối bên quầy bếp lửa mở hay tiệc riêng tư đẳng cấp."
          />

          <div className="spaces-asymmetric-grid">
            {luxuryAreas.slice(0, 3).map((area, idx) => {
              const fallbackImages = [
                'https://images.unsplash.com/photo-1517248135467-4c7edcad34c4?auto=format&fit=crop&w=1200&q=85',
                'https://images.unsplash.com/photo-1559339352-11d035aa65de?auto=format&fit=crop&w=1200&q=85',
                'https://images.unsplash.com/photo-1414235077428-338989a2e8c0?auto=format&fit=crop&w=1200&q=85',
              ];
              return (
                <Reveal
                  key={area.area_id}
                  delayMs={idx * 110}
                  className={`space-card space-card--${idx}`}
                >
                  <div className="space-card__img">
                    <ParallaxImage
                      src={area.image_url || fallbackImages[idx % fallbackImages.length]}
                      alt={area.area_name}
                      aspectRatio={idx === 0 ? '16 / 10' : '4 / 3'}
                      speed={0.07}
                      cursorLabel="Đặt khu này"
                    />
                  </div>
                  <div className="space-card__info">
                    <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', gap: '0.5rem', flexWrap: 'wrap' }}>
                      <span className="font-mono" style={{ fontSize: '0.72rem', letterSpacing: '0.15em', color: 'var(--wine-500)', textTransform: 'uppercase' }}>
                        {area.ambiance_tag || `Sức chứa tối đa ${area.max_capacity || 6} khách / bàn`}
                      </span>
                      <span className="font-mono" style={{ fontSize: '0.73rem', color: 'var(--text-cream-muted)' }}>
                        <Users size={13} style={{ display: 'inline', verticalAlign: '-2px' }} />{' '}
                        {Number(area.available_count ?? area.table_count ?? 2)} bàn sẵn sàng
                      </span>
                    </div>
                    <h3 className="font-display" style={{ fontSize: '1.85rem', marginTop: '0.4rem' }}>
                      {area.area_name}
                    </h3>
                    <p style={{ fontSize: '0.92rem', color: 'var(--text-cream-secondary)', marginTop: '0.45rem', lineHeight: 1.65 }}>
                      {area.description ||
                        'Không gian bài trí tinh tế với ánh sáng ấm áp, đảm bảo sự riêng tư và thoải mái tối đa cho thực khách.'}
                    </p>
                    <Link
                      to={`/reservation?area=${area.area_id}`}
                      className="space-card__cta font-mono"
                    >
                      ĐẶT BÀN KHU VỰC NÀY <ArrowUpRight size={15} />
                    </Link>
                  </div>
                </Reveal>
              );
            })}
          </div>
        </div>
      </section>

      {/* 6. ĐÁNH GIÁ KHÁCH HÀNG — Nocturne Quote Stage */}
      {reviews.length > 0 && (
        <section className="section">
          <div className="container container--narrow" style={{ textAlign: 'center' }}>
            <Reveal>
              <span className="eyebrow" style={{ justifyContent: 'center' }}>
                Chương V • Dư Vị Thực Khách
              </span>
            </Reveal>

            <div className="review-stage">
              <Quote
                size={44}
                color="var(--gold-400)"
                style={{ marginInline: 'auto', opacity: 0.35, marginBottom: '1.2rem' }}
              />
              <div style={{ display: 'inline-flex', gap: '0.3rem', marginBottom: '1.25rem' }}>
                {Array.from({ length: reviews[activeReviewIdx]?.rating || 5 }).map((_, i) => (
                  <Star key={i} size={16} fill="var(--gold-400)" color="var(--gold-400)" />
                ))}
              </div>

              <blockquote
                key={reviews[activeReviewIdx]?.review_id}
                className="font-display review-stage__quote"
              >
                “{reviews[activeReviewIdx]?.content}”
              </blockquote>

              <div style={{ marginTop: '1.6rem' }}>
                <div style={{ fontWeight: 600, fontSize: '1rem', color: 'var(--gold-200)' }}>
                  {reviews[activeReviewIdx]?.author_name}
                </div>
                <div style={{ fontSize: '0.82rem', color: 'var(--text-muted)', marginTop: '0.2rem' }}>
                  {reviews[activeReviewIdx]?.author_title}
                  {reviews[activeReviewIdx]?.dish_name
                    ? ` • Món yêu thích: ${reviews[activeReviewIdx]?.dish_name}`
                    : ''}
                </div>
              </div>

              <div className="review-stage__tabs">
                {reviews.map((rev, idx) => (
                  <button
                    key={rev.review_id}
                    type="button"
                    onClick={() => setActiveReviewIdx(idx)}
                    className={`review-tab ${idx === activeReviewIdx ? 'is-active' : ''}`}
                  >
                    <span className="font-mono">0{idx + 1}</span>
                    <span>{rev.author_name}</span>
                  </button>
                ))}
              </div>
            </div>
          </div>
        </section>
      )}

      {/* 7. ƯU ĐÃI & SỰ KIỆN — Bordeaux & Brass Curated Events + Live Coupons */}
      <section
        className="section"
        style={{
          background:
            'radial-gradient(circle at 15% 20%, rgba(122, 26, 40, 0.28), transparent 55%), var(--bg-obsidian-soft)',
          borderTop: '1px solid var(--gold-border)',
        }}
      >
        <div className="container">
          <SectionHeading
            eyebrow="Chương VI • Đặc Quyền & Sự Kiện"
            titleLines={['Đêm Tiệc Giới Hạn', '& Ưu Đãi Dành Riêng Quý Khách']}
          />

          <div className="events-grid">
            {events.map((ev, idx) => (
              <Reveal key={ev.event_id} delayMs={idx * 90}>
                <article className="event-card">
                  <div className="event-card__img luxury-img-wrap">
                    <img src={resolveMediaUrl(ev.image_url)} alt={ev.title} />
                    {ev.badge_label && (
                      <span className="event-card__badge badge-pill badge-pill--wine">
                        <Sparkles size={12} /> {ev.badge_label}
                      </span>
                    )}
                  </div>
                  <div className="event-card__body">
                    {ev.event_date_label && (
                      <div className="font-mono" style={{ fontSize: '0.73rem', color: 'var(--gold-400)', display: 'flex', alignItems: 'center', gap: '0.4rem' }}>
                        <Calendar size={13} /> {ev.event_date_label}
                      </div>
                    )}
                    <h3 className="font-display" style={{ fontSize: '1.55rem', marginTop: '0.5rem', lineHeight: 1.2 }}>
                      {ev.title}
                    </h3>
                    <p style={{ fontSize: '0.88rem', color: 'var(--text-secondary)', marginTop: '0.6rem', lineHeight: 1.65, flex: 1 }}>
                      {ev.description || ev.subtitle}
                    </p>
                    <Link
                      to={ev.cta_link || '/reservation'}
                      className="event-card__link font-mono"
                    >
                      {ev.cta_text || 'ĐẶT BÀN THAM DỰ'} <ArrowUpRight size={15} />
                    </Link>
                  </div>
                </article>
              </Reveal>
            ))}
          </div>

          {/* Live Coupons Strip from MySQL */}
          {coupons.length > 0 && (
            <Reveal delayMs={200}>
              <div className="coupons-banner">
                <div>
                  <span className="font-mono" style={{ fontSize: '0.72rem', letterSpacing: '0.18em', color: 'var(--gold-300)' }}>
                    MÃ ƯU ĐÃI TRỰC TUYẾN ĐANG MỞ
                  </span>
                  <p style={{ fontSize: '0.92rem', color: 'var(--text-secondary)', marginTop: '0.25rem' }}>
                    Chạm để lưu mã giảm giá tự động vào Khay chọn món của Quý khách:
                  </p>
                </div>
                <div style={{ display: 'flex', flexWrap: 'wrap', gap: '0.75rem' }}>
                  {coupons.map((c) => (
                    <button
                      key={c.code}
                      type="button"
                      onClick={() => {
                        handleApplyCoupon(c.code);
                        openCart();
                      }}
                      className="coupon-ticket font-mono"
                    >
                      <span>
                        <strong>{c.code}</strong> •{' '}
                        {c.discount_type === 'PERCENT'
                          ? `Giảm ${c.discount_value}%`
                          : `Giảm ${formatCurrency(c.discount_value)}`}
                      </span>
                      {copiedCode === c.code ? <Check size={14} /> : <Copy size={14} />}
                    </button>
                  ))}
                </div>
              </div>
            </Reveal>
          )}
        </div>
      </section>

      <style>{`
        .intro-editorial {
          display: grid;
          grid-template-columns: 0.95fr 1.05fr;
          gap: clamp(2.5rem, 6vw, 5.5rem);
          align-items: center;
        }
        .intro-editorial__images {
          position: relative;
          padding-bottom: 3rem;
          padding-right: 2.5rem;
        }
        .intro-editorial__inset {
          position: absolute;
          right: 0;
          bottom: 0;
          width: 46%;
          border: 6px solid var(--bg-cream);
          border-radius: var(--radius-md);
          box-shadow: var(--shadow-cream);
        }
        .chef-quote {
          margin-top: 1.75rem;
          padding: 1.35rem 1.5rem;
          border-left: 2px solid var(--wine-500);
          background: rgba(24, 19, 17, 0.035);
          font-size: 1.32rem;
          font-style: italic;
          line-height: 1.45;
          color: var(--text-cream-primary);
        }
        .chef-quote footer {
          margin-top: 0.75rem;
          font-size: 0.7rem;
          font-style: normal;
          letter-spacing: 0.16em;
          color: var(--wine-500);
        }
        .intro-stats-grid {
          margin-top: 2rem;
          padding-top: 1.5rem;
          border-top: 1px solid var(--border-cream);
          display: grid;
          grid-template-columns: repeat(3, 1fr);
          gap: 1.2rem;
        }
        .intro-stats-grid__num {
          display: block;
          font-size: 2rem;
          font-weight: 600;
          color: var(--wine-500);
        }
        .intro-stats-grid__label {
          display: block;
          font-size: 0.8rem;
          color: var(--text-cream-muted);
          margin-top: 0.2rem;
        }

        /* Featured Lookbook */
        .featured-header {
          display: flex;
          flex-wrap: wrap;
          align-items: flex-end;
          justify-content: space-between;
          gap: 1.5rem;
          margin-bottom: 3rem;
        }
        .lookbook-stage {
          display: grid;
          grid-template-columns: 0.95fr 1.05fr;
          gap: clamp(2rem, 4.5vw, 4rem);
          align-items: start;
        }
        .lookbook-stage__preview {
          position: sticky;
          top: calc(var(--header-h) + 1.5rem);
        }
        .lookbook-stage__frame {
          position: relative;
          aspect-ratio: 4 / 4.6;
          border-radius: var(--radius-lg);
          border: 1px solid var(--gold-border);
          box-shadow: var(--shadow-luxury);
          cursor: pointer;
        }
        .lookbook-stage__overlay {
          position: absolute;
          inset: auto 0 0 0;
          padding: 1.6rem;
          background: linear-gradient(180deg, transparent 0%, rgba(10, 8, 7, 0.92) 45%, rgba(10, 8, 7, 0.98) 100%);
        }
        .lookbook-stage__desc {
          margin-top: 0.7rem;
          font-size: 0.88rem;
          color: var(--text-secondary);
          line-height: 1.6;
          display: -webkit-box;
          -webkit-line-clamp: 3;
          -webkit-box-orient: vertical;
          overflow: hidden;
        }
        @keyframes fadeScaleIn {
          from { opacity: 0.35; transform: scale(1.05); }
          to { opacity: 1; transform: scale(1); }
        }
        .lookbook-ledger {
          border-top: 1px solid var(--border-subtle);
        }
        .lookbook-row {
          display: flex;
          align-items: flex-start;
          gap: 1.2rem;
          padding: 1.35rem 0.9rem;
          border-bottom: 1px solid var(--border-subtle);
          cursor: pointer;
          transition: background-color 0.3s ease, padding-left 0.35s var(--ease-luxury);
        }
        .lookbook-row:hover,
        .lookbook-row.is-active {
          background: rgba(200, 164, 107, 0.07);
          padding-left: 1.35rem;
        }
        .lookbook-row__num {
          font-size: 0.78rem;
          color: var(--gold-400);
          margin-top: 0.35rem;
        }
        .lookbook-row__main {
          flex: 1;
          min-width: 0;
        }
        .lookbook-row__title-line {
          display: flex;
          align-items: baseline;
          justify-content: space-between;
          gap: 1rem;
        }
        .lookbook-row__title-line h3 {
          font-size: 1.48rem;
          line-height: 1.22;
          color: var(--text-primary);
        }
        .lookbook-row.is-active .lookbook-row__title-line h3 {
          color: var(--gold-200);
        }
        .lookbook-row__price {
          font-size: 0.95rem;
          color: var(--gold-300);
          white-space: nowrap;
        }
        .lookbook-row__sub {
          margin-top: 0.45rem;
          display: flex;
          align-items: center;
          justify-content: space-between;
          gap: 1rem;
          font-size: 0.8rem;
          color: var(--text-muted);
        }
        .lookbook-row__quick-add {
          font-size: 0.72rem;
          letter-spacing: 0.12em;
          color: var(--gold-300);
          padding: 0.25rem 0.6rem;
          border-radius: 99px;
          border: 1px solid var(--gold-border);
        }
        .lookbook-row__quick-add:hover {
          background: var(--gold-400);
          color: #120e0c;
        }

        /* Brand Story Sticky Grid */
        .story-scroll-grid {
          display: grid;
          grid-template-columns: 0.85fr 1.15fr;
          gap: clamp(2.5rem, 5vw, 5rem);
          align-items: start;
        }
        .story-scroll-grid__sticky {
          position: sticky;
          top: calc(var(--header-h) + 2.5rem);
        }
        .story-scroll-grid__acts {
          display: flex;
          flex-direction: column;
          gap: 2.75rem;
        }
        .story-act-card {
          border-radius: var(--radius-lg);
          background: var(--bg-obsidian-card);
          border: 1px solid var(--border-subtle);
          overflow: hidden;
        }
        .story-act-card__media {
          position: relative;
        }
        .story-act-card__num {
          position: absolute;
          right: 1.25rem;
          bottom: 0.75rem;
          font-size: 3.4rem;
          line-height: 1;
          color: rgba(246, 241, 233, 0.85);
          text-shadow: 0 6px 24px rgba(0, 0, 0, 0.7);
        }
        .story-act-card__body {
          padding: 1.6rem 1.8rem 1.85rem;
        }

        /* Spaces Asymmetric Grid */
        .spaces-asymmetric-grid {
          margin-top: 3rem;
          display: grid;
          grid-template-columns: repeat(12, 1fr);
          gap: 1.75rem;
        }
        .space-card {
          grid-column: span 6;
          background: var(--bg-cream-elevated);
          border: 1px solid var(--border-cream);
          border-radius: var(--radius-lg);
          overflow: hidden;
          box-shadow: var(--shadow-cream);
        }
        .space-card--0 {
          grid-column: span 12;
          display: grid;
          grid-template-columns: 1.2fr 0.8fr;
          align-items: center;
        }
        .space-card__info {
          padding: 1.75rem 2rem;
        }
        .space-card__cta {
          margin-top: 1.25rem;
          display: inline-flex;
          align-items: center;
          gap: 0.4rem;
          font-size: 0.76rem;
          font-weight: 600;
          letter-spacing: 0.14em;
          color: var(--wine-500);
          border-bottom: 1px solid var(--wine-500);
          padding-bottom: 3px;
        }

        /* Reviews Stage */
        .review-stage {
          margin-top: 2rem;
          padding: clamp(2rem, 4vw, 3.5rem);
          border-radius: var(--radius-lg);
          background: linear-gradient(180deg, rgba(255,255,255,0.03), rgba(200,164,107,0.04));
          border: 1px solid var(--gold-border);
        }
        .review-stage__quote {
          font-size: clamp(1.45rem, 2.5vw, 2.2rem);
          font-style: italic;
          line-height: 1.45;
          color: var(--text-primary);
          animation: fadeIn 0.45s ease;
        }
        .review-stage__tabs {
          margin-top: 2.2rem;
          padding-top: 1.4rem;
          border-top: 1px solid var(--border-subtle);
          display: flex;
          flex-wrap: wrap;
          justify-content: center;
          gap: 0.65rem;
        }
        .review-tab {
          display: inline-flex;
          align-items: center;
          gap: 0.45rem;
          padding: 0.48rem 0.9rem;
          border-radius: 99px;
          font-size: 0.78rem;
          border: 1px solid var(--border-subtle);
          color: var(--text-muted);
          transition: all 0.25s ease;
        }
        .review-tab.is-active {
          border-color: var(--gold-400);
          background: rgba(200, 164, 107, 0.15);
          color: var(--gold-200);
        }

        /* Events Grid */
        .events-grid {
          margin-top: 2.75rem;
          display: grid;
          grid-template-columns: repeat(3, 1fr);
          gap: 1.5rem;
        }
        .event-card {
          height: 100%;
          display: flex;
          flex-direction: column;
          border-radius: var(--radius-md);
          background: var(--bg-obsidian-card);
          border: 1px solid var(--border-subtle);
          overflow: hidden;
          transition: transform 0.4s var(--ease-luxury), border-color 0.35s ease;
        }
        .event-card:hover {
          transform: translate3d(0, -6px, 0);
          border-color: var(--gold-border-strong);
        }
        .event-card__img {
          aspect-ratio: 16 / 10;
          position: relative;
        }
        .event-card__badge {
          position: absolute;
          top: 0.85rem;
          left: 0.85rem;
        }
        .event-card__body {
          padding: 1.4rem;
          flex: 1;
          display: flex;
          flex-direction: column;
        }
        .event-card__link {
          margin-top: 1.25rem;
          display: inline-flex;
          align-items: center;
          gap: 0.4rem;
          font-size: 0.75rem;
          letter-spacing: 0.14em;
          color: var(--gold-300);
          text-transform: uppercase;
        }

        .coupons-banner {
          margin-top: 2.5rem;
          padding: 1.5rem 1.85rem;
          border-radius: var(--radius-md);
          background: rgba(200, 164, 107, 0.08);
          border: 1px dashed var(--gold-border-strong);
          display: flex;
          flex-wrap: wrap;
          align-items: center;
          justify-content: space-between;
          gap: 1.25rem;
        }
        .coupon-ticket {
          display: inline-flex;
          align-items: center;
          gap: 0.65rem;
          padding: 0.65rem 1.05rem;
          border-radius: 10px;
          background: var(--bg-obsidian);
          border: 1px solid var(--gold-border-strong);
          color: var(--gold-200);
          font-size: 0.8rem;
          transition: transform 0.25s ease, background-color 0.25s ease;
        }
        .coupon-ticket:hover {
          transform: translateY(-2px);
          background: rgba(200, 164, 107, 0.18);
        }

        @media (max-width: 980px) {
          .intro-editorial,
          .lookbook-stage,
          .story-scroll-grid,
          .space-card--0 {
            grid-template-columns: 1fr;
          }
          .lookbook-stage__preview,
          .story-scroll-grid__sticky {
            position: static;
          }
          .events-grid {
            grid-template-columns: 1fr 1fr;
          }
          .space-card {
            grid-column: span 12;
          }
        }
        @media (max-width: 640px) {
          .events-grid,
          .intro-stats-grid {
            grid-template-columns: 1fr;
          }
        }
      `}</style>
    </div>
  );
}
