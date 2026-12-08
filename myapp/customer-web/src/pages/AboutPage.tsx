import { Link } from 'react-router-dom';
import { ArrowUpRight, Award, Flame, Leaf, MapPin, Wine } from 'lucide-react';
import { useStore } from '../context/StoreContext';
import { SectionHeading } from '../components/ui/SectionHeading';
import { ParallaxImage, Reveal } from '../components/ui/Reveal';
import { MagneticButton } from '../components/ui/MagneticButton';
import {
  AccentText,
  CircularText,
  CountUp,
  EmberParticles,
  ShinyText,
  SoftAurora,
  SpotlightCard,
  TiltedCard,
} from '../components/motion/HearthMotion';
import { useLanguage } from '../i18n/LanguageContext';

export function AboutPage() {
  const { store, areas } = useStore();
  const { lang, tr, td } = useLanguage();

  const timeline = [
    {
      year: '2018',
      title: tr(
        'Beginn mit einer kleinen\u00A0Holzkohleküche',
        'Born from an Intimate Wood-Fire\u00A0Kitchen',
        'Khởi đầu từ gian bếp nướng than nhỏ tại Bến\u00A0Nghé'
      ),
      desc: tr(
        'Küchenchef Trần Minh Khôi kehrte nach vielen Jahren in Frankreich und Japan zurück, um ein gemütliches Holzkohlegrill-Restaurant zu eröffnen, das fangfrische Meeresfrüchte und regionale Erzeugnisse ehrt.',
        'Chef Trần Minh Khôi returned after years working in France and Japan to open an intimate wood-fire bistro celebrating fresh coastal seafood and local produce.',
        'Bếp trưởng Trần Minh Khôi trở về sau nhiều năm làm nghề tại Pháp và Nhật Bản với tâm huyết mở một gian bếp nướng than hồng ấm cúng, tôn vinh hải sản và nông sản tươi của Việt Nam.'
      ),
    },
    {
      year: '2021',
      title: tr(
        '28-Tage-Reifekammer & kuratierter\u00A0Weinkeller',
        '28-Day Dry-Aging Chamber & Curated Wine\u00A0Cellar',
        'Hoàn thiện tủ ủ khô 28\u00A0ngày & hầm rượu vang tuyển\u00A0chọn'
      ),
      desc: tr(
        'Aufbau unseres 28-tägigen Dry-Aged-Reifeverfahrens für besonders zartes Rind- und Entenfleisch, kombiniert mit wildem Bergpfeffer und einer vielseitigen europäischen Weinkarte.',
        'Established our 28-day dry-aging craft for tender beef and duck, paired with wild mountain pepper and an extensive European wine list.',
        'Xây dựng quy trình ủ khô chuẩn nhiệt độ giúp từng thớ thịt bò và vịt mềm ngọt đậm vị, kết hợp hài hòa cùng tiêu rừng Tây Bắc và danh mục rượu vang châu Âu phong phú.'
      ),
    },
    {
      year: '2024',
      title: tr(
        'Ein vertrauter Treffpunkt für genussvolle\u00A0Abende',
        'A Trusted Gathering Place for Memorable\u00A0Evenings',
        'Trở thành điểm hẹn quen\u00A0thuộc cho những bữa tối sum\u00A0vầy'
      ),
      desc: tr(
        'Warmes Lichtambiente und saisonal wechselnde Menüs machen unser Haus zur geschätzten Adresse für Jubiläen, romantische Abende zu zweit und Geschäftsessen.',
        'Warm golden lighting and seasonal menus made our dining room a trusted destination for anniversaries, intimate dinners for two, and executive hosting.',
        'Không gian ánh đèn vàng dịu ấm cùng thực đơn theo mùa được đông đảo thực khách Sài Gòn tin chọn cho các buổi hẹn hò, kỷ niệm gia đình và tiếp đãi đối tác.'
      ),
    },
    {
      year: '2026',
      title: tr(
        'Erweiterte Gartenterrasse & komfortable Online-Reservierung',
        'Expanded Garden Terrace & Seamless Online\u00A0Booking',
        'Mở rộng sân vườn xanh\u00A0mát & đặt bàn trực\u00A0tuyến tiện\u00A0lợi'
      ),
      desc: tr(
        'Neugestaltung unserer grünen Gartenterrasse samt direkter Online-Bereichswahl und Vorbestellung für ein rundum entspanntes Gästeerlebnis.',
        'Upgraded our lush garden terrace alongside real-time online area selection and pre-ordering right from your phone.',
        'Nâng cấp khu Sân Vườn Thượng Uyển phủ cây xanh thoáng đãng, đồng thời đồng bộ hệ thống chọn khu vực ngồi và đặt món trước nhanh gọn ngay trên điện thoại.'
      ),
    },
  ];

  const chefTeam = [
    {
      name: 'Trần Minh Khôi',
      role: tr(
        'Küchenchef & Gründer',
        'Executive Chef & Founder',
        'Bếp trưởng điều hành & Sáng lập'
      ),
      specialty: tr(
        'Binchotan-Holzkohlegrill & Dry-Aged-Fleisch',
        'Binchotan Charcoal Grill & Dry-Aged Cuts',
        'Nướng than trắng Binchotan & Thịt ủ khô'
      ),
      bio: tr(
        'Mit über 15 Jahren Erfahrung am offenen Feuer achtet er auf präzise Gluttemperaturen, um den ursprünglichen Geschmack jeder Zutat unverfälscht zu bewahren.',
        'With over 15 years at the open hearth, he focuses on exact ember heat to preserve the natural sweetness of every ingredient.',
        'Với hơn 15 năm gắn bó cùng bếp lửa, anh luôn canh chuẩn từng độ hồng của than để giữ trọn vị ngọt tự nhiên của nguyên liệu mà không cần tẩm ướp cầu kỳ.'
      ),
      image:
        'https://images.unsplash.com/photo-1583394293214-28ded15ee548?auto=format&fit=crop&w=900&q=85',
    },
    {
      name: 'Claire Hồng Nhung',
      role: tr(
        'Chef-Sommelière & Barchefin',
        'Head Sommelier & Mixologist',
        'Chuyên gia rượu vang & Pha chế'
      ),
      specialty: tr(
        'Europäische Weine & Kräuter-Cocktails',
        'European Wines & Botanical Cocktails',
        'Rượu vang châu Âu & Cocktail thảo mộc Việt'
      ),
      bio: tr(
        'Sie kuratiert unseren Weinkeller persönlich und kreiert Signature-Cocktails mit wildem Zimt, gerösteter Orangenschale und frischen Kräutern.',
        'She personally curates our wine cellar and crafts signature cocktails infused with wild cinnamon, charred orange peel, and fresh herbs.',
        'Trực tiếp tuyển chọn từng nhãn vang trong hầm rượu và sáng tạo các ly cocktail thủ công từ quế Trà My, vỏ cam nướng than cùng thảo mộc tươi.'
      ),
      image:
        'https://images.unsplash.com/photo-1573496359142-b8d87734a5a2?auto=format&fit=crop&w=900&q=85',
    },
    {
      name: 'Lê Hoàng Nam',
      role: tr(
        'Chef-Pâtissier',
        'Head Pastry Chef',
        'Bếp trưởng bánh ngọt & Tráng miệng'
      ),
      specialty: tr(
        'Single-Origin-Kakao & Tropische Früchte',
        'Single-Origin Cacao & Tropical Fruits',
        'Cacao Đắk Lắk & Trái cây nhiệt đới'
      ),
      bio: tr(
        'Verwandelt duftenden Pandan, sonnengereifte Mango und edle 72-%-Bitterschokolade in feine, leichte Desserts zum Ausklang Ihres Abends.',
        'Transforms fragrant pandan, sun-ripened mango, and 72% single-origin dark cacao into refined, light desserts to conclude your evening.',
        'Khéo léo kết hợp những hương vị thân thuộc như lá dứa, xoài chín cây và sô-cô-la Đắk Lắk 72% thành các món tráng miệng thanh nhẹ, tinh tế khép lại bữa tối.'
      ),
      image:
        'https://images.unsplash.com/photo-1577219491135-ce391730fb2c?auto=format&fit=crop&w=900&q=85',
    },
  ];

  const spaceCards = [
    {
      title: tr(
        'Hauptsaal & offene\u00A0Feuerküche',
        'Main Hall & Open-Fire\u00A0Counter',
        'Sảnh chính & Quầy bếp lửa\u00A0mở'
      ),
      desc: tr(
        'Erleben Sie das leise Knistern der Binchotan-Glut und die Handwerkskunst unserer Köche aus nächster Nähe.',
        'Watch the gentle glow of white Binchotan embers and our culinary team plating right before you.',
        'Cảm nhận ánh lửa than hồng ấm áp và thưởng thức trọn vẹn hương thơm món nướng ngay từ gian bếp mở.'
      ),
      img: 'https://images.unsplash.com/photo-1555939594-58d7cb561ad1?auto=format&fit=crop&w=1000&q=85',
    },
    {
      title: tr(
        'Privatsalon & Weinkeller',
        'Private Salon & Wine Cellar',
        'Phòng tiệc riêng & Hầm rượu\u00A0vang'
      ),
      desc: tr(
        'Ruhige, stilvoll abgetrennte Räume für Familienfeiern, Jubiläen und vertrauliche Geschäftsessen.',
        'Discreet, sound-insulated salons ideal for family celebrations, anniversaries, and executive dinners.',
        'Không gian kín đáo, yên tĩnh bao quanh bởi tủ rượu vang — lý tưởng cho tiệc gia đình và tiếp đón đối tác.'
      ),
      img: 'https://images.unsplash.com/photo-1510812431401-41d2bd2722f3?auto=format&fit=crop&w=1000&q=85',
    },
    {
      title: tr(
        'Gartenterrasse im Abendlicht',
        'Garden Terrace Under Evening Lights',
        'Sân vườn thoáng mát dưới ánh đèn\u00A0vàng'
      ),
      desc: tr(
        'Entspannte Tische unter tropischem Grün mit sanfter Abendbrise und warmem Kerzenschein.',
        'Breezy outdoor tables surrounded by lush greenery and soft golden lantern light.',
        'Khoảng sân rợp bóng cây xanh đón gió chiều dịu mát, lung linh ánh nến khi màn đêm buông xuống.'
      ),
      img: 'https://images.unsplash.com/photo-1414235077428-338989a2e8c0?auto=format&fit=crop&w=1000&q=85',
    },
  ];

  return (
    <div>
      {/* 1. Warm Editorial Hero with SoftAurora & Delicate Hearth Embers */}
      <section className="page-ambient-banner" style={{ paddingBottom: 'var(--section-py)' }}>
        <SoftAurora intensity={0.58} />
        <EmberParticles count={18} />
        <div className="container" style={{ position: 'relative', zIndex: 2 }}>
          <div className="about-hero-grid">
            <div className="about-hero-copy">
              <SectionHeading
                as="h1"
                maxWidth="680px"
                titleFontSize="clamp(1.85rem, 2.72vw, 2.75rem)"
                eyebrow={tr(
                  `Über ${store.store_name} • Seit 2018`,
                  `Our Story • ${store.store_name} Since 2018`,
                  `Câu chuyện ${store.store_name} • Từ năm 2018`
                )}
                titleLines={
                  lang === 'de'
                    ? ['Ursprünglicher\u00A0Geschmack', 'über warmer\u00A0Holzkohleglut']
                    : lang === 'en'
                      ? ['Preserving Honest\u00A0Flavor', 'Over Warm Charcoal\u00A0Embers']
                      : ['Giữ Trọn Vị\u00A0Ngon Nguyên\u00A0Bản', 'Bên Ngọn Lửa\u00A0Than Ấm\u00A0Áp']
                }
                subtitle={tr(
                  'Für uns entsteht ein großartiges Essen nicht durch Übertreibung, sondern durch frische Zutaten am Morgen, auf den Punkt gegrillte Gerichte mit feiner Rauchnote und herzliche Gastfreundschaft.',
                  'To us, a memorable meal needs no ostentation — only fresh morning ingredients, dishes grilled to perfection with a gentle kiss of smoke, and genuine warmth.',
                  'Với chúng tôi, một bữa ăn đáng nhớ không nằm ở sự phô trương, mà bắt đầu từ nguyên liệu tươi mới mỗi sáng, món nướng vừa chín tới vương hương khói dịu và sự đón tiếp chân thành như trở về nhà.'
                )}
              />

              <Reveal delayMs={200}>
                <div style={{ marginTop: '1.85rem', display: 'flex', flexWrap: 'wrap', gap: '0.95rem' }}>
                  <MagneticButton to="/reservation" variant="gold">
                    <span>{tr('Tisch reservieren', 'Book a Table', 'Đặt bàn dùng bữa')}</span>
                    <ArrowUpRight size={16} />
                  </MagneticButton>
                  <MagneticButton to="/menu" variant="outline">
                    <span>{tr('Speisekarte ansehen', 'View Menu', 'Xem thực đơn')}</span>
                  </MagneticButton>
                </div>
              </Reveal>

              <Reveal delayMs={220}>
                <SpotlightCard className="about-heritage-strip">
                  <div className="about-heritage-strip__item">
                    <span className="about-heritage-strip__num font-display">
                      <AccentText>2018</AccentText>
                    </span>
                    <span className="about-heritage-strip__label">
                      {tr('Gegründet im Zentrum (Bezirk\u00A01)', 'Founded in District\u00A01', 'Khởi nguồn tại Quận\u00A01')}
                    </span>
                  </div>
                  <div className="about-heritage-strip__item">
                    <span className="about-heritage-strip__num font-display">
                      <AccentText>
                        <CountUp to={850} from={600} suffix="°C" />
                      </AccentText>
                    </span>
                    <span className="about-heritage-strip__label">
                      {tr('Weiße Binchotan-Holzkohle', 'White Binchotan\u00A0Hearth', 'Nhiệt than trắng Binchotan')}
                    </span>
                  </div>
                  <div className="about-heritage-strip__item">
                    <span className="about-heritage-strip__num font-display">
                      <AccentText>
                        <CountUp to={28} suffix={tr('\u00A0Tage', '\u00A0Days', '\u00A0Ngày')} />
                      </AccentText>
                    </span>
                    <span className="about-heritage-strip__label">
                      {tr('Kontrollierte Dry-Aged-Reifung', 'Precision Dry-Aging', 'Tủ ủ khô chuẩn nhiệt\u00A0độ')}
                    </span>
                  </div>
                </SpotlightCard>
              </Reveal>
            </div>

            <div className="about-hero-visual">
              <CircularText
                text={tr(
                  "✦ L'ÂME & LỬA • FEUER & WEIN • SEIT 2018 ",
                  "✦ L'ÂME & LỬA • HEARTH & WINE • EST. 2018 ",
                  "✦ L'ÂME & LỬA • BẾP LỬA THAN • TỪ 2018 "
                )}
                size={96}
                spinDurationSec={24}
                centerIcon={<Flame size={16} />}
                className="about-hero-seal"
              />
              <TiltedCard maxTiltDeg={6} scaleOnHover={1.015}>
                <div className="about-hero-frame">
                  <ParallaxImage
                    src="https://images.unsplash.com/photo-1517248135467-4c7edcad34c4?auto=format&fit=crop&w=1200&q=85"
                    alt={tr(
                      'Warm beleuchteter Speisesaal und offene Küche',
                      'Warmly lit dining room and open hearth',
                      'Không gian phòng ăn ánh đèn vàng ấm áp tại nhà hàng'
                    )}
                    aspectRatio="4 / 3.35"
                    speed={0.05}
                    priority
                  />
                  <div className="about-hero-caption">
                    <MapPin size={14} color="var(--gold-300)" />
                    <span>
                      {td(store.address) || tr('Đồng Khởi 88, Bezirk 1', '88 Dong Khoi St., District 1', '88 Đồng Khởi, Quận 1')} •{' '}
                      {tr(
                        'Offene Feuerküche & Weinkeller',
                        'Open Hearth & Wine Cellar',
                        'Bếp lửa mở & Hầm rượu vang'
                      )}
                    </span>
                  </div>
                </div>
              </TiltedCard>
            </div>
          </div>
        </div>
      </section>

      {/* 2. Culinary Philosophy */}
      <section className="section theme-cream">
        <div className="container">
          <SectionHeading
            align="center"
            eyebrow={tr('Unsere Philosophie', 'Core Values', 'Giá trị cốt lõi')}
            titleLines={
              lang === 'de'
                ? ['Drei Grundsätze unserer\u00A0Küche', 'an jedem einzelnen\u00A0Abend']
                : lang === 'en'
                  ? ['Three Guiding\u00A0Principles', 'Behind Every Meal We\u00A0Serve']
                  : ['Ba Giá\u00A0Trị Nhà\u00A0Hàng Gìn\u00A0Giữ', 'Trong Mỗi Bữa\u00A0Ăn Phục\u00A0Vụ\u00A0Bạn']
            }
          />

          <div className="philosophy-pillars">
            <Reveal delayMs={60}>
              <SpotlightCard className="pillar-card">
                <span className="pillar-card__icon">
                  <Leaf size={22} />
                </span>
                <h3 className="font-display">
                  {tr(
                    'Täglich frische\u00A0Zutaten',
                    'Fresh Seasonal\u00A0Produce',
                    'Nguyên\u00A0Liệu Tươi Theo\u00A0Mùa'
                  )}
                </h3>
                <p>
                  {tr(
                    'Bio-Gemüse, frische Kräuter und Meeresfrüchte aus täglichem Fang treffen jeden Morgen ein, um die natürliche Frische jedes Gerichts zu garantieren.',
                    'Organic highland vegetables, fresh herbs, and day-boat seafood arrive every morning so every dish retains its natural vibrance.',
                    'Rau củ, thảo mộc hữu cơ Đà Lạt cùng hải sản đánh bắt trong ngày từ vùng biển miền Trung được tuyển chọn mỗi sáng để giữ trọn vị tươi ngọt tự nhiên.'
                  )}
                </p>
              </SpotlightCard>
            </Reveal>

            <Reveal delayMs={140}>
              <SpotlightCard className="pillar-card">
                <span className="pillar-card__icon">
                  <Flame size={22} />
                </span>
                <h3 className="font-display">
                  {tr(
                    'Weiße Binchotan-Holzkohle',
                    'Glowing White Binchotan',
                    'Lửa Than\u00A0Trắng Đỏ\u00A0Hồng'
                  )}
                </h3>
                <p>
                  {tr(
                    'Raucharme Binchotan-Kohle und trockenes Edelholz ermöglichen präzise Hitze für zarte Röstaromen und saftige Texturen.',
                    'Low-smoke Binchotan charcoal and seasoned fruitwood provide steady radiant heat for delicate char and juicy tenderness.',
                    'Sử dụng than trắng Binchotan ít khói kết hợp củi gỗ nhãn tự nhiên để canh chuẩn nhiệt độ nướng, giúp món ăn xém thơm bên ngoài và mọng ngọt bên trong.'
                  )}
                </p>
              </SpotlightCard>
            </Reveal>

            <Reveal delayMs={220}>
              <SpotlightCard className="pillar-card">
                <span className="pillar-card__icon">
                  <Wine size={22} />
                </span>
                <h3 className="font-display">
                  {tr(
                    'Herzliche Gastfreundschaft',
                    'Warm, Attentive Hosting',
                    'Đón\u00A0Tiếp Chân\u00A0Thành, Chu\u00A0Đáo'
                  )}
                </h3>
                <p>
                  {tr(
                    'Vom sanften Tischlicht bis zum perfekt temperierten Glas Wein gestalten wir jeden Moment ganz nach Ihrem Tempo.',
                    'From soft ambient table light to wine poured at ideal temperature, every detail moves at your own unhurried pace.',
                    'Từ ánh đèn vàng dịu mắt trên bàn ăn đến ly rượu vang đúng nhiệt độ, từng chi tiết nhỏ đều được chăm chút theo nhịp thưởng thức thư thả của riêng bạn.'
                  )}
                </p>
              </SpotlightCard>
            </Reveal>
          </div>
        </div>
      </section>

      {/* 3. History Timeline */}
      <section className="section">
        <div className="container container--narrow">
          <SectionHeading
            eyebrow={tr('Unsere Entwicklung', 'Our Journey', 'Chặng đường phát triển')}
            titleLines={
              lang === 'de'
                ? ['Von einer kleinen\u00A0Feuerküche', 'zum vertrauten\u00A0Treffpunkt']
                : lang === 'en'
                  ? ['From an Intimate\u00A0Hearth', 'to a Cherished Dining\u00A0Table']
                  : ['Từ Gian\u00A0Bếp Nướng\u00A0Than Nhỏ', 'Đến Điểm\u00A0Hẹn Ẩm\u00A0Thực Quen\u00A0Thuộc']
            }
          />

          <div className="timeline-list">
            {timeline.map((item, idx) => (
              <Reveal key={item.year} delayMs={idx * 90} className="timeline-entry">
                <span className="timeline-entry__dot" aria-hidden="true" />
                <SpotlightCard className="timeline-card">
                  <div className="timeline-card__year font-display">
                    <AccentText>{item.year}</AccentText>
                  </div>
                  <div className="timeline-card__content">
                    <h3 className="font-display">{item.title}</h3>
                    <p>{item.desc}</p>
                  </div>
                </SpotlightCard>
              </Reveal>
            ))}
          </div>
        </div>
      </section>

      {/* 4. Culinary Team */}
      <section
        className="section theme-dark-elevated"
        style={{ borderTop: '1px solid var(--border-subtle)' }}
      >
        <div className="container">
          <SectionHeading
            eyebrow={tr('Unser Küchenteam', 'Culinary Team', 'Đội ngũ nhà hàng')}
            titleLines={
              lang === 'de'
                ? ['Unser leidenschaftliches\u00A0Team', 'hinter jedem einzelnen\u00A0Gericht']
                : lang === 'en'
                  ? ['The Dedicated\u00A0Artisans', 'Behind Every Evening\u00A0Table']
                  : ['Những Đầu\u00A0Bếp Tâm\u00A0Huyết', 'Đứng Sau Từng Món\u00A0Ngon']
            }
          />

          <div className="chefs-grid">
            {chefTeam.map((chef, idx) => (
              <Reveal key={chef.name} delayMs={idx * 90} className="chef-card-reveal">
                <TiltedCard maxTiltDeg={5.5} scaleOnHover={1.015} className="chef-card-tilt">
                  <SpotlightCard as="article" className="chef-card">
                    <ParallaxImage
                      src={chef.image}
                      alt={chef.name}
                      aspectRatio="4 / 4.4"
                      speed={0.05}
                    />
                    <div className="chef-card__body">
                      <span
                        style={{
                          fontSize: '0.75rem',
                          fontWeight: 700,
                          letterSpacing: '0.1em',
                          color: 'var(--gold-300)',
                          textTransform: 'uppercase',
                        }}
                      >
                        <ShinyText>{chef.role}</ShinyText>
                      </span>
                      <h3
                        className="font-display"
                        style={{ fontSize: '1.6rem', marginTop: '0.32rem' }}
                      >
                        {chef.name}
                      </h3>
                      <div
                        style={{
                          display: 'inline-flex',
                          alignItems: 'center',
                          gap: '0.35rem',
                          fontSize: '0.82rem',
                          fontWeight: 600,
                          color: 'var(--gold-200)',
                          marginTop: '0.38rem',
                        }}
                      >
                        <Award size={14} /> {chef.specialty}
                      </div>
                      <p
                        style={{
                          fontSize: '0.9rem',
                          color: 'var(--text-secondary)',
                          marginTop: '0.72rem',
                          lineHeight: 1.7,
                        }}
                      >
                        {chef.bio}
                      </p>
                    </div>
                  </SpotlightCard>
                </TiltedCard>
              </Reveal>
            ))}
          </div>
        </div>
      </section>

      {/* 5. Spaces */}
      <section className="section theme-cream">
        <div className="container">
          <SectionHeading
            eyebrow={tr('Räumlichkeiten & Design', 'Spaces & Interior', 'Không gian & Bài trí')}
            titleLines={
              lang === 'de'
                ? ['Warmes Holz, sanftes\u00A0Licht', '& begrünte\u00A0Gartenterrasse']
                : lang === 'en'
                  ? ['Warm Timber, Soft Golden\u00A0Light', '& Lush Garden\u00A0Greenery']
                  : [
                      'Ấm\u00A0Cúng Với Chất\u00A0Liệu Gỗ\u00A0Trầm,',
                      'Ánh Đèn\u00A0Vàng & Vườn\u00A0Cây Xanh\u00A0Mát',
                    ]
            }
            subtitle={tr(
              `Unser Haus bietet ${areas.length} unterschiedliche Sitzbereiche — vom ruhigen Tisch für zwei bis zur privaten Weinlounge.`,
              `Our restaurant offers ${areas.length} distinct seating areas — from quiet tables for two to private family and corporate salons.`,
              `Nhà hàng hiện có ${areas.length} khu vực ngồi riêng biệt, đáp ứng linh hoạt từ bàn đôi yên tĩnh đến phòng tiệc gia đình và tiếp khách riêng tư.`
            )}
          />
          <div className="about-spaces-grid">
            {spaceCards.map((sp, i) => (
              <Reveal key={sp.title} delayMs={i * 100}>
                <SpotlightCard className="about-space-card">
                  <ParallaxImage src={sp.img} alt={sp.title} aspectRatio="16 / 10.5" speed={0.05} />
                  <div className="about-space-card__body">
                    <h3 className="font-display">{sp.title}</h3>
                    <p>{sp.desc}</p>
                    <Link to="/reservation" className="about-space-card__link">
                      <span>
                        {tr('Platz in diesem Bereich wählen', 'Book a table here', 'Đặt bàn tại không gian này')}
                      </span>
                      <ArrowUpRight size={15} />
                    </Link>
                  </div>
                </SpotlightCard>
              </Reveal>
            ))}
          </div>
        </div>
      </section>

      <style>{`
        .about-hero-grid {
          display: grid;
          grid-template-columns: minmax(0, 1.14fr) minmax(0, 0.86fr);
          gap: clamp(2rem, 4.2vw, 3.75rem);
          align-items: center;
        }
        .about-heritage-strip {
          margin-top: 2rem;
          padding: 1.05rem 1.35rem;
          border-radius: var(--radius-md);
          background: rgba(36, 26, 20, 0.72);
          backdrop-filter: blur(14px);
          border: 1px solid rgba(242, 196, 120, 0.24);
          display: grid;
          grid-template-columns: repeat(3, minmax(0, 1fr));
          gap: 1.15rem;
          max-width: 640px;
        }
        .about-heritage-strip__item {
          display: flex;
          flex-direction: column;
          gap: 0.2rem;
        }
        .about-heritage-strip__item + .about-heritage-strip__item {
          padding-left: 1.15rem;
          border-left: 1px solid rgba(242, 196, 120, 0.2);
        }
        .about-heritage-strip__num {
          font-size: 1.45rem;
          line-height: 1.15;
        }
        .about-heritage-strip__label {
          font-size: 0.78rem;
          color: var(--text-secondary);
          line-height: 1.45;
        }
        .about-hero-visual {
          position: relative;
        }
        .about-hero-seal {
          position: absolute;
          top: -28px;
          right: -18px;
          z-index: 6;
        }
        .about-hero-frame {
          position: relative;
          border-radius: 26px;
          overflow: hidden;
          border: 1px solid var(--gold-border-strong);
          box-shadow: var(--shadow-luxury);
          background: #201611;
        }
        .about-hero-caption {
          position: absolute;
          left: 1rem;
          right: 1rem;
          bottom: 1rem;
          z-index: 3;
          display: inline-flex;
          align-items: center;
          gap: 0.5rem;
          padding: 0.58rem 0.95rem;
          border-radius: var(--radius-pill);
          background: rgba(23, 17, 13, 0.84);
          backdrop-filter: blur(12px);
          border: 1px solid rgba(242, 196, 120, 0.32);
          font-size: 0.78rem;
          font-weight: 500;
          color: var(--text-primary);
          width: fit-content;
          max-width: calc(100% - 2rem);
        }

        .philosophy-pillars {
          margin-top: 2.75rem;
          display: grid;
          grid-template-columns: repeat(3, minmax(0, 1fr));
          gap: 1.75rem;
          align-items: stretch;
        }
        .philosophy-pillars > * {
          display: flex;
        }
        .pillar-card {
          width: 100%;
          padding: 2rem 1.85rem;
          border-radius: var(--radius-lg);
          background: var(--bg-cream-elevated);
          border: 1px solid var(--border-cream);
          box-shadow: var(--shadow-cream);
          display: flex;
          flex-direction: column;
        }
        .pillar-card__icon {
          width: 48px;
          height: 48px;
          border-radius: 50%;
          background: rgba(179, 60, 38, 0.1);
          color: var(--wine-500);
          display: grid;
          place-items: center;
          margin-bottom: 1.2rem;
          flex-shrink: 0;
        }
        .pillar-card h3 {
          font-size: 1.42rem;
          margin-bottom: 0.65rem;
          line-height: 1.3;
        }
        .pillar-card p {
          font-size: 0.93rem;
          color: var(--text-cream-secondary);
          line-height: 1.72;
        }

        .timeline-list {
          margin-top: 2.85rem;
          border-left: 2px solid var(--gold-border-strong);
          padding-left: 2.1rem;
          display: flex;
          flex-direction: column;
          gap: 1.55rem;
        }
        .timeline-entry {
          position: relative;
        }
        .timeline-entry__dot {
          position: absolute;
          left: calc(-2.1rem - 7px);
          top: 1.85rem;
          width: 12px;
          height: 12px;
          border-radius: 50%;
          background: var(--gold-400);
          border: 2px solid var(--bg-obsidian);
          box-shadow: 0 0 0 3px rgba(227, 162, 74, 0.22), 0 0 14px var(--gold-400);
          z-index: 2;
          animation: timelineEmberPulse 3.2s ease-in-out infinite;
        }
        @keyframes timelineEmberPulse {
          0%, 100% {
            box-shadow: 0 0 0 3px rgba(227, 162, 74, 0.2), 0 0 12px rgba(227, 162, 74, 0.55);
          }
          50% {
            box-shadow: 0 0 0 6px rgba(212, 85, 59, 0.28), 0 0 20px rgba(242, 196, 120, 0.9);
          }
        }
        .timeline-card {
          padding: 1.55rem 1.85rem;
          border-radius: var(--radius-md);
          background: linear-gradient(155deg, rgba(46, 33, 25, 0.82) 0%, rgba(28, 20, 15, 0.94) 100%);
          border: 1px solid var(--gold-border);
          box-shadow: var(--shadow-card);
          display: grid;
          grid-template-columns: 100px minmax(0, 1fr);
          gap: 1.5rem;
          align-items: baseline;
          transition: transform 0.35s var(--ease-luxury), border-color 0.3s ease;
        }
        .timeline-card:hover {
          transform: translate3d(4px, -2px, 0);
          border-color: var(--gold-300);
        }
        .timeline-card__year {
          font-size: 2.05rem;
          color: var(--gold-300);
          line-height: 1.1;
        }
        .timeline-card__content h3 {
          font-size: 1.35rem;
          color: var(--text-primary);
          line-height: 1.34;
        }
        .timeline-card__content p {
          margin-top: 0.5rem;
          color: var(--text-secondary);
          font-size: 0.93rem;
          line-height: 1.72;
        }

        .chefs-grid {
          margin-top: 2.85rem;
          display: grid;
          grid-template-columns: repeat(3, minmax(0, 1fr));
          gap: 1.85rem;
          align-items: stretch;
        }
        .chef-card-reveal,
        .chef-card-tilt,
        .chef-card-tilt .hm-tilt-inner {
          height: 100%;
          display: flex;
          flex-direction: column;
          width: 100%;
        }
        .chef-card {
          height: 100%;
          width: 100%;
          display: flex;
          flex-direction: column;
          border-radius: var(--radius-lg);
          background: linear-gradient(165deg, var(--bg-obsidian-elevated) 0%, var(--bg-obsidian-card) 100%);
          border: 1px solid var(--gold-border);
          box-shadow: var(--shadow-card);
          overflow: hidden;
        }
        .chef-card__body {
          padding: 1.5rem 1.6rem 1.65rem;
          flex: 1;
          display: flex;
          flex-direction: column;
        }

        .about-spaces-grid {
          display: grid;
          grid-template-columns: repeat(3, minmax(0, 1fr));
          gap: 1.65rem;
          margin-top: 2.65rem;
          align-items: stretch;
        }
        .about-spaces-grid > * {
          display: flex;
        }
        .about-space-card {
          width: 100%;
          display: flex;
          flex-direction: column;
          border-radius: var(--radius-md);
          overflow: hidden;
          background: var(--bg-cream-elevated);
          border: 1px solid var(--border-cream);
          box-shadow: var(--shadow-cream);
        }
        .about-space-card__body {
          padding: 1.3rem 1.45rem 1.45rem;
          display: flex;
          flex-direction: column;
          flex: 1;
        }
        .about-space-card__body h3 {
          font-size: 1.3rem;
          line-height: 1.32;
          color: var(--text-cream-primary);
        }
        .about-space-card__body p {
          margin-top: 0.48rem;
          font-size: 0.9rem;
          line-height: 1.66;
          color: var(--text-cream-secondary);
          flex: 1;
        }
        .about-space-card__link {
          margin-top: 0.95rem;
          display: inline-flex;
          align-items: center;
          gap: 0.38rem;
          font-size: 0.84rem;
          font-weight: 700;
          color: var(--wine-500);
          transition: gap 0.25s ease;
        }
        .about-space-card__link:hover {
          gap: 0.58rem;
        }

        @media (max-width: 980px) {
          .about-hero-grid,
          .philosophy-pillars,
          .chefs-grid,
          .about-spaces-grid {
            grid-template-columns: 1fr;
          }
          .about-hero-seal {
            right: -6px;
            top: -20px;
            transform: scale(0.86);
          }
          .timeline-card {
            grid-template-columns: 1fr;
            gap: 0.45rem;
            padding: 1.35rem 1.4rem;
          }
        }
        @media (max-width: 640px) {
          .about-heritage-strip {
            grid-template-columns: 1fr;
            gap: 0.85rem;
          }
          .about-heritage-strip__item + .about-heritage-strip__item {
            padding-left: 0;
            border-left: none;
            padding-top: 0.85rem;
            border-top: 1px solid rgba(242, 196, 120, 0.18);
          }
          .about-hero-seal {
            display: none;
          }
        }
      `}</style>
    </div>
  );
}
