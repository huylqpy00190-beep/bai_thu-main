import { useState } from 'react';
import { Link } from 'react-router-dom';
import {
  ArrowUpRight,
  Flame,
  Plus,
  Sparkles,
  Users,
  Calendar,
  Copy,
  Check,
} from 'lucide-react';
import { HeroSection } from '../components/home/HeroSection';
import { SectionHeading } from '../components/ui/SectionHeading';
import { Reveal, ParallaxImage } from '../components/ui/Reveal';
import { MagneticButton } from '../components/ui/MagneticButton';
import {
  AccentText,
  CircularText,
  CountUp,
  InfiniteMarquee,
  ShinyText,
  SoftAurora,
  SpotlightCard,
  StarBorder,
  TiltedCard,
} from '../components/motion/HearthMotion';
import { useStore } from '../context/StoreContext';
import { useCart } from '../context/CartContext';
import { useToast } from '../context/ToastContext';
import { formatCurrency, resolveMediaUrl } from '../services/api';
import { useLanguage } from '../i18n/LanguageContext';

export function HomePage() {
  const {
    store,
    featuredProducts,
    products,
    areas,
    events,
    coupons,
    openDishDetail,
  } = useStore();
  const { addItem, setSelectedCouponCode, openCart } = useCart();
  const { notify } = useToast();
  const { lang, tr, td } = useLanguage();

  const marqueeNotes = [
    tr('Täglich glühender Binchotan-Holzkohlegrill', 'Daily glowing Binchotan charcoal grill', 'Bếp than hồng đỏ lửa mỗi ngày'),
    tr('Fangfrische Meeresfrüchte jeden Morgen', 'Fresh morning-selected coastal seafood', 'Hải sản tươi tuyển chọn mỗi sớm'),
    tr('28 Tage Dry-Aged Rindfleisch', '28-day dry-aged prime beef cuts', 'Thịt bò ủ khô mềm ngọt tự nhiên'),
    tr('Bio-Gemüse & frische Bergkräuter', 'Seasonal organic vegetables & herbs', 'Rau củ hữu cơ Đà Lạt theo mùa'),
    tr('Erlesener Weinkeller & Signature-Cocktails', 'Curated wine cellar & craft cocktails', 'Hầm rượu vang & cocktail pha chế thủ công'),
    tr('Schnelle & kostenfreie Online-Reservierung', 'Fast, complimentary online table booking', 'Giữ bàn trực tuyến nhanh chóng, miễn phí'),
  ];

  const brandStoryActs = [
    {
      num: '01',
      tag: tr('FRISCHE ZUTATEN JEDEN MORGEN', 'FRESH MORNING INGREDIENTS', 'NGUYÊN LIỆU TƯƠI MỖI SÁNG'),
      title: tr(
        'Sorgfältig ausgewählt von der Küste bis zum Hochland',
        'Carefully sourced from morning coasts to highland farms',
        'Chọn lọc kỹ từ vùng biển sớm đến nông trại cao nguyên'
      ),
      body: tr(
        'Jeden Morgen empfängt unsere Küche fangfrische Meeresfrüchte, knackiges Bio-Gemüse sowie charakteristische Gewürze wie wilden Bergpfeffer und schwarzen Knoblauch.',
        'Each morning our kitchen receives day-boat seafood, crisp highland produce, and signature spices such as wild mountain pepper and black garlic.',
        'Mỗi buổi sáng, gian bếp tiếp nhận hải sản đánh bắt trong ngày từ Phú Quốc – Nha Trang, rau củ tươi Đà Lạt cùng các loại gia vị đặc trưng Việt Nam như tiêu rừng, mắc khén và tỏi Lý Sơn.'
      ),
      image:
        'https://images.unsplash.com/photo-1504674900247-0877df9cc836?auto=format&fit=crop&w=1100&q=85',
    },
    {
      num: '02',
      tag: tr('BINCHOTAN-KOHLE & EDELHOLZ', 'BINCHOTAN CHARCOAL & FRUITWOOD', 'BẾP NƯỚNG THAN TRẮNG & GỖ NHÃN'),
      title: tr(
        'Perfekte Garstufe mit sanftem, natürlichem Holzrauch',
        'Exact doneness kissed by gentle natural wood smoke',
        'Độ chín vừa vặn cùng hương khói gỗ tự nhiên dịu nhẹ'
      ),
      body: tr(
        'Statt auf Industriegas grillen wir unsere Steaks und Meeresfrüchte direkt über weißer Binchotan-Kohle und trockenem Edelholz — außen aromatisch geröstet, innen zart und saftig.',
        'Rather than industrial gas, every cut of beef and seafood is grilled directly over white Binchotan charcoal and seasoned fruitwood for a savoury crust and juicy center.',
        'Thay vì bếp gas công nghiệp, từng phần thịt bò và hải sản được nướng trực tiếp trên than trắng Binchotan và củi gỗ nhãn khô, giúp lớp vỏ xém thơm mà bên trong vẫn giữ trọn vị ngọt mọng.'
      ),
      image:
        'https://images.unsplash.com/photo-1555939594-58d7cb561ad1?auto=format&fit=crop&w=1100&q=85',
    },
    {
      num: '03',
      tag: tr('VOLLENDETER GENUSS AM TISCH', 'TABLESIDE HOSPITALITY', 'TRẢI NGHIỆM TRỌN VẸN TẠI BÀN'),
      title: tr(
        'Harmonische Weinbegleitung & aufmerksamer Service',
        'Harmonious wine pairings & warm, attentive service',
        'Đồ uống kết hợp hài hòa & phục vụ chu đáo, gần gũi'
      ),
      body: tr(
        'Unser Serviceteam empfiehlt Ihnen gerne den passenden Wein oder Signature-Cocktail zu Ihrem Gericht, damit jeder Abend entspannt in Erinnerung bleibt.',
        'Our hosts gladly recommend the ideal wine or craft cocktail to complement your dish, making every dinner relaxed and memorable.',
        'Đội ngũ phục vụ luôn sẵn sàng gợi ý loại rượu vang hoặc ly cocktail hợp khẩu vị nhất với món bạn chọn, để mỗi bữa ăn đều thư thái và đáng nhớ.'
      ),
      image:
        'https://images.unsplash.com/photo-1510812431401-41d2bd2722f3?auto=format&fit=crop&w=1100&q=85',
    },
  ];

  const showcaseDishes = (featuredProducts.length > 0 ? featuredProducts : products).slice(0, 6);
  const [activeDishIdx, setActiveDishIdx] = useState(0);
  const [copiedCode, setCopiedCode] = useState<string | null>(null);

  const currentDish = showcaseDishes[activeDishIdx] || showcaseDishes[0] || null;
  const luxuryAreas = areas.filter((a) => a.image_url || a.description).length > 0
    ? areas.filter((a) => a.image_url || a.description)
    : areas;

  const handleQuickAdd = (dish: (typeof showcaseDishes)[number]) => {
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
    } else {
      notify(
        tr(
          'Dieses Gericht ist derzeit ausverkauft',
          'This dish is currently sold out',
          'Món này hiện đã tạm hết phần phục vụ'
        ),
        { kind: 'error' }
      );
    }
  };

  const handleApplyCoupon = (code: string) => {
    setSelectedCouponCode(code);
    setCopiedCode(code);
    navigator.clipboard?.writeText(code).catch(() => {});
    notify(
      tr(`Gutscheincode ${code} aktiviert`, `Promo code ${code} applied`, `Đã lưu mã ưu đãi ${code}`),
      {
        kind: 'success',
        description: tr(
          'Der Rabatt wurde in Ihrer Auswahl hinterlegt.',
          'Your discount has been saved to your order.',
          'Mã giảm giá đã được áp dụng sẵn trong giỏ món của bạn.'
        ),
      }
    );
    window.setTimeout(() => setCopiedCode(null), 2500);
  };

  return (
    <div className="home-page">
      {/* 1. HERO SECTION */}
      <HeroSection />

      {/* 1.5. PAUSE-ON-HOVER INFINITE CULINARY RIBBON */}
      <InfiniteMarquee
        durationSec={36}
        items={marqueeNotes.map((note, idx) => (
          <span key={idx} className="hearth-marquee__item">
            <Flame size={14} />
            <span>{note}</span>
          </span>
        ))}
      />

      {/* 2. RESTAURANT INTRO */}
      <section className="section theme-cream">
        <div className="container intro-editorial">
          <div className="intro-editorial__images">
            <CircularText
              text={tr(
                '✦ BINCHOTAN 850°C • SEIT 2018 • ',
                '✦ BINCHOTAN 850°C • EST. 2018 • ',
                '✦ LỬA THAN 850°C • TỪ NĂM 2018 • '
              )}
              size={96}
              spinDurationSec={26}
              centerIcon={<Flame size={16} />}
              className="intro-editorial__seal"
            />
            <div className="intro-arch-frame">
              <ParallaxImage
                src="https://images.unsplash.com/photo-1600891964092-4316c288032e?auto=format&fit=crop&w=1100&q=85"
                alt={tr('Gegrillte Spezialitäten', 'Wood-fire grilled dish', "Món nướng trên bếp lửa than tại L'Âme & Lửa")}
                aspectRatio="4 / 4.8"
                speed={0.07}
              />
            </div>
            <div className="intro-editorial__inset">
              <ParallaxImage
                src="https://images.unsplash.com/photo-1577219491135-ce391730fb2c?auto=format&fit=crop&w=800&q=85"
                alt={tr('Küchenchef am Werk', 'Chef plating dish', 'Đầu bếp chăm chút từng món ăn')}
                aspectRatio="1 / 1"
                speed={0.11}
              />
            </div>
          </div>

          <div className="intro-editorial__copy">
            <SectionHeading
              eyebrow={tr('Willkommen im Restaurant', 'About Our Restaurant', 'Giới thiệu nhà hàng')}
              titleLines={
                lang === 'de'
                  ? ['Ehrlicher\u00A0Geschmack', 'aus offener Glut & frischer\u00A0Natur']
                  : lang === 'en'
                    ? ['Honest Flavors\u00A0Born', 'of Warm Embers & Fresh\u00A0Produce']
                    : ['Món\u00A0Ngon Từ Ngọn Lửa\u00A0Ấm', '& Nguyên\u00A0Liệu Tươi Thuần\u00A0Việt']
              }
              subtitle={tr(
                `${store.store_name} verbindet das warme Leuchten unseres offenen Holzkohlegrills mit fangfrischen Meeresfrüchten, gereiftem Fleisch und herzlicher Gastfreundschaft.`,
                `${store.store_name} is a warm gathering place celebrating the authentic character of charcoal-grilled meats, live seafood, and heartfelt hospitality.`,
                `Nằm ngay trung tâm Quận 1, ${store.store_name} là điểm hẹn ấm cúng cho những ai yêu thích vị ngon nguyên bản của món nướng than hồng, hải sản tươi sống và phong cách phục vụ tận tâm.`
              )}
            />

            <Reveal delayMs={200}>
              <blockquote className="chef-quote font-display">
                {tr(
                  '„Gute Küche braucht keine gekünstelte Distanz. Die richtige Glut weckt ganz von selbst die natürliche Süße und das Aroma jedes einzelnen Stücks Fleisch, Fisch und Krauts.“',
                  '“Great cooking never needs pretension. Properly tended embers naturally awaken the purest sweetness of every cut of meat, prawn, and fresh herb.”',
                  '“Chúng tôi không làm món ăn trở nên cầu kỳ xa cách. Ngọn lửa than vừa đủ ấm sẽ tự đánh thức vị ngọt tự nhiên nhất của từng thớ thịt, con tôm và nhánh thảo mộc tươi.”'
                )}
                <footer>
                  {tr('— Küchenchef • Trần Minh Khôi', '— Executive Chef • Trần Minh Khôi', '— Bếp trưởng điều hành • Trần Minh Khôi')}
                </footer>
              </blockquote>
            </Reveal>

            <Reveal delayMs={300}>
              <div className="intro-stats-grid">
                <div>
                  <span className="intro-stats-grid__num font-display">
                    <AccentText>
                      <CountUp to={850} from={600} suffix="°C" />
                    </AccentText>
                  </span>
                  <span className="intro-stats-grid__label">
                    {tr('Weiße Binchotan-Glut für saftige Röstaromen', 'White Binchotan charcoal locking in juiciness', 'Nhiệt than trắng Binchotan giữ trọn độ mọng')}
                  </span>
                </div>
                <div>
                  <span className="intro-stats-grid__num font-display">
                    <AccentText>
                      <CountUp to={28} suffix={tr('\u00A0Tage', '\u00A0Days', '\u00A0Ngày')} />
                    </AccentText>
                  </span>
                  <span className="intro-stats-grid__label">
                    {tr('Kontrollierte Dry-Aged-Reifung', 'Precision climate-controlled dry aging', 'Ủ khô thịt bò chuẩn nhiệt độ mát')}
                  </span>
                </div>
                <div>
                  <span className="intro-stats-grid__num font-display">
                    <AccentText>
                      <CountUp to={400} suffix="+" />
                    </AccentText>
                  </span>
                  <span className="intro-stats-grid__label">
                    {tr('Erlesene Weinetiketten & frische Tageszutaten', 'Rare wine labels & fresh morning produce', 'Nhãn vang tuyển chọn & nguyên liệu tươi sáng sớm')}
                  </span>
                </div>
              </div>
            </Reveal>

            <Reveal delayMs={380}>
              <div style={{ marginTop: '2rem', display: 'flex', flexWrap: 'wrap', gap: '1rem' }}>
                <MagneticButton to="/about" variant="wine">
                  <span>{tr('Unsere Geschichte', 'Read Our Story', 'Tìm hiểu câu chuyện')}</span>
                  <ArrowUpRight size={16} />
                </MagneticButton>
                <MagneticButton to="/menu" variant="outline">
                  <span>{tr('Gesamte Speisekarte', 'Browse Full Menu', 'Xem toàn bộ thực đơn')}</span>
                </MagneticButton>
              </div>
            </Reveal>
          </div>
        </div>
      </section>

      {/* 3. FEATURED DISHES */}
      <section className="section">
        <div className="container">
          <div className="featured-header">
            <SectionHeading
              eyebrow={tr('Empfehlungen des Hauses', 'Signature Dishes', 'Thực đơn đặc sắc')}
              titleLines={
                lang === 'de'
                  ? ['Beliebte\u00A0Spezialitäten', 'unserer Gäste vom\u00A0Holzkohlegrill']
                  : lang === 'en'
                    ? ['Most Loved\u00A0Creations', 'from Our Charcoal\u00A0Hearth']
                    : ['Những Món\u00A0Ngon Được', 'Thực\u00A0Khách Yêu\u00A0Thích Nhất']
              }
            />
            <Reveal>
              <MagneticButton to="/menu" variant="outline">
                <span>
                  {tr(
                    `Alle ${products.length} Gerichte ansehen`,
                    `View all ${products.length} dishes`,
                    `Xem tất cả ${products.length} món`
                  )}
                </span>
                <ArrowUpRight size={16} />
              </MagneticButton>
            </Reveal>
          </div>

          {showcaseDishes.length > 0 && currentDish && (
            <div className="lookbook-stage">
              <div className="lookbook-stage__preview">
                <TiltedCard maxTiltDeg={6} scaleOnHover={1.015}>
                  <div
                    className="lookbook-stage__frame luxury-img-wrap"
                    onClick={() => openDishDetail(currentDish.product_id)}
                    role="button"
                    tabIndex={0}
                    onKeyDown={(e) => {
                      if (e.key === 'Enter') openDishDetail(currentDish.product_id);
                    }}
                  >
                    <img
                      key={currentDish.product_id}
                      src={resolveMediaUrl(currentDish.image_url)}
                      alt={td(currentDish.product_name)}
                      style={{ animation: 'fadeScaleIn 0.45s var(--ease-luxury)' }}
                    />
                    <div className="lookbook-stage__overlay">
                      <div style={{ display: 'flex', gap: '0.5rem', flexWrap: 'wrap' }}>
                        <span className="badge-pill badge-pill--gold">
                          <Flame size={12} /> <ShinyText>{td(currentDish.category_name)}</ShinyText>
                        </span>
                        {currentDish.happy_hour_percent ? (
                          <span className="badge-pill badge-pill--wine">
                            -{currentDish.happy_hour_percent}%
                          </span>
                        ) : null}
                      </div>
                      <p className="lookbook-stage__desc">{td(currentDish.description)}</p>
                      <div style={{ display: 'flex', gap: '0.75rem', marginTop: '0.95rem', flexWrap: 'wrap' }}>
                        <button
                          type="button"
                          onClick={(e) => {
                            e.stopPropagation();
                            handleQuickAdd(currentDish);
                          }}
                          disabled={currentDish.stock_quantity <= 0}
                          className="btn-luxury btn-luxury--gold"
                          style={{ padding: '0.66rem 1.25rem', fontSize: '0.82rem' }}
                        >
                          <Plus size={15} />
                          {currentDish.stock_quantity > 0
                            ? tr('Zur Auswahl hinzufügen', 'Add to Order', 'Thêm vào giỏ món')
                            : tr('Derzeit ausverkauft', 'Sold Out', 'Tạm hết món')}
                        </button>
                        <button
                          type="button"
                          onClick={(e) => {
                            e.stopPropagation();
                            openDishDetail(currentDish.product_id);
                          }}
                          className="btn-luxury btn-luxury--outline"
                          style={{ padding: '0.66rem 1.15rem', fontSize: '0.82rem' }}
                        >
                          {tr('Details ansehen', 'Dish Details', 'Xem chi tiết món')}
                        </button>
                      </div>
                    </div>
                  </div>
                </TiltedCard>
              </div>

              <div className="lookbook-ledger">
                {showcaseDishes.map((dish, idx) => {
                  const isActive = idx === activeDishIdx;
                  return (
                    <Reveal key={dish.product_id} delayMs={idx * 60}>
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
                        data-cursor={tr('Details', 'Details', 'Chi tiết')}
                      >
                        <span className="lookbook-row__num font-mono">
                          0{idx + 1}
                        </span>
                        <img
                          src={resolveMediaUrl(dish.image_url)}
                          alt=""
                          className="lookbook-row__thumb"
                          loading="lazy"
                        />
                        <div className="lookbook-row__main">
                          <div className="lookbook-row__title-line">
                            <h3 className="font-display">{td(dish.product_name)}</h3>
                            <span className="lookbook-row__price font-mono">
                              {formatCurrency(dish.price)}
                            </span>
                          </div>
                          <div className="lookbook-row__sub">
                            <span>{td(dish.category_name)}</span>
                            <button
                              type="button"
                              className="lookbook-row__quick-add"
                              onClick={(e) => {
                                e.stopPropagation();
                                handleQuickAdd(dish);
                              }}
                            >
                              {tr('+ Wählen', '+ Add', '+ Chọn món')}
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

      {/* 4. CULINARY CRAFT */}
      <section className="section theme-dark-elevated" style={{ borderBlock: '1px solid var(--border-subtle)' }}>
        <div className="container story-scroll-grid">
          <div className="story-scroll-grid__sticky">
            <SectionHeading
              eyebrow={tr('Handwerk am Feuer', 'Our Hearth Craft', 'Bí quyết bếp lửa')}
              titleLines={
                lang === 'de'
                  ? ['Sorgfalt in jedem\u00A0Detail', 'für einen genussvollen\u00A0Abend']
                  : lang === 'en'
                    ? ['Thoughtful Culinary\u00A0Care', 'Behind Every Evening\u00A0Table']
                    : ['Sự Chỉn\u00A0Chu Trong', 'Từng Bữa\u00A0Tối Tại Nhà\u00A0Hàng']
              }
              subtitle={tr(
                'Vom frischen Fang am frühen Morgen über die perfekte Gluttemperatur bis hin zur herzlichen Empfehlung am Tisch.',
                'From selecting fresh catch at dawn and tending the charcoal glow to attentive wine guidance at your table.',
                'Từ khâu chọn cá tươi đầu ngày, canh chuẩn độ hồng của bếp than đến lời hỏi thăm ân cần tại bàn ăn.'
              )}
            />
            <div style={{ marginTop: '2rem' }}>
              <MagneticButton to="/reservation" variant="gold">
                <span>{tr('Tisch für heute Abend buchen', 'Book a Table for Tonight', 'Đặt bàn cho tối nay')}</span>
                <ArrowUpRight size={16} />
              </MagneticButton>
            </div>
          </div>

          <div className="story-scroll-grid__acts">
            {brandStoryActs.map((act, idx) => (
              <Reveal key={act.num} delayMs={idx * 90}>
                <SpotlightCard as="article" className="story-act-card">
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
                    <span style={{ fontSize: '0.75rem', fontWeight: 700, letterSpacing: '0.14em', color: 'var(--gold-300)' }}>
                      {act.tag}
                    </span>
                    <h3 className="font-display" style={{ fontSize: '1.68rem', marginTop: '0.45rem' }}>
                      {act.title}
                    </h3>
                    <p style={{ marginTop: '0.7rem', color: 'var(--text-secondary)', lineHeight: 1.75 }}>
                      {act.body}
                    </p>
                  </div>
                </SpotlightCard>
              </Reveal>
            ))}
          </div>
        </div>
      </section>

      {/* 5. DINING SPACES */}
      <section className="section theme-cream">
        <div className="container">
          <SectionHeading
            eyebrow={tr('Ambiente & Bereiche', 'Dining Spaces', 'Không gian dùng bữa')}
            titleLines={
              lang === 'de'
                ? ['Der passende\u00A0Rahmen', 'für jeden besonderen\u00A0Anlass']
                : lang === 'en'
                  ? ['An Inviting\u00A0Setting', 'for Every Memorable\u00A0Gathering']
                  : ['Góc\u00A0Bàn Phù\u00A0Hợp Cho', 'Mọi Dịp Gặp\u00A0Gỡ Đáng\u00A0Nhớ']
            }
            subtitle={tr(
              'Ob romantisches Dinner zu zweit, geselliger Abend im begrünten Innenhof oder diskrete Weinlounge für Geschäftspartner.',
              'Whether an intimate dinner for two, a breezy garden gathering, or a private wine salon for business hosts.',
              'Dù là bữa tối hẹn hò hai người, sum họp gia đình ngoài sân vườn thoáng mát hay phòng riêng tiếp khách, chúng tôi đều có vị trí đẹp dành cho bạn.'
            )}
          />

          <div className="spaces-asymmetric-grid">
            {luxuryAreas.slice(0, 3).map((area, idx) => {
              const fallbackImages = [
                'https://images.unsplash.com/photo-1517248135467-4c7edcad34c4?auto=format&fit=crop&w=1200&q=85',
                'https://images.unsplash.com/photo-1559339352-11d035aa65de?auto=format&fit=crop&w=1200&q=85',
                'https://images.unsplash.com/photo-1414235077428-338989a2e8c0?auto=format&fit=crop&w=1200&q=85',
              ];
              const availCount = Number(area.available_count ?? area.table_count ?? 2);
              return (
                <Reveal
                  key={area.area_id}
                  delayMs={idx * 110}
                  className={idx === 0 ? 'space-card-col--0' : 'space-card-col'}
                >
                  <SpotlightCard className={`space-card ${idx === 0 ? 'space-card--0' : ''}`}>
                    <Link to={`/reservation?area=${area.area_id}`} className="space-card__img" style={{ display: 'block' }}>
                      <ParallaxImage
                        src={area.image_url || fallbackImages[idx % fallbackImages.length]}
                        alt={td(area.area_name)}
                        aspectRatio={idx === 0 ? '16 / 10' : '4 / 3'}
                        speed={0.07}
                        cursorLabel={tr('Bereich wählen', 'Book area', 'Đặt khu này')}
                      />
                    </Link>
                    <div className="space-card__info">
                      <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', gap: '0.5rem', flexWrap: 'wrap' }}>
                        <span style={{ fontSize: '0.75rem', fontWeight: 700, letterSpacing: '0.08em', color: 'var(--wine-500)', textTransform: 'uppercase' }}>
                          {area.ambiance_tag
                            ? td(area.ambiance_tag)
                            : tr(
                                `Für Tische bis ${area.max_capacity || 6} Gäste`,
                                `Ideal up to ${area.max_capacity || 6} guests`,
                                `Phù hợp bàn đến ${area.max_capacity || 6} khách`
                              )}
                        </span>
                        <span style={{ fontSize: '0.78rem', fontWeight: 600, color: 'var(--text-cream-muted)' }}>
                          <Users size={13} style={{ display: 'inline', verticalAlign: '-2px' }} />{' '}
                          {tr(
                            `Noch ${availCount} Tische frei`,
                            `${availCount} tables free`,
                            `Còn ${availCount} bàn trống`
                          )}
                        </span>
                      </div>
                      <h3 className="font-display" style={{ fontSize: '1.72rem', marginTop: '0.45rem' }}>
                        {td(area.area_name)}
                      </h3>
                      <p style={{ fontSize: '0.94rem', color: 'var(--text-cream-secondary)', marginTop: '0.5rem', lineHeight: 1.68 }}>
                        {area.description
                          ? td(area.description)
                          : tr(
                              'Warm gestalteter Bereich mit großzügigem Tischabstand für entspannte Gespräche.',
                              'Warmly appointed dining space with generous table spacing for unhurried conversation.',
                              'Không gian bài trí ấm áp, khoảng cách bàn thoáng đãng giúp cuộc trò chuyện thêm trọn vẹn và riêng tư.'
                            )}
                      </p>
                      <Link
                        to={`/reservation?area=${area.area_id}`}
                        className="space-card__cta"
                      >
                        {tr('Diesen Bereich reservieren', 'Reserve in this area', 'Chọn đặt bàn tại khu vực này')}{' '}
                        <ArrowUpRight size={15} />
                      </Link>
                    </div>
                  </SpotlightCard>
                </Reveal>
              );
            })}
          </div>
        </div>
      </section>

      {/* 6. OFFERS & EVENTS */}
      <section
        className="section"
        style={{
          position: 'relative',
          overflow: 'hidden',
          background: 'var(--bg-obsidian-soft)',
          borderTop: '1px solid var(--gold-border)',
        }}
      >
        <SoftAurora intensity={0.48} />
        <div className="container" style={{ position: 'relative', zIndex: 2 }}>
          <SectionHeading
            eyebrow={tr('Angebote & Veranstaltungen', 'Events & Privileges', 'Ưu đãi & Sự kiện')}
            titleLines={
              lang === 'de'
                ? ['Kulinarische Themenabende', '& aktuelle\u00A0Gastvorteile']
                : lang === 'en'
                  ? ['Seasonal Culinary\u00A0Evenings', '& Exclusive Guest\u00A0Privileges']
                  : ['Đêm\u00A0Tiệc Theo Chủ\u00A0Đề', '& Quà\u00A0Tặng Ưu\u00A0Đãi Đang\u00A0Mở']
            }
          />

          <div className="events-grid">
            {events.map((ev, idx) => (
              <Reveal key={ev.event_id} delayMs={idx * 90}>
                <SpotlightCard as="article" className="event-card">
                  <div className="event-card__img luxury-img-wrap">
                    <img src={resolveMediaUrl(ev.image_url)} alt={td(ev.title)} />
                    {ev.badge_label && (
                      <span className="event-card__badge badge-pill badge-pill--wine">
                        <Sparkles size={12} /> <span>{td(ev.badge_label)}</span>
                      </span>
                    )}
                  </div>
                  <div className="event-card__body">
                    {ev.event_date_label && (
                      <div style={{ fontSize: '0.78rem', fontWeight: 600, color: 'var(--gold-300)', display: 'flex', alignItems: 'center', gap: '0.4rem' }}>
                        <Calendar size={14} /> {td(ev.event_date_label)}
                      </div>
                    )}
                    <h3 className="font-display" style={{ fontSize: '1.48rem', marginTop: '0.5rem', lineHeight: 1.25 }}>
                      {td(ev.title)}
                    </h3>
                    <p style={{ fontSize: '0.9rem', color: 'var(--text-secondary)', marginTop: '0.6rem', lineHeight: 1.65, flex: 1 }}>
                      {td(ev.description || ev.subtitle)}
                    </p>
                    <Link
                      to={ev.cta_link || '/reservation'}
                      className="event-card__link"
                    >
                      {ev.cta_text ? td(ev.cta_text) : tr('Jetzt reservieren', 'Reserve Now', 'Đặt bàn tham dự')}{' '}
                      <ArrowUpRight size={15} />
                    </Link>
                  </div>
                </SpotlightCard>
              </Reveal>
            ))}
          </div>

          {/* Live Coupons Strip */}
          {coupons.length > 0 && (
            <Reveal delayMs={120}>
              <StarBorder block radius="22px" speedSec={7.5} className="coupons-star-wrap">
                <SpotlightCard className="coupons-banner" style={{ marginTop: 0, border: 'none' }}>
                  <div>
                    <span style={{ fontSize: '0.76rem', fontWeight: 700, letterSpacing: '0.14em', color: 'var(--gold-300)', textTransform: 'uppercase' }}>
                      <ShinyText>{tr('Exklusive Gutscheine für unsere Gäste', 'Guest Promo Vouchers', 'Mã giảm giá dành tặng thực khách')}</ShinyText>
                    </span>
                    <p style={{ fontSize: '0.94rem', color: 'var(--text-secondary)', marginTop: '0.3rem' }}>
                      {tr(
                        'Tippen Sie auf einen Gutscheincode, um ihn direkt auf Ihre Bestellung anzuwenden:',
                        'Tap a voucher below to apply it directly to your order:',
                        'Chạm vào mã bên cạnh để áp dụng trực tiếp cho đơn gọi món của bạn:'
                      )}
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
                            ? `-${c.discount_value}%`
                            : `-${formatCurrency(c.discount_value)}`}
                        </span>
                        {copiedCode === c.code ? <Check size={14} /> : <Copy size={14} />}
                      </button>
                    ))}
                  </div>
                </SpotlightCard>
              </StarBorder>
            </Reveal>
          )}
        </div>
      </section>

      <style>{`
        /* Calm Hearth Highlights Bar */
        .hearth-highlights-bar {
          padding-block: 0.95rem;
          background: linear-gradient(90deg, #21150f 0%, #2e1c13 50%, #21150f 100%);
          border-block: 1px solid var(--gold-border);
        }
        .hearth-highlights-bar__inner {
          display: flex;
          flex-wrap: wrap;
          align-items: center;
          justify-content: space-between;
          gap: 0.85rem 1.75rem;
        }
        .hearth-marquee__item {
          display: inline-flex;
          align-items: center;
          gap: 0.6rem;
          font-size: 0.84rem;
          font-weight: 600;
          letter-spacing: 0.04em;
          color: var(--gold-200);
          white-space: nowrap;
        }
        .hearth-marquee__item svg {
          color: var(--wine-400);
        }
        @keyframes hearthTicker {
          from { transform: translate3d(0, 0, 0); }
          to { transform: translate3d(-50%, 0, 0); }
        }

        .intro-editorial {
          display: grid;
          grid-template-columns: 0.95fr 1.05fr;
          gap: clamp(2.5rem, 6vw, 5.25rem);
          align-items: center;
        }
        .intro-editorial__images {
          position: relative;
          padding-bottom: 3rem;
          padding-right: 2.5rem;
        }
        .intro-editorial__seal {
          position: absolute;
          top: -22px;
          left: -18px;
          z-index: 4;
        }
        .lookbook-row__thumb {
          width: 48px;
          height: 48px;
          border-radius: 12px;
          object-fit: cover;
          border: 1px solid var(--gold-border-strong);
          transition: transform 0.35s var(--ease-luxury);
        }
        .lookbook-row:hover .lookbook-row__thumb,
        .lookbook-row.is-active .lookbook-row__thumb {
          transform: scale(1.08);
        }
        .coupons-star-wrap {
          margin-top: 2.75rem;
        }
        .space-card-col {
          grid-column: span 6;
        }
        .space-card-col--0 {
          grid-column: span 12;
        }
        .intro-arch-frame {
          border-radius: 180px 180px 22px 22px;
          overflow: hidden;
          border: 1px solid rgba(179, 60, 38, 0.22);
          box-shadow: var(--shadow-cream);
        }
        .intro-editorial__inset {
          position: absolute;
          right: 0;
          bottom: 0;
          width: 46%;
          border: 6px solid var(--bg-cream);
          border-radius: 20px;
          overflow: hidden;
          box-shadow: var(--shadow-cream);
        }
        .chef-quote {
          margin-top: 1.75rem;
          padding: 1.35rem 1.55rem;
          border-left: 3px solid var(--wine-500);
          border-radius: 0 var(--radius-md) var(--radius-md) 0;
          background: rgba(179, 60, 38, 0.055);
          font-size: 1.18rem;
          font-weight: 500;
          font-style: italic;
          line-height: 1.58;
          color: var(--text-cream-primary);
        }
        .chef-quote footer {
          margin-top: 0.75rem;
          font-family: var(--font-sans);
          font-size: 0.78rem;
          font-weight: 700;
          font-style: normal;
          letter-spacing: 0.06em;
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
          font-size: 1.65rem;
          font-weight: 700;
          color: var(--wine-500);
        }
        .intro-stats-grid__label {
          display: block;
          font-size: 0.82rem;
          color: var(--text-cream-secondary);
          margin-top: 0.25rem;
          line-height: 1.45;
        }

        /* Featured Lookbook */
        .featured-header {
          display: flex;
          flex-wrap: wrap;
          align-items: flex-end;
          justify-content: space-between;
          gap: 1.5rem;
          margin-bottom: 2.75rem;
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
          aspect-ratio: 4 / 4.5;
          border-radius: var(--radius-lg);
          border: 1px solid var(--gold-border-strong);
          box-shadow: var(--shadow-luxury);
          cursor: pointer;
        }
        .lookbook-stage__overlay {
          position: absolute;
          inset: auto 0 0 0;
          padding: 1.6rem;
          background: linear-gradient(180deg, transparent 0%, rgba(20, 14, 11, 0.9) 42%, rgba(20, 14, 11, 0.98) 100%);
        }
        .lookbook-stage__desc {
          margin-top: 0.7rem;
          font-size: 0.9rem;
          color: var(--text-secondary);
          line-height: 1.62;
          max-height: 8.8rem;
          overflow-y: auto;
          padding-right: 0.25rem;
          scrollbar-width: thin;
          scrollbar-color: rgba(227, 162, 74, 0.45) transparent;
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
          gap: 1.15rem;
          padding: 1.3rem 1rem;
          border-bottom: 1px solid var(--border-subtle);
          border-radius: var(--radius-sm);
          cursor: pointer;
          transition: background-color 0.28s ease, padding-left 0.32s var(--ease-luxury);
        }
        .lookbook-row:hover,
        .lookbook-row.is-active {
          background: linear-gradient(90deg, rgba(227, 162, 74, 0.12), rgba(212, 85, 59, 0.05));
          padding-left: 1.35rem;
        }
        .lookbook-row__num {
          font-size: 0.82rem;
          color: var(--gold-400);
          margin-top: 0.32rem;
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
          font-size: 1.32rem;
          line-height: 1.28;
          color: var(--text-primary);
        }
        .lookbook-row.is-active .lookbook-row__title-line h3 {
          color: var(--gold-200);
        }
        .lookbook-row__price {
          font-size: 0.98rem;
          color: var(--gold-300);
          white-space: nowrap;
        }
        .lookbook-row__sub {
          margin-top: 0.48rem;
          display: flex;
          align-items: center;
          justify-content: space-between;
          gap: 1rem;
          font-size: 0.82rem;
          color: var(--text-muted);
        }
        .lookbook-row__quick-add {
          font-size: 0.76rem;
          font-weight: 600;
          color: var(--gold-200);
          padding: 0.3rem 0.78rem;
          border-radius: 99px;
          background: rgba(227, 162, 74, 0.1);
          border: 1px solid var(--gold-border-strong);
          transition: all 0.22s ease;
        }
        .lookbook-row__quick-add:hover {
          background: var(--gold-400);
          color: #1a110c;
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
          gap: 2.5rem;
        }
        .story-act-card {
          border-radius: var(--radius-lg);
          background: linear-gradient(165deg, var(--bg-obsidian-elevated) 0%, var(--bg-obsidian-card) 100%);
          border: 1px solid var(--gold-border);
          box-shadow: var(--shadow-card);
          overflow: hidden;
        }
        .story-act-card__media {
          position: relative;
        }
        .story-act-card__num {
          position: absolute;
          right: 1.25rem;
          bottom: 0.75rem;
          font-size: 3.2rem;
          line-height: 1;
          color: rgba(252, 247, 240, 0.9);
          text-shadow: 0 6px 24px rgba(0, 0, 0, 0.75);
        }
        .story-act-card__body {
          padding: 1.6rem 1.8rem 1.85rem;
        }

        /* Spaces Asymmetric Grid */
        .spaces-asymmetric-grid {
          margin-top: 2.75rem;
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
          transition: transform 0.35s var(--ease-luxury);
        }
        .space-card:hover {
          transform: translateY(-4px);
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
          margin-top: 1.2rem;
          display: inline-flex;
          align-items: center;
          gap: 0.4rem;
          font-size: 0.84rem;
          font-weight: 700;
          color: var(--wine-500);
          border-bottom: 1.5px solid rgba(179, 60, 38, 0.35);
          padding-bottom: 3px;
        }
        .space-card__cta:hover {
          border-bottom-color: var(--wine-500);
        }

        /* Customer Reviews */
        .review-stage {
          margin-top: 2rem;
          padding: clamp(2rem, 5vw, 3.5rem);
          border-radius: var(--radius-lg);
          background: linear-gradient(165deg, rgba(44, 31, 24, 0.82) 0%, rgba(28, 20, 15, 0.92) 100%);
          border: 1px solid var(--gold-border);
          box-shadow: var(--shadow-card);
        }
        .review-stage__quote {
          font-size: clamp(1.32rem, 2.3vw, 1.95rem);
          font-weight: 500;
          font-style: italic;
          line-height: 1.48;
          color: var(--text-primary);
          animation: fadeScaleIn 0.45s ease;
        }
        .review-stage__tabs {
          margin-top: 2.1rem;
          display: flex;
          flex-wrap: wrap;
          justify-content: center;
          gap: 0.65rem;
        }
        .review-tab {
          display: inline-flex;
          align-items: center;
          gap: 0.45rem;
          padding: 0.5rem 1rem;
          border-radius: 99px;
          font-size: 0.82rem;
          border: 1px solid var(--border-strong);
          color: var(--text-secondary);
          background: rgba(255, 255, 255, 0.03);
          transition: all 0.25s ease;
        }
        .review-tab.is-active {
          border-color: var(--gold-300);
          background: rgba(227, 162, 74, 0.18);
          color: var(--gold-200);
          font-weight: 600;
        }

        /* Events & Coupons */
        .events-grid {
          margin-top: 2.75rem;
          display: grid;
          grid-template-columns: repeat(auto-fit, minmax(300px, 1fr));
          gap: 1.75rem;
        }
        .event-card {
          height: 100%;
          display: flex;
          flex-direction: column;
          border-radius: var(--radius-lg);
          background: linear-gradient(165deg, var(--bg-obsidian-elevated) 0%, var(--bg-obsidian-card) 100%);
          border: 1px solid var(--gold-border);
          box-shadow: var(--shadow-card);
          overflow: hidden;
          transition: transform 0.35s var(--ease-luxury), border-color 0.3s ease;
        }
        .event-card:hover {
          transform: translateY(-5px);
          border-color: var(--gold-300);
        }
        .event-card__img {
          aspect-ratio: 16 / 10;
        }
        .event-card__badge {
          position: absolute;
          top: 0.85rem;
          left: 0.85rem;
        }
        .event-card__body {
          padding: 1.5rem 1.65rem 1.7rem;
          flex: 1;
          display: flex;
          flex-direction: column;
        }
        .event-card__link {
          margin-top: 1.25rem;
          display: inline-flex;
          align-items: center;
          gap: 0.4rem;
          font-size: 0.84rem;
          font-weight: 700;
          color: var(--gold-300);
        }
        .coupons-banner {
          margin-top: 2.75rem;
          padding: 1.65rem 2rem;
          border-radius: var(--radius-lg);
          background: linear-gradient(135deg, rgba(227, 162, 74, 0.14), rgba(212, 85, 59, 0.14));
          border: 1px dashed var(--gold-border-strong);
          display: flex;
          flex-wrap: wrap;
          align-items: center;
          justify-content: space-between;
          gap: 1.5rem;
        }
        .coupon-ticket {
          display: inline-flex;
          align-items: center;
          gap: 0.6rem;
          padding: 0.68rem 1.15rem;
          border-radius: var(--radius-pill);
          background: rgba(23, 17, 13, 0.85);
          border: 1px solid var(--gold-border-strong);
          color: var(--gold-200);
          font-size: 0.82rem;
          transition: transform 0.25s ease, background-color 0.25s ease;
        }
        .coupon-ticket:hover {
          transform: translateY(-2px);
          background: var(--gold-400);
          color: #1a110c;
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
          .space-card,
          .space-card-col,
          .space-card-col--0 {
            grid-column: span 12;
          }
        }
        @media (max-width: 600px) {
          .intro-stats-grid {
            grid-template-columns: 1fr;
          }
        }
      `}</style>
    </div>
  );
}
