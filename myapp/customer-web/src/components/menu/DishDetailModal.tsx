import { useEffect, useState } from 'react';
import { X, Clock, Flame, Sparkles, Plus, Minus, ShoppingBag, Check } from 'lucide-react';
import { useStore } from '../../context/StoreContext';
import { useCart } from '../../context/CartContext';
import { useToast } from '../../context/ToastContext';
import { ApiService, formatCurrency, resolveMediaUrl, toBool } from '../../services/api';
import type { ProductDetail } from '../../types/models';

export function DishDetailModal() {
  const { activeDishId, closeDishDetail, openDishDetail } = useStore();
  const { addItem, openCart } = useCart();
  const { notify } = useToast();

  const [detail, setDetail] = useState<ProductDetail | null>(null);
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [qty, setQty] = useState(1);
  const [selectedNotes, setSelectedNotes] = useState<string[]>([]);
  const [customNote, setCustomNote] = useState('');

  useEffect(() => {
    if (!activeDishId) {
      setDetail(null);
      return;
    }
    let cancelled = false;
    setLoading(true);
    setError(null);
    setQty(1);
    setSelectedNotes([]);
    setCustomNote('');

    ApiService.getProductDetail(activeDishId)
      .then((res) => {
        if (!cancelled) {
          setDetail(res);
          setLoading(false);
        }
      })
      .catch((err) => {
        if (!cancelled) {
          setError(err instanceof Error ? err.message : 'Không tải được chi tiết món.');
          setLoading(false);
        }
      });

    return () => {
      cancelled = true;
    };
  }, [activeDishId]);

  useEffect(() => {
    if (!activeDishId) return;
    document.body.style.overflow = 'hidden';
    const onKeyDown = (e: KeyboardEvent) => {
      if (e.key === 'Escape') closeDishDetail();
    };
    window.addEventListener('keydown', onKeyDown);
    return () => {
      document.body.style.overflow = '';
      window.removeEventListener('keydown', onKeyDown);
    };
  }, [activeDishId, closeDishDetail]);

  if (!activeDishId) return null;

  const toggleNote = (content: string) => {
    setSelectedNotes((prev) =>
      prev.includes(content) ? prev.filter((n) => n !== content) : [...prev, content]
    );
  };

  const handleAdd = () => {
    if (!detail) return;
    const combinedNote = [...selectedNotes, customNote.trim()]
      .filter(Boolean)
      .join(', ');
    const ok = addItem(detail, qty, combinedNote);
    if (ok) {
      notify(`Đã thêm ${qty}x ${detail.product_name}`, {
        kind: 'success',
        description: combinedNote
          ? `Ghi chú bếp: ${combinedNote}`
          : 'Món đã nằm trong Khay chọn món của Quý khách.',
      });
      closeDishDetail();
      openCart();
    } else {
      notify('Không thể thêm vượt số lượng tồn kho hiện tại', { kind: 'error' });
    }
  };

  const maxStock = detail ? Math.max(0, Math.floor(detail.stock_quantity)) : 0;
  const tags = detail?.dietary_tags
    ? detail.dietary_tags
        .split(',')
        .map((s) => s.trim())
        .filter(Boolean)
    : [];

  return (
    <div className="atelier-modal" role="dialog" aria-modal="true" aria-label="Chi tiết món ăn">
      <div className="atelier-modal__backdrop" onClick={closeDishDetail} />
      <div className="atelier-modal__drawer">
        <button
          type="button"
          className="atelier-modal__close"
          onClick={closeDishDetail}
          aria-label="Đóng chi tiết món ăn"
        >
          <X size={19} />
        </button>

        {loading ? (
          <div style={{ padding: '2rem', display: 'flex', flexDirection: 'column', gap: '1rem' }}>
            <div className="skeleton" style={{ height: '270px', width: '100%' }} />
            <div className="skeleton" style={{ height: '32px', width: '75%' }} />
            <div className="skeleton" style={{ height: '84px', width: '100%' }} />
          </div>
        ) : error ? (
          <div style={{ padding: '3rem 2rem', textAlign: 'center' }}>
            <p style={{ color: '#f27483', marginBottom: '1rem' }}>{error}</p>
            <button type="button" className="btn-luxury btn-luxury--outline" onClick={closeDishDetail}>
              Đóng
            </button>
          </div>
        ) : detail ? (
          <div className="atelier-modal__scroll">
            <div className="atelier-modal__hero">
              <img
                src={resolveMediaUrl(detail.image_url)}
                alt={detail.product_name}
              />
              <div className="atelier-modal__hero-badges">
                {toBool(detail.is_featured) && (
                  <span className="badge-pill badge-pill--gold">
                    <Flame size={12} /> Signature
                  </span>
                )}
                {detail.happy_hour_percent && detail.happy_hour_percent > 0 ? (
                  <span className="badge-pill badge-pill--wine">
                    <Sparkles size={12} /> -{detail.happy_hour_percent}% Giờ vàng
                  </span>
                ) : null}
              </div>
            </div>

            <div className="atelier-modal__body">
              <div className="font-mono" style={{ fontSize: '0.73rem', letterSpacing: '0.18em', color: 'var(--gold-400)', textTransform: 'uppercase' }}>
                {detail.category_name}
              </div>

              <h2 className="font-display" style={{ fontSize: '2.05rem', marginTop: '0.35rem', lineHeight: 1.15 }}>
                {detail.product_name}
              </h2>

              <div style={{ display: 'flex', alignItems: 'baseline', gap: '0.85rem', marginTop: '0.85rem', flexWrap: 'wrap' }}>
                <span className="font-mono" style={{ fontSize: '1.35rem', fontWeight: 600, color: 'var(--gold-300)' }}>
                  {formatCurrency(detail.price)}
                </span>
                {detail.original_price > detail.price && (
                  <span className="font-mono" style={{ fontSize: '0.92rem', color: 'var(--text-muted)', textDecoration: 'line-through' }}>
                    {formatCurrency(detail.original_price)}
                  </span>
                )}
                <span className="font-mono" style={{ fontSize: '0.75rem', color: 'var(--text-muted)', marginLeft: 'auto', display: 'inline-flex', alignItems: 'center', gap: '0.3rem' }}>
                  <Clock size={13} /> Chuẩn bị ~{detail.prep_time_minutes || 15} phút •{' '}
                  {maxStock > 0 ? `Còn ${maxStock} phần` : 'Tạm hết hàng'}
                </span>
              </div>

              {tags.length > 0 && (
                <div style={{ display: 'flex', flexWrap: 'wrap', gap: '0.45rem', marginTop: '0.95rem' }}>
                  {tags.map((tag) => (
                    <span
                      key={tag}
                      style={{
                        fontSize: '0.72rem',
                        padding: '0.22rem 0.6rem',
                        borderRadius: '99px',
                        border: '1px solid var(--border-strong)',
                        color: 'var(--text-secondary)',
                      }}
                    >
                      {tag}
                    </span>
                  ))}
                </div>
              )}

              <p style={{ marginTop: '1.15rem', fontSize: '0.96rem', color: 'var(--text-secondary)', lineHeight: 1.75 }}>
                {detail.description ||
                  'Món ăn được chế biến trực tiếp khi Quý khách gọi món từ nguồn nguyên liệu tươi tuyển chọn trong ngày.'}
              </p>

              {/* Chef's Taste Preferences from Backend item_notes */}
              {detail.applicable_notes && detail.applicable_notes.length > 0 && (
                <div style={{ marginTop: '1.6rem' }}>
                  <div className="field-label" style={{ marginBottom: '0.6rem' }}>
                    Tùy chọn khẩu vị cho Bếp trưởng
                  </div>
                  <div style={{ display: 'flex', flexWrap: 'wrap', gap: '0.5rem' }}>
                    {detail.applicable_notes.map((n) => {
                      const active = selectedNotes.includes(n.content);
                      return (
                        <button
                          key={n.id || n.content}
                          type="button"
                          onClick={() => toggleNote(n.content)}
                          style={{
                            display: 'inline-flex',
                            alignItems: 'center',
                            gap: '0.35rem',
                            padding: '0.45rem 0.8rem',
                            borderRadius: '99px',
                            fontSize: '0.8rem',
                            border: active
                              ? '1px solid var(--gold-300)'
                              : '1px solid var(--border-strong)',
                            background: active
                              ? 'rgba(200, 164, 107, 0.18)'
                              : 'rgba(255, 255, 255, 0.03)',
                            color: active ? 'var(--gold-200)' : 'var(--text-secondary)',
                            transition: 'all 0.2s ease',
                          }}
                        >
                          {active && <Check size={13} />}
                          {n.content}
                        </button>
                      );
                    })}
                  </div>
                </div>
              )}

              <div className="field-group" style={{ marginTop: '1.25rem' }}>
                <label className="field-label" htmlFor="dish-custom-note">
                  Ghi chú riêng (dị ứng / yêu cầu thêm)
                </label>
                <input
                  id="dish-custom-note"
                  type="text"
                  maxLength={140}
                  value={customNote}
                  onChange={(e) => setCustomNote(e.target.value)}
                  placeholder="Ví dụ: Không rắc tiêu, phục vụ đầu bữa..."
                  className="field-input"
                />
              </div>

              {/* Sommelier / Chef Pairings */}
              {detail.pairings && detail.pairings.length > 0 && (
                <div style={{ marginTop: '1.85rem', paddingTop: '1.35rem', borderTop: '1px solid var(--border-subtle)' }}>
                  <div className="field-label" style={{ marginBottom: '0.8rem' }}>
                    Gợi ý thưởng thức kết hợp
                  </div>
                  <div style={{ display: 'grid', gap: '0.65rem' }}>
                    {detail.pairings.map((p) => (
                      <button
                        key={p.product_id}
                        type="button"
                        onClick={() => openDishDetail(p.product_id)}
                        style={{
                          display: 'flex',
                          alignItems: 'center',
                          gap: '0.8rem',
                          padding: '0.55rem',
                          borderRadius: '10px',
                          background: 'rgba(255, 255, 255, 0.03)',
                          border: '1px solid var(--border-subtle)',
                          textAlign: 'left',
                        }}
                      >
                        <img
                          src={resolveMediaUrl(p.image_url)}
                          alt={p.product_name}
                          style={{ width: '52px', height: '52px', borderRadius: '8px', objectFit: 'cover' }}
                        />
                        <div style={{ flex: 1, minWidth: 0 }}>
                          <div style={{ fontSize: '0.86rem', fontWeight: 600, color: 'var(--text-primary)', whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis' }}>
                            {p.product_name}
                          </div>
                          <div className="font-mono" style={{ fontSize: '0.78rem', color: 'var(--gold-400)', marginTop: '2px' }}>
                            {formatCurrency(p.price)}
                          </div>
                        </div>
                      </button>
                    ))}
                  </div>
                </div>
              )}
            </div>

            {/* Sticky Bottom Add Action */}
            <div className="atelier-modal__footer">
              <div className="qty-stepper">
                <button
                  type="button"
                  onClick={() => setQty((q) => Math.max(1, q - 1))}
                  disabled={qty <= 1}
                  aria-label="Giảm số lượng"
                >
                  <Minus size={15} />
                </button>
                <span className="font-mono">{qty}</span>
                <button
                  type="button"
                  onClick={() => setQty((q) => Math.min(Math.max(1, maxStock), q + 1))}
                  disabled={qty >= maxStock}
                  aria-label="Tăng số lượng"
                >
                  <Plus size={15} />
                </button>
              </div>

              <button
                type="button"
                disabled={maxStock <= 0 || !detail.is_available}
                onClick={handleAdd}
                className="btn-luxury btn-luxury--gold"
                style={{ flex: 1 }}
              >
                <ShoppingBag size={16} />
                <span>
                  {maxStock <= 0
                    ? 'Tạm hết hàng'
                    : `Thêm vào khay • ${formatCurrency(detail.price * qty)}`}
                </span>
              </button>
            </div>
          </div>
        ) : null}
      </div>
    </div>
  );
}
