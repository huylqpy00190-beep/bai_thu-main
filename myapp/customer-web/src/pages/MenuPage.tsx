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
} from 'lucide-react';
import { useStore } from '../context/StoreContext';
import { useCart } from '../context/CartContext';
import { useToast } from '../context/ToastContext';
import { SectionHeading } from '../components/ui/SectionHeading';
import { Reveal } from '../components/ui/Reveal';
import { formatCurrency, resolveMediaUrl, toBool } from '../services/api';

type PriceBand = 'ALL' | 'UNDER_400' | '400_900' | 'OVER_900';

const PRICE_FILTERS: Array<{ key: PriceBand; label: string }> = [
  { key: 'ALL', label: 'Mọi mức giá' },
  { key: 'UNDER_400', label: 'Dưới 400.000 ₫' },
  { key: '400_900', label: '400.000 ₫ – 900.000 ₫' },
  { key: 'OVER_900', label: 'Trên 900.000 ₫' },
];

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
      if (priceBand === 'UNDER_400' && p.price >= 400000) return false;
      if (priceBand === '400_900' && (p.price < 400000 || p.price > 900000)) return false;
      if (priceBand === 'OVER_900' && p.price <= 900000) return false;

      if (q) {
        const hay = `${p.product_name} ${p.description} ${p.category_name} ${
          p.dietary_tags || ''
        }`.toLowerCase();
        if (!hay.includes(q)) return false;
      }
      return true;
    });
  }, [products, selectedCatId, onlySignature, priceBand, query]);

  const groupedByCategory = useMemo(() => {
    const map = new Map<string, typeof filteredProducts>();
    for (const p of filteredProducts) {
      const catLabel = p.category_name || 'Thực đơn tuyển chọn';
      const arr = map.get(catLabel) || [];
      arr.push(p);
      map.set(catLabel, arr);
    }
    return Array.from(map.entries());
  }, [filteredProducts]);

  const resetFilters = () => {
    setQuery('');
    setSelectedCatId(0);
    setPriceBand('ALL');
    setOnlySignature(false);
  };

  return (
    <div style={{ paddingTop: 'calc(var(--header-h) + 2.5rem)', paddingBottom: '5rem' }}>
      {/* Editorial Header */}
      <section className="container" style={{ marginBottom: '2.5rem' }}>
        <SectionHeading
          as="h1"
          eyebrow="Thực Đơn Đương Đại • À La Carte & Tasting"
          titleLines={['Khám Phá Bản Giao Hưởng', 'Hương Vị Theo Mùa']}
          subtitle="Chạm vào từng món ăn để xem chi tiết nguyên liệu, tùy chỉnh độ chín / khẩu vị riêng và đặt món trực tiếp tại bàn hoặc đính kèm lịch đặt bàn trước."
        />

        {/* Active Happy Hour or Coupon Ribbon */}
        {(activeHappyHour || coupons.length > 0) && (
          <Reveal delayMs={160}>
            <div className="menu-promo-bar">
              {activeHappyHour && (
                <span className="badge-pill badge-pill--wine">
                  <Sparkles size={13} /> Đang diễn ra {activeHappyHour.name}: Giảm trực tiếp{' '}
                  {activeHappyHour.discount_percent}% trên giá món!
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
                          ? `Đã gỡ mã ${c.code}`
                          : `Đã chọn mã ưu đãi ${c.code}`,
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
      </section>

      {/* Sticky Filter Console */}
      <div className="menu-filter-sticky">
        <div className="container menu-filter-inner">
          {/* Search Input */}
          <div className="menu-search-box">
            <Search size={17} color="var(--gold-400)" />
            <input
              type="search"
              value={query}
              onChange={(e) => setQuery(e.target.value)}
              placeholder="Tìm tên món ăn, Wagyu, Truffle, Hải sản, Cocktail..."
              aria-label="Tìm kiếm món ăn"
            />
            {query && (
              <button
                type="button"
                onClick={() => setQuery('')}
                aria-label="Xóa từ khóa"
                style={{ color: 'var(--text-muted)' }}
              >
                <X size={15} />
              </button>
            )}
          </div>

          {/* Price & Signature Filter Row */}
          <div className="menu-subfilters">
            <span className="font-mono" style={{ fontSize: '0.72rem', color: 'var(--text-muted)', display: 'inline-flex', alignItems: 'center', gap: '0.35rem' }}>
              <SlidersHorizontal size={13} /> LỌC GIÁ:
            </span>
            {PRICE_FILTERS.map((pf) => (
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
              <Flame size={13} /> Tuyệt tác Bếp trưởng
            </button>
          </div>

          {/* Category Horizontal Tabs */}
          <div className="menu-cat-rail" role="tablist" aria-label="Danh mục món ăn">
            <button
              type="button"
              role="tab"
              aria-selected={selectedCatId === 0}
              onClick={() => setSelectedCatId(0)}
              className={`cat-tab ${selectedCatId === 0 ? 'is-active' : ''}`}
            >
              Tất cả ({products.length})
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
                {cat.category_name}
              </button>
            ))}
          </div>
        </div>
      </div>

      {/* Menu Catalog Listing */}
      <div className="container" style={{ marginTop: '2.5rem' }}>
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
              border: '1px solid var(--border-subtle)',
              background: 'rgba(255,255,255,0.02)',
            }}
          >
            <h3 className="font-display" style={{ fontSize: '1.8rem' }}>
              Không tìm thấy món ăn phù hợp bộ lọc
            </h3>
            <p style={{ color: 'var(--text-muted)', marginTop: '0.5rem' }}>
              Hãy thử mở rộng khoảng giá hoặc xóa từ khóa tìm kiếm để xem toàn bộ thực đơn.
            </p>
            <button
              type="button"
              onClick={resetFilters}
              className="btn-luxury btn-luxury--outline"
              style={{ marginTop: '1.25rem' }}
            >
              Đặt Lại Bộ Lọc
            </button>
          </div>
        ) : (
          groupedByCategory.map(([catTitle, catDishes]) => (
            <section key={catTitle} style={{ marginBottom: '3.75rem' }}>
              <div className="menu-cat-heading">
                <h2 className="font-display">{catTitle}</h2>
                <span className="font-mono">{catDishes.length} món</span>
              </div>

              <div className="menu-cards-grid">
                {catDishes.map((dish, idx) => {
                  const inCartQty = qtyByProductId.get(dish.product_id) || 0;
                  const outOfStock = dish.stock_quantity <= 0 || !dish.is_available;

                  return (
                    <Reveal key={dish.product_id} delayMs={Math.min(idx * 55, 320)}>
                      <article className="dish-card">
                        <div
                          className="dish-card__media luxury-img-wrap"
                          onClick={() => openDishDetail(dish.product_id)}
                          data-cursor="Chi tiết"
                          role="button"
                          tabIndex={0}
                          onKeyDown={(e) => {
                            if (e.key === 'Enter') openDishDetail(dish.product_id);
                          }}
                        >
                          <img
                            src={resolveMediaUrl(dish.image_url)}
                            alt={dish.product_name}
                            loading="lazy"
                          />
                          <div className="dish-card__badges">
                            {toBool(dish.is_featured) && (
                              <span className="badge-pill badge-pill--gold">
                                <Flame size={11} /> Signature
                              </span>
                            )}
                            {dish.happy_hour_percent ? (
                              <span className="badge-pill badge-pill--wine">
                                -{dish.happy_hour_percent}%
                              </span>
                            ) : null}
                          </div>
                          {outOfStock && (
                            <div className="dish-card__soldout font-mono">TẠM HẾT HÀNG</div>
                          )}
                        </div>

                        <div className="dish-card__body">
                          <div className="dish-card__meta font-mono">
                            <span>
                              <Clock size={12} style={{ display: 'inline', verticalAlign: '-2px' }} />{' '}
                              {dish.prep_time_minutes || 15}p
                            </span>
                            <span>
                              {outOfStock
                                ? 'Hết phần'
                                : `Còn ${Math.floor(dish.stock_quantity)} phần`}
                            </span>
                          </div>

                          <h3
                            className="dish-card__title font-display"
                            onClick={() => openDishDetail(dish.product_id)}
                          >
                            {dish.product_name}
                          </h3>

                          <p className="dish-card__desc">
                            {dish.description ||
                              'Chế biến trực tiếp từ nguồn nguyên liệu tươi tuyển chọn trong ngày.'}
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
                                  aria-label="Giảm"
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
                                      notify('Đã đạt giới hạn số phần còn lại trong kho', {
                                        kind: 'info',
                                      });
                                    }
                                  }}
                                  aria-label="Tăng"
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
                                    notify(`Đã thêm ${dish.product_name}`, {
                                      kind: 'success',
                                    });
                                  }
                                }}
                                className="dish-card__add-btn font-mono"
                              >
                                <Plus size={14} /> CHỌN MÓN
                              </button>
                            )}
                          </div>
                        </div>
                      </article>
                    </Reveal>
                  );
                })}
              </div>
            </section>
          ))
        )}

        {items.length > 0 && (
          <div style={{ textAlign: 'center', marginTop: '1rem' }}>
            <button
              type="button"
              onClick={openCart}
              className="btn-luxury btn-luxury--gold"
            >
              Mở Khay Tuyển Chọn &amp; Đặt Món ({items.reduce((s, i) => s + i.quantity, 0)} món)
            </button>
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
          padding: 0.36rem 0.8rem;
          border-radius: 99px;
          font-size: 0.75rem;
          border: 1px dashed var(--gold-border-strong);
          background: rgba(200, 164, 107, 0.08);
          color: var(--gold-200);
          transition: all 0.25s ease;
        }
        .menu-coupon-chip.is-applied {
          border-style: solid;
          background: var(--gold-400);
          color: #120e0c;
          font-weight: 600;
        }
        .menu-filter-sticky {
          position: sticky;
          top: var(--header-h);
          z-index: 50;
          background: rgba(12, 10, 9, 0.92);
          backdrop-filter: blur(16px);
          border-block: 1px solid var(--border-subtle);
          padding-block: 1rem;
        }
        .menu-filter-inner {
          display: flex;
          flex-direction: column;
          gap: 0.85rem;
        }
        .menu-search-box {
          display: flex;
          align-items: center;
          gap: 0.7rem;
          padding: 0.7rem 1rem;
          border-radius: var(--radius-pill);
          background: rgba(255, 255, 255, 0.045);
          border: 1px solid var(--border-strong);
        }
        .menu-search-box:focus-within {
          border-color: var(--gold-400);
        }
        .menu-search-box input {
          flex: 1;
          background: transparent;
          border: none;
          outline: none;
          font-size: 0.92rem;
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
          padding: 0.38rem 0.85rem;
          border-radius: 99px;
          font-size: 0.78rem;
          border: 1px solid var(--border-subtle);
          background: rgba(255, 255, 255, 0.025);
          color: var(--text-secondary);
          transition: all 0.25s ease;
        }
        .filter-pill:hover,
        .filter-pill.is-active {
          border-color: var(--gold-400);
          background: rgba(200, 164, 107, 0.16);
          color: var(--gold-200);
        }
        .menu-cat-rail {
          display: flex;
          gap: 0.5rem;
          overflow-x: auto;
          padding-bottom: 2px;
          scrollbar-width: none;
        }
        .menu-cat-rail::-webkit-scrollbar {
          display: none;
        }
        .cat-tab {
          padding: 0.5rem 1.05rem;
          border-radius: 99px;
          font-size: 0.82rem;
          font-weight: 500;
          white-space: nowrap;
          border: 1px solid var(--border-subtle);
          color: var(--text-secondary);
          transition: all 0.25s ease;
        }
        .cat-tab.is-active {
          background: var(--gold-400);
          border-color: var(--gold-400);
          color: #120e0c;
          font-weight: 600;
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
          font-size: clamp(1.75rem, 2.8vw, 2.4rem);
          color: var(--gold-200);
        }
        .menu-cat-heading span {
          font-size: 0.78rem;
          color: var(--text-muted);
        }
        .menu-cards-grid {
          display: grid;
          grid-template-columns: repeat(3, 1fr);
          gap: 1.65rem;
        }
        .dish-card {
          height: 100%;
          display: flex;
          flex-direction: column;
          border-radius: var(--radius-md);
          background: var(--bg-obsidian-card);
          border: 1px solid var(--border-subtle);
          overflow: hidden;
          transition: transform 0.4s var(--ease-luxury), border-color 0.35s ease;
        }
        .dish-card:hover {
          transform: translate3d(0, -5px, 0);
          border-color: var(--gold-border-strong);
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
          background: rgba(10, 8, 7, 0.72);
          display: grid;
          place-items: center;
          font-size: 0.8rem;
          letter-spacing: 0.18em;
          color: #f27483;
        }
        .dish-card__body {
          padding: 1.25rem 1.35rem 1.35rem;
          flex: 1;
          display: flex;
          flex-direction: column;
        }
        .dish-card__meta {
          display: flex;
          justify-content: space-between;
          font-size: 0.72rem;
          color: var(--text-muted);
        }
        .dish-card__title {
          font-size: 1.38rem;
          margin-top: 0.45rem;
          line-height: 1.22;
          cursor: pointer;
          transition: color 0.25s ease;
        }
        .dish-card__title:hover {
          color: var(--gold-300);
        }
        .dish-card__desc {
          margin-top: 0.55rem;
          font-size: 0.86rem;
          color: var(--text-secondary);
          line-height: 1.6;
          display: -webkit-box;
          -webkit-line-clamp: 2;
          -webkit-box-orient: vertical;
          overflow: hidden;
          flex: 1;
        }
        .dish-card__footer {
          margin-top: 1.15rem;
          padding-top: 0.9rem;
          border-top: 1px solid var(--border-subtle);
          display: flex;
          align-items: center;
          justify-content: space-between;
          gap: 0.75rem;
        }
        .dish-card__price {
          font-size: 1.02rem;
          font-weight: 600;
          color: var(--gold-300);
        }
        .dish-card__old-price {
          display: block;
          font-size: 0.76rem;
          color: var(--text-muted);
          text-decoration: line-through;
        }
        .dish-card__add-btn {
          display: inline-flex;
          align-items: center;
          gap: 0.35rem;
          padding: 0.48rem 0.9rem;
          border-radius: 99px;
          border: 1px solid var(--gold-border-strong);
          background: rgba(200, 164, 107, 0.1);
          color: var(--gold-200);
          font-size: 0.73rem;
          letter-spacing: 0.1em;
          transition: all 0.25s ease;
        }
        .dish-card__add-btn:hover:not(:disabled) {
          background: var(--gold-400);
          color: #120e0c;
        }
        .dish-card__add-btn:disabled {
          opacity: 0.4;
          cursor: not-allowed;
        }
        .dish-card__stepper {
          display: inline-flex;
          align-items: center;
          gap: 0.65rem;
          padding: 0.38rem 0.75rem;
          border-radius: 99px;
          background: var(--gold-400);
          color: #120e0c;
          font-weight: 700;
          font-size: 0.82rem;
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
