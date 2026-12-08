import { useMemo, useState } from 'react';
import {
  Search,
  Sparkles,
  Flame,
  Clock,
  Plus,
  Minus,
  SlidersHorizontal,
  Tag,
  X,
  ShoppingBag,
} from 'lucide-react';
import { useStore } from '../context/StoreContext';
import { useCart } from '../context/CartContext';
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
import { formatCurrency, resolveMediaUrl, toBool } from '../services/api';
import { useLanguage } from '../i18n/LanguageContext';

type PriceBand = 'ALL' | 'UNDER_15' | '15_35' | 'OVER_35';

export function MenuPage() {
  const {
    categories,
    products,
    coupons,
    activeHappyHour,
    loading,
    openDishDetail,
  } = useStore();
  const {
    items,
    addItem,
    updateQuantity,
    selectedCouponCode,
    setSelectedCouponCode,
    openCart,
  } = useCart();
  const { notify } = useToast();
  const { lang, tr, td } = useLanguage();

  const priceFilters: Array<{ key: PriceBand; label: string }> = [
    { key: 'ALL', label: tr('Alle Preise', 'All Prices', 'Tất cả mức giá') },
    { key: 'UNDER_15', label: tr('Unter 15,00 €', 'Under 15,00 €', 'Dưới 15,00 €') },
    { key: '15_35', label: '15,00 € – 35,00 €' },
    { key: 'OVER_35', label: tr('Über 35,00 €', 'Over 35,00 €', 'Trên 35,00 €') },
  ];

  const [query, setQuery] = useState('');
  const [selectedCatId, setSelectedCatId] = useState<number>(0);
  const [priceBand, setPriceBand] = useState<PriceBand>('ALL');
  const [onlySignature, setOnlySignature] = useState(false);

  const qtyByProductId = useMemo(() => {
    const m = new Map<number, number>();
    for (const it of items) {
      m.set(it.product.product_id, it.quantity);
    }
    return m;
  }, [items]);

  const filteredProducts = useMemo(() => {
    const q = query.trim().toLowerCase();
    return products.filter((p) => {
      if (selectedCatId > 0) {
        const matchCat =
          p.category_id === selectedCatId || p.parent_category_id === selectedCatId;
        if (!matchCat) return false;
      }
      if (onlySignature && !toBool(p.is_featured) && !toBool(p.chef_recommended)) {
        return false;
      }
      if (priceBand === 'UNDER_15' && p.price >= 15) return false;
      if (priceBand === '15_35' && (p.price < 15 || p.price > 35)) return false;
      if (priceBand === 'OVER_35' && p.price <= 35) return false;

      if (q) {
        const hay = `${p.product_name} ${td(p.product_name)} ${p.description} ${td(p.description)} ${
          p.category_name
        } ${td(p.category_name)} ${p.dietary_tags || ''}`.toLowerCase();
        if (!hay.includes(q)) return false;
      }
      return true;
    });
  }, [products, selectedCatId, onlySignature, priceBand, query, td]);

  const groupedByCategory = useMemo(() => {
    const map = new Map<string, typeof filteredProducts>();
    for (const p of filteredProducts) {
      const catLabel = td(p.category_name) || tr('Spezialitäten des Hauses', 'House Specialties', 'Món ngon nhà hàng');
      const arr = map.get(catLabel) || [];
      arr.push(p);
      map.set(catLabel, arr);
    }
    return Array.from(map.entries());
  }, [filteredProducts, td, tr]);

  const resetFilters = () => {
    setQuery('');
    setSelectedCatId(0);
    setPriceBand('ALL');
    setOnlySignature(false);
  };

  return (
    <div style={{ paddingBottom: '5rem' }}>
      {/* Warm Ambient Banner with Soft Hearth Aurora & Gentle Embers */}
      <section className="page-ambient-banner">
        <SoftAurora intensity={0.58} />
        <EmberParticles count={16} />
        <div className="container" style={{ position: 'relative', zIndex: 2 }}>
          <SectionHeading
            as="h1"
            eyebrow={tr(
              'Speisekarte • Täglich frisch zubereitet',
              'Restaurant Menu • Prepared Fresh Daily',
              'Thực đơn nhà hàng • Chế biến tươi mỗi ngày'
            )}
            titleLines={
              lang === 'de'
                ? ['Speisekarte vom\u00A0Holzkohlegrill', '& saisonale\u00A0Küche']
                : lang === 'en'
                  ? ['Charcoal Grill\u00A0Menu', '& Seasonal\u00A0Creations']
                  : ['Thực\u00A0Đơn Món\u00A0Ngon', 'Nướng Than\u00A0Hồng & Theo\u00A0Mùa']
            }
            subtitle={tr(
              'Tippen Sie auf ein Gericht, um Zutaten einzusehen, Garstufen oder Wünsche anzugeben und direkt am Tisch oder zur Reservierung vorzubestellen.',
              'Tap any dish for detailed ingredients, custom cooking notes, and direct table ordering or reservation pre-orders.',
              'Chạm vào từng món để xem nguyên liệu chi tiết, ghi chú khẩu vị riêng (ít cay, độ chín...) và gọi món trực tiếp tại bàn hoặc đặt chuẩn bị trước khi đến.'
            )}
          />

          {/* Active Happy Hour or Coupon Ribbon */}
          {(activeHappyHour || coupons.length > 0) && (
            <Reveal delayMs={140}>
              <div className="menu-promo-bar">
                {activeHappyHour && (
                  <span className="badge-pill badge-pill--wine">
                    <Sparkles size={13} />{' '}
                    <ShinyText speedSec={5}>
                      {tr(
                        `Aktiv: ${activeHappyHour.name} — ${activeHappyHour.discount_percent}% Rabatt auf ausgewählte Speisen!`,
                        `Active: ${activeHappyHour.name} — ${activeHappyHour.discount_percent}% off menu prices!`,
                        `Đang áp dụng ${activeHappyHour.name}: Giảm ngay ${activeHappyHour.discount_percent}% trên giá món!`
                      )}
                    </ShinyText>
                  </span>
                )}
                {coupons.map((c) => {
                  const isApplied = selectedCouponCode.toUpperCase() === c.code.toUpperCase();
                  return (
                    <button
                      key={c.code}
                      type="button"
                      onClick={() => {
                        setSelectedCouponCode(isApplied ? '' : c.code);
                        notify(
                          isApplied
                            ? tr(`Gutschein ${c.code} entfernt`, `Removed code ${c.code}`, `Đã bỏ chọn mã ${c.code}`)
                            : tr(`Gutschein ${c.code} aktiviert`, `Applied promo code ${c.code}`, `Đã áp dụng mã ưu đãi ${c.code}`),
                          { kind: 'info' }
                        );
                      }}
                      className={`menu-coupon-chip font-mono ${isApplied ? 'is-applied' : ''}`}
                    >
                      <Tag size={12} />
                      <span>
                        {c.code}:{' '}
                        {c.discount_type === 'PERCENT'
                          ? `-${c.discount_value}%`
                          : `-${formatCurrency(c.discount_value)}`}
                      </span>
                    </button>
                  );
                })}
              </div>
            </Reveal>
          )}
        </div>
      </section>

      {/* Filter Console */}
      <div className="menu-filter-sticky">
        <div className="container menu-filter-inner">
          {/* Search Input */}
          <div className="menu-search-box">
            <Search size={18} color="var(--gold-300)" />
            <input
              type="search"
              value={query}
              onChange={(e) => setQuery(e.target.value)}
              placeholder={tr(
                'Gericht suchen, z. B. Wagyu, Hummer, Jakobsmuscheln, Wein...',
                'Search dishes, e.g. Wagyu, lobster, scallops, wine...',
                'Tìm tên món ăn, bò nướng, tôm hùm, sò điệp, rượu vang...'
              )}
              aria-label={tr('Gerichte durchsuchen', 'Search dishes', 'Tìm kiếm món ăn')}
            />
            {query && (
              <button
                type="button"
                onClick={() => setQuery('')}
                aria-label={tr('Suche löschen', 'Clear search', 'Xóa từ khóa')}
                style={{ color: 'var(--text-muted)' }}
              >
                <X size={16} />
              </button>
            )}
          </div>

          {/* Price & Featured Filter Row */}
          <div className="menu-subfilters">
            <span style={{ fontSize: '0.78rem', fontWeight: 600, color: 'var(--gold-300)', display: 'inline-flex', alignItems: 'center', gap: '0.35rem', marginRight: '0.2rem' }}>
              <SlidersHorizontal size={13} /> {tr('Preis:', 'Price:', 'Khoảng giá:')}
            </span>
            {priceFilters.map((pf) => (
              <button
                key={pf.key}
                type="button"
                onClick={() => setPriceBand(pf.key)}
                className={`filter-pill ${priceBand === pf.key ? 'is-active' : ''}`}
              >
                {pf.label}
              </button>
            ))}
            <button
              type="button"
              onClick={() => setOnlySignature((v) => !v)}
              className={`filter-pill ${onlySignature ? 'is-active' : ''}`}
            >
              <Flame size={13} /> {tr('Empfehlung des Küchenchefs', "Chef's Picks", 'Món ngon bếp trưởng gợi ý')}
            </button>
          </div>

          {/* Category Wrapped Tabs */}
          <div className="menu-cat-rail" role="tablist" aria-label={tr('Kategorien', 'Categories', 'Nhóm món ăn')}>
            <button
              type="button"
              role="tab"
              aria-selected={selectedCatId === 0}
              onClick={() => setSelectedCatId(0)}
              className={`cat-tab ${selectedCatId === 0 ? 'is-active' : ''}`}
            >
              {tr(`Alle Gerichte (${products.length})`, `All Dishes (${products.length})`, `Tất cả món (${products.length})`)}
            </button>
            {categories.map((cat) => (
              <button
                key={cat.category_id}
                type="button"
                role="tab"
                aria-selected={selectedCatId === cat.category_id}
                onClick={() => setSelectedCatId(cat.category_id)}
                className={`cat-tab ${selectedCatId === cat.category_id ? 'is-active' : ''}`}
              >
                {td(cat.category_name)}
              </button>
            ))}
          </div>
        </div>
      </div>

      {/* Menu Catalog Listing */}
      <div className="container" style={{ marginTop: '2.6rem' }}>
        {loading ? (
          <div className="menu-cards-grid">
            {Array.from({ length: 6 }).map((_, i) => (
              <div key={i} className="skeleton" style={{ height: '380px' }} />
            ))}
          </div>
        ) : filteredProducts.length === 0 ? (
          <div
            style={{
              textAlign: 'center',
              padding: '4rem 1.5rem',
              borderRadius: 'var(--radius-lg)',
              border: '1px solid var(--gold-border)',
              background: 'rgba(255, 248, 238, 0.03)',
            }}
          >
            <h3 className="font-display" style={{ fontSize: '1.75rem' }}>
              {tr('Keine passenden Gerichte gefunden', 'No matching dishes found', 'Chưa tìm thấy món ăn phù hợp')}
            </h3>
            <p style={{ color: 'var(--text-secondary)', marginTop: '0.55rem' }}>
              {tr(
                'Wählen Sie eine andere Kategorie oder setzen Sie die Filter zurück, um die gesamte Speisekarte zu sehen.',
                'Try selecting another category or clearing your filters to view our full menu.',
                'Bạn có thể đổi nhóm món khác hoặc xóa bộ lọc để xem đầy đủ thực đơn của nhà hàng.'
              )}
            </p>
            <button
              type="button"
              onClick={resetFilters}
              className="btn-luxury btn-luxury--outline"
              style={{ marginTop: '1.3rem' }}
            >
              {tr('Alle Gerichte anzeigen', 'Reset All Filters', 'Xem lại toàn bộ món')}
            </button>
          </div>
        ) : (
          groupedByCategory.map(([catTitle, catDishes]) => (
            <section key={catTitle} style={{ marginBottom: '3.75rem' }}>
              <div className="menu-cat-heading">
                <h2 className="font-display">{catTitle}</h2>
                <span>
                  {catDishes.length}{' '}
                  {catDishes.length === 1
                    ? tr('Gericht', 'dish', 'món')
                    : tr('Gerichte', 'dishes', 'món')}
                </span>
              </div>

              <div className="menu-cards-grid">
                {catDishes.map((dish, idx) => {
                  const inCartQty = qtyByProductId.get(dish.product_id) || 0;
                  const outOfStock = dish.stock_quantity <= 0 || !dish.is_available;

                  return (
                    <Reveal key={dish.product_id} delayMs={Math.min(idx * 35, 180)}>
                      <SpotlightCard as="article" glareSheen className="dish-card">
                        <div
                          className="dish-card__media luxury-img-wrap"
                          onClick={() => openDishDetail(dish.product_id)}
                          role="button"
                          tabIndex={0}
                          onKeyDown={(e) => {
                            if (e.key === 'Enter') openDishDetail(dish.product_id);
                          }}
                        >
                          <img
                            src={resolveMediaUrl(dish.image_url)}
                            alt={td(dish.product_name)}
                            loading="lazy"
                          />
                          <div className="dish-card__badges">
                            {toBool(dish.is_featured) && (
                              <span className="badge-pill badge-pill--gold">
                                <Flame size={12} /> {tr('Empfehlung', 'Signature', 'Món đặc sắc')}
                              </span>
                            )}
                            {dish.happy_hour_percent ? (
                              <span className="badge-pill badge-pill--wine">
                                -{dish.happy_hour_percent}%
                              </span>
                            ) : null}
                          </div>
                          {outOfStock && (
                            <div className="dish-card__soldout">
                              {tr('AUSVERKAUFT', 'SOLD OUT', 'TẠM HẾT MÓN')}
                            </div>
                          )}
                        </div>

                        <div className="dish-card__body">
                          <div className="dish-card__meta">
                            <span>
                              <Clock size={12} style={{ display: 'inline', verticalAlign: '-2px' }} />{' '}
                              {tr(
                                `ca. ${dish.prep_time_minutes || 15} Min.`,
                                `~${dish.prep_time_minutes || 15} min`,
                                `Khoảng ${dish.prep_time_minutes || 15} phút`
                              )}
                            </span>
                            <span>
                              {outOfStock
                                ? tr('Ausverkauft', 'Sold out', 'Tạm hết')
                                : tr(
                                    `${Math.floor(dish.stock_quantity)} verfügbar`,
                                    `${Math.floor(dish.stock_quantity)} left`,
                                    `Còn ${Math.floor(dish.stock_quantity)} phần`
                                  )}
                            </span>
                          </div>

                          <h3
                            className="dish-card__title font-display"
                            onClick={() => openDishDetail(dish.product_id)}
                          >
                            {td(dish.product_name)}
                          </h3>

                          <p className="dish-card__desc">
                            {dish.description
                              ? td(dish.description)
                              : tr(
                                  'Frisch auf Bestellung aus ausgewählten Tageszutaten zubereitet.',
                                  'Prepared fresh to order using selected daily ingredients.',
                                  'Chế biến nóng ngay khi gọi món từ nguồn nguyên liệu tươi tuyển chọn trong ngày.'
                                )}
                          </p>

                          <div className="dish-card__footer">
                            <div>
                              <span className="dish-card__price font-mono">
                                {formatCurrency(dish.price)}
                              </span>
                              {dish.original_price > dish.price && (
                                <span className="dish-card__old-price font-mono">
                                  {formatCurrency(dish.original_price)}
                                </span>
                              )}
                            </div>

                            {inCartQty > 0 ? (
                              <div className="dish-card__stepper">
                                <button
                                  type="button"
                                  onClick={() =>
                                    updateQuantity(dish.product_id, inCartQty - 1)
                                  }
                                  aria-label={tr('Menge verringern', 'Decrease quantity', 'Giảm số lượng')}
                                >
                                  <Minus size={14} />
                                </button>
                                <span className="font-mono">{inCartQty}</span>
                                <button
                                  type="button"
                                  onClick={() => {
                                    if (inCartQty < Math.floor(dish.stock_quantity)) {
                                      updateQuantity(dish.product_id, inCartQty + 1);
                                    } else {
                                      notify(
                                        tr(
                                          'Maximale Tagesverfügbarkeit erreicht',
                                          'Maximum daily availability reached',
                                          'Đã đạt số phần tối đa hiện có trong ngày'
                                        ),
                                        { kind: 'info' }
                                      );
                                    }
                                  }}
                                  aria-label={tr('Menge erhöhen', 'Increase quantity', 'Tăng số lượng')}
                                >
                                  <Plus size={14} />
                                </button>
                              </div>
                            ) : (
                              <button
                                type="button"
                                disabled={outOfStock}
                                onClick={() => {
                                  const ok = addItem(dish, 1);
                                  if (ok) {
                                    notify(
                                      tr(
                                        `"${td(dish.product_name)}" zur Auswahl hinzugefügt`,
                                        `Added "${td(dish.product_name)}" to your order`,
                                        `Đã thêm "${dish.product_name}" vào giỏ món`
                                      ),
                                      { kind: 'success' }
                                    );
                                  }
                                }}
                                className="dish-card__add-btn"
                              >
                                <Plus size={14} /> {tr('Auswählen', 'Add', 'Chọn món')}
                              </button>
                            )}
                          </div>
                        </div>
                      </SpotlightCard>
                    </Reveal>
                  );
                })}
              </div>
            </section>
          ))
        )}

        {items.length > 0 && (
          <div style={{ textAlign: 'center', marginTop: '1.25rem' }}>
            <StarBorder radius="999px" speedSec={6.5} background="transparent">
              <button
                type="button"
                onClick={openCart}
                className="btn-luxury btn-luxury--gold"
              >
                <ShoppingBag size={16} />
                <span>
                  {tr(
                    `Auswahl öffnen (${items.reduce((s, i) => s + i.quantity, 0)} Gerichte)`,
                    `View Your Order (${items.reduce((s, i) => s + i.quantity, 0)} items)`,
                    `Xem giỏ món đã chọn (${items.reduce((s, i) => s + i.quantity, 0)} món)`
                  )}
                </span>
              </button>
            </StarBorder>
          </div>
        )}
      </div>

      <style>{`
        .menu-promo-bar {
          margin-top: 1.5rem;
          display: flex;
          flex-wrap: wrap;
          align-items: center;
          gap: 0.65rem;
        }
        .menu-coupon-chip {
          display: inline-flex;
          align-items: center;
          gap: 0.4rem;
          padding: 0.38rem 0.85rem;
          border-radius: 99px;
          font-size: 0.78rem;
          border: 1px dashed var(--gold-border-strong);
          background: rgba(227, 162, 74, 0.1);
          color: var(--gold-200);
          transition: all 0.25s ease;
        }
        .menu-coupon-chip.is-applied {
          border-style: solid;
          background: var(--gold-400);
          color: #1a110c;
          font-weight: 700;
        }
        .menu-filter-sticky {
          position: relative;
          background: rgba(32, 23, 18, 0.85);
          backdrop-filter: blur(12px);
          border-bottom: 1px solid var(--gold-border);
          padding-block: 1.25rem;
        }
        .menu-filter-inner {
          display: flex;
          flex-direction: column;
          gap: 0.9rem;
        }
        .menu-search-box {
          display: flex;
          align-items: center;
          gap: 0.75rem;
          padding: 0.78rem 1.15rem;
          border-radius: var(--radius-pill);
          background: rgba(255, 248, 238, 0.06);
          border: 1px solid var(--border-strong);
          transition: border-color 0.25s ease, box-shadow 0.25s ease;
        }
        .menu-search-box:focus-within {
          border-color: var(--gold-300);
          box-shadow: 0 0 0 3px rgba(227, 162, 74, 0.15);
        }
        .menu-search-box input {
          flex: 1;
          background: transparent;
          border: none;
          outline: none;
          font-size: 0.94rem;
          color: var(--text-primary);
        }
        .menu-subfilters {
          display: flex;
          flex-wrap: wrap;
          align-items: center;
          gap: 0.5rem;
        }
        .filter-pill {
          display: inline-flex;
          align-items: center;
          gap: 0.35rem;
          padding: 0.4rem 0.9rem;
          border-radius: 99px;
          font-size: 0.8rem;
          font-weight: 500;
          border: 1px solid var(--border-subtle);
          background: rgba(255, 248, 238, 0.035);
          color: var(--text-secondary);
          transition: all 0.22s ease;
        }
        .filter-pill:hover,
        .filter-pill.is-active {
          border-color: var(--gold-300);
          background: rgba(227, 162, 74, 0.18);
          color: var(--gold-200);
          font-weight: 600;
        }
        .menu-cat-rail {
          display: flex;
          flex-wrap: wrap;
          gap: 0.5rem;
          padding-bottom: 2px;
        }
        .cat-tab {
          padding: 0.52rem 1.1rem;
          border-radius: 99px;
          font-size: 0.84rem;
          font-weight: 500;
          white-space: nowrap;
          border: 1px solid var(--border-subtle);
          background: rgba(255, 248, 238, 0.03);
          color: var(--text-secondary);
          transition: all 0.22s ease;
        }
        .cat-tab:hover {
          border-color: var(--gold-border-strong);
          color: var(--text-primary);
        }
        .cat-tab.is-active {
          background: linear-gradient(135deg, var(--gold-200), var(--gold-400));
          border-color: var(--gold-300);
          color: #1c120c;
          font-weight: 700;
          box-shadow: 0 6px 18px rgba(227, 162, 74, 0.28);
        }
        .menu-cat-heading {
          display: flex;
          align-items: baseline;
          justify-content: space-between;
          padding-bottom: 0.85rem;
          margin-bottom: 1.65rem;
          border-bottom: 1px solid var(--gold-border);
        }
        .menu-cat-heading h2 {
          font-size: clamp(1.65rem, 2.6vw, 2.25rem);
          color: var(--gold-200);
        }
        .menu-cat-heading span {
          font-size: 0.82rem;
          font-weight: 600;
          color: var(--gold-300);
        }
        .menu-cards-grid {
          display: grid;
          grid-template-columns: repeat(3, 1fr);
          gap: 1.7rem;
        }
        .dish-card {
          height: 100%;
          display: flex;
          flex-direction: column;
          border-radius: var(--radius-md);
          background: linear-gradient(165deg, var(--bg-obsidian-elevated) 0%, var(--bg-obsidian-card) 100%);
          border: 1px solid var(--gold-border);
          box-shadow: var(--shadow-card);
          overflow: hidden;
          transition: transform 0.38s var(--ease-luxury), border-color 0.32s ease, box-shadow 0.32s ease;
        }
        .dish-card:hover {
          transform: translate3d(0, -5px, 0);
          border-color: var(--gold-300);
          box-shadow: 0 22px 46px -14px rgba(0, 0, 0, 0.65), 0 0 24px rgba(227, 162, 74, 0.12);
        }
        .dish-card__media {
          aspect-ratio: 16 / 10.5;
          cursor: pointer;
        }
        .dish-card__badges {
          position: absolute;
          top: 0.75rem;
          left: 0.75rem;
          display: flex;
          gap: 0.4rem;
          flex-wrap: wrap;
        }
        .dish-card__soldout {
          position: absolute;
          inset: 0;
          background: rgba(16, 11, 8, 0.76);
          display: grid;
          place-items: center;
          font-size: 0.82rem;
          font-weight: 700;
          letter-spacing: 0.12em;
          color: #ff9494;
        }
        .dish-card__body {
          padding: 1.25rem 1.35rem 1.4rem;
          flex: 1;
          display: flex;
          flex-direction: column;
        }
        .dish-card__meta {
          display: flex;
          justify-content: space-between;
          font-size: 0.76rem;
          font-weight: 500;
          color: var(--text-muted);
        }
        .dish-card__title {
          font-size: 1.28rem;
          margin-top: 0.48rem;
          line-height: 1.3;
          cursor: pointer;
          transition: color 0.25s ease;
        }
        .dish-card__title:hover {
          color: var(--gold-200);
        }
        .dish-card__desc {
          margin-top: 0.58rem;
          font-size: 0.88rem;
          color: var(--text-secondary);
          line-height: 1.65;
          flex: 1;
        }
        .dish-card__footer {
          margin-top: 1.15rem;
          padding-top: 0.92rem;
          border-top: 1px solid var(--border-subtle);
          display: flex;
          align-items: center;
          justify-content: space-between;
          gap: 0.75rem;
        }
        .dish-card__price {
          font-size: 1.06rem;
          font-weight: 700;
          color: var(--gold-300);
        }
        .dish-card__old-price {
          display: block;
          font-size: 0.78rem;
          color: var(--text-muted);
          text-decoration: line-through;
        }
        .dish-card__add-btn {
          display: inline-flex;
          align-items: center;
          gap: 0.35rem;
          padding: 0.5rem 0.98rem;
          border-radius: 99px;
          border: 1px solid var(--gold-border-strong);
          background: rgba(227, 162, 74, 0.14);
          color: var(--gold-200);
          font-size: 0.8rem;
          font-weight: 600;
          transition: all 0.22s ease;
        }
        .dish-card__add-btn:hover:not(:disabled) {
          background: linear-gradient(135deg, var(--gold-200), var(--gold-400));
          color: #1c120c;
        }
        .dish-card__add-btn:disabled {
          opacity: 0.4;
          cursor: not-allowed;
        }
        .dish-card__stepper {
          display: inline-flex;
          align-items: center;
          gap: 0.65rem;
          padding: 0.4rem 0.78rem;
          border-radius: 99px;
          background: var(--gold-400);
          color: #1a110c;
          font-weight: 700;
          font-size: 0.84rem;
        }

        @media (max-width: 1024px) {
          .menu-cards-grid {
            grid-template-columns: repeat(2, 1fr);
          }
        }
        @media (max-width: 640px) {
          .menu-cards-grid {
            grid-template-columns: 1fr;
          }
        }
      `}</style>
    </div>
  );
}
