import React, { createContext, useCallback, useContext, useEffect, useMemo, useState } from 'react';
import { Globe } from 'lucide-react';

export type AppLang = 'de' | 'en' | 'vi';

const LANG_STORAGE_KEY = 'lame_lang_v1';

export const LANGUAGE_OPTIONS: Array<{ code: AppLang; short: string; label: string }> = [
  { code: 'de', short: 'DE', label: 'Deutsch' },
  { code: 'en', short: 'EN', label: 'English' },
  { code: 'vi', short: 'VI', label: 'Tiếng Việt' },
];

// Dynamic dictionary for seeded & live database content (categories, dishes, areas, notes, events, reviews, store metadata)
const DYNAMIC_TRANSLATIONS: Record<string, { de: string; en: string }> = {
  // Store tagline, address & opening hours
  'Nghệ Thuật Ẩm Thực Lửa Than & Di Sản Đương Đại': {
    de: 'Holzkohlegrill-Gastronomie & zeitgenössische Kulinarik',
    en: 'Wood-Fire Grill Gastronomy & Contemporary Culinary Heritage',
  },
  'Nhà Hàng Nướng Than Hồng & Hương Vị Bản Địa Tươi Mới Mỗi Ngày': {
    de: 'Holzkohlegrill-Restaurant & täglich frische Spezialitäten',
    en: 'Charcoal Grill Restaurant & Fresh Daily Local Flavors',
  },
  '88 Đồng Khởi, Phường Bến Nghé, Quận 1, TP. Hồ Chí Minh': {
    de: 'Đồng Khởi 88, Bezirk 1, Ho-Chi-Minh-Stadt',
    en: '88 Dong Khoi St., District 1, Ho Chi Minh City',
  },
  '88 Đồng Khởi, Quận 1, TP. Hồ Chí Minh': {
    de: 'Đồng Khởi 88, Bezirk 1, Ho-Chi-Minh-Stadt',
    en: '88 Dong Khoi St., District 1, Ho Chi Minh City',
  },
  '88 Đồng Khởi, Quận 1': {
    de: 'Đồng Khởi 88, Bezirk 1',
    en: '88 Dong Khoi St., District 1',
  },
  'Trưa 11:00 – 14:30  •  Tối 17:30 – 23:00 (Thứ Hai – Chủ Nhật)': {
    de: 'Mittag 11:00 – 14:30  •  Abend 17:30 – 23:00 (Mo – So)',
    en: 'Lunch 11:00 – 14:30  •  Dinner 17:30 – 23:00 (Mon – Sun)',
  },
  'Trưa 11:00 – 14:30  •  Tối 17:30 – 23:00': {
    de: 'Mittag 11:00 – 14:30  •  Abend 17:30 – 23:00',
    en: 'Lunch 11:00 – 14:30  •  Dinner 17:30 – 23:00',
  },

  // Categories
  'Khai Vị Đương Đại': {
    de: 'Moderne Vorspeisen',
    en: 'Contemporary Starters',
  },
  'Tuyệt Tác Lửa & Than Hồng': {
    de: 'Spezialitäten vom Holzkohlegrill',
    en: 'Open-Fire & Charcoal Grill',
  },
  'Hải Sản Bản Địa Thượng Hạng': {
    de: 'Edle Meeresfrüchte',
    en: 'Fine Coastal Seafood',
  },
  'Tráng Miệng Nghệ Thuật': {
    de: 'Feine Desserts',
    en: 'Artisanal Desserts',
  },
  'Rượu Vang & Cocktail Thủ Công': {
    de: 'Weine & Signature-Cocktails',
    en: 'Fine Wines & Craft Cocktails',
  },
  'Trái cây': {
    de: 'Frische Früchte',
    en: 'Fresh Fruits',
  },
  'Táo': {
    de: 'Äpfel',
    en: 'Apples',
  },
  'bơ': {
    de: 'Avocado',
    en: 'Avocado',
  },
  'Táo đỏ': {
    de: 'Roter Bio-Apfel',
    en: 'Crisp Red Apple',
  },

  // Dining Areas & Ambiance
  'Sảnh Chính Noir Atelier': {
    de: 'Hauptsaal Noir Atelier',
    en: 'Noir Atelier Main Dining Hall',
  },
  'Không gian trần cao với ánh đèn đồng ấm áp, nhìn thẳng ra gian bếp lửa mở đầy nghệ thuật.': {
    de: 'Hoher Speisesaal mit warmem Messinglicht und direktem Blick auf unsere offene Holzkohleküche.',
    en: 'High-ceiling dining hall bathed in warm brass lighting with a direct view of our open-fire kitchen.',
  },
  'Open-Fire Kitchen View • Ấm cúng & Sống động': {
    de: 'Blick auf die offene Feuerküche • Warm & lebendig',
    en: 'Open-Fire Kitchen View • Warm & Lively',
  },
  'Phòng Rượu Bordeaux Private VIP': {
    de: 'Bordeaux Private VIP-Weinlounge',
    en: 'Bordeaux Private VIP Wine Salon',
  },
  'Phòng tiệc riêng cách âm tuyệt đối được bao quanh bởi tủ rượu vang hơn 400 nhãn quý hiếm.': {
    de: 'Schallisolierter Privatsalon, umgeben von unserer Weinsammlung mit über 400 erlesenen Etiketten.',
    en: 'Sound-insulated private dining salon surrounded by over 400 rare wine labels.',
  },
  'Private Dining • Tuyệt đối riêng tư (6–12 khách)': {
    de: 'Private Dining • Höchste Diskretion (6–12 Gäste)',
    en: 'Private Dining • Complete Privacy (6–12 Guests)',
  },
  'Sân Vườn Thượng Uyển': {
    de: 'Königliche Gartenterrasse',
    en: 'Royal Garden Terrace',
  },
  'Khoảng sân ngoài trời thoáng đãng dưới tán cây nhiệt đới và ánh nến lung linh về đêm.': {
    de: 'Luftige Außenterrasse unter grünen Baumkronen und sanftem Kerzenschein am Abend.',
    en: 'Breezy open-air garden terrace beneath lush greenery and warm evening candlelight.',
  },
  'Al Fresco Terrace • Lãng mạn dưới ánh nến': {
    de: 'Gartenterrasse • Romantisch bei Kerzenschein',
    en: 'Al Fresco Terrace • Romantic Candlelight',
  },
  'Bên ngoài': {
    de: 'Außenbereich',
    en: 'Outdoor Terrace',
  },
  'bên trong': {
    de: 'Innenbereich',
    en: 'Indoor Dining',
  },
  'trên lầu': {
    de: 'Obergeschoss',
    en: 'Upper Lounge',
  },

  // Signature Dishes (Names & Descriptions)
  'Sò Điệp Hokkaido Áp Chảo & Bơ Nâu Nấm Truffle': {
    de: 'Gebratene Hokkaido-Jakobsmuscheln & schwarze Trüffel-Nussbutter',
    en: 'Pan-Seared Hokkaido Scallops & Black Truffle Brown Butter',
  },
  'Sò điệp Hokkaido tươi sống áp chảo vàng giòn lớp vỏ ngoài, kết hợp mousseline súp lơ trắng mịn, bơ nâu hạt dẻ và nấm Truffle đen Pháp bào tươi tại bàn.': {
    de: 'Goldbraun gebratene Hokkaido-Jakobsmuscheln auf feiner Blumenkohl-Mousseline mit Haselnuss-Braunbutter und frisch am Tisch gehobeltem französischem schwarzem Trüffel.',
    en: 'Golden pan-seared Hokkaido scallops over silky cauliflower mousseline, hazelnut brown butter, and fresh French black truffle shaved tableside.',
  },
  'Tartare Bò Wagyu Hun Khói Gỗ Nhãn & Trứng Cá Tầm': {
    de: 'Geräuchertes Wagyu-Rindertatar & Störkaviar',
    en: 'Longan-Wood Smoked Wagyu Beef Tartare & Caviar',
  },
  'Thăn nội bò Wagyu thái tay chuẩn xác, ướp dầu hành tăm, lòng đỏ trứng gà ta ngâm tương ủ 12 giờ, phủ trứng cá tầm Caviar và bánh mì Brioche nướng bơ.': {
    de: 'Handgeschnittenes Wagyu-Rinderfilet mit Schalottenöl, 12 Stunden mariniertem Eigelb, gekrönt mit edlem Störkaviar und warmem Butter-Brioche.',
    en: 'Hand-cut Wagyu tenderloin dressed in shallot oil, 12-hour cured egg yolk, topped with sturgeon caviar and toasted butter brioche.',
  },
  'Burrata Thủ Công Đà Lạt & Cà Chua Cổ Điển Nướng Than': {
    de: 'Handgemachte Burrata & über Holzkohle gegrillte Strauchtomaten',
    en: 'Artisanal Burrata & Charcoal-Roasted Heirloom Tomatoes',
  },
  'Phô mai Burrata tươi béo ngậy từ nông trại cao nguyên, cà chua heirloom nướng xém vỏ, giấm Balsamic ủ 18 năm và dầu húng quế xanh ép lạnh.': {
    de: 'Cremige frische Burrata aus dem Hochland mit über Holzkohle gerösteten Heirloom-Tomaten, 18 Jahre gereiftem Balsamico und kaltgepresstem Basilikumöl.',
    en: 'Creamy highland burrata paired with blistered heirloom tomatoes, 18-year aged balsamic vinegar, and cold-pressed sweet basil oil.',
  },
  'Thăn Ngoại Bò Wagyu A5 Miyazaki Nướng Than Binchotan': {
    de: 'Miyazaki Wagyu A5 Strip-Loin vom Binchotan-Holzkohlegrill',
    en: 'Binchotan Charcoal-Grilled A5 Miyazaki Wagyu Striploin',
  },
  '180g Wagyu A5 vân cẩm thạch hoàn hảo nướng trên than trắng Binchotan giữ trọn độ mọng ngọt, dùng kèm tỏi đen Lý Sơn nghiền và sốt rượu vang đỏ Bordeaux cô đặc 48 giờ.': {
    de: '180 g perfekt marmoriertes Miyazaki Wagyu A5, saftig über weißer Binchotan-Kohle gegrillt, serviert mit schwarzem Knoblauchpüree und 48 Stunden reduzierter Bordeaux-Rotweinsauce.',
    en: '180g finely marbled A5 Miyazaki Wagyu grilled over white Binchotan charcoal, served with black garlic purée and 48-hour Bordeaux red wine reduction.',
  },
  'Ức Vịt Pháp Ủ Khô 14 Ngày & Sốt Tiêu Rừng Tây Bắc': {
    de: '14 Tage gereifte französische Entenbrust & Bergpfeffer-Jus',
    en: '14-Day Dry-Aged French Duck Breast & Wild Mountain Pepper Jus',
  },
  'Ức vịt Rougié ủ khô giúp da giòn rụm như pha lê, thịt hồng mềm mọng, hòa quyện cùng sốt mắc khén – mận hậu cô đặc và củ cải đường nướng muối biển.': {
    de: 'Dry-Aged-Entenbrust von Rougié mit knuspriger Haut und zartrosa Fleisch, begleitet von aromatischer Bergpfeffer-Pflaumen-Reduktion und im Meersalz gebackener Roter Bete.',
    en: 'Dry-aged Rougié duck breast with crisp skin and tender rosé meat, paired with wild pepper-plum reduction and sea-salt roasted beetroot.',
  },
  'Sườn Cừu Úc Nướng Thảo Mộc & Khoai Tây Nghiền Khói Bơ': {
    de: 'Kräuter-Lammkarree vom Grill & geräuchertes Butter-Kartoffelpüree',
    en: 'Herb-Crusted Australian Lamb Rack & Smoked Butter Mash',
  },
  'Sườn cừu non ướp hương thảo tươi và tiêu Phú Quốc, nướng lửa hồng đạt độ chín Medium Rare, ăn kèm khoai tây nghiền mịn quyện bơ Pháp hun khói.': {
    de: 'Zartes Lammkarree in frischem Rosmarin und Phú-Quốc-Pfeffer mariniert, medium rare über offenem Feuer gegrillt, dazu feines Kartoffelpüree mit geräucherter französischer Butter.',
    en: 'Tender lamb rack marinated with fresh rosemary and Phu Quoc pepper, flame-grilled medium rare with silky smoked French butter mashed potatoes.',
  },
  'Tôm Hùm Xanh Nha Trang Nướng Bơ Thảo Mộc & Sốt Bisque Nghệ Tây': {
    de: 'Gegrillter Hummer mit Kräuterbutter & Safran-Bisque',
    en: 'Charcoal-Grilled Spiny Lobster with Herb Butter & Saffron Bisque',
  },
  'Tôm hùm xanh tươi sống nướng trên than hồng cùng bơ tỏi ngò tây, đặt trên nền mì tươi Tagliolini thủ công và sốt kem tôm hùm nhụy hoa nghệ tây Saffron.': {
    de: 'Frischer Hummer über glühender Kohle mit Knoblauch-Kräuterbutter gegrillt, angerichtet auf hausgemachten Tagliolini in cremiger Safran-Hummerbisque.',
    en: 'Live lobster grilled over glowing embers with garlic-parsley butter, served over handmade Tagliolini pasta and saffron lobster bisque.',
  },
  'Cá Tuyết Đen Bắc Cực Khè Lửa Sốt Miso Rượu Mirin': {
    de: 'Flambierter arktischer Schwarzer Kabeljau mit Miso-Mirin-Glasur',
    en: 'Torch-Seared Arctic Black Cod with White Miso & Mirin Glaze',
  },
  'Phi lê cá tuyết đen ướp sốt Miso trắng 36 giờ, nướng xém cạnh thơm dịu vị caramel tự nhiên, phục vụ cùng măng tây xanh và bọt thanh yên Yuzu.': {
    de: '36 Stunden in weißem Miso mariniertes Kabeljaufilet, sanft karamellisiert gegrillt, serviert mit grünem Spargel und feinem Yuzu-Schaum.',
    en: 'Black cod fillet marinated 36 hours in white miso, broiled to a delicate caramel finish with green asparagus and yuzu foam.',
  },
  'Quả Cầu Cacao Đắk Lắk 72% Tan Chảy & Kem Vani Bourbon': {
    de: 'Schmelzende 72-%-Kakaosphäre & Bourbon-Vanilleeis',
    en: 'Melting 72% Single-Origin Cacao Sphere & Bourbon Vanilla Gelato',
  },
  'Vỏ chocolate đen đơn nguồn Đắk Lắk 72% tan chảy ngay tại bàn dưới dòng sốt caramel muối biển ấm nóng, hé lộ nhân kem vani Madagascar và hạt phỉ rang giòn.': {
    de: 'Dunkle 72-%-Single-Origin-Schokoladenkugel, die am Tisch unter warmem Meersalz-Karamell schmilzt und Bourbon-Vanilleeis sowie geröstete Haselnüsse enthüllt.',
    en: '72% single-origin dark chocolate sphere melted tableside with warm sea-salt caramel, revealing Madagascar vanilla ice cream and toasted hazelnuts.',
  },
  'Mille-Feuille Lá Dứa Nướng & Kem Phô Mai Mascarpone': {
    de: 'Knuspriges Pandan-Mille-Feuille & Mascarpone-Creme',
    en: 'Toasted Pandan Mille-Feuille & Mascarpone Cream',
  },
  'Ngàn lớp bánh ngàn lớp nướng bơ giòn tan xen kẽ kem Mascarpone lá dứa thơm dịu, xoài cát Hòa Lộc chần rượu Rum và vụn vàng thực phẩm 24K.': {
    de: 'Hauchdünne, buttergebackene Blätterteigschichten mit duftender Pandan-Mascarpone-Creme, in Rum pochierter reifer Mango und 24-Karat-Blattgold.',
    en: 'Crisp butter puff pastry layered with fragrant pandan mascarpone cream, rum-poached ripe mango, and 24K edible gold flakes.',
  },
  "Cocktail L'Âme Fumée — Bourbon Ủ Khói Quế & Vỏ Cam Đốt": {
    de: "Cocktail L'Âme Fumée — Geräucherter Zimt-Bourbon & flambierte Orangenschale",
    en: "L'Âme Fumée Cocktail — Cinnamon-Smoked Bourbon & Charred Orange Peel",
  },
  'Rượu Bourbon ủ thùng sồi kết hợp Vermouth đỏ, siro quế Trà My và tinh dầu vỏ cam vàng đốt trực tiếp trong lồng kính khói gỗ táo.': {
    de: 'Im Eichenfass gereifter Bourbon mit rotem Wermut, Zimtsirup und flambierter Orangenzeste, serviert unter einer Apfelholz-Rauchglocke.',
    en: 'Oak-aged Bourbon blended with sweet vermouth, wild cinnamon syrup, and flamed orange zest under an applewood smoke cloche.',
  },
  'Rượu Vang Đỏ Château Margaux Reserve (Phục Vụ Theo Ly)': {
    de: 'Château Margaux Réserve Rotwein (offener Ausschank im Glas)',
    en: 'Château Margaux Reserve Red Wine (Served by the Glass)',
  },
  'Hương thơm phức hợp của quả lý chua đen, gỗ tuyết tùng và da thuộc mềm mại, hậu vị kéo dài — lựa chọn hoàn hảo khi kết hợp cùng bò Wagyu và vịt ủ khô.': {
    de: 'Vielschichtiges Bouquet von schwarzer Johannisbeere, Zedernholz und feinem Leder mit langem Nachhall — die ideale Begleitung zu Wagyu-Rind und Dry-Aged-Ente.',
    en: 'Complex notes of blackcurrant, cedarwood, and supple leather with a lingering finish — the ideal pairing for Wagyu beef and dry-aged duck.',
  },

  // Item Notes
  'Độ chín Medium Rare (Chuẩn Bếp trưởng)': {
    de: 'Garstufe Medium Rare (Empfehlung des Küchenchefs)',
    en: "Medium Rare (Chef's Signature)",
  },
  'Độ chín Medium': {
    de: 'Garstufe Medium',
    en: 'Medium Doneness',
  },
  'Ít cay / Giảm tiêu': {
    de: 'Mild / Wenig Pfeffer',
    en: 'Mild / Less Pepper',
  },
  'Không hành tỏi': {
    de: 'Ohne Zwiebeln & Knoblauch',
    en: 'No Onion or Garlic',
  },
  'Để riêng sốt': {
    de: 'Sauce separat servieren',
    en: 'Sauce on the Side',
  },
  'Ít đá': {
    de: 'Wenig Eis',
    en: 'Less Ice',
  },
  'Phục vụ cùng lúc với món chính': {
    de: 'Zusammen mit dem Hauptgang servieren',
    en: 'Serve Together with Main Course',
  },

  // Events
  "Đêm Tiệc Rượu Vang Bordeaux & Lửa Than (Chef's Tasting 7 Món)": {
    de: 'Bordeaux-Wein & Holzkohle-Abend (7-Gänge-Degustationsmenü)',
    en: "Bordeaux Wine & Open-Fire Evening (7-Course Chef's Tasting)",
  },
  'Trải nghiệm thực đơn Tasting Menu mùa Đông được Bếp trưởng thiết kế riêng, kết hợp cùng chuyên gia Sommelier dẫn dắt từng tầng hương vị bên ánh lửa bếp mở.': {
    de: 'Erleben Sie unser exklusives 7-Gänge-Degustationsmenü am offenen Feuer, begleitet von fünf erlesenen Grand-Cru-Weinen mit unserem Sommelier.',
    en: 'Experience our bespoke 7-course seasonal tasting menu by the open fire, paired with five Grand Cru wines guided by our head sommelier.',
  },
  'Giới hạn 24 khách / tối': {
    de: 'Limitiert auf 24 Gäste / Abend',
    en: 'Limited to 24 Guests / Evening',
  },
  'Thứ Sáu & Thứ Bảy hàng tuần • 19:00': {
    de: 'Jeden Freitag & Samstag • 19:00 Uhr',
    en: 'Every Friday & Saturday • 19:00',
  },
  'Đặt chỗ Tasting Menu': {
    de: 'Tasting-Menü reservieren',
    en: 'Reserve Tasting Menu',
  },
  'Sunset Aperitif — Ưu Đãi 15% Khai Vị & Cocktail Thủ Công': {
    de: 'Sunset Aperitif — 15 % Vorteil auf Vorspeisen & Signature-Cocktails',
    en: 'Sunset Aperitif — 15% Off Starters & Craft Cocktails',
  },
  'Thưởng thức trọn bộ sưu tập Signature Cocktails ủ khói gỗ và các món khai vị đương đại với ưu đãi giảm trực tiếp 15% mỗi chiều.': {
    de: 'Genießen Sie unsere geräucherten Signature-Cocktails und modernen Vorspeisen auf der Gartenterrasse täglich mit 15 % Preisvorteil am frühen Abend.',
    en: 'Enjoy our wood-smoked signature cocktails and contemporary starters on the garden terrace with 15% off every early evening.',
  },
  'Ưu đãi 17:00 – 19:00': {
    de: 'Vorteil 17:00 – 19:00 Uhr',
    en: '17:00 – 19:00 Offer',
  },
  'Mỗi ngày • 17:00 – 19:00': {
    de: 'Täglich • 17:00 – 19:00 Uhr',
    en: 'Daily • 17:00 – 19:00',
  },
  'Đặt bàn Hoàng hôn': {
    de: 'Tisch zum Aperitif buchen',
    en: 'Book Sunset Table',
  },
  'Private Bespoke Celebration — Tiệc Kỷ Niệm Thiết Kế Riêng': {
    de: 'Private Feierlichkeiten & exklusive VIP-Dinner',
    en: 'Private Bespoke Celebrations & VIP Dining',
  },
  'Dành cho tiệc sinh nhật, cầu hôn hoặc tiếp đón đối tác cấp cao từ 6–12 khách với quản gia phục vụ riêng suốt buổi tiệc.': {
    de: 'Für Geburtstage, Jubiläen oder Geschäftsessen von 6 bis 12 Gästen in unserer Bordeaux-Weinlounge inklusive persönlichem Service und Blumendekoration.',
    en: 'Tailored for birthdays, anniversaries, or executive dinners of 6–12 guests in our private wine salon with dedicated host service.',
  },
  'Đặc quyền Private VIP': {
    de: 'Exklusiver VIP-Salon',
    en: 'Private VIP Privilege',
  },
  'Đặt trước tối thiểu 24 giờ': {
    de: 'Reservierung mind. 24 Std. vorab',
    en: 'Advance Booking 24h Minimum',
  },
  'Liên hệ Quản gia riêng': {
    de: 'VIP-Beratung anfragen',
    en: 'Inquire Private Host',
  },

  // Reviews
  'Giám đốc Sáng tạo • Vogue Living Guest': {
    de: 'Creative Director • Stammgast',
    en: 'Creative Director • Regular Guest',
  },
  'Không gian ánh sáng chiaroscuro tuyệt mỹ. Miếng Wagyu A5 nướng than Binchotan tan ngay đầu lưỡi với hương khói gỗ nhãn tinh tế hiếm thấy tại Sài Gòn.': {
    de: 'Wunderbar warme Lichtstimmung. Das über Binchotan-Holzkohle gegrillte Wagyu A5 zergeht auf der Zunge mit einer feinen, unverwechselbaren Rauchnote.',
    en: 'Warm, inviting lighting and atmosphere. The Binchotan-grilled A5 Wagyu melts on the palate with a subtle wood-smoke aroma.',
  },
  'Thăn Ngoại Bò Wagyu A5 Miyazaki': {
    de: 'Miyazaki Wagyu A5 Strip-Loin',
    en: 'A5 Miyazaki Wagyu Striploin',
  },
  'Nhà phê bình Ẩm thực & Sommelier': {
    de: 'Gastronomiekritikerin & Sommelière',
    en: 'Food Critic & Sommelier',
  },
  'Sự kết hợp giữa nguyên liệu bản địa Việt Nam như tỏi đen Lý Sơn, mắc khén Tây Bắc với kỹ thuật Fine Dining Pháp được thực hiện ở đẳng cấp bậc thầy.': {
    de: 'Die Verbindung aus aromatischem Bergpfeffer, schwarzem Knoblauch und klassischer europäischer Grillkunst ist handwerklich auf höchstem Niveau umgesetzt.',
    en: 'The harmony between aromatic mountain spices, black garlic, and classic European wood-fire technique is executed masterfully.',
  },
  'Ức Vịt Pháp Ủ Khô 14 Ngày': {
    de: '14 Tage Dry-Aged Entenbrust',
    en: '14-Day Dry-Aged Duck Breast',
  },
  'Doanh nhân • Khách đặt Phòng VIP Bordeaux': {
    de: 'Unternehmer • Gast der Bordeaux VIP-Lounge',
    en: 'Entrepreneur • Bordeaux VIP Salon Guest',
  },
  'Dịch vụ đặt bàn trực tuyến mượt mà, khi chúng tôi đến bàn VIP đã được chuẩn bị sẵn thực đơn in tên riêng và rượu vang mở thở đúng nhiệt độ hoàn hảo.': {
    de: 'Die Online-Reservierung funktionierte reibungslos. Bei unserer Ankunft war der VIP-Tisch perfekt eingedeckt und der Rotwein exakt temperiert dekantiert.',
    en: 'Seamless online booking — when we arrived, our private table was thoughtfully prepared and the Bordeaux wine was decanted at the ideal temperature.',
  },
  'Sò Điệp Hokkaido & Nấm Truffle': {
    de: 'Hokkaido-Jakobsmuscheln & Trüffel',
    en: 'Hokkaido Scallops & Black Truffle',
  },
  'Kiến trúc sư Nội thất': {
    de: 'Innenarchitektin',
    en: 'Interior Architect',
  },
  'Màn trình diễn quả cầu Cacao Đắk Lắk 72% tan chảy tại bàn thực sự là cái kết hoàn mỹ cho buổi tối kỷ niệm ngày cưới của vợ chồng tôi.': {
    de: 'Die am Tisch schmelzende 72%-Kakao-Schokoladensphäre war der krönende Abschluss unseres Hochzeitstags.',
    en: 'The tableside melting 72% cacao chocolate sphere was the perfect finale to our wedding anniversary dinner.',
  },
  'Quả Cầu Cacao Đắk Lắk 72%': {
    de: '72% Kakao-Schokoladensphäre',
    en: '72% Cacao Chocolate Sphere',
  },

  // Slot labels, dietary tags & table names
  'Ca trưa': { de: 'Mittag', en: 'Lunch' },
  'Ca tối': { de: 'Abend', en: 'Dinner' },
  'Buổi trưa': { de: 'Mittag', en: 'Lunch' },
  'Buổi tối': { de: 'Abend', en: 'Dinner' },
  'Trưa': { de: 'Mittag', en: 'Lunch' },
  'Tối': { de: 'Abend', en: 'Dinner' },
  'Hoàng hôn': { de: 'Aperitif', en: 'Sunset' },
  'Buổi chiều': { de: 'Nachmittag', en: 'Afternoon' },
  'Tối muộn': { de: 'Spätabend', en: 'Late Dinner' },
  'Bản địa': { de: 'Regional', en: 'Local Origin' },
  'Di sản Việt': { de: 'Vietnamesisches Erbe', en: 'Vietnamese Heritage' },
  'Hải sản': { de: 'Meeresfrüchte', en: 'Seafood' },
  'Hữu cơ': { de: 'Bio-Qualität', en: 'Organic' },
  'Khói gỗ': { de: 'Holzrauch', en: 'Wood-Smoked' },
  'Khói lạnh': { de: 'Kaltgeräuchert', en: 'Cold-Smoked' },
  'Lửa than': { de: 'Holzkohlegrill', en: 'Charcoal-Grilled' },
  'Thanh vị': { de: 'Fein & leicht', en: 'Light & Delicate' },
  'Trình diễn tại bàn': { de: 'Am Tisch serviert', en: 'Tableside Finale' },
  'Chef Choice': { de: 'Empfehlung des Küchenchefs', en: "Chef's Choice" },
  'Sommelier Pick': { de: 'Sommelier-Empfehlung', en: "Sommelier's Pick" },
  'Vegetarian': { de: 'Vegetarisch', en: 'Vegetarian' },
  '24K Gold': { de: '24-Karat-Blattgold', en: '24K Edible Gold' },
  'Bàn Noir N-01': { de: 'Tisch Noir N-01', en: 'Table Noir N-01' },
  'Bàn Noir N-02': { de: 'Tisch Noir N-02', en: 'Table Noir N-02' },
  'Bàn Noir N-03': { de: 'Tisch Noir N-03', en: 'Table Noir N-03' },
  'Phòng VIP Bordeaux 01': { de: 'VIP-Salon Bordeaux 01', en: 'VIP Salon Bordeaux 01' },
  'Phòng VIP Bordeaux 02': { de: 'VIP-Salon Bordeaux 02', en: 'VIP Salon Bordeaux 02' },
  'Bàn Thượng Uyển G-01': { de: 'Gartentisch G-01', en: 'Garden Table G-01' },
  'Bàn Thượng Uyển G-02': { de: 'Gartentisch G-02', en: 'Garden Table G-02' },
  'Bàn Thượng Uyển G-03': { de: 'Gartentisch G-03', en: 'Garden Table G-03' },
};

