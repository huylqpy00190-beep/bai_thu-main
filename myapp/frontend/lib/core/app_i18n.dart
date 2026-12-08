import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'design_tokens.dart';

enum AppLang { de, en, vi }

class AppI18n extends ValueNotifier<AppLang> {
  // Starts at vi before init() so isolated unit tests that don't call main() keep passing,
  // while main() initializes live app to AppLang.de (Deutsch) by default.
  AppI18n._() : super(AppLang.vi);

  static final AppI18n instance = AppI18n._();
  static const String _storageKey = 'app_lang';

  Future<void> init({AppLang defaultLang = AppLang.de}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = (prefs.getString(_storageKey) ?? '').trim().toLowerCase();
      if (saved == 'de') {
        value = AppLang.de;
      } else if (saved == 'en') {
        value = AppLang.en;
      } else if (saved == 'vi') {
        value = AppLang.vi;
      } else {
        value = defaultLang;
      }
    } catch (_) {
      value = defaultLang;
    }
  }

  Future<void> setLang(AppLang next) async {
    if (value != next) {
      value = next;
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_storageKey, next.name);
    } catch (_) {}
  }

  String tr(String de, String en, String vi) {
    switch (value) {
      case AppLang.de:
        return de;
      case AppLang.en:
        return en;
      case AppLang.vi:
        return vi;
    }
  }

  String td(Object? raw) {
    final s = '${raw ?? ''}'.trim();
    if (s.isEmpty || value == AppLang.vi) return s;
    final hit = _viDict[s];
    if (hit != null) {
      return value == AppLang.de ? hit.$1 : hit.$2;
    }
    if (s.startsWith('Bàn Thượng Uyển ')) {
      final code = s.substring('Bàn Thượng Uyển '.length);
      return value == AppLang.de ? 'Gartentisch $code' : 'Garden Table $code';
    }
    if (s.startsWith('Phòng VIP Bordeaux ')) {
      final code = s.substring('Phòng VIP Bordeaux '.length);
      return value == AppLang.de
          ? 'VIP-Salon Bordeaux $code'
          : 'VIP Salon Bordeaux $code';
    }
    if (s.startsWith('Bàn Noir Atelier ')) {
      final code = s.substring('Bàn Noir Atelier '.length);
      return value == AppLang.de ? 'Atelier-Tisch $code' : 'Atelier Table $code';
    }
    if (s.startsWith('Bàn ')) {
      final code = s.substring('Bàn '.length);
      return value == AppLang.de ? 'Tisch $code' : 'Table $code';
    }
    return s;
  }

  static const Map<String, (String, String)> _viDict =
      <String, (String, String)>{
    // Navigation groups & menu titles (menu.dart & app_shell.dart)
    'Điều hành': ('Übersicht', 'Executive'),
    'Báo cáo & Điều hành': ('Berichte & Steuerung', 'Reports & Operations'),
    'Tổng quan kinh doanh': ('Geschäftsübersicht', 'Business Overview'),
    'Tổng quan': ('Übersicht', 'Overview'),
    'Nghiệp vụ POS': ('Kasse & Service (POS)', 'POS Operations'),
    'Màn hình bán POS': ('Kassenbildschirm (POS)', 'POS Sales Terminal'),
    'Bán hàng POS': ('Kasse (POS)', 'POS Terminal'),
    'Bán POS': ('Kasse', 'POS'),
    'Quản lý đặt bàn': ('Tischreservierungen', 'Reservations'),
    'Quản lý Đặt bàn': ('Reservierungen', 'Reservations'),
    'Lịch đặt bàn': ('Reservierungen', 'Reservations'),
    'Quản lý bàn': ('Tischverwaltung', 'Dining Tables'),
    'Bàn ăn': ('Tische', 'Tables'),
    'Khu vực': ('Bereiche', 'Dining Areas'),
    'Đơn bán': ('Bestellungen', 'Sales Orders'),
    'Lịch sử thanh toán': ('Zahlungsverlauf', 'Payment History'),
    'Quản lý Danh mục': ('Katalog & Speisekarte', 'Catalog Management'),
    'Mặt hàng': ('Speisen & Artikel', 'Menu Items'),
    'Nhóm hàng': ('Kategorien', 'Categories'),
    'Loại thuế': ('Steuersätze', 'Tax Rates'),
    'Gia vị': ('Extras & Gewürze', 'Spices & Add-ons'),
    'Ghi chú món ăn': ('Zubereitungsnotizen', 'Preparation Notes'),
    'Giờ vàng': ('Happy Hour', 'Happy Hour'),
    'Khách hàng': ('Kunden', 'Customers'),
    'Mã giảm giá': ('Gutscheine', 'Promo Codes'),
    'Ưu đãi & Sự kiện': ('Angebote & Events', 'Events & Offers'),
    'Đánh giá khách hàng': ('Gästebewertungen', 'Guest Reviews'),
    'Hộp thư liên hệ': ('Kontaktanfragen', 'Contact Inbox'),
    'Nhân sự & Phân quyền': ('Personal & Rechte', 'Staff & Access'),
    'Nhân viên': ('Mitarbeiter', 'Employees'),
    'Phân quyền (vai trò)': ('Rollen & Berechtigungen', 'Roles & Permissions'),
    'Hệ thống': ('System', 'System'),
    'Hệ thống quản trị': ('Systemverwaltung', 'Administration'),
    'Không gian làm việc': ('Arbeitsbereich', 'Workspace'),
    'Tổng kết theo khoảng': ('Zeitraum-Bericht', 'Date Range Report'),
    'Tổng kết tháng': ('Monatsbericht', 'Monthly Summary'),
    'Hình thức thanh toán': ('Zahlungsarten', 'Payment Methods'),
    'Lý do xóa/trả': ('Storno- & Rückgabegründe', 'Void & Return Reasons'),
    'Thiết bị': ('Geräte', 'Devices'),
    'Cấu hình cửa hàng': ('Restauranteinstellungen', 'Store Settings'),
    'Sao lưu / khôi phục': ('Backup & Wiederherstellung', 'Backup & Restore'),
    'Quản trị & Bán hàng': ('Verwaltung & Kasse', 'Admin & POS'),

    // Roles
    'Quản trị viên': ('Administrator', 'Administrator'),
    'Quản lý cửa hàng': ('Restaurantleiter', 'Store Manager'),
    'Thu ngân / POS': ('Kasse / Service', 'Cashier / POS'),

    // Table columns (menu.dart)
    'ID': ('ID', 'ID'),
    'Tên bàn': ('Tischname', 'Table Name'),
    'Số ghế': ('Plätze', 'Seats'),
    'Trạng thái': ('Status', 'Status'),
    'Tên khu vực': ('Bereichsname', 'Area Name'),
    'Mô tả': ('Beschreibung', 'Description'),
    'Mã đơn': ('Bestell-Nr.', 'Order Code'),
    'Tổng': ('Summe', 'Total'),
    'Thời gian': ('Zeitpunkt', 'Time'),
    'Đơn': ('Bestellung', 'Order'),
    'Hình thức': ('Zahlungsart', 'Method'),
    'Số tiền': ('Betrag', 'Amount'),
    'Tên món': ('Gerichtsname', 'Item Name'),
    'Mã món': ('Artikelcode', 'Item Code'),
    'Hình ảnh': ('Bild', 'Image'),
    'Nhóm món': ('Kategorie', 'Category'),
    'Giá bán': ('Verkaufspreis (€)', 'Price (€)'),
    'Giá vốn': ('Einkaufspreis (€)', 'Cost (€)'),
    'Tồn kho': ('Bestand', 'Stock'),
    'Ngưỡng báo hết': ('Meldebestand', 'Low-Stock Alert'),
    'Mở bán': ('Verkaufsstatus', 'Available'),
    'Món nổi bật': ('Empfehlung', 'Featured'),
    'Nhãn ẩm thực': ('Tags', 'Dietary Tags'),
    'Tên nhóm': ('Kategoriename', 'Category Name'),
    'Phân loại': ('Art', 'Food/Drink'),
    'Nhóm cha': ('Überkategorie', 'Parent Category'),
    'Mức thuế': ('Steuersatz', 'Tax Rate'),
    'Tên mức thuế': ('Steuername', 'Tax Name'),
    'Thuế suất (%)': ('Steuersatz (%)', 'Tax (%)'),
    'Tên': ('Name', 'Name'),
    'Phụ thu': ('Aufpreis (€)', 'Extra Price (€)'),
    'Nội dung ghi chú': ('Notizinhalt', 'Note Content'),
    'Áp dụng cho': ('Gilt für', 'Applies To'),
    'Nhóm hàng riêng': ('Spezifische Kategorie', 'Specific Category'),
    'Tên chương trình': ('Aktionsname', 'Campaign Name'),
    'Giờ bắt đầu': ('Startzeit', 'Start Time'),
    'Giờ kết thúc': ('Endzeit', 'End Time'),
    'Ngày áp dụng': ('Wochentage', 'Weekdays'),
    'Mức giảm (%)': ('Rabatt (%)', 'Discount (%)'),
    'Họ tên': ('Name', 'Full Name'),
    'Số điện thoại': ('Telefon', 'Phone'),
    'Email': ('E-Mail', 'Email'),
    'Mã ưu đãi': ('Gutscheincode', 'Promo Code'),
    'Kiểu giảm giá': ('Rabattart', 'Discount Type'),
    'Mức giảm': ('Rabattwert', 'Discount Value'),
    'Đơn tối thiểu': ('Mindestbestellwert (€)', 'Min. Order (€)'),
    'Ngày bắt đầu': ('Startdatum', 'Start Date'),
    'Ngày hết hạn': ('Ablaufdatum', 'End Date'),
    'Giới hạn lượt': ('Max. Nutzungen', 'Max Uses'),
    'Đã dùng': ('Genutzt', 'Used'),
    'Tiêu đề sự kiện': ('Titel', 'Event Title'),
    'Nhãn nổi bật': ('Abzeichen', 'Badge'),
    'Hiển thị': ('Sichtbar', 'Visible'),
    'Tên thực khách': ('Gastname', 'Guest Name'),
    'Danh xưng': ('Titel / Rolle', 'Guest Title'),
    'Số sao': ('Sterne', 'Rating'),
    'Món yêu thích': ('Lieblingsgericht', 'Favorite Dish'),
    'Nội dung đánh giá': ('Bewertung', 'Review Content'),
    'Duyệt hiển thị': ('Freigegeben', 'Approved'),
    'Chủ đề': ('Betreff', 'Subject'),
    'Nội dung': ('Nachricht', 'Message'),
    'Ghi chú xử lý': ('Interne Notiz', 'Admin Note'),
    'Ngày': ('Datum', 'Date'),
    'Số đơn': ('Bestellungen', 'Orders'),
    'Doanh thu': ('Umsatz (€)', 'Revenue (€)'),
    'Tháng': ('Monat', 'Month'),
    'Tên hình thức': ('Zahlungsart', 'Method Name'),
    'Lý do': ('Grund', 'Reason'),
    'Tên thiết bị': ('Gerätename', 'Device Name'),
    'Loại thiết bị': ('Gerätetyp', 'Device Type'),
    'Địa chỉ IP': ('IP-Adresse', 'IP Address'),

    // Common CRUD & Status Chips
    'Đang bán': ('Im Verkauf', 'On Sale'),
    'Ngưng bán': ('Pausiert', 'Paused'),
    'Hoạt động': ('Aktiv', 'Active'),
    'Tạm ngưng': ('Inaktiv', 'Inactive'),
    'Nổi bật': ('Empfohlen', 'Featured'),
    'Bàn trống': ('Frei', 'Available'),
    'Đã giữ bàn': ('Reserviert', 'Reserved'),
    'Đang có khách': ('Besetzt', 'Occupied'),
    'Có khách': ('Besetzt', 'Occupied'),
    'Đã thu tiền': ('Bezahlt', 'Paid'),
    'Đang phục vụ': ('Offen', 'Open'),
    'Đã hủy': ('Storniert', 'Cancelled'),
    'Đồ ăn': ('Speisen', 'Food'),
    'Đồ uống': ('Getränke', 'Drink'),
    'Món ăn & Đồ uống': ('Alle Speisen & Getränke', 'Food & Drinks'),
    'Làm mới': ('Aktualisieren', 'Refresh'),
    'Thêm mới': ('Neu anlegen', 'Add New'),
    'Lưu thay đổi': ('Speichern', 'Save Changes'),
    'Hủy': ('Abbrechen', 'Cancel'),
    'Đóng': ('Schließen', 'Close'),
    'Xóa': ('Löschen', 'Delete'),
    'Sửa': ('Bearbeiten', 'Edit'),
    'Thao tác': ('Aktionen', 'Actions'),

    // Dynamic DB Categories, Areas, Dishes & Notes
    'Khai Vị Đương Đại': ('Moderne Vorspeisen', 'Contemporary Starters'),
    'Tuyệt Tác Lửa & Than Hồng': (
      'Spezialitäten vom Holzkohlegrill',
      'Open-Fire & Charcoal Grill'
    ),
    'Hải Sản Bản Địa Thượng Hạng': (
      'Edle Meeresfrüchte',
      'Fine Coastal Seafood'
    ),
    'Tráng Miệng Nghệ Thuật': ('Feine Desserts', 'Artisanal Desserts'),
    'Rượu Vang & Cocktail Thủ Công': (
      'Weine & Signature-Cocktails',
      'Fine Wines & Craft Cocktails'
    ),
    'Trái cây': ('Frische Früchte', 'Fresh Fruits'),
    'Táo': ('Äpfel', 'Apples'),
    'bơ': ('Avocado', 'Avocado'),
    'Táo đỏ': ('Roter Bio-Apfel', 'Crisp Red Apple'),
    'Sảnh Chính Noir Atelier': (
      'Hauptsaal Noir Atelier',
      'Noir Atelier Main Hall'
    ),
    'Phòng Rượu Bordeaux Private VIP': (
      'Bordeaux Private VIP-Weinlounge',
      'Bordeaux Private VIP Salon'
    ),
    'Sân Vườn Thượng Uyển': (
      'Königliche Gartenterrasse',
      'Royal Garden Terrace'
    ),
    'Bên ngoài': ('Außenbereich', 'Outdoor Terrace'),
    'bên trong': ('Innenbereich', 'Indoor Dining'),
    'trên lầu': ('Obergeschoss', 'Upper Lounge'),
    'Sò Điệp Hokkaido Áp Chảo & Bơ Nâu Nấm Truffle': (
      'Gebratene Hokkaido-Jakobsmuscheln & Trüffel-Nussbutter',
      'Pan-Seared Hokkaido Scallops & Black Truffle Butter'
    ),
    'Tartare Bò Wagyu Hun Khói Gỗ Nhãn & Trứng Cá Tầm': (
      'Geräuchertes Wagyu-Rindertatar & Störkaviar',
      'Smoked Wagyu Beef Tartare & Caviar'
    ),
    'Burrata Thủ Công Đà Lạt & Cà Chua Cổ Điển Nướng Than': (
      'Handgemachte Burrata & Gegrillte Strauchtomaten',
      'Artisanal Burrata & Charcoal-Roasted Tomatoes'
    ),
    'Thăn Ngoại Bò Wagyu A5 Miyazaki Nướng Than Binchotan': (
      'Miyazaki Wagyu A5 Strip-Loin vom Binchotan-Grill',
      'Binchotan Charcoal-Grilled A5 Miyazaki Wagyu'
    ),
    'Ức Vịt Pháp Ủ Khô 14 Ngày & Sốt Tiêu Rừng Tây Bắc': (
      '14 Tage Dry-Aged Entenbrust & Bergpfeffer-Jus',
      '14-Day Dry-Aged French Duck Breast'
    ),
    'Sườn Cừu Úc Nướng Thảo Mộc & Khoai Tây Nghiền Khói Bơ': (
      'Kräuter-Lammkarree vom Grill & Geräuchertes Kartoffelpüree',
      'Herb-Crusted Lamb Rack & Smoked Butter Mash'
    ),
    'Tôm Hùm Xanh Nha Trang Nướng Bơ Thảo Mộc & Sốt Bisque Nghệ Tây': (
      'Gegrillter Hummer mit Kräuterbutter & Safran-Bisque',
      'Charcoal-Grilled Lobster & Saffron Bisque'
    ),
    'Cá Tuyết Đen Bắc Cực Khè Lửa Sốt Miso Rượu Mirin': (
      'Flambierter Schwarzer Kabeljau mit Miso-Mirin-Glasur',
      'Torch-Seared Black Cod with White Miso Glaze'
    ),
    'Quả Cầu Cacao Đắk Lắk 72% Tan Chảy & Kem Vani Bourbon': (
      'Schmelzende 72% Kakao-Schokoladensphäre & Vanilleeis',
      'Melting 72% Cacao Chocolate Sphere & Vanilla Gelato'
    ),
    'Mille-Feuille Lá Dứa Nướng & Kem Phô Mai Mascarpone': (
      'Knuspriges Pandan-Mille-Feuille & Mascarpone-Creme',
      'Toasted Pandan Mille-Feuille & Mascarpone'
    ),
    "Cocktail L'Âme Fumée — Bourbon Ủ Khói Quế & Vỏ Cam Đốt": (
      "Cocktail L'Âme Fumée — Geräucherter Zimt-Bourbon",
      "L'Âme Fumée Cocktail — Cinnamon-Smoked Bourbon"
    ),
    'Rượu Vang Đỏ Château Margaux Reserve (Phục Vụ Theo Ly)': (
      'Château Margaux Reserve Rotwein (im Glas)',
      'Château Margaux Reserve Red Wine (by the Glass)'
    ),
    'Độ chín Medium Rare (Chuẩn Bếp trưởng)': (
      'Garstufe Medium Rare (Empfehlung)',
      "Medium Rare (Chef's Signature)"
    ),
    'Độ chín Medium': ('Garstufe Medium', 'Medium Doneness'),
    'Ít cay / Giảm tiêu': ('Mild / Wenig Pfeffer', 'Mild / Less Pepper'),
    'Không hành tỏi': ('Ohne Zwiebeln & Knoblauch', 'No Onion or Garlic'),
    'Để riêng sốt': ('Sauce separat', 'Sauce on the Side'),
    'Ít đá': ('Wenig Eis', 'Less Ice'),
    'Phục vụ cùng lúc với món chính': (
      'Zusammen mit Hauptgang servieren',
      'Serve with Main Course'
    ),
    // Seeded Area & Dish Descriptions
    'Không gian trần cao với ánh đèn đồng ấm áp, nhìn thẳng ra gian bếp lửa mở đầy nghệ thuật.': (
      'Hoher Speisesaal mit warmem Messinglicht und direktem Blick auf unsere offene Holzkohleküche.',
      'High-ceiling dining hall bathed in warm brass lighting with a direct view of our open-fire kitchen.'
    ),
    'Phòng tiệc riêng cách âm tuyệt đối được bao quanh bởi tủ rượu vang hơn 400 nhãn quý hiếm.': (
      'Schallisolierter Privatsalon, umgeben von unserer Weinsammlung mit über 400 erlesenen Etiketten.',
      'Sound-insulated private dining salon surrounded by over 400 rare wine labels.'
    ),
    'Khoảng sân ngoài trời thoáng đãng dưới tán cây nhiệt đới và ánh nến lung linh về đêm.': (
      'Luftige Außenterrasse unter grünen Baumkronen und sanftem Kerzenschein am Abend.',
      'Breezy open-air garden terrace beneath lush greenery and warm evening candlelight.'
    ),
    'Sò điệp Hokkaido tươi sống áp chảo vàng giòn lớp vỏ ngoài, kết hợp mousseline súp lơ trắng mịn, bơ nâu hạt dẻ và nấm Truffle đen Pháp bào tươi tại bàn.': (
      'Goldbraun gebratene Hokkaido-Jakobsmuscheln auf feiner Blumenkohl-Mousseline mit Haselnuss-Braunbutter und frisch am Tisch gehobeltem schwarzem Trüffel.',
      'Golden pan-seared Hokkaido scallops over silky cauliflower mousseline, hazelnut brown butter, and fresh French black truffle shaved tableside.'
    ),
    'Thăn nội bò Wagyu thái tay chuẩn xác, ướp dầu hành tăm, lòng đỏ trứng gà ta ngâm tương ủ 12 giờ, phủ trứng cá tầm Caviar và bánh mì Brioche nướng bơ.': (
      'Handgeschnittenes Wagyu-Rinderfilet mit Schalottenöl, 12 Stunden mariniertem Eigelb, gekrönt mit edlem Störkaviar und warmem Butter-Brioche.',
      'Hand-cut Wagyu tenderloin dressed in shallot oil, 12-hour cured egg yolk, topped with sturgeon caviar and toasted butter brioche.'
    ),
    'Phô mai Burrata tươi béo ngậy từ nông trại cao nguyên, cà chua heirloom nướng xém vỏ, giấm Balsamic ủ 18 năm và dầu húng quế xanh ép lạnh.': (
      'Cremige frische Burrata aus dem Hochland mit über Holzkohle gerösteten Heirloom-Tomaten, 18 Jahre gereiftem Balsamico und kaltgepresstem Basilikumöl.',
      'Creamy highland burrata paired with blistered heirloom tomatoes, 18-year aged balsamic vinegar, and cold-pressed sweet basil oil.'
    ),
    '180g Wagyu A5 vân cẩm thạch hoàn hảo nướng trên than trắng Binchotan giữ trọn độ mọng ngọt, dùng kèm tỏi đen Lý Sơn nghiền và sốt rượu vang đỏ Bordeaux cô đặc 48 giờ.': (
      '180 g perfekt marmoriertes Miyazaki Wagyu A5, saftig über weißer Binchotan-Kohle gegrillt, mit schwarzem Knoblauchpüree und Bordeaux-Rotweinsauce.',
      '180g finely marbled A5 Miyazaki Wagyu grilled over white Binchotan charcoal, served with black garlic purée and 48-hour Bordeaux red wine reduction.'
    ),
    'Ức vịt Rougié ủ khô giúp da giòn rụm như pha lê, thịt hồng mềm mọng, hòa quyện cùng sốt mắc khén – mận hậu cô đặc và củ cải đường nướng muối biển.': (
      'Dry-Aged Rougié-Entenbrust mit knuspriger Haut und zartrosa Fleisch, begleitet von Bergpfeffer-Pflaumen-Reduktion und im Meersalz gebackener Roter Bete.',
      'Dry-aged Rougié duck breast with crisp skin and tender rosé meat, paired with wild pepper-plum reduction and sea-salt roasted beetroot.'
    ),
    'Sườn cừu non ướp hương thảo tươi và tiêu Phú Quốc, nướng lửa hồng đạt độ chín Medium Rare, ăn kèm khoai tây nghiền mịn quyện bơ Pháp hun khói.': (
      'Zartes Lammkarree in Rosmarin und Phú-Quốc-Pfeffer mariniert, Medium Rare über offenem Feuer gegrillt, dazu Kartoffelpüree mit geräucherter Butter.',
      'Tender lamb rack marinated with fresh rosemary and Phu Quoc pepper, flame-grilled medium rare with silky smoked French butter mashed potatoes.'
    ),
    'Tôm hùm xanh tươi sống nướng trên than hồng cùng bơ tỏi ngò tây, đặt trên nền mì tươi Tagliolini thủ công và sốt kem tôm hùm nhụy hoa nghệ tây Saffron.': (
      'Frischer Hummer über glühender Kohle mit Knoblauch-Kräuterbutter gegrillt, angerichtet auf hausgemachten Tagliolini in cremiger Safran-Hummerbisque.',
      'Live lobster grilled over glowing embers with garlic-parsley butter, served over handmade Tagliolini pasta and saffron lobster bisque.'
    ),
    'Phi lê cá tuyết đen ướp sốt Miso trắng 36 giờ, nướng xém cạnh thơm dịu vị caramel tự nhiên, phục vụ cùng măng tây xanh và bọt thanh yên Yuzu.': (
      '36 Stunden in weißem Miso mariniertes Kabeljaufilet, sanft karamellisiert gegrillt, serviert mit grünem Spargel und feinem Yuzu-Schaum.',
      'Black cod fillet marinated 36 hours in white miso, broiled to a delicate caramel finish with green asparagus and yuzu foam.'
    ),
    'Vỏ chocolate đen đơn nguồn Đắk Lắk 72% tan chảy ngay tại bàn dưới dòng sốt caramel muối biển ấm nóng, hé lộ nhân kem vani Madagascar và hạt phỉ rang giòn.': (
      'Dunkle 72% Single-Origin-Schokoladenkugel, die am Tisch unter warmem Meersalz-Karamell schmilzt und Bourbon-Vanilleeis sowie geröstete Haselnüsse enthüllt.',
      '72% single-origin dark chocolate sphere melted tableside with warm sea-salt caramel, revealing Madagascar vanilla ice cream and toasted hazelnuts.'
    ),
    'Ngàn lớp bánh ngàn lớp nướng bơ giòn tan xen kẽ kem Mascarpone lá dứa thơm dịu, xoài cát Hòa Lộc chần rượu Rum và vụn vàng thực phẩm 24K.': (
      'Hauchdünne, buttergebackene Blätterteigschichten mit duftender Pandan-Mascarpone-Creme, in Rum pochierter reifer Mango und 24-Karat-Blattgold.',
      'Crisp butter puff pastry layered with fragrant pandan mascarpone cream, rum-poached ripe mango, and 24K edible gold flakes.'
    ),
    'Rượu Bourbon ủ thùng sồi kết hợp Vermouth đỏ, siro quế Trà My và tinh dầu vỏ cam vàng đốt trực tiếp trong lồng kính khói gỗ táo.': (
      'Im Eichenfass gereifter Bourbon mit rotem Wermut, Zimtsirup und flambierter Orangenzeste, serviert unter einer Apfelholz-Rauchglocke.',
      'Oak-aged Bourbon blended with sweet vermouth, wild cinnamon syrup, and flamed orange zest under an applewood smoke cloche.'
    ),
    'Hương thơm phức hợp của quả lý chua đen, gỗ tuyết tùng và da thuộc mềm mại, hậu vị kéo dài — lựa chọn hoàn hảo khi kết hợp cùng bò Wagyu và vịt ủ khô.': (
      'Vielschichtiges Bouquet von schwarzer Johannisbeere, Zedernholz und feinem Leder mit langem Nachhall — ideal zu Wagyu-Rind und Dry-Aged-Ente.',
      'Complex notes of blackcurrant, cedarwood, and supple leather with a lingering finish — the ideal pairing for Wagyu beef and dry-aged duck.'
    ),
  };
}