interface LanguageContextValue {
  lang: AppLang;
  setLang: (next: AppLang) => void;
  tr: (de: string, en: string, vi: string) => string;
  td: (raw?: string | null) => string;
  dateLocale: string;
}

const LanguageContext = createContext<LanguageContextValue>({
  lang: 'de',
  setLang: () => {},
  tr: (de) => de,
  td: (raw) => raw || '',
  dateLocale: 'de-DE',
});

export function LanguageProvider({ children }: { children: React.ReactNode }) {
  const [lang, setLangState] = useState<AppLang>(() => {
    try {
      const saved = localStorage.getItem(LANG_STORAGE_KEY);
      if (saved === 'de' || saved === 'en' || saved === 'vi') return saved;
    } catch {
      // ignore
    }
    return 'de';
  });

  const setLang = useCallback((next: AppLang) => {
    setLangState(next);
    try {
      localStorage.setItem(LANG_STORAGE_KEY, next);
    } catch {
      // ignore
    }
  }, []);

  useEffect(() => {
    document.documentElement.lang = lang;
    if (lang === 'de') {
      document.title = "L'Âme & Lửa — Holzkohlegrill & zeitgenössische Kulinarik";
    } else if (lang === 'en') {
      document.title = "L'Âme & Lửa — Wood-Fire Grill & Contemporary Dining";
    } else {
      document.title = "L'Âme & Lửa — Nhà Hàng Nướng Than Hồng & Ẩm Thực Đương Đại";
    }
  }, [lang]);

  const tr = useCallback(
    (de: string, en: string, vi: string) => {
      if (lang === 'de') return de;
      if (lang === 'en') return en;
      return vi;
    },
    [lang]
  );

  const td = useCallback(
    (raw?: string | null) => {
      if (!raw) return '';
      if (lang === 'vi') return raw;
      const translateOne = (segment: string): string => {
        const trimmed = segment.trim();
        const hit = DYNAMIC_TRANSLATIONS[trimmed];
        if (hit) return lang === 'de' ? hit.de : hit.en;
        if (/^Bàn\s+/i.test(trimmed)) {
          return trimmed.replace(/^Bàn\s+/i, lang === 'de' ? 'Tisch ' : 'Table ');
        }
        if (/^Phòng\s+VIP\s+/i.test(trimmed)) {
          return trimmed.replace(/^Phòng\s+VIP\s+/i, lang === 'de' ? 'VIP-Salon ' : 'VIP Salon ');
        }
        return trimmed;
      };
      const clean = raw.trim();
      if (!DYNAMIC_TRANSLATIONS[clean] && clean.includes('›')) {
        return clean
          .split(/\s*›\s*/)
          .map(translateOne)
          .join(' › ');
      }
      return translateOne(clean);
    },
    [lang]
  );

  const dateLocale = useMemo(() => {
    if (lang === 'de') return 'de-DE';
    if (lang === 'en') return 'en-GB';
    return 'vi-VN';
  }, [lang]);

  const value = useMemo(
    () => ({ lang, setLang, tr, td, dateLocale }),
    [lang, setLang, tr, td, dateLocale]
  );

  return <LanguageContext.Provider value={value}>{children}</LanguageContext.Provider>;
}

export function useLanguage() {
  return useContext(LanguageContext);
}

export function LanguageSwitcher({ compact = false }: { compact?: boolean }) {
  const { lang, setLang, tr } = useLanguage();

  return (
    <div
      className="lang-switcher"
      role="group"
      aria-label={tr('Sprache wählen', 'Select language', 'Chọn ngôn ngữ')}
      style={{
        display: 'inline-flex',
        alignItems: 'center',
        gap: '2px',
        padding: '3px',
        borderRadius: '999px',
        background: 'rgba(255, 248, 238, 0.06)',
        border: '1px solid rgba(242, 196, 120, 0.24)',
        flexShrink: 0,
      }}
    >
      {!compact && (
        <span
          aria-hidden="true"
          style={{
            display: 'inline-grid',
            placeItems: 'center',
            paddingLeft: '6px',
            paddingRight: '3px',
            color: 'var(--gold-300)',
          }}
        >
          <Globe size={13} />
        </span>
      )}
      {LANGUAGE_OPTIONS.map((opt) => {
        const active = lang === opt.code;
        return (
          <button
            key={opt.code}
            type="button"
            onClick={() => setLang(opt.code)}
            title={opt.label}
            aria-pressed={active}
            style={{
              padding: compact ? '0.26rem 0.5rem' : '0.3rem 0.56rem',
              borderRadius: '999px',
              fontSize: '0.73rem',
              fontWeight: active ? 700 : 600,
              letterSpacing: '0.04em',
              background: active
                ? 'linear-gradient(135deg, var(--gold-200), var(--gold-400))'
                : 'transparent',
              color: active ? '#1c120c' : 'var(--text-secondary)',
              transition: 'all 0.2s ease',
              lineHeight: 1,
            }}
          >
            {opt.short}
          </button>
        );
      })}
    </div>
  );
}