String tr(String de, String en, String vi) => AppI18n.instance.tr(de, en, vi);
String td(Object? raw) => AppI18n.instance.td(raw);

class AppLanguageSwitcher extends StatelessWidget {
  final bool compact;

  const AppLanguageSwitcher({super.key, this.compact = false});

  static const List<(AppLang, String, String)> _options =
      <(AppLang, String, String)>[
    (AppLang.de, 'DE', 'Deutsch'),
    (AppLang.en, 'EN', 'English'),
    (AppLang.vi, 'VI', 'Tiếng Việt'),
  ];

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppLang>(
      valueListenable: AppI18n.instance,
      builder: (context, current, _) {
        if (compact) {
          final shortCode = current.name.toUpperCase();
          return PopupMenuButton<AppLang>(
            tooltip: tr('Sprache wählen', 'Select language', 'Chọn ngôn ngữ'),
            onSelected: (next) => AppI18n.instance.setLang(next),
            position: PopupMenuPosition.under,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            itemBuilder: (_) => <PopupMenuEntry<AppLang>>[
              for (final opt in _options)
                PopupMenuItem<AppLang>(
                  value: opt.$1,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Container(
                        width: 28,
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        decoration: BoxDecoration(
                          color: current == opt.$1
                              ? AppColors.primary
                              : AppColors.surfaceInput,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          opt.$2,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: current == opt.$1
                                ? Colors.white
                                : AppColors.textSecondary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        opt.$3,
                        style: TextStyle(
                          fontWeight: current == opt.$1
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
            child: Container(
              height: 36,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: AppColors.surfaceInput,
                borderRadius: AppRadius.pillAll,
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  const Icon(
                    Icons.language_rounded,
                    size: 16,
                    color: AppColors.primaryDark,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    shortCode,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        return Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: AppColors.surfaceInput,
            borderRadius: AppRadius.pillAll,
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Padding(
                padding: EdgeInsets.only(left: 6, right: 4),
                child: Icon(
                  Icons.language_rounded,
                  size: 15,
                  color: AppColors.textSecondary,
                ),
              ),
              for (final opt in _options)
                Tooltip(
                  message: opt.$3,
                  child: InkWell(
                    borderRadius: AppRadius.pillAll,
                    onTap: () => AppI18n.instance.setLang(opt.$1),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: current == opt.$1
                            ? AppColors.primary
                            : Colors.transparent,
                        borderRadius: AppRadius.pillAll,
                      ),
                      child: Text(
                        opt.$2,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: current == opt.$1
                              ? Colors.white
                              : AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
